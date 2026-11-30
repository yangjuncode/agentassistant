package service

import (
	"fmt"
	"log"
	"sync"
	"time"

	agentassistproto "github.com/yangjuncode/agentassistant/agentassistproto"
)

// Cancellation reason codes used in RequestCancelledNotification
const (
	CancelReasonTimeout               = "timeout"
	CancelReasonCancelled             = "cancelled"
	CancelReasonInitiatorDisconnected = "initiator_disconnected"
)

// Liveness tracking constants for MCP initiator sessions. An initiator (the
// mcp process) heartbeats its session id periodically; pending requests whose
// session has been silent for longer than mcpSessionExpireAfter are treated as
// orphaned and cancelled.
const (
	mcpSessionExpireAfter   = 60 * time.Second
	mcpSessionSweepInterval = 10 * time.Second
	sessionActivityTTL      = 10 * time.Minute
)

// resetTimeoutChanBuffer is deliberately 1: one queued signal already means
// "restart the timer", so coalescing further activity into it is lossless.
const resetTimeoutChanBuffer = 1

// WebsocketRequest represents a request with response channel for internal use
type WebsocketRequest struct {
	Message      *agentassistproto.WebsocketMessage
	ResponseChan chan *WebResponse
	// ResetTimeoutChan is signaled when client activity occurs, asking the
	// waiting RPC to restart its inactivity timeout.
	ResetTimeoutChan chan struct{}
	// TimeoutState 是该请求的共享权威计时状态，等待 RPC 与 pending 列表都从这里读取。
	TimeoutState *RequestTimeoutState
	UserToken    string // Token of the user who should receive this message
	CreatedAt    time.Time
	SessionID    string // MCP initiator session id (empty for legacy clients)
}

// WebResponse represents a response from web users
type WebResponse struct {
	IsError  bool                                 `json:"is_error"`
	Meta     map[string]string                    `json:"meta"`
	Contents []*agentassistproto.McpResultContent `json:"contents"`
}

// WebClient represents a connected web client
type WebClient struct {
	ID          string
	Token       string
	Nickname    string
	ConnectedAt int64
	SendChan    chan *agentassistproto.WebsocketMessage
	mu          sync.RWMutex
	active      bool
}

// NewWebClient creates a new web client
func NewWebClient(id string) *WebClient {
	return &WebClient{
		ID:          id,
		ConnectedAt: time.Now().Unix(),
		SendChan:    make(chan *agentassistproto.WebsocketMessage, 10), // Buffered channel
		active:      true,
	}
}

// SetToken sets the authentication token for the client
func (c *WebClient) SetToken(token string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.Token = token
}

// GetToken returns the client's authentication token
func (c *WebClient) GetToken() string {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.Token
}

// SetNickname sets the nickname for the client
func (c *WebClient) SetNickname(nickname string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.Nickname = nickname
}

// GetNickname returns the client's nickname
func (c *WebClient) GetNickname() string {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.Nickname
}

// IsActive returns whether the client is active
func (c *WebClient) IsActive() bool {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.active
}

// Close marks the client as inactive and closes the send channel
func (c *WebClient) Close() {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.active {
		c.active = false
		close(c.SendChan)
	}
}

// Send sends a websocket message to the client if it's active
func (c *WebClient) Send(msg *agentassistproto.WebsocketMessage) bool {
	c.mu.RLock()
	defer c.mu.RUnlock()

	if !c.active {
		return false
	}

	select {
	case c.SendChan <- msg:
		return true
	default:
		// Channel is full, client might be unresponsive
		log.Printf("Failed to send message to client %s: channel full", c.ID)
		return false
	}
}

// Broadcaster manages broadcasting requests to web clients
type Broadcaster struct {
	clients          map[string]*WebClient
	pendingRequests  map[string]*WebsocketRequest // Map request ID to WebsocketRequest
	sessionActivity  map[string]time.Time         // MCP session id -> last heartbeat time
	register         chan *WebClient
	unregister       chan *WebClient
	broadcast        chan *WebsocketRequest
	responseReceived chan *ResponseWithID
	mu               sync.RWMutex
}

// ResponseWithID represents a response with its associated request ID
type ResponseWithID struct {
	RequestID string
	Response  *WebResponse
}

// NewBroadcaster creates a new broadcaster
func NewBroadcaster() *Broadcaster {
	b := &Broadcaster{
		clients:          make(map[string]*WebClient),
		pendingRequests:  make(map[string]*WebsocketRequest),
		sessionActivity:  make(map[string]time.Time),
		register:         make(chan *WebClient),
		unregister:       make(chan *WebClient),
		broadcast:        make(chan *WebsocketRequest),
		responseReceived: make(chan *ResponseWithID),
	}

	// Start the broadcaster goroutine
	go b.run()

	// Start the session sweeper that expires pending requests whose MCP
	// initiator has stopped heartbeating
	go b.runSessionSweeper()

	return b
}

// run handles the broadcaster's main loop
func (b *Broadcaster) run() {
	for {
		select {
		case client := <-b.register:
			b.mu.Lock()
			b.clients[client.ID] = client
			b.mu.Unlock()
			log.Printf("Web client %s registered. Total clients: %d", client.ID, len(b.clients))

		case client := <-b.unregister:
			b.mu.Lock()
			if _, exists := b.clients[client.ID]; exists {
				delete(b.clients, client.ID)
				client.Close()
			}
			b.mu.Unlock()
			log.Printf("Web client %s unregistered. Total clients: %d", client.ID, len(b.clients))

		case request := <-b.broadcast:
			// Get request ID from the message
			var requestID string
			if request.Message.AskQuestionRequest != nil {
				requestID = request.Message.AskQuestionRequest.ID
			} else if request.Message.WorkReportRequest != nil {
				requestID = request.Message.WorkReportRequest.ID
			} else {
				log.Printf("Invalid request: no ID found")
				continue
			}

			// Filter clients by token if specified
			var targetClients []*WebClient
			b.mu.RLock()
			if request.UserToken != "" {
				// Send only to clients with matching token
				for _, client := range b.clients {
					if client.IsActive() && client.GetToken() == request.UserToken {
						targetClients = append(targetClients, client)
					}
				}
			} else {
				// Send to all active clients
				for _, client := range b.clients {
					if client.IsActive() {
						targetClients = append(targetClients, client)
					}
				}
			}
			b.mu.RUnlock()

			if len(targetClients) == 0 {
				log.Printf("No web clients available to handle request %s, storing in pending requests and waiting", requestID)
			} else {
				log.Printf("Broadcasting request %s to %d web clients", requestID, len(targetClients))
			}

			// Store the request for response matching
			b.mu.Lock()
			b.pendingRequests[requestID] = request
			b.mu.Unlock()

			// Send to target clients
			for _, client := range targetClients {
				go func(c *WebClient) {
					if !c.Send(request.Message) {
						// Client failed to receive, unregister it
						b.unregister <- c
					}
				}(client)
			}

		case responseWithID := <-b.responseReceived:
			// Handle response from web client
			b.mu.Lock()
			if request, exists := b.pendingRequests[responseWithID.RequestID]; exists {
				delete(b.pendingRequests, responseWithID.RequestID)
				b.mu.Unlock()

				// Send response to the waiting RPC call
				go func() {
					select {
					case request.ResponseChan <- responseWithID.Response:
					default:
						log.Printf("Failed to send response for request %s: channel not available", responseWithID.RequestID)
					}
				}()
			} else {
				b.mu.Unlock()
				log.Printf("Received response for unknown request ID: %s", responseWithID.RequestID)
			}
		}
	}
}

// RegisterClient registers a new web client
func (b *Broadcaster) RegisterClient(client *WebClient) {
	b.register <- client
}

// UnregisterClient unregisters a web client
func (b *Broadcaster) UnregisterClient(client *WebClient) {
	b.unregister <- client
}

// BroadcastToToken sends a request to web clients with a specific token and
// returns a channel that is signaled when the user is active on the request.
//
// Note: the returned channel is created before the request is handed to the
// broadcaster loop, so a ResetTimeout arriving in the tiny window before the
// loop stores it in pendingRequests (and before the RPC selects on the
// channel) reports success=false even though the request does exist. That
// window is harmless: it only loses one timer restart, and the next user
// keystroke restarts it again.
func (b *Broadcaster) BroadcastToToken(message *agentassistproto.WebsocketMessage, userToken string, responseChan chan *WebResponse, timeoutState *RequestTimeoutState) chan struct{} {
	resetChan := make(chan struct{}, resetTimeoutChanBuffer)
	request := &WebsocketRequest{
		Message:          message,
		ResponseChan:     responseChan,
		ResetTimeoutChan: resetChan,
		TimeoutState:     timeoutState,
		UserToken:        userToken,
		CreatedAt:        time.Now(),
		SessionID:        sessionIDFromMessage(message),
	}
	b.broadcast <- request
	return resetChan
}

// ResetRequestTimeout 处理普通用户活动：按请求原始 timeout 重新计算无活动
// 窗口。userToken 必须匹配请求所有者，避免其他用户通过猜测 request id 保活。
func (b *Broadcaster) ResetRequestTimeout(requestID, userToken string) bool {
	return b.updateRequestTimeout(requestID, userToken, 0)
}

// ExtendRequestTimeout 处理刷新按钮：把倒计时重置为当前时间加 extensionSeconds。
// 截止时间只前进不后退，并始终受绝对生存期上限约束。
func (b *Broadcaster) ExtendRequestTimeout(requestID, userToken string, extensionSeconds int) bool {
	return b.updateRequestTimeout(requestID, userToken, extensionSeconds)
}

// updateRequestTimeout 更新共享权威截止时间，唤醒等待中的 RPC，并向同一 token
// 的所有客户端广播新的 expires_at。普通活动与手动续期的唯一区别是目标时长。
func (b *Broadcaster) updateRequestTimeout(requestID, userToken string, extensionSeconds int) bool {
	b.mu.RLock()
	req, exists := b.pendingRequests[requestID]
	b.mu.RUnlock()

	if !exists || req == nil || req.ResetTimeoutChan == nil {
		log.Printf("ResetTimeout ignored: request %s is not pending", requestID)
		return false
	}
	if req.UserToken != userToken {
		log.Printf("ResetTimeout rejected: client token does not match owner of request %s", requestID)
		return false
	}

	changed := false
	if req.TimeoutState != nil {
		now := time.Now()
		if extensionSeconds > 0 {
			extension := time.Duration(extensionSeconds) * requestTimeoutUnit
			changed = req.TimeoutState.ExtendManual(now, extension)
		} else {
			changed = req.TimeoutState.ResetActivity(now)
		}
	}

	// 即使本次目标时间没有超过当前截止时间，也说明请求仍有效，调用方无需
	// 收到失败响应；只有截止时间真的前进时才需要唤醒等待 goroutine 和广播。
	if !changed {
		return true
	}

	select {
	case req.ResetTimeoutChan <- struct{}{}:
	default:
		// 通道中已有未消费的唤醒信号。状态已经在发送前完成更新，等待方消费
		// 该信号时会读到最新截止时间，因此丢信号不会丢续期。
	}

	b.broadcastRequestTimeoutUpdated(req, extensionSeconds)
	return true
}

// broadcastRequestTimeoutUpdated 向请求所属 token 的客户端广播权威截止时间。
// 空 token 请求本来就会广播给所有客户端，因此续期通知也沿用同样语义。
func (b *Broadcaster) broadcastRequestTimeoutUpdated(req *WebsocketRequest, extensionSeconds int) {
	if req == nil || req.TimeoutState == nil {
		return
	}

	messageType := "AskQuestion"
	requestID := ""
	if req.Message.AskQuestionRequest != nil {
		requestID = req.Message.AskQuestionRequest.ID
	} else if req.Message.WorkReportRequest != nil {
		messageType = "WorkReport"
		requestID = req.Message.WorkReportRequest.ID
	}
	if requestID == "" {
		return
	}

	notification := &agentassistproto.WebsocketMessage{
		Cmd: "RequestTimeoutUpdated",
		RequestTimeoutUpdatedNotification: &agentassistproto.RequestTimeoutUpdatedNotification{
			RequestId:            requestID,
			MessageType:          messageType,
			ExpiresAt:            req.TimeoutState.ExpiresAtUnixMilli(),
			AbsoluteExpiresAt:    req.TimeoutState.AbsoluteExpiresAtUnixMilli(),
			InactivityTimeout:    int32(req.TimeoutState.InactivitySeconds()),
			LastExtensionSeconds: int32(extensionSeconds),
			ManualExtension:      extensionSeconds > 0,
		},
	}

	if req.UserToken == "" {
		b.BroadcastToAllExcept(notification, "")
		return
	}
	b.BroadcastToTokenExcept(notification, req.UserToken, "")
}

// sessionIDFromMessage extracts the MCP initiator session id from a message
func sessionIDFromMessage(message *agentassistproto.WebsocketMessage) string {
	if message.AskQuestionRequest != nil {
		return message.AskQuestionRequest.SessionId
	}
	if message.WorkReportRequest != nil {
		return message.WorkReportRequest.SessionId
	}
	return ""
}

// BroadcastToAllExcept sends a message to all connected clients except the specified client
func (b *Broadcaster) BroadcastToAllExcept(message *agentassistproto.WebsocketMessage, excludeClientID string) {
	b.mu.RLock()
	defer b.mu.RUnlock()

	log.Printf("Broadcasting message to all clients except %s", excludeClientID)

	sentCount := 0
	for _, client := range b.clients {
		if client.IsActive() && client.ID != excludeClientID {
			go func(c *WebClient) {
				if !c.Send(message) {
					// Client failed to receive, unregister it
					b.unregister <- c
				}
			}(client)
			sentCount++
		}
	}

	log.Printf("Broadcasted message to %d clients (excluding %s)", sentCount, excludeClientID)
}

// CancelRequest cancels a pending request and notifies all clients
func (b *Broadcaster) CancelRequest(requestID string, reason string, messageType string, reasonCode string) {
	b.mu.Lock()
	defer b.mu.Unlock()

	// Check if the request exists
	request, exists := b.pendingRequests[requestID]
	if !exists {
		log.Printf("Request %s not found for cancellation", requestID)
		return
	}

	log.Printf("Cancelling request %s with reason: %s (code: %s)", requestID, reason, reasonCode)

	// Remove the request from pending requests
	delete(b.pendingRequests, requestID)

	// Send error response to the original requester
	go func() {
		select {
		case request.ResponseChan <- &WebResponse{
			IsError: true,
			Meta: map[string]string{
				"error":   "cancelled",
				"message": reason,
			},
			Contents: nil,
		}:
		default:
		}
	}()

	// Create cancellation notification message
	cancelMessage := &agentassistproto.WebsocketMessage{
		Cmd: "RequestCancelled",
		RequestCancelledNotification: &agentassistproto.RequestCancelledNotification{
			RequestId:   requestID,
			Reason:      reason,
			MessageType: messageType,
			ReasonCode:  reasonCode,
		},
	}

	// Broadcast cancellation to all clients
	b.mu.Unlock() // Unlock before broadcasting to avoid deadlock
	b.BroadcastToAllExcept(cancelMessage, "")
	b.mu.Lock() // Re-lock for defer unlock
}

// ReportSessionActivity records a heartbeat from an MCP initiator session
func (b *Broadcaster) ReportSessionActivity(sessionID string) {
	if sessionID == "" {
		return
	}
	b.mu.Lock()
	b.sessionActivity[sessionID] = time.Now()
	b.mu.Unlock()
}

// runSessionSweeper periodically cancels pending requests whose MCP initiator
// session has been silent for longer than mcpSessionExpireAfter
func (b *Broadcaster) runSessionSweeper() {
	ticker := time.NewTicker(mcpSessionSweepInterval)
	defer ticker.Stop()

	for range ticker.C {
		b.expireStaleSessionRequests()
	}
}

// expireStaleSessionRequests cancels pending requests whose initiator session
// has not been seen within the expiry window, and evicts old session records
func (b *Broadcaster) expireStaleSessionRequests() {
	now := time.Now()

	type staleRequest struct {
		id          string
		messageType string
	}
	var stale []staleRequest

	b.mu.RLock()
	for requestID, request := range b.pendingRequests {
		if request.SessionID == "" {
			// Legacy initiators without session tracking keep old behavior
			continue
		}
		lastActivity := request.CreatedAt
		if t, ok := b.sessionActivity[request.SessionID]; ok && t.After(lastActivity) {
			lastActivity = t
		}
		if now.Sub(lastActivity) > mcpSessionExpireAfter {
			messageType := "AskQuestion"
			if request.Message.WorkReportRequest != nil {
				messageType = "WorkReport"
			}
			stale = append(stale, staleRequest{id: requestID, messageType: messageType})
		}
	}
	b.mu.RUnlock()

	for _, s := range stale {
		log.Printf("Expiring request %s: initiator session silent for over %s", s.id, mcpSessionExpireAfter)
		b.CancelRequest(s.id,
			fmt.Sprintf("Initiator disconnected (no heartbeat for over %s)", mcpSessionExpireAfter),
			s.messageType, CancelReasonInitiatorDisconnected)
	}

	// Evict long-dead session records to keep the map bounded
	b.mu.Lock()
	for sessionID, lastSeen := range b.sessionActivity {
		if now.Sub(lastSeen) > sessionActivityTTL {
			delete(b.sessionActivity, sessionID)
		}
	}
	b.mu.Unlock()
}

// GetClientCount returns the number of connected clients
func (b *Broadcaster) GetClientCount() int {
	b.mu.RLock()
	defer b.mu.RUnlock()
	return len(b.clients)
}

// HandleResponse processes a response from a web client
func (b *Broadcaster) HandleResponse(requestID string, response *WebResponse) {
	log.Printf("Handling response for request ID: %s", requestID)

	responseWithID := &ResponseWithID{
		RequestID: requestID,
		Response:  response,
	}

	// Send the response to the broadcaster
	select {
	case b.responseReceived <- responseWithID:
		log.Printf("Response for request %s queued for processing", requestID)
	default:
		log.Printf("Failed to queue response for request %s: channel full", requestID)
	}
}

// GetOnlineUsers returns a list of online users with the same token, excluding the requester
func (b *Broadcaster) GetOnlineUsers(token string, excludeClientID string) []*agentassistproto.OnlineUser {
	b.mu.RLock()
	defer b.mu.RUnlock()

	var onlineUsers []*agentassistproto.OnlineUser
	for _, client := range b.clients {
		if client.IsActive() && client.GetToken() == token && client.ID != excludeClientID {
			onlineUsers = append(onlineUsers, &agentassistproto.OnlineUser{
				ClientId:    client.ID,
				Nickname:    client.GetNickname(),
				ConnectedAt: client.ConnectedAt,
			})
		}
	}

	return onlineUsers
}

// SendChatMessage sends a chat message from one client to another
func (b *Broadcaster) SendChatMessage(senderClientID, receiverClientID, content string, forwardTarget *agentassistproto.ForwardTarget) error {
	b.mu.RLock()
	defer b.mu.RUnlock()

	// Find sender and receiver clients
	var senderClient, receiverClient *WebClient
	for _, client := range b.clients {
		if client.IsActive() {
			if client.ID == senderClientID {
				senderClient = client
			}
			if client.ID == receiverClientID {
				receiverClient = client
			}
		}
	}

	if senderClient == nil {
		return fmt.Errorf("sender client not found: %s", senderClientID)
	}
	if receiverClient == nil {
		return fmt.Errorf("receiver client not found: %s", receiverClientID)
	}

	// Verify both clients have the same token
	if senderClient.GetToken() != receiverClient.GetToken() {
		return fmt.Errorf("clients do not have the same token")
	}

	// Create chat message
	chatMessage := &agentassistproto.ChatMessage{
		MessageId:        generateChatMessageID(),
		SenderClientId:   senderClientID,
		SenderNickname:   senderClient.GetNickname(),
		ReceiverClientId: receiverClientID,
		ReceiverNickname: receiverClient.GetNickname(),
		Content:          content,
		SentAt:           time.Now().Unix(),
		ForwardTarget:    forwardTarget,
	}

	// Create notification message
	notification := &agentassistproto.WebsocketMessage{
		Cmd: "ChatMessageNotification",
		ChatMessageNotification: &agentassistproto.ChatMessageNotification{
			ChatMessage: chatMessage,
		},
	}

	// Send to receiver
	if !receiverClient.Send(notification) {
		return fmt.Errorf("failed to send message to receiver")
	}

	log.Printf("Chat message sent from %s (%s) to %s (%s): %s",
		senderClient.GetNickname(), senderClientID,
		receiverClient.GetNickname(), receiverClientID,
		content)

	return nil
}

// SendToClientWithSameToken sends a message to a specific client after same-token verification.
func (b *Broadcaster) SendToClientWithSameToken(sender *WebClient, targetClientID string, message *agentassistproto.WebsocketMessage) error {
	b.mu.RLock()
	defer b.mu.RUnlock()

	if sender == nil || !sender.IsActive() {
		return fmt.Errorf("sender is not active")
	}

	var targetClient *WebClient
	for _, client := range b.clients {
		if client.IsActive() && client.ID == targetClientID {
			targetClient = client
			break
		}
	}

	if targetClient == nil {
		return fmt.Errorf("target client not found: %s", targetClientID)
	}

	if sender.GetToken() == "" || sender.GetToken() != targetClient.GetToken() {
		return fmt.Errorf("clients do not have the same token")
	}

	if !targetClient.Send(message) {
		return fmt.Errorf("failed to send message to client: %s", targetClientID)
	}

	return nil
}

// BroadcastToTokenExcept broadcasts a message to active clients with the same token, excluding one client.
func (b *Broadcaster) BroadcastToTokenExcept(message *agentassistproto.WebsocketMessage, token string, excludeClientID string) {
	b.mu.RLock()
	targets := make([]*WebClient, 0, len(b.clients))
	for _, c := range b.clients {
		if c.IsActive() && c.GetToken() == token && c.ID != excludeClientID {
			targets = append(targets, c)
		}
	}
	b.mu.RUnlock()

	for _, c := range targets {
		go func(cl *WebClient) {
			if !cl.Send(message) {
				b.unregister <- cl
			}
		}(c)
	}
}

// Broadcast to all clients with the same token, excluding the user themselves
func (b *Broadcaster) BroadcastUserConnectionStatus(user *WebClient, status string) {
	userToken := user.GetToken()
	if userToken == "" {
		return
	}

	// Create notification message
	notification := &agentassistproto.WebsocketMessage{
		Cmd: "UserConnectionStatusNotification",
		UserConnectionStatusNotification: &agentassistproto.UserConnectionStatusNotification{
			User: &agentassistproto.OnlineUser{
				ClientId:    user.ID,
				Nickname:    user.GetNickname(),
				ConnectedAt: user.ConnectedAt,
			},
			Status:    status,
			Timestamp: time.Now().Unix(),
		},
	}

	// snapshot under read-lock
	b.mu.RLock()
	targets := make([]*WebClient, 0, len(b.clients))
	for _, c := range b.clients {
		if c.IsActive() && c.GetToken() == userToken && c.ID != user.ID {
			targets = append(targets, c)
		}
	}
	b.mu.RUnlock()

	// fan-out without holding the lock
	for _, c := range targets {
		go func(cl *WebClient) {
			if !cl.Send(notification) {
				b.unregister <- cl
			}
		}(c)
	}

	log.Printf("Broadcasted user %s (%s) status: %s to %d clients with token %s",
		user.GetNickname(), user.ID, status, len(targets), userToken)
}

// generateChatMessageID generates a unique chat message ID
func generateChatMessageID() string {
	return fmt.Sprintf("chat_%d_%s", time.Now().UnixNano(), randomString(6))
}

// IsRequestPending reports whether the server is still waiting for a reply to
// requestID. MCP initiators poll this as a watchdog over their in-flight RPC:
// the server owns the inactivity timeout, so the initiator never needs its own
// wall clock and can never cut off a user who is still working.
func (b *Broadcaster) IsRequestPending(requestID string) bool {
	b.mu.RLock()
	defer b.mu.RUnlock()
	_, exists := b.pendingRequests[requestID]
	return exists
}

// CheckMessageValidity checks if the given request IDs are still valid (pending)
func (b *Broadcaster) CheckMessageValidity(requestIDs []string) map[string]bool {
	b.mu.RLock()
	defer b.mu.RUnlock()

	validity := make(map[string]bool)
	for _, requestID := range requestIDs {
		_, exists := b.pendingRequests[requestID]
		validity[requestID] = exists
	}

	log.Printf("Checked validity for %d request IDs", len(requestIDs))
	return validity
}

// GetPendingMessages returns all pending messages for a specific user token
func (b *Broadcaster) GetPendingMessages(userToken string) []*agentassistproto.PendingMessage {
	b.mu.RLock()
	defer b.mu.RUnlock()

	var pendingMessages []*agentassistproto.PendingMessage

	for requestID, request := range b.pendingRequests {
		// Filter by user token if specified
		if userToken != "" && request.UserToken != userToken {
			continue
		}

		// Convert WebsocketRequest to PendingMessage
		pendingMessage := &agentassistproto.PendingMessage{
			CreatedAt: 0,   // We don't have timestamp info in current structure
			Timeout:   600, // Default timeout
		}
		if request.TimeoutState != nil {
			pendingMessage.ExpiresAt = request.TimeoutState.ExpiresAtUnixMilli()
		}

		if request.Message.AskQuestionRequest != nil {
			pendingMessage.MessageType = "AskQuestion"
			pendingMessage.AskQuestionRequest = request.Message.AskQuestionRequest
			pendingMessage.CreatedAt = request.Message.AskQuestionRequest.Timestamp
			if request.Message.AskQuestionRequest.Request != nil {
				pendingMessage.Timeout = request.Message.AskQuestionRequest.Request.Timeout
			}
		} else if request.Message.WorkReportRequest != nil {
			pendingMessage.MessageType = "WorkReport"
			pendingMessage.WorkReportRequest = request.Message.WorkReportRequest
			pendingMessage.CreatedAt = request.Message.WorkReportRequest.Timestamp
			if request.Message.WorkReportRequest.Request != nil {
				pendingMessage.Timeout = request.Message.WorkReportRequest.Request.Timeout
			}
		} else {
			// Skip unknown message types
			log.Printf("Skipping unknown message type for request ID: %s", requestID)
			continue
		}

		pendingMessages = append(pendingMessages, pendingMessage)
	}

	log.Printf("Found %d pending messages for user token: %s", len(pendingMessages), userToken)
	return pendingMessages
}

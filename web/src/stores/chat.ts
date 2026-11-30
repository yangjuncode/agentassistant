import { defineStore } from 'pinia';
import { ref, computed } from 'vue';
import type {
  WebsocketMessage,
  AskQuestionRequest,
  WorkReportRequest,
  AskQuestionResponse,
  WorkReportResponse,
  OnlineUser,
  ChatMessage as ProtoChatMessage,
  Question,
  Option,
} from '../proto/agentassist_pb';
import {
  AskQuestionResponseSchema,
  WorkReportResponseSchema,
  McpResultContentSchema,
  TextContentSchema,
  ChatMessageSchema,
} from '../proto/agentassist_pb';
import { create } from '@bufbuild/protobuf';
import type { WebSocketServiceConfig } from '../services/websocket';
import { WebSocketService } from '../services/websocket';
import { WebSocketCommands } from '../types/websocket';
import { NotificationService } from '../services/notification';

export interface ChatMessage {
  id: string;
  type: 'question' | 'task' | 'reply' | 'notification';
  timestamp: Date;
  content: string;
  projectDirectory: string | undefined;
  isFromAgent: boolean;
  isAnswered?: boolean;
  isCancelled?: boolean;
  originalRequest?: AskQuestionRequest | WorkReportRequest;
  response?: AskQuestionResponse | WorkReportResponse;
  timeout: number | undefined;
  expiresAt?: Date | undefined;
  replyText?: string;
  repliedAt?: Date;
  repliedByCurrentUser?: boolean;
  repliedByNickname?: string;
  mcpClientName?: string;
  agentName?: string;
  reasoningModelName?: string;
}

export const useChatStore = defineStore('chat', () => {
  // State
  const messages = ref<ChatMessage[]>([]);
  const isConnected = ref(false);
  const isConnecting = ref(false);
  const connectionError = ref<string | null>(null);
  const userToken = ref<string>('');
  const userNickname = ref<string>('');
  const wsService = ref<WebSocketService | null>(null);
  const isManuallyDisconnected = ref(false);
  const onlineUsers = ref<OnlineUser[]>([]);
  const protoChatMessages = ref<Map<string, ProtoChatMessage[]>>(new Map());
  const activeChatUser = ref<string | null>(null);
  const currentClientId = ref<string | null>(null);
  const savedTimeoutExtension = Number(localStorage.getItem('timeout-extension-seconds'));
  const timeoutExtensionSeconds = ref(
    Number.isFinite(savedTimeoutExtension) && savedTimeoutExtension > 0
      ? savedTimeoutExtension
      : 180,
  );
  // Per-request throttle for ResetTimeout frames. The server restarts the
  // inactivity timer on activity, but one frame per keystroke would be
  // wasteful, so collapse them.
  const lastResetTimeoutSent = new Map<string, number>();
  const RESET_TIMEOUT_THROTTLE_MS = 1000;
  // Even forced activity (clicks, quick replies) keeps a small floor so a burst
  // collapses into a single frame.
  const RESET_TIMEOUT_FORCE_FLOOR_MS = 200;

  // Computed
  const sortedMessages = computed(() => {
    return [...messages.value].sort((a, b) => a.timestamp.getTime() - b.timestamp.getTime());
  });

  const pendingQuestions = computed(() => {
    return messages.value.filter(
      (msg) => msg.type === 'question' && msg.isFromAgent && !msg.isAnswered,
    );
  });

  const pendingTasks = computed(() => {
    return messages.value.filter(
      (msg) => msg.type === 'task' && msg.isFromAgent && !msg.isAnswered,
    );
  });

  // Actions
  function initializeWebSocket(token: string, serverUrl: string) {
    userToken.value = token;

    // Load nickname if not already loaded
    if (!userNickname.value) {
      loadNickname();
    }

    const config: WebSocketServiceConfig = {
      url: serverUrl,
      token: token,
      nickname: userNickname.value,
      onMessage: handleWebSocketMessage,
      onConnect: () => {
        isConnected.value = true;
        isConnecting.value = false;
        connectionError.value = null;
        console.log('Connected to Agent Assistant server');
        NotificationService.connectionSuccess();
      },
      onDisconnect: () => {
        isConnected.value = false;
        isConnecting.value = false;
        console.log('Disconnected from Agent Assistant server');
        if (!isManuallyDisconnected.value) {
          NotificationService.connectionLost();
        }
      },
      onError: (error) => {
        connectionError.value = 'Connection error occurred';
        isConnecting.value = false;
        console.error('WebSocket error:', error);
        NotificationService.connectionError();
      },
    };

    wsService.value = new WebSocketService(config);
    isConnecting.value = true;

    return wsService.value.connect();
  }

  function disconnect() {
    isManuallyDisconnected.value = true;
    if (wsService.value) {
      wsService.value.disconnect();
      wsService.value = null;
    }
    isConnected.value = false;
    isConnecting.value = false;
  }

  function handleWebSocketMessage(message: WebsocketMessage) {
    console.log('Received WebSocket message:', message.Cmd);

    switch (message.Cmd) {
      case WebSocketCommands.ASK_QUESTION:
        handleAskQuestion(message.AskQuestionRequest!);
        break;
      case WebSocketCommands.WORK_REPORT:
        handleWorkReport(message.WorkReportRequest!);
        break;
      case WebSocketCommands.ASK_QUESTION_REPLY_NOTIFICATION:
        handleAskQuestionReplyNotification(message);
        break;
      case WebSocketCommands.WORK_REPORT_REPLY_NOTIFICATION:
        handleWorkReportReplyNotification(message);
        break;
      case WebSocketCommands.REQUEST_CANCELLED:
        handleRequestCancelled(message);
        break;
      case WebSocketCommands.GET_ONLINE_USERS:
        handleGetOnlineUsersResponse(message);
        break;
      case WebSocketCommands.CHAT_MESSAGE_NOTIFICATION:
        handleChatMessageNotification(message);
        break;
      case WebSocketCommands.USER_LOGIN:
        handleUserLoginResponse(message);
        break;
      case WebSocketCommands.USER_CONNECTION_STATUS_NOTIFICATION:
        handleUserConnectionStatusNotification(message);
        break;
      case WebSocketCommands.RESET_TIMEOUT_RESPONSE:
        // Silent by design: the server only replies when a reset had no effect.
        handleResetTimeoutResponse(message);
        break;
      case WebSocketCommands.REQUEST_TIMEOUT_UPDATED:
        handleRequestTimeoutUpdated(message);
        break;
      case WebSocketCommands.FORWARD_STATE_QUERY:
      case WebSocketCommands.FORWARD_STATE_QUERY_RESPONSE:
      case WebSocketCommands.FORWARD_STATE_CHANGED:
      case WebSocketCommands.FORWARD_DELIVERY_ERROR:
        // Forwarding is a Flutter-desktop feature; the web client ignores it.
        break;
      default:
        console.log('Unknown message command:', message.Cmd);
    }
  }

  function formatQuestionsToMarkdown(questions: Question[]): string {
    return questions
      .map((q) => {
        let md = '';
        if (q.header) {
          md += `### ${q.header}\n\n`;
        }
        if (q.question) {
          md += `${q.question}\n\n`;
        }
        if (q.options && q.options.length > 0) {
          md += q.options
            .map(
              (opt: Option) =>
                `- **${opt.label}** ${opt.description ? '- ' + opt.description : ''}`,
            )
            .join('\n');
          md += '\n';
        }
        return md;
      })
      .join('\n---\n\n');
  }

  function buildExpiresAt(
    request: AskQuestionRequest | WorkReportRequest,
    timestamp: Date,
    timeout: number | undefined,
  ): Date | undefined {
    if (request.ExpiresAt > 0n) {
      return new Date(Number(request.ExpiresAt));
    }
    if (timeout && timeout > 0) {
      return new Date(timestamp.getTime() + timeout * 1000);
    }
    return undefined;
  }

  function handleAskQuestion(request: AskQuestionRequest) {
    const timestamp = request.Timestamp > 0n ? new Date(Number(request.Timestamp)) : new Date();
    const chatMessage: ChatMessage = {
      id: request.ID,
      type: 'question',
      timestamp,
      content:
        request.Request?.Questions && request.Request.Questions.length > 0
          ? formatQuestionsToMarkdown(request.Request.Questions)
          : request.Request?.Question || '',
      projectDirectory: request.Request?.ProjectDirectory,
      isFromAgent: true,
      isAnswered: false,
      originalRequest: request,
      timeout: request.Request?.Timeout,
      expiresAt: buildExpiresAt(request, timestamp, request.Request?.Timeout),
      ...(request.Request?.McpClientName ? { mcpClientName: request.Request.McpClientName } : {}),
      ...(request.Request?.AgentName ? { agentName: request.Request.AgentName } : {}),
      ...(request.Request?.ReasoningModelName
        ? { reasoningModelName: request.Request.ReasoningModelName }
        : {}),
    };

    messages.value.push(chatMessage);
    NotificationService.questionReceived();
  }

  function handleWorkReport(request: WorkReportRequest) {
    const timestamp = request.Timestamp > 0n ? new Date(Number(request.Timestamp)) : new Date();
    const chatMessage: ChatMessage = {
      id: request.ID,
      type: 'task',
      timestamp,
      content: request.Request?.Summary || '',
      projectDirectory: request.Request?.ProjectDirectory,
      isFromAgent: true,
      isAnswered: false,
      originalRequest: request,
      timeout: request.Request?.Timeout,
      expiresAt: buildExpiresAt(request, timestamp, request.Request?.Timeout),
      ...(request.Request?.McpClientName ? { mcpClientName: request.Request.McpClientName } : {}),
      ...(request.Request?.AgentName ? { agentName: request.Request.AgentName } : {}),
      ...(request.Request?.ReasoningModelName
        ? { reasoningModelName: request.Request.ReasoningModelName }
        : {}),
    };

    messages.value.push(chatMessage);
    NotificationService.taskReceived();
  }

  function handleAskQuestionReplyNotification(message: WebsocketMessage) {
    const requestId = message.AskQuestionRequest?.ID;
    if (!requestId) {
      console.warn('AskQuestionReplyNotification missing request ID');
      return;
    }

    // Extract reply content from the response
    let replyText = '';
    if (message.AskQuestionResponse?.contents && message.AskQuestionResponse.contents.length > 0) {
      const firstContent = message.AskQuestionResponse.contents[0];
      if (firstContent && firstContent.text?.text) {
        replyText = firstContent.text.text;
      }
    }

    // Find and update the existing message
    const existingMessage = messages.value.find((msg) => msg.id === requestId);
    if (existingMessage && !existingMessage.isAnswered) {
      existingMessage.isAnswered = true;
      existingMessage.replyText = replyText || '已回复';
      existingMessage.repliedAt = new Date();
      existingMessage.repliedByCurrentUser = false;
      existingMessage.repliedByNickname = message.Nickname || '其他用户';
      if (message.AskQuestionResponse) {
        existingMessage.response = message.AskQuestionResponse;
      }

      console.log(
        `Updated question ${requestId} with reply from ${existingMessage.repliedByNickname}: ${replyText}`,
      );
    } else if (!existingMessage) {
      console.warn(`Message with request ID ${requestId} not found for reply notification`);
    }
    forgetResetTimeoutFor(requestId);
  }

  function handleWorkReportReplyNotification(message: WebsocketMessage) {
    const requestId = message.WorkReportRequest?.ID;
    if (!requestId) {
      console.warn('WorkReportReplyNotification missing request ID');
      return;
    }

    // Extract reply content from the response
    let replyText = '';
    if (message.WorkReportResponse?.contents && message.WorkReportResponse.contents.length > 0) {
      const firstContent = message.WorkReportResponse.contents[0];
      if (firstContent && firstContent.text?.text) {
        replyText = firstContent.text.text;
      }
    }

    // Find and update the existing message
    const existingMessage = messages.value.find((msg) => msg.id === requestId);
    if (existingMessage && !existingMessage.isAnswered) {
      existingMessage.isAnswered = true;
      existingMessage.replyText = replyText || '已确认';
      existingMessage.repliedAt = new Date();
      existingMessage.repliedByCurrentUser = false;
      existingMessage.repliedByNickname = message.Nickname || '其他用户';
      if (message.WorkReportResponse) {
        existingMessage.response = message.WorkReportResponse;
      }

      console.log(
        `Updated task ${requestId} with confirmation from ${existingMessage.repliedByNickname}: ${replyText}`,
      );
    } else if (!existingMessage) {
      console.warn(`Message with request ID ${requestId} not found for work report notification`);
    }
    forgetResetTimeoutFor(requestId);
  }

  function handleRequestCancelled(message: WebsocketMessage) {
    const cancelNotification = message.RequestCancelledNotification;
    if (!cancelNotification) {
      console.error('Received RequestCancelled message without notification data');
      return;
    }

    const requestId = cancelNotification.requestId;
    const reason = cancelNotification.reason;
    const messageType = cancelNotification.messageType;

    console.log(`Request ${requestId} was cancelled: ${reason}`);

    // Find and update the existing message
    const existingMessage = messages.value.find((msg) => msg.id === requestId);
    if (existingMessage) {
      existingMessage.isAnswered = true;
      existingMessage.isCancelled = true;
    }
    forgetResetTimeoutFor(requestId);

    // Add cancellation notification message
    const notificationMessage: ChatMessage = {
      id: `cancellation-${Date.now()}`,
      type: 'notification',
      timestamp: new Date(),
      content: `${messageType} request was cancelled: ${reason}`,
      isFromAgent: false,
      projectDirectory: undefined,
      timeout: undefined,
      isCancelled: true,
    };

    messages.value.push(notificationMessage);
  }

  function replyToQuestion(questionId: string, replyText: string) {
    const questionMessage = messages.value.find((msg) => msg.id === questionId);
    if (!questionMessage || !questionMessage.originalRequest) {
      console.error('Question not found or missing original request');
      return;
    }

    const originalRequest = questionMessage.originalRequest as AskQuestionRequest;

    // Create response with text content
    const textContent = create(TextContentSchema, {
      type: 'text',
      text: replyText,
    });

    const mcpContent = create(McpResultContentSchema, {
      type: 1, // text type
      text: textContent,
    });

    const response = create(AskQuestionResponseSchema, {
      ID: questionId,
      IsError: false,
      Meta: {},
      contents: [mcpContent],
    });

    // Send reply via WebSocket
    if (wsService.value) {
      wsService.value.sendAskQuestionReply(originalRequest, response);
    }

    // Mark question as answered and store reply info
    questionMessage.isAnswered = true;
    questionMessage.response = response;
    questionMessage.replyText = replyText;
    questionMessage.repliedAt = new Date();
    questionMessage.repliedByCurrentUser = true;
    forgetResetTimeoutFor(questionId);
    NotificationService.replySent();
  }

  function confirmTask(taskId: string, confirmationText: string = 'Task confirmed') {
    const taskMessage = messages.value.find((msg) => msg.id === taskId);
    if (!taskMessage || !taskMessage.originalRequest) {
      console.error('Task not found or missing original request');
      return;
    }

    const originalRequest = taskMessage.originalRequest as WorkReportRequest;

    // Create response with text content
    const textContent = create(TextContentSchema, {
      type: 'text',
      text: confirmationText,
    });

    const mcpContent = create(McpResultContentSchema, {
      type: 1, // text type
      text: textContent,
    });

    const response = create(WorkReportResponseSchema, {
      ID: taskId,
      IsError: false,
      Meta: {},
      contents: [mcpContent],
    });

    // Send reply via WebSocket
    if (wsService.value) {
      wsService.value.sendWorkReportReply(originalRequest, response);
    }

    // Mark task as answered and store confirmation info
    taskMessage.isAnswered = true;
    taskMessage.response = response;
    taskMessage.replyText = confirmationText;
    taskMessage.repliedAt = new Date();
    taskMessage.repliedByCurrentUser = true;
    forgetResetTimeoutFor(taskId);
    NotificationService.confirmationSent();
  }

  function clearMessages() {
    messages.value = [];
    lastResetTimeoutSent.clear();
  }

  function setConnectionError(error: string | null) {
    connectionError.value = error;
  }

  function setNickname(nickname: string) {
    userNickname.value = nickname;
    localStorage.setItem('user-nickname', nickname);

    // If connected, update nickname on server immediately
    if (wsService.value && isConnected.value) {
      wsService.value.updateNickname(nickname);
    }
  }

  function loadNickname() {
    const saved = localStorage.getItem('user-nickname');
    if (saved) {
      userNickname.value = saved;
    } else {
      // Generate default nickname
      const defaultNickname = generateDefaultNickname();
      setNickname(defaultNickname);
    }
  }

  function generateDefaultNickname(): string {
    const adjectives = ['聪明的', '勤奋的', '友善的', '活跃的', '创新的', '专业的'];
    const nouns = ['开发者', '用户', '助手', '伙伴', '同事', '朋友'];

    const adjective = adjectives[Math.floor(Math.random() * adjectives.length)];
    const noun = nouns[Math.floor(Math.random() * nouns.length)];
    const number = Math.floor(Math.random() * 1000);

    return `${adjective}${noun}${number}`;
  }

  function handleUserLoginResponse(message: WebsocketMessage) {
    if (message.UserLoginResponse) {
      const response = message.UserLoginResponse;
      if (response.success) {
        currentClientId.value = response.clientId;
        wsService.value?.setClientId(response.clientId);
        console.log('User login successful, client ID:', response.clientId);
        // Request online users after successful login
        requestOnlineUsers();
      } else {
        console.error('User login failed:', response.errorMessage);
      }
    }
  }

  function handleGetOnlineUsersResponse(message: WebsocketMessage) {
    if (message.GetOnlineUsersResponse) {
      const allUsers = message.GetOnlineUsersResponse.onlineUsers || [];
      // Filter out current user
      onlineUsers.value = allUsers.filter((user) => user.clientId !== currentClientId.value);
      console.log('Updated online users:', onlineUsers.value.length);
    }
  }

  function handleChatMessageNotification(message: WebsocketMessage) {
    if (message.ChatMessageNotification?.chatMessage) {
      const chatMsg = message.ChatMessageNotification.chatMessage;
      const chatUserId = chatMsg.senderClientId;

      // Store in protobuf chat messages
      if (!protoChatMessages.value.has(chatUserId)) {
        protoChatMessages.value.set(chatUserId, []);
      }

      const userProtoChatMessages = protoChatMessages.value.get(chatUserId)!;
      userProtoChatMessages.push(chatMsg);

      console.log(`Received chat message from ${chatMsg.senderNickname}: ${chatMsg.content}`);
      NotificationService.questionReceived(); // Reuse notification for chat messages
    }
  }

  function requestOnlineUsers() {
    if (wsService.value) {
      wsService.value.getOnlineUsers();
    }
  }

  function sendChatMessage(receiverClientId: string, content: string) {
    if (wsService.value && currentClientId.value) {
      wsService.value.sendChatMessage(receiverClientId, content);

      // Add message to local protobuf chat history
      if (!protoChatMessages.value.has(receiverClientId)) {
        protoChatMessages.value.set(receiverClientId, []);
      }

      const userProtoChatMessages = protoChatMessages.value.get(receiverClientId)!;
      const localMessage = create(ChatMessageSchema, {
        messageId: `local-${Date.now()}`,
        senderClientId: currentClientId.value,
        senderNickname: userNickname.value || 'Me',
        receiverClientId: receiverClientId,
        receiverNickname: '',
        content: content,
        sentAt: BigInt(Math.floor(Date.now() / 1000)),
      });
      userProtoChatMessages.push(localMessage);
    }
  }

  function setActiveChatUser(clientId: string | null) {
    activeChatUser.value = clientId;
  }

  function getChatMessages(clientId: string): ProtoChatMessage[] {
    return protoChatMessages.value.get(clientId) || [];
  }

  function handleUserConnectionStatusNotification(message: WebsocketMessage) {
    console.log('Received UserConnectionStatusNotification:', message);

    if (message.UserConnectionStatusNotification) {
      const notification = message.UserConnectionStatusNotification;
      const user = notification.user;
      const status = notification.status;

      console.log(`Processing user connection status: ${status} for user:`, user);

      if (status === 'connected') {
        // Add user to online users list if not already present
        const existingUserIndex = onlineUsers.value.findIndex((u) => u.clientId === user?.clientId);
        if (existingUserIndex === -1 && user && user.clientId !== currentClientId.value) {
          onlineUsers.value.push(user);
          console.log(`✅ User ${user.nickname} (${user.clientId}) added to online users list`);
        } else {
          console.log(
            `⚠️ User ${user?.nickname} (${user?.clientId}) already in list or is current user`,
          );
        }
      } else if (status === 'disconnected') {
        // Remove user from online users list
        const userIndex = onlineUsers.value.findIndex((u) => u.clientId === user?.clientId);
        if (userIndex !== -1) {
          const disconnectedUser = onlineUsers.value[userIndex];
          onlineUsers.value.splice(userIndex, 1);
          console.log(
            `✅ User ${disconnectedUser?.nickname} (${disconnectedUser?.clientId}) removed from online users list`,
          );

          // Close chat dialog if it's open for this user
          if (activeChatUser.value === user?.clientId) {
            setActiveChatUser(null);
            console.log(`✅ Closed chat dialog for disconnected user ${user?.clientId}`);
          }
        } else {
          console.log(
            `⚠️ User ${user?.nickname} (${user?.clientId}) not found in online users list`,
          );
        }
      }
    } else {
      console.error('UserConnectionStatusNotification missing notification data');
    }
  }

  /**
   * Tell the server the user is active on a pending request so it restarts the
   * inactivity timeout instead of expiring the request while they type.
   *
   * [force] bypasses the 1s keystroke throttle but keeps a small floor, so a
   * burst of clicks still collapses into one frame.
   */
  function touchUserActivity(requestId: string, options: { force?: boolean } = {}) {
    if (!requestId) return;

    const message = messages.value.find((msg) => msg.id === requestId);
    if (!message || message.isAnswered || message.isCancelled) return;

    const force = options.force === true;
    const now = Date.now();
    const lastSent = lastResetTimeoutSent.get(requestId);
    if (lastSent !== undefined) {
      const minInterval = force ? RESET_TIMEOUT_FORCE_FLOOR_MS : RESET_TIMEOUT_THROTTLE_MS;
      if (now - lastSent < minInterval) return;
    }

    const service = wsService.value;
    if (!service || !service.isConnected()) return;

    lastResetTimeoutSent.set(requestId, now);
    service.sendResetTimeout(requestId);
  }

  /** Drop throttle bookkeeping for requests we no longer wait on. */
  function forgetResetTimeoutFor(requestId: string) {
    lastResetTimeoutSent.delete(requestId);
  }

  /** 用户点击刷新按钮：让服务器把倒计时重置为当前时间加配置时长。 */
  function extendRequestTimeout(requestId: string) {
    if (!requestId) return;
    const message = messages.value.find((msg) => msg.id === requestId);
    if (!message || message.isAnswered || message.isCancelled) return;
    const service = wsService.value;
    if (!service || !service.isConnected()) return;
    service.sendResetTimeout(requestId, timeoutExtensionSeconds.value);
  }

  /** 服务器权威截止时间更新：多端都使用同一个 expiresAt 渲染倒计时。 */
  function handleRequestTimeoutUpdated(message: WebsocketMessage) {
    const notification = message.RequestTimeoutUpdatedNotification;
    if (!notification) return;
    const existing = messages.value.find((msg) => msg.id === notification.requestId);
    if (!existing || existing.isAnswered || existing.isCancelled) return;
    existing.expiresAt = new Date(Number(notification.expiresAt));
    if (notification.inactivityTimeout > 0) {
      existing.timeout = notification.inactivityTimeout;
    }
  }

  function setTimeoutExtensionSeconds(seconds: number) {
    const clamped = Math.min(1800, Math.max(30, Math.round(seconds)));
    timeoutExtensionSeconds.value = clamped;
    localStorage.setItem('timeout-extension-seconds', String(clamped));
  }

  /**
   * Handle a ResetTimeoutResponse. The server only replies when the reset had
   * no effect, i.e. the request is no longer pending on its side.
   */
  function handleResetTimeoutResponse(message: WebsocketMessage) {
    const response = message.ResetTimeoutResponse;
    if (!response || response.Success) return;
    // The cancellation/reply notification that accompanies this reconciles the
    // message state, so only the throttle entry needs dropping here.
    lastResetTimeoutSent.delete(response.RequestId);
  }

  return {
    // State
    messages: sortedMessages,
    isConnected,
    isConnecting,
    connectionError,
    userToken,
    userNickname,
    onlineUsers,
    activeChatUser,
    currentClientId,
    timeoutExtensionSeconds,

    // Computed
    pendingQuestions,
    pendingTasks,

    // Actions
    initializeWebSocket,
    disconnect,
    replyToQuestion,
    confirmTask,
    clearMessages,
    setConnectionError,
    setNickname,
    loadNickname,
    requestOnlineUsers,
    sendChatMessage,
    setActiveChatUser,
    getChatMessages,
    touchUserActivity,
    extendRequestTimeout,
    setTimeoutExtensionSeconds,
    forgetResetTimeoutFor,
    handleResetTimeoutResponse,
  };
});

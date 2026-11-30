package service

import (
	"testing"
	"time"

	agentassistproto "github.com/yangjuncode/agentassistant/agentassistproto"
)

// pendingAskQuestionFor registers a client with token, then broadcasts a
// pending AskQuestion so that handleResetTimeout has something to reset.
func pendingAskQuestionFor(t *testing.T, broadcaster *Broadcaster, client *WebClient, requestID, token string) chan struct{} {
	t.Helper()
	return pendingAskQuestionForTimeout(t, broadcaster, client, requestID, token, 600)
}

func pendingAskQuestionForTimeout(t *testing.T, broadcaster *Broadcaster, client *WebClient, requestID, token string, timeout int) chan struct{} {
	t.Helper()

	broadcaster.RegisterClient(client)
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) && broadcaster.GetClientCount() == 0 {
		time.Sleep(time.Millisecond)
	}

	timeoutState := NewRequestTimeoutState(
		time.Now(),
		time.Duration(timeout)*requestTimeoutUnit,
		timeout,
		requestAbsoluteLifetime,
	)
	resetChan := broadcaster.BroadcastToToken(&agentassistproto.WebsocketMessage{
		Cmd: "AskQuestion",
		AskQuestionRequest: &agentassistproto.AskQuestionRequest{
			ID:        requestID,
			UserToken: token,
			Request:   &agentassistproto.McpAskQuestionRequest{Question: "q", Timeout: int32(timeout)},
		},
	}, token, make(chan *WebResponse, 1), timeoutState)
	waitPending(t, broadcaster, requestID)

	// The broadcast lands in SendChan; drop it so that later reads only see
	// frames produced by the handler under test.
	select {
	case <-client.SendChan:
	case <-time.After(time.Second):
		t.Fatalf("broadcast frame for %s never reached the client", requestID)
	}

	return resetChan
}

// drainReset drains a reset signal, reporting whether one was queued.
func drainReset(ch chan struct{}) bool {
	select {
	case <-ch:
		return true
	default:
		return false
	}
}

// TestHandleResetTimeout_SuccessHasNoDirectResponse checks that a successful
// reset never gets a ResetTimeoutResponse. A RequestTimeoutUpdated broadcast is
// allowed (and expected when the expiry moves); it is not a direct response.
func TestHandleResetTimeout_SuccessHasNoDirectResponse(t *testing.T) {
	broadcaster := NewBroadcaster()
	client := NewWebClient("client-a")
	client.SetToken("token-a")

	resetChan := pendingAskQuestionFor(t, broadcaster, client, "req-1", "token-a")

	h := NewWebSocketHandler(broadcaster, "test")
	h.handleResetTimeout(client, &agentassistproto.WebsocketMessage{
		Cmd:                 "ResetTimeout",
		ResetTimeoutRequest: &agentassistproto.ResetTimeoutRequest{RequestId: "req-1"},
	})

	if !drainReset(resetChan) {
		t.Fatal("successful reset must signal the waiting RPC")
	}
	select {
	case msg := <-client.SendChan:
		if msg.Cmd == "ResetTimeoutResponse" {
			t.Fatal("successful reset must not send a ResetTimeoutResponse")
		}
		if msg.Cmd != "RequestTimeoutUpdated" {
			t.Fatalf("unexpected frame after successful reset: %q", msg.Cmd)
		}
	case <-time.After(50 * time.Millisecond):
		// 若本次活动没有让截止时间前进，不会有任何下游帧，这也是合法路径。
	}
}

// TestHandleResetTimeout_FailureIsReported checks that a reset which has no
// effect is reported back, so clients learn their request is gone.
func TestHandleResetTimeout_FailureIsReported(t *testing.T) {
	broadcaster := NewBroadcaster()
	client := NewWebClient("client-b")
	client.SetToken("token-b")

	pendingAskQuestionFor(t, broadcaster, client, "req-2", "token-b")

	h := NewWebSocketHandler(broadcaster, "test")

	cases := map[string]struct {
		requestID string
		message   *agentassistproto.WebsocketMessage
	}{
		"unknown request id": {
			requestID: "no-such-request",
			message: &agentassistproto.WebsocketMessage{
				Cmd:                 "ResetTimeout",
				ResetTimeoutRequest: &agentassistproto.ResetTimeoutRequest{RequestId: "no-such-request"},
			},
		},
		"empty request id": {
			message: &agentassistproto.WebsocketMessage{
				Cmd:                 "ResetTimeout",
				ResetTimeoutRequest: &agentassistproto.ResetTimeoutRequest{},
			},
		},
		"legacy StrParam fallback for unknown id": {
			requestID: "also-unknown",
			message: &agentassistproto.WebsocketMessage{
				Cmd:      "ResetTimeout",
				StrParam: "also-unknown",
			},
		},
	}

	for name, tc := range cases {
		t.Run(name, func(t *testing.T) {
			h.handleResetTimeout(client, tc.message)

			select {
			case msg := <-client.SendChan:
				if msg.Cmd != "ResetTimeoutResponse" {
					t.Fatalf("expected ResetTimeoutResponse, got %q", msg.Cmd)
				}
				if msg.ResetTimeoutResponse == nil {
					t.Fatal("ResetTimeoutResponse payload missing")
				}
				if msg.ResetTimeoutResponse.Success {
					t.Fatal("failure must be reported as Success=false")
				}
				if msg.ResetTimeoutResponse.RequestId != tc.requestID {
					t.Fatalf("expected request id %q, got %q",
						tc.requestID, msg.ResetTimeoutResponse.RequestId)
				}
			case <-time.After(time.Second):
				t.Fatal("failed reset must send a ResetTimeoutResponse")
			}
		})
	}
}

// TestHandleResetTimeout_LegacyStrParamSucceeds keeps the old client shape
// working: request id carried only in StrParam.
func TestHandleResetTimeout_LegacyStrParamSucceeds(t *testing.T) {
	broadcaster := NewBroadcaster()
	client := NewWebClient("client-c")
	client.SetToken("token-c")

	resetChan := pendingAskQuestionFor(t, broadcaster, client, "req-3", "token-c")

	h := NewWebSocketHandler(broadcaster, "test")
	h.handleResetTimeout(client, &agentassistproto.WebsocketMessage{
		Cmd:      "ResetTimeout",
		StrParam: "req-3",
	})

	if !drainReset(resetChan) {
		t.Fatal("legacy StrParam reset must signal the waiting RPC")
	}
}

// TestHandleResetTimeout_RejectsForeignToken checks the handler passes the
// client token through, so a different user cannot keep a request alive.
func TestHandleResetTimeout_RejectsForeignToken(t *testing.T) {
	broadcaster := NewBroadcaster()
	owner := NewWebClient("owner")
	owner.SetToken("owner-token")
	other := NewWebClient("other")
	other.SetToken("other-token")

	resetChan := pendingAskQuestionFor(t, broadcaster, owner, "req-4", "owner-token")

	h := NewWebSocketHandler(broadcaster, "test")
	h.handleResetTimeout(other, &agentassistproto.WebsocketMessage{
		Cmd:                 "ResetTimeout",
		ResetTimeoutRequest: &agentassistproto.ResetTimeoutRequest{RequestId: "req-4"},
	})

	if drainReset(resetChan) {
		t.Fatal("a foreign token must not reset the timer")
	}
	select {
	case msg := <-other.SendChan:
		if msg.ResetTimeoutResponse == nil || msg.ResetTimeoutResponse.Success {
			t.Fatalf("expected Success=false, got %+v", msg.ResetTimeoutResponse)
		}
	case <-time.After(time.Second):
		t.Fatal("rejected reset must be reported to the caller")
	}
}

// TestHandleResetTimeout_ManualExtensionBroadcastsExpiry verifies the refresh
// button path: the server applies the client-provided extension and broadcasts
// the authoritative expiry to every client with the same token.
func TestHandleResetTimeout_ManualExtensionBroadcastsExpiry(t *testing.T) {
	broadcaster := NewBroadcaster()
	client := NewWebClient("client-manual")
	client.SetToken("token-manual")

	resetChan := pendingAskQuestionForTimeout(t, broadcaster, client, "req-manual", "token-manual", 1)

	h := NewWebSocketHandler(broadcaster, "test")
	before := time.Now()
	h.handleResetTimeout(client, &agentassistproto.WebsocketMessage{
		Cmd: "ResetTimeout",
		ResetTimeoutRequest: &agentassistproto.ResetTimeoutRequest{
			RequestId:       "req-manual",
			ExtendBySeconds: 180,
		},
	})

	if !drainReset(resetChan) {
		t.Fatal("manual extension must signal the waiting RPC")
	}

	broadcaster.mu.RLock()
	req := broadcaster.pendingRequests["req-manual"]
	broadcaster.mu.RUnlock()
	if req == nil || req.TimeoutState == nil {
		t.Fatal("pending request timeout state missing")
	}
	expiresAt, _, _ := req.TimeoutState.Snapshot()
	if expiresAt.Before(before.Add(170 * time.Second)) {
		t.Fatalf("manual extension did not move expiry near now+180s: before=%s expires=%s", before, expiresAt)
	}

	select {
	case msg := <-client.SendChan:
		if msg.Cmd != "RequestTimeoutUpdated" {
			t.Fatalf("expected RequestTimeoutUpdated, got %q", msg.Cmd)
		}
		notification := msg.RequestTimeoutUpdatedNotification
		if notification == nil {
			t.Fatal("RequestTimeoutUpdated payload missing")
		}
		if notification.RequestId != "req-manual" || notification.MessageType != "AskQuestion" {
			t.Fatalf("unexpected notification identity: %+v", notification)
		}
		if !notification.ManualExtension || notification.LastExtensionSeconds != 180 {
			t.Fatalf("manual extension metadata incorrect: %+v", notification)
		}
		if notification.ExpiresAt != req.TimeoutState.ExpiresAtUnixMilli() {
			t.Fatalf("broadcast expiry %d does not match authoritative state %d",
				notification.ExpiresAt, req.TimeoutState.ExpiresAtUnixMilli())
		}
	case <-time.After(time.Second):
		t.Fatal("manual extension must broadcast the updated expiry")
	}
}

// TestManualExtensionIsNotShortenedByActivity ensures the server never moves
// the expiry backwards: once the user explicitly extended the deadline, normal
// typing activity with a much shorter original timeout must not reduce it.
func TestManualExtensionIsNotShortenedByActivity(t *testing.T) {
	broadcaster := NewBroadcaster()
	client := NewWebClient("client-no-shorten")
	client.SetToken("token-no-shorten")

	resetChan := pendingAskQuestionForTimeout(t, broadcaster, client, "req-no-shorten", "token-no-shorten", 1)

	if !broadcaster.ExtendRequestTimeout("req-no-shorten", "token-no-shorten", 900) {
		t.Fatal("manual extension rejected")
	}
	drainReset(resetChan)

	broadcaster.mu.RLock()
	req := broadcaster.pendingRequests["req-no-shorten"]
	broadcaster.mu.RUnlock()
	extendedExpiry, _, _ := req.TimeoutState.Snapshot()

	// 原 timeout 只有 1 秒；若普通活动错误地“重置为完整原 timeout”，截止时间
	// 会被缩回到近处。正确行为是保持更晚的手动续期截止时间。
	if !broadcaster.ResetRequestTimeout("req-no-shorten", "token-no-shorten") {
		t.Fatal("activity reset rejected")
	}
	if drainReset(resetChan) {
		t.Fatal("activity that does not move the expiry forward must not wake the RPC")
	}
	currentExpiry, _, _ := req.TimeoutState.Snapshot()
	if !currentExpiry.Equal(extendedExpiry) {
		t.Fatalf("activity shortened expiry: extended=%s current=%s", extendedExpiry, currentExpiry)
	}

	// 清掉手动续期广播，避免影响其他断言/测试进程日志。
	select {
	case <-client.SendChan:
	case <-time.After(time.Second):
		t.Fatal("expected manual extension broadcast")
	}
}

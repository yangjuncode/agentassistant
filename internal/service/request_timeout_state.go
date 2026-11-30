package service

import (
	"sync"
	"time"
)

// RequestTimeoutState 是待处理请求的共享计时状态。它由广播器在收到用户活动
// 或手动续期时更新，由等待 RPC 的 goroutine 读取并驱动真正的定时器；因此
// 即使多个客户端同时操作，也只有一个权威截止时间。
type RequestTimeoutState struct {
	mu sync.Mutex

	expiresAt         time.Time
	absoluteExpiresAt time.Time
	inactivity        time.Duration
	inactivitySeconds int
	version           uint64
}

// NewRequestTimeoutState 创建请求的初始计时状态。初始截止时间和后续续期都
// 会被 absoluteLifetime 截断，避免请求被无限保活。
func NewRequestTimeoutState(
	now time.Time,
	inactivity time.Duration,
	inactivitySeconds int,
	absoluteLifetime time.Duration,
) *RequestTimeoutState {
	absoluteExpiresAt := now.Add(absoluteLifetime)
	expiresAt := now.Add(inactivity)
	if expiresAt.After(absoluteExpiresAt) {
		expiresAt = absoluteExpiresAt
	}
	return &RequestTimeoutState{
		expiresAt:         expiresAt,
		absoluteExpiresAt: absoluteExpiresAt,
		inactivity:        inactivity,
		inactivitySeconds: inactivitySeconds,
	}
}

// Snapshot 返回当前权威截止时间、绝对截止时间和版本号。
func (s *RequestTimeoutState) Snapshot() (time.Time, time.Time, uint64) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.expiresAt, s.absoluteExpiresAt, s.version
}

// InactivitySeconds 返回请求原始的无活动 timeout（秒）。
func (s *RequestTimeoutState) InactivitySeconds() int {
	return s.inactivitySeconds
}

// ResetActivity 按请求原始 timeout 从 now 重新计算无活动窗口。若手动续期已经
// 给出了更晚的截止时间，普通活动不会把它缩短。
func (s *RequestTimeoutState) ResetActivity(now time.Time) bool {
	return s.extendTo(now.Add(s.inactivity))
}

// ExtendManual 实现刷新按钮语义：把倒计时重置为 now+extension。若当前截止
// 时间已经更晚，则保持较晚时间，避免用户点击反而缩短等待时间。
func (s *RequestTimeoutState) ExtendManual(now time.Time, extension time.Duration) bool {
	return s.extendTo(now.Add(extension))
}

func (s *RequestTimeoutState) extendTo(target time.Time) bool {
	s.mu.Lock()
	defer s.mu.Unlock()

	if target.After(s.absoluteExpiresAt) {
		target = s.absoluteExpiresAt
	}
	if !target.After(s.expiresAt) {
		return false
	}
	s.expiresAt = target
	s.version++
	return true
}

// ExpiresAtUnixMilli 返回当前权威截止时间的 UTC 毫秒时间戳。
func (s *RequestTimeoutState) ExpiresAtUnixMilli() int64 {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.expiresAt.UnixMilli()
}

// AbsoluteExpiresAtUnixMilli 返回绝对生存期截止时间的 UTC 毫秒时间戳。
func (s *RequestTimeoutState) AbsoluteExpiresAtUnixMilli() int64 {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.absoluteExpiresAt.UnixMilli()
}

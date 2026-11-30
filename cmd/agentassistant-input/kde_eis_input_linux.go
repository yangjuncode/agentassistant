//go:build linux

package main

/*
#cgo pkg-config: libei-1.0
#cgo LDFLAGS: -ldl
#include <libei.h>
#include <dlfcn.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

enum {
	AGENTASSISTANT_EIS_OK = 0,
	AGENTASSISTANT_EIS_UNAVAILABLE = 1,
	AGENTASSISTANT_EIS_UNCERTAIN = 2
};

#define AGENTASSISTANT_EI_DEVICE_CAP_TEXT (1 << 6)

typedef void (*AgentAssistantEITextUTF8WithLength)(struct ei_device *, const char *, size_t);

static AgentAssistantEITextUTF8WithLength agentassistant_ei_text_utf8_with_length(void) {
	return (AgentAssistantEITextUTF8WithLength)dlsym(RTLD_DEFAULT, "ei_device_text_utf8_with_length");
}

typedef struct {
	struct ei *ei;
	struct ei_device *device;
	bool resumed;
	bool pong;
	bool failed;
} AgentAssistantEIState;

static int64_t agentassistant_ei_now_ms(void) {
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static void agentassistant_ei_error(char *errbuf, size_t errlen, const char *message) {
	if (errbuf == NULL || errlen == 0) {
		return;
	}
	snprintf(errbuf, errlen, "%s", message);
}

static void agentassistant_ei_drain_events(AgentAssistantEIState *state) {
	struct ei_event *event;
	while ((event = ei_get_event(state->ei)) != NULL) {
		switch (ei_event_get_type(event)) {
		case EI_EVENT_SEAT_ADDED: {
			struct ei_seat *seat = ei_event_get_seat(event);
			if (ei_seat_has_capability(seat, AGENTASSISTANT_EI_DEVICE_CAP_TEXT)) {
				ei_seat_bind_capabilities(seat, AGENTASSISTANT_EI_DEVICE_CAP_TEXT, NULL);
			}
			break;
		}
		case EI_EVENT_DEVICE_ADDED: {
			struct ei_device *device = ei_event_get_device(event);
			if (ei_device_has_capability(device, AGENTASSISTANT_EI_DEVICE_CAP_TEXT)) {
				state->device = device;
			}
			break;
		}
		case EI_EVENT_DEVICE_RESUMED: {
			struct ei_device *device = ei_event_get_device(event);
			if (ei_device_has_capability(device, AGENTASSISTANT_EI_DEVICE_CAP_TEXT)) {
				state->device = device;
				state->resumed = true;
			}
			break;
		}
		case EI_EVENT_PONG:
			state->pong = true;
			break;
		case EI_EVENT_DISCONNECT:
			state->failed = true;
			break;
		default:
			break;
		}
		ei_event_unref(event);
	}
}

static bool agentassistant_ei_pump_until(
	AgentAssistantEIState *state,
	const bool *done,
	int timeout_ms,
	char *errbuf,
	size_t errlen
) {
	int64_t deadline = agentassistant_ei_now_ms() + timeout_ms;
	while (!*done && !state->failed) {
		ei_dispatch(state->ei);
		agentassistant_ei_drain_events(state);
		if (*done || state->failed) {
			break;
		}
		int64_t remaining = deadline - agentassistant_ei_now_ms();
		if (remaining <= 0) {
			break;
		}
		struct pollfd pfd = {.fd = ei_get_fd(state->ei), .events = POLLIN};
		int result = poll(&pfd, 1, (int)remaining);
		if (result < 0) {
			agentassistant_ei_error(errbuf, errlen, "等待 KWin EIS 事件失败");
			return false;
		}
	}
	if (state->failed) {
		agentassistant_ei_error(errbuf, errlen, "KWin EIS 连接已断开");
		return false;
	}
	if (!*done) {
		agentassistant_ei_error(errbuf, errlen, "等待 KWin EIS 设备超时");
		return false;
	}
	return true;
}

static bool agentassistant_ei_flush(AgentAssistantEIState *state, char *errbuf, size_t errlen) {
	state->pong = false;
	struct ei_ping *ping = ei_new_ping(state->ei);
	if (ping == NULL) {
		agentassistant_ei_error(errbuf, errlen, "创建 KWin EIS ping 失败");
		return false;
	}
	ei_ping(ping);
	ei_ping_unref(ping);
	return agentassistant_ei_pump_until(state, &state->pong, 600, errbuf, errlen);
}

static bool agentassistant_ei_send_text(
	AgentAssistantEIState *state,
	AgentAssistantEITextUTF8WithLength text_utf8_with_length,
	const unsigned char *text,
	size_t length,
	char *errbuf,
	size_t errlen
) {
	size_t offset = 0;
	while (offset < length) {
		size_t remaining = length - offset;
		size_t chunk = remaining < 192 ? remaining : 192;
		while (chunk > 1 && offset + chunk < length && (text[offset + chunk] & 0xc0) == 0x80) {
			chunk--;
		}
		text_utf8_with_length(state->device, (const char *)(text + offset), chunk);
		ei_device_frame(state->device, ei_now(state->ei));
		offset += chunk;
		if (!agentassistant_ei_flush(state, errbuf, errlen)) {
			return false;
		}
	}
	return true;
}

static int agentassistant_kwin_type_text(
	int fd,
	const unsigned char *text,
	size_t length,
	char *errbuf,
	size_t errlen
) {
	if (length == 0) {
		close(fd);
		return AGENTASSISTANT_EIS_OK;
	}
	if (text == NULL) {
		agentassistant_ei_error(errbuf, errlen, "输入文本为空指针");
		close(fd);
		return AGENTASSISTANT_EIS_UNCERTAIN;
	}

	struct ei *ei = ei_new_sender(NULL);
	if (ei == NULL) {
		agentassistant_ei_error(errbuf, errlen, "创建 libei 客户端失败");
		close(fd);
		return AGENTASSISTANT_EIS_UNAVAILABLE;
	}
	ei_configure_name(ei, "agentassistant-input");
	int setup_result = ei_setup_backend_fd(ei, fd);
	if (setup_result < 0) {
		agentassistant_ei_error(errbuf, errlen, "连接 KWin EIS 失败");
		ei_unref(ei);
		return AGENTASSISTANT_EIS_UNAVAILABLE;
	}

	AgentAssistantEIState state = {.ei = ei};
	if (!agentassistant_ei_pump_until(&state, &state.resumed, 1200, errbuf, errlen) ||
		state.device == NULL ||
		!ei_device_has_capability(state.device, AGENTASSISTANT_EI_DEVICE_CAP_TEXT)) {
		if (errbuf != NULL && errlen > 0 && errbuf[0] == '\0') {
			agentassistant_ei_error(errbuf, errlen, "KWin EIS 不提供 UTF-8 文本输入设备");
		}
		ei_unref(ei);
		return AGENTASSISTANT_EIS_UNAVAILABLE;
	}

	AgentAssistantEITextUTF8WithLength text_utf8_with_length = agentassistant_ei_text_utf8_with_length();
	if (text_utf8_with_length == NULL) {
		agentassistant_ei_error(errbuf, errlen, "libei 版本不支持 UTF-8 文本输入");
		ei_unref(ei);
		return AGENTASSISTANT_EIS_UNAVAILABLE;
	}

	ei_device_start_emulating(state.device, 1);
	bool sent = agentassistant_ei_send_text(&state, text_utf8_with_length, text, length, errbuf, errlen);
	ei_device_stop_emulating(state.device);
	ei_dispatch(ei);
	if (sent && !agentassistant_ei_flush(&state, errbuf, errlen)) {
		sent = false;
	}
	ei_unref(ei);
	if (!sent) {
		if (errbuf != NULL && errlen > 0 && errbuf[0] == '\0') {
			agentassistant_ei_error(errbuf, errlen, "KWin EIS 文本输入未完成");
		}
		return AGENTASSISTANT_EIS_UNCERTAIN;
	}
	return AGENTASSISTANT_EIS_OK;
}
*/
import "C"

import (
	"context"
	"errors"
	"fmt"
	"log"
	"os"
	"strings"
	"time"
	"unicode/utf8"
	"unsafe"

	"github.com/godbus/dbus/v5"
)

func isKDEPlasmaSession() bool {
	desktop := strings.ToLower(os.Getenv("XDG_CURRENT_DESKTOP"))
	return strings.Contains(desktop, "kde") || os.Getenv("KDE_SESSION_VERSION") != ""
}

func isKDEWaylandSession() bool {
	if !isKDEPlasmaSession() {
		return false
	}
	sessionType := strings.ToLower(os.Getenv("XDG_SESSION_TYPE"))
	if sessionType == "wayland" {
		return true
	}
	return sessionType == "" && os.Getenv("WAYLAND_DISPLAY") != ""
}

func connectKDEEIS(ctx context.Context) (dbus.UnixFD, int32, *dbus.Conn, error) {
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		return 0, 0, nil, fmt.Errorf("连接会话 D-Bus: %w", err)
	}
	if !conn.SupportsUnixFDs() {
		conn.Close()
		return 0, 0, nil, errors.New("D-Bus 连接不支持文件描述符传递")
	}

	object := conn.Object("org.kde.KWin", dbus.ObjectPath("/org/kde/KWin/EIS/RemoteDesktop"))
	var fd dbus.UnixFD
	var cookie int32
	err = object.CallWithContext(
		ctx, "org.kde.KWin.EIS.RemoteDesktop.connectToEIS", 0, int32(1),
	).Store(&fd, &cookie)
	if err != nil {
		conn.Close()
		return 0, 0, nil, fmt.Errorf("连接 KWin EIS: %w", err)
	}
	return fd, cookie, conn, nil
}

func tryKDEWaylandTextInput(text string) (bool, error) {
	if !isKDEWaylandSession() {
		return false, nil
	}
	if text == "" {
		return true, nil
	}
	if !utf8.ValidString(text) {
		return false, nil
	}

	ctx, cancel := context.WithTimeout(context.Background(), 900*time.Millisecond)
	defer cancel()
	fd, cookie, conn, err := connectKDEEIS(ctx)
	if err != nil {
		log.Printf("KDE Wayland 直接输入不可用，回退到剪贴板粘贴: %v", err)
		return false, nil
	}
	defer func() {
		disconnectCtx, disconnectCancel := context.WithTimeout(context.Background(), 200*time.Millisecond)
		defer disconnectCancel()
		object := conn.Object("org.kde.KWin", dbus.ObjectPath("/org/kde/KWin/EIS/RemoteDesktop"))
		_ = object.CallWithContext(
			disconnectCtx, "org.kde.KWin.EIS.RemoteDesktop.disconnect", 0, cookie,
		).Err
		conn.Close()
	}()

	textBytes := C.CBytes([]byte(text))
	defer C.free(textBytes)
	errbuf := make([]byte, 256)
	status := C.agentassistant_kwin_type_text(
		C.int(fd),
		(*C.uchar)(textBytes),
		C.size_t(len(text)),
		(*C.char)(unsafe.Pointer(&errbuf[0])),
		C.size_t(len(errbuf)),
	)
	if status == C.AGENTASSISTANT_EIS_OK {
		return true, nil
	}
	message := strings.TrimRight(string(errbuf), "\x00")
	if message == "" {
		message = "未知错误"
	}
	if status == C.AGENTASSISTANT_EIS_UNAVAILABLE {
		log.Printf("KDE Wayland 直接输入不可用，回退到剪贴板粘贴: %s", message)
		return false, nil
	}
	return true, fmt.Errorf("KDE Wayland 直接输入: %s", message)
}

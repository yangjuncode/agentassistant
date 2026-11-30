//go:build linux

package main

import (
	"errors"
	"reflect"
	"testing"
)

func withInputTestHooks(t *testing.T) {
	t.Helper()
	oldDirect := inputTextViaKDEWayland
	oldRead := readClipboard
	oldWrite := writeClipboard
	oldPaste := sendPaste
	t.Cleanup(func() {
		inputTextViaKDEWayland = oldDirect
		readClipboard = oldRead
		writeClipboard = oldWrite
		sendPaste = oldPaste
	})
}

func TestInputTextPrefersKDEWaylandDirectInput(t *testing.T) {
	withInputTestHooks(t)
	wantErr := errors.New("direct input failed")
	var directText string
	inputTextViaKDEWayland = func(text string) (bool, error) {
		directText = text
		return true, wantErr
	}
	readClipboard = func() (string, error) {
		t.Fatal("KDE Wayland 直接输入时不应读取剪贴板")
		return "", nil
	}
	writeClipboard = func(string) error {
		t.Fatal("KDE Wayland 直接输入时不应写剪贴板")
		return nil
	}
	sendPaste = func() error {
		t.Fatal("KDE Wayland 直接输入时不应发送粘贴快捷键")
		return nil
	}

	err := inputText("中文直输")
	if !errors.Is(err, wantErr) {
		t.Fatalf("inputText error = %v, want %v", err, wantErr)
	}
	if directText != "中文直输" {
		t.Fatalf("direct text = %q", directText)
	}
	if !isKDEWaylandDirectInputError(err) {
		t.Fatalf("inputText error should be marked as KDE Wayland direct input error: %T", err)
	}
}

func TestInputTextFallsBackWhenKDEWaylandUnavailable(t *testing.T) {
	withInputTestHooks(t)
	inputTextViaKDEWayland = func(string) (bool, error) {
		return false, nil
	}
	readClipboard = func() (string, error) {
		return "旧剪贴板", nil
	}
	var writes []string
	writeClipboard = func(text string) error {
		writes = append(writes, text)
		return nil
	}
	pasted := false
	sendPaste = func() error {
		pasted = true
		return nil
	}

	if err := inputText("回退输入"); err != nil {
		t.Fatalf("inputText: %v", err)
	}
	if !pasted {
		t.Fatal("KDE Wayland 不可用时应回退到粘贴")
	}
	if want := []string{"回退输入", "旧剪贴板"}; !reflect.DeepEqual(writes, want) {
		t.Fatalf("clipboard writes = %#v, want %#v", writes, want)
	}
}

func TestIsKDEWaylandSession(t *testing.T) {
	tests := []struct {
		name           string
		desktop        string
		sessionType    string
		waylandDisplay string
		want           bool
	}{
		{name: "KDE Wayland", desktop: "KDE", sessionType: "wayland", waylandDisplay: "wayland-1", want: true},
		{name: "KDE Wayland display only", desktop: "KDE", sessionType: "", waylandDisplay: "wayland-1", want: true},
		{name: "KDE X11", desktop: "KDE", sessionType: "x11", waylandDisplay: "", want: false},
		{name: "GNOME Wayland", desktop: "GNOME", sessionType: "wayland", waylandDisplay: "wayland-1", want: false},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			t.Setenv("XDG_CURRENT_DESKTOP", test.desktop)
			t.Setenv("KDE_SESSION_VERSION", "")
			t.Setenv("XDG_SESSION_TYPE", test.sessionType)
			t.Setenv("WAYLAND_DISPLAY", test.waylandDisplay)
			if got := isKDEWaylandSession(); got != test.want {
				t.Fatalf("isKDEWaylandSession() = %t, want %t", got, test.want)
			}
		})
	}
}

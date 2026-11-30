//go:build linux

package main

import (
	"reflect"
	"testing"
)

func TestSendPasteShortcutSelectsShortcutForActiveWindow(t *testing.T) {
	oldFindExecutable := findExecutable
	oldRunExecutable := runExecutable
	oldExecutableOutput := executableOutput
	t.Cleanup(func() {
		findExecutable = oldFindExecutable
		runExecutable = oldRunExecutable
		executableOutput = oldExecutableOutput
	})

	findExecutable = func(name string) (string, error) {
		if name != "xdotool" {
			t.Fatalf("looked up %q, want xdotool", name)
		}
		return "/usr/bin/xdotool", nil
	}

	tests := []struct {
		name        string
		windowClass string
		shortcut    string
	}{
		{name: "Dolphin embedded terminal", windowClass: "dolphin\n", shortcut: "ctrl+shift+v"},
		{name: "Konsole", windowClass: "konsole\n", shortcut: "ctrl+shift+v"},
		{name: "regular GUI", windowClass: "firefox\n", shortcut: "ctrl+v"},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			executableOutput = func(path string, args ...string) ([]byte, error) {
				if path != "/usr/bin/xdotool" {
					t.Fatalf("command path = %q, want /usr/bin/xdotool", path)
				}
				wantArgs := []string{"getactivewindow", "getwindowclassname"}
				if !reflect.DeepEqual(args, wantArgs) {
					t.Fatalf("window query args = %#v, want %#v", args, wantArgs)
				}
				return []byte(test.windowClass), nil
			}

			var gotArgs []string
			runExecutable = func(path string, args ...string) error {
				gotArgs = append([]string(nil), args...)
				return nil
			}

			if err := sendPasteShortcut(); err != nil {
				t.Fatalf("sendPasteShortcut: %v", err)
			}
			wantArgs := []string{"key", "--clearmodifiers", test.shortcut}
			if !reflect.DeepEqual(gotArgs, wantArgs) {
				t.Fatalf("paste args = %#v, want %#v", gotArgs, wantArgs)
			}
		})
	}
}

func TestIsLinuxTerminalWindowClass(t *testing.T) {
	tests := []struct {
		windowClass string
		want        bool
	}{
		{windowClass: "konsole", want: true},
		{windowClass: "org.kde.konsole", want: true},
		{windowClass: "com.mitchellh.ghostty", want: true},
		{windowClass: "ORG.GNOME.PTYXIS\n", want: true},
		{windowClass: "Alacritty", want: true},
		{windowClass: "dolphin", want: true},
		{windowClass: "firefox", want: false},
		{windowClass: "org.kde.kate", want: false},
		{windowClass: "code", want: false},
	}
	for _, test := range tests {
		t.Run(test.windowClass, func(t *testing.T) {
			if got := isLinuxTerminalWindowClass(test.windowClass); got != test.want {
				t.Fatalf("isLinuxTerminalWindowClass(%q) = %t, want %t", test.windowClass, got, test.want)
			}
		})
	}
}

import 'package:flutter_test/flutter_test.dart';

import 'package:agentassistant/services/system_input_service.dart';

void main() {
  group('SystemInputService.isKDEWaylandSessionEnvironment', () {
    test('识别 KDE Plasma Wayland 会话', () {
      expect(
        SystemInputService.isKDEWaylandSessionEnvironment({
          'XDG_CURRENT_DESKTOP': 'KDE',
          'XDG_SESSION_TYPE': 'wayland',
          'WAYLAND_DISPLAY': 'wayland-1',
        }),
        isTrue,
      );
    });

    test('XDG_SESSION_TYPE 缺失时通过 WAYLAND_DISPLAY 识别', () {
      expect(
        SystemInputService.isKDEWaylandSessionEnvironment({
          'XDG_CURRENT_DESKTOP': 'KDE',
          'WAYLAND_DISPLAY': 'wayland-1',
        }),
        isTrue,
      );
    });

    test('KDE X11 不是 Wayland 会话', () {
      expect(
        SystemInputService.isKDEWaylandSessionEnvironment({
          'XDG_CURRENT_DESKTOP': 'KDE',
          'XDG_SESSION_TYPE': 'x11',
        }),
        isFalse,
      );
    });

    test('GNOME Wayland 不属于 KDE Wayland 直输路径', () {
      expect(
        SystemInputService.isKDEWaylandSessionEnvironment({
          'XDG_CURRENT_DESKTOP': 'GNOME',
          'XDG_SESSION_TYPE': 'wayland',
          'WAYLAND_DISPLAY': 'wayland-1',
        }),
        isFalse,
      );
    });

    test('可以通过 KDE_SESSION_VERSION 识别 KDE 桌面', () {
      expect(
        SystemInputService.isKDEWaylandSessionEnvironment({
          'KDE_SESSION_VERSION': '6',
          'XDG_SESSION_TYPE': 'wayland',
        }),
        isTrue,
      );
    });
  });
}

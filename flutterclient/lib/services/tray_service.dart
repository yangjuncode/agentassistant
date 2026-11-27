import 'dart:async';
import 'dart:io';

import 'package:logger/logger.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:tray_manager/tray_manager.dart';

import 'window_service.dart';

/// Manages system tray icon, tooltip, context menu and blinking state
class TrayService {
  static final TrayService _instance = TrayService._internal();
  factory TrayService() => _instance;
  TrayService._internal();

  final Logger _logger = Logger();

  bool _initialized = false;
  bool _notifierReady = false;
  bool _connected = false;
  int _pendingCount = 0;

  Timer? _blinkTimer;
  bool _blinkOn = false;

  TrayIcon? _trayIcon;
  Image? _currentIcon;
  Menu? _contextMenu;
  final List<MenuItem> _menuItems = [];
  final List<(MenuItem, ListenerId)> _menuItemListeners = [];
  ListenerId? _trayListenerId;

  // Icon asset paths
  static const String _iconGreenPng = 'assets/tray/green.png';
  static const String _iconRedPng = 'assets/tray/red.png';
  static const String _iconGreenBlinkPng = 'assets/tray/green_blink.png';
  static const String _iconRedBlinkPng = 'assets/tray/red_blink.png';

  static const String _iconGreenIco = 'assets/tray/green.ico';
  static const String _iconRedIco = 'assets/tray/red.ico';
  static const String _iconGreenBlinkIco = 'assets/tray/green_blink.ico';
  static const String _iconRedBlinkIco = 'assets/tray/red_blink.ico';

  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<void> initialize() async {
    if (!isDesktop) {
      _logger.d('Tray not initialized: non-desktop platform');
      return;
    }
    if (_initialized) return;

    try {
      try {
        await localNotifier.setup(appName: 'AgentAssistant-flutter');
        _notifierReady = true;
      } catch (e) {
        _notifierReady = false;
        _logger.w('Failed to setup local_notifier: $e');
      }

      if (!TrayManager.instance.isSupported()) {
        _logger.w('System tray is not supported on this platform');
        return;
      }

      final trayIcon = TrayIcon.create();
      if (trayIcon == null) {
        _logger.w('Failed to create native tray icon');
        return;
      }
      _trayIcon = trayIcon;

      _trayListenerId = trayIcon.addListener((event) {
        if (event is TrayIconClickedEvent) {
          // Open context menu on left-click
          _trayIcon?.openContextMenu();
        }
      });

      await _applyIcon();
      await _setToolTip('AgentAssistant-flutter');
      await _setupContextMenu();
      _initialized = true;
      _logger.i('TrayService initialized');
    } catch (e) {
      _logger.w('Failed to initialize tray: $e');
    }
  }

  Future<void> showInfoNotification({
    required String title,
    required String body,
  }) async {
    if (!isDesktop) return;
    if (!_notifierReady) {
      _logger.d('local_notifier not ready; skip info notification');
      return;
    }

    try {
      final notification = LocalNotification(
        title: title,
        body: body,
      );
      notification.show();
    } catch (e) {
      _logger.w('Failed to show info notification: $e');
    }
  }

  Future<void> dispose() async {
    if (!_initialized) return;
    try {
      _cancelBlink();
      if (_trayListenerId != null) {
        _trayIcon?.removeListener(_trayListenerId!);
        _trayListenerId = null;
      }
      _disposeContextMenu();
      _currentIcon?.dispose();
      _currentIcon = null;
      _trayIcon?.dispose();
      _trayIcon = null;
      _initialized = false;
    } catch (e) {
      _logger.w('Error disposing tray: $e');
    }
  }

  Future<void> setConnected(bool connected) async {
    _connected = connected;
    await _applyIcon();
    await _setToolTip(_tooltipText());
  }

  Future<void> setPendingCount(int count) async {
    _pendingCount = count;
    if (_pendingCount > 0) {
      _startBlink();
    } else {
      _cancelBlink();
      await _applyIcon();
    }
    await _setToolTip(_tooltipText());
  }

  // Convenience hooks
  Future<void> onNewMcpMessage() async {
    await setPendingCount(_pendingCount + 1);
  }

  Future<void> onAllMessagesHandled() async {
    await setPendingCount(0);
  }

  // Internal helpers
  String _tooltipText() {
    final status = _connected ? 'Connected' : 'Disconnected';
    final pending = _pendingCount > 0 ? ' | Pending: $_pendingCount' : '';
    return 'AgentAssistant-flutter ($status)$pending';
  }

  void _setIconPath(String iconPath) {
    final trayIcon = _trayIcon;
    if (trayIcon == null) return;

    final icon = ImageAsset.fromAsset(iconPath);
    if (icon == null) {
      _logger.w('Unable to load tray icon asset: $iconPath');
      return;
    }

    trayIcon
      ..icon = icon
      ..setVisible(true);
    _currentIcon?.dispose();
    _currentIcon = icon;
  }

  Future<void> _applyIcon() async {
    if (!isDesktop || _trayIcon == null) return;
    final bool blinking = _pendingCount > 0;
    final bool isWin = Platform.isWindows;

    String iconPath;
    if (_connected) {
      iconPath = blinking
          ? (isWin ? _iconGreenBlinkIco : _iconGreenBlinkPng)
          : (isWin ? _iconGreenIco : _iconGreenPng);
    } else {
      iconPath = blinking
          ? (isWin ? _iconRedBlinkIco : _iconRedBlinkPng)
          : (isWin ? _iconRedIco : _iconRedPng);
    }

    try {
      _setIconPath(iconPath);
    } catch (e) {
      _logger.w('setIcon failed for $iconPath: $e');
    }
  }

  void _startBlink() {
    if (!isDesktop || _trayIcon == null) return;
    if (_blinkTimer != null) return;
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 700), (_) async {
      _blinkOn = !_blinkOn;
      // Toggle between normal and blink variant
      try {
        if (_blinkOn) {
          await _applyIcon();
        } else {
          // alternate to base color without blink
          final isWin = Platform.isWindows;
          final iconPath = _connected
              ? (isWin ? _iconGreenIco : _iconGreenPng)
              : (isWin ? _iconRedIco : _iconRedPng);
          _setIconPath(iconPath);
        }
      } catch (e) {
        _logger.w('Blink toggle failed: $e');
      }
    });
  }

  void _cancelBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _blinkOn = false;
  }

  Future<void> _setToolTip(String text) async {
    try {
      _trayIcon?.setTooltip(text);
    } catch (_) {}
  }

  void _disposeContextMenu() {
    for (final (item, listenerId) in _menuItemListeners) {
      item.removeListener(listenerId);
    }
    _menuItemListeners.clear();
    for (final item in _menuItems) {
      item.dispose();
    }
    _menuItems.clear();
    _contextMenu?.dispose();
    _contextMenu = null;
  }

  Future<void> _setupContextMenu() async {
    final trayIcon = _trayIcon;
    if (trayIcon == null) return;

    try {
      _disposeContextMenu();

      final menu = Menu.create();
      if (menu == null) {
        _logger.w('Failed to create tray context menu');
        return;
      }

      final showItem = MenuItem.createWithLabelAndType(
        'Show Window',
        MenuItemType.normal,
      );
      if (showItem != null) {
        final listenerId = showItem.addListener((event) {
          if (event is MenuItemClickedEvent) {
            _showMainWindow();
          }
        });
        _menuItems.add(showItem);
        _menuItemListeners.add((showItem, listenerId));
        menu.addItem(showItem);
      }

      menu.addSeparator();

      final exitItem = MenuItem.createWithLabelAndType(
        'Exit App',
        MenuItemType.normal,
      );
      if (exitItem != null) {
        final listenerId = exitItem.addListener((event) {
          if (event is MenuItemClickedEvent) {
            _exitApp();
          }
        });
        _menuItems.add(exitItem);
        _menuItemListeners.add((exitItem, listenerId));
        menu.addItem(exitItem);
      }

      trayIcon.setContextMenu(menu);
      if (Platform.isLinux) {
        // Linux panels display the exported menu themselves when a trigger is set.
        trayIcon.setContextMenuTrigger(ContextMenuTrigger.rightClicked);
      }
      _contextMenu = menu;
    } catch (e) {
      _logger.w('Failed to set context menu: $e');
    }
  }

  Future<void> _showMainWindow() async {
    await WindowService().showAndFocus();
  }

  void _exitApp() {
    _cancelBlink();
    // Use WindowService.closeWindow() to trigger the native window-close sequence,
    // which we've hooked in C++ to exit cleanly without core dump.
    if (isDesktop) {
      WindowService().closeWindow();
    }
  }
}

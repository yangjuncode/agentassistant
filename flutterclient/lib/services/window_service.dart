import 'dart:io';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:window_manager/window_manager.dart';

/// Service for managing desktop window operations
class WindowService {
  static final WindowService _instance = WindowService._internal();
  factory WindowService() => _instance;
  WindowService._internal();

  final Logger _logger = Logger();
  bool _isInitialized = false;
  Window? _window;

  // Configuration for Linux X11 behavior
  bool _useAggressiveLinuxMode = true;

  Window? _resolveWindow() {
    if (_window != null) return _window;
    try {
      final current = WindowManager.instance.getCurrent();
      if (current != null) {
        _window = current;
        return current;
      }
      final windows = WindowManager.instance.getAll();
      if (windows.isNotEmpty) {
        _window = windows.first;
        for (var i = 1; i < windows.length; i++) {
          windows[i].dispose();
        }
        return _window;
      }
    } catch (e) {
      _logger.w('Failed to resolve native window: $e');
    }
    return null;
  }

  void _applyInitialWindowOptions(Window window) {
    window.titleBarStyle = TitleBarStyle.normal;
    if (window.isFullScreen) window.isFullScreen = false;
    if (window.isMaximized) window.unmaximize();
    if (window.isMinimized) window.restore();
    window.setSize(const Size(1200, 800).toNative(), false);
    window.minimumSize = const Size(800, 600).toNative();
    window.center();
    window.backgroundColor = Colors.transparent.toNative();
    window.isVisibleInTaskbar = true;
    window.show();
    window.minimize();
  }

  /// Initialize the window service for desktop platforms
  Future<void> initialize() async {
    if (!_isDesktop()) {
      _logger.d('Window service not needed on non-desktop platform');
      return;
    }

    if (_isInitialized) {
      _logger.d('Window service already initialized');
      return;
    }

    try {
      final window = _resolveWindow();
      if (window != null) {
        _applyInitialWindowOptions(window);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final deferredWindow = _resolveWindow();
          if (deferredWindow != null) {
            try {
              _applyInitialWindowOptions(deferredWindow);
            } catch (e) {
              _logger.e('Failed to apply deferred window options: $e');
            }
          }
        });
      }

      _isInitialized = true;
      _logger.i('Window service initialized successfully');
    } catch (e) {
      _logger.e('Failed to initialize window service: $e');
    }
  }

  /// Show and focus the main window without toggling always-on-top
  Future<void> showAndFocus() async {
    if (!_isDesktop()) return;

    try {
      final window = _resolveWindow();
      if (window == null) return;
      if (window.isMinimized) {
        window.restore();
      }
      if (!window.isVisible) {
        window.show();
      }
      window.focus();
    } catch (e) {
      _logger.w('Failed to show main window: $e');
    }
  }

  /// Close the main window cleanly
  Future<void> closeWindow() async {
    if (!_isDesktop()) return;

    try {
      final window = _resolveWindow();
      if (window != null && Window.isCloseSupported()) {
        window.close();
      }
    } catch (e) {
      _logger.w('Failed to close main window: $e');
    }
  }

  /// Bring the window to front and focus it
  Future<void> bringToFront() async {
    if (!_isDesktop() || !_isInitialized) {
      _logger.d('Cannot bring window to front: not desktop or not initialized');
      return;
    }

    try {
      final window = _resolveWindow();
      if (window == null) return;

      // Check if window is minimized
      if (window.isMinimized) {
        window.restore();
        _logger.d('Window restored from minimized state');
      }

      // Check if window is visible
      if (!window.isVisible) {
        window.show();
        _logger.d('Window shown');
      }

      // For Linux X11, use a more aggressive approach
      if (Platform.isLinux) {
        await _bringToFrontLinux(window);
      } else {
        // Standard approach for other platforms
        window.show();
        window.focus();
        window.isAlwaysOnTop = true;
      }

      _logger.i('Window brought to front successfully');
    } catch (e) {
      _logger.e('Failed to bring window to front: $e');
    }
  }

  /// Linux-specific method to bring window to front
  Future<void> _bringToFrontLinux(Window window) async {
    try {
      // Multiple attempts to ensure window comes to front on Linux X11

      // Step 1: Set always on top
      window.isAlwaysOnTop = true;
      await Future.delayed(const Duration(milliseconds: 100));

      // Step 2: Focus the window
      window.focus();
      await Future.delayed(const Duration(milliseconds: 100));

      // Step 3: Show and focus again
      window.show();
      window.focus();
      await Future.delayed(const Duration(milliseconds: 100));

      _logger.d('Applied Linux-specific window bring to front');
    } catch (e) {
      _logger.e('Failed to bring window to front on Linux: $e');
    }
  }

  /// Bring window to front and keep it there (more aggressive for Linux)
  Future<void> bringToFrontAndStay() async {
    if (!_isDesktop() || !_isInitialized) {
      _logger.d('Cannot bring window to front: not desktop or not initialized');
      return;
    }

    try {
      if (Platform.isLinux && _useAggressiveLinuxMode) {
        // More aggressive approach for Linux X11
        await _forceToFrontLinux();
      } else {
        // Use standard method for other platforms
        await bringToFront();
      }
    } catch (e) {
      _logger.e('Failed to bring window to front and stay: $e');
    }
  }

  Future<void> bringToFrontWithoutOnTop() async {
    if (!_isDesktop() || !_isInitialized) {
      _logger.d('Cannot bring window to front: not desktop or not initialized');
      return;
    }

    try {
      await bringToFront();
      await Future.delayed(const Duration(milliseconds: 500));
      await resetAlwaysOnTop();
    } catch (e) {
      _logger.e('Failed to bring window to front without on-top: $e');
    }
  }

  /// Force window to front on Linux and keep it there
  Future<void> _forceToFrontLinux() async {
    try {
      _logger.i('Forcing window to front on Linux X11');
      final window = _resolveWindow();
      if (window == null) return;

      // Restore if minimized
      if (window.isMinimized) {
        window.restore();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Show if not visible
      if (!window.isVisible) {
        window.show();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Set always on top first
      window.isAlwaysOnTop = true;
      await Future.delayed(const Duration(milliseconds: 200));

      // Focus multiple times to ensure it works
      for (int i = 0; i < 3; i++) {
        window.focus();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Keep always on top permanently on Linux X11 to ensure window stays visible
      // Note: Always on top is NOT disabled automatically anymore, so the window stays visible
      _logger.d('Window set to always on top permanently on Linux X11');

      _logger.i('Successfully forced window to front on Linux');
    } catch (e) {
      _logger.e('Failed to force window to front on Linux: $e');
    }
  }

  /// Flash the window in taskbar to get user attention
  Future<void> flashWindow() async {
    if (!_isDesktop() || !_isInitialized) {
      _logger.d('Cannot flash window: not desktop or not initialized');
      return;
    }

    try {
      // On Windows, we can use the flash functionality
      if (Platform.isWindows) {
        // Flash the taskbar icon
        _resolveWindow()?.focus();
        _logger.d('Window flashed on Windows');
      } else {
        // On other platforms, just bring to front
        await bringToFront();
      }
    } catch (e) {
      _logger.e('Failed to flash window: $e');
    }
  }

  /// Check if the window is currently focused
  Future<bool> isFocused() async {
    if (!_isDesktop() || !_isInitialized) {
      return false;
    }

    try {
      return _resolveWindow()?.isFocused ?? false;
    } catch (e) {
      _logger.e('Failed to check if window is focused: $e');
      return false;
    }
  }

  /// Check if the window is currently visible
  Future<bool> isVisible() async {
    if (!_isDesktop() || !_isInitialized) {
      return false;
    }

    try {
      return _resolveWindow()?.isVisible ?? false;
    } catch (e) {
      _logger.e('Failed to check if window is visible: $e');
      return false;
    }
  }

  /// Reset the always on top state (used when no pending messages)
  Future<void> resetAlwaysOnTop() async {
    if (!_isDesktop() || !_isInitialized) {
      _logger.d('Cannot reset always on top: not desktop or not initialized');
      return;
    }

    try {
      final window = _resolveWindow();
      if (window != null) {
        window.isAlwaysOnTop = false;
      }
      _logger.i('Window always on top disabled');
    } catch (e) {
      _logger.e('Failed to reset always on top: $e');
    }
  }

  /// Check if running on desktop platform
  bool _isDesktop() {
    return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  }

  /// Configure Linux X11 behavior
  /// Note: alwaysOnTopDuration is deprecated since window now stays always on top permanently
  void configureLinuxBehavior({
    @Deprecated('No longer used - window stays always on top permanently')
    Duration? alwaysOnTopDuration,
    bool? useAggressiveMode,
  }) {
    if (useAggressiveMode != null) {
      _useAggressiveLinuxMode = useAggressiveMode;
    }
    _logger.i('Linux behavior configured: aggressive=$_useAggressiveLinuxMode');
  }

  /// Get platform-specific window behavior
  bool get isDesktop => _isDesktop();
  bool get isInitialized => _isInitialized;
}

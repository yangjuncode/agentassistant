import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import 'package:fixnum/fixnum.dart';
import 'package:audioplayers/audioplayers.dart';

import '../main.dart';
import '../l10n/app_localizations.dart';

import '../models/chat_message.dart';
import '../models/display_online_user.dart';
import '../models/server_config.dart';
import '../services/websocket_service.dart';
import '../services/ws_transport.dart';
import '../services/android_ws_transport.dart';
import '../services/server_storage_service.dart';
import '../services/window_service.dart';
import '../services/system_input_service.dart';
import '../services/tray_service.dart';
import '../services/attachment_service.dart';
import '../constants/websocket_commands.dart';
import '../config/app_config.dart';
import '../proto/agentassist.pb.dart' as pb;

enum DesktopMcpAttentionMode { none, tray, popup, popupOnTop, trayPopupOnTop }

class _PeerForwardState {
  final bool forwardEnabled;
  final List<pb.ForwardWindowItem> windows;
  final DateTime updatedAt;

  const _PeerForwardState({
    required this.forwardEnabled,
    required this.windows,
    required this.updatedAt,
  });
}

class _ForwardSelection {
  final pb.ForwardTarget_Mode mode;
  final String? windowId;

  const _ForwardSelection({required this.mode, this.windowId});
}

/// AskQuestion 的未提交草稿：各问题已选选项、自定义输入、自定义框是否展开。
/// 以 '$serverId|$requestId' 为键存放于 ChatProvider，不随 widget
/// 销毁/消息对象重建（pending 重拉产生新 message.id）而丢失；
/// 同时持久化到 SharedPreferences，进程重启后也能恢复。
class AskQuestionDraft {
  final Map<int, Set<int>> selections;
  final Map<int, String> inputs;
  final Map<int, bool> showInput;

  const AskQuestionDraft({
    this.selections = const {},
    this.inputs = const {},
    this.showInput = const {},
  });

  bool get isEmpty =>
      selections.values.every((s) => s.isEmpty) &&
      inputs.values.every((t) => t.trim().isEmpty) &&
      showInput.values.every((v) => !v);

  Map<String, dynamic> toJson() => {
        'sel': selections.map((k, v) => MapEntry('$k', v.toList())),
        'in': inputs,
        'show': showInput.map((k, v) => MapEntry('$k', v)),
      };

  factory AskQuestionDraft.fromJson(Map<String, dynamic> json) {
    Map<int, Set<int>> parseSel(dynamic raw) {
      final out = <int, Set<int>>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          final i = int.tryParse('$k');
          if (i != null && v is List) {
            out[i] = v.whereType<num>().map((e) => e.toInt()).toSet();
          }
        });
      }
      return out;
    }

    Map<int, String> parseInputs(dynamic raw) {
      final out = <int, String>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          final i = int.tryParse('$k');
          if (i != null && v is String) out[i] = v;
        });
      }
      return out;
    }

    Map<int, bool> parseShow(dynamic raw) {
      final out = <int, bool>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          final i = int.tryParse('$k');
          if (i != null && v == true) out[i] = true;
        });
      }
      return out;
    }

    return AskQuestionDraft(
      selections: parseSel(json['sel']),
      inputs: parseInputs(json['in']),
      showInput: parseShow(json['show']),
    );
  }
}

/// Chat provider for managing chat state and WebSocket communication
class ChatProvider extends ChangeNotifier with WidgetsBindingObserver {
  static final Logger _logger = Logger(level: Level.nothing);

  final ServerStorageService _serverStorageService = ServerStorageService();
  final Map<String, WsTransport> _services = {};
  final Map<String, StreamSubscription> _messageSubscriptions = {};
  final Map<String, StreamSubscription> _connectionSubscriptions = {};
  final Map<String, StreamSubscription> _statusSubscriptions = {};
  final Map<String, StreamSubscription> _errorSubscriptions = {};

  final List<ServerConfig> _serverConfigs = [];
  final Map<String, WebSocketServiceStatus> _serverStatuses = {};
  final Map<String, String?> _serverErrors = {};
  final Map<String, String?> _serverVersions = {};

  final List<ChatMessage> _messages = [];
  final List<DisplayOnlineUser> _onlineUsers = [];
  final Map<String, List<pb.ChatMessage>> _chatMessages = {};
  final Set<String> _processedChatNotificationKeys = {};
  final Map<String, _PeerForwardState> _peerForwardStates = {};
  final Map<String, _ForwardSelection> _forwardSelections = {};
  final Map<String, String> _forwardQueryRequestToSession = {};
  // Per-message reply/confirm drafts to persist inline editor content.
  // 键为 '$serverId|$requestId'（见 draftKeyOf）：ChatMessage.id 是随机
  // UUID，pending 重拉会生成新 id，只有 requestId 才能跨重建对上。
  final Map<String, String> _replyDrafts = {};
  // AskQuestion 的结构化草稿（选项 + 自定义输入），同按请求键存放
  final Map<String, AskQuestionDraft> _askQuestionDrafts = {};
  // Throttle map for ResetTimeout requests. Keyed the same way as drafts
  // ('$serverId|$requestId') so that the draft pruning paths clean it up too.
  final Map<String, DateTime> _lastResetTimeoutSent = {};
  static const Duration _resetTimeoutThrottle = Duration(seconds: 1);
  // Even "forced" activity (option clicks, file picks) is throttled to this
  // floor, otherwise a user clicking through several options fires a frame per
  // click for no benefit: one restart per 200ms is plenty.
  static const Duration _resetTimeoutForceFloor = Duration(milliseconds: 200);
  static const String _pendingDraftsStorageKey = 'pending_drafts_v1';
  // In-memory history of reply/confirm texts (newest first)
  final List<String> _replyHistory = [];
  // Direct chat message error tracking
  final Set<String> _failedChatMessageIds = {};

  bool _isConnected = false;
  bool _isConnecting = false;
  String? _connectionError;
  String? _currentToken;
  String? _activeChatUserKey;
  bool _autoForwardToSystemInput = false;
  bool _useInteractiveAskQuestion = true;
  bool _autoReplyAskQuestion = true;
  DesktopMcpAttentionMode _desktopMcpAttentionMode =
      DesktopMcpAttentionMode.popupOnTop;
  DesktopMcpAttentionMode _askQuestionAttentionMode =
      DesktopMcpAttentionMode.popupOnTop;
  DesktopMcpAttentionMode _workReportAttentionMode =
      DesktopMcpAttentionMode.popupOnTop;
  bool _playMcpQuestionSound = true;
  bool _playWorkReportSound = true;
  double _mcpQuestionSoundVolume = 1.0;
  double _mcpWorkReportSoundVolume = 1.0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _showOnlyPendingMessages = false;
  // 焦点模式：有待处理消息时只显示未回复的消息（移动端默认开，桌面端默认关）
  bool _focusMode = false;
  bool _isInputFocused = false;
  bool _appResumed = true;
  Timer? _inputFocusDebounceTimer;
  int _chatAutoSendInterval = AppConfig.defaultChatAutoSendInterval;
  int _timeoutExtensionSeconds = AppConfig.defaultTimeoutExtensionSeconds;
  bool _hasShownForwardDependencyWarningOnStartup = false;

  String? _nickname;
  Completer<String>? _nicknameLoadCompleter;
  String _suffixText = '';
  bool _suffixTextEnabled = true;

  // Getters
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  List<ChatMessage> get visibleMessages => isPendingFilterActive
      ? List.unmodifiable(
          _messages.where(
            (m) => m.needsUserAction && m.status != MessageStatus.expired,
          ),
        )
      : List.unmodifiable(_messages);
  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  String? get connectionError => _connectionError;
  List<DisplayOnlineUser> get onlineUsers => List.unmodifiable(_onlineUsers);
  String? get activeChatUserKey => _activeChatUserKey;
  String? get currentClientId {
    final connected = _services.values.where((s) => s.isConnected).toList();
    if (connected.isEmpty) return null;
    return connected.first.clientId;
  }

  List<ServerConfig> get serverConfigs => List.unmodifiable(_serverConfigs);

  int get connectedServerCount =>
      _services.values.where((s) => s.isConnected).length;

  Map<String, WebSocketServiceStatus> get serverStatuses =>
      Map.unmodifiable(_serverStatuses);

  Map<String, String?> get serverErrors => Map.unmodifiable(_serverErrors);
  Map<String, String?> get serverVersions => Map.unmodifiable(_serverVersions);

  bool get autoForwardToSystemInput => _autoForwardToSystemInput;
  bool get useInteractiveAskQuestion => _useInteractiveAskQuestion;
  bool get autoReplyAskQuestion => _autoReplyAskQuestion;
  DesktopMcpAttentionMode get desktopMcpAttentionMode =>
      _desktopMcpAttentionMode;
  DesktopMcpAttentionMode get askQuestionAttentionMode =>
      _askQuestionAttentionMode;
  DesktopMcpAttentionMode get workReportAttentionMode =>
      _workReportAttentionMode;
  bool get playMcpQuestionSound => _playMcpQuestionSound;
  bool get playWorkReportSound => _playWorkReportSound;
  double get mcpQuestionSoundVolume => _mcpQuestionSoundVolume;
  double get mcpWorkReportSoundVolume => _mcpWorkReportSoundVolume;
  // Expose read-only view of drafts if needed
  Map<String, String> get replyDrafts => Map.unmodifiable(_replyDrafts);
  bool get hasAnyDraft => _replyDrafts.values.any((t) => t.trim().isNotEmpty);
  List<String> get replyHistory => List.unmodifiable(_replyHistory);

  List<ChatMessage> get pendingQuestions => _messages
      .where((m) => m.type == MessageType.question && m.needsUserAction)
      .toList();

  List<ChatMessage> get pendingTasks => _messages
      .where((m) => m.type == MessageType.task && m.needsUserAction)
      .toList();

  bool get showOnlyPendingMessages => _showOnlyPendingMessages;
  bool get focusMode => _focusMode;

  /// 是否存在尚未回复的待处理消息
  bool get _hasPendingMessages => _messages.any(
        (m) => m.needsUserAction && m.status != MessageStatus.expired,
      );

  /// 是否存在尚未回应的 question 或 work report
  bool get hasUnansweredMessages => _hasPendingMessages;

  /// 当前列表是否处于"仅显示待处理消息"过滤态：
  /// 手动过滤开启，或焦点模式开启且存在未回复的待处理消息
  bool get isPendingFilterActive =>
      _showOnlyPendingMessages || (_focusMode && _hasPendingMessages);

  bool get isInputFocused => _isInputFocused;
  int get chatAutoSendInterval => _chatAutoSendInterval;
  int get timeoutExtensionSeconds => _timeoutExtensionSeconds;
  String? get nickname => _nickname;
  String get suffixText => _suffixText;
  bool get suffixTextEnabled => _suffixTextEnabled;

  bool isForwardTargetSelectorVisible(String serverId, String peerClientId) {
    final key = _chatKey(serverId, peerClientId);
    final state = _peerForwardStates[key];
    return state != null && state.forwardEnabled;
  }

  List<pb.ForwardWindowItem> getPeerForwardWindows(
      String serverId, String peerClientId) {
    final key = _chatKey(serverId, peerClientId);
    return _peerForwardStates[key]?.windows ?? const [];
  }

  bool isForwardTargetFocused(String serverId, String peerClientId) {
    final key = _chatKey(serverId, peerClientId);
    final selection = _forwardSelections[key];
    if (selection == null) return true;
    return selection.mode != pb.ForwardTarget_Mode.SPECIFIC_WINDOW ||
        (selection.windowId == null || selection.windowId!.isEmpty);
  }

  String? getSelectedForwardWindowId(String serverId, String peerClientId) {
    final key = _chatKey(serverId, peerClientId);
    final selection = _forwardSelections[key];
    if (selection == null) return null;
    if (selection.mode != pb.ForwardTarget_Mode.SPECIFIC_WINDOW) return null;
    return selection.windowId;
  }

  void setForwardTargetFocused(String serverId, String peerClientId) {
    final key = _chatKey(serverId, peerClientId);
    _forwardSelections[key] = const _ForwardSelection(
      mode: pb.ForwardTarget_Mode.FOCUSED_WINDOW,
      windowId: null,
    );
    notifyListeners();
  }

  void setForwardTargetWindow(
      String serverId, String peerClientId, String windowId) {
    final key = _chatKey(serverId, peerClientId);
    _forwardSelections[key] = _ForwardSelection(
      mode: pb.ForwardTarget_Mode.SPECIFIC_WINDOW,
      windowId: windowId,
    );
    notifyListeners();
  }

  bool _isOnlineUsersVisible = true;
  bool get isOnlineUsersVisible => _isOnlineUsersVisible;

  void toggleShowOnlyPendingMessages() {
    _showOnlyPendingMessages = !_showOnlyPendingMessages;
    notifyListeners();
  }

  /// 设置焦点模式并持久化
  Future<void> setFocusMode(bool value) async {
    _focusMode = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConfig.focusModeStorageKey, value);
    } catch (error) {
      _logger.e('Failed to save focus mode: $error');
    }
  }

  void setInputFocused(bool focused) {
    if (focused) {
      _inputFocusDebounceTimer?.cancel();
      _inputFocusDebounceTimer = null;
      if (_isInputFocused) return;
      _isInputFocused = true;
      notifyListeners();
      return;
    }

    if (!_isInputFocused) return;

    _inputFocusDebounceTimer?.cancel();
    _inputFocusDebounceTimer = Timer(const Duration(milliseconds: 120), () {
      if (_isInputFocused) {
        _isInputFocused = false;
        notifyListeners();
      }
    });
  }

  void toggleOnlineUsersVisibility() {
    final effectiveVisible = _isOnlineUsersVisible && !_isInputFocused;
    final nextVisible = !effectiveVisible;
    _isOnlineUsersVisible = nextVisible;
    if (nextVisible) {
      _inputFocusDebounceTimer?.cancel();
      _inputFocusDebounceTimer = null;
      _isInputFocused = false;
    }
    notifyListeners();
  }

  void setOnlineUsersVisible(bool visible) {
    final wasVisible = _isOnlineUsersVisible;
    final wasInputFocused = _isInputFocused;
    _isOnlineUsersVisible = visible;
    if (visible) {
      _inputFocusDebounceTimer?.cancel();
      _inputFocusDebounceTimer = null;
      _isInputFocused = false;
    }
    if (wasVisible != _isOnlineUsersVisible ||
        wasInputFocused != _isInputFocused) {
      notifyListeners();
    }
  }

  ChatProvider() {
    WidgetsBinding.instance.addObserver(this);
    // Android：启动时上报当前前后台状态（observer 注册前的状态不会回调）
    if (Platform.isAndroid) {
      _appResumed =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      unawaited(AndroidWsBridge.setUiForeground(_appResumed));
    }
    Future.microtask(() async {
      await _loadDrafts(); // 恢复未发送草稿（重连/重启后消息回来可还原输入）
      await _loadNickname(); // Load nickname first
      await _loadSuffixText(); // Load suffix text
      await _loadServerConfigs();
      await _loadAutoForwardSetting();
      await _loadDesktopMcpAttentionMode();
      await _loadChatSettings();
    });
    // Defer loading settings to avoid calling notifyListeners during build.
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android：上报前后台状态，后台时前台 Service 改走系统通知
    if (Platform.isAndroid) {
      _appResumed = state == AppLifecycleState.resumed;
      unawaited(AndroidWsBridge.setUiForeground(_appResumed));
    }
    if (state == AppLifecycleState.resumed) {
      _logger.i('App resumed - checking connections');
      _checkAndRestoreConnections();
    }
  }

  /// 应用内提示音是否播放：Android 后台时由系统通知音代替，避免双响
  bool get _shouldPlayInAppSound => !Platform.isAndroid || _appResumed;

  Future<void> _checkAndRestoreConnections() async {
    for (final config in _serverConfigs) {
      if (!config.isEnabled) continue;

      final service = _services[config.id];
      if (service == null) {
        // Should exist if enabled, but good to be safe
        await _ensureConnected(config);
      } else {
        if (!service.isConnected) {
          // If disconnected or connecting/reconnecting, force a fresh start
          _logger.i('App resumed: Forcing reconnect for ${config.displayName}');
          await service.forceReconnect();
        } else {
          // If we think we're connected, send a ping to verify
          _logger.d('App resumed: Pinging ${config.displayName}');
          service.sendGetPendingMessages().catchError((e) {
            _logger.w('Ping failed on resume, reconnecting: $e');
            service.forceReconnect();
          });
        }
      }
    }
  }

  Future<void> _loadDesktopMcpAttentionMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getInt(AppConfig.desktopMcpAttentionModeStorageKey) ??
          DesktopMcpAttentionMode.popupOnTop.index;
      if (raw >= 0 && raw < DesktopMcpAttentionMode.values.length) {
        _desktopMcpAttentionMode = DesktopMcpAttentionMode.values[raw];
      } else {
        _desktopMcpAttentionMode = DesktopMcpAttentionMode.popupOnTop;
      }

      // Load specific modes with fallback to global mode
      final askRaw = prefs.getInt(AppConfig.askQuestionAttentionModeStorageKey);
      if (askRaw != null &&
          askRaw >= 0 &&
          askRaw < DesktopMcpAttentionMode.values.length) {
        _askQuestionAttentionMode = DesktopMcpAttentionMode.values[askRaw];
      } else {
        _askQuestionAttentionMode = _desktopMcpAttentionMode;
      }

      final workRaw = prefs.getInt(AppConfig.workReportAttentionModeStorageKey);
      if (workRaw != null &&
          workRaw >= 0 &&
          workRaw < DesktopMcpAttentionMode.values.length) {
        _workReportAttentionMode = DesktopMcpAttentionMode.values[workRaw];
      } else {
        _workReportAttentionMode = _desktopMcpAttentionMode;
      }

      _playMcpQuestionSound =
          prefs.getBool(AppConfig.playMcpQuestionSoundStorageKey) ?? true;
      _playWorkReportSound =
          prefs.getBool(AppConfig.playWorkReportSoundStorageKey) ?? true;
      _mcpQuestionSoundVolume =
          prefs.getDouble(AppConfig.mcpQuestionSoundVolumeStorageKey) ?? 1.0;
      _mcpWorkReportSoundVolume =
          prefs.getDouble(AppConfig.mcpWorkReportSoundVolumeStorageKey) ?? 1.0;

      _useInteractiveAskQuestion =
          prefs.getBool('use_interactive_ask_question') ?? true;
      _autoReplyAskQuestion = prefs.getBool('auto_reply_ask_question') ?? true;
      // 注意：昵称加载已在 _loadNickname() 中完成，这里不需要重复加载
      // 之前这里使用了错误的键 'nickname'，而正确的键是 AppConfig.nicknameStorageKey
      notifyListeners();
    } catch (error) {
      _logger.e('Failed to load desktop attention modes: $error');
      _desktopMcpAttentionMode = DesktopMcpAttentionMode.popupOnTop;
      _askQuestionAttentionMode = DesktopMcpAttentionMode.popupOnTop;
      _workReportAttentionMode = DesktopMcpAttentionMode.popupOnTop;
    }
  }

  /// Set use interactive ask question
  Future<void> setUseInteractiveAskQuestion(bool value) async {
    _useInteractiveAskQuestion = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_interactive_ask_question', value);
  }

  /// 设置单选自动回复
  Future<void> setAutoReplyAskQuestion(bool value) async {
    _autoReplyAskQuestion = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_reply_ask_question', value);
  }

  Future<void> setAskQuestionAttentionMode(DesktopMcpAttentionMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        AppConfig.askQuestionAttentionModeStorageKey,
        mode.index,
      );
      _askQuestionAttentionMode = mode;
      notifyListeners();

      if (mode != DesktopMcpAttentionMode.popupOnTop &&
          mode != DesktopMcpAttentionMode.trayPopupOnTop) {
        final windowService = WindowService();
        if (windowService.isDesktop) {
          await windowService.resetAlwaysOnTop();
        }
      }
    } catch (error) {
      _logger.e('Failed to save ask question attention mode: $error');
    }
  }

  Future<void> setWorkReportAttentionMode(DesktopMcpAttentionMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        AppConfig.workReportAttentionModeStorageKey,
        mode.index,
      );
      _workReportAttentionMode = mode;
      notifyListeners();

      if (mode != DesktopMcpAttentionMode.popupOnTop &&
          mode != DesktopMcpAttentionMode.trayPopupOnTop) {
        final windowService = WindowService();
        if (windowService.isDesktop) {
          await windowService.resetAlwaysOnTop();
        }
      }
    } catch (error) {
      _logger.e('Failed to save work report attention mode: $error');
    }
  }

  Future<void> setPlayMcpQuestionSound(bool value) async {
    _playMcpQuestionSound = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.playMcpQuestionSoundStorageKey, value);
  }

  Future<void> setPlayWorkReportSound(bool value) async {
    _playWorkReportSound = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.playWorkReportSoundStorageKey, value);
  }

  Future<void> setMcpQuestionSoundVolume(double value) async {
    _mcpQuestionSoundVolume = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConfig.mcpQuestionSoundVolumeStorageKey, value);
  }

  Future<void> setMcpWorkReportSoundVolume(double value) async {
    _mcpWorkReportSoundVolume = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConfig.mcpWorkReportSoundVolumeStorageKey, value);
  }

  Future<void> setDesktopMcpAttentionMode(DesktopMcpAttentionMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        AppConfig.desktopMcpAttentionModeStorageKey,
        mode.index,
      );
      _desktopMcpAttentionMode = mode;
      notifyListeners();

      if (mode != DesktopMcpAttentionMode.popupOnTop &&
          mode != DesktopMcpAttentionMode.trayPopupOnTop) {
        final windowService = WindowService();
        if (windowService.isDesktop) {
          await windowService.resetAlwaysOnTop();
        }
      }
    } catch (error) {
      _logger.e('Failed to save desktop attention mode: $error');
    }
  }

  String? currentClientIdForServer(String serverId) {
    return _services[serverId]?.clientId;
  }

  String _chatKey(String serverId, String clientId) => '$serverId|$clientId';

  String _chatNotificationKey(String serverId, pb.ChatMessage message) {
    final messageId = message.messageId.trim();
    if (messageId.isNotEmpty) {
      return '$serverId|$messageId';
    }

    return '$serverId|${message.senderClientId}|${message.receiverClientId}|'
        '${message.sentAt}|${message.content}';
  }

  String _newForwardRequestId() {
    return 'fwd-${DateTime.now().millisecondsSinceEpoch}-${DateTime.now().microsecondsSinceEpoch % 100000}';
  }

  _ForwardSelection _selectionForSession(String sessionKey) {
    return _forwardSelections[sessionKey] ??
        const _ForwardSelection(
          mode: pb.ForwardTarget_Mode.FOCUSED_WINDOW,
          windowId: null,
        );
  }

  pb.ForwardTarget? _buildForwardTargetForSession(String sessionKey) {
    final peerState = _peerForwardStates[sessionKey];
    if (peerState == null || !peerState.forwardEnabled) {
      return null;
    }

    final selection = _selectionForSession(sessionKey);
    if (selection.mode == pb.ForwardTarget_Mode.SPECIFIC_WINDOW &&
        selection.windowId != null &&
        selection.windowId!.isNotEmpty) {
      return pb.ForwardTarget()
        ..mode = pb.ForwardTarget_Mode.SPECIFIC_WINDOW
        ..windowId = selection.windowId!;
    }

    return pb.ForwardTarget()..mode = pb.ForwardTarget_Mode.FOCUSED_WINDOW;
  }

  Future<List<pb.ForwardWindowItem>> _listLocalForwardWindowsPb() async {
    final windows = await SystemInputService.listForwardableWindows();
    return windows
        .map((w) => pb.ForwardWindowItem()
          ..windowId = w.windowId
          ..title = w.title)
        .toList();
  }

  void _updatePeerForwardState(
    String sessionKey, {
    required bool forwardEnabled,
    required List<pb.ForwardWindowItem> windows,
  }) {
    _peerForwardStates[sessionKey] = _PeerForwardState(
      forwardEnabled: forwardEnabled,
      windows: List<pb.ForwardWindowItem>.from(windows),
      updatedAt: DateTime.now(),
    );

    if (!forwardEnabled) {
      _forwardSelections.remove(sessionKey);
      return;
    }

    final selection = _forwardSelections[sessionKey];
    if (selection == null ||
        selection.mode != pb.ForwardTarget_Mode.SPECIFIC_WINDOW ||
        selection.windowId == null ||
        selection.windowId!.isEmpty) {
      return;
    }

    final stillExists = windows.any((w) => w.windowId == selection.windowId);
    if (!stillExists) {
      _forwardSelections[sessionKey] = const _ForwardSelection(
        mode: pb.ForwardTarget_Mode.FOCUSED_WINDOW,
        windowId: null,
      );
    }
  }

  Future<void> requestForwardStateForChat({
    required String serverId,
    required String peerClientId,
  }) async {
    final svc = _services[serverId];
    if (svc == null || !svc.isConnected) {
      return;
    }

    final requestId = _newForwardRequestId();
    final sessionKey = _chatKey(serverId, peerClientId);
    _forwardQueryRequestToSession[requestId] = sessionKey;
    await svc.sendForwardStateQuery(
      requestId: requestId,
      targetClientId: peerClientId,
    );
  }

  Future<void> _broadcastForwardStateChanged(String serverId) async {
    final svc = _services[serverId];
    if (svc == null || !svc.isConnected) {
      return;
    }

    final sourceClientId = currentClientIdForServer(serverId);
    if (sourceClientId == null || sourceClientId.isEmpty) {
      return;
    }

    final windows = _autoForwardToSystemInput
        ? await _listLocalForwardWindowsPb()
        : <pb.ForwardWindowItem>[];

    await svc.sendForwardStateChanged(
      sourceClientId: sourceClientId,
      forwardEnabled: _autoForwardToSystemInput,
      windows: windows,
    );
  }

  Future<void> _loadServerConfigs() async {
    try {
      final configs = await _serverStorageService.loadServerConfigs();
      _serverConfigs
        ..clear()
        ..addAll(configs);
      notifyListeners();
    } catch (e) {
      _logger.e('Failed to load server configs: $e');
    }
  }

  Future<void> saveServerConfigs(List<ServerConfig> configs) async {
    _serverConfigs
      ..clear()
      ..addAll(configs);
    await _serverStorageService.saveServerConfigs(_serverConfigs);
    notifyListeners();
  }

  Future<void> upsertServerConfig(ServerConfig config) async {
    final idx = _serverConfigs.indexWhere((c) => c.id == config.id);
    if (idx == -1) {
      _serverConfigs.add(config);
    } else {
      _serverConfigs[idx] = config;
    }
    await _serverStorageService.saveServerConfigs(_serverConfigs);
    notifyListeners();

    // Apply connection changes immediately
    if (config.isEnabled) {
      await _ensureConnected(config);
    } else {
      _disconnectServer(config.id);
    }
  }

  Future<void> deleteServerConfig(String serverId) async {
    _serverConfigs.removeWhere((c) => c.id == serverId);
    await _serverStorageService.saveServerConfigs(_serverConfigs);
    _disconnectServer(serverId);
    notifyListeners();
  }

  void _disconnectServer(String serverId) {
    _messageSubscriptions.remove(serverId)?.cancel();
    _connectionSubscriptions.remove(serverId)?.cancel();
    _statusSubscriptions.remove(serverId)?.cancel();
    _errorSubscriptions.remove(serverId)?.cancel();
    final svc = _services.remove(serverId);
    svc?.disconnect();

    _serverStatuses[serverId] = WebSocketServiceStatus.disconnected;
    _serverErrors.remove(serverId);
    _serverVersions.remove(serverId);

    _onlineUsers.removeWhere((u) => u.serverId == serverId);
    _chatMessages.removeWhere((k, _) => k.startsWith('$serverId|'));
    _processedChatNotificationKeys
        .removeWhere((key) => key.startsWith('$serverId|'));
    _peerForwardStates.removeWhere((k, _) => k.startsWith('$serverId|'));
    _forwardSelections.removeWhere((k, _) => k.startsWith('$serverId|'));
    _forwardQueryRequestToSession
        .removeWhere((_, sessionKey) => sessionKey.startsWith('$serverId|'));
    if (_activeChatUserKey != null &&
        _activeChatUserKey!.startsWith('$serverId|')) {
      _activeChatUserKey = null;
    }

    _refreshGlobalConnectionState();
    notifyListeners();
  }

  void _refreshGlobalConnectionState() {
    final anyConnecting = _serverStatuses.values.any(
      (s) =>
          s == WebSocketServiceStatus.connecting ||
          s == WebSocketServiceStatus.reconnecting,
    );
    final anyConnected = _services.values.any((s) => s.isConnected);

    _isConnecting = anyConnecting;
    _isConnected = anyConnected;

    if (!anyConnected) {
      _connectionError = _serverErrors.values.whereType<String>().join('\n');
    } else {
      _connectionError = null;
    }

    TrayService().setConnected(anyConnected);
  }

  /// 草稿键：'$serverId|$requestId'，跨消息对象重建保持稳定
  static String draftKeyOf(ChatMessage message) =>
      '${message.serverId ?? ""}|${message.requestId}';

  /// Get a saved draft for a message
  String? getDraft(ChatMessage message) => _replyDrafts[draftKeyOf(message)];

  /// Set/update draft for a message
  void setDraft(ChatMessage message, String text) {
    _replyDrafts[draftKeyOf(message)] = text;
    _scheduleDraftPersist();
    touchUserActivity(message);
    // Intentionally avoid notifyListeners to prevent rebuild on each keystroke
  }

  /// Clear draft for a message
  void clearDraft(ChatMessage message) {
    _replyDrafts.remove(draftKeyOf(message));
    _lastResetTimeoutSent.remove(draftKeyOf(message));
    _scheduleDraftPersist();
  }

  /// AskQuestion 草稿读取
  AskQuestionDraft? getAskQuestionDraft(ChatMessage message) =>
      _askQuestionDrafts[draftKeyOf(message)];

  /// 保存 AskQuestion 草稿（增量合并；不触发 notifyListeners）
  void saveAskQuestionDraft(
    ChatMessage message, {
    Map<int, Set<int>>? selections,
    Map<int, String>? inputs,
    Map<int, bool>? showInput,
  }) {
    final key = draftKeyOf(message);
    final existing = _askQuestionDrafts[key] ?? const AskQuestionDraft();
    final draft = AskQuestionDraft(
      selections: selections ?? existing.selections,
      inputs: inputs ?? existing.inputs,
      showInput: showInput ?? existing.showInput,
    );
    if (draft.isEmpty) {
      _askQuestionDrafts.remove(key);
    } else {
      _askQuestionDrafts[key] = draft;
    }
    _scheduleDraftPersist();
    touchUserActivity(message);
  }

  /// 清除某条消息的全部草稿（回复文本 + AskQuestion 结构草稿）
  void _clearDraftsForMessage(ChatMessage message) {
    final key = draftKeyOf(message);
    _replyDrafts.remove(key);
    _askQuestionDrafts.remove(key);
    _lastResetTimeoutSent.remove(key);
    _scheduleDraftPersist();
  }

  /// Notify server that user is active on this message (editing/typing/clicking
  /// options), asking it to restart this request's inactivity timeout.
  ///
  /// [force] bypasses the 1s keystroke throttle but keeps a small floor, so a
  /// burst of clicks still collapses into one frame.
  void touchUserActivity(ChatMessage message, {bool force = false}) {
    if (message.status != MessageStatus.pending) return;

    // Without a server id we cannot tell which connection owns this request;
    // guessing "any connected transport" would target the wrong server in a
    // multi-server setup, so do nothing instead.
    final serverId = message.serverId;
    if (serverId == null || serverId.isEmpty) return;

    final transport = _services[serverId];
    if (transport == null || !transport.isConnected) return;

    final key = draftKeyOf(message);
    final now = DateTime.now();
    final lastSent = _lastResetTimeoutSent[key];
    if (lastSent != null) {
      final elapsed = now.difference(lastSent);
      final minInterval =
          force ? _resetTimeoutForceFloor : _resetTimeoutThrottle;
      if (elapsed < minInterval) return;
    }

    _lastResetTimeoutSent[key] = now;
    unawaited(transport.sendResetTimeout(message.requestId).catchError((err) {
      _logger.w('Failed to send ResetTimeout for ${message.requestId}: $err');
    }));
  }

  /// 用户点击刷新按钮，请求服务器把倒计时重置为当前时间加配置时长。
  /// 服务器会广播权威 expires_at；这里不本地乐观修改，避免与服务器绝对
  /// 生存期上限或其他客户端活动产生偏差。
  void extendRequestTimeout(ChatMessage message) {
    if (message.status != MessageStatus.pending) return;

    final serverId = message.serverId;
    if (serverId == null || serverId.isEmpty) return;

    final transport = _services[serverId];
    if (transport == null || !transport.isConnected) return;

    unawaited(transport
        .sendResetTimeout(
      message.requestId,
      extendBySeconds: _timeoutExtensionSeconds,
    )
        .catchError((err) {
      _logger.w('Failed to extend timeout for ${message.requestId}: $err');
    }));
  }

  /// 丢弃该服务器名下已没有对应消息对象的草稿
  /// （重启/离线期间请求被取消等场景，防止脏草稿累积）
  void _pruneDraftsForServer(String serverId) {
    final liveKeys = _messages.map(draftKeyOf).toSet();
    final prefix = '$serverId|';
    final before = _replyDrafts.length +
        _askQuestionDrafts.length +
        _lastResetTimeoutSent.length;
    _replyDrafts
        .removeWhere((k, _) => k.startsWith(prefix) && !liveKeys.contains(k));
    _askQuestionDrafts
        .removeWhere((k, _) => k.startsWith(prefix) && !liveKeys.contains(k));
    // Throttle bookkeeping is keyed identically, so it must be pruned along
    // with the drafts or it grows for the whole lifetime of the session.
    _lastResetTimeoutSent
        .removeWhere((k, _) => k.startsWith(prefix) && !liveKeys.contains(k));
    if (_replyDrafts.length +
            _askQuestionDrafts.length +
            _lastResetTimeoutSent.length !=
        before) {
      _scheduleDraftPersist();
    }
  }

  /// 草稿写 SharedPreferences（数据量小，直接 fire-and-forget 异步写，
  /// 不用 Timer 防抖以免留下悬挂定时器）
  void _scheduleDraftPersist() {
    unawaited(_persistDraftsNow());
  }

  Future<void> _persistDraftsNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'reply': _replyDrafts,
        'ask': _askQuestionDrafts.map((k, v) => MapEntry(k, v.toJson())),
      });
      await prefs.setString(_pendingDraftsStorageKey, payload);
    } catch (e) {
      _logger.w('Failed to persist drafts: $e');
    }
  }

  Future<void> _loadDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingDraftsStorageKey);
      if (raw == null || raw.isEmpty) return;
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return;
      final reply = json['reply'];
      if (reply is Map) {
        reply.forEach((k, v) {
          if (k is String && v is String) _replyDrafts[k] = v;
        });
      }
      final ask = json['ask'];
      if (ask is Map) {
        ask.forEach((k, v) {
          if (k is String && v is Map) {
            _askQuestionDrafts[k] =
                AskQuestionDraft.fromJson(Map<String, dynamic>.from(v));
          }
        });
      }
    } catch (e) {
      _logger.w('Failed to load pending drafts: $e');
    }
  }

  /// Add an entry to reply history (deduplicate, newest first, cap to 50)
  void _addReplyHistory(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    _replyHistory.remove(t);
    _replyHistory.insert(0, t);
    if (_replyHistory.length > 50) {
      _replyHistory.removeLast();
    }
  }

  void _attachServiceListeners(ServerConfig config, WsTransport service) {
    _messageSubscriptions[config.id]?.cancel();
    _connectionSubscriptions[config.id]?.cancel();
    _statusSubscriptions[config.id]?.cancel();
    _errorSubscriptions[config.id]?.cancel();

    _messageSubscriptions[config.id] = service.messageStream.listen(
      (message) =>
          _handleWebSocketMessage(message, config.id, config.displayName),
      onError: (error) =>
          _logger.e('Message stream error (${config.id}): $error'),
    );

    _connectionSubscriptions[config.id] = service.connectionStream.listen(
      (connected) {
        if (connected) {
          _serverErrors.remove(config.id);
          _serverVersions[config.id] = service.serverVersion;
          // Fetch pending messages and online users per server when connected
          fetchPendingMessages(serverId: config.id);
          requestOnlineUsersForServer(serverId: config.id);
        } else {
          _serverVersions.remove(config.id);
        }
        _refreshGlobalConnectionState();
        notifyListeners();
      },
      onError: (error) =>
          _logger.e('Connection stream error (${config.id}): $error'),
    );

    _statusSubscriptions[config.id] = service.statusStream.listen(
      (status) {
        _serverStatuses[config.id] = status;
        _refreshGlobalConnectionState();
        notifyListeners();
      },
      onError: (error) =>
          _logger.e('Status stream error (${config.id}): $error'),
    );

    _errorSubscriptions[config.id] = service.errorStream.listen(
      (error) {
        _serverErrors[config.id] = error;
        _refreshGlobalConnectionState();
        notifyListeners();
      },
      onError: (error) =>
          _logger.e('Error stream error (${config.id}): $error'),
    );
  }

  /// Connect using token + a single server URL (legacy/quick connect)
  Future<void> connect(String serverUrl, String token) async {
    _currentToken = token;
    await _saveConnectionInfo(serverUrl, token);

    // Ensure we have at least one server config (migrate legacy key if needed)
    await _loadServerConfigs();
    if (_serverConfigs.isEmpty) {
      await upsertServerConfig(
        ServerConfig(name: '', url: serverUrl, isEnabled: true),
      );
    } else {
      // Update the first config as the "default" quick-connect target
      final first = _serverConfigs.first;
      await upsertServerConfig(first.copyWith(url: serverUrl, isEnabled: true));
    }

    // Do not clear messages; multi-server mode is additive
    await connectAll();
  }

  Future<void> _ensureConnected(ServerConfig config) async {
    if (_currentToken == null || _currentToken!.trim().isEmpty) return;
    final existing = _services[config.id];
    if (existing != null && existing.isConnected) return;
    await _connectServer(config, _currentToken!);
  }

  Future<void> _connectServer(ServerConfig config, String token) async {
    final nickname = _nickname ?? await _loadNickname();
    final service =
        _services.putIfAbsent(config.id, () => _createTransport(config.id));
    _attachServiceListeners(config, service);
    _serverStatuses[config.id] = WebSocketServiceStatus.connecting;
    _serverErrors.remove(config.id);
    _serverVersions.remove(config.id);
    _refreshGlobalConnectionState();
    notifyListeners();
    await service.connect(config.url, token, nickname: nickname);
  }

  /// 按平台创建传输实现：Android 由前台 Service 持有 socket
  WsTransport _createTransport(String serverId) {
    if (Platform.isAndroid) {
      return AndroidWsTransport(serverId);
    }
    return WebSocketService();
  }

  /// Connect to all enabled server configurations
  Future<void> connectAll() async {
    final prefs = await SharedPreferences.getInstance();
    _currentToken = prefs.getString(AppConfig.tokenStorageKey) ?? _currentToken;

    await _loadServerConfigs();
    final token = _currentToken;
    if (token == null || token.trim().isEmpty) {
      _logger.w('connectAll skipped: token not set');
      return;
    }

    _refreshGlobalConnectionState();
    notifyListeners();

    // Parallel connection to all enabled servers
    final futures = _serverConfigs.where((c) => c.isEnabled).map((
      config,
    ) async {
      try {
        await _connectServer(config, token);
      } catch (e) {
        _logger.e('Failed to connect to ${config.displayName}: $e');
        // Don't rethrow, so other connections can succeed
      }
    });

    await Future.wait(futures);
  }

  /// Try to auto-connect using saved connection info
  Future<bool> tryAutoConnect() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenStorageKey);

      if (token == null || token.trim().isEmpty) {
        _logger.d('No saved token found');
        return false;
      }

      _currentToken = token;
      await _loadServerConfigs();

      if (_serverConfigs.isEmpty) {
        _logger.d('No server configs found');
        return false;
      }

      _logger.i('Attempting auto-connection to enabled servers');
      await connectAll();
      return connectedServerCount > 0;
    } catch (error) {
      _logger.e('Auto-connection error: $error');
      return false;
    }
  }

  /// Fetch pending messages from server
  Future<void> fetchPendingMessages({String? serverId}) async {
    final targets = serverId != null
        ? <MapEntry<String, WsTransport>>[
            if (_services.containsKey(serverId))
              MapEntry(serverId, _services[serverId]!),
          ]
        : _services.entries.toList();

    if (targets.isEmpty) {
      _logger.w('Cannot fetch pending messages: not connected');
      return;
    }

    try {
      for (final entry in targets) {
        if (!entry.value.isConnected) continue;
        _logger.i('Fetching pending messages from server: ${entry.key}');
        await entry.value.sendGetPendingMessages();
      }
    } catch (error) {
      _logger.e('Failed to fetch pending messages: $error');
      _connectionError = 'Failed to fetch messages: $error';
      notifyListeners();
    }
  }

  /// Disconnect from WebSocket server
  void disconnect() {
    for (final id in _services.keys.toList()) {
      _disconnectServer(id);
    }
    _connectionError = null;
    notifyListeners();
  }

  /// Handle incoming WebSocket messages
  void _handleWebSocketMessage(
    pb.WebsocketMessage message,
    String serverId,
    String serverName,
  ) {
    _logger.d('Handling WebSocket message: ${message.cmd} (server=$serverId)');

    switch (message.cmd) {
      case WebSocketCommands.askQuestion:
        _handleAskQuestionMessage(
          message.askQuestionRequest,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.workReport:
        _handleWorkReportMessage(
          message.workReportRequest,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.askQuestionReplyNotification:
        _handleAskQuestionReplyNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.workReportReplyNotification:
        _handleWorkReportReplyNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.getPendingMessages:
        _handleGetPendingMessagesResponse(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.requestCancelled:
        _handleRequestCancelledNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.getOnlineUsers:
        _handleGetOnlineUsersResponse(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.chatMessageNotification:
        _handleChatMessageNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.userConnectionStatusNotification:
        _handleUserConnectionStatusNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.forwardStateQuery:
        unawaited(_handleForwardStateQuery(
          message,
          serverId: serverId,
          serverName: serverName,
        ));
        break;
      case WebSocketCommands.forwardStateQueryResponse:
        _handleForwardStateQueryResponse(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.forwardStateChanged:
        _handleForwardStateChangedNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.forwardDeliveryError:
        _handleForwardDeliveryErrorNotification(
          message,
          serverId: serverId,
          serverName: serverName,
        );
        break;
      case WebSocketCommands.resetTimeoutResponse:
        // The server only replies when a reset had no effect, i.e. the request
        // is no longer pending (already replied, cancelled or expired).
        // Successful resets are silent, so this path stays quiet by design;
        // it is handled explicitly to avoid an "unknown command" warning.
        _handleResetTimeoutResponse(message, serverId: serverId);
        break;
      case WebSocketCommands.requestTimeoutUpdated:
        _handleRequestTimeoutUpdated(message, serverId: serverId);
        break;
      default:
        _logger.w('Unknown message command: ${message.cmd}');
    }
  }

  /// 推送路径去重：同一 serverId|requestId 已存在则丢弃。
  /// pending 拉取先于推送到达、或底层重连产生重复帧时，防止列表出现两条相同内容。
  bool _hasMessageForRequest(String serverId, String requestId) {
    if (requestId.isEmpty) return false;
    final key = '$serverId|$requestId';
    return _messages.any((m) => '${m.serverId ?? ""}|${m.requestId}' == key);
  }

  @visibleForTesting
  void handleAskQuestionForTesting(
    pb.AskQuestionRequest request, {
    required String serverId,
    required String serverName,
  }) {
    _handleAskQuestionMessage(
      request,
      serverId: serverId,
      serverName: serverName,
    );
  }

  @visibleForTesting
  void handleWorkReportForTesting(
    pb.WorkReportRequest request, {
    required String serverId,
    required String serverName,
  }) {
    _handleWorkReportMessage(
      request,
      serverId: serverId,
      serverName: serverName,
    );
  }

  /// Handle ask question message
  void _handleAskQuestionMessage(
    pb.AskQuestionRequest request, {
    required String serverId,
    required String serverName,
  }) {
    if (_hasMessageForRequest(serverId, request.iD)) {
      _logger.d('Skipped duplicated AskQuestion push: ${request.iD}');
      return;
    }
    final chatMessage = ChatMessage.fromAskQuestionRequest(
      request,
      serverId: serverId,
      serverName: serverName,
    );
    _addMessage(chatMessage);
    final questionText =
        request.request.questions.map((q) => q.question).join('\n\n');
    _logger.i('Received question: $questionText');

    if (_playMcpQuestionSound && _shouldPlayInAppSound) {
      _audioPlayer.play(AssetSource('sounds/question.wav'),
          volume: _mcpQuestionSoundVolume);
    }

    _handleDesktopAttentionOnNewPendingItem(
      title: 'New question',
      body: questionText,
      mode: _askQuestionAttentionMode,
    );
  }

  /// Handle work report message
  void _handleWorkReportMessage(
    pb.WorkReportRequest request, {
    required String serverId,
    required String serverName,
  }) {
    if (_hasMessageForRequest(serverId, request.iD)) {
      _logger.d('Skipped duplicated WorkReport push: ${request.iD}');
      return;
    }
    final chatMessage = ChatMessage.fromWorkReportRequest(
      request,
      serverId: serverId,
      serverName: serverName,
    );
    _addMessage(chatMessage);
    _logger.i('Received work report: ${request.request.summary}');

    if (_playWorkReportSound && _shouldPlayInAppSound) {
      _audioPlayer.play(AssetSource('sounds/report.wav'),
          volume: _mcpWorkReportSoundVolume);
    }

    _handleDesktopAttentionOnNewPendingItem(
      title: 'New Workreport',
      body: request.request.summary,
      mode: _workReportAttentionMode,
    );
  }

  Future<void> _handleDesktopAttentionOnNewPendingItem({
    required String title,
    required String body,
    required DesktopMcpAttentionMode mode,
  }) async {
    final windowService = WindowService();

    if (!windowService.isDesktop) {
      return;
    }

    final hasPendingItems =
        pendingQuestions.isNotEmpty || pendingTasks.isNotEmpty;
    if (!hasPendingItems) {
      return;
    }

    await _applyDesktopAttention(title: title, body: body, mode: mode);
  }

  Future<void> _applyDesktopAttention({
    required String title,
    required String body,
    DesktopMcpAttentionMode? mode,
  }) async {
    final attentionMode = mode ?? _desktopMcpAttentionMode;
    if (attentionMode == DesktopMcpAttentionMode.none) {
      return;
    }

    final windowService = WindowService();
    if (!windowService.isDesktop) {
      return;
    }

    try {
      final isFocused = await windowService.isFocused();
      final isVisible = await windowService.isVisible();
      final shouldAttention = !isFocused || !isVisible;

      if (!shouldAttention) {
        return;
      }

      if (attentionMode == DesktopMcpAttentionMode.tray ||
          attentionMode == DesktopMcpAttentionMode.trayPopupOnTop) {
        await TrayService().showInfoNotification(title: title, body: body);
      }

      if (attentionMode == DesktopMcpAttentionMode.popup) {
        await windowService.bringToFrontWithoutOnTop();
      } else if (attentionMode == DesktopMcpAttentionMode.popupOnTop ||
          attentionMode == DesktopMcpAttentionMode.trayPopupOnTop) {
        await windowService.bringToFrontAndStay();

        if (pendingQuestions.isEmpty && pendingTasks.isEmpty) {
          Future.delayed(const Duration(seconds: 5), () async {
            final hasPending =
                pendingQuestions.isNotEmpty || pendingTasks.isNotEmpty;
            if (!hasPending) {
              await windowService.resetAlwaysOnTop();
            }
          });
        }
      }
    } catch (error) {
      _logger.e('Failed to apply desktop attention: $error');
    }
  }

  /// Handle ask question reply notification
  void _handleAskQuestionReplyNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    if (!message.hasAskQuestionRequest()) {
      _logger.w('AskQuestionReplyNotification missing request data');
      return;
    }

    final request = message.askQuestionRequest;
    final requestId = request.iD;

    _logger.i(
      'Ask question reply notification received for request: $requestId',
    );

    // Extract reply content from the response
    String? replyText;
    List<ContentItem> replyContents = [];

    if (message.hasAskQuestionResponse()) {
      final response = message.askQuestionResponse;

      // Extract text content from response
      for (final content in response.contents) {
        final contentItem = ContentItem.fromMcpResultContent(content);

        // Get the first text content as reply text
        if (replyText == null &&
            contentItem.isText &&
            contentItem.text != null) {
          replyText = contentItem.text!;
          // Do not add this text item to replyContents to avoid duplication
          continue;
        }

        replyContents.add(contentItem);
      }
    }

    // Find and update the existing message
    final messageIndex = _messages.indexWhere(
      (m) => m.requestId == requestId && m.serverId == serverId,
    );
    if (messageIndex != -1) {
      final existingMessage = _messages[messageIndex];

      // Only update if the message is still pending (not already replied by this client)
      if (existingMessage.status == MessageStatus.pending) {
        final repliedByNickname =
            message.nickname.isNotEmpty ? message.nickname : 'Other user';
        final updatedMessage = existingMessage.copyWith(
          status: MessageStatus.replied,
          replyText: replyText ?? 'Replied',
          contents: replyContents,
          repliedAt: DateTime.now(),
          repliedByCurrentUser: false,
          repliedByNickname: repliedByNickname,
        );
        _messages[messageIndex] = updatedMessage;
        _clearDraftsForMessage(existingMessage);
        notifyListeners();
        _updatePendingState();
        _logger.i(
          'Updated message $requestId status to replied (by another user) with content: $replyText',
        );

        // Show notification to user
        _showReplyNotification(
          'Question has been replied by another user',
          replyText ?? existingMessage.question ?? '',
        );
      }
    } else {
      _logger.w(
        'Message with request ID $requestId not found for reply notification',
      );
    }
  }

  /// Handle work report reply notification
  void _handleWorkReportReplyNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    if (!message.hasWorkReportRequest()) {
      _logger.w('WorkReportReplyNotification missing request data');
      return;
    }

    final request = message.workReportRequest;
    final requestId = request.iD;

    _logger.i(
      'Task work report reply notification received for request: $requestId',
    );

    // Extract reply content from the response
    String? replyText;
    List<ContentItem> replyContents = [];

    if (message.hasWorkReportResponse()) {
      final response = message.workReportResponse;

      // Extract text content from response
      for (final content in response.contents) {
        final contentItem = ContentItem.fromMcpResultContent(content);

        // Get the first text content as reply text
        if (replyText == null &&
            contentItem.isText &&
            contentItem.text != null) {
          replyText = contentItem.text!;
          // Do not add this text item to replyContents to avoid duplication
          continue;
        }

        replyContents.add(contentItem);
      }
    }

    // Find and update the existing message
    final messageIndex = _messages.indexWhere((m) => m.requestId == requestId);
    if (messageIndex != -1) {
      final existingMessage = _messages[messageIndex];

      // Only update if the message is still pending (not already confirmed by this client)
      if (existingMessage.status == MessageStatus.pending) {
        final repliedByNickname =
            message.nickname.isNotEmpty ? message.nickname : 'Other user';
        final updatedMessage = existingMessage.copyWith(
          status: MessageStatus.confirmed,
          replyText: replyText ?? 'Confirmed',
          contents: replyContents,
          repliedAt: DateTime.now(),
          repliedByCurrentUser: false,
          repliedByNickname: repliedByNickname,
        );
        _messages[messageIndex] = updatedMessage;
        _clearDraftsForMessage(existingMessage);
        notifyListeners();
        _updatePendingState();
        _logger.i(
          'Updated message $requestId status to confirmed (by another user) with content: $replyText',
        );

        // Show notification to user
        _showReplyNotification(
          'Work report has been confirmed by another user',
          replyText ?? existingMessage.summary ?? '',
        );
      }
    } else {
      _logger.w(
        'Message with request ID $requestId not found for work report notification',
      );
    }
  }

  /// Handle request cancelled notification
  void _handleRequestCancelledNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    if (!message.hasRequestCancelledNotification()) {
      _logger.w('RequestCancelled message missing notification data');
      return;
    }

    final notification = message.requestCancelledNotification;
    final requestId = notification.requestId;
    final reason = notification.reason;
    final reasonCode = notification.reasonCode;
    final messageType = notification.messageType;

    _logger.i(
        'Request $requestId ($messageType) was cancelled: $reason ($reasonCode)');

    // Find and update the existing message
    final messageIndex = _messages.indexWhere((m) => m.requestId == requestId);
    if (messageIndex != -1) {
      final existingMessage = _messages[messageIndex];
      final updatedMessage = existingMessage.copyWith(
        status: MessageStatus.cancelled,
        cancelReason: reason.isNotEmpty ? reason : null,
        cancelReasonCode: reasonCode.isNotEmpty ? reasonCode : null,
      );
      _messages[messageIndex] = updatedMessage;
      _clearDraftsForMessage(existingMessage);

      _logger.d('Updated message $requestId status to cancelled');
      notifyListeners();
      _updatePendingState();
    } else {
      _logger.w(
        'Message with request ID $requestId not found for cancellation',
      );
    }
  }

  /// Handle get pending messages response
  void _handleGetPendingMessagesResponse(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    if (!message.hasGetPendingMessagesResponse()) {
      _logger.w('GetPendingMessages response missing response data');
      return;
    }

    final response = message.getPendingMessagesResponse;
    _logger.i('Received ${response.totalCount} pending messages from server');

    // Create a set of existing request IDs for fast lookup
    final existingKeys =
        _messages.map((m) => '${m.serverId ?? ""}|${m.requestId}').toSet();
    int addedCount = 0;

    // Convert pending messages to ChatMessage objects and merge
    for (final pendingMessage in response.pendingMessages) {
      ChatMessage? chatMessage;

      if (pendingMessage.messageType == 'AskQuestion' &&
          pendingMessage.hasAskQuestionRequest()) {
        chatMessage = ChatMessage.fromAskQuestionRequest(
          pendingMessage.askQuestionRequest,
          serverId: serverId,
          serverName: serverName,
        );
      } else if (pendingMessage.messageType == 'WorkReport' &&
          pendingMessage.hasWorkReportRequest()) {
        chatMessage = ChatMessage.fromWorkReportRequest(
          pendingMessage.workReportRequest,
          serverId: serverId,
          serverName: serverName,
        );
      }

      if (chatMessage != null) {
        // pendingMessage.expiresAt 是服务器当前的权威截止时间；嵌套的原始
        // Ask/WorkReport 请求里只有创建时的初始 expiresAt，可能被后续续期超越。
        if (pendingMessage.expiresAt.toInt() > 0) {
          chatMessage = chatMessage.copyWith(
            expiresAt: DateTime.fromMillisecondsSinceEpoch(
              pendingMessage.expiresAt.toInt(),
            ),
          );
        }
        // Only add if not already present
        final key = '${chatMessage.serverId ?? ""}|${chatMessage.requestId}';
        if (!existingKeys.contains(key)) {
          _messages.add(chatMessage);
          existingKeys.add(key);
          addedCount++;
          _logger.d(
            'Added pending message: ${chatMessage.id} (${chatMessage.type})',
          );
        } else {
          // 已存在的消息也要吸收权威 expiresAt：客户端离线期间可能错过
          // RequestTimeoutUpdated 广播，重连后的 pending 列表是补偿入口。
          final existingIndex = _messages.indexWhere(
            (m) => '${m.serverId ?? ""}|${m.requestId}' == key,
          );
          if (existingIndex != -1) {
            final current = _messages[existingIndex];
            if (current.status == MessageStatus.pending &&
                (current.expiresAt != chatMessage.expiresAt ||
                    current.timeoutSeconds != chatMessage.timeoutSeconds)) {
              _messages[existingIndex] = current.copyWith(
                expiresAt: chatMessage.expiresAt ?? current.expiresAt,
                timeoutSeconds:
                    chatMessage.timeoutSeconds ?? current.timeoutSeconds,
              );
              _logger.d(
                'Updated authoritative expiry for pending message: ${chatMessage.requestId}',
              );
            }
          } else {
            _logger.d(
              'Skipped existing pending message: ${chatMessage.requestId}',
            );
          }
        }
      } else {
        _logger.w(
          'Failed to convert pending message: ${pendingMessage.messageType}',
        );
      }
    }

    _logger.i(
      'Successfully loaded $addedCount new pending messages. Total: ${_messages.length}',
    );
    // pending 列表是该服务器请求的权威视图：借此丢弃已无对应消息的草稿
    _pruneDraftsForServer(serverId);
    notifyListeners();
    _updatePendingState();
  }

  /// Reply to a question
  Future<void> replyToQuestion(
    String messageId,
    String replyText, {
    List<AttachmentItem>? attachments,
  }) async {
    // Apply suffix text to reply
    final finalReplyText = _applySuffixText(replyText);

    final message = _messages.firstWhere((m) => m.id == messageId);
    if (message.type != MessageType.question) return;

    final serverId = message.serverId;
    if (serverId == null || !_services.containsKey(serverId)) {
      _logger.w('Cannot reply: unknown serverId for message $messageId');
      return;
    }

    try {
      // Create response
      final response = pb.AskQuestionResponse()
        ..iD = message.requestId
        ..isError = false;

      // Add text content if not empty
      if (finalReplyText.isNotEmpty) {
        response.contents.add(
          pb.McpResultContent()
            ..type = 1 // text content type
            ..text = (pb.TextContent()
              ..type = 'text'
              ..text = finalReplyText),
        );
      }

      // Add attachments
      if (attachments != null) {
        for (final attachment in attachments) {
          response.contents.add(attachment.toMcpResultContent());
        }
      }

      // Create original request for reply
      final originalRequest = pb.AskQuestionRequest()
        ..iD = message.requestId
        ..userToken = _currentToken ?? ''
        ..request = (pb.McpAskQuestionRequest()
          ..projectDirectory = message.projectDirectory ?? ''
          ..questions.add(pb.Question()..question = message.question ?? ''));

      // Send reply
      await _services[serverId]!.sendAskQuestionReply(
        originalRequest,
        response,
      );

      // Update message status
      final updatedMessage = message.copyWith(
        status: MessageStatus.replied,
        replyText: finalReplyText,
        repliedAt: DateTime.now(),
        repliedByCurrentUser: true,
      );
      _updateMessage(updatedMessage);

      // Save to in-memory history
      _addReplyHistory(finalReplyText);

      _logger.i('Question reply sent: $messageId');
      // Clear draft after successful send
      _clearDraftsForMessage(message);
    } catch (error) {
      _logger.e('Failed to reply to question: $error');
      _connectionError = 'Reply failed: $error';
      // Update message status to error
      final index = _messages.indexWhere((m) => m.id == messageId);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(
          status: MessageStatus.error,
        );
      }
      notifyListeners();
    }
  }

  /// Confirm a task
  Future<void> confirmTask(
    String messageId,
    String? confirmText, {
    List<AttachmentItem>? attachments,
  }) async {
    // Apply suffix text to confirm text
    final finalConfirmText = confirmText != null
        ? _applySuffixText(confirmText)
        : (_suffixText.trim().isNotEmpty
            ? _applySuffixText(confirmText ?? '')
            : null);

    final message = _messages.firstWhere((m) => m.id == messageId);
    if (message.type != MessageType.task) return;

    final serverId = message.serverId;
    if (serverId == null || !_services.containsKey(serverId)) {
      _logger.w('Cannot confirm: unknown serverId for message $messageId');
      return;
    }

    try {
      // Create response
      final response = pb.WorkReportResponse()
        ..iD = message.requestId
        ..isError = false;

      if (finalConfirmText != null && finalConfirmText.isNotEmpty) {
        response.contents.add(
          pb.McpResultContent()
            ..type = 1 // text content type
            ..text = (pb.TextContent()
              ..type = 'text'
              ..text = finalConfirmText),
        );
      }

      // Add attachments
      if (attachments != null) {
        for (final attachment in attachments) {
          response.contents.add(attachment.toMcpResultContent());
        }
      }

      // Create original request for reply
      final originalRequest = pb.WorkReportRequest()
        ..iD = message.requestId
        ..userToken = _currentToken ?? ''
        ..request = (pb.McpWorkReportRequest()
          ..projectDirectory = message.projectDirectory ?? ''
          ..summary = message.summary ?? '');

      // Send reply
      await _services[serverId]!.sendWorkReportReply(originalRequest, response);

      // Update message status
      final updatedMessage = message.copyWith(
        status: MessageStatus.confirmed,
        replyText: finalConfirmText,
        repliedAt: DateTime.now(),
        repliedByCurrentUser: true,
      );
      _updateMessage(updatedMessage);

      // Save to in-memory history if provided
      if (finalConfirmText != null && finalConfirmText.trim().isNotEmpty) {
        _addReplyHistory(finalConfirmText);
      }

      _logger.i('Task confirmed: $messageId');
      // Clear draft after successful confirm
      _clearDraftsForMessage(message);
    } catch (error) {
      _logger.e('Failed to confirm task: $error');
      _connectionError = 'Confirm failed: $error';
      // Update message status to error
      final index = _messages.indexWhere((m) => m.id == messageId);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(
          status: MessageStatus.error,
        );
      }
      notifyListeners();
    }
  }

  /// Add new message
  void _addMessage(ChatMessage message) {
    _messages.add(message);
    notifyListeners();
    _updatePendingState();
  }

  @visibleForTesting
  void addMessageForTesting(ChatMessage message) {
    _addMessage(message);
  }

  @visibleForTesting
  void updateMessageForTesting(ChatMessage message) {
    _updateMessage(message);
  }

  /// Registers [transport] under [serverId] so tests can drive the paths that
  /// depend on a live connection (e.g. ResetTimeout sending).
  @visibleForTesting
  void registerTransportForTesting(String serverId, WsTransport transport) {
    _services[serverId] = transport;
  }

  /// Number of tracked ResetTimeout throttle entries; used to assert that the
  /// bookkeeping does not leak.
  @visibleForTesting
  int get resetTimeoutThrottleEntryCount => _lastResetTimeoutSent.length;

  /// Exposes the pending-list pruning so tests can assert it also drops the
  /// ResetTimeout throttle bookkeeping.
  @visibleForTesting
  void pruneDraftsForServerForTesting(String serverId) {
    _pruneDraftsForServer(serverId);
  }

  /// Update existing message
  void _updateMessage(ChatMessage updatedMessage) {
    final index = _messages.indexWhere((m) => m.id == updatedMessage.id);
    if (index != -1) {
      _messages[index] = updatedMessage;
      notifyListeners();
      _updatePendingState();
    }
  }

  /// Clear all messages
  void clearMessages() {
    _messages.clear();
    _replyDrafts.clear();
    _askQuestionDrafts.clear();
    _lastResetTimeoutSent.clear();
    _scheduleDraftPersist();
    notifyListeners();
    _updatePendingState();
  }

  /// 清空已完结的消息（已回复/已取消/已过期等），保留待处理消息。
  /// 列表只存在内存里，清掉的消息不会被 pending 拉取复活。
  void clearHandledMessages() {
    final removed = _messages
        .where(
          (m) => !(m.needsUserAction && m.status != MessageStatus.expired),
        )
        .toList();
    if (removed.isEmpty) return;
    final removedIds = removed.map((m) => m.id).toSet();
    final removedKeys = removed.map(draftKeyOf).toSet();
    _messages.removeWhere((m) => removedIds.contains(m.id));
    // 顺带清掉这些消息上遗留的未发送草稿
    _replyDrafts.removeWhere((key, _) => removedKeys.contains(key));
    _askQuestionDrafts.removeWhere((key, _) => removedKeys.contains(key));
    _lastResetTimeoutSent.removeWhere((key, _) => removedKeys.contains(key));
    _scheduleDraftPersist();
    notifyListeners();
    _updatePendingState();
  }

  /// 是否有可回复消息上的未发送草稿：有则说明用户正在回复途中，
  /// 新消息到达时不应抢走滚动位置
  bool get hasActiveReplyDraft {
    if (_replyDrafts.isEmpty) return false;
    final replyableKeys = _messages
        .where((m) => m.needsUserAction && m.status != MessageStatus.expired)
        .map(draftKeyOf)
        .toSet();
    return _replyDrafts.entries.any(
      (e) => e.value.trim().isNotEmpty && replyableKeys.contains(e.key),
    );
  }

  /// Find the earliest replyable message
  ChatMessage? findEarliestReplyableMessage() {
    final replyableMessages = _messages
        .where((m) => m.needsUserAction && m.status != MessageStatus.expired)
        .toList();

    if (replyableMessages.isEmpty) {
      _logger.d('No replyable messages found');
      return null;
    }

    // Sort by timestamp to find the earliest
    replyableMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final earliest = replyableMessages.first;

    _logger.i('Found earliest replyable message: ${earliest.id}');
    return earliest;
  }

  /// Find the latest replyable message
  ChatMessage? findLatestReplyableMessage() {
    final replyableMessages = _messages
        .where((m) => m.needsUserAction && m.status != MessageStatus.expired)
        .toList();

    if (replyableMessages.isEmpty) {
      _logger.d('No replyable messages found');
      return null;
    }

    // Sort by timestamp to find the latest
    replyableMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final latest = replyableMessages.last;

    _logger.i('Found latest replyable message: ${latest.id}');
    return latest;
  }

  /// Save connection info
  Future<void> _saveConnectionInfo(String serverUrl, String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConfig.serverUrlStorageKey, serverUrl);
      await prefs.setString(AppConfig.tokenStorageKey, token);
    } catch (error) {
      _logger.e('Failed to save connection info: $error');
    }
  }

  /// Load nickname from SharedPreferences
  Future<String> _loadNickname() async {
    if (_nicknameLoadCompleter != null) {
      return _nicknameLoadCompleter!.future;
    }

    _nicknameLoadCompleter = Completer<String>();

    try {
      final prefs = await SharedPreferences.getInstance();
      final nickname = prefs.getString(AppConfig.nicknameStorageKey);
      if (nickname != null && nickname.isNotEmpty) {
        _nickname = nickname;
        _nicknameLoadCompleter!.complete(nickname);
        notifyListeners();
        return nickname;
      }
      // Generate and save default nickname if none exists
      final defaultNickname = _generateDefaultNickname();
      await prefs.setString(AppConfig.nicknameStorageKey, defaultNickname);
      _nickname = defaultNickname;
      _nicknameLoadCompleter!.complete(defaultNickname);
      notifyListeners();
      return defaultNickname;
    } catch (error) {
      _logger.e('Failed to load nickname: $error');
      final def = _generateDefaultNickname();
      _nickname = def;
      if (!_nicknameLoadCompleter!.isCompleted) {
        _nicknameLoadCompleter!.complete(def);
      }
      notifyListeners();
      return def;
    }
  }

  /// Generate a default nickname
  String _generateDefaultNickname() {
    final adjectives = [
      'Smart',
      'Diligent',
      'Friendly',
      'Active',
      'Creative',
      'Professional',
    ];
    final nouns = [
      'Developer',
      'User',
      'Assistant',
      'Partner',
      'Colleague',
      'Friend',
    ];

    final now = DateTime.now();
    final adjective = adjectives[now.millisecond % adjectives.length];
    final noun = nouns[now.second % nouns.length];
    final number = now.millisecond % 1000;

    return '$adjective$noun$number';
  }

  /// Update nickname and send to server
  Future<void> updateNickname(String nickname) async {
    try {
      // Save locally
      _nickname = nickname;
      notifyListeners();

      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConfig.nicknameStorageKey, nickname);

      // Update all services (even if not connected, so it's used on reconnect)
      for (final svc in _services.values) {
        await svc.updateNickname(nickname);
      }

      if (_isConnected) {
        _logger.i('Nickname updated and sent to connected servers: $nickname');
      } else {
        _logger.i(
          'Nickname saved locally, will be sent on next connection: $nickname',
        );
      }
    } catch (error) {
      _logger.e('Failed to update nickname: $error');
      rethrow;
    }
  }

  /// Load suffix text from SharedPreferences
  Future<void> _loadSuffixText() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final suffix = prefs.getString(AppConfig.suffixTextStorageKey);
      _suffixText = suffix ??
          ', 完成后调用agent assistant mcp tool `ask_question`,timeout参数=360000,根据回应继续处理';
      _suffixTextEnabled =
          prefs.getBool(AppConfig.suffixTextEnabledStorageKey) ?? true;
      notifyListeners();
    } catch (error) {
      _logger.e('Failed to load suffix text: $error');
      _suffixText =
          ', 完成后调用agent assistant mcp tool `ask_question`,timeout参数=360000,根据回应继续处理';
      _suffixTextEnabled = true;
    }
  }

  /// Update suffix text and save to SharedPreferences
  Future<void> setSuffixText(String suffixText) async {
    try {
      _suffixText = suffixText;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConfig.suffixTextStorageKey, suffixText);
      _logger.i('Suffix text updated: $suffixText');
    } catch (error) {
      _logger.e('Failed to save suffix text: $error');
      rethrow;
    }
  }

  /// Update suffix text enabled state and save to SharedPreferences
  Future<void> setSuffixTextEnabled(bool enabled) async {
    try {
      _suffixTextEnabled = enabled;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConfig.suffixTextEnabledStorageKey, enabled);
      _logger.i('Suffix text enabled state updated: $enabled');
    } catch (error) {
      _logger.e('Failed to save suffix text enabled state: $error');
      rethrow;
    }
  }

  /// Apply suffix text to user input
  String _applySuffixText(String userInput) {
    if (!_suffixTextEnabled) return userInput;

    final lowerInput = userInput.trim().toLowerCase();
    // Do not attach suffix text if the reply explicitly contains standby instructions
    if (lowerInput.contains('standby.')) {
      return userInput;
    }

    final trimmedSuffix = _suffixText.trim();
    if (trimmedSuffix.isEmpty) {
      return userInput;
    }

    final trimmedInput = userInput.trim();
    if (trimmedInput.isEmpty) {
      return trimmedSuffix;
    }

    return '$trimmedInput\n$trimmedSuffix';
  }

  /// Show notification for reply/confirmation by another user
  void _showReplyNotification(String title, String content) {
    _logger.i('Showing reply notification: $title - $content');

    // For now, just log the notification
    // In a full implementation, this could show a toast/snackbar
    // or trigger a system notification

    // The UI will automatically update due to notifyListeners() being called
    // when the message status is updated
  }

  /// Handle get online users response
  void _handleGetOnlineUsersResponse(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    if (!message.hasGetOnlineUsersResponse()) {
      _logger.w('GetOnlineUsers response missing response data');
      return;
    }

    final response = message.getOnlineUsersResponse;
    _logger.i('Received ${response.totalCount} online users from server');

    // Replace online users for this server
    _onlineUsers.removeWhere((u) => u.serverId == serverId);
    for (final user in response.onlineUsers) {
      _onlineUsers.add(
        DisplayOnlineUser(
          serverId: serverId,
          serverName: serverName,
          user: user,
        ),
      );
    }
    notifyListeners();

    _logger.i('Updated online users list: ${_onlineUsers.length} users');
  }

  Future<void> _handleForwardStateQuery(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) async {
    _logger.d('Handle ForwardStateQuery from server: $serverName');
    if (!message.hasForwardStateQueryRequest()) {
      return;
    }

    final request = message.forwardStateQueryRequest;
    final requesterClientId = request.requesterClientId;
    if (requesterClientId.isEmpty) {
      return;
    }

    final svc = _services[serverId];
    if (svc == null || !svc.isConnected) {
      return;
    }

    final windows = _autoForwardToSystemInput
        ? await _listLocalForwardWindowsPb()
        : <pb.ForwardWindowItem>[];

    await svc.sendForwardStateQueryResponse(
      requestId: request.requestId,
      targetClientId: requesterClientId,
      responderClientId: currentClientIdForServer(serverId) ?? '',
      forwardEnabled: _autoForwardToSystemInput,
      windows: windows,
    );
  }

  void _handleForwardStateQueryResponse(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    _logger.d('Handle ForwardStateQueryResponse from server: $serverName');
    if (!message.hasForwardStateQueryResponse()) {
      return;
    }

    final response = message.forwardStateQueryResponse;
    final targetClientId = currentClientIdForServer(serverId);
    if (targetClientId == null || response.targetClientId != targetClientId) {
      return;
    }

    final responderClientId = response.responderClientId;
    if (responderClientId.isEmpty) {
      return;
    }

    final sessionFromRequest =
        _forwardQueryRequestToSession.remove(response.requestId);
    final sessionKey =
        sessionFromRequest ?? _chatKey(serverId, responderClientId);

    _updatePeerForwardState(
      sessionKey,
      forwardEnabled: response.forwardEnabled,
      windows: response.windows,
    );
    notifyListeners();
  }

  void _handleForwardStateChangedNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    _logger.d('Handle ForwardStateChanged from server: $serverName');
    if (!message.hasForwardStateChangedNotification()) {
      return;
    }

    final notification = message.forwardStateChangedNotification;
    final sourceClientId = notification.sourceClientId;
    if (sourceClientId.isEmpty) {
      return;
    }

    final sessionKey = _chatKey(serverId, sourceClientId);
    _updatePeerForwardState(
      sessionKey,
      forwardEnabled: notification.forwardEnabled,
      windows: notification.windows,
    );
    notifyListeners();
  }

  void _handleForwardDeliveryErrorNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    _logger.d('Handle ForwardDeliveryError from server: $serverName');
    if (!message.hasForwardDeliveryErrorNotification()) {
      return;
    }

    final notification = message.forwardDeliveryErrorNotification;
    final me = currentClientIdForServer(serverId);
    if (me == null || notification.targetClientId != me) {
      return;
    }

    final peerClientId = notification.peerClientId;
    if (peerClientId.isEmpty) {
      return;
    }

    final sessionKey = _chatKey(serverId, peerClientId);
    final state = _peerForwardStates[sessionKey];
    if (state != null) {
      final filtered = state.windows
          .where((w) => w.windowId != notification.invalidWindowId)
          .toList();
      _peerForwardStates[sessionKey] = _PeerForwardState(
        forwardEnabled: state.forwardEnabled,
        windows: filtered,
        updatedAt: DateTime.now(),
      );
    }

    _forwardSelections[sessionKey] = const _ForwardSelection(
      mode: pb.ForwardTarget_Mode.FOCUSED_WINDOW,
      windowId: null,
    );
    notifyListeners();
  }

  @visibleForTesting
  void handleGetPendingMessagesResponseForTesting(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    _handleGetPendingMessagesResponse(
      message,
      serverId: serverId,
      serverName: serverName,
    );
  }

  @visibleForTesting
  void handleRequestTimeoutUpdatedForTesting(
    pb.WebsocketMessage message, {
    required String serverId,
  }) {
    _handleRequestTimeoutUpdated(message, serverId: serverId);
  }

  /// Handle the server-authoritative timeout update broadcast. 同一 token 的
  /// 任意客户端续期或输入活动都会触发该通知，因此这里只更新 expiresAt，具体
  /// 倒计时由 UI 每秒自行渲染。
  void _handleRequestTimeoutUpdated(
    pb.WebsocketMessage message, {
    required String serverId,
  }) {
    if (!message.hasRequestTimeoutUpdatedNotification()) {
      _logger.w('RequestTimeoutUpdated missing notification data');
      return;
    }

    final notification = message.requestTimeoutUpdatedNotification;
    final index = _messages.indexWhere(
      (m) => m.requestId == notification.requestId && m.serverId == serverId,
    );
    if (index == -1) {
      _logger.d(
        'Timeout update for unknown request ${notification.requestId} from $serverId',
      );
      return;
    }

    final current = _messages[index];
    if (current.status != MessageStatus.pending) return;

    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      notification.expiresAt.toInt(),
    );
    if (current.expiresAt?.millisecondsSinceEpoch ==
        expiresAt.millisecondsSinceEpoch) {
      return;
    }

    _messages[index] = current.copyWith(
      expiresAt: expiresAt,
      timeoutSeconds: notification.inactivityTimeout > 0
          ? notification.inactivityTimeout
          : current.timeoutSeconds,
    );
    notifyListeners();
  }

  /// Handle a ResetTimeoutResponse, which the server sends only when a reset
  /// had no effect: the request is no longer pending on the server side
  /// (already answered, cancelled or expired). Successful resets are silent.
  ///
  /// We only drop the throttle bookkeeping: the pending-list refresh that
  /// follows the corresponding cancellation notification reconciles the message
  /// state, so reacting harder here would fight that path.
  void _handleResetTimeoutResponse(
    pb.WebsocketMessage message, {
    required String serverId,
  }) {
    final response = message.resetTimeoutResponse;
    if (response.success) {
      // Defensive: a success frame is not expected, nothing to do.
      return;
    }
    _logger.d(
      'ResetTimeout rejected by $serverId for request ${response.requestId}: '
      'request is no longer pending',
    );
    _lastResetTimeoutSent.remove('$serverId|${response.requestId}');
  }

  /// Handle chat message notification
  void _handleChatMessageNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    // Use print for debug output in all modes
    print('[ChatNotification] Received ChatMessageNotification');

    if (!message.hasChatMessageNotification()) {
      print(
        '[ChatNotification] ⚠️ ChatMessageNotification missing notification data',
      );
      return;
    }

    final notification = message.chatMessageNotification;
    final chatMessage = notification.chatMessage;
    final notificationKey = _chatNotificationKey(serverId, chatMessage);
    if (_processedChatNotificationKeys.contains(notificationKey)) {
      _logger.d('Duplicate chat notification ignored: $notificationKey');
      return;
    }
    _processedChatNotificationKeys.add(notificationKey);

    print(
      '[ChatNotification] Message from ${chatMessage.senderNickname} (${chatMessage.senderClientId})',
    );
    print(
      '[ChatNotification] Message content length: ${chatMessage.content.length}',
    );
    print(
      '[ChatNotification] Message content: ${chatMessage.content.length > 100 ? "${chatMessage.content.substring(0, 100)}..." : chatMessage.content}',
    );

    // Add to chat messages map
    final senderId = chatMessage.senderClientId;
    final key = _chatKey(serverId, senderId);
    if (!_chatMessages.containsKey(key)) {
      _chatMessages[key] = [];
    }
    _chatMessages[key]!.add(chatMessage);

    notifyListeners();

    // Auto forward to system input if enabled and message is from another user
    print(
      '[ChatNotification] Auto forward setting: $_autoForwardToSystemInput',
    );
    print(
      '[ChatNotification] Current client ID: ${_services[serverId]?.clientId}',
    );
    print('[ChatNotification] Sender ID: $senderId');
    print(
      '[ChatNotification] Is from other user: ${senderId != _services[serverId]?.clientId}',
    );

    if (_autoForwardToSystemInput &&
        senderId != _services[serverId]?.clientId) {
      print(
        '[ChatNotification] ✅ Conditions met for auto-forwarding, scheduling microtask...',
      );
      // Use microtask to defer auto-forwarding until after the current build cycle
      Future.microtask(() {
        print(
          '[ChatNotification] Microtask executing, calling _autoForwardMessageToSystemInput...',
        );
        _autoForwardMessageToSystemInput(
          chatMessage.content,
          serverId: serverId,
          senderClientId: senderId,
          forwardTarget:
              chatMessage.hasForwardTarget() ? chatMessage.forwardTarget : null,
        );
      });
      // Don't bring window to front when auto-forwarding is enabled
      print(
        '[ChatNotification] Auto-forwarding enabled, not bringing window to front',
      );
    } else {
      print('[ChatNotification] ❌ Auto-forwarding conditions not met');
      if (!_autoForwardToSystemInput) {
        print('[ChatNotification] Reason: Auto-forward is disabled');
      }
      if (senderId == _services[serverId]?.clientId) {
        print('[ChatNotification] Reason: Message is from current user');
      }
      _applyDesktopAttention(title: 'New message', body: chatMessage.content);
    }
  }

  /// Handle user connection status notification
  void _handleUserConnectionStatusNotification(
    pb.WebsocketMessage message, {
    required String serverId,
    required String serverName,
  }) {
    _logger.i('Received UserConnectionStatusNotification: ${message.cmd}');

    if (!message.hasUserConnectionStatusNotification()) {
      _logger.w('UserConnectionStatusNotification missing notification data');
      return;
    }

    final notification = message.userConnectionStatusNotification;
    final user = notification.user;
    final status = notification.status;

    _logger.i(
      'Processing user connection status: $status for user: ${user.nickname} (${user.clientId})',
    );

    if (status == 'connected') {
      // Add or update user in online users list
      final existingIndex = _onlineUsers.indexWhere(
        (u) => u.serverId == serverId && u.user.clientId == user.clientId,
      );

      if (user.clientId != currentClientIdForServer(serverId)) {
        if (existingIndex == -1) {
          _onlineUsers.add(
            DisplayOnlineUser(
              serverId: serverId,
              serverName: serverName,
              user: user,
            ),
          );
          _logger.i(
            '✅ User ${user.nickname} (${user.clientId}) added to online users list',
          );
        } else {
          // Update existing user info (nickname might have changed)
          _onlineUsers[existingIndex] = DisplayOnlineUser(
            serverId: serverId,
            serverName: serverName,
            user: user,
          );
          _logger.i(
            '✅ User ${user.nickname} (${user.clientId}) info updated in online users list',
          );
        }
      } else {
        _logger.d('Ignoring connection status for current user');
      }
    } else if (status == 'disconnected') {
      // Remove user from online users list
      final userIndex = _onlineUsers.indexWhere(
        (u) => u.serverId == serverId && u.user.clientId == user.clientId,
      );
      if (userIndex != -1) {
        final disconnectedUser = _onlineUsers[userIndex];
        _onlineUsers.removeAt(userIndex);
        final disconnectedSessionKey = _chatKey(serverId, user.clientId);
        _peerForwardStates.remove(disconnectedSessionKey);
        _forwardSelections.remove(disconnectedSessionKey);
        _logger.i(
          '✅ User ${disconnectedUser.user.nickname} (${disconnectedUser.user.clientId}) removed from online users list',
        );

        // Close chat dialog if it's open for this user
        if (_activeChatUserKey == _chatKey(serverId, user.clientId)) {
          setActiveChatUser(null);
          _logger.i(
            '✅ Closed chat dialog for disconnected user ${user.clientId}',
          );
        }
      } else {
        _logger.w(
          '⚠️ User ${user.nickname} (${user.clientId}) not found in online users list',
        );
      }
    }

    notifyListeners();
  }

  /// Request online users from all connected servers
  Future<void> requestOnlineUsersAll() async {
    try {
      for (final entry in _services.entries) {
        if (!entry.value.isConnected) continue;
        await entry.value.sendGetOnlineUsers();
      }
      _logger.i('Online users request sent (all servers)');
    } catch (error) {
      _logger.e('Failed to request online users: $error');
    }
  }

  Future<void> requestOnlineUsersForServer({required String serverId}) async {
    final svc = _services[serverId];
    if (svc == null || !svc.isConnected) {
      _logger.w('Cannot request online users: server not connected: $serverId');
      return;
    }
    try {
      await svc.sendGetOnlineUsers();
      _logger.i('Online users request sent: $serverId');
    } catch (error) {
      _logger.e('Failed to request online users ($serverId): $error');
    }
  }

  /// Send chat message to another user
  Future<void> sendChatMessage(
    String receiverClientId,
    String content, {
    required String serverId,
  }) async {
    await _sendChatMessageInternal(
      serverId,
      receiverClientId,
      content,
      notifyUI: true,
    );
    // Chat messages don't count toward MCP pending, but keep tray in sync anyway
    _updateTrayPendingCount();
  }

  /// Send chat message without triggering UI updates (for auto-send)
  Future<void> sendChatMessageSilent(
    String receiverClientId,
    String content, {
    required String serverId,
  }) async {
    await _sendChatMessageInternal(
      serverId,
      receiverClientId,
      content,
      notifyUI: false,
    );
    _updateTrayPendingCount();
  }

  Future<void> _sendChatMessageInternal(
    String serverId,
    String receiverClientId,
    String content, {
    required bool notifyUI,
  }) async {
    final svc = _services[serverId];

    // Create local message first to show it in UI immediately
    final messageId = 'local-${DateTime.now().millisecondsSinceEpoch}';
    final key = _chatKey(serverId, receiverClientId);
    if (!_chatMessages.containsKey(key)) {
      _chatMessages[key] = [];
    }

    final localMessage = pb.ChatMessage()
      ..messageId = messageId
      ..senderClientId = svc?.clientId ?? ''
      ..senderNickname = _nickname ?? 'Me'
      ..receiverClientId = receiverClientId
      ..receiverNickname = ''
      ..content = content
      ..sentAt = Int64(DateTime.now().millisecondsSinceEpoch ~/ 1000);

    final forwardTarget = _buildForwardTargetForSession(key);
    if (forwardTarget != null) {
      localMessage.forwardTarget = forwardTarget;
    }

    _chatMessages[key]!.add(localMessage);
    if (notifyUI) {
      notifyListeners();
    }

    if (svc == null || !svc.isConnected) {
      _logger.w('Cannot send chat message: not connected');
      _failedChatMessageIds.add(messageId);
      if (notifyUI) {
        notifyListeners();
      }
      return;
    }

    try {
      await svc.sendChatMessage(
        receiverClientId,
        content,
        forwardTarget: forwardTarget,
      );
      _logger.i(
        'Chat message sent to $receiverClientId: $content (UI notify: $notifyUI)',
      );
    } catch (error) {
      _logger.e('Failed to send chat message: $error');
      _failedChatMessageIds.add(messageId);
      if (notifyUI) {
        notifyListeners();
      }
    }
  }

  /// Check if a chat message failed to send
  bool isChatMessageFailed(String messageId) {
    return _failedChatMessageIds.contains(messageId);
  }

  /// Set active chat user
  void setActiveChatUser(String? userId) {
    _activeChatUserKey = userId;
    if (userId != null) {
      final parts = userId.split('|');
      if (parts.length == 2) {
        unawaited(requestForwardStateForChat(
          serverId: parts[0],
          peerClientId: parts[1],
        ));
      }
    }
    notifyListeners();
  }

  /// Get chat messages for a specific user
  List<pb.ChatMessage> getChatMessages(String serverId, String userId) {
    final key = _chatKey(serverId, userId);
    final messages = _chatMessages[key] ?? [];
    return messages;
  }

  /// Load auto forward to system input setting
  Future<void> _loadAutoForwardSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _autoForwardToSystemInput =
          prefs.getBool('auto_forward_to_system_input') ?? false;
      _logger.i('Loaded auto forward setting: $_autoForwardToSystemInput');
      if (_autoForwardToSystemInput) {
        unawaited(_checkForwardInputDependencyOnStartup());
      }
    } catch (error) {
      _logger.e('Failed to load auto forward setting: $error');
      _autoForwardToSystemInput = false;
    }
  }

  Future<void> _checkForwardInputDependencyOnStartup() async {
    if (_hasShownForwardDependencyWarningOnStartup) return;
    _hasShownForwardDependencyWarningOnStartup = true;

    final availability = await SystemInputService.getAvailability();
    if (!availability.isMissingXdotool) return;

    for (int i = 0; i < 10; i++) {
      final context = navigatorKey.currentContext;
      if (context != null) {
        if (!context.mounted) {
          await Future.delayed(const Duration(milliseconds: 300));
          continue;
        }
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (l10n != null && messenger != null) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(l10n.forwardInputMissingXdotool),
              duration: const Duration(seconds: 4),
            ),
          );
          return;
        }
      }
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  /// Set auto forward to system input setting
  Future<void> setAutoForwardToSystemInput(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_forward_to_system_input', enabled);
      _autoForwardToSystemInput = enabled;
      notifyListeners();
      _logger.i('Auto forward setting updated: $enabled');

      for (final serverId in _services.keys) {
        unawaited(_broadcastForwardStateChanged(serverId));
      }
    } catch (error) {
      _logger.e('Failed to save auto forward setting: $error');
    }
  }

  /// Load chat settings
  Future<void> _loadChatSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _chatAutoSendInterval =
          prefs.getInt(AppConfig.chatAutoSendIntervalStorageKey) ??
              AppConfig.defaultChatAutoSendInterval;
      _timeoutExtensionSeconds = prefs.getInt(
            AppConfig.timeoutExtensionSecondsStorageKey,
          ) ??
          AppConfig.defaultTimeoutExtensionSeconds;
      _timeoutExtensionSeconds = _timeoutExtensionSeconds
          .clamp(
            AppConfig.minTimeoutExtensionSeconds,
            AppConfig.maxTimeoutExtensionSeconds,
          )
          .toInt();
      _useInteractiveAskQuestion =
          prefs.getBool('use_interactive_ask_question') ?? true;
      _suffixTextEnabled =
          prefs.getBool(AppConfig.suffixTextEnabledStorageKey) ?? true;
      // 焦点模式默认值：移动端开启，桌面端关闭
      _focusMode = prefs.getBool(AppConfig.focusModeStorageKey) ??
          (Platform.isAndroid || Platform.isIOS);
      notifyListeners();
    } catch (error) {
      _logger.e('Failed to load chat settings: $error');
    }
  }

  /// Set chat auto send interval
  Future<void> setChatAutoSendInterval(int seconds) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(AppConfig.chatAutoSendIntervalStorageKey, seconds);
      _chatAutoSendInterval = seconds;
      notifyListeners();
    } catch (error) {
      _logger.e('Failed to save chat auto send interval: $error');
    }
  }

  /// 设置刷新按钮每次使用的续期时长（秒）。
  Future<void> setTimeoutExtensionSeconds(int seconds) async {
    final clamped = seconds
        .clamp(
          AppConfig.minTimeoutExtensionSeconds,
          AppConfig.maxTimeoutExtensionSeconds,
        )
        .toInt();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        AppConfig.timeoutExtensionSecondsStorageKey,
        clamped,
      );
      _timeoutExtensionSeconds = clamped;
      notifyListeners();
    } catch (error) {
      _logger.e('Failed to save timeout extension seconds: $error');
    }
  }

  /// Auto forward message to system input
  Future<void> _autoForwardMessageToSystemInput(
    String content, {
    required String serverId,
    required String senderClientId,
    pb.ForwardTarget? forwardTarget,
  }) async {
    // Sanitize text: remove ANSI escape codes
    content = content.replaceAll(RegExp(r'\x1B\[[0-9;]*[a-zA-Z]'), '');

    // Use print for debug output in all modes
    print('[AutoForward] Starting auto forward to system input');
    print('[AutoForward] Content length: ${content.length}');
    print(
      '[AutoForward] Content preview: ${content.length > 100 ? "${content.substring(0, 100)}..." : content}',
    );

    try {
      // Check message length, if > 1000, ask for confirmation
      if (content.length > 1000) {
        print('[AutoForward] Content length > 1000, asking for confirmation');
        final context = navigatorKey.currentContext;
        if (context != null) {
          final l10n = AppLocalizations.of(context);
          if (l10n != null) {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l10n.forwardConfirmTitle),
                content: Text(l10n.forwardConfirmMessage(content.length)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(l10n.cancel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(l10n.confirm),
                  ),
                ],
              ),
            );

            if (confirmed != true) {
              print('[AutoForward] User cancelled forward');
              return;
            }
          }
        }
      }

      final String? targetWindowId = (forwardTarget != null &&
              forwardTarget.mode == pb.ForwardTarget_Mode.SPECIFIC_WINDOW &&
              forwardTarget.windowId.isNotEmpty)
          ? forwardTarget.windowId
          : null;

      print('[AutoForward] Calling SystemInputService.sendToSystemInput...');
      final stopwatch = Stopwatch()..start();
      final result = targetWindowId != null
          ? await SystemInputService.sendToSystemWindow(targetWindowId, content)
          : await SystemInputService.sendToSystemInputWithResult(content);
      stopwatch.stop();
      print(
        '[AutoForward] SystemInputService.sendToSystemInput returned in ${stopwatch.elapsedMilliseconds}ms',
      );

      if (result.success) {
        print(
          '[AutoForward] ✅ Successfully auto forwarded message to system input: ${content.length} characters',
        );
      } else {
        print(
          '[AutoForward] ❌ Failed to auto forward message to system input: ${result.error}',
        );

        if (result.windowNotFound &&
            targetWindowId != null &&
            targetWindowId.isNotEmpty) {
          final svc = _services[serverId];
          if (svc != null && svc.isConnected) {
            await svc.sendForwardDeliveryError(
              targetClientId: senderClientId,
              peerClientId: currentClientIdForServer(serverId) ?? '',
              invalidWindowId: targetWindowId,
              reason: 'window_not_found',
            );
          }
        }
      }
    } catch (error, stackTrace) {
      print(
        '[AutoForward] ❌ Exception during auto forward to system input: $error',
      );
      print('[AutoForward] Stack trace: $stackTrace');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_persistDraftsNow());
    for (final sub in _messageSubscriptions.values) {
      sub.cancel();
    }
    for (final sub in _connectionSubscriptions.values) {
      sub.cancel();
    }
    for (final sub in _statusSubscriptions.values) {
      sub.cancel();
    }
    for (final sub in _errorSubscriptions.values) {
      sub.cancel();
    }
    for (final svc in _services.values) {
      svc.dispose();
    }
    // Optionally, do not destroy tray globally here (it's app-wide service)
    super.dispose();
  }

  // Update tray pending count: number of messages that need user action
  void _updateTrayPendingCount() {
    try {
      final int count = pendingQuestions.length + pendingTasks.length;
      TrayService().setPendingCount(count);
    } catch (_) {}
  }

  // Update pending-related UI state: tray count + pending filter cleanup
  void _updatePendingState() {
    _updateTrayPendingCount();

    final int totalPending = pendingQuestions.length + pendingTasks.length;

    // Auto-disable filter when there are no pending items
    if (totalPending == 0 && _showOnlyPendingMessages) {
      _showOnlyPendingMessages = false;
      notifyListeners();
    }

    // Reset always on top when there are no pending messages
    if (totalPending == 0) {
      final windowService = WindowService();
      if (windowService.isDesktop) {
        windowService.resetAlwaysOnTop();
        _logger.d('Reset window always on top: no pending messages');
      }
    }
  }
}

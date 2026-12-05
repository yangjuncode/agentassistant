import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:logger/logger.dart';

import '../proto/agentassist.pb.dart';
import '../config/app_config.dart';
import 'ws_transport.dart';

// 保持旧导入路径可用（WebSocketServiceStatus 已移到 ws_transport.dart）
export 'ws_transport.dart' show WebSocketServiceStatus;

/// 直连 WebSocket 传输：桌面/移动通用默认实现。
/// 协议语义（发送助手、帧分发）继承自 [WsTransport]，
/// 这里只管链路：建连、登录等待、心跳、重连。
class WebSocketService extends WsTransport {
  static final Logger _logger = Logger(level: Level.nothing);

  WebSocketService({Duration? connectTimeout})
      : _connectTimeout = connectTimeout ??
            const Duration(milliseconds: AppConfig.connectionTimeoutMs);

  final Duration _connectTimeout;

  WebSocketChannel? _channel;
  HttpClient? _httpClient;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  Completer<void>? _loginCompleter;
  Timer? _loginTimeoutTimer;

  int _reconnectAttempts = 0;
  bool _isManuallyDisconnected = false;
  bool _isConnecting = false;

  /// Connect to WebSocket server
  @override
  Future<void> connect(String url, String token,
      {String? nickname, bool force = false}) async {
    if (_isConnecting && !force) return;

    // Clean up any existing connection before creating a new one
    _cleanup();

    this.url = url;
    this.token = token;
    this.nickname = nickname;
    serverVersion = null;
    _isConnecting = true;
    _isManuallyDisconnected = false;
    currentStatus = WebSocketServiceStatus.connecting;
    emitStatus(WebSocketServiceStatus.connecting);

    // Reset login wait state
    final loginCompleter = Completer<void>();
    _loginCompleter = loginCompleter;
    // 建连失败提前返回时该 future 可能无人 await，但 _failLoginIfPending
    // 仍会 completeError；预挂一个 catchError 标记已处理，await 处照常收到错误。
    loginCompleter.future.catchError((_) {});
    _loginTimeoutTimer?.cancel();
    _loginTimeoutTimer = Timer(const Duration(seconds: 5), () {
      if (!loginCompleter.isCompleted) {
        loginCompleter.completeError(
          TimeoutException('Login timeout', const Duration(seconds: 5)),
        );
      }
    });

    WebSocketChannel? channel;
    try {
      _logger.i('Connecting to WebSocket: $url');

      // 走 IOWebSocketChannel 开启协议层 ping：dart:io WebSocket 在
      // ping 后一个间隔内未收到 pong 即判死并关闭连接（goingAway），
      // 与 Android 端 OkHttp 看门狗一致，弱网下快速暴露半开链路。
      _httpClient = HttpClient();
      final pending = IOWebSocketChannel.connect(
        Uri.parse(url),
        pingInterval: const Duration(milliseconds: AppConfig.wsPingIntervalMs),
        customClient: _httpClient,
      );
      channel = pending;
      _channel = pending;

      // Listen to messages
      _subscription = pending.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDisconnection,
      );

      await pending.ready.timeout(_connectTimeout);

      if (!identical(_channel, pending)) {
        throw TimeoutException('Connect abandoned', _connectTimeout);
      }

      // Send login message
      await sendUserLogin();

      // Wait for login response before marking as connected.
      await loginCompleter.future;

      // Start heartbeat
      _startHeartbeat();

      _isConnecting = false;
      _reconnectAttempts = 0;
      emitConnection(true);
      currentStatus = WebSocketServiceStatus.connected;
      emitStatus(WebSocketServiceStatus.connected);

      _logger.i('WebSocket connected successfully');
    } catch (error) {
      if (channel != null && !identical(_channel, channel)) {
        _logger.w('Ignoring superseded connection failure: $error');
        return;
      }

      _isConnecting = false;
      _abortConnection();
      _logger.e('WebSocket connection failed: $error');
      emitError('Connection failed: $error');
      emitConnection(false);
      currentStatus = WebSocketServiceStatus.error;
      emitStatus(WebSocketServiceStatus.error);

      if (!_isManuallyDisconnected) {
        _scheduleReconnect();
      }
    }
  }

  void _abortConnection() {
    _loginTimeoutTimer?.cancel();
    _loginTimeoutTimer = null;

    final loginCompleter = _loginCompleter;
    _loginCompleter = null;
    if (loginCompleter != null && !loginCompleter.isCompleted) {
      loginCompleter.completeError(StateError('Connection aborted'));
    }

    _subscription?.cancel();
    _subscription = null;

    if (_channel != null) {
      try {
        _channel!.sink.close();
      } catch (error) {
        _logger.w('Error closing WebSocket channel: $error');
      }
      _channel = null;
    }

    _httpClient?.close(force: true);
    _httpClient = null;
  }

  /// Force reconnection irrespective of current state
  @override
  Future<void> forceReconnect() async {
    _logger.i('Forcing reconnection...');
    if (url != null && token != null) {
      // Cancel any pending reconnect timer
      _reconnectTimer?.cancel();
      // Reset attempts so we don't have a long delay if this fails
      _reconnectAttempts = 0;
      await connect(url!, token!, nickname: nickname, force: true);
    }
  }

  void _failLoginIfPending(Object error) {
    if (_loginCompleter != null && !_loginCompleter!.isCompleted) {
      _loginCompleter!.completeError(error);
    }
  }

  /// Disconnect from WebSocket server
  @override
  void disconnect() {
    _isManuallyDisconnected = true;
    _failLoginIfPending(StateError('Disconnected'));
    _cleanup();
    emitConnection(false);
    emitStatus(WebSocketServiceStatus.disconnected);
    _logger.i('WebSocket disconnected manually');
  }

  /// 登录结果：完成 connect() 等待
  @override
  void onLoginResult(bool success, String? errorMessage) {
    if (success) {
      if (_loginCompleter != null && !_loginCompleter!.isCompleted) {
        _loginCompleter!.complete();
      }
    } else {
      _failLoginIfPending(StateError('Login failed: $errorMessage'));
    }
  }

  /// Send protobuf message
  @override
  Future<void> sendFrame(WebsocketMessage message) async {
    if (_channel == null) {
      throw Exception('WebSocket not connected');
    }

    try {
      final data = message.writeToBuffer();
      _channel!.sink.add(data);
    } catch (error) {
      _logger.e('Failed to send message: $error');
      emitError('Failed to send message: $error');
      rethrow;
    }
  }

  /// Handle incoming messages
  void _handleMessage(dynamic data) {
    try {
      Uint8List bytes;
      if (data is List<int>) {
        bytes = Uint8List.fromList(data);
      } else if (data is String) {
        // Handle text messages as fallback
        _logger.w('Received text message, expected binary');
        return;
      } else {
        _logger.e('Unexpected message type: ${data.runtimeType}');
        return;
      }

      dispatchFrame(bytes);
    } catch (error) {
      _logger.e('Failed to parse message: $error');
      emitError('Failed to parse message: $error');
    }
  }

  /// Handle WebSocket errors
  void _handleError(error) {
    _logger.e('WebSocket error: $error');
    emitError('Connection error: $error');
    emitConnection(false);
    currentStatus = WebSocketServiceStatus.error;
    emitStatus(WebSocketServiceStatus.error);

    _failLoginIfPending(StateError('WebSocket error: $error'));

    // Clean up current connection resources
    _isConnecting = false;

    if (!_isManuallyDisconnected) {
      _scheduleReconnect();
    }
  }

  /// Handle WebSocket disconnection
  void _handleDisconnection() {
    _logger.w('WebSocket disconnected');
    emitConnection(false);
    currentStatus = WebSocketServiceStatus.disconnected;
    emitStatus(WebSocketServiceStatus.disconnected);

    _failLoginIfPending(StateError('WebSocket disconnected'));

    // Clean up current connection resources
    _isConnecting = false;

    if (!_isManuallyDisconnected) {
      _scheduleReconnect();
    }
  }

  /// Schedule reconnection attempt
  void _scheduleReconnect() {
    // Cancel any existing reconnect timer
    _reconnectTimer?.cancel();

    _reconnectAttempts++;
    final backoffMs =
        AppConfig.reconnectDelayMs * pow(2, _reconnectAttempts - 1);
    // Determine maximum delay based on platform or importance
    // For mobile apps showing "connecting", we want faster retries when active
    // But exponential backoff is good for background.
    // Let's resetattempts on successful connect.
    final delayMs = min(60000, backoffMs.toInt()); // Cap at 60s instead of 300s
    final delay = Duration(milliseconds: delayMs);

    _logger.i(
        'Scheduling reconnect attempt $_reconnectAttempts in ${delay.inSeconds}s');

    currentStatus = WebSocketServiceStatus.reconnecting;
    emitStatus(WebSocketServiceStatus.reconnecting);

    _reconnectTimer = Timer(delay, () {
      if (!_isManuallyDisconnected && url != null && token != null) {
        _logger.i('Attempting reconnect $_reconnectAttempts');
        connect(url!, token!, nickname: nickname);
      }
    });
  }

  /// Start heartbeat timer
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      Duration(milliseconds: AppConfig.heartbeatIntervalMs),
      (_) {
        if (_channel != null && isConnected) {
          // Send ping or keep-alive message if needed
          _logger.d('Sending Heartbeat (GetPendingMessages)');
          // Use GetPendingMessages as a safe heartbeat
          sendGetPendingMessages().catchError((e) {
            _logger.w('Heartbeat failed: $e');
            // Optionally trigger reconnection if heartbeat fails consistently
            // But usually the socket error handler will catch this soon.
          });
        }
      },
    );
  }

  /// Clean up resources
  void _cleanup() {
    _logger.d('Cleaning up WebSocket resources');

    // Cancel timers first
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _loginTimeoutTimer?.cancel();

    // Cancel subscription and close channel
    if (_subscription != null) {
      _subscription!.cancel();
      _logger.d('WebSocket subscription cancelled');
    }

    if (_channel != null) {
      try {
        _channel!.sink.close();
        _logger.d('WebSocket channel closed');
      } catch (error) {
        _logger.w('Error closing WebSocket channel: $error');
      }
    }

    _httpClient?.close(force: true);

    // Reset all references
    _channel = null;
    _httpClient = null;
    _subscription = null;
    _reconnectTimer = null;
    _heartbeatTimer = null;
    _loginTimeoutTimer = null;
    _isConnecting = false;

    final loginCompleter = _loginCompleter;
    _loginCompleter = null;
    if (loginCompleter != null && !loginCompleter.isCompleted) {
      loginCompleter.completeError(StateError('Connection aborted'));
    }

    _logger.d('WebSocket resources cleaned up');
  }

  /// Dispose service
  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}

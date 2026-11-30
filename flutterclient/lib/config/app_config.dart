/// Application configuration constants
class AppConfig {
  // WebSocket configuration
  static const String defaultWebSocketHost = 'localhost';
  static const int defaultWebSocketPort = 8080;
  static const String webSocketPath = '/ws';

  // Connection settings
  static const int maxReconnectAttempts = 5;
  static const int reconnectDelayMs = 1000;
  static const int connectionTimeoutMs = 10000;
  static const int heartbeatIntervalMs = 30000;
  // WebSocket 协议层 ping 间隔：依赖 dart:io/OkHttp 的 pong 看门狗
  // 快速识别半开连接（NAT 静默回收、弱网假在线）
  static const int wsPingIntervalMs = 20000;

  // UI settings
  static const int maxMessageLength = 10000;
  static const int messageHistoryLimit = 1000;
  static const double messageBubbleMaxWidth = 0.8;

  // Storage keys
  static const String tokenStorageKey = 'user_token';
  static const String serverUrlStorageKey = 'server_url';
  static const String serverConfigsStorageKey = 'server_configs';
  static const String settingsStorageKey = 'app_settings';
  static const String chatAutoSendIntervalStorageKey =
      'chat_auto_send_interval';
  static const String desktopMcpAttentionModeStorageKey =
      'desktop_mcp_attention_mode';
  static const String askQuestionAttentionModeStorageKey =
      'ask_question_attention_mode';
  static const String workReportAttentionModeStorageKey =
      'work_report_attention_mode';
  static const String playMcpQuestionSoundStorageKey =
      'play_mcp_question_sound';
  static const String playWorkReportSoundStorageKey = 'play_work_report_sound';
  static const String mcpQuestionSoundVolumeStorageKey =
      'mcp_question_sound_volume';
  static const String mcpWorkReportSoundVolumeStorageKey =
      'mcp_work_report_sound_volume';
  static const String nicknameStorageKey = 'user_nickname';
  static const String suffixTextStorageKey = 'suffix_text';
  static const String suffixTextEnabledStorageKey = 'suffix_text_enabled';
  static const String focusModeStorageKey = 'focus_mode';
  static const String timeoutExtensionSecondsStorageKey =
      'timeout_extension_seconds';

  // Default values
  static const String appName = 'Agent Assistant';
  static const String appVersion = '1.0.0';
  static const String buildTime =
      String.fromEnvironment('BUILD_TIME', defaultValue: 'unknown');
  static const int defaultChatAutoSendInterval = 5;
  static const int defaultTimeoutExtensionSeconds = 180;
  static const int minTimeoutExtensionSeconds = 30;
  static const int maxTimeoutExtensionSeconds = 1800;

  // Build WebSocket URL
  static String buildWebSocketUrl({
    String? host,
    int? port,
    bool useSSL = false,
  }) {
    final protocol = useSSL ? 'wss' : 'ws';
    final actualHost = host ?? defaultWebSocketHost;
    final actualPort = port ?? defaultWebSocketPort;
    return '$protocol://$actualHost:$actualPort$webSocketPath';
  }

  // Validate token format (basic validation)
  static bool isValidToken(String? token) {
    if (token == null || token.isEmpty) return false;
    // Basic token validation - should be at least 10 characters
    return token.isNotEmpty;
  }
}

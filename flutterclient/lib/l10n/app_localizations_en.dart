// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Agent Assistant';

  @override
  String get settings => 'Settings';

  @override
  String get connection => 'Connection';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get connectedToServer => 'Connected to server';

  @override
  String get connectionClosed => 'Connection closed';

  @override
  String get serverAddress => 'Server Address';

  @override
  String get notSet => 'Not set';

  @override
  String get clientId => 'Client ID';

  @override
  String get accessToken => 'Access Token';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get disconnectFromServer => 'Disconnect from server';

  @override
  String get disconnectConfirmTitle => 'Disconnect';

  @override
  String get disconnectConfirmMessage => 'Are you sure you want to disconnect from the server?';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get forwardConfirmTitle => 'Forward to System Input';

  @override
  String forwardConfirmMessage(int length) {
    return 'The message is very long ($length characters) and may take a long time to input. Do you want to proceed?';
  }

  @override
  String get userSettings => 'User Settings';

  @override
  String get systemInput => 'System Input';

  @override
  String get autoForwardMessages => 'Auto Forward Chat Messages';

  @override
  String get autoForwardMessagesDesc => 'Automatically send received chat messages to system input';

  @override
  String get autoForwardEnabled => 'Auto forward enabled';

  @override
  String get autoForwardDisabled => 'Auto forward disabled';

  @override
  String get forwardInputMissingXdotool => 'Auto forward depends on xdotool, but xdotool is not installed. Please install xdotool first.';

  @override
  String get useInteractiveMode => 'Interactive Question Mode';

  @override
  String get useInteractiveModeDesc => 'Render questions as interactive forms';

  @override
  String get autoReplyAskQuestion => 'Auto Reply Questions';

  @override
  String get autoReplyAskQuestionDesc => 'Automatically reply when there is only one option';

  @override
  String get messages => 'Messages';

  @override
  String get messageStats => 'Message Statistics';

  @override
  String totalMessages(int count) {
    return 'Total $count messages';
  }

  @override
  String pendingQuestions(int count) {
    return 'Pending questions: $count';
  }

  @override
  String pendingTasks(int count) {
    return 'Pending tasks: $count';
  }

  @override
  String get clearMessages => 'Clear Messages';

  @override
  String get clearMessagesDesc => 'Delete all chat history';

  @override
  String get clearMessagesConfirmTitle => 'Clear Messages';

  @override
  String get clearMessagesConfirmMessage => 'Are you sure you want to clear all chat history? This action cannot be undone.';

  @override
  String get clearHandledMessages => 'Clear handled';

  @override
  String get clearHandledMessagesDesc => 'Remove replied, cancelled and expired messages';

  @override
  String get clearHandledConfirmTitle => 'Clear handled';

  @override
  String get clearHandledConfirmMessage => 'Clear all handled messages? Pending messages will be kept.';

  @override
  String get clearAllMessages => 'Clear all';

  @override
  String get focusMode => 'Focus mode';

  @override
  String newPendingMessages(int count) {
    return '$count new pending';
  }

  @override
  String get toBottom => 'To Bottom';

  @override
  String get moreActions => 'More actions';

  @override
  String get clear => 'Clear';

  @override
  String get messagesCleared => 'Chat history cleared';

  @override
  String get app => 'App';

  @override
  String get about => 'About';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String buildTime(String time) {
    return 'Build Time $time';
  }

  @override
  String get feedback => 'Feedback';

  @override
  String get feedbackDesc => 'Report bugs or suggest features';

  @override
  String get feedbackMessage => 'Please contact your system administrator to report issues';

  @override
  String get aboutAppDescription => 'Agent Assistant is a mobile client application for real-time communication with AI Agents.';

  @override
  String get features => 'Features:';

  @override
  String get featureWebSocket => 'Real-time WebSocket communication';

  @override
  String get featureMultiContent => 'Support for multiple content types';

  @override
  String get featureAutoReconnect => 'Auto reconnection mechanism';

  @override
  String get featureLocalStorage => 'Local message storage';

  @override
  String get language => 'Language';

  @override
  String get enableSuffixText => 'Enable Suffix Text';

  @override
  String get enableSuffixTextDesc => 'Automatically append the configured suffix text when replying';

  @override
  String get languageSettings => 'Language Settings';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get languageAuto => 'System Default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '简体中文';

  @override
  String nicknameUpdated(String nickname) {
    return 'Nickname updated to: $nickname';
  }

  @override
  String get pathAutocomplete => 'Path Autocomplete';

  @override
  String get useGitIgnore => 'Use .gitignore rules';

  @override
  String get useGitIgnoreDesc => 'Automatically apply project\'s .gitignore patterns';

  @override
  String get customIgnorePatterns => 'Custom ignore patterns';

  @override
  String get customIgnorePatternsDesc => 'Add custom patterns in gitignore format';

  @override
  String get customIgnorePatternsDialogTitle => 'Edit Custom Ignore Patterns';

  @override
  String get customIgnorePatternsHint => '# Each line is a pattern\n*.log\nbuild/\nnode_modules/';

  @override
  String get slashCommands => 'Slash Commands';

  @override
  String get slashCommandsShow => 'Show';

  @override
  String get slashCommandsOptionCommands => 'Commands';

  @override
  String get slashCommandsOptionSkills => 'Skills';

  @override
  String get slashCommandsOptionCommandsAndSkills => 'Commands & Skills';

  @override
  String get slashCommandCompletionText => '/ Command Completion Text';

  @override
  String get slashSkillCompletionText => '/ Skill Completion Text';

  @override
  String get slashCompletionTextDesc => 'Customize the input text when / command autocompletes. Available variables: %name%, %path%, %type%';

  @override
  String get resetToDefault => 'Reset to Default';

  @override
  String get desktop => 'Desktop';

  @override
  String get mcpMessageAttention => 'MCP message attention';

  @override
  String get mcpAskQuestionAttention => 'Ask Question attention';

  @override
  String get mcpWorkReportAttention => 'Work Report attention';

  @override
  String get mcpAttentionModeNone => 'None';

  @override
  String get mcpAttentionModeTray => 'Systray info only';

  @override
  String get mcpAttentionModePopup => 'Popup only';

  @override
  String get mcpAttentionModePopupOnTop => 'Popup + Always on top';

  @override
  String get mcpAttentionModeTrayPopupOnTop => 'Systray info + Popup + Always on top';

  @override
  String get mcpPlayQuestionSound => 'Play Ask Question Sound';

  @override
  String get mcpPlayWorkReportSound => 'Play Work Report Sound';

  @override
  String get mcpSoundVolume => 'Alert Sound Volume';

  @override
  String get webSocketUrlHint => 'ws://host:port/ws';

  @override
  String get chatAutoSendInterval => 'Chat Auto Send Interval';

  @override
  String chatAutoSendIntervalSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String profileClientIdLabel(String clientId) {
    return 'Client ID: $clientId';
  }

  @override
  String get online => 'Online';

  @override
  String get notConnected => 'Not connected';

  @override
  String get onlineUsersRefreshTooltip => 'Refresh online users';

  @override
  String get loginSubtitle => 'Connect to your AI Agent assistant';

  @override
  String loginFailed(String error) {
    return 'Login failed: $error';
  }

  @override
  String get loginTokenLabel => 'Access token';

  @override
  String get loginTokenHint => 'Please enter your access token';

  @override
  String get loginAdvancedSettings => 'Advanced settings';

  @override
  String get loginServerLabel => 'Server address';

  @override
  String get loginRememberSettingsTitle => 'Remember settings';

  @override
  String get loginRememberSettingsSubtitle => 'Auto fill on next launch';

  @override
  String get loginButton => 'Connect';

  @override
  String get loginHelp => 'Need help? Please contact your system administrator to get an access token.';

  @override
  String get errorTokenRequired => 'Please enter access token';

  @override
  String get errorTokenInvalid => 'Invalid token format (at least 1 character)';

  @override
  String get errorServerRequired => 'Please enter server address';

  @override
  String get errorServerProtocol => 'Server address must start with ws:// or wss://';

  @override
  String get chatConnecting => 'Connecting to Agent Assistant server...';

  @override
  String get chatConnectionLost => 'Connection lost';

  @override
  String get chatUnableConnect => 'Unable to connect to server';

  @override
  String get chatReconnect => 'Reconnect';

  @override
  String get chatEmptyTitle => 'Waiting for messages from AI Agent...';

  @override
  String get chatEmptySubtitle => 'Once connected, questions and tasks from the AI Agent will appear here.';

  @override
  String get chatNoMessages => 'No chat messages yet';

  @override
  String chatInputHint(int seconds) {
    return 'Type a message... (auto send after ${seconds}s or Ctrl+Enter)';
  }

  @override
  String get chatSendEnterKeyTooltip => 'Send Enter key';

  @override
  String get chatQuickSendTooltip => 'Quick send';

  @override
  String get chatDialogLoadFailed => 'Failed to load chat window';

  @override
  String chatYesterdayAt(String time) {
    return 'Yesterday $time';
  }

  @override
  String get forwardToLabel => 'Forward To';

  @override
  String get forwardToFocusedDefault => 'Focused Window (Default)';

  @override
  String get splashInitializing => 'Initializing...';

  @override
  String get splashConnecting => 'Connecting to server...';

  @override
  String get splashConnected => 'Connected!';

  @override
  String get splashManualConnect => 'Manual connection required';

  @override
  String get splashInitFailed => 'Initialization failed';

  @override
  String get splashRetrying => 'Retrying...';

  @override
  String get splashTitle => 'Agent Assistant Client';

  @override
  String get splashRetryButton => 'Retry';

  @override
  String get copyTooltip => 'Copy';

  @override
  String get messageCopied => 'Message copied to clipboard';

  @override
  String get replyCopied => 'Reply copied to clipboard';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusReplied => 'Replied';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusError => 'Error';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get initiatorDisconnected => 'Initiator disconnected';

  @override
  String get yourReply => 'Your reply';

  @override
  String get otherUser => 'Other user';

  @override
  String replyFrom(String nickname) {
    return 'Reply from $nickname';
  }

  @override
  String get nicknameSettingsTitle => 'Nickname Settings';

  @override
  String get nicknameSettingsSubtitle => 'Set the nickname that will be displayed in chat';

  @override
  String get nicknameLabel => 'Nickname';

  @override
  String get nicknameHint => 'Please enter your nickname';

  @override
  String get nicknameRegenerate => 'Regenerate';

  @override
  String get nicknameClear => 'Clear';

  @override
  String get nicknameSaving => 'Saving...';

  @override
  String get nicknameSave => 'Save';

  @override
  String get nicknameTipsTitle => 'Tips:';

  @override
  String get nicknameTipsBody => '• Nickname length must be between 2 and 20 characters\n• Your nickname will be shown in your replies\n• Other users can see your nickname';

  @override
  String nicknameLoadFailed(String error) {
    return 'Failed to load nickname: $error';
  }

  @override
  String nicknameSaveFailed(String error) {
    return 'Failed to save nickname: $error';
  }

  @override
  String get nicknameEmptyError => 'Nickname cannot be empty';

  @override
  String get nicknameTooShortError => 'Nickname must be at least 2 characters';

  @override
  String get nicknameTooLongError => 'Nickname cannot exceed 20 characters';

  @override
  String get nicknameSaved => 'Nickname has been saved and synced to server';

  @override
  String get suffixTextSettingsTitle => 'Suffix Text Settings';

  @override
  String get suffixTextSettingsSubtitle => 'Set a suffix that is automatically appended to your replies with a separating space.';

  @override
  String get suffixTextLabel => 'Suffix Text';

  @override
  String get suffixTextHint => 'For example: --sent from mobile';

  @override
  String get suffixTextClear => 'Clear';

  @override
  String get suffixTextSave => 'Save';

  @override
  String get suffixTextSaved => 'Suffix text saved';

  @override
  String suffixTextSaveFailed(String error) {
    return 'Failed to save suffix text: $error';
  }

  @override
  String get suffixTextPreviewTitle => 'Preview:';

  @override
  String suffixTextPreviewExample(String suffixText) {
    return 'Input: \"Okay\" -> Sent: \"Okay $suffixText\"';
  }

  @override
  String suffixTextUpdated(String suffixText) {
    return 'Suffix text updated: $suffixText';
  }

  @override
  String get servers => 'Servers';

  @override
  String get addServer => 'Add Server';

  @override
  String get editServer => 'Edit Server';

  @override
  String get serverAlias => 'Alias (optional)';

  @override
  String get webSocketUrl => 'WebSocket URL';

  @override
  String get enabled => 'Enabled';

  @override
  String get save => 'Save';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get noServersConfigured => 'No servers configured. Add a server to connect.';

  @override
  String get noEnabledServers => 'No servers enabled. Please enable at least one server.';

  @override
  String get deleteServerConfirmTitle => 'Delete Server';

  @override
  String deleteServerConfirmMessage(String serverName) {
    return 'Are you sure you want to delete server \"$serverName\"?';
  }

  @override
  String get close => 'Close';

  @override
  String get serverConnectionsTooltip => 'Server connections';

  @override
  String get serverConnectionsTitle => 'Server Connections';

  @override
  String serverStatusLine(String status) {
    return 'status: $status';
  }

  @override
  String serverErrorLine(String error) {
    return 'error: $error';
  }

  @override
  String get serverStatusConnected => 'connected';

  @override
  String get serverStatusConnecting => 'connecting';

  @override
  String get serverStatusReconnecting => 'reconnecting';

  @override
  String get serverStatusError => 'error';

  @override
  String get serverStatusDisconnected => 'disconnected';

  @override
  String get backgroundService => 'Background';

  @override
  String get batteryOptimization => 'Ignore battery optimization';

  @override
  String get batteryOptimizationOn => 'Battery optimization is on; the system may kill background connection';

  @override
  String get batteryOptimizationOff => 'Battery optimization ignored';

  @override
  String get openAppSettings => 'App system settings';

  @override
  String get openAppSettingsDesc => 'Enable autostart / background permission (required on some devices)';

  @override
  String get timeoutExtensionSecondsTitle => 'Timeout extension';

  @override
  String timeoutExtensionSecondsDesc(String duration) {
    return 'After tapping refresh, the countdown resets to $duration';
  }

  @override
  String durationMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds sec';
  }

  @override
  String autoCancelIn(String time) {
    return 'Auto-cancel in $time';
  }

  @override
  String get extendTimeout => 'Extend wait';

  @override
  String extendTimeoutTooltip(String duration) {
    return 'Keep active: reset countdown to $duration';
  }
}

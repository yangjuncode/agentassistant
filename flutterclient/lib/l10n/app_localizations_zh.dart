// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Agent Assistant';

  @override
  String get settings => '设置';

  @override
  String get connection => '连接';

  @override
  String get connected => '已连接';

  @override
  String get disconnected => '未连接';

  @override
  String get connectedToServer => '与服务器连接正常';

  @override
  String get connectionClosed => '连接已断开';

  @override
  String get serverAddress => '服务器地址';

  @override
  String get notSet => '未设置';

  @override
  String get clientId => '客户端 ID';

  @override
  String get accessToken => '访问令牌';

  @override
  String get disconnect => '断开连接';

  @override
  String get disconnectFromServer => '断开与服务器的连接';

  @override
  String get disconnectConfirmTitle => '断开连接';

  @override
  String get disconnectConfirmMessage => '确定要断开与服务器的连接吗？';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确定';

  @override
  String get forwardConfirmTitle => '转发到系统输入';

  @override
  String forwardConfirmMessage(int length) {
    return '消息很长（$length 个字符），输入可能需要很长时间。是否继续？';
  }

  @override
  String get userSettings => '用户设置';

  @override
  String get systemInput => '系统输入';

  @override
  String get autoForwardMessages => '自动转发聊天消息';

  @override
  String get autoForwardMessagesDesc => '收到聊天消息时自动发送到系统输入';

  @override
  String get autoForwardEnabled => '已开启自动转发';

  @override
  String get autoForwardDisabled => '已关闭自动转发';

  @override
  String get forwardInputMissingXdotool => '自动转发依赖 xdotool，但当前未安装。请先安装 xdotool。';

  @override
  String get useInteractiveMode => '交互式提问模式';

  @override
  String get useInteractiveModeDesc => '以交互式表单形式显示问题';

  @override
  String get autoReplyAskQuestion => '自动回复提问';

  @override
  String get autoReplyAskQuestionDesc => '当只有一个选项时自动回复';

  @override
  String get messages => '消息';

  @override
  String get messageStats => '消息统计';

  @override
  String totalMessages(int count) {
    return '总计 $count 条消息';
  }

  @override
  String pendingQuestions(int count) {
    return '待处理问题 $count 个';
  }

  @override
  String pendingTasks(int count) {
    return '待处理任务 $count 个';
  }

  @override
  String get clearMessages => '清除消息';

  @override
  String get clearMessagesDesc => '删除所有聊天记录';

  @override
  String get clearMessagesConfirmTitle => '清除消息';

  @override
  String get clearMessagesConfirmMessage => '确定要清除所有聊天记录吗？此操作无法撤销。';

  @override
  String get clearHandledMessages => '清空已处理';

  @override
  String get clearHandledMessagesDesc => '删除已回复、已取消、已过期的消息';

  @override
  String get clearHandledConfirmTitle => '清空已处理';

  @override
  String get clearHandledConfirmMessage => '确定要清空所有已处理的消息吗？待处理的消息会保留。';

  @override
  String get clearAllMessages => '清空全部';

  @override
  String get focusMode => '焦点模式';

  @override
  String newPendingMessages(int count) {
    return '$count 条新待处理消息';
  }

  @override
  String get toBottom => 'To Bottom';

  @override
  String get moreActions => '更多操作';

  @override
  String get clear => '清除';

  @override
  String get messagesCleared => '聊天记录已清除';

  @override
  String get app => '应用';

  @override
  String get about => '关于';

  @override
  String version(String version) {
    return '版本 $version';
  }

  @override
  String buildTime(String time) {
    return '编译时间 $time';
  }

  @override
  String get feedback => '反馈问题';

  @override
  String get feedbackDesc => '报告 Bug 或提出建议';

  @override
  String get feedbackMessage => '请联系您的系统管理员反馈问题';

  @override
  String get aboutAppDescription => 'Agent Assistant 是一个移动客户端应用，用于与 AI Agent 进行实时通信。';

  @override
  String get features => '功能特性：';

  @override
  String get featureWebSocket => '实时 WebSocket 通信';

  @override
  String get featureMultiContent => '支持多种内容类型';

  @override
  String get featureAutoReconnect => '自动重连机制';

  @override
  String get featureLocalStorage => '本地消息存储';

  @override
  String get language => '语言';

  @override
  String get enableSuffixText => '自动应用后缀文本';

  @override
  String get enableSuffixTextDesc => '回复消息时自动追加下方配置的后缀文本';

  @override
  String get languageSettings => '语言设置';

  @override
  String get selectLanguage => '选择语言';

  @override
  String get languageAuto => '跟随系统';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '简体中文';

  @override
  String nicknameUpdated(String nickname) {
    return '昵称已更新为: $nickname';
  }

  @override
  String get pathAutocomplete => '路径补全';

  @override
  String get useGitIgnore => '使用 .gitignore 规则';

  @override
  String get useGitIgnoreDesc => '自动应用项目的 .gitignore 文件规则';

  @override
  String get customIgnorePatterns => '自定义忽略规则';

  @override
  String get customIgnorePatternsDesc => '添加 gitignore 格式的自定义规则';

  @override
  String get customIgnorePatternsDialogTitle => '编辑自定义忽略规则';

  @override
  String get customIgnorePatternsHint => '# 每行一条规则\n*.log\nbuild/\nnode_modules/';

  @override
  String get slashCommands => 'Slash Commands';

  @override
  String get slashCommandsShow => '显示';

  @override
  String get slashCommandsOptionCommands => '命令';

  @override
  String get slashCommandsOptionSkills => '技能';

  @override
  String get slashCommandsOptionCommandsAndSkills => '命令+技能';

  @override
  String get slashCommandCompletionText => '/ 命令 (Command) 补全文本';

  @override
  String get slashSkillCompletionText => '/ 技能 (Skill) 补全文本';

  @override
  String get slashCompletionTextDesc => '定制 / 命令自动补全时的输入文本。可用变量: %name%, %path%, %type%';

  @override
  String get resetToDefault => '恢复默认';

  @override
  String get desktop => '桌面端';

  @override
  String get mcpMessageAttention => 'MCP 消息提醒';

  @override
  String get mcpAskQuestionAttention => 'Ask Question 提醒模式';

  @override
  String get mcpWorkReportAttention => 'Work Report 提醒模式';

  @override
  String get mcpAttentionModeNone => '无';

  @override
  String get mcpAttentionModeTray => '仅系统托盘通知';

  @override
  String get mcpAttentionModePopup => '仅弹窗';

  @override
  String get mcpAttentionModePopupOnTop => '弹窗 + 置顶';

  @override
  String get mcpAttentionModeTrayPopupOnTop => '系统托盘通知 + 弹窗 + 置顶';

  @override
  String get mcpPlayQuestionSound => '播放 Ask Question 提示音';

  @override
  String get mcpPlayWorkReportSound => '播放 Work Report 提示音';

  @override
  String get mcpSoundVolume => '提示音音量';

  @override
  String get webSocketUrlHint => 'ws://host:port/ws';

  @override
  String get chatAutoSendInterval => '聊天自动发送间隔';

  @override
  String chatAutoSendIntervalSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String profileClientIdLabel(String clientId) {
    return '客户端 ID: $clientId';
  }

  @override
  String get online => '在线';

  @override
  String get notConnected => '未连接';

  @override
  String get onlineUsersRefreshTooltip => '刷新在线用户';

  @override
  String get loginSubtitle => '连接到您的 AI Agent 助手';

  @override
  String loginFailed(String error) {
    return '登录失败: $error';
  }

  @override
  String get loginTokenLabel => '访问令牌';

  @override
  String get loginTokenHint => '请输入您的访问令牌';

  @override
  String get loginAdvancedSettings => '高级设置';

  @override
  String get loginServerLabel => '服务器地址';

  @override
  String get loginRememberSettingsTitle => '记住设置';

  @override
  String get loginRememberSettingsSubtitle => '下次启动时自动填充';

  @override
  String get loginButton => '连接';

  @override
  String get loginHelp => '需要帮助？请联系您的系统管理员获取访问令牌。';

  @override
  String get errorTokenRequired => '请输入访问令牌';

  @override
  String get errorTokenInvalid => '令牌格式无效（至少1个字符）';

  @override
  String get errorServerRequired => '请输入服务器地址';

  @override
  String get errorServerProtocol => '服务器地址必须以 ws:// 或 wss:// 开头';

  @override
  String get chatConnecting => '正在连接到 Agent Assistant 服务器...';

  @override
  String get chatConnectionLost => '连接已断开';

  @override
  String get chatUnableConnect => '无法连接到服务器';

  @override
  String get chatReconnect => '重新连接';

  @override
  String get chatEmptyTitle => '等待 AI Agent 的消息...';

  @override
  String get chatEmptySubtitle => '连接成功后，AI Agent 的问题和任务将在这里显示';

  @override
  String get chatNoMessages => '还没有聊天消息';

  @override
  String chatInputHint(int seconds) {
    return '输入消息...（$seconds秒后自动发送或Ctrl+Enter）';
  }

  @override
  String get chatSendEnterKeyTooltip => '发送回车键';

  @override
  String get chatQuickSendTooltip => '快速发送';

  @override
  String get chatDialogLoadFailed => '聊天窗口加载失败';

  @override
  String chatYesterdayAt(String time) {
    return '昨天 $time';
  }

  @override
  String get forwardToLabel => '转发到';

  @override
  String get forwardToFocusedDefault => '焦点窗口（默认）';

  @override
  String get splashInitializing => '正在初始化...';

  @override
  String get splashConnecting => '正在连接服务器...';

  @override
  String get splashConnected => '连接成功！';

  @override
  String get splashManualConnect => '需要手动连接';

  @override
  String get splashInitFailed => '初始化失败';

  @override
  String get splashRetrying => '正在重试...';

  @override
  String get splashTitle => '智能助手客户端';

  @override
  String get splashRetryButton => '重试';

  @override
  String get copyTooltip => '复制';

  @override
  String get messageCopied => '消息已复制到剪贴板';

  @override
  String get replyCopied => '回复已复制到剪贴板';

  @override
  String get statusPending => '待处理';

  @override
  String get statusReplied => '已回复';

  @override
  String get statusConfirmed => '已确认';

  @override
  String get statusError => '错误';

  @override
  String get statusExpired => '已过期';

  @override
  String get statusCancelled => '已取消';

  @override
  String get initiatorDisconnected => '发起方已断开';

  @override
  String get yourReply => '您的回复';

  @override
  String get otherUser => '其他用户';

  @override
  String replyFrom(String nickname) {
    return '$nickname的回复';
  }

  @override
  String get nicknameSettingsTitle => '昵称设置';

  @override
  String get nicknameSettingsSubtitle => '设置您在聊天中显示的昵称';

  @override
  String get nicknameLabel => '昵称';

  @override
  String get nicknameHint => '请输入您的昵称';

  @override
  String get nicknameRegenerate => '重新生成';

  @override
  String get nicknameClear => '清空';

  @override
  String get nicknameSaving => '保存中...';

  @override
  String get nicknameSave => '保存';

  @override
  String get nicknameTipsTitle => '提示：';

  @override
  String get nicknameTipsBody => '• 昵称长度为2-20个字符\n• 昵称将显示在您的回复中\n• 其他用户可以看到您的昵称';

  @override
  String nicknameLoadFailed(String error) {
    return '加载昵称失败: $error';
  }

  @override
  String nicknameSaveFailed(String error) {
    return '保存昵称失败: $error';
  }

  @override
  String get nicknameEmptyError => '昵称不能为空';

  @override
  String get nicknameTooShortError => '昵称至少需要2个字符';

  @override
  String get nicknameTooLongError => '昵称不能超过20个字符';

  @override
  String get nicknameSaved => '昵称已保存并同步到服务器';

  @override
  String get suffixTextSettingsTitle => '后缀文本设置';

  @override
  String get suffixTextSettingsSubtitle => '设置回复时自动添加的后缀文本，会在输入后自动追加空格和后缀。';

  @override
  String get suffixTextLabel => '后缀文本';

  @override
  String get suffixTextHint => '例如：--来自手机';

  @override
  String get suffixTextClear => '清空';

  @override
  String get suffixTextSave => '保存';

  @override
  String get suffixTextSaved => '后缀文本已保存';

  @override
  String suffixTextSaveFailed(String error) {
    return '保存后缀文本失败: $error';
  }

  @override
  String get suffixTextPreviewTitle => '预览效果：';

  @override
  String suffixTextPreviewExample(String suffixText) {
    return '用户输入：\"好的\" -> 实际发送：\"好的 $suffixText\"';
  }

  @override
  String suffixTextUpdated(String suffixText) {
    return '后缀文本已更新: $suffixText';
  }

  @override
  String get servers => '服务器';

  @override
  String get addServer => '添加服务器';

  @override
  String get editServer => '编辑服务器';

  @override
  String get serverAlias => '别名（可选）';

  @override
  String get webSocketUrl => 'WebSocket 地址';

  @override
  String get enabled => '已启用';

  @override
  String get save => '保存';

  @override
  String get edit => '编辑';

  @override
  String get delete => '删除';

  @override
  String get noServersConfigured => '未配置服务器，请添加服务器进行连接。';

  @override
  String get noEnabledServers => '没有启用的服务器，请至少启用一个服务器。';

  @override
  String get deleteServerConfirmTitle => '删除服务器';

  @override
  String deleteServerConfirmMessage(String serverName) {
    return '确定要删除服务器 \"$serverName\" 吗？';
  }

  @override
  String get close => '关闭';

  @override
  String get serverConnectionsTooltip => '服务器连接';

  @override
  String get serverConnectionsTitle => '服务器连接';

  @override
  String serverStatusLine(String status) {
    return '状态：$status';
  }

  @override
  String serverErrorLine(String error) {
    return '错误：$error';
  }

  @override
  String get serverStatusConnected => '已连接';

  @override
  String get serverStatusConnecting => '连接中';

  @override
  String get serverStatusReconnecting => '重连中';

  @override
  String get serverStatusError => '错误';

  @override
  String get serverStatusDisconnected => '未连接';

  @override
  String get backgroundService => '后台运行';

  @override
  String get batteryOptimization => '忽略电池优化';

  @override
  String get batteryOptimizationOn => '电池优化生效中，系统可能会断开后台连接';

  @override
  String get batteryOptimizationOff => '已忽略电池优化';

  @override
  String get openAppSettings => '应用系统设置';

  @override
  String get openAppSettingsDesc => '手动开启自启动/后台运行权限（部分机型需要）';

  @override
  String get timeoutExtensionSecondsTitle => '每次延长时间';

  @override
  String timeoutExtensionSecondsDesc(String duration) {
    return '点击刷新按钮后，倒计时重置为 $duration';
  }

  @override
  String durationMinutes(String minutes) {
    return '$minutes 分钟';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String autoCancelIn(String time) {
    return '$time 后自动取消';
  }

  @override
  String get extendTimeout => '延长等待';

  @override
  String extendTimeoutTooltip(String duration) {
    return '保持活动：倒计时重置为 $duration';
  }
}

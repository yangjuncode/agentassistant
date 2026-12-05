import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/chat_provider.dart';
import '../models/chat_message.dart';
import '../constants/websocket_commands.dart';
import '../widgets/message_bubble.dart';
import '../widgets/connection_status_bar.dart';
import '../widgets/pending_actions_indicator.dart';
import '../widgets/online_users_bar.dart';
import '../config/app_config.dart';
import 'settings_screen.dart';
import '../widgets/server_status_icon.dart';
import '../widgets/project_directory_cache_dialog.dart';

/// Main chat screen for Agent Assistant
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  bool _hasInitialized = false;
  List<ChatMessage> _previousMessages = [];
  // 跟踪上一次的"仅显示待处理消息"过滤状态，用于检测过滤被自动关闭的情况
  bool _previousPendingFilterActive = false;
  // 用户回复中时被抑制自动滚动的新待处理消息 id 集合（浮动提示的计数来源）
  final Set<String> _suppressedNewMessageIds = {};

  @override
  void initState() {
    super.initState();
    // Schedule post-frame callback to handle initial setup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeScreen();
    });
  }

  void _showCacheManager() {
    showDialog(
      context: context,
      builder: (context) => const ProjectDirectoryCacheDialog(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Initialize screen after first frame
  Future<void> _initializeScreen() async {
    if (_hasInitialized) return;
    _hasInitialized = true;

    final chatProvider = context.read<ChatProvider>();

    // Wait for message validity check to complete
    await _waitForValidityCheck(chatProvider);

    // Always scroll to earliest replyable message on init
    await _scrollToEarliestReplyableMessage(chatProvider);
  }

  /// Wait for message validity check to complete
  Future<void> _waitForValidityCheck(ChatProvider chatProvider) async {
    // Give some time for the validity check to complete
    // In a real implementation, you might want to listen to a specific state
    await Future.delayed(const Duration(milliseconds: 1500));
  }

  /// Scroll to the earliest replyable message and focus its input
  Future<void> _scrollToEarliestReplyableMessage(
      ChatProvider chatProvider) async {
    final earliestMessage = chatProvider.findEarliestReplyableMessage();

    if (earliestMessage != null) {
      await _scrollToMessage(earliestMessage.id);
      // Additional delay to ensure scroll completes before focusing
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  /// Scroll to a specific message
  Future<void> _scrollToMessage(String messageId) async {
    // print('🎯 Attempting to scroll to message: $messageId');

    final messageKey = _messageKeys[messageId];
    if (messageKey?.currentContext != null) {
      // print(
      //     '✅ Found message context, scrolling with Scrollable.ensureVisible...');
      await Scrollable.ensureVisible(
        messageKey!.currentContext!,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        alignment: 0.2, // Position message at 20% from top
      );
      // print('✅ Scroll completed for message: $messageId');
    } else {
      // print(
      //     '❌ No context found for message: $messageId, trying index-based scroll...');
      await _scrollToMessageByIndex(messageId);
    }
  }

  /// Scroll to message by finding its index and calculating position
  Future<void> _scrollToMessageByIndex(String messageId) async {
    // Get current messages from the provider
    final chatProvider = context.read<ChatProvider>();
    final messages = chatProvider.visibleMessages;

    // Find the index of the target message
    final messageIndex = messages.indexWhere((m) => m.id == messageId);

    if (messageIndex == -1) {
      // print('❌ Message not found in list: $messageId');
      return;
    }

    // print('📍 Found message at index: $messageIndex');

    // Get viewport information
    final double viewportHeight = _scrollController.position.viewportDimension;
    final double maxScrollExtent = _scrollController.position.maxScrollExtent;

    // print('📍 Viewport height: $viewportHeight, Max scroll: $maxScrollExtent');

    // Calculate approximate scroll position
    // Use a more conservative estimate and position message higher in viewport
    const double estimatedItemHeight = 150.0; // Increased estimate

    final double targetOffset =
        (messageIndex * estimatedItemHeight) - (viewportHeight * 0.3);

    // Ensure we don't scroll beyond the maximum, but prefer to scroll to the end
    // if the target is near the bottom to ensure input box is visible
    final double scrollOffset;
    if (messageIndex >= messages.length - 3) {
      // If it's one of the last 3 messages, scroll to the very bottom
      scrollOffset = maxScrollExtent;
      // print('📍 Target is near bottom, scrolling to max extent: $scrollOffset');
    } else {
      scrollOffset = targetOffset > maxScrollExtent
          ? maxScrollExtent
          : (targetOffset < 0 ? 0 : targetOffset);
      // print('📍 Calculated scroll offset: $scrollOffset');
    }

    // Animate to the calculated position
    await _scrollController.animateTo(
      scrollOffset,
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
    );

    // print('✅ Index-based scroll completed for message: $messageId');

    // After scrolling, wait a bit and try to use GlobalKey if available
    await Future.delayed(const Duration(milliseconds: 300));

    final messageKey = _messageKeys[messageId];
    if (messageKey?.currentContext != null) {
      // print('🔄 Refining scroll position with GlobalKey...');
      await Scrollable.ensureVisible(
        messageKey!.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.8, // Position message towards bottom to show input box
      );
      // print('✅ Refined scroll completed');
    }
  }

  /// Scroll to the bottom of the list (newest messages)
  Future<void> _scrollToBottom() async {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    await _scrollController.animateTo(
      maxExtent,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  /// Check for new replyable messages and auto-scroll if needed
  void _checkForNewReplyableMessages(List<ChatMessage> currentMessages) {
    // Skip if not initialized yet
    if (!_hasInitialized) {
      // print('⏳ Not initialized yet, skipping message check');
      return;
    }

    final chatProvider = context.read<ChatProvider>();
    final pendingFilterActive = chatProvider.isPendingFilterActive;

    // 检测"仅显示待处理消息"过滤被自动关闭的情况：
    // 当用户回复了最后一条待处理消息后，过滤会被关闭，visibleMessages
    // 从"仅待处理"切换为"全部消息"，列表内容大幅变化会导致滚动位置重置到顶部。
    // 此时应该滚动到底部（最新消息处），保持焦点在最新内容上。
    if (_previousPendingFilterActive && !pendingFilterActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 100), () {
          _scrollToBottom();
        });
      });
      _previousPendingFilterActive = pendingFilterActive;
      _previousMessages = List.from(currentMessages);
      return;
    }
    _previousPendingFilterActive = pendingFilterActive;

    // print('🔍 Checking messages. Total: ${currentMessages.length}');
    // print('🗝️ Available message keys: ${_messageKeys.keys.toList()}');

    // Find new replyable messages
    final currentReplyableMessages = currentMessages
        .where((m) => m.needsUserAction && m.status != MessageStatus.expired)
        .toList();

    final previousReplyableMessages = _previousMessages
        .where((m) => m.needsUserAction && m.status != MessageStatus.expired)
        .toList();

    // print(
    //     '📝 Current replyable messages: ${currentReplyableMessages.map((m) => m.id).toList()}');
    // print(
    //     '📝 Previous replyable messages: ${previousReplyableMessages.map((m) => m.id).toList()}');

    // Check if there are new replyable messages
    final newReplyableMessages = currentReplyableMessages
        .where((current) => !previousReplyableMessages
            .any((previous) => previous.id == current.id))
        .toList();

    // print('🆕 New replyable messages found: ${newReplyableMessages.length}');
    if (newReplyableMessages.isNotEmpty) {
      // print(
      //     '🆕 New message IDs: ${newReplyableMessages.map((m) => m.id).toList()}');
    }

    // 抑制集合里已不可回复的条目剔除（在别处被回复/取消掉了）
    if (_suppressedNewMessageIds.isNotEmpty) {
      final replyableIds = currentReplyableMessages.map((m) => m.id).toSet();
      final before = _suppressedNewMessageIds.length;
      _suppressedNewMessageIds.removeWhere((id) => !replyableIds.contains(id));
      if (_suppressedNewMessageIds.length != before) {
        setState(() {});
      }
    }

    if (newReplyableMessages.isNotEmpty) {
      // Find the earliest new replyable message
      newReplyableMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      final earliestNewMessage = newReplyableMessages.first;

      // print(
      //     '🎯 Earliest new message: ${earliestNewMessage.id} (${earliestNewMessage.type})');
      // print(
      //     '🗝️ Key exists for message: ${_messageKeys.containsKey(earliestNewMessage.id)}');

      // 用户正在回复（输入框聚焦或还有待发送的回复草稿）时不抢滚动，
      // 改为浮动提示，由用户点击后再跳过去
      final suppressScroll =
          chatProvider.isInputFocused || chatProvider.hasActiveReplyDraft;
      if (suppressScroll) {
        setState(() {
          _suppressedNewMessageIds.addAll(
            newReplyableMessages.map((m) => m.id),
          );
        });
      } else {
        // Always scroll to new replyable messages to ensure input is visible
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // print(
          //     '⏰ Post-frame callback triggered for message: ${earliestNewMessage.id}');
          // Add a small delay to ensure the ListView has been built
          Future.delayed(const Duration(milliseconds: 100), () {
            // print(
            //     '⏰ Delayed scroll triggered for message: ${earliestNewMessage.id}');
            _scrollToMessage(earliestNewMessage.id);
          });
        });
      }
    }

    // Update previous messages
    _previousMessages = List.from(currentMessages);
  }

  /// 滚动到最后一条未回复的消息（question 或 work report）
  Future<void> _scrollToLatestUnansweredMessage() async {
    final chatProvider = context.read<ChatProvider>();
    final target = chatProvider.findLatestReplyableMessage();
    if (target != null) {
      if (_suppressedNewMessageIds.isNotEmpty) {
        setState(() => _suppressedNewMessageIds.clear());
      }
      await _scrollToMessage(target.id);
    } else {
      await _scrollToBottom();
    }
  }

  /// Show settings screen
  void _showSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Watch ChatProvider for AppBar updates
    final chatProvider = context.watch<ChatProvider>();
    // On PC/desktop widths, fold the online users row into the app bar so the
    // window chrome does not eat two stacked rows.
    final useCompactHeader = MediaQuery.sizeOf(context).width >= 640;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 40,
        titleSpacing: useCompactHeader ? 12 : 0,
        centerTitle: !useCompactHeader,
        title: useCompactHeader
            ? const OnlineUsersBar(
                inline: true,
                fallback: Text(AppConfig.appName),
              )
            : const Text(AppConfig.appName),
        actions: [
          const PendingActionsIndicator(),
          IconButton(
            icon: const Icon(Icons.folder_open),
            onPressed: _showCacheManager,
            tooltip: '缓存管理',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
            tooltip: l10n.settings,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Badge(
              label: Text('${chatProvider.onlineUsers.length}'),
              isLabelVisible: chatProvider.onlineUsers.isNotEmpty,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Icon(
                chatProvider.isOnlineUsersVisible
                    ? Icons.people
                    : Icons.people_outline,
              ),
            ),
            onPressed: () {
              chatProvider.toggleOnlineUsersVisibility();
            },
            tooltip: '在线用户',
          ),
          const SizedBox(width: 8),
          const ServerStatusIcon(),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            padding: EdgeInsets.zero,
            tooltip: l10n.moreActions,
            onSelected: (value) {
              switch (value) {
                case 'focusMode':
                  chatProvider.setFocusMode(!chatProvider.focusMode);
                case 'clearHandled':
                  _showClearHandledDialog();
                case 'clearAll':
                  _showClearAllDialog();
              }
            },
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: 'focusMode',
                checked: chatProvider.focusMode,
                child: Text(l10n.focusMode),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'clearHandled',
                child: Text(l10n.clearHandledMessages),
              ),
              PopupMenuItem(
                value: 'clearAll',
                child: Text(l10n.clearAllMessages),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Connection status bar
          const ConnectionStatusBar(),

          // Online users bar (on narrow layouts only; desktop folds it into
          // the app bar)
          if (!useCompactHeader) const OnlineUsersBar(),

          // Messages list
          Expanded(
            child: _buildMessagesList(context, chatProvider),
          ),
        ],
      ),
    );
  }

  /// Build messages list widget
  Widget _buildMessagesList(BuildContext context, ChatProvider chatProvider) {
    final l10n = AppLocalizations.of(context)!;
    if (chatProvider.isConnecting && !chatProvider.isConnected) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.chatConnecting),
          ],
        ),
      );
    }

    if (!chatProvider.isConnected) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.chatConnectionLost,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              chatProvider.connectionError ?? l10n.chatUnableConnect,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                // Try to reconnect or go back to login
                Navigator.of(context).pushReplacementNamed('/login');
              },
              icon: const Icon(Icons.refresh),
              label: Text(l10n.chatReconnect),
            ),
          ],
        ),
      );
    }

    if (chatProvider.visibleMessages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.chatEmptyTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.chatEmptySubtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Pre-create GlobalKeys for all messages
    for (final message in chatProvider.visibleMessages) {
      _messageKeys[message.id] ??= GlobalKey();
    }

    // Check for new replyable messages after ensuring all keys are created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForNewReplyableMessages(chatProvider.visibleMessages);
    });

    final hasUnanswered = chatProvider.hasUnansweredMessages;

    return Stack(
      children: [
        SelectionArea(
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: hasUnanswered ? 60 : 16,
            ),
            itemCount: chatProvider.visibleMessages.length,
            itemBuilder: (context, index) {
              final message = chatProvider.visibleMessages[index];

              return Padding(
                key: _messageKeys[message.id],
                padding: const EdgeInsets.only(bottom: 8),
                child: MessageBubble(
                  message: message,
                ),
              );
            },
          ),
        ),
        // 如果当前还有未回复的 question 或 work report，在右下角显示紧凑的向下图标按钮
        if (hasUnanswered)
          Positioned(
            right: 12,
            bottom: 12,
            child: Tooltip(
              message: l10n.toBottom,
              child: Material(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHigh
                    .withValues(alpha: 0.92),
                elevation: 3,
                shape: CircleBorder(
                  side: BorderSide(
                    color: Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: 0.6),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _scrollToLatestUnansweredMessage,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.arrow_downward,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 清空已处理消息确认框
  void _showClearHandledDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearHandledConfirmTitle),
        content: Text(l10n.clearHandledConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<ChatProvider>().clearHandledMessages();
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(l10n.messagesCleared)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );
  }

  /// 清空全部消息确认框
  void _showClearAllDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearMessagesConfirmTitle),
        content: Text(l10n.clearMessagesConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<ChatProvider>().clearMessages();
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(l10n.messagesCleared)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );
  }
}

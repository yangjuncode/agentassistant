import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/websocket_commands.dart';
import '../l10n/app_localizations.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';

/// 把秒数格式化为用户可读的续期时长。滑杆使用 30 秒步进，因此 90 秒这类
/// 半分钟会显示为 1.5 分钟。
String formatTimeoutExtensionSeconds(AppLocalizations l10n, int seconds) {
  if (seconds < 60) {
    return l10n.durationSeconds(seconds);
  }
  final minutes = seconds / 60;
  final text = minutes == minutes.roundToDouble()
      ? minutes.toStringAsFixed(0)
      : minutes.toStringAsFixed(1);
  return l10n.durationMinutes(text);
}

/// 待处理请求的服务器权威倒计时，并在右侧提供刷新按钮。
///
/// Widget 自己每秒刷新显示；真正的截止时间只由服务器广播更新，避免多端
/// 以及重连恢复时出现多个不同答案。
class RequestTimeoutCountdown extends StatefulWidget {
  final ChatMessage message;

  const RequestTimeoutCountdown({
    super.key,
    required this.message,
  });

  @override
  State<RequestTimeoutCountdown> createState() =>
      _RequestTimeoutCountdownState();
}

class _RequestTimeoutCountdownState extends State<RequestTimeoutCountdown> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatRemaining(Duration remaining) {
    final totalSeconds = remaining.inSeconds.clamp(0, 359999);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final expiresAt = widget.message.expiresAt;
    if (expiresAt == null || widget.message.status != MessageStatus.pending) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<ChatProvider>();
    final theme = Theme.of(context);
    final remaining = expiresAt.difference(DateTime.now());
    final remainingText = _formatRemaining(remaining);
    final extensionText = formatTimeoutExtensionSeconds(
      l10n,
      provider.timeoutExtensionSeconds,
    );

    final urgent = remaining.inSeconds <= 30;
    final soon = remaining.inSeconds <= 60;
    final color = urgent
        ? theme.colorScheme.error
        : soon
            ? Colors.orange.shade800
            : theme.colorScheme.primary;

    return Container(
      height: 26,
      padding: const EdgeInsets.only(left: 7, right: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 14, color: color),
          const SizedBox(width: 3),
          Text(
            l10n.autoCancelIn(remainingText),
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
          const SizedBox(width: 2),
          Tooltip(
            message: l10n.extendTimeoutTooltip(extensionText),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => provider.extendRequestTimeout(widget.message),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.refresh, size: 15, color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

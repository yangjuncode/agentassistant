import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agentassistant/constants/websocket_commands.dart';
import 'package:agentassistant/l10n/app_localizations.dart';
import 'package:agentassistant/models/chat_message.dart';
import 'package:agentassistant/providers/chat_provider.dart';
import 'package:agentassistant/widgets/timeout_countdown.dart';

class _RecordingChatProvider extends ChatProvider {
  final List<String> extendedRequestIds = [];

  @override
  void extendRequestTimeout(ChatMessage message) {
    extendedRequestIds.add(message.requestId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global'),
    (call) async => null,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (call) async => null,
  );

  late _RecordingChatProvider provider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    provider = _RecordingChatProvider();
  });

  Widget buildCountdown(ChatMessage message) {
    return MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChangeNotifierProvider<ChatProvider>.value(
        value: provider,
        child: Scaffold(
          body: RequestTimeoutCountdown(message: message),
        ),
      ),
    );
  }

  testWidgets('pending message shows countdown and refresh button',
      (tester) async {
    final message = ChatMessage(
      requestId: 'req-countdown',
      serverId: 's1',
      type: MessageType.question,
      expiresAt: DateTime.now().add(const Duration(minutes: 3)),
    );

    await tester.pumpWidget(buildCountdown(message));
    await tester.pump();

    expect(find.textContaining('后自动取消'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  testWidgets('tapping refresh delegates to provider', (tester) async {
    final message = ChatMessage(
      requestId: 'req-countdown',
      serverId: 's1',
      type: MessageType.question,
      expiresAt: DateTime.now().add(const Duration(minutes: 3)),
    );

    await tester.pumpWidget(buildCountdown(message));
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();

    expect(provider.extendedRequestIds, ['req-countdown']);
  });

  testWidgets('non-pending message is hidden', (tester) async {
    final message = ChatMessage(
      requestId: 'req-countdown',
      serverId: 's1',
      type: MessageType.question,
      status: MessageStatus.replied,
      expiresAt: DateTime.now().add(const Duration(minutes: 3)),
    );

    await tester.pumpWidget(buildCountdown(message));
    await tester.pump();

    expect(find.textContaining('后自动取消'), findsNothing);
    expect(find.byIcon(Icons.refresh), findsNothing);
  });
}

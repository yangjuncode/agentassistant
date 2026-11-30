import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agentassistant/constants/websocket_commands.dart';
import 'package:agentassistant/models/chat_message.dart';
import 'package:agentassistant/proto/agentassist.pb.dart' as pb;
import 'package:agentassistant/providers/chat_provider.dart';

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ChatMessage keeps server timeout and authoritative expiry', () {
    final created = DateTime.now().millisecondsSinceEpoch;
    final expires = created + 30000;
    final message = ChatMessage.fromAskQuestionRequest(
      pb.AskQuestionRequest()
        ..iD = 'req-timeout'
        ..timestamp = Int64(created)
        ..expiresAt = Int64(expires)
        ..request = (pb.McpAskQuestionRequest()
          ..timeout = 30
          ..questions.add(pb.Question()..question = 'q?')),
      serverId: 's1',
      serverName: 'srv',
    );

    expect(message.timeoutSeconds, 30);
    expect(message.expiresAt?.millisecondsSinceEpoch, expires);
  });

  test('RequestTimeoutUpdated replaces expiresAt for the matching server',
      () async {
    final provider = ChatProvider();
    final oldExpires = DateTime.now().add(const Duration(seconds: 30));
    final message = ChatMessage(
      requestId: 'req-update',
      serverId: 's1',
      type: MessageType.question,
      expiresAt: oldExpires,
      timeoutSeconds: 30,
    );
    provider.addMessageForTesting(message);

    final newExpiresMs = oldExpires.millisecondsSinceEpoch + 180000;
    provider.handleRequestTimeoutUpdatedForTesting(
      pb.WebsocketMessage()
        ..cmd = WebSocketCommands.requestTimeoutUpdated
        ..requestTimeoutUpdatedNotification =
            (pb.RequestTimeoutUpdatedNotification()
              ..requestId = 'req-update'
              ..messageType = 'AskQuestion'
              ..expiresAt = Int64(newExpiresMs)
              ..inactivityTimeout = 30
              ..lastExtensionSeconds = 180
              ..manualExtension = true),
      serverId: 's1',
    );

    final updated = provider.messages.single;
    expect(updated.expiresAt?.millisecondsSinceEpoch, newExpiresMs);
    expect(updated.timeoutSeconds, 30);
  });

  test('RequestTimeoutUpdated ignores same request id on another server', () {
    final provider = ChatProvider();
    final oldExpires = DateTime.now().add(const Duration(seconds: 30));
    provider.addMessageForTesting(
      ChatMessage(
        requestId: 'req-update',
        serverId: 's1',
        type: MessageType.question,
        expiresAt: oldExpires,
      ),
    );

    provider.handleRequestTimeoutUpdatedForTesting(
      pb.WebsocketMessage()
        ..requestTimeoutUpdatedNotification =
            (pb.RequestTimeoutUpdatedNotification()
              ..requestId = 'req-update'
              ..expiresAt = Int64(oldExpires.millisecondsSinceEpoch + 180000)),
      serverId: 's2',
    );

    expect(provider.messages.single.expiresAt, oldExpires);
  });

  test('pending response refreshes expiry of an existing local message', () {
    final provider = ChatProvider();
    final oldExpires = DateTime.now().add(const Duration(seconds: 30));
    provider.addMessageForTesting(
      ChatMessage(
        requestId: 'req-pending-merge',
        serverId: 's1',
        type: MessageType.question,
        expiresAt: oldExpires,
        timeoutSeconds: 30,
      ),
    );

    final createdMs = DateTime.now().millisecondsSinceEpoch;
    final newExpiresMs = oldExpires.millisecondsSinceEpoch + 180000;
    provider.handleGetPendingMessagesResponseForTesting(
      pb.WebsocketMessage()
        ..getPendingMessagesResponse = (pb.GetPendingMessagesResponse()
          ..totalCount = 1
          ..pendingMessages.add(pb.PendingMessage()
            ..messageType = 'AskQuestion'
            ..expiresAt = Int64(newExpiresMs)
            ..timeout = 30
            ..askQuestionRequest = (pb.AskQuestionRequest()
              ..iD = 'req-pending-merge'
              ..timestamp = Int64(createdMs)
              ..expiresAt = Int64(oldExpires.millisecondsSinceEpoch)
              ..request = (pb.McpAskQuestionRequest()
                ..timeout = 30
                ..questions.add(pb.Question()..question = 'q?'))))),
      serverId: 's1',
      serverName: 'srv',
    );

    final updated = provider.messages.single;
    expect(updated.expiresAt?.millisecondsSinceEpoch, newExpiresMs);
    expect(updated.timeoutSeconds, 30);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agentassistant/widgets/inline_reply_widget.dart';
import 'package:agentassistant/models/chat_message.dart';
import 'package:agentassistant/providers/chat_provider.dart';
import 'package:agentassistant/providers/mcp_tool_index_provider.dart';
import 'package:agentassistant/providers/project_directory_index_provider.dart';
import 'package:agentassistant/constants/websocket_commands.dart';
import 'package:agentassistant/services/attachment_service.dart';

class _RecordingChatProvider extends ChatProvider {
  final List<(String messageId, String? confirmText)> confirmedTasks = [];

  @override
  Future<void> confirmTask(
    String messageId,
    String? confirmText, {
    List<AttachmentItem>? attachments,
  }) async {
    confirmedTasks.add((messageId, confirmText));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // AudioPlayer 在测试环境无原生实现，mock 掉 audioplayers 通道，
  // 避免异步 MissingPluginException 落在测试完成后把用例标失败。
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

  group('InlineReplyWidget Tests', () {
    late _RecordingChatProvider mockChatProvider;
    late ChatMessage testMessage;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      mockChatProvider = _RecordingChatProvider();
      testMessage = ChatMessage(
        requestId: 'test-request-id',
        type: MessageType.question,
        question: 'Test question?',
      );
    });

    Widget buildTestWidget(ChatMessage message) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ChatProvider>.value(value: mockChatProvider),
          ChangeNotifierProvider(
              create: (_) => ProjectDirectoryIndexProvider()),
          ChangeNotifierProvider(create: (_) => McpToolIndexProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: InlineReplyWidget(message: message),
          ),
        ),
      );
    }

    testWidgets('should display question reply widget correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(testMessage));

      // Verify the widget displays correctly
      expect(find.text('回复问题'), findsOneWidget);
      expect(find.text('Test question?'), findsOneWidget);
      expect(find.text('请输入回复内容...'), findsOneWidget);
      expect(find.text('发送'), findsOneWidget);
      // bump version checkbox should not appear for questions
      expect(find.text('bump version'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('should display task confirmation widget correctly',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'test-task-id',
        type: MessageType.task,
        summary: 'Test task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      // Verify the widget displays correctly for tasks
      expect(find.text('确认任务'), findsOneWidget);
      expect(find.text('Test task summary'), findsOneWidget);
      expect(find.text('添加确认备注...'), findsOneWidget);
      expect(find.text('发送'), findsOneWidget);
      // bump version checkbox should appear unchecked on the same row before git commit&push
      expect(find.text('bump version'), findsOneWidget);
      final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(checkbox.value, isFalse);

      final bumpRect = tester.getRect(find.text('bump version'));
      final gitCommitRect = tester.getRect(find.text('git commit&push'));
      expect((bumpRect.center.dy - gitCommitRect.center.dy).abs(), lessThan(4));
      expect(bumpRect.right, lessThan(gitCommitRect.left));
    });

    testWidgets('should handle text input correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(testMessage));

      // Find the text field and enter text
      final textField = find.byType(TextField);
      expect(textField, findsOneWidget);

      await tester.enterText(textField, 'Test reply text');
      await tester.pump();

      // Verify text was entered
      expect(find.text('Test reply text'), findsOneWidget);
    });

    testWidgets(
        'work_report git commit&push without bump version keeps original text',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'task-no-bump',
        type: MessageType.task,
        summary: 'Task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      await tester.tap(find.text('git commit&push'));
      await tester.pumpAndSettle();

      expect(mockChatProvider.confirmedTasks, hasLength(1));
      expect(
        mockChatProvider.confirmedTasks.single.$2,
        'git commit & push current work, task is finished, standby.',
      );
    });

    testWidgets(
        'work_report with bump version checked prepends bump version before git commit&push',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'task-with-bump',
        type: MessageType.task,
        summary: 'Task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      // Check bump version checkbox
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await tester.tap(find.text('git commit&push'));
      await tester.pumpAndSettle();

      expect(mockChatProvider.confirmedTasks, hasLength(1));
      expect(
        mockChatProvider.confirmedTasks.single.$2,
        'bump version\ngit commit & push current work, task is finished, standby.',
      );
      // Checkbox resets after successful send
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });

    testWidgets(
        'work_report composes custom input, bump version, then git commit&push',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'task-input-and-bump',
        type: MessageType.task,
        summary: 'Task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'update changelog');
      await tester.tap(find.text('bump version'));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await tester.tap(find.text('git commit&push'));
      await tester.pumpAndSettle();

      expect(mockChatProvider.confirmedTasks, hasLength(1));
      expect(
        mockChatProvider.confirmedTasks.single.$2,
        'update changelog\nbump version\ngit commit & push current work, task is finished, standby.',
      );
      expect(find.text('update changelog'), findsNothing);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });

    testWidgets(
        'work_report with bump version checked and manual send submits bump version',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'task-bump-only',
        type: MessageType.task,
        summary: 'Task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      await tester.tap(find.text('bump version'));
      await tester.pump();

      await tester.tap(find.text('发送'));
      await tester.pumpAndSettle();

      expect(mockChatProvider.confirmedTasks, hasLength(1));
      expect(mockChatProvider.confirmedTasks.single.$2, 'bump version');
    });

    testWidgets('work_report bump version checkbox works in compact layout too',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final taskMessage = ChatMessage(
        requestId: 'task-compact-bump',
        type: MessageType.task,
        summary: 'Task summary',
      );

      await tester.pumpWidget(buildTestWidget(taskMessage));
      await tester.pumpAndSettle();

      final bumpLabel = find.text('bump version');
      await tester.ensureVisible(bumpLabel);
      await tester.pumpAndSettle();
      await tester.tap(bumpLabel);
      await tester.pump();

      final gitCommitBtn = find.text('git commit&push');
      await tester.ensureVisible(gitCommitBtn);
      await tester.pumpAndSettle();
      await tester.tap(gitCommitBtn);
      await tester.pumpAndSettle();

      expect(mockChatProvider.confirmedTasks, hasLength(1));
      expect(
        mockChatProvider.confirmedTasks.single.$2,
        'bump version\ngit commit & push current work, task is finished, standby.',
      );
    });
  });
}

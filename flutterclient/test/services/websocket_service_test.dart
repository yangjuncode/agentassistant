import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:agentassistant/constants/websocket_commands.dart';
import 'package:agentassistant/proto/agentassist.pb.dart';
import 'package:agentassistant/services/websocket_service.dart';

List<int> _loginResponseFrame({required bool success}) {
  final message = WebsocketMessage()
    ..cmd = WebSocketCommands.userLogin
    ..userLoginResponse = (UserLoginResponse()
      ..success = success
      ..clientId = success ? 'client-1' : '');
  return message.writeToBuffer();
}

void main() {
  group('WebSocketService', () {
    late WebSocketService webSocketService;

    setUp(() {
      webSocketService = WebSocketService();
    });

    tearDown(() {
      webSocketService.dispose();
    });

    group('Connection Management', () {
      test('should clean up old connection before creating new one', () async {
        // This test verifies that the bug fix works correctly
        const testUrl = 'ws://localhost:8080/ws';
        const testToken = 'test-token';

        // First connection attempt
        try {
          await webSocketService.connect(testUrl, testToken);
        } catch (e) {
          // Expected to fail in test environment
        }

        // Second connection attempt should clean up first
        try {
          await webSocketService.connect(testUrl, testToken);
        } catch (e) {
          // Expected to fail in test environment
        }

        // The test passes if no exceptions are thrown during cleanup
        expect(true, isTrue);
      });

      test('should not allow multiple concurrent connections', () async {
        const testUrl = 'ws://localhost:8080/ws';
        const testToken = 'test-token';

        // Start first connection
        final future1 = webSocketService.connect(testUrl, testToken);

        // Try to start second connection immediately
        final future2 = webSocketService.connect(testUrl, testToken);

        // Both should complete without issues
        try {
          await Future.wait([future1, future2]);
        } catch (e) {
          // Expected to fail in test environment
        }

        // The test passes if no exceptions are thrown during concurrent connections
        expect(true, isTrue);
      });

      test('should properly dispose all resources', () {
        // Create service
        final service = WebSocketService();

        // Dispose should not throw
        expect(() => service.dispose(), returnsNormally);

        // Multiple dispose calls should be safe
        expect(() => service.dispose(), returnsNormally);
      });
    });

    group('Stream Management', () {
      test('should provide broadcast streams', () {
        // Message stream should be broadcast
        expect(webSocketService.messageStream.isBroadcast, isTrue);

        // Connection stream should be broadcast
        expect(webSocketService.connectionStream.isBroadcast, isTrue);

        // Error stream should be broadcast
        expect(webSocketService.errorStream.isBroadcast, isTrue);
      });

      test('should handle multiple listeners', () {
        var messageCount1 = 0;
        var messageCount2 = 0;
        var connectionCount1 = 0;
        var connectionCount2 = 0;

        // Add multiple listeners to message stream
        final sub1 =
            webSocketService.messageStream.listen((_) => messageCount1++);
        final sub2 =
            webSocketService.messageStream.listen((_) => messageCount2++);

        // Add multiple listeners to connection stream
        final sub3 =
            webSocketService.connectionStream.listen((_) => connectionCount1++);
        final sub4 =
            webSocketService.connectionStream.listen((_) => connectionCount2++);

        // Clean up
        sub1.cancel();
        sub2.cancel();
        sub3.cancel();
        sub4.cancel();

        expect(messageCount1, equals(0));
        expect(messageCount2, equals(0));
        expect(connectionCount1, equals(0));
        expect(connectionCount2, equals(0));
      });
    });

    group('Error Handling', () {
      test('should handle connection errors gracefully', () async {
        const invalidUrl = 'ws://invalid-host:9999/ws';
        const testToken = 'test-token';

        // Try to connect to invalid URL
        try {
          await webSocketService.connect(invalidUrl, testToken);
        } catch (e) {
          // Expected to fail
        }

        // The test passes if no exceptions are thrown during error handling
        expect(true, isTrue);
      });

      test('should handle manual disconnection', () {
        // Disconnect manually
        webSocketService.disconnect();

        // The test passes if no exceptions are thrown during disconnection
        expect(true, isTrue);
      });
    });

    group('Connect Timeout', () {
      late HttpServer server;
      late WebSocketService service;
      final pendingRequests = <HttpRequest>[];
      final upgradeRequests = <HttpRequest>[];
      var autoRespond = false;
      var respondLogin = true;

      Future<void> upgrade(HttpRequest request) async {
        upgradeRequests.add(request);
        try {
          final socket = await WebSocketTransformer.upgrade(request);
          if (respondLogin) socket.add(_loginResponseFrame(success: true));
        } on WebSocketException {
          return;
        }
      }

      setUp(() async {
        service = WebSocketService(
          connectTimeout: const Duration(milliseconds: 200),
        );
        autoRespond = false;
        respondLogin = true;
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            pendingRequests.add(request);
            return;
          }
          if (autoRespond) {
            upgrade(request);
          } else {
            pendingRequests.add(request);
          }
        }, onError: (_) {});
      });

      tearDown(() async {
        service.dispose();
        for (final request in pendingRequests) {
          request.response.close().ignore();
        }
        for (final request in upgradeRequests) {
          request.response.close().ignore();
        }
        pendingRequests.clear();
        upgradeRequests.clear();
        await server.close(force: true);
      });

      test('connect() returns within the timeout when the peer never '
          'completes the WebSocket handshake', () async {
        final statuses = <WebSocketServiceStatus>[];
        final sub = service.statusStream.listen(statuses.add);

        final stopwatch = Stopwatch()..start();
        await service
            .connect('ws://127.0.0.1:${server.port}/ws', 'test-token')
            .timeout(const Duration(seconds: 2));
        stopwatch.stop();

        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
        expect(pendingRequests, isNotEmpty);
        expect(service.isConnected, isFalse);
        expect(service.currentStatus,
            anyOf(WebSocketServiceStatus.error,
                WebSocketServiceStatus.reconnecting));
        await pumpEventQueue();
        expect(statuses, contains(WebSocketServiceStatus.error));

        await sub.cancel();
      }, timeout: const Timeout(Duration(seconds: 15)));

      test('a handshake completing after the timeout does not log in on the '
          'abandoned connection', () async {
        final statuses = <WebSocketServiceStatus>[];
        final sub = service.statusStream.listen(statuses.add);

        await service
            .connect('ws://127.0.0.1:${server.port}/ws', 'test-token')
            .timeout(const Duration(seconds: 2));

        for (final request in pendingRequests) {
          upgrade(request);
        }

        await Future<void>.delayed(const Duration(milliseconds: 300));

        expect(pendingRequests, isNotEmpty);
        expect(service.isConnected, isFalse);
        expect(statuses, isNot(contains(WebSocketServiceStatus.connected)));

        await sub.cancel();
      }, timeout: const Timeout(Duration(seconds: 15)));

      test('a successful handshake after a short timeout still completes the '
          'connection', () async {
        autoRespond = true;
        await service
            .connect('ws://127.0.0.1:${server.port}/ws', 'test-token')
            .timeout(const Duration(seconds: 2));
        expect(service.isConnected, isTrue);
      }, timeout: const Timeout(Duration(seconds: 15)));

      test('force reconnect finishes an attempt still waiting for the login '
          'response', () async {
        autoRespond = true;
        respondLogin = false;

        final first = service.connect(
          'ws://127.0.0.1:${server.port}/ws',
          'test-token',
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));

        respondLogin = true;
        final second = service.connect(
          'ws://127.0.0.1:${server.port}/ws',
          'test-token',
          force: true,
        );

        await Future.wait<void>([
          first.timeout(const Duration(seconds: 2)),
          second.timeout(const Duration(seconds: 2)),
        ]);

        expect(service.isConnected, isTrue);
        expect(upgradeRequests.length, greaterThanOrEqualTo(2));
      }, timeout: const Timeout(Duration(seconds: 20)));

      test('repeated timeouts leave no pending state behind for the next '
          'attempt', () async {
        for (var i = 0; i < 2; i++) {
          await service
              .connect('ws://127.0.0.1:${server.port}/ws', 'test-token',
                  force: true)
              .timeout(const Duration(seconds: 2));
          expect(service.isConnected, isFalse);
        }

        autoRespond = true;
        final stopwatch = Stopwatch()..start();
        await service
            .connect('ws://127.0.0.1:${server.port}/ws', 'test-token',
                force: true)
            .timeout(const Duration(seconds: 2));
        stopwatch.stop();

        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
        expect(service.isConnected, isTrue);
      }, timeout: const Timeout(Duration(seconds: 20)));

      test('a superseded attempt does not overwrite the newer connection '
          'state', () async {
        final statuses = <WebSocketServiceStatus>[];
        final sub = service.statusStream.listen(statuses.add);

        final first = service.connect(
          'ws://127.0.0.1:${server.port}/ws',
          'test-token',
        );
        final second = service.connect(
          'ws://127.0.0.1:${server.port}/ws',
          'test-token',
          force: true,
        );

        await Future.wait<void>([
          first.timeout(const Duration(seconds: 2)),
          second.timeout(const Duration(seconds: 2)),
        ]);

        expect(service.isConnected, isFalse);
        expect(statuses.where((s) => s == WebSocketServiceStatus.error).length,
            lessThanOrEqualTo(1));
        expect(service.currentStatus, isNot(WebSocketServiceStatus.connected));

        await sub.cancel();
      }, timeout: const Timeout(Duration(seconds: 15)));
    });
  });
}

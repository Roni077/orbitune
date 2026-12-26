import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/error/error_handler.dart';
import 'package:orbitune/core/logging/app_logger.dart';

void main() {
  group('Result & AppFailure', () {
    test('Success exposes value and fold calls onSuccess', () {
      const result = Result<int>.success(42);
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);
      expect(
        result.fold(
          onSuccess: (int v) => 'ok:$v',
          onFailure: (AppFailure f) => 'err:${f.message}',
        ),
        'ok:42',
      );
    });

    test('FailureResult exposes failure and fold calls onFailure', () {
      const failure = UnauthorizedDownloadFailure('Blocked by source policy');
      const result = Result<int>.failure(failure);
      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, same(failure));
      expect(
        result.fold(
          onSuccess: (int v) => 'ok:$v',
          onFailure: (AppFailure f) => 'err:${f.message}',
        ),
        'err:Blocked by source policy',
      );
    });
  });

  group('AppLogger', () {
    test('retains at most maxEntries in chronological order', () {
      final logger = AppLogger(maxEntries: 3);
      logger.debug('T', 'one');
      logger.info('T', 'two');
      logger.warning('T', 'three');
      logger.error('T', 'four');

      expect(logger.entries.length, 3);
      expect(logger.entries.map((e) => e.message).toList(), <String>[
        'two',
        'three',
        'four',
      ]);
      expect(logger.entries.last.level, LogLevel.error);

      logger.clear();
      expect(logger.entries, isEmpty);
    });
  });

  group('ErrorHandler', () {
    test('captures FormatException as ValidationFailure', () {
      final logger = AppLogger();
      final handler = ErrorHandler(logger);

      final failure = handler.capture(
        const FormatException('Malformed JSON'),
        StackTrace.current,
        tag: 'Backup',
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.message, 'Malformed JSON');
      expect(logger.entries.single.level, LogLevel.warning);
    });

    test('maps every StreamFailureReason to a friendly user message', () {
      final handler = ErrorHandler(AppLogger());

      for (final reason in StreamFailureReason.values) {
        final msg = handler.userMessage(
          StreamUnavailableFailure('raw', reason: reason),
        );
        expect(msg, isNotEmpty);
        expect(msg, isNot(contains('Exception')));
      }

      expect(
        handler.userMessage(const NetworkFailure('Timeout', isOffline: true)),
        contains('offline'),
      );
    });

    test('runGuarded executes callback cleanly', () async {
      final handler = ErrorHandler(AppLogger());
      var ran = false;
      await handler.runGuarded(() async {
        ran = true;
      });
      expect(ran, isTrue);
    });

    test('invokes onFatalError hook on uncaught zoned error', () async {
      final hookCalled = Completer<void>();
      var fatalHookCalls = 0;
      final handler = ErrorHandler(
        AppLogger(debugPrinter: (_) {}),
        onFatalError: () async {
          fatalHookCalls++;
          if (!hookCalled.isCompleted) {
            hookCalled.complete();
          }
        },
      );

      await handler.runGuarded(() {
        scheduleMicrotask(() => throw StateError('uncaught boom'));
      });

      await hookCalled.future.timeout(const Duration(seconds: 5));
      expect(fatalHookCalls, 1);
    });

    test(
      'downgrades just_audio /id/ proxy contentLength truncation without firing onFatalError',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
          },
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => throw HttpException(
              'Content size below specified contentLength.  '
              '1048576 bytes written but expected 5171242.',
              uri: Uri(path: '/id/7cf00dde-13c5-4188-a529-9f83b357a1f3'),
            ),
          );
        });

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fatalHookCalls, 0);
        expect(logger.entries, hasLength(1));
        expect(logger.entries.single.level, LogLevel.warning);
        expect(logger.entries.single.tag, 'AudioProxy');
      },
    );

    test(
      'still escalates non-/id/ contentLength HttpException as ZoneError',
      () async {
        final hookCalled = Completer<void>();
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
            if (!hookCalled.isCompleted) {
              hookCalled.complete();
            }
          },
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => throw HttpException(
              'Content size below specified contentLength.  '
              '100 bytes written but expected 500.',
              uri: Uri.parse('https://example.com/api/backup'),
            ),
          );
        });

        await hookCalled.future.timeout(const Duration(seconds: 5));
        expect(fatalHookCalls, 1);
        expect(logger.entries.single.level, LogLevel.error);
        expect(logger.entries.single.tag, 'ZoneError');
      },
    );

    test(
      'downgrades SocketException from just_audio _proxyHandlerForUri without firing onFatalError',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
          },
        );
        final proxyStack = StackTrace.fromString(
          '#10     _getUrl (package:just_audio/just_audio.dart:4592)\n'
          '#11     _proxyHandlerForUri.handler (package:just_audio/just_audio.dart:3829)\n'
          '#12     _ProxyHttpServer.start.<anonymous closure> (package:just_audio/just_audio.dart:2527)\n',
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => Error.throwWithStackTrace(
              const SocketException(
                "Failed host lookup: 'rr4---sn-ci5gup-jj0r.googlevideo.com' "
                '(OS Error: No address associated with hostname, errno = 7)',
              ),
              proxyStack,
            ),
          );
        });

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fatalHookCalls, 0);
        expect(logger.entries, hasLength(1));
        expect(logger.entries.single.level, LogLevel.warning);
        expect(logger.entries.single.tag, 'AudioProxy');
        expect(logger.entries.single.stackTrace, isNull);
        expect(
          logger.entries.single.message,
          contains('Transient just_audio proxy error'),
        );
      },
    );

    test(
      'downgrades non-truncation HttpException from just_audio _ProxyHttpServer without firing onFatalError',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
          },
        );
        final proxyStack = StackTrace.fromString(
          '#0      _ProxyHttpServer.start.<anonymous closure> '
          '(package:just_audio/just_audio.dart:2527)\n',
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => Error.throwWithStackTrace(
              const HttpException('Connection closed while receiving data'),
              proxyStack,
            ),
          );
        });

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fatalHookCalls, 0);
        expect(logger.entries, hasLength(1));
        expect(logger.entries.single.level, LogLevel.warning);
        expect(logger.entries.single.tag, 'AudioProxy');
        expect(logger.entries.single.stackTrace, isNull);
      },
    );

    test(
      'still escalates non-proxy SocketException as ZoneError and fires onFatalError',
      () async {
        final hookCalled = Completer<void>();
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
            if (!hookCalled.isCompleted) {
              hookCalled.complete();
            }
          },
        );
        final appStack = StackTrace.fromString(
          '#0      SomeClient.fetch (package:orbitune/core/network/client.dart:42)\n',
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => Error.throwWithStackTrace(
              const SocketException('Failed host lookup: example.com'),
              appStack,
            ),
          );
        });

        await hookCalled.future.timeout(const Duration(seconds: 5));
        expect(fatalHookCalls, 1);
        expect(logger.entries.single.level, LogLevel.error);
        expect(logger.entries.single.tag, 'ZoneError');
      },
    );

    test(
      'still escalates non-network StateError even with just_audio proxy frame',
      () async {
        final hookCalled = Completer<void>();
        final logger = AppLogger(debugPrinter: (_) {});
        var fatalHookCalls = 0;
        final handler = ErrorHandler(
          logger,
          onFatalError: () async {
            fatalHookCalls++;
            if (!hookCalled.isCompleted) {
              hookCalled.complete();
            }
          },
        );
        final proxyStack = StackTrace.fromString(
          '#0      _proxyHandlerForUri.handler (package:just_audio/just_audio.dart:3829)\n',
        );

        await handler.runGuarded(() {
          scheduleMicrotask(
            () => Error.throwWithStackTrace(
              StateError('unexpected proxy state'),
              proxyStack,
            ),
          );
        });

        await hookCalled.future.timeout(const Duration(seconds: 5));
        expect(fatalHookCalls, 1);
        expect(logger.entries.single.level, LogLevel.error);
        expect(logger.entries.single.tag, 'ZoneError');
      },
    );
  });
}

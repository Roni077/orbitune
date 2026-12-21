import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart' as logging;
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/utils/path_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AppConstants.debugLogChannelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('AppLogger redaction & export', () {
    test('defaults maxEntries to 1000', () {
      final logger = AppLogger();
      expect(AppConstants.maxLogEntries, 1000);
      expect(logger.maxEntries, 1000);
    });

    test(
      'sanitizeUrlForLog removes sensitive params and keeps diagnostics',
      () {
        final uri = Uri.parse(
          'https://rr1---sn.googlevideo.com/videoplayback'
          '?itag=251&mime=audio%2Fwebm&clen=5123456&expire=1799999999'
          '&c=VISIONOS&ump=1&sabr=0'
          '&sig=SECRET_SIG&Signature=UPPER_SIG&s=CIPHER_S'
          '&lsig=SECRET_LSIG&pot=SECRET_POT&n=SECRET_N&ip=203.0.113.9',
        );

        final sanitized = AppLogger.sanitizeUrlForLog(uri);
        final parsed = Uri.parse(sanitized);

        expect(parsed.host, 'rr1---sn.googlevideo.com');
        expect(parsed.path, '/videoplayback');
        expect(parsed.queryParameters['itag'], '251');
        expect(parsed.queryParameters['mime'], 'audio/webm');
        expect(parsed.queryParameters['clen'], '5123456');
        expect(parsed.queryParameters['expire'], '1799999999');
        expect(parsed.queryParameters['c'], 'VISIONOS');
        expect(parsed.queryParameters['ump'], '1');
        expect(parsed.queryParameters['sabr'], '0');

        for (final secret in const <String>[
          'SECRET_SIG',
          'UPPER_SIG',
          'CIPHER_S',
          'SECRET_LSIG',
          'SECRET_POT',
          'SECRET_N',
          '203.0.113.9',
        ]) {
          expect(sanitized, isNot(contains(secret)));
        }
        for (final key in const <String>[
          'sig',
          'Signature',
          's',
          'lsig',
          'pot',
          'n',
          'ip',
        ]) {
          expect(parsed.queryParameters.containsKey(key), isFalse);
        }
      },
    );

    test(
      'sanitizeUrlForLog drops trailing question mark when all params stripped',
      () {
        final uri = Uri.parse(
          'https://example.com/stream?sig=abc&pot=xyz&ip=1.2.3.4',
        );
        expect(AppLogger.sanitizeUrlForLog(uri), 'https://example.com/stream');
      },
    );

    test('sanitizeMessageUrls redacts multiple embedded URLs cleanly', () {
      const raw =
          'Primary https://rr1.googlevideo.com/videoplayback?itag=251&pot=p1&sig=s1, '
          'fallback (https://rr2.googlevideo.com/videoplayback?itag=140&n=n2&ip=9.9.9.9).';

      final safe = AppLogger.sanitizeMessageUrls(raw);

      expect(safe, contains('itag=251'));
      expect(safe, contains('itag=140'));
      expect(safe, isNot(contains('p1')));
      expect(safe, isNot(contains('s1')));
      expect(safe, isNot(contains('n2')));
      expect(safe, isNot(contains('9.9.9.9')));
      expect(safe, contains(', fallback ('));
      expect(safe, endsWith(').'));
    });

    test('exportText emits header, errors, stack traces, and redacted URLs', () {
      final logger = AppLogger(debugPrinter: (_) {});
      final trace = StackTrace.fromString('#0 testFrame (test.dart:12)');
      logger.info(
        'Resolver',
        'Selected https://rr1.googlevideo.com/videoplayback?itag=251&sig=hideMe&pot=hidePot',
      );
      logger.error(
        'Proxy',
        'Chunk failed',
        error:
            'HTTP 403 https://rr2.googlevideo.com/videoplayback?ip=8.8.8.8&clen=99',
        stackTrace: trace,
      );

      final exported = logger.exportText(header: 'AppVersion: 1.0.0+1');

      expect(exported, contains('Orbitune Debug Log'));
      expect(exported, contains('Entries: 2/1000'));
      expect(exported, contains('AppVersion: 1.0.0+1'));
      expect(exported, contains('[INFO][Resolver] Selected '));
      expect(exported, contains('itag=251'));
      expect(exported, contains('clen=99'));
      expect(exported, contains('#0 testFrame (test.dart:12)'));
      expect(exported, isNot(contains('hideMe')));
      expect(exported, isNot(contains('hidePot')));
      expect(exported, isNot(contains('8.8.8.8')));
    });

    test('mirrors formatted lines to debugPrinter callback', () {
      final printed = <String>[];
      final logger = AppLogger(debugPrinter: printed.add);

      logger.warning(
        'YtSession',
        'Blocked https://rr1.googlevideo.com/videoplayback?itag=140&sig=nope',
        error: 'status=403',
      );

      expect(printed, hasLength(1));
      expect(printed.single, contains('[Orbitune][WARNING][YtSession]'));
      expect(printed.single, contains('itag=140'));
      expect(printed.single, contains('error=status=403'));
      expect(printed.single, isNot(contains('nope')));
    });
  });

  group('attachPackageLogging', () {
    late StreamSubscription<logging.LogRecord> sub;
    late logging.Level previousLevel;

    setUp(() {
      previousLevel = logging.Logger.root.level;
    });

    tearDown(() async {
      await sub.cancel();
      logging.Logger.root.level = previousLevel;
    });

    test(
      'forwards package:logging records at mapped severities with redaction',
      () {
        final logger = AppLogger(debugPrinter: (_) {});
        sub = attachPackageLogging(logger, level: logging.Level.FINE);

        final clientLogger = logging.Logger('YoutubeExplode.HttpClient');
        clientLogger.finest('ignored below FINE');
        clientLogger.fine(
          'GET https://rr1.googlevideo.com/videoplayback?itag=251&pot=secret',
        );
        clientLogger.info('manifest ok');
        clientLogger.warning('retry attempt');
        clientLogger.severe('request failed', StateError('boom'));

        expect(logger.entries, hasLength(4));
        expect(logger.entries[0].level, LogLevel.debug);
        expect(logger.entries[0].tag, 'YoutubeExplode.HttpClient');
        expect(logger.entries[0].message, contains('itag=251'));
        expect(logger.entries[0].message, isNot(contains('secret')));
        expect(logger.entries[1].level, LogLevel.info);
        expect(logger.entries[2].level, LogLevel.warning);
        expect(logger.entries[3].level, LogLevel.error);
        expect(logger.entries[3].error, isA<StateError>());
      },
    );
  });

  group('DebugLogExporter', () {
    test(
      'buildTimestampedFileName formats UTC timestamp deterministically',
      () {
        final name = DebugLogExporter.buildTimestampedFileName(
          DateTime.utc(2026, 12, 21, 6, 5, 9),
        );
        expect(name, 'orbitune_debug_20261221_060509.log');
      },
    );

    test(
      'exportToDownloads invokes native channel with redacted content',
      () async {
        String? capturedMethod;
        String? capturedFileName;
        String? capturedContent;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              capturedMethod = call.method;
              final args = call.arguments as Map<Object?, Object?>;
              capturedFileName = args['fileName'] as String?;
              capturedContent = args['content'] as String?;
              return <String, Object?>{
                'uri': 'content://media/external/downloads/42',
                'displayPath':
                    'Download/Orbitune/orbitune_debug_20261221_060509.log',
                'bytesWritten': (capturedContent ?? '').length,
              };
            });

        final logger = AppLogger(debugPrinter: (_) {})
          ..info(
            'Player',
            'Playing https://rr1.googlevideo.com/videoplayback?itag=251&sig=topsecret',
          );
        final exporter = DebugLogExporter(
          clock: () => DateTime.utc(2026, 12, 21, 6, 5, 9),
        );

        final result = await exporter.exportToDownloads(logger);

        expect(capturedMethod, 'saveToDownloads');
        expect(capturedFileName, 'orbitune_debug_20261221_060509.log');
        expect(capturedContent, contains('itag=251'));
        expect(capturedContent, isNot(contains('topsecret')));
        expect(result.isSuccess, isTrue);
        final value = result.valueOrNull!;
        expect(
          value.displayPath,
          'Download/Orbitune/orbitune_debug_20261221_060509.log',
        );
        expect(value.uri, 'content://media/external/downloads/42');
        expect(value.bytesWritten, greaterThan(0));
      },
    );

    test(
      'exportToDownloads falls back to filePickerSaver on MissingPluginException',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              throw MissingPluginException('No native channel');
            });

        String? savedName;
        int savedBytes = 0;
        final exporter = DebugLogExporter(
          clock: () => DateTime.utc(2026, 12, 21, 7, 0, 0),
          filePickerSaver:
              ({
                required String fileName,
                required Uint8List bytes,
                required String mimeType,
              }) async {
                savedName = fileName;
                savedBytes = bytes.length;
                return Uri.parse('file:///tmp/$fileName');
              },
        );
        final logger = AppLogger(debugPrinter: (_) {})..info('Test', 'hello');

        final result = await exporter.exportToDownloads(logger);

        expect(result.isSuccess, isTrue);
        expect(savedName, 'orbitune_debug_20261221_070000.log');
        expect(savedBytes, greaterThan(0));
        expect(
          result.valueOrNull!.displayPath,
          'file:///tmp/orbitune_debug_20261221_070000.log',
        );
      },
    );

    test(
      'exportToDownloads returns ValidationFailure when fallback picker cancels',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              throw MissingPluginException('No native channel');
            });

        final exporter = DebugLogExporter(
          filePickerSaver:
              ({
                required String fileName,
                required Uint8List bytes,
                required String mimeType,
              }) async => null,
        );
        final logger = AppLogger(debugPrinter: (_) {})..info('Test', 'cancel');

        final result = await exporter.exportToDownloads(logger);

        expect(result.isFailure, isTrue);
        expect(result.failureOrNull, isA<ValidationFailure>());
      },
    );

    test(
      'exportToDownloads surfaces PlatformException as UnexpectedFailure',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              throw PlatformException(
                code: 'LOG_EXPORT_ERROR',
                message: 'Disk full',
              );
            });

        final exporter = DebugLogExporter();
        final logger = AppLogger(debugPrinter: (_) {})..info('Test', 'full');

        final result = await exporter.exportToDownloads(logger);

        expect(result.isFailure, isTrue);
        expect(result.failureOrNull, isA<UnexpectedFailure>());
        expect(result.failureOrNull!.message, 'Disk full');
      },
    );

    test(
      'writeLatestSnapshot writes orbitune_debug_latest.log to temp dir',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('orbitune_log_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final exporter = DebugLogExporter(
          snapshotDirectoryProvider: () async => tempDir,
        );
        final logger = AppLogger(debugPrinter: (_) {})
          ..info('Snapshot', 'Testing snapshot write');

        final result = await exporter.writeLatestSnapshot(logger);

        expect(result.isSuccess, isTrue);
        final expectedPath = PathUtils.join(
          tempDir.path,
          AppConstants.debugLogLatestFileName,
        );
        expect(result.valueOrNull, expectedPath);
        final contents = await File(expectedPath).readAsString();
        expect(contents, contains('Testing snapshot write'));
        expect(contents, contains('Orbitune Debug Log'));
      },
    );
  });
}

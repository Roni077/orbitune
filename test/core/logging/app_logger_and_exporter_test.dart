import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart' as logging;
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/logging/session_log_writer.dart';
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
          'https://example.com/stream?sig=abc&pot=xyz&ip=1.2.3.4&key=AIzaSecret',
        );
        expect(AppLogger.sanitizeUrlForLog(uri), 'https://example.com/stream');
      },
    );

    test(
      'sanitizeUrlForLog and sanitizeMessageUrls redact key query param case-insensitively',
      () {
        final uri = Uri.parse(
          'https://music.youtube.com/youtubei/v1/browse?alt=json&key=AIzaSySecret123&KEY=AIzaUpper456',
        );
        final sanitized = AppLogger.sanitizeUrlForLog(uri);
        final parsed = Uri.parse(sanitized);

        expect(parsed.queryParameters['alt'], 'json');
        expect(parsed.queryParameters.containsKey('key'), isFalse);
        expect(parsed.queryParameters.containsKey('KEY'), isFalse);
        expect(sanitized, isNot(contains('AIzaSySecret123')));
        expect(sanitized, isNot(contains('AIzaUpper456')));

        const raw =
            'POST failed uri=https://www.youtube.com/youtubei/v1/player?key=AIzaSyB-secret&prettyPrint=false';
        final safe = AppLogger.sanitizeMessageUrls(raw);
        expect(safe, contains('prettyPrint=false'));
        expect(safe, isNot(contains('AIzaSyB-secret')));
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

    test(
      'exportContentToDownloads passes existingUri and disables picker fallback',
      () async {
        Map<Object?, Object?>? capturedArgs;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              capturedArgs = call.arguments as Map<Object?, Object?>;
              return <String, Object?>{
                'uri': 'content://media/external/downloads/99',
                'displayPath':
                    'Download/Orbitune/orbitune_session_20261224_103000.log',
                'bytesWritten': 12,
                'updatedInPlace': true,
              };
            });

        final exporter = DebugLogExporter();
        final result = await exporter.exportContentToDownloads(
          content: 'hello world!',
          fileName: 'orbitune_session_20261224_103000.log',
          existingUri: 'content://media/external/downloads/99',
          allowFilePickerFallback: false,
        );

        expect(result.isSuccess, isTrue);
        expect(
          capturedArgs?['existingUri'],
          'content://media/external/downloads/99',
        );

        var pickerCalled = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              throw MissingPluginException('no channel');
            });
        final headlessExporter = DebugLogExporter(
          filePickerSaver:
              ({
                required String fileName,
                required Uint8List bytes,
                required String mimeType,
              }) async {
                pickerCalled = true;
                return Uri.parse('file:///tmp/$fileName');
              },
        );
        final headlessResult = await headlessExporter.exportContentToDownloads(
          content: 'hello',
          fileName: 'orbitune_session_20261224_103000.log',
          allowFilePickerFallback: false,
        );
        expect(headlessResult.isFailure, isTrue);
        expect(pickerCalled, isFalse);
      },
    );

    test(
      'drainNativeLogs and deleteExportedLog handle happy path and missing plugin',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              return switch (call.method) {
                'drainNativeLogs' => <String>['[2026][DEBUG][YtSession] ok'],
                'deleteExportedLog' =>
                  (call.arguments as Map<Object?, Object?>)['uri'] ==
                      'content://media/external/downloads/7',
                _ => null,
              };
            });

        final exporter = DebugLogExporter();
        expect(await exporter.drainNativeLogs(), <String>[
          '[2026][DEBUG][YtSession] ok',
        ]);
        expect(
          await exporter.deleteExportedLog(
            'content://media/external/downloads/7',
          ),
          isTrue,
        );
        expect(
          await exporter.deleteExportedLog(
            'content://media/external/downloads/8',
          ),
          isFalse,
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              throw MissingPluginException('no channel');
            });
        expect(await exporter.drainNativeLogs(), isEmpty);
        expect(
          await exporter.deleteExportedLog(
            'content://media/external/downloads/7',
          ),
          isFalse,
        );
      },
    );
  });

  group('AppLogger listeners & native log section', () {
    test('notifies listeners safely and supports removeListener', () {
      final logger = AppLogger(debugPrinter: (_) {});
      final received = <String>[];
      void listener(LogEntry entry) {
        received.add(entry.message);
      }

      logger.addListener(listener);
      logger.addListener((_) => throw StateError('observer crash'));
      logger.info('Tag', 'first');
      logger.removeListener(listener);
      logger.info('Tag', 'second');

      expect(received, <String>['first']);
    });

    test('exportText includes redacted nativeLogs section when provided', () {
      final logger = AppLogger(debugPrinter: (_) {})..info('Dart', 'ok');
      final exported = logger.exportText(
        nativeLogs: const <String>[
          '[2026][DEBUG][YtSession] url=https://rr1.googlevideo.com/videoplayback?itag=251&pot=secretPot',
        ],
      );

      expect(exported, contains('--- Native Logs ---'));
      expect(exported, contains('itag=251'));
      expect(exported, isNot(contains('secretPot')));
    });

    test(
      'formatNativeLogsSection supports incremental prefixed output without repeated headers',
      () {
        final section = AppLogger.formatNativeLogsSection(
          const <String>[
            '[2026][WARNING][YtSession] req=https://www.youtube.com/youtubei/v1/player?key=AIzaSecret&prettyPrint=false',
            '[2026][DEBUG][YtSession] stream=https://rr1.googlevideo.com/videoplayback?itag=140&sig=sigSecret&pot=potSecret',
          ],
          includeHeader: false,
          linePrefix: '[NATIVE] ',
        );

        expect(section, isNot(contains('--- Native Logs ---')));
        final lines = section
            .trim()
            .split('\n')
            .where((String line) => line.isNotEmpty)
            .toList();
        expect(lines, hasLength(2));
        expect(lines[0], startsWith('[NATIVE] [2026][WARNING][YtSession]'));
        expect(lines[0], contains('prettyPrint=false'));
        expect(lines[0], isNot(contains('AIzaSecret')));
        expect(lines[1], startsWith('[NATIVE] [2026][DEBUG][YtSession]'));
        expect(lines[1], contains('itag=140'));
        expect(lines[1], isNot(contains('sigSecret')));
        expect(lines[1], isNot(contains('potSecret')));
      },
    );
  });

  group('SessionLogWriter', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('orbitune_session_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'writes header, replays startup entries, redacts URLs, and updates same URI in place',
      () async {
        final saveCalls = <Map<Object?, Object?>>[];
        final nativeQueue = <String>[
          '[2026-12-24T10:00:01.000Z][DEBUG][YtSession] native https://rr1.googlevideo.com/videoplayback?itag=140&sig=nativeSecret',
        ];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              switch (call.method) {
                case 'saveToDownloads':
                  final args = call.arguments as Map<Object?, Object?>;
                  saveCalls.add(args);
                  return <String, Object?>{
                    'uri': 'content://media/external/downloads/101',
                    'displayPath': 'Download/Orbitune/${args['fileName']}',
                    'bytesWritten': (args['content'] as String).length,
                    'updatedInPlace': args['existingUri'] != null,
                  };
                case 'drainNativeLogs':
                  final out = List<String>.of(nativeQueue);
                  nativeQueue.clear();
                  return out;
                default:
                  return null;
              }
            });

        final logger = AppLogger(debugPrinter: (_) {})
          ..info('Startup', 'booted before writer init');
        final exporter = DebugLogExporter();
        final writer = SessionLogWriter(
          logger: logger,
          exporter: exporter,
          directoryProvider: () async => tempDir,
          clock: () => DateTime.utc(2026, 12, 24, 10, 30, 0),
        );
        addTearDown(writer.dispose);

        await writer.initialize(appVersion: '1.2.3+4');
        logger.warning(
          'Player',
          'Retry https://rr1.googlevideo.com/videoplayback?itag=251&pot=dartSecret',
        );
        await writer.exportCurrentSession();

        expect(saveCalls, hasLength(1));
        expect(saveCalls.first['existingUri'], isNull);
        expect(
          saveCalls.first['fileName'],
          'orbitune_session_20261224_103000.log',
        );
        final firstContent = saveCalls.first['content'] as String;
        expect(firstContent, contains('Orbitune Session Log'));
        expect(firstContent, contains('AppVersion: 1.2.3+4'));
        expect(firstContent, contains('LogSchemaVersion: 1'));
        expect(firstContent, contains('booted before writer init'));
        expect(firstContent, contains('itag=251'));
        expect(firstContent, contains('itag=140'));
        expect(firstContent, isNot(contains('dartSecret')));
        expect(firstContent, isNot(contains('nativeSecret')));

        logger.error('Player', 'Second failure');
        nativeQueue.add(
          '[2026-12-24T10:00:05.000Z][WARNING][YtSession] failed https://www.youtube.com/youtubei/v1/player?key=AIzaNativeKey&prettyPrint=false',
        );
        await writer.exportCurrentSession(markFinalized: true);

        expect(saveCalls, hasLength(2));
        expect(
          saveCalls[1]['existingUri'],
          'content://media/external/downloads/101',
        );
        final secondContent = saveCalls[1]['content'] as String;
        expect(secondContent, contains('Second failure'));
        expect(secondContent, isNot(contains('--- Native Logs ---')));
        expect(
          '[NATIVE] '.allMatches(secondContent).length,
          greaterThanOrEqualTo(2),
        );
        expect(secondContent, contains('prettyPrint=false'));
        expect(secondContent, isNot(contains('AIzaNativeKey')));
        expect(writer.currentMetadata?.finalized, isTrue);
      },
    );

    test('enforces maxFileBytes with explicit TRUNCATED marker', () async {
      final logger = AppLogger(debugPrinter: (_) {});
      final writer = SessionLogWriter(
        logger: logger,
        exporter: DebugLogExporter(),
        directoryProvider: () async => tempDir,
        clock: () => DateTime.utc(2026, 12, 24, 11, 0, 0),
        maxFileBytes: 320,
      );
      addTearDown(writer.dispose);

      await writer.initialize(appVersion: '1.0.0');
      for (var i = 0; i < 10; i++) {
        logger.info('Loop', 'entry-$i ${'x' * 60}');
      }
      await writer.flush();

      final file = File(writer.sessionFilePath!);
      final content = await file.readAsString();
      expect(
        content,
        contains('[TRUNCATED: session log reached 320 byte cap]'),
      );
      expect(writer.currentMetadata?.truncated, isTrue);
    });

    test(
      'exportPendingPreviousSessions recovers un-exported crashed sessions and prunes old logs',
      () async {
        final sessionDir = Directory(
          PathUtils.join(tempDir.path, AppConstants.sessionLogsSubdir),
        );
        await sessionDir.create(recursive: true);

        final deletedUris = <String>[];
        final exportedNames = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              switch (call.method) {
                case 'saveToDownloads':
                  final args = call.arguments as Map<Object?, Object?>;
                  final name = args['fileName'] as String;
                  exportedNames.add(name);
                  return <String, Object?>{
                    'uri': 'content://media/external/downloads/$name',
                    'displayPath': 'Download/Orbitune/$name',
                    'bytesWritten': (args['content'] as String).length,
                  };
                case 'deleteExportedLog':
                  final args = call.arguments as Map<Object?, Object?>;
                  deletedUris.add(args['uri'] as String);
                  return true;
                case 'drainNativeLogs':
                  return <String>[];
                default:
                  return null;
              }
            });

        // Seed 3 older sessions: oldest already exported, newest crashed (dirty).
        for (final spec in <(String, String?, bool)>[
          (
            '20261224_080000',
            'content://media/external/downloads/old_exported',
            false,
          ),
          ('20261224_080100', null, true),
          ('20261224_080200', 'content://media/external/downloads/mid', false),
        ]) {
          final (id, uri, dirty) = spec;
          final fileName = 'orbitune_session_$id.log';
          await File(
            PathUtils.join(sessionDir.path, fileName),
          ).writeAsString('Session $id log');
          final meta = SessionLogMetadata(
            sessionId: id,
            fileName: fileName,
            startedAt: '2026-12-24T08:00:00Z',
            exportedUri: uri,
            dirty: dirty,
            finalized: !dirty,
          );
          await File(
            PathUtils.join(sessionDir.path, 'orbitune_session_$id.meta'),
          ).writeAsString(jsonEncode(meta.toJson()));
        }

        final writer = SessionLogWriter(
          logger: AppLogger(debugPrinter: (_) {}),
          exporter: DebugLogExporter(),
          directoryProvider: () async => tempDir,
          clock: () => DateTime.utc(2026, 12, 24, 9, 0, 0),
          maxRetainedSessions: 2,
        );
        addTearDown(writer.dispose);

        await writer.initialize(appVersion: '1.0.0');
        await writer.exportPendingPreviousSessions();

        expect(exportedNames, contains('orbitune_session_20261224_080100.log'));
        expect(
          deletedUris,
          contains('content://media/external/downloads/old_exported'),
        );
        expect(
          deletedUris,
          contains(
            'content://media/external/downloads/orbitune_session_20261224_080100.log',
          ),
        );

        final remainingLogs =
            (await sessionDir.list().toList())
                .whereType<File>()
                .where((File f) => PathUtils.extension(f.path) == '.log')
                .map((File f) => PathUtils.basename(f.path))
                .toList()
              ..sort();
        expect(remainingLogs, <String>[
          'orbitune_session_20261224_080200.log',
          'orbitune_session_20261224_090000.log',
        ]);
      },
    );

    test(
      'flushes immediately on warning/error while deferring info entries',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final writer = SessionLogWriter(
          logger: logger,
          exporter: DebugLogExporter(),
          directoryProvider: () async => tempDir,
          clock: () => DateTime.utc(2026, 12, 24, 12, 0, 0),
          flushInterval: const Duration(hours: 1),
        );
        addTearDown(writer.dispose);

        await writer.initialize(appVersion: '1.0.0');
        final file = File(writer.sessionFilePath!);

        Future<String> waitForContent(String needle) async {
          for (var i = 0; i < 50; i++) {
            final text = await file.readAsString();
            if (text.contains(needle)) {
              return text;
            }
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          return file.readAsString();
        }

        logger.info('Info', 'buffered line');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(await file.readAsString(), isNot(contains('buffered line')));

        logger.warning('Warn', 'urgent line');
        final afterWarn = await waitForContent('urgent line');
        expect(afterWarn, contains('buffered line'));
        expect(afterWarn, contains('urgent line'));

        logger.error('Err', 'fatal line');
        final afterError = await waitForContent('fatal line');
        expect(afterError, contains('fatal line'));
      },
    );

    test(
      'setEnabled(false) pauses buffering and skips exportCurrentSession until re-enabled',
      () async {
        final savedContents = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              switch (call.method) {
                case 'saveToDownloads':
                  final args = call.arguments as Map<Object?, Object?>;
                  final content = args['content'] as String;
                  savedContents.add(content);
                  return <String, Object?>{
                    'uri': 'content://media/external/downloads/202',
                    'displayPath': 'Download/Orbitune/${args['fileName']}',
                    'bytesWritten': content.length,
                  };
                case 'drainNativeLogs':
                  return <String>[];
                default:
                  return null;
              }
            });

        final logger = AppLogger(debugPrinter: (_) {});
        final writer = SessionLogWriter(
          logger: logger,
          exporter: DebugLogExporter(),
          directoryProvider: () async => tempDir,
          clock: () => DateTime.utc(2026, 12, 24, 12, 5, 0),
        );
        addTearDown(writer.dispose);

        await writer.initialize(appVersion: '1.0.0');
        final file = File(writer.sessionFilePath!);

        writer.setEnabled(false);
        logger.info('Disabled', 'must not persist');
        await writer.flush();
        await writer.exportCurrentSession();

        expect(savedContents, isEmpty);
        expect(await file.readAsString(), isNot(contains('must not persist')));

        writer.setEnabled(true);
        logger.info('Enabled', 'should persist');
        await writer.exportCurrentSession();

        expect(savedContents, hasLength(1));
        expect(savedContents.single, contains('should persist'));
        expect(savedContents.single, isNot(contains('must not persist')));
      },
    );

    test(
      'exportOnFatalError flushes immediately and honors fatalExportCooldown',
      () async {
        var now = DateTime.utc(2026, 12, 24, 12, 10, 0);
        final savedContents = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              switch (call.method) {
                case 'saveToDownloads':
                  final args = call.arguments as Map<Object?, Object?>;
                  final content = args['content'] as String;
                  savedContents.add(content);
                  return <String, Object?>{
                    'uri': 'content://media/external/downloads/303',
                    'displayPath': 'Download/Orbitune/${args['fileName']}',
                    'bytesWritten': content.length,
                  };
                case 'drainNativeLogs':
                  return <String>[];
                default:
                  return null;
              }
            });

        final logger = AppLogger(debugPrinter: (_) {});
        final writer = SessionLogWriter(
          logger: logger,
          exporter: DebugLogExporter(),
          directoryProvider: () async => tempDir,
          clock: () => now,
          flushInterval: const Duration(hours: 1),
          fatalExportCooldown: const Duration(seconds: 3),
        );
        addTearDown(writer.dispose);

        await writer.initialize(appVersion: '1.0.0');
        final file = File(writer.sessionFilePath!);

        logger.debug('FatalTest', 'entry-1');
        await writer.exportOnFatalError();
        expect(savedContents, hasLength(1));
        expect(savedContents.last, contains('entry-1'));

        now = now.add(const Duration(seconds: 1));
        logger.debug('FatalTest', 'entry-2');
        await writer.exportOnFatalError();
        expect(savedContents, hasLength(1));
        expect(await file.readAsString(), contains('entry-2'));

        now = now.add(const Duration(seconds: 3));
        await writer.exportOnFatalError();
        expect(savedContents, hasLength(2));
        expect(savedContents.last, contains('entry-2'));
      },
    );
  });
}

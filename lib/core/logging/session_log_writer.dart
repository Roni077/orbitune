import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:path_provider/path_provider.dart';

/// Persisted sidecar metadata describing a single session log file.
final class SessionLogMetadata {
  /// Creates a [SessionLogMetadata] snapshot.
  const SessionLogMetadata({
    required this.sessionId,
    required this.fileName,
    required this.startedAt,
    this.exportedUri,
    this.dirty = true,
    this.finalized = false,
    this.truncated = false,
  });

  /// Unique session identifier derived from its UTC start timestamp.
  final String sessionId;

  /// Log filename (e.g. `orbitune_session_20261224_103000.log`).
  final String fileName;

  /// ISO-8601 UTC timestamp when the session began.
  final String startedAt;

  /// Platform URI returned by Downloads export (`content://` or `file://`).
  final String? exportedUri;

  /// Whether local changes have not yet been mirrored to Downloads.
  final bool dirty;

  /// Whether this session has been finalized (app detached or recovered).
  final bool finalized;

  /// Whether the session log hit [AppConstants.maxSessionLogFileBytes].
  final bool truncated;

  /// Returns a copy with selectively updated fields.
  SessionLogMetadata copyWith({
    String? exportedUri,
    bool clearExportedUri = false,
    bool? dirty,
    bool? finalized,
    bool? truncated,
  }) => SessionLogMetadata(
    sessionId: sessionId,
    fileName: fileName,
    startedAt: startedAt,
    exportedUri: clearExportedUri ? null : (exportedUri ?? this.exportedUri),
    dirty: dirty ?? this.dirty,
    finalized: finalized ?? this.finalized,
    truncated: truncated ?? this.truncated,
  );

  /// Serializes this metadata to a JSON-compatible map.
  Map<String, Object?> toJson() => <String, Object?>{
    'sessionId': sessionId,
    'fileName': fileName,
    'startedAt': startedAt,
    'exportedUri': exportedUri,
    'dirty': dirty,
    'finalized': finalized,
    'truncated': truncated,
  };

  /// Parses a [SessionLogMetadata] instance from decoded JSON [json].
  static SessionLogMetadata? tryFromJson(Object? json) {
    if (json is! Map<Object?, Object?>) {
      return null;
    }
    final sessionId = json['sessionId'];
    final fileName = json['fileName'];
    final startedAt = json['startedAt'];
    if (sessionId is! String ||
        sessionId.isEmpty ||
        fileName is! String ||
        fileName.isEmpty ||
        startedAt is! String ||
        startedAt.isEmpty) {
      return null;
    }
    final exportedUri = json['exportedUri'];
    final dirty = json['dirty'];
    final finalized = json['finalized'];
    final truncated = json['truncated'];
    return SessionLogMetadata(
      sessionId: sessionId,
      fileName: fileName,
      startedAt: startedAt,
      exportedUri: exportedUri is String && exportedUri.isNotEmpty
          ? exportedUri
          : null,
      dirty: dirty is bool ? dirty : true,
      finalized: finalized is bool ? finalized : false,
      truncated: truncated is bool ? truncated : false,
    );
  }
}

/// Continuously persists redacted `DEBUG`..`ERROR` [AppLogger] entries to
/// app-private storage (`2 MB` cap per session) and mirrors each session to a
/// single `Download/Orbitune/orbitune_session_<YYYYMMDD_HHMMSS>.log` file.
///
/// Instantiating [SessionLogWriter] performs no disk I/O so widget tests that
/// do not call [initialize] stay isolated from platform channels.
final class SessionLogWriter {
  /// Creates a [SessionLogWriter].
  SessionLogWriter({
    required this._logger,
    required this._exporter,
    this._enabled = AppConstants.autoSaveSessionLogsDefault,
    Future<Directory> Function()? directoryProvider,
    DateTime Function()? clock,
    this.maxFileBytes = AppConstants.maxSessionLogFileBytes,
    this.maxRetainedSessions = AppConstants.maxRetainedSessionLogs,
    this.flushInterval = AppConstants.sessionLogFlushInterval,
    this.fatalExportCooldown = const Duration(seconds: 3),
  }) : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory,
       _clock = clock ?? DateTime.now;

  static const String _filePrefix = 'orbitune_session_';
  static const int _logSchemaVersion = 1;

  final AppLogger _logger;
  final DebugLogExporter _exporter;
  final Future<Directory> Function() _directoryProvider;
  final DateTime Function() _clock;

  /// Maximum UTF-8 byte size allowed for a single session log file.
  final int maxFileBytes;

  /// Maximum number of session log files kept locally and in Downloads.
  final int maxRetainedSessions;

  /// Debounce interval before flushing normal buffered entries to disk.
  final Duration flushInterval;

  /// Minimum interval between automatic exports triggered by fatal errors.
  final Duration fatalExportCooldown;

  bool _enabled;
  bool _initialized = false;
  bool _disposed = false;
  bool _listening = false;
  int _bytesWritten = 0;
  Directory? _sessionDir;
  File? _sessionFile;
  File? _metaFile;
  SessionLogMetadata? _meta;
  final StringBuffer _pendingBuffer = StringBuffer();
  Timer? _flushTimer;
  Future<void> _writeChain = Future<void>.value();
  Future<void>? _exportInFlight;
  DateTime? _lastFatalExportAt;

  /// Whether automatic session log saving is currently enabled.
  bool get isEnabled => _enabled;

  /// Whether [initialize] has completed and an active session file is open.
  bool get isInitialized => _initialized;

  /// Active session log file path once initialized, or `null` otherwise.
  String? get sessionFilePath => _sessionFile?.path;

  /// Active session metadata snapshot once initialized, or `null` otherwise.
  SessionLogMetadata? get currentMetadata => _meta;

  /// Builds a UTC timestamp slug such as `20261224_103045`.
  static String buildTimestampSlug(DateTime timestamp) {
    final utc = timestamp.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${utc.year.toString().padLeft(4, '0')}'
        '${two(utc.month)}'
        '${two(utc.day)}_'
        '${two(utc.hour)}'
        '${two(utc.minute)}'
        '${two(utc.second)}';
  }

  /// Updates whether automatic session log persistence and export are enabled.
  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (!enabled) {
      _flushTimer?.cancel();
      _flushTimer = null;
      _pendingBuffer.clear();
    }
  }

  /// Initializes the session log file, replays early startup entries captured
  /// before initialization, and attaches a listener to the logger.
  Future<void> initialize({String appVersion = 'unknown'}) async {
    if (_initialized || _disposed) {
      return;
    }
    try {
      final baseDir = await _directoryProvider();
      final sessionDir = Directory(
        PathUtils.join(baseDir.path, AppConstants.sessionLogsSubdir),
      );
      await sessionDir.create(recursive: true);

      final nowUtc = _clock().toUtc();
      final baseSlug = buildTimestampSlug(nowUtc);
      var candidateSlug = baseSlug;
      var suffix = 1;
      while (await File(
        PathUtils.join(sessionDir.path, '$_filePrefix$candidateSlug.log'),
      ).exists()) {
        candidateSlug = '${baseSlug}_$suffix';
        suffix++;
      }

      final fileName = '$_filePrefix$candidateSlug.log';
      final sessionFile = File(PathUtils.join(sessionDir.path, fileName));
      final metaFile = File(
        PathUtils.join(
          sessionDir.path,
          '${PathUtils.withoutExtension(fileName)}.meta',
        ),
      );
      final startedAt = nowUtc.toIso8601String();
      final meta = SessionLogMetadata(
        sessionId: candidateSlug,
        fileName: fileName,
        startedAt: startedAt,
      );

      final header = StringBuffer()
        ..writeln('Orbitune Session Log')
        ..writeln('SessionId: $candidateSlug')
        ..writeln('StartedAt: $startedAt')
        ..writeln('AppVersion: $appVersion')
        ..writeln('Platform: ${Platform.operatingSystem}')
        ..writeln('OS: ${Platform.operatingSystemVersion}')
        ..writeln('LogSchemaVersion: $_logSchemaVersion')
        ..writeln('---');

      final headerText = header.toString();
      await sessionFile.writeAsString(headerText, flush: true);
      _bytesWritten = utf8.encode(headerText).length;
      _sessionDir = sessionDir;
      _sessionFile = sessionFile;
      _metaFile = metaFile;
      _meta = meta;
      await _writeMeta(metaFile, meta);

      _initialized = true;
      if (_enabled) {
        for (final entry in _logger.entries) {
          _pendingBuffer.write(AppLogger.formatEntry(entry));
        }
        if (_pendingBuffer.isNotEmpty) {
          await flush();
        }
      }
      if (!_listening && !_disposed) {
        _logger.addListener(_onLogEntry);
        _listening = true;
      }
    } catch (_) {
      // Leave uninitialized safely when storage or path_provider is unavailable.
      _initialized = false;
    }
  }

  /// Flushes all buffered Dart log entries to the active session log file.
  Future<void> flush() {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (!_initialized || _sessionFile == null) {
      return Future<void>.value();
    }
    return _enqueueWrite(_drainBufferToDisk);
  }

  /// Exports the active session log file (plus drained native Kotlin logs) to
  /// `Download/Orbitune/`, updating the same URI in place on repeated calls.
  Future<void> exportCurrentSession({
    bool markFinalized = false,
    bool force = false,
  }) async {
    if (!_enabled || !_initialized || _disposed) {
      return;
    }
    final activeExport = _exportInFlight;
    if (activeExport != null) {
      await activeExport;
      if (!markFinalized || (_meta?.finalized ?? false)) {
        return;
      }
    }

    final future = _performExportCurrentSession(
      markFinalized: markFinalized,
      force: force,
    );
    _exportInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_exportInFlight, future)) {
        _exportInFlight = null;
      }
    }
  }

  /// Immediately flushes and exports the current session on uncaught errors,
  /// throttled by [fatalExportCooldown] to avoid spamming MediaStore in loops.
  Future<void> exportOnFatalError() async {
    if (!_enabled || !_initialized || _disposed) {
      return;
    }
    await flush();
    final now = _clock().toUtc();
    final last = _lastFatalExportAt;
    if (last != null && now.difference(last) < fatalExportCooldown) {
      return;
    }
    _lastFatalExportAt = now;
    await exportCurrentSession(force: true);
  }

  /// Exports any prior session logs whose sidecar metadata shows they were not
  /// yet mirrored to Downloads (for example after a crash or force-stop).
  Future<void> exportPendingPreviousSessions() async {
    if (!_enabled || !_initialized || _disposed) {
      return;
    }
    final dir = _sessionDir;
    final activeFileName = _meta?.fileName;
    if (dir == null || activeFileName == null) {
      return;
    }

    try {
      final entities = await dir.list().toList();
      final metaFiles =
          entities
              .whereType<File>()
              .where((File file) => PathUtils.extension(file.path) == '.meta')
              .toList()
            ..sort(
              (File a, File b) => PathUtils.basename(
                b.path,
              ).compareTo(PathUtils.basename(a.path)),
            );

      for (final metaFile in metaFiles) {
        SessionLogMetadata? meta;
        try {
          final raw = await metaFile.readAsString();
          meta = SessionLogMetadata.tryFromJson(jsonDecode(raw));
        } catch (_) {
          continue;
        }
        if (meta == null || meta.fileName == activeFileName) {
          continue;
        }
        if (!meta.dirty && meta.exportedUri != null) {
          continue;
        }

        final logFile = File(PathUtils.join(dir.path, meta.fileName));
        if (!await logFile.exists()) {
          continue;
        }

        final content = await logFile.readAsString();
        final result = await _exporter.exportContentToDownloads(
          content: content,
          fileName: meta.fileName,
          existingUri: meta.exportedUri,
          allowFilePickerFallback: false,
          logger: _logger,
        );

        await result.fold<Future<void>>(
          onSuccess: (DebugLogExportResult exported) async {
            final updated = meta!.copyWith(
              exportedUri: exported.uri,
              dirty: false,
              finalized: true,
            );
            await _writeMeta(metaFile, updated);
          },
          onFailure: (_) async {},
        );
      }
      await pruneOldSessions();
    } catch (_) {
      // Recovery export is best-effort and must never fail startup.
    }
  }

  /// Retains only the [maxRetainedSessions] most recent session log files
  /// locally and best-effort deletes older mirrored Downloads entries.
  Future<void> pruneOldSessions() async {
    final dir = _sessionDir;
    if (dir == null || maxRetainedSessions < 1) {
      return;
    }
    try {
      final entities = await dir.list().toList();
      final logFiles =
          entities.whereType<File>().where((File file) {
            final name = PathUtils.basename(file.path);
            return name.startsWith(_filePrefix) &&
                PathUtils.extension(name) == '.log';
          }).toList()..sort(
            (File a, File b) => PathUtils.basename(
              b.path,
            ).compareTo(PathUtils.basename(a.path)),
          );

      final activeFileName = _meta?.fileName;
      for (var i = maxRetainedSessions; i < logFiles.length; i++) {
        final oldLog = logFiles[i];
        final oldName = PathUtils.basename(oldLog.path);
        if (oldName == activeFileName) {
          continue;
        }
        final oldMeta = File(
          PathUtils.join(
            dir.path,
            '${PathUtils.withoutExtension(oldName)}.meta',
          ),
        );
        if (await oldMeta.exists()) {
          try {
            final raw = await oldMeta.readAsString();
            final meta = SessionLogMetadata.tryFromJson(jsonDecode(raw));
            final uri = meta?.exportedUri;
            if (uri != null && uri.isNotEmpty) {
              await _exporter.deleteExportedLog(uri);
            }
          } catch (_) {
            // Proceed deleting local artifacts even if remote delete fails.
          }
          await _safeDelete(oldMeta);
        }
        await _safeDelete(oldLog);
      }
    } catch (_) {
      // Retention cleanup is best-effort.
    }
  }

  /// Detaches the logger listener, cancels pending timers, and triggers a
  /// best-effort final flush to disk.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_listening) {
      _logger.removeListener(_onLogEntry);
      _listening = false;
    }
    if (_initialized && _pendingBuffer.isNotEmpty) {
      unawaited(flush());
    }
  }

  void _onLogEntry(LogEntry entry) {
    if (!_enabled ||
        !_initialized ||
        _disposed ||
        (_meta?.truncated ?? false)) {
      return;
    }
    _pendingBuffer.write(AppLogger.formatEntry(entry));
    final meta = _meta;
    if (meta != null && !meta.dirty) {
      _meta = meta.copyWith(dirty: true);
    }

    if (entry.level == LogLevel.warning || entry.level == LogLevel.error) {
      _flushTimer?.cancel();
      _flushTimer = null;
      unawaited(_enqueueWrite(_drainBufferToDisk));
      return;
    }

    _flushTimer ??= Timer(flushInterval, () {
      _flushTimer = null;
      if (!_disposed && _enabled && _pendingBuffer.isNotEmpty) {
        unawaited(_enqueueWrite(_drainBufferToDisk));
      }
    });
  }

  Future<void> _performExportCurrentSession({
    required bool markFinalized,
    required bool force,
  }) async {
    await flush();

    final nativeLines = await _exporter.drainNativeLogs();
    if (nativeLines.isNotEmpty) {
      final nativeSection = AppLogger.formatNativeLogsSection(
        nativeLines,
        includeHeader: false,
        linePrefix: '[NATIVE] ',
      );
      if (nativeSection.isNotEmpty) {
        await _enqueueWrite(() => _appendTextWithCap(nativeSection));
      }
    }

    final meta = _meta;
    final metaFile = _metaFile;
    final sessionFile = _sessionFile;
    if (meta == null || metaFile == null || sessionFile == null) {
      return;
    }
    if (!force &&
        !meta.dirty &&
        nativeLines.isEmpty &&
        meta.exportedUri != null &&
        (!markFinalized || meta.finalized)) {
      return;
    }

    String content;
    try {
      content = await sessionFile.readAsString();
    } catch (_) {
      return;
    }

    final result = await _exporter.exportContentToDownloads(
      content: content,
      fileName: meta.fileName,
      existingUri: meta.exportedUri,
      allowFilePickerFallback: false,
      logger: _logger,
    );

    await result.fold<Future<void>>(
      onSuccess: (DebugLogExportResult exported) async {
        final hasNewerPending = _pendingBuffer.isNotEmpty;
        final updated = (_meta ?? meta).copyWith(
          exportedUri: exported.uri,
          dirty: hasNewerPending,
          finalized: markFinalized || (_meta?.finalized ?? false),
        );
        _meta = updated;
        await _enqueueWrite(() => _writeMeta(metaFile, updated));
        await pruneOldSessions();
      },
      onFailure: (_) async {
        final updated = (_meta ?? meta).copyWith(dirty: true);
        _meta = updated;
        await _enqueueWrite(() => _writeMeta(metaFile, updated));
      },
    );
  }

  Future<void> _enqueueWrite(Future<void> Function() action) {
    final next = _writeChain.then((_) => action()).catchError((_) {});
    _writeChain = next;
    return next;
  }

  Future<void> _drainBufferToDisk() async {
    if (_pendingBuffer.isEmpty) {
      return;
    }
    final chunk = _pendingBuffer.toString();
    _pendingBuffer.clear();
    await _appendTextWithCap(chunk);
  }

  Future<void> _appendTextWithCap(String text) async {
    final sessionFile = _sessionFile;
    final metaFile = _metaFile;
    final meta = _meta;
    if (sessionFile == null || metaFile == null || meta == null) {
      return;
    }
    if (meta.truncated || text.isEmpty) {
      return;
    }

    final truncationMarker =
        '\n[TRUNCATED: session log reached $maxFileBytes byte cap]\n';
    final markerBytes = utf8.encode(truncationMarker).length;
    final chunkBytes = utf8.encode(text).length;

    if (_bytesWritten + chunkBytes > maxFileBytes) {
      if (_bytesWritten + markerBytes <= maxFileBytes ||
          _bytesWritten < maxFileBytes) {
        await sessionFile.writeAsString(
          truncationMarker,
          mode: FileMode.append,
          flush: true,
        );
        _bytesWritten += markerBytes;
      }
      final updated = (_meta ?? meta).copyWith(truncated: true, dirty: true);
      _meta = updated;
      await _writeMeta(metaFile, updated);
      return;
    }

    await sessionFile.writeAsString(text, mode: FileMode.append, flush: true);
    _bytesWritten += chunkBytes;
    final updated = (_meta ?? meta).copyWith(dirty: true);
    _meta = updated;
    await _writeMeta(metaFile, updated);
  }

  Future<void> _writeMeta(File file, SessionLogMetadata meta) async {
    try {
      await file.writeAsString(jsonEncode(meta.toJson()), flush: true);
    } catch (_) {
      // Sidecar persistence is best-effort.
    }
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Deletion is best-effort during retention pruning.
    }
  }
}

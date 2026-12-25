import 'dart:async';
import 'dart:collection';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart' as logging;
import 'package:orbitune/core/constants/app_constants.dart';

/// Signature for forwarding formatted [AppLogger] lines to a console sink.
typedef DebugLogPrinter = void Function(String line);

/// Signature for observing every structured [LogEntry] recorded by [AppLogger].
typedef LogEntryListener = void Function(LogEntry entry);

/// Severity levels for structured [AppLogger] entries.
enum LogLevel {
  /// Fine-grained diagnostic tracing.
  debug,

  /// Normal lifecycle or domain events.
  info,

  /// Recoverable anomalies or fallbacks.
  warning,

  /// Unhandled exceptions or failed operations.
  error,
}

/// Immutable structured log entry retained in memory for diagnostics.
final class LogEntry {
  /// Creates a structured log entry.
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
    this.error,
    this.stackTrace,
  });

  /// UTC timestamp when the entry was recorded.
  final DateTime timestamp;

  /// Severity level of the entry.
  final LogLevel level;

  /// Subsystem tag such as `Database` or `Settings`.
  final String tag;

  /// Human-readable message describing the event.
  final String message;

  /// Optional error object associated with the entry.
  final Object? error;

  /// Optional stack trace associated with the entry.
  final StackTrace? stackTrace;

  @override
  String toString() =>
      '[${timestamp.toIso8601String()}][${level.name.toUpperCase()}][$tag] $message';
}

/// Centralized structured logger with a bounded ring buffer.
final class AppLogger {
  /// Creates an [AppLogger] storing up to [maxEntries] recent entries.
  ///
  /// When [debugPrinter] is omitted, non-release builds mirror formatted lines
  /// through [debugPrint] so they appear directly in `adb logcat -s flutter`.
  AppLogger({this.maxEntries = AppConstants.maxLogEntries, this._debugPrinter});

  static const Set<String> _redactedQueryKeys = <String>{
    'sig',
    'signature',
    's',
    'lsig',
    'pot',
    'n',
    'ip',
    'key',
  };

  static final RegExp _urlPattern = RegExp(r'https?://[^\s<>"]+');
  static final RegExp _trailingPunctuationPattern = RegExp(r'[.,;)\]]+$');

  /// Maximum number of log entries kept in memory.
  final int maxEntries;

  final DebugLogPrinter? _debugPrinter;
  final ListQueue<LogEntry> _entries = ListQueue<LogEntry>();
  final Set<LogEntryListener> _listeners = <LogEntryListener>{};

  /// Snapshot of recent log entries ordered oldest to newest.
  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);

  /// Registers [listener] to receive every subsequent [LogEntry] recorded.
  void addListener(LogEntryListener listener) {
    _listeners.add(listener);
  }

  /// Unregisters a previously added [listener].
  void removeListener(LogEntryListener listener) {
    _listeners.remove(listener);
  }

  /// Formats [entry] as a URL-redacted single- or multi-line log record.
  static String formatEntry(LogEntry entry) {
    final safeMessage = sanitizeMessageUrls(entry.message);
    final buffer = StringBuffer()
      ..write(
        '[${entry.timestamp.toIso8601String()}]'
        '[${entry.level.name.toUpperCase()}][${entry.tag}] $safeMessage',
      );
    if (entry.error != null) {
      buffer.write(' | error=${sanitizeMessageUrls(entry.error.toString())}');
    }
    buffer.writeln();
    if (entry.stackTrace != null) {
      buffer.writeln(entry.stackTrace);
    }
    return buffer.toString();
  }

  /// Formats drained native Kotlin log lines as a redacted report section.
  ///
  /// Set [includeHeader] to `false` and supply [linePrefix] (for example
  /// `'[NATIVE] '`) when appending incremental native batches into a session
  /// log without repeating section dividers.
  static String formatNativeLogsSection(
    List<String> lines, {
    bool includeHeader = true,
    String linePrefix = '',
  }) {
    if (lines.isEmpty) {
      return '';
    }
    final buffer = StringBuffer();
    if (includeHeader) {
      buffer.writeln('--- Native Logs ---');
    }
    for (final line in lines) {
      buffer
        ..write(linePrefix)
        ..writeln(sanitizeMessageUrls(line));
    }
    return buffer.toString();
  }

  /// Returns [uri] with sensitive signed query parameters removed.
  ///
  /// Keeps diagnostic parameters such as `itag`, `mime`, `clen`, `expire`,
  /// `c`, `ump`, and `sabr` intact while dropping `sig`, `signature`, `s`,
  /// `lsig`, `pot`, `n`, `ip`, and `key` (case-insensitive).
  static String sanitizeUrlForLog(Uri uri) {
    if (uri.queryParametersAll.isEmpty) {
      return uri.toString();
    }
    final filtered = <String, List<String>>{};
    for (final entry in uri.queryParametersAll.entries) {
      if (_redactedQueryKeys.contains(entry.key.toLowerCase())) {
        continue;
      }
      filtered[entry.key] = entry.value;
    }

    if (filtered.isEmpty) {
      return uri
          .replace(queryParameters: const <String, String>{})
          .toString()
          .replaceFirst(RegExp(r'\?$'), '');
    }

    final queryBuffer = StringBuffer();
    var first = true;
    for (final entry in filtered.entries) {
      final encodedKey = Uri.encodeQueryComponent(entry.key);
      for (final value in entry.value) {
        if (!first) {
          queryBuffer.write('&');
        }
        first = false;
        queryBuffer
          ..write(encodedKey)
          ..write('=')
          ..write(Uri.encodeQueryComponent(value));
      }
    }
    return uri.replace(query: queryBuffer.toString()).toString();
  }

  /// Redacts sensitive query parameters on every HTTP(S) URL inside [message].
  static String sanitizeMessageUrls(String message) {
    if (!message.contains('http://') && !message.contains('https://')) {
      return message;
    }
    return message.replaceAllMapped(_urlPattern, (Match match) {
      final raw = match.group(0);
      if (raw == null) return '';
      final suffixMatch = _trailingPunctuationPattern.firstMatch(raw);
      final suffix = suffixMatch?.group(0) ?? '';
      final candidate = suffix.isEmpty
          ? raw
          : raw.substring(0, raw.length - suffix.length);
      final uri = Uri.tryParse(candidate);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        return raw;
      }
      return '${sanitizeUrlForLog(uri)}$suffix';
    });
  }

  /// Records a debug-level message.
  void debug(String tag, String message) {
    _record(LogLevel.debug, tag, message);
  }

  /// Records an informational message.
  void info(String tag, String message) {
    _record(LogLevel.info, tag, message);
  }

  /// Records a warning message and optional [error].
  void warning(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _record(
      LogLevel.warning,
      tag,
      message,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Records an error message along with [error] and [stackTrace].
  void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _record(LogLevel.error, tag, message, error: error, stackTrace: stackTrace);
  }

  /// Formats all buffered entries as a redacted plain-text diagnostic report.
  String exportText({
    String? header,
    List<String> nativeLogs = const <String>[],
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    final buffer = StringBuffer()
      ..writeln('Orbitune Debug Log')
      ..writeln('Exported: $now')
      ..writeln('Entries: ${_entries.length}/$maxEntries');
    if (header != null && header.trim().isNotEmpty) {
      buffer.writeln(header.trim());
    }
    buffer.writeln('---');
    for (final entry in _entries) {
      buffer.write(formatEntry(entry));
    }
    final nativeSection = formatNativeLogsSection(nativeLogs);
    if (nativeSection.isNotEmpty) {
      buffer.write(nativeSection);
    }
    return buffer.toString();
  }

  /// Clears all buffered in-memory log entries.
  void clear() {
    _entries.clear();
  }

  void _record(
    LogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final entry = LogEntry(
      timestamp: DateTime.now().toUtc(),
      level: level,
      tag: tag,
      message: message,
      error: error,
      stackTrace: stackTrace,
    );

    if (_entries.length >= maxEntries && maxEntries > 0) {
      _entries.removeFirst();
    }
    if (maxEntries > 0) {
      _entries.addLast(entry);
    }

    final safeMessage = sanitizeMessageUrls(message);
    final safeErrorText = error == null
        ? null
        : sanitizeMessageUrls(error.toString());

    developer.log(
      safeMessage,
      name: 'Orbitune.$tag',
      time: entry.timestamp,
      level: switch (level) {
        LogLevel.debug => 500,
        LogLevel.info => 800,
        LogLevel.warning => 900,
        LogLevel.error => 1000,
      },
      error: error,
      stackTrace: stackTrace,
    );

    final consoleLine = StringBuffer()
      ..write('[Orbitune][${level.name.toUpperCase()}][$tag] $safeMessage');
    if (safeErrorText != null) {
      consoleLine.write(' | error=$safeErrorText');
    }

    final customPrinter = _debugPrinter;
    if (customPrinter != null) {
      customPrinter(consoleLine.toString());
    } else if (!kReleaseMode) {
      debugPrint(consoleLine.toString(), wrapWidth: 1024);
    }

    if (_listeners.isNotEmpty) {
      for (final listener in List<LogEntryListener>.of(_listeners)) {
        try {
          listener(entry);
        } catch (_) {
          // Keep logging non-fatal even if an observer fails.
        }
      }
    }
  }
}

/// Forwards `package:logging` root records into [appLogger] with URL redaction.
///
/// Defaults [level] to `Level.FINE` in debug/profile builds and `Level.WARNING`
/// in release builds. Returns the subscription so tests can cancel cleanly.
StreamSubscription<logging.LogRecord> attachPackageLogging(
  AppLogger appLogger, {
  logging.Level? level,
}) {
  logging.Logger.root.level =
      level ?? (kReleaseMode ? logging.Level.WARNING : logging.Level.FINE);
  return logging.Logger.root.onRecord.listen((logging.LogRecord record) {
    final tag = record.loggerName.isEmpty ? 'DartLogging' : record.loggerName;
    final message = AppLogger.sanitizeMessageUrls(record.message);
    if (record.level >= logging.Level.SEVERE) {
      appLogger.error(
        tag,
        message,
        error: record.error,
        stackTrace: record.stackTrace,
      );
    } else if (record.level >= logging.Level.WARNING) {
      appLogger.warning(
        tag,
        message,
        error: record.error,
        stackTrace: record.stackTrace,
      );
    } else if (record.level >= logging.Level.INFO) {
      appLogger.info(tag, message);
    } else {
      appLogger.debug(tag, message);
    }
  });
}

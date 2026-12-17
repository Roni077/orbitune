import 'dart:collection';
import 'dart:developer' as developer;

import 'package:orbitune/core/constants/app_constants.dart';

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
  AppLogger({this.maxEntries = AppConstants.maxLogEntries});

  /// Maximum number of log entries kept in memory.
  final int maxEntries;

  final ListQueue<LogEntry> _entries = ListQueue<LogEntry>();

  /// Snapshot of recent log entries ordered oldest to newest.
  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);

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

    developer.log(
      message,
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
  }
}

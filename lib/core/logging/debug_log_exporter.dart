import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata returned after exporting buffered debug logs.
final class DebugLogExportResult {
  /// Creates a [DebugLogExportResult].
  const DebugLogExportResult({
    required this.displayPath,
    required this.bytesWritten,
    this.uri,
  });

  /// Human-readable location shown to the user (e.g. `Download/Orbitune/...`).
  final String displayPath;

  /// Number of UTF-8 bytes written.
  final int bytesWritten;

  /// Optional platform URI (`content://` or `file://`) referencing the file.
  final String? uri;
}

/// Callback saving bytes when the native Android Downloads channel is absent.
typedef LogFilePickerSaver =
    Future<Uri?> Function({
      required String fileName,
      required Uint8List bytes,
      required String mimeType,
    });

/// Exports redacted [AppLogger] diagnostics to Android `Download/Orbitune/`,
/// falling back cleanly on desktop or test hosts, and maintains a rolling
/// snapshot file inside the app temp directory.
final class DebugLogExporter {
  /// Creates a [DebugLogExporter].
  DebugLogExporter({
    this._channel = const MethodChannel(AppConstants.debugLogChannelName),
    Future<Directory> Function()? snapshotDirectoryProvider,
    LogFilePickerSaver? filePickerSaver,
    DateTime Function()? clock,
  }) : _snapshotDirectoryProvider =
           snapshotDirectoryProvider ?? getTemporaryDirectory,
       _filePickerSaver = filePickerSaver ?? _defaultFilePickerSave,
       _clock = clock ?? DateTime.now;

  final MethodChannel _channel;
  final Future<Directory> Function() _snapshotDirectoryProvider;
  final LogFilePickerSaver _filePickerSaver;
  final DateTime Function() _clock;

  static Future<Uri?> _defaultFilePickerSave({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) =>
      FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType);

  /// Builds a UTC timestamped log filename such as
  /// `orbitune_debug_20261221_063045.log`.
  static String buildTimestampedFileName(DateTime timestamp) {
    final utc = timestamp.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'orbitune_debug_'
        '${utc.year.toString().padLeft(4, '0')}'
        '${two(utc.month)}'
        '${two(utc.day)}_'
        '${two(utc.hour)}'
        '${two(utc.minute)}'
        '${two(utc.second)}.log';
  }

  /// Exports [logger]'s redacted buffer into `Download/Orbitune/`.
  ///
  /// Uses the native `MediaStore.Downloads` channel on Android, falls back to
  /// `FilePicker.saveFile` on non-Android/desktop hosts, and returns a typed
  /// [Result] without swallowing platform failures.
  Future<Result<DebugLogExportResult>> exportToDownloads(
    AppLogger logger, {
    String? fileName,
    String? header,
    String? existingUri,
    List<String> nativeLogs = const <String>[],
  }) {
    final effectiveName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : buildTimestampedFileName(_clock());
    final text = logger.exportText(header: header, nativeLogs: nativeLogs);
    return exportContentToDownloads(
      content: text,
      fileName: effectiveName,
      existingUri: existingUri,
      logger: logger,
    );
  }

  /// Exports pre-formatted [content] into `Download/Orbitune/` as [fileName].
  ///
  /// When [existingUri] is provided on Android, the native channel updates that
  /// existing file in place instead of creating a duplicate entry. Set
  /// [allowFilePickerFallback] to `false` for background/automatic exports so
  /// missing native channels never open a modal save dialog.
  Future<Result<DebugLogExportResult>> exportContentToDownloads({
    required String content,
    required String fileName,
    String? existingUri,
    bool allowFilePickerFallback = true,
    AppLogger? logger,
  }) async {
    final effectiveName = fileName.trim().isNotEmpty
        ? fileName.trim()
        : buildTimestampedFileName(_clock());
    final bytes = Uint8List.fromList(utf8.encode(content));
    final trimmedUri = existingUri?.trim();

    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'saveToDownloads',
        <String, Object?>{
          'fileName': effectiveName,
          'content': content,
          if (trimmedUri != null && trimmedUri.isNotEmpty)
            'existingUri': trimmedUri,
        },
      );
      if (raw == null) {
        return const Result<DebugLogExportResult>.failure(
          UnexpectedFailure('Downloads export channel returned no result.'),
        );
      }
      final displayPath = (raw['displayPath'] as String?)?.trim();
      final uri = (raw['uri'] as String?)?.trim();
      final bytesWritten =
          (raw['bytesWritten'] as num?)?.toInt() ?? bytes.length;
      if (displayPath == null || displayPath.isEmpty) {
        return const Result<DebugLogExportResult>.failure(
          UnexpectedFailure('Downloads export returned an empty file path.'),
        );
      }
      return Result<DebugLogExportResult>.success(
        DebugLogExportResult(
          displayPath: displayPath,
          bytesWritten: bytesWritten,
          uri: (uri != null && uri.isNotEmpty) ? uri : null,
        ),
      );
    } on MissingPluginException {
      if (!allowFilePickerFallback) {
        return const Result<DebugLogExportResult>.failure(
          UnexpectedFailure('Native Downloads export channel unavailable.'),
        );
      }
      return _exportViaFallback(
        logger: logger,
        fileName: effectiveName,
        content: content,
        bytes: bytes,
      );
    } on PlatformException catch (error, stackTrace) {
      logger?.warning(
        'DebugLogExporter',
        'Native Downloads export failed: ${error.code} ${error.message}',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<DebugLogExportResult>.failure(
        UnexpectedFailure(
          error.message ?? 'Failed to save debug logs to Downloads.',
          cause: error,
        ),
      );
    } catch (error, stackTrace) {
      logger?.warning(
        'DebugLogExporter',
        'Unexpected Downloads export failure: $error',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<DebugLogExportResult>.failure(
        UnexpectedFailure(
          'Failed to save debug logs to Downloads.',
          cause: error,
        ),
      );
    }
  }

  /// Drains buffered native Kotlin diagnostic lines, returning an empty list
  /// when the native channel is unavailable on desktop or test hosts.
  Future<List<String>> drainNativeLogs() async {
    try {
      final raw = await _channel.invokeListMethod<String>('drainNativeLogs');
      if (raw == null || raw.isEmpty) {
        return const <String>[];
      }
      return List<String>.unmodifiable(raw);
    } on MissingPluginException {
      return const <String>[];
    } on PlatformException {
      return const <String>[];
    } catch (_) {
      return const <String>[];
    }
  }

  /// Best-effort deletion of a previously exported Downloads log by [uri].
  ///
  /// Returns `false` safely if the channel is unavailable or deletion fails.
  Future<bool> deleteExportedLog(String uri) async {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    try {
      final deleted = await _channel.invokeMethod<bool>(
        'deleteExportedLog',
        <String, Object?>{'uri': trimmed},
      );
      return deleted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Writes [logger]'s redacted buffer to `orbitune_debug_latest.log` inside
  /// the snapshot directory and returns the saved file path.
  Future<Result<String>> writeLatestSnapshot(
    AppLogger logger, {
    String? header,
  }) async {
    try {
      final dir = await _snapshotDirectoryProvider();
      await dir.create(recursive: true);
      final targetPath = PathUtils.join(
        dir.path,
        AppConstants.debugLogLatestFileName,
      );
      final file = File(targetPath);
      final text = logger.exportText(header: header);
      await file.writeAsString(text, flush: true);
      return Result<String>.success(targetPath);
    } catch (error, stackTrace) {
      logger.warning(
        'DebugLogExporter',
        'Failed to write latest debug log snapshot: $error',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<String>.failure(
        UnexpectedFailure('Failed to write debug log snapshot.', cause: error),
      );
    }
  }

  Future<Result<DebugLogExportResult>> _exportViaFallback({
    required String fileName,
    required String content,
    required Uint8List bytes,
    AppLogger? logger,
  }) async {
    try {
      final savedUri = await _filePickerSaver(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/plain',
      );
      if (savedUri == null) {
        return const Result<DebugLogExportResult>.failure(
          ValidationFailure('Debug log export was cancelled.'),
        );
      }
      return Result<DebugLogExportResult>.success(
        DebugLogExportResult(
          displayPath: savedUri.toString(),
          bytesWritten: bytes.length,
          uri: savedUri.toString(),
        ),
      );
    } on MissingPluginException {
      // Headless or unsupported host: fall back to rolling local snapshot.
      final snap = await _writeRawSnapshot(content, logger: logger);
      return snap.fold(
        onSuccess: (String path) => Result<DebugLogExportResult>.success(
          DebugLogExportResult(
            displayPath: path,
            bytesWritten: bytes.length,
            uri: PathUtils.toUri(path).toString(),
          ),
        ),
        onFailure: Result<DebugLogExportResult>.failure,
      );
    } on UnsupportedError {
      final snap = await _writeRawSnapshot(content, logger: logger);
      return snap.fold(
        onSuccess: (String path) => Result<DebugLogExportResult>.success(
          DebugLogExportResult(
            displayPath: path,
            bytesWritten: bytes.length,
            uri: PathUtils.toUri(path).toString(),
          ),
        ),
        onFailure: Result<DebugLogExportResult>.failure,
      );
    } catch (error, stackTrace) {
      logger?.warning(
        'DebugLogExporter',
        'Fallback log export failed: $error',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<DebugLogExportResult>.failure(
        UnexpectedFailure('Failed to export debug logs.', cause: error),
      );
    }
  }

  Future<Result<String>> _writeRawSnapshot(
    String content, {
    AppLogger? logger,
  }) async {
    try {
      final dir = await _snapshotDirectoryProvider();
      await dir.create(recursive: true);
      final targetPath = PathUtils.join(
        dir.path,
        AppConstants.debugLogLatestFileName,
      );
      await File(targetPath).writeAsString(content, flush: true);
      return Result<String>.success(targetPath);
    } catch (error, stackTrace) {
      logger?.warning(
        'DebugLogExporter',
        'Failed to write latest debug log snapshot: $error',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<String>.failure(
        UnexpectedFailure('Failed to write debug log snapshot.', cause: error),
      );
    }
  }
}

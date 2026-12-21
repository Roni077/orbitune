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
  }) async {
    final effectiveName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : buildTimestampedFileName(_clock());
    final text = logger.exportText(header: header);
    final bytes = Uint8List.fromList(utf8.encode(text));

    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'saveToDownloads',
        <String, Object?>{'fileName': effectiveName, 'content': text},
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
      return _exportViaFallback(
        logger,
        fileName: effectiveName,
        bytes: bytes,
        header: header,
      );
    } on PlatformException catch (error, stackTrace) {
      logger.warning(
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
      logger.warning(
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

  Future<Result<DebugLogExportResult>> _exportViaFallback(
    AppLogger logger, {
    required String fileName,
    required Uint8List bytes,
    String? header,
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
      final snap = await writeLatestSnapshot(logger, header: header);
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
      final snap = await writeLatestSnapshot(logger, header: header);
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
      logger.warning(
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
}

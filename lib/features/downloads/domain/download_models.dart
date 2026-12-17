import 'package:freezed_annotation/freezed_annotation.dart';

part 'download_models.freezed.dart';
part 'download_models.g.dart';

/// Lifecycle states for an authorized audio download task.
enum DownloadStatus {
  /// Waiting in the concurrent download queue.
  queued,

  /// Actively streaming bytes to disk.
  downloading,

  /// Paused with partial bytes retained on disk for HTTP `Range` resume.
  paused,

  /// Finished and verified on disk.
  completed,

  /// Terminated due to network, policy, or I/O error.
  failed,

  /// Canceled by the user and cleaned up.
  canceled,
}

/// Immutable state record persisted in SQLite `downloads` and emitted to UI.
@freezed
sealed class DownloadTaskRecord with _$DownloadTaskRecord {
  const DownloadTaskRecord._();

  /// Creates a [DownloadTaskRecord].
  const factory DownloadTaskRecord({
    required String id,
    required String trackId,
    required String title,
    required String artist,
    String? album,
    String? artworkUrl,
    required String sourceUrl,
    required String localPath,
    required DownloadStatus status,
    @Default(0) int bytesReceived,
    @Default(0) int totalBytes,
    String? sha256,
    String? errorMessage,
    required int createdAtMs,
    required int updatedAtMs,
  }) = _DownloadTaskRecord;

  /// Deserializes a [DownloadTaskRecord] from JSON.
  factory DownloadTaskRecord.fromJson(Map<String, Object?> json) =>
      _$DownloadTaskRecordFromJson(json);

  /// Fractional progress (`0.0..1.0`), or `null` when total bytes are unknown.
  double? get progress => totalBytes > 0
      ? (bytesReceived / totalBytes).clamp(0.0, 1.0)
      : (status == DownloadStatus.completed ? 1.0 : null);
}

/// Summary of disk storage consumed by completed Orbitune downloads.
final class DownloadStorageStats {
  /// Creates a [DownloadStorageStats].
  const DownloadStorageStats({
    required this.totalBytes,
    required this.fileCount,
    required this.directoryPath,
  });

  /// Total bytes consumed on disk by completed downloads.
  final int totalBytes;

  /// Number of completed downloaded audio files.
  final int fileCount;

  /// Active download target directory.
  final String directoryPath;
}

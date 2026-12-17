import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:sqflite/sqflite.dart';

/// Authorized-only concurrent download manager supporting HTTP `Range`
/// pause/resume, cancel cleanup, SHA-256/URL/size duplicate detection, custom
/// directory placement via `package:path`, and strict YouTube ToS blocking.
final class DownloadManager {
  /// Creates a [DownloadManager].
  DownloadManager({
    required this._databaseHelper,
    required this._connectivityService,
    required this._logger,
    Dio? dio,
    Future<Directory> Function()? defaultDirectoryProvider,
    Future<Directory> Function()? cacheDirectoryProvider,
    this._customDirectoryReader,
    this._wifiOnlyReader,
    this.maxConcurrentDownloads = 2,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: AppConstants.streamConnectTimeout,
               receiveTimeout: const Duration(minutes: 5),
             ),
           ),
       _defaultDirectoryProvider =
           defaultDirectoryProvider ?? getApplicationDocumentsDirectory,
       _cacheDirectoryProvider =
           cacheDirectoryProvider ?? getTemporaryDirectory;

  final DatabaseHelper _databaseHelper;
  final NetworkConnectivityService _connectivityService;
  final AppLogger _logger;
  final Dio _dio;
  final Future<Directory> Function() _defaultDirectoryProvider;
  final Future<Directory> Function() _cacheDirectoryProvider;
  final String? Function()? _customDirectoryReader;
  final bool Function()? _wifiOnlyReader;

  /// Maximum simultaneous active downloads.
  final int maxConcurrentDownloads;

  final BehaviorSubject<List<DownloadTaskRecord>> _tasksSubject =
      BehaviorSubject<List<DownloadTaskRecord>>.seeded(
        const <DownloadTaskRecord>[],
      );

  final Map<String, CancelToken> _cancelTokens = <String, CancelToken>{};
  final Map<String, Future<void>> _inFlight = <String, Future<void>>{};
  final Map<String, Track> _pendingTrackMetadata = <String, Track>{};
  bool _initialized = false;
  bool _disposed = false;

  /// Reactive stream of all queued, active, paused, and historical downloads.
  ValueStream<List<DownloadTaskRecord>> get tasksStream => _tasksSubject.stream;

  /// Latest snapshot of downloads.
  List<DownloadTaskRecord> get currentTasks => _tasksSubject.value;

  /// Loads persisted download rows from SQLite into [tasksStream].
  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    await _reloadFromDb();
    // Reset any tasks interrupted mid-flight by app termination to paused.
    final staleActive = currentTasks.where(
      (DownloadTaskRecord t) => t.status == DownloadStatus.downloading,
    );
    if (staleActive.isNotEmpty) {
      final db = await _databaseHelper.database;
      for (final task in staleActive) {
        await db.update(
          'downloads',
          <String, Object?>{
            'status': DownloadStatus.paused.name,
            'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: <Object?>[task.id],
        );
      }
      await _reloadFromDb();
    }
  }

  /// Validates that [track] is legally eligible for Orbitune download
  /// (`FEAT-13-01`).
  static Result<Uri> validateDownloadAuthorization(Track track) {
    if (track.sourceType == TrackSourceType.youtubeMusic ||
        !track.canDownload) {
      return const Result.failure(
        UnauthorizedDownloadFailure(
          'Streaming-only YouTube Music tracks cannot be downloaded per source policy.',
        ),
      );
    }

    final rawUrl = track.streamUri?.trim();
    if (rawUrl == null || rawUrl.isEmpty) {
      return const Result.failure(
        ValidationFailure('Track does not have a downloadable audio URL.'),
      );
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null ||
        !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
      return const Result.failure(
        ValidationFailure('Only HTTP and HTTPS audio URLs can be downloaded.'),
      );
    }

    if (AppConstants.youtubeHosts.contains(uri.host.toLowerCase())) {
      return const Result.failure(
        UnauthorizedDownloadFailure(
          'YouTube URLs are streaming-only and cannot be downloaded.',
        ),
      );
    }

    return Result.success(uri);
  }

  /// Resolves the active target downloads folder using `package:path`.
  Future<String> resolveDownloadDirectory() async {
    final custom = _customDirectoryReader?.call();
    if (custom != null && custom.trim().isNotEmpty) {
      final canonical = PathUtils.canonicalize(custom.trim());
      await Directory(canonical).create(recursive: true);
      return canonical;
    }
    final baseDir = await _defaultDirectoryProvider();
    final target = PathUtils.join(
      baseDir.path,
      AppConstants.defaultDownloadsSubdir,
    );
    await Directory(target).create(recursive: true);
    return PathUtils.canonicalize(target);
  }

  /// Enqueues an authorized [track] after enforcing ToS and duplicate checks.
  Future<Result<DownloadTaskRecord>> enqueueTrack(Track track) async {
    await initialize();

    final authRes = validateDownloadAuthorization(track);
    if (authRes case FailureResult<Uri>(:final failure)) {
      return Result.failure(failure);
    }
    final sourceUrl = authRes.valueOrNull.toString();

    try {
      final db = await _databaseHelper.database;
      // Duplicate URL check (`FEAT-13-10`).
      final existing = await db.query(
        'downloads',
        where: 'source_url = ?',
        whereArgs: <Object?>[sourceUrl],
        orderBy: 'created_at_ms DESC',
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final existingStatus = existing.first['status'] as String?;
        final existingPath = existing.first['local_path'] as String?;
        if (existingStatus == DownloadStatus.completed.name &&
            existingPath != null &&
            File(existingPath).existsSync()) {
          return const Result.failure(
            ValidationFailure('This audio file is already downloaded.'),
          );
        }
        if (existingStatus == DownloadStatus.queued.name ||
            existingStatus == DownloadStatus.downloading.name) {
          return const Result.failure(
            ValidationFailure('This download is already in the queue.'),
          );
        }
      }

      final targetDir = await resolveDownloadDirectory();
      final ext = _resolveAudioExtension(sourceUrl, track.codec);
      final safeBase = _sanitizeFileName(
        track.title.isEmpty ? track.id : track.title,
      );
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final downloadId = 'dl_${nowMs}_${sourceUrl.hashCode.abs()}';
      final finalPath = PathUtils.join(
        targetDir,
        '${safeBase}_${sourceUrl.hashCode.abs()}$ext',
      );

      final trackToPersist = track.copyWith(
        createdAtMs: track.createdAtMs > 0 ? track.createdAtMs : nowMs,
        updatedAtMs: nowMs,
      );
      _pendingTrackMetadata[downloadId] = trackToPersist;

      await _databaseHelper.upsertTrack(
        trackToPersist.toSqliteRow(nowMs: nowMs),
      );

      final record = DownloadTaskRecord(
        id: downloadId,
        trackId: trackToPersist.id,
        title: trackToPersist.title,
        artist: trackToPersist.artist,
        album: trackToPersist.album,
        artworkUrl: trackToPersist.artworkUrl,
        sourceUrl: sourceUrl,
        localPath: finalPath,
        status: DownloadStatus.queued,
        createdAtMs: nowMs,
        updatedAtMs: nowMs,
      );

      await db.insert('downloads', <String, Object?>{
        'id': record.id,
        'track_id': record.trackId,
        'source_url': record.sourceUrl,
        'local_path': record.localPath,
        'status': record.status.name,
        'bytes_received': 0,
        'total_bytes': 0,
        'created_at_ms': nowMs,
        'updated_at_ms': nowMs,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await _reloadFromDb();
      unawaited(_pumpQueue());
      return Result.success(record);
    } catch (error, stack) {
      _logger.error(
        'Downloads',
        'Failed to enqueue download',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not enqueue download.', cause: error),
      );
    }
  }

  /// Convenience helper validating and enqueueing an authorized direct URL
  /// entered by the user.
  Future<Result<DownloadTaskRecord>> enqueueAuthorizedUrl({
    required String url,
    required String title,
    String artist = 'Unknown Artist',
  }) async {
    final trimmedUrl = url.trim();
    final uri = Uri.tryParse(trimmedUrl);
    if (uri != null &&
        AppConstants.youtubeHosts.contains(uri.host.toLowerCase())) {
      return const Result.failure(
        UnauthorizedDownloadFailure(
          'YouTube URLs are streaming-only and cannot be downloaded.',
        ),
      );
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cleanTitle = title.trim().isEmpty
        ? (uri != null && uri.pathSegments.isNotEmpty
              ? PathUtils.withoutExtension(uri.pathSegments.last)
              : 'Authorized Audio')
        : title.trim();
    final track = Track(
      id: 'dl_track_${trimmedUrl.hashCode.abs()}',
      sourceType: TrackSourceType.directUrl,
      title: cleanTitle,
      artist: artist.trim().isEmpty ? 'Unknown Artist' : artist.trim(),
      streamUri: trimmedUrl,
      codec: StreamingFormatDetector.detectFromPath(trimmedUrl),
      isDownloadable: true,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    return enqueueTrack(track);
  }

  /// Pauses an active or queued download while keeping partial bytes on disk.
  Future<Result<void>> pauseDownload(String downloadId) async {
    _cancelTokens[downloadId]?.cancel('paused');
    _cancelTokens.remove(downloadId);
    final running = _inFlight[downloadId];
    if (running != null) {
      try {
        await running;
      } catch (_) {}
    }
    try {
      final db = await _databaseHelper.database;
      await db.update(
        'downloads',
        <String, Object?>{
          'status': DownloadStatus.paused.name,
          'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[downloadId],
      );
      await _reloadFromDb();
      unawaited(_pumpQueue());
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        DatabaseFailure('Could not pause download.', cause: error),
      );
    }
  }

  /// Resumes a paused or failed download from its partial byte offset via
  /// HTTP `Range`.
  Future<Result<void>> resumeDownload(String downloadId) async {
    try {
      final db = await _databaseHelper.database;
      await db.update(
        'downloads',
        <String, Object?>{
          'status': DownloadStatus.queued.name,
          'error_message': null,
          'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[downloadId],
      );
      await _reloadFromDb();
      unawaited(_pumpQueue());
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        DatabaseFailure('Could not resume download.', cause: error),
      );
    }
  }

  /// Cancels a download, deletes any partial temp file, and updates history.
  Future<Result<void>> cancelDownload(String downloadId) async {
    _cancelTokens[downloadId]?.cancel('canceled');
    _cancelTokens.remove(downloadId);
    final running = _inFlight[downloadId];
    if (running != null) {
      try {
        await running;
      } catch (_) {}
    }
    try {
      final task = currentTasks
          .where((DownloadTaskRecord t) => t.id == downloadId)
          .firstOrNull;
      if (task != null) {
        final partFile = File(_partPathFor(task.localPath));
        if (await partFile.exists()) {
          await partFile.delete();
        }
      }
      final db = await _databaseHelper.database;
      await db.update(
        'downloads',
        <String, Object?>{
          'status': DownloadStatus.canceled.name,
          'bytes_received': 0,
          'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[downloadId],
      );
      await _reloadFromDb();
      unawaited(_pumpQueue());
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        DatabaseFailure('Could not cancel download.', cause: error),
      );
    }
  }

  /// Deletes a download record and optionally removes the file from disk.
  Future<Result<void>> deleteDownload(
    String downloadId, {
    bool deleteFile = true,
  }) async {
    _cancelTokens[downloadId]?.cancel('deleted');
    _cancelTokens.remove(downloadId);
    try {
      final task = currentTasks
          .where((DownloadTaskRecord t) => t.id == downloadId)
          .firstOrNull;
      if (deleteFile && task != null) {
        final finalFile = File(task.localPath);
        if (await finalFile.exists()) {
          await finalFile.delete();
        }
        final partFile = File(_partPathFor(task.localPath));
        if (await partFile.exists()) {
          await partFile.delete();
        }
      }
      final db = await _databaseHelper.database;
      await db.delete(
        'downloads',
        where: 'id = ?',
        whereArgs: <Object?>[downloadId],
      );
      await _reloadFromDb();
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        DatabaseFailure('Could not remove download.', cause: error),
      );
    }
  }

  /// Computes storage usage across completed downloads (`FEAT-13-09`).
  Future<DownloadStorageStats> getStorageStats() async {
    await initialize();
    final dirPath = await resolveDownloadDirectory();
    var totalBytes = 0;
    var count = 0;
    for (final task in currentTasks) {
      if (task.status != DownloadStatus.completed) continue;
      final file = File(task.localPath);
      if (await file.exists()) {
        totalBytes += await file.length();
        count++;
      } else if (task.totalBytes > 0) {
        totalBytes += task.totalBytes;
        count++;
      }
    }
    return DownloadStorageStats(
      totalBytes: totalBytes,
      fileCount: count,
      directoryPath: dirPath,
    );
  }

  Future<void> _pumpQueue() async {
    if (_disposed) return;
    final activeCount = _inFlight.length;
    if (activeCount >= maxConcurrentDownloads) {
      return;
    }

    final availableSlots = maxConcurrentDownloads - activeCount;
    final queued = currentTasks
        .where(
          (DownloadTaskRecord t) =>
              t.status == DownloadStatus.queued && !_inFlight.containsKey(t.id),
        )
        .take(availableSlots)
        .toList(growable: false);

    for (final task in queued) {
      final future = _executeDownload(task);
      _inFlight[task.id] = future;
      unawaited(future);
    }
  }

  Future<void> _executeDownload(DownloadTaskRecord task) async {
    if (_disposed) return;

    final wifiOnly = _wifiOnlyReader?.call() ?? false;
    if (wifiOnly) {
      final policyRes = await _connectivityService.checkStreamingAllowed(
        StreamingNetworkMode.wifiOnly,
        isRemote: true,
      );
      if (policyRes case FailureResult<void>(:final failure)) {
        await _markFailed(task.id, failure.message);
        return;
      }
    }

    final cancelToken = CancelToken();
    _cancelTokens[task.id] = cancelToken;

    final partFile = File(_partPathFor(task.localPath));
    await partFile.parent.create(recursive: true);
    final existingBytes = await partFile.exists() ? await partFile.length() : 0;

    await _updateRow(
      task.id,
      status: DownloadStatus.downloading,
      bytesReceived: existingBytes,
    );

    RandomAccessFile? raf;
    try {
      final response = await _dio.get<ResponseBody>(
        task.sourceUrl,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: existingBytes > 0
              ? <String, Object?>{'Range': 'bytes=$existingBytes-'}
              : null,
          validateStatus: (int? code) =>
              code != null && (code == 200 || code == 206),
        ),
      );

      final isPartial = response.statusCode == 206 && existingBytes > 0;
      final contentLength =
          int.tryParse(
            response.headers.value(HttpHeaders.contentLengthHeader) ?? '',
          ) ??
          0;
      final totalBytes = isPartial
          ? existingBytes + contentLength
          : (contentLength > 0 ? contentLength : task.totalBytes);

      var received = isPartial ? existingBytes : 0;
      raf = await partFile.open(
        mode: isPartial ? FileMode.append : FileMode.write,
      );

      final stream = response.data?.stream;
      if (stream == null) {
        throw const FormatException('Empty response body from download host.');
      }

      var lastDbUpdateMs = 0;
      await for (final chunk in stream) {
        if (cancelToken.isCancelled || _disposed) {
          break;
        }
        await raf.writeFrom(chunk);
        received += chunk.length;
        final now = DateTime.now().millisecondsSinceEpoch;
        _emitProgressInMemory(task.id, received, totalBytes);
        if (now - lastDbUpdateMs >= 400) {
          lastDbUpdateMs = now;
          await _updateRow(
            task.id,
            status: DownloadStatus.downloading,
            bytesReceived: received,
            totalBytes: totalBytes,
          );
        }
      }

      await raf.close();
      raf = null;

      if (cancelToken.isCancelled || _disposed) {
        return;
      }

      // Compute SHA-256 checksum & deduplicate (`FEAT-13-10`).
      final digest = await sha256.bind(partFile.openRead()).first;
      final shaHex = digest.toString();
      final finalSize = await partFile.length();

      final db = await _databaseHelper.database;
      final dupRows = await db.query(
        'downloads',
        where: 'sha256 = ? AND status = ? AND id != ?',
        whereArgs: <Object?>[shaHex, DownloadStatus.completed.name, task.id],
      );
      for (final dup in dupRows) {
        final dupPath = dup['local_path'] as String?;
        if (dupPath != null && File(dupPath).existsSync()) {
          await partFile.delete();
          await _markFailed(
            task.id,
            'Duplicate audio file detected (matching SHA-256 checksum).',
          );
          return;
        }
      }

      final finalFile = File(task.localPath);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(task.localPath);

      String? artDir;
      try {
        final cacheDir = await _cacheDirectoryProvider();
        artDir = PathUtils.join(
          cacheDir.path,
          AppConstants.localArtworkCacheSubdir,
        );
      } catch (_) {
        artDir = null;
      }

      final extracted = await extractLocalAudioMetadata(
        filePath: task.localPath,
        trackId: task.trackId,
        artworkDirPath: artDir,
      );

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final baseTrack = _pendingTrackMetadata.remove(task.id);
      final trackRow = await _databaseHelper.getTrackById(task.trackId);
      final existingTrack =
          baseTrack ??
          (trackRow != null ? Track.fromSqliteRow(trackRow) : null);

      final offlineTrack = Track(
        id: task.trackId,
        sourceType: TrackSourceType.download,
        externalId: task.sourceUrl,
        title: (extracted.title != null && extracted.title!.isNotEmpty)
            ? extracted.title!
            : (existingTrack?.title ?? task.title),
        artist: (extracted.artist != null && extracted.artist!.isNotEmpty)
            ? extracted.artist!
            : (existingTrack?.artist ?? task.artist),
        album: extracted.album ?? existingTrack?.album ?? task.album,
        durationMs: (extracted.durationMs != null && extracted.durationMs! > 0)
            ? extracted.durationMs!
            : (existingTrack?.durationMs ?? 0),
        artworkUrl:
            extracted.artworkFilePath ??
            existingTrack?.artworkUrl ??
            task.artworkUrl,
        localPath: task.localPath,
        fileSizeBytes: finalSize,
        codec: StreamingFormatDetector.detectFromPath(task.localPath),
        bitrateKbps: extracted.bitrateKbps ?? existingTrack?.bitrateKbps,
        replayGainDb: extracted.replayGainDb ?? existingTrack?.replayGainDb,
        isDownloadable: true,
        streamUri: task.sourceUrl,
        createdAtMs: existingTrack?.createdAtMs ?? task.createdAtMs,
        updatedAtMs: nowMs,
      );
      await _databaseHelper.upsertTrack(offlineTrack.toSqliteRow(nowMs: nowMs));

      await _updateRow(
        task.id,
        status: DownloadStatus.completed,
        bytesReceived: finalSize,
        totalBytes: finalSize,
        sha256: shaHex,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        return;
      }
      await _markFailed(
        task.id,
        error.message ?? 'Download failed due to a network error.',
      );
    } catch (error) {
      await _markFailed(task.id, error.toString());
    } finally {
      await raf?.close();
      _cancelTokens.remove(task.id);
      _inFlight.remove(task.id);
      unawaited(_pumpQueue());
    }
  }

  void _emitProgressInMemory(String id, int received, int total) {
    if (_disposed) return;
    final next = currentTasks
        .map(
          (DownloadTaskRecord t) => t.id == id
              ? t.copyWith(
                  bytesReceived: received,
                  totalBytes: total > 0 ? total : t.totalBytes,
                )
              : t,
        )
        .toList(growable: false);
    _tasksSubject.add(next);
  }

  Future<void> _updateRow(
    String id, {
    required DownloadStatus status,
    int? bytesReceived,
    int? totalBytes,
    String? sha256,
    String? errorMessage,
  }) async {
    final db = await _databaseHelper.database;
    final updates = <String, Object?>{
      'status': status.name,
      'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
    };
    if (bytesReceived != null) updates['bytes_received'] = bytesReceived;
    if (totalBytes != null) updates['total_bytes'] = totalBytes;
    if (sha256 != null) updates['sha256'] = sha256;
    if (errorMessage != null) updates['error_message'] = errorMessage;
    await db.update(
      'downloads',
      updates,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await _reloadFromDb();
  }

  Future<void> _markFailed(String id, String message) =>
      _updateRow(id, status: DownloadStatus.failed, errorMessage: message);

  Future<void> _reloadFromDb() async {
    if (_disposed) return;
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery('''
      SELECT d.*,
             t.title AS track_title,
             t.artist AS track_artist,
             t.album AS track_album,
             t.artwork_url AS track_artwork
      FROM downloads d
      LEFT JOIN tracks t ON t.id = d.track_id
      ORDER BY d.created_at_ms DESC
      ''');

    final list = rows
        .map((Map<String, Object?> row) {
          final statusName = row['status'] as String? ?? 'queued';
          final status = DownloadStatus.values.firstWhere(
            (DownloadStatus e) => e.name == statusName,
            orElse: () => DownloadStatus.failed,
          );
          return DownloadTaskRecord(
            id: row['id'] as String,
            trackId: row['track_id'] as String,
            title: row['track_title'] as String? ?? 'Audio Download',
            artist: row['track_artist'] as String? ?? 'Unknown Artist',
            album: row['track_album'] as String?,
            artworkUrl: row['track_artwork'] as String?,
            sourceUrl: row['source_url'] as String,
            localPath: row['local_path'] as String,
            status: status,
            bytesReceived: (row['bytes_received'] as num?)?.toInt() ?? 0,
            totalBytes: (row['total_bytes'] as num?)?.toInt() ?? 0,
            sha256: row['sha256'] as String?,
            errorMessage: row['error_message'] as String?,
            createdAtMs: (row['created_at_ms'] as num?)?.toInt() ?? 0,
            updatedAtMs: (row['updated_at_ms'] as num?)?.toInt() ?? 0,
          );
        })
        .toList(growable: false);

    if (!_disposed) {
      _tasksSubject.add(list);
    }
  }

  static String _partPathFor(String finalPath) => '$finalPath.part';

  static String _sanitizeFileName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9._ -]+'), '_').trim();
    return cleaned.isEmpty ? 'orbitune_audio' : cleaned;
  }

  static String _resolveAudioExtension(String url, AudioCodec fallback) {
    final parsed = Uri.tryParse(url);
    if (parsed != null && parsed.path.isNotEmpty) {
      final ext = PathUtils.extension(parsed.path);
      if (ext.isNotEmpty && ext.length <= 6) {
        return ext;
      }
    }
    return switch (fallback) {
      AudioCodec.flac => '.flac',
      AudioCodec.aac => '.m4a',
      AudioCodec.ogg => '.ogg',
      AudioCodec.wav => '.wav',
      _ => '.mp3',
    };
  }

  /// Cancels active downloads and closes streams.
  Future<void> dispose() async {
    _disposed = true;
    for (final token in _cancelTokens.values) {
      token.cancel('disposed');
    }
    _cancelTokens.clear();
    await _tasksSubject.close();
  }
}

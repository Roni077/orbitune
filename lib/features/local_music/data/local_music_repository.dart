import 'dart:io';

import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Repository scanning device storage, extracting tags/artwork/ReplayGain/lyrics
/// via `audio_metadata_reader`, grouping folders via `package:path`, and
/// querying sorted/favorite/recent local tracks in SQLite.
final class LocalMusicRepository {
  /// Creates a [LocalMusicRepository].
  LocalMusicRepository({
    required this._databaseHelper,
    required this._scanner,
    required this._logger,
    Future<Directory> Function()? cacheDirectoryProvider,
  }) : _cacheDirectoryProvider =
           cacheDirectoryProvider ?? getTemporaryDirectory;

  final DatabaseHelper _databaseHelper;
  final LocalMediaScanner _scanner;
  final AppLogger _logger;
  final Future<Directory> Function() _cacheDirectoryProvider;

  /// Scans Android `MediaStore`, extracts metadata for readable files, caches
  /// embedded artwork and lyrics, and returns indexed local [Track]s.
  Future<Result<List<Track>>> scanAndIndexMediaStore() async {
    final scanRes = await _scanner.scanMediaStore();
    if (scanRes case FailureResult<List<LocalAudioCandidate>>(:final failure)) {
      return Result.failure(failure);
    }
    final candidates = scanRes.valueOrNull ?? const <LocalAudioCandidate>[];
    return _indexCandidates(candidates, replaceMissingLocalRows: true);
  }

  /// Scans a user-chosen directory via `package:path` and indexes audio files.
  Future<Result<List<Track>>> scanAndIndexDirectory(
    String directoryPath,
  ) async {
    final scanRes = await _scanner.scanDirectory(directoryPath);
    if (scanRes case FailureResult<List<LocalAudioCandidate>>(:final failure)) {
      return Result.failure(failure);
    }
    final candidates = scanRes.valueOrNull ?? const <LocalAudioCandidate>[];
    return _indexCandidates(candidates, replaceMissingLocalRows: false);
  }

  Future<Result<List<Track>>> _indexCandidates(
    List<LocalAudioCandidate> candidates, {
    required bool replaceMissingLocalRows,
  }) async {
    try {
      String? artworkDir;
      try {
        final cacheDir = await _cacheDirectoryProvider();
        artworkDir = PathUtils.join(
          cacheDir.path,
          AppConstants.localArtworkCacheSubdir,
        );
      } catch (_) {
        artworkDir = null;
      }

      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final indexed = <Track>[];

      for (final item in candidates) {
        ExtractedLocalMetadata? extracted;
        final filePath = item.filePath;
        if (filePath != null &&
            filePath.isNotEmpty &&
            File(filePath).existsSync()) {
          extracted = await extractLocalAudioMetadata(
            filePath: filePath,
            trackId: item.id,
            artworkDirPath: artworkDir,
          );
        }

        final resolvedPath = (filePath != null && filePath.isNotEmpty)
            ? PathUtils.canonicalize(filePath)
            : item.uri;
        final fallbackTitle = filePath != null && filePath.isNotEmpty
            ? PathUtils.withoutExtension(PathUtils.basename(filePath))
            : 'Unknown Title';

        final title = _pickNonEmpty(
          extracted?.title,
          item.title,
          fallbackTitle,
        );
        final artist = _pickNonEmpty(
          extracted?.artist,
          item.artist,
          'Unknown Artist',
        );
        final album = _pickOptional(extracted?.album, item.album);
        final durationMs =
            (extracted?.durationMs != null && extracted!.durationMs! > 0)
            ? extracted.durationMs!
            : item.durationMs;

        final existing = await _databaseHelper.getTrackById(item.id);
        final existingPlayCount =
            (existing?['play_count'] as num?)?.toInt() ?? 0;
        final existingLastPlayed = (existing?['last_played_at_ms'] as num?)
            ?.toInt();
        final existingCreatedAt = (existing?['created_at_ms'] as num?)?.toInt();

        final codec = StreamingFormatDetector.detectFromPath(resolvedPath);
        final track = Track(
          id: item.id,
          sourceType: TrackSourceType.local,
          externalId: item.uri,
          title: title,
          artist: artist,
          album: album,
          albumId: item.albumId,
          durationMs: durationMs,
          artworkUrl: extracted?.artworkFilePath,
          localPath: resolvedPath,
          fileSizeBytes: item.sizeBytes,
          codec: codec,
          bitrateKbps: extracted?.bitrateKbps,
          replayGainDb: extracted?.replayGainDb,
          isDownloadable: false,
          playCount: existingPlayCount,
          lastPlayedAtMs: existingLastPlayed,
          createdAtMs:
              existingCreatedAt ??
              (item.dateAddedMs > 0 ? item.dateAddedMs : nowMs),
          updatedAtMs: nowMs,
        );

        await _databaseHelper.upsertTrack(track.toSqliteRow(nowMs: nowMs));

        final embeddedLyrics = extracted?.embeddedLyrics;
        if (embeddedLyrics != null && embeddedLyrics.isNotEmpty) {
          final isSynced = RegExp(r'\[\d{1,2}:\d{2}').hasMatch(embeddedLyrics);
          await db.insert('lyrics_cache', <String, Object?>{
            'track_key': track.id,
            'synced_lrc': isSynced ? embeddedLyrics : null,
            'plain_lyrics': isSynced ? null : embeddedLyrics,
            'source': 'embedded',
            'offset_ms': 0,
            'updated_at_ms': nowMs,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        indexed.add(track);
      }

      if (replaceMissingLocalRows && candidates.isNotEmpty) {
        final activeIds = indexed.map((Track t) => t.id).toSet();
        final existingLocals = await db.query(
          'tracks',
          columns: const <String>['id'],
          where: 'source_type = ?',
          whereArgs: <Object?>[TrackSourceType.local.name],
        );
        for (final row in existingLocals) {
          final id = row['id'] as String;
          if (!activeIds.contains(id)) {
            await db.delete(
              'tracks',
              where: 'id = ?',
              whereArgs: <Object?>[id],
            );
          }
        }
      }

      return Result.success(indexed);
    } catch (error, stack) {
      _logger.error(
        'LocalMusic',
        'Failed to index local tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not index local audio files.', cause: error),
      );
    }
  }

  /// Queries indexed local tracks sorted by [sort], filtered by [query], and
  /// paginated via [limit] and [offset].
  Future<Result<List<Track>>> getLocalTracks({
    LocalTrackSort sort = LocalTrackSort.title,
    String query = '',
    int limit = 200,
    int offset = 0,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final clauses = <String>['source_type = ?'];
      final args = <Object?>[TrackSourceType.local.name];

      final trimmed = query.trim().toLowerCase();
      if (trimmed.isNotEmpty) {
        clauses.add(
          '(LOWER(title) LIKE ? OR LOWER(artist) LIKE ? OR LOWER(COALESCE(album, \'\')) LIKE ?)',
        );
        final pattern = '%$trimmed%';
        args.addAll(<Object?>[pattern, pattern, pattern]);
      }

      final orderBy = switch (sort) {
        LocalTrackSort.title => 'LOWER(title) ASC',
        LocalTrackSort.artist => 'LOWER(artist) ASC, LOWER(title) ASC',
        LocalTrackSort.album =>
          'LOWER(COALESCE(album, \'\')) ASC, LOWER(title) ASC',
        LocalTrackSort.duration => 'duration_ms DESC',
        LocalTrackSort.dateAdded => 'created_at_ms DESC',
      };

      final rows = await db.query(
        'tracks',
        where: clauses.join(' AND '),
        whereArgs: args,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
      return Result.success(
        rows.map(Track.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'LocalMusic',
        'Failed to load local tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load local tracks.', cause: error),
      );
    }
  }

  /// Queries recently played local audio tracks (`FEAT-16-13`).
  Future<Result<List<Track>>> getRecentlyPlayedLocalTracks({
    int limit = 30,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'tracks',
        where: 'source_type = ? AND last_played_at_ms IS NOT NULL',
        whereArgs: <Object?>[TrackSourceType.local.name],
        orderBy: 'last_played_at_ms DESC',
        limit: limit,
      );
      return Result.success(
        rows.map(Track.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'LocalMusic',
        'Failed to load recently played local tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load recent local tracks.', cause: error),
      );
    }
  }

  /// Queries favorite local songs (`entity_type = 'local_song'`, `FEAT-16-14`).
  Future<Result<List<Track>>> getFavoriteLocalTracks() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.rawQuery('''
        SELECT t.*
        FROM favorites f
        INNER JOIN tracks t ON t.id = f.entity_id
        WHERE f.entity_type = 'local_song'
        ORDER BY f.created_at_ms DESC
        ''');
      return Result.success(
        rows.map(Track.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'LocalMusic',
        'Failed to load favorite local tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load favorite local tracks.', cause: error),
      );
    }
  }

  /// Groups local [tracks] into sorted folder buckets strictly via
  /// `package:path` (`FEAT-16-02`).
  static List<LocalFolderGroup> groupByFolders(List<Track> tracks) {
    final grouped = <String, List<Track>>{};
    for (final track in tracks) {
      final raw = track.localPath;
      if (raw == null || raw.isEmpty) continue;
      final uri = Uri.tryParse(raw);
      final dirPath = uri != null && uri.scheme == 'content'
          ? 'Device Audio'
          : PathUtils.canonicalize(PathUtils.dirname(raw));
      grouped.putIfAbsent(dirPath, () => <Track>[]).add(track);
    }

    final folders = grouped.entries
        .map(
          (MapEntry<String, List<Track>> e) => LocalFolderGroup(
            folderPath: e.key,
            folderName: e.key == 'Device Audio'
                ? e.key
                : PathUtils.basename(e.key),
            tracks: List<Track>.unmodifiable(e.value),
          ),
        )
        .toList();
    folders.sort(
      (LocalFolderGroup a, LocalFolderGroup b) =>
          a.folderName.toLowerCase().compareTo(b.folderName.toLowerCase()),
    );
    return folders;
  }

  static String _pickNonEmpty(String? first, String? second, String fallback) {
    if (first != null && first.trim().isNotEmpty) return first.trim();
    if (second != null &&
        second.trim().isNotEmpty &&
        second.trim() != '<unknown>') {
      return second.trim();
    }
    return fallback;
  }

  static String? _pickOptional(String? first, String? second) {
    if (first != null && first.trim().isNotEmpty) return first.trim();
    if (second != null &&
        second.trim().isNotEmpty &&
        second.trim() != '<unknown>') {
      return second.trim();
    }
    return null;
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/lyrics/domain/lyrics_models.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:sqflite/sqflite.dart';

/// Resolves, caches, imports, and calibrates synced (LRC) and static lyrics
/// for Orbitune tracks (`FEAT-11-01` .. `FEAT-11-07`).
final class LyricsRepository {
  /// Creates a [LyricsRepository].
  LyricsRepository({
    required this._databaseHelper,
    required this._youTubeMusicRepository,
    required this._connectivityService,
    required this._logger,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final DatabaseHelper _databaseHelper;
  final YouTubeMusicRepository _youTubeMusicRepository;
  final NetworkConnectivityService _connectivityService;
  final AppLogger _logger;
  final http.Client _httpClient;

  static final RegExp _lrcTimestampRegex = RegExp(r'\[\d{1,2}:\d{2}');

  /// Releases the underlying HTTP client.
  void dispose() {
    _httpClient.close();
  }

  /// Returns `true` when [raw] contains `[mm:ss` LRC timing tags.
  static bool isSyncedLrc(String raw) => _lrcTimestampRegex.hasMatch(raw);

  /// Resolves lyrics for [track] using the layered fallback chain:
  /// 1. SQLite `lyrics_cache` (unless [forceRemoteRefresh] is `true`)
  /// 2. Local `.lrc` sidecar (`p.withoutExtension`) or embedded audio tags
  /// 3. Online LRCLIB (`lrclib.net`) and `YouTubeMusicRepository.getLyricsText`
  Future<Result<LyricsEntry?>> loadLyricsForTrack(
    Track track, {
    bool forceRemoteRefresh = false,
  }) async {
    try {
      final cached = await _getCached(track.id);
      if (!forceRemoteRefresh && cached != null && cached.hasAny) {
        return Result.success(cached);
      }

      if (!forceRemoteRefresh) {
        final localEntry = await _tryLoadLocalSidecarOrEmbedded(
          track,
          existingOffsetMs: cached?.offsetMs ?? 0,
        );
        if (localEntry != null) {
          await _saveEntry(localEntry);
          return Result.success(localEntry);
        }
      }

      final connected = await _connectivityService.isConnected();
      if (!connected) {
        if (cached != null && cached.hasAny) {
          return Result.success(cached);
        }
        return const Result.success(null);
      }

      final remoteEntry = await _tryFetchRemote(
        track,
        existingOffsetMs: cached?.offsetMs ?? 0,
      );
      if (remoteEntry != null) {
        await _saveEntry(remoteEntry);
        return Result.success(remoteEntry);
      }

      return Result.success(cached);
    } catch (error, stack) {
      _logger.error(
        'Lyrics',
        'Failed to load lyrics for ${track.id}',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load lyrics for this track.', cause: error),
      );
    }
  }

  /// Imports custom `.lrc` or `.txt` lyrics for [track] and caches them.
  Future<Result<LyricsEntry>> importCustomLyrics(
    Track track,
    String rawContent, {
    LyricsSource source = LyricsSource.imported,
  }) async {
    final normalized = rawContent.trim();
    if (normalized.isEmpty) {
      return const Result.failure(
        ValidationFailure('Selected lyrics file is empty.'),
      );
    }
    try {
      final existing = await _getCached(track.id);
      final synced = isSyncedLrc(normalized);
      final entry = LyricsEntry(
        trackKey: track.id,
        syncedLrc: synced ? normalized : null,
        plainLyrics: synced ? null : normalized,
        source: source,
        offsetMs: existing?.offsetMs ?? 0,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      await _saveEntry(entry);
      return Result.success(entry);
    } catch (error, stack) {
      _logger.error(
        'Lyrics',
        'Failed to import custom lyrics',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save imported lyrics.', cause: error),
      );
    }
  }

  /// Persists manual synchronization [offsetMs] (`-10000` .. `+10000` ms) for
  /// [trackKey] in SQLite `lyrics_cache`.
  Future<Result<int>> updateOffsetMs(String trackKey, int offsetMs) async {
    final clamped = offsetMs.clamp(-10000, 10000);
    try {
      final db = await _databaseHelper.database;
      await db.update(
        'lyrics_cache',
        <String, Object?>{
          'offset_ms': clamped,
          'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'track_key = ?',
        whereArgs: <Object?>[trackKey],
      );
      return Result.success(clamped);
    } catch (error, stack) {
      _logger.error(
        'Lyrics',
        'Failed to update sync offset for $trackKey',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save lyrics sync offset.', cause: error),
      );
    }
  }

  /// Removes cached lyrics for [trackKey].
  Future<Result<void>> clearLyrics(String trackKey) async {
    try {
      final db = await _databaseHelper.database;
      await db.delete(
        'lyrics_cache',
        where: 'track_key = ?',
        whereArgs: <Object?>[trackKey],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Lyrics',
        'Failed to clear lyrics for $trackKey',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not clear lyrics.', cause: error),
      );
    }
  }

  Future<LyricsEntry?> _getCached(String trackKey) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'lyrics_cache',
      where: 'track_key = ?',
      whereArgs: <Object?>[trackKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return LyricsEntry.fromSqliteRow(rows.first);
  }

  Future<void> _saveEntry(LyricsEntry entry) async {
    final db = await _databaseHelper.database;
    final sourceStr = switch (entry.source) {
      LyricsSource.embedded => 'embedded',
      LyricsSource.lrcSidecar => 'lrc_sidecar',
      LyricsSource.imported => 'imported',
      LyricsSource.ytMusic => 'ytmusic',
      LyricsSource.lrclib => 'lrclib',
    };
    await db.insert('lyrics_cache', <String, Object?>{
      'track_key': entry.trackKey,
      'synced_lrc': entry.syncedLrc,
      'plain_lyrics': entry.plainLyrics,
      'source': sourceStr,
      'offset_ms': entry.offsetMs,
      'updated_at_ms': entry.updatedAtMs > 0
          ? entry.updatedAtMs
          : DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<LyricsEntry?> _tryLoadLocalSidecarOrEmbedded(
    Track track, {
    required int existingOffsetMs,
  }) async {
    final rawPath = track.localPath;
    if (rawPath == null || rawPath.trim().isEmpty) {
      return null;
    }
    final parsed = Uri.tryParse(rawPath);
    if (parsed != null && parsed.scheme == 'content') {
      return null;
    }
    final filePath = parsed != null && parsed.scheme == 'file'
        ? PathUtils.fromUri(parsed)
        : PathUtils.canonicalize(rawPath);

    // 1. Check co-located .lrc sidecar file using package:path.
    final sidecarPath = '${PathUtils.withoutExtension(filePath)}.lrc';
    final sidecarFile = File(sidecarPath);
    if (await sidecarFile.exists()) {
      final content = (await sidecarFile.readAsString()).trim();
      if (content.isNotEmpty) {
        final synced = isSyncedLrc(content);
        return LyricsEntry(
          trackKey: track.id,
          syncedLrc: synced ? content : null,
          plainLyrics: synced ? null : content,
          source: LyricsSource.lrcSidecar,
          offsetMs: existingOffsetMs,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );
      }
    }

    // 2. Fall back to embedded tag extraction if audio file exists on disk.
    final audioFile = File(filePath);
    if (await audioFile.exists()) {
      final meta = await extractLocalAudioMetadata(
        filePath: filePath,
        trackId: track.id,
      );
      final embedded = meta.embeddedLyrics?.trim();
      if (embedded != null && embedded.isNotEmpty) {
        final synced = isSyncedLrc(embedded);
        return LyricsEntry(
          trackKey: track.id,
          syncedLrc: synced ? embedded : null,
          plainLyrics: synced ? null : embedded,
          source: LyricsSource.embedded,
          offsetMs: existingOffsetMs,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );
      }
    }
    return null;
  }

  Future<LyricsEntry?> _tryFetchRemote(
    Track track, {
    required int existingOffsetMs,
  }) async {
    final lrclib = await _fetchFromLrclib(
      track,
      existingOffsetMs: existingOffsetMs,
    );
    if (lrclib != null && lrclib.hasSynced) {
      return lrclib;
    }

    if (track.sourceType == TrackSourceType.youtubeMusic) {
      final videoId = track.externalId ?? track.id;
      final ytmRes = await _youTubeMusicRepository.getLyricsText(videoId);
      final ytmText = ytmRes.valueOrNull?.trim();
      if (ytmText != null && ytmText.isNotEmpty) {
        final synced = isSyncedLrc(ytmText);
        return LyricsEntry(
          trackKey: track.id,
          syncedLrc: synced ? ytmText : null,
          plainLyrics: synced ? null : ytmText,
          source: LyricsSource.ytMusic,
          offsetMs: existingOffsetMs,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );
      }
    }

    return lrclib;
  }

  Future<LyricsEntry?> _fetchFromLrclib(
    Track track, {
    required int existingOffsetMs,
  }) async {
    final title = track.title.trim();
    final artist = track.artist.trim();
    if (title.isEmpty || artist.isEmpty || track.isLiveStream) {
      return null;
    }

    try {
      final queryParams = <String, String>{
        'track_name': title,
        'artist_name': artist,
        if (track.album != null && track.album!.trim().isNotEmpty)
          'album_name': track.album!.trim(),
        if (track.durationMs > 0)
          'duration': (track.durationMs / 1000).round().toString(),
      };
      final uri = Uri.parse(
        '${AppConstants.lrclibBaseUrl}/get',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient
          .get(
            uri,
            headers: const <String, String>{
              'User-Agent': 'Orbitune/1.0 (https://github.com/orbitune)',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, Object?>) {
          return _entryFromLrclibJson(
            track.id,
            parsed,
            existingOffsetMs: existingOffsetMs,
          );
        }
      }

      if (response.statusCode == 404) {
        final searchUri = Uri.parse('${AppConstants.lrclibBaseUrl}/search')
            .replace(
              queryParameters: <String, String>{
                'track_name': title,
                'artist_name': artist,
              },
            );
        final searchResp = await _httpClient
            .get(
              searchUri,
              headers: const <String, String>{
                'User-Agent': 'Orbitune/1.0 (https://github.com/orbitune)',
                'Accept': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 8));
        if (searchResp.statusCode == 200) {
          final listDecoded = jsonDecode(searchResp.body);
          if (listDecoded is List<Object?>) {
            for (final item in listDecoded) {
              if (item is Map<String, Object?>) {
                final entry = _entryFromLrclibJson(
                  track.id,
                  item,
                  existingOffsetMs: existingOffsetMs,
                );
                if (entry != null) {
                  return entry;
                }
              }
            }
          }
        }
      }
    } catch (error) {
      _logger.debug('Lyrics', 'LRCLIB lookup skipped/failed: $error');
    }
    return null;
  }

  LyricsEntry? _entryFromLrclibJson(
    String trackKey,
    Map<String, Object?> json, {
    required int existingOffsetMs,
  }) {
    final synced = (json['syncedLyrics'] as String?)?.trim();
    final plain = (json['plainLyrics'] as String?)?.trim();
    if ((synced == null || synced.isEmpty) &&
        (plain == null || plain.isEmpty)) {
      return null;
    }
    return LyricsEntry(
      trackKey: trackKey,
      syncedLrc: (synced != null && synced.isNotEmpty) ? synced : null,
      plainLyrics: (plain != null && plain.isNotEmpty) ? plain : null,
      source: LyricsSource.lrclib,
      offsetMs: existingOffsetMs,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }
}

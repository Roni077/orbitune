import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/artwork_compressor.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

String _encodeM3u8InIsolate(Map<String, Object?> input) {
  final name = input['name'] as String? ?? 'Orbitune Playlist';
  final rawTracks = input['tracks'] as List<Object?>? ?? const <Object?>[];
  final buffer = StringBuffer()
    ..writeln('#EXTM3U')
    ..writeln('#PLAYLIST:$name');

  for (final item in rawTracks) {
    if (item is! Map<String, Object?>) continue;
    final track = Track.fromJson(item);
    final durationSec = track.durationMs > 0
        ? (track.durationMs / 1000).round()
        : -1;
    buffer.writeln('#EXTINF:$durationSec,${track.artist} - ${track.title}');
    final uriTarget = track.localPath?.isNotEmpty == true
        ? track.localPath!
        : (track.streamUri?.isNotEmpty == true
              ? track.streamUri!
              : 'https://music.youtube.com/watch?v=${track.id}');
    buffer.writeln(uriTarget);
  }
  return buffer.toString();
}

ImportedPlaylistData _parseM3u8InIsolate(Map<String, Object?> input) {
  final content = input['content'] as String? ?? '';
  final fallbackName = input['fallbackName'] as String? ?? 'Imported Playlist';
  final lines = const LineSplitter().convert(content);

  var playlistName = fallbackName.trim().isEmpty
      ? 'Imported Playlist'
      : fallbackName.trim();
  String? pendingTitle;
  String? pendingArtist;
  var pendingDurationMs = 0;

  final tracks = <Track>[];
  var index = 0;
  final nowMs = DateTime.now().millisecondsSinceEpoch;

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#PLAYLIST:')) {
      final parsedName = line.substring('#PLAYLIST:'.length).trim();
      if (parsedName.isNotEmpty) {
        playlistName = parsedName;
      }
      continue;
    }
    if (line.startsWith('#EXTINF:')) {
      final body = line.substring('#EXTINF:'.length);
      final commaIndex = body.indexOf(',');
      if (commaIndex >= 0) {
        final secPart = body.substring(0, commaIndex).trim();
        final sec = int.tryParse(secPart) ?? 0;
        pendingDurationMs = sec > 0 ? sec * 1000 : 0;
        final label = body.substring(commaIndex + 1).trim();
        final sep = label.indexOf(' - ');
        if (sep > 0) {
          pendingArtist = label.substring(0, sep).trim();
          pendingTitle = label.substring(sep + 3).trim();
        } else {
          pendingTitle = label;
          pendingArtist = 'Unknown Artist';
        }
      }
      continue;
    }
    if (line.startsWith('#')) {
      continue;
    }

    final uri = Uri.tryParse(line);
    final isYouTube =
        uri != null &&
        AppConstants.youtubeHosts.contains(uri.host.toLowerCase());
    final isRemote =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');

    String trackId;
    TrackSourceType sourceType;
    String? localPath;
    String? streamUri;

    if (isYouTube) {
      final videoId =
          uri.queryParameters['v'] ??
          (uri.host.toLowerCase() == 'youtu.be' && uri.pathSegments.isNotEmpty
              ? uri.pathSegments.first
              : 'yt_${nowMs}_$index');
      trackId = videoId;
      sourceType = TrackSourceType.youtubeMusic;
    } else if (isRemote) {
      trackId = 'url_${line.hashCode.abs()}_$index';
      sourceType = TrackSourceType.directUrl;
      streamUri = line;
    } else {
      final resolvedPath = uri != null && uri.scheme == 'file'
          ? PathUtils.fromUri(uri)
          : PathUtils.canonicalize(line);
      trackId = 'local_${resolvedPath.hashCode.abs()}';
      sourceType = TrackSourceType.local;
      localPath = resolvedPath;
    }

    final fallbackTitle = localPath != null
        ? PathUtils.withoutExtension(PathUtils.basename(localPath))
        : 'Track ${index + 1}';

    tracks.add(
      Track(
        id: trackId,
        sourceType: sourceType,
        title: (pendingTitle == null || pendingTitle.isEmpty)
            ? fallbackTitle
            : pendingTitle,
        artist: (pendingArtist == null || pendingArtist.isEmpty)
            ? 'Unknown Artist'
            : pendingArtist,
        durationMs: pendingDurationMs,
        localPath: localPath,
        streamUri: streamUri,
        isDownloadable: sourceType == TrackSourceType.directUrl && !isYouTube,
        createdAtMs: nowMs,
        updatedAtMs: nowMs,
      ),
    );
    pendingTitle = null;
    pendingArtist = null;
    pendingDurationMs = 0;
    index++;
  }

  if (tracks.isEmpty) {
    throw const FormatException('No playable tracks found in M3U/M3U8 file.');
  }

  return ImportedPlaylistData(name: playlistName, tracks: tracks);
}

String _encodePlaylistJsonInIsolate(Map<String, Object?> payload) =>
    const JsonEncoder.withIndent('  ').convert(payload);

ImportedPlaylistData _parsePlaylistJsonInIsolate(String jsonText) {
  final Object? decoded = jsonDecode(jsonText);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Playlist JSON must be an object.');
  }
  switch (decoded) {
    case {'name': final String name, 'tracks': final List<Object?> rawTracks}:
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        throw const FormatException('Playlist JSON name cannot be empty.');
      }
      final tracks = <Track>[];
      for (final raw in rawTracks) {
        if (raw is! Map<String, Object?>) {
          throw const FormatException('Each playlist track must be an object.');
        }
        tracks.add(Track.fromJson(Map<String, Object?>.from(raw)));
      }
      return ImportedPlaylistData(
        name: trimmedName,
        description: decoded['description'] as String?,
        collectionTag: decoded['collectionTag'] as String?,
        tracks: tracks,
      );
    default:
      throw const FormatException(
        'Playlist JSON is missing required "name" or "tracks" fields.',
      );
  }
}

Map<String, Object?> _parsePlaylistsBackupInIsolate(String jsonText) {
  final Object? decoded = jsonDecode(jsonText);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Playlist backup root must be a JSON object.');
  }
  switch (decoded) {
    case {
      'formatVersion': final int version,
      'playlists': final List<Object?> playlists,
      'playlistTracks': final List<Object?> playlistTracks,
      'tracks': final List<Object?> tracks,
    }:
      if (version < 1 || version > AppConstants.backupFormatVersion) {
        throw FormatException('Unsupported playlist backup version: $version.');
      }
      return <String, Object?>{
        'playlists': playlists
            .whereType<Map<String, Object?>>()
            .map((m) => Map<String, Object?>.from(m))
            .toList(growable: false),
        'playlistTracks': playlistTracks
            .whereType<Map<String, Object?>>()
            .map((m) => Map<String, Object?>.from(m))
            .toList(growable: false),
        'tracks': tracks
            .whereType<Map<String, Object?>>()
            .map((m) => Map<String, Object?>.from(m))
            .toList(growable: false),
      };
    default:
      throw const FormatException(
        'Invalid playlist backup format (expected playlists, playlistTracks, tracks).',
      );
  }
}

/// Manages local and smart playlists, custom artwork, track ordering, M3U8/JSON
/// import/export, and `compute()`-backed playlist backups in SQLite.
final class PlaylistRepository {
  /// Creates a [PlaylistRepository].
  PlaylistRepository({
    required this._databaseHelper,
    required this._logger,
    Future<Directory> Function()? supportDirectoryProvider,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory;

  final DatabaseHelper _databaseHelper;
  final AppLogger _logger;
  final Future<Directory> Function() _supportDirectoryProvider;

  /// Seeds default smart playlists if they have not yet been created.
  Future<Result<void>> ensureBuiltInSmartPlaylists() async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final defaults =
          <
            ({
              String id,
              String name,
              String description,
              SmartPlaylistRule rule,
            })
          >[
            (
              id: 'smart_most_played',
              name: 'Most Played',
              description:
                  'Tracks with the highest play count across your library.',
              rule: const SmartPlaylistRule(
                kind: SmartPlaylistKind.mostPlayed,
                minPlayCount: 1,
                limit: 50,
              ),
            ),
            (
              id: 'smart_recently_added',
              name: 'Recently Added',
              description:
                  'Latest tracks added to your local library and playlists.',
              rule: const SmartPlaylistRule(
                kind: SmartPlaylistKind.recentlyAdded,
                limit: 50,
              ),
            ),
            (
              id: 'smart_favorites',
              name: 'Favorite Songs',
              description:
                  'All songs you marked as favorite, online and local.',
              rule: const SmartPlaylistRule(
                kind: SmartPlaylistKind.favorites,
                limit: 100,
              ),
            ),
            (
              id: 'smart_offline',
              name: 'Offline & Downloaded',
              description:
                  'Local device tracks and authorized offline downloads.',
              rule: const SmartPlaylistRule(
                kind: SmartPlaylistKind.downloadedOffline,
                limit: 200,
              ),
            ),
          ];

      await db.transaction((Transaction txn) async {
        for (var i = 0; i < defaults.length; i++) {
          final item = defaults[i];
          await txn.insert('playlists', <String, Object?>{
            'id': item.id,
            'name': item.name,
            'description': item.description,
            'is_smart': 1,
            'smart_rule_json': jsonEncode(item.rule.toJson()),
            'is_favorite': 0,
            'is_pinned': 0,
            'created_at_ms': nowMs + i,
            'updated_at_ms': nowMs + i,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to seed smart playlists',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not initialize smart playlists.', cause: error),
      );
    }
  }

  /// Lists playlists filtered by optional [collectionTag] or [favoritesOnly]
  /// and ordered by [sort].
  Future<Result<List<PlaylistSummary>>> listPlaylists({
    PlaylistSortOption sort = PlaylistSortOption.pinnedFirst,
    String? collectionTag,
    bool favoritesOnly = false,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final whereClauses = <String>[];
      final whereArgs = <Object?>[];
      if (collectionTag != null && collectionTag.trim().isNotEmpty) {
        whereClauses.add('p.collection_tag = ?');
        whereArgs.add(collectionTag.trim());
      }
      if (favoritesOnly) {
        whereClauses.add('p.is_favorite = 1');
      }
      final whereSql = whereClauses.isEmpty
          ? ''
          : 'WHERE ${whereClauses.join(' AND ')}';

      final orderSql = switch (sort) {
        PlaylistSortOption.pinnedFirst =>
          'p.is_pinned DESC, p.updated_at_ms DESC',
        PlaylistSortOption.recentlyCreated => 'p.created_at_ms DESC',
        PlaylistSortOption.nameAsc => 'LOWER(p.name) ASC',
        PlaylistSortOption.recentlyUpdated => 'p.updated_at_ms DESC',
        PlaylistSortOption.trackCountDesc =>
          'track_count DESC, p.updated_at_ms DESC',
      };

      final rows = await db.rawQuery('''
        SELECT p.*,
               COUNT(pt.track_id) AS track_count,
               COALESCE(SUM(t.duration_ms), 0) AS total_duration_ms
        FROM playlists p
        LEFT JOIN playlist_tracks pt ON pt.playlist_id = p.id
        LEFT JOIN tracks t ON t.id = pt.track_id
        $whereSql
        GROUP BY p.id
        ORDER BY $orderSql
        ''', whereArgs);

      final summaries = <PlaylistSummary>[];
      for (final row in rows) {
        var summary = _summaryFromRow(row);
        if (summary.isSmart && summary.smartRule != null) {
          final smartTracks = await evaluateSmartRule(summary.smartRule!);
          final durationSum = smartTracks.fold<int>(
            0,
            (int sum, Track t) => sum + t.durationMs,
          );
          summary = summary.copyWith(
            trackCount: smartTracks.length,
            totalDurationMs: durationSum,
          );
        }
        summaries.add(summary);
      }

      if (sort == PlaylistSortOption.trackCountDesc) {
        summaries.sort(
          (PlaylistSummary a, PlaylistSummary b) =>
              b.trackCount.compareTo(a.trackCount),
        );
      }
      return Result.success(summaries);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to list playlists',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load playlists.', cause: error),
      );
    }
  }

  /// Returns distinct custom collection tags assigned to playlists.
  Future<List<String>> listCollectionTags() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.rawQuery('''
        SELECT DISTINCT collection_tag
        FROM playlists
        WHERE collection_tag IS NOT NULL AND TRIM(collection_tag) != ''
        ORDER BY LOWER(collection_tag) ASC
        ''');
      return rows
          .map((Map<String, Object?> r) => r['collection_tag'])
          .whereType<String>()
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  /// Creates a new user or smart playlist.
  Future<Result<PlaylistSummary>> createPlaylist({
    required String name,
    String? description,
    String? artworkPath,
    String? collectionTag,
    SmartPlaylistRule? smartRule,
    List<Track> initialTracks = const <Track>[],
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(
        ValidationFailure('Playlist name cannot be empty.'),
      );
    }

    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final id = 'pl_${nowMs}_${trimmed.hashCode.abs()}';
      final isSmart = smartRule != null;
      final cleanCollection = collectionTag?.trim();

      await db.transaction((Transaction txn) async {
        await txn.insert('playlists', <String, Object?>{
          'id': id,
          'name': trimmed,
          'description': description?.trim(),
          'artwork_path': artworkPath,
          'is_smart': isSmart ? 1 : 0,
          'smart_rule_json': smartRule == null
              ? null
              : jsonEncode(smartRule.toJson()),
          'is_favorite': 0,
          'is_pinned': 0,
          'collection_tag': (cleanCollection == null || cleanCollection.isEmpty)
              ? null
              : cleanCollection,
          'created_at_ms': nowMs,
          'updated_at_ms': nowMs,
        });

        if (!isSmart) {
          for (var i = 0; i < initialTracks.length; i++) {
            final track = initialTracks[i];
            await DatabaseHelper.upsertTrackOnExecutor(
              txn,
              track.toSqliteRow(nowMs: nowMs),
            );
            await txn.insert('playlist_tracks', <String, Object?>{
              'playlist_id': id,
              'track_id': track.id,
              'position': i,
              'added_at_ms': nowMs,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      });

      final totalDuration = initialTracks.fold<int>(
        0,
        (int sum, Track t) => sum + t.durationMs,
      );
      return Result.success(
        PlaylistSummary(
          id: id,
          name: trimmed,
          description: description?.trim(),
          artworkPath: artworkPath,
          isSmart: isSmart,
          smartRule: smartRule,
          collectionTag: (cleanCollection == null || cleanCollection.isEmpty)
              ? null
              : cleanCollection,
          trackCount: initialTracks.length,
          totalDurationMs: totalDuration,
          createdAtMs: nowMs,
          updatedAtMs: nowMs,
        ),
      );
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to create playlist',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not create playlist.', cause: error),
      );
    }
  }

  /// Loads a playlist and its resolved tracks (`null` when [playlistId] does
  /// not exist locally).
  Future<Result<PlaylistDetailBundle?>> getPlaylistDetail(
    String playlistId,
  ) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'playlists',
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return const Result.success(null);
      }

      var summary = _summaryFromRow(rows.first);
      final List<Track> tracks;
      if (summary.isSmart && summary.smartRule != null) {
        tracks = await evaluateSmartRule(summary.smartRule!);
      } else {
        final trackRows = await db.rawQuery(
          '''
          SELECT t.*
          FROM playlist_tracks pt
          INNER JOIN tracks t ON t.id = pt.track_id
          WHERE pt.playlist_id = ?
          ORDER BY pt.position ASC
          ''',
          <Object?>[playlistId],
        );
        tracks = trackRows.map(Track.fromSqliteRow).toList(growable: false);
      }

      final durationSum = tracks.fold<int>(
        0,
        (int sum, Track t) => sum + t.durationMs,
      );
      summary = summary.copyWith(
        trackCount: tracks.length,
        totalDurationMs: durationSum,
      );
      return Result.success(
        PlaylistDetailBundle(summary: summary, tracks: tracks),
      );
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to load playlist $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load playlist.', cause: error),
      );
    }
  }

  /// Evaluates a [SmartPlaylistRule] dynamically against SQLite tables.
  Future<List<Track>> evaluateSmartRule(SmartPlaylistRule rule) async {
    final db = await _databaseHelper.database;
    final limit = rule.limit.clamp(1, 500);
    switch (rule.kind) {
      case SmartPlaylistKind.mostPlayed:
        final rows = await db.query(
          'tracks',
          where: 'play_count >= ?',
          whereArgs: <Object?>[rule.minPlayCount > 0 ? rule.minPlayCount : 1],
          orderBy: 'play_count DESC, last_played_at_ms DESC',
          limit: limit,
        );
        return rows.map(Track.fromSqliteRow).toList(growable: false);
      case SmartPlaylistKind.recentlyAdded:
        final rows = await db.query(
          'tracks',
          orderBy: 'created_at_ms DESC',
          limit: limit,
        );
        return rows.map(Track.fromSqliteRow).toList(growable: false);
      case SmartPlaylistKind.favorites:
        final favRows = await db.query(
          'favorites',
          where: "entity_type = 'song' OR entity_type = 'local_song'",
          orderBy: 'created_at_ms DESC',
          limit: limit,
        );
        final tracks = <Track>[];
        for (final row in favRows) {
          final meta = row['metadata_json'] as String?;
          if (meta != null && meta.isNotEmpty) {
            try {
              final decoded = jsonDecode(meta);
              if (decoded is Map<String, Object?>) {
                tracks.add(Track.fromJson(decoded));
                continue;
              }
            } catch (_) {
              // Fall back to tracks lookup below.
            }
          }
          final trackId = row['entity_id'] as String?;
          if (trackId != null) {
            final trackRow = await _databaseHelper.getTrackById(trackId);
            if (trackRow != null) {
              tracks.add(Track.fromSqliteRow(trackRow));
            }
          }
        }
        return tracks;
      case SmartPlaylistKind.localOnly:
        final rows = await db.query(
          'tracks',
          where: 'source_type = ?',
          whereArgs: <Object?>[TrackSourceType.local.name],
          orderBy: 'LOWER(title) ASC',
          limit: limit,
        );
        return rows.map(Track.fromSqliteRow).toList(growable: false);
      case SmartPlaylistKind.downloadedOffline:
        final rows = await db.query(
          'tracks',
          where: 'source_type IN (?, ?)',
          whereArgs: <Object?>[
            TrackSourceType.local.name,
            TrackSourceType.download.name,
          ],
          orderBy: 'updated_at_ms DESC',
          limit: limit,
        );
        return rows.map(Track.fromSqliteRow).toList(growable: false);
      case SmartPlaylistKind.custom:
        final clauses = <String>[];
        final args = <Object?>[];
        if (rule.sourceFilter != null) {
          clauses.add('source_type = ?');
          args.add(rule.sourceFilter!.name);
        }
        if (rule.minPlayCount > 0) {
          clauses.add('play_count >= ?');
          args.add(rule.minPlayCount);
        }
        final rows = await db.query(
          'tracks',
          where: clauses.isEmpty ? null : clauses.join(' AND '),
          whereArgs: args.isEmpty ? null : args,
          orderBy: 'play_count DESC, updated_at_ms DESC',
          limit: limit,
        );
        return rows.map(Track.fromSqliteRow).toList(growable: false);
    }
  }

  /// Updates editable playlist metadata (rename, description, artwork,
  /// collection tag).
  Future<Result<void>> updatePlaylist({
    required String playlistId,
    String? name,
    String? description,
    String? artworkPath,
    bool clearArtwork = false,
    String? collectionTag,
    bool clearCollectionTag = false,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final updates = <String, Object?>{'updated_at_ms': nowMs};
      if (name != null) {
        final trimmed = name.trim();
        if (trimmed.isEmpty) {
          return const Result.failure(
            ValidationFailure('Playlist name cannot be empty.'),
          );
        }
        updates['name'] = trimmed;
      }
      if (description != null) {
        updates['description'] = description.trim();
      }
      if (clearArtwork) {
        updates['artwork_path'] = null;
      } else if (artworkPath != null) {
        updates['artwork_path'] = artworkPath;
      }
      if (clearCollectionTag) {
        updates['collection_tag'] = null;
      } else if (collectionTag != null) {
        final cleanTag = collectionTag.trim();
        updates['collection_tag'] = cleanTag.isEmpty ? null : cleanTag;
      }

      await db.update(
        'playlists',
        updates,
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to update playlist $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update playlist.', cause: error),
      );
    }
  }

  /// Copies a user-picked image into managed app support storage via
  /// `package:path` and assigns it as the playlist's custom artwork.
  Future<Result<String>> setCustomArtwork({
    required String playlistId,
    required String sourceImagePath,
  }) async {
    try {
      final sourceFile = File(sourceImagePath);
      if (!await sourceFile.exists()) {
        return const Result.failure(
          ValidationFailure('Selected artwork file could not be found.'),
        );
      }
      final supportDir = await _supportDirectoryProvider();
      final artDir = Directory(
        PathUtils.join(supportDir.path, AppConstants.playlistArtworkSubdir),
      );
      await artDir.create(recursive: true);

      final rawBytes = await sourceFile.readAsBytes();
      final ext = PathUtils.extension(sourceImagePath);
      final compressed = await ArtworkCompressor.compressImageBytes(
        rawBytes,
        originalExtension: ext.isEmpty ? '.jpg' : ext,
      );
      final targetPath = PathUtils.join(
        artDir.path,
        '${playlistId}_${DateTime.now().millisecondsSinceEpoch}${compressed.extension}',
      );
      await File(targetPath).writeAsBytes(compressed.bytes, flush: true);

      final updateRes = await updatePlaylist(
        playlistId: playlistId,
        artworkPath: targetPath,
      );
      if (updateRes case FailureResult<void>(:final failure)) {
        return Result.failure(failure);
      }
      return Result.success(targetPath);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to save custom playlist artwork',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save playlist artwork.', cause: error),
      );
    }
  }

  /// Deletes a playlist and any associated favorite entry.
  Future<Result<void>> deletePlaylist(String playlistId) async {
    try {
      final db = await _databaseHelper.database;
      await db.transaction((Transaction txn) async {
        await txn.delete(
          'playlists',
          where: 'id = ?',
          whereArgs: <Object?>[playlistId],
        );
        await txn.delete(
          'favorites',
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: <Object?>['playlist', playlistId],
        );
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to delete playlist $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not delete playlist.', cause: error),
      );
    }
  }

  /// Toggles `is_pinned` for [playlistId] and returns the updated state.
  Future<Result<bool>> togglePinned(String playlistId) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'playlists',
        columns: const <String>['is_pinned'],
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return const Result.failure(
          ValidationFailure('Playlist was not found.'),
        );
      }
      final nextPinned = ((rows.first['is_pinned'] as num?)?.toInt() ?? 0) == 0;
      await db.update(
        'playlists',
        <String, Object?>{
          'is_pinned': nextPinned ? 1 : 0,
          'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
      );
      return Result.success(nextPinned);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to toggle pin on $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update playlist pin.', cause: error),
      );
    }
  }

  /// Toggles favorite status on a local playlist, keeping `playlists.is_favorite`
  /// and `favorites` (`entity_type = 'playlist'`) synchronized.
  Future<Result<bool>> toggleFavoritePlaylist(PlaylistSummary playlist) async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final nextFav = !playlist.isFavorite;
      await db.transaction((Transaction txn) async {
        await txn.update(
          'playlists',
          <String, Object?>{
            'is_favorite': nextFav ? 1 : 0,
            'updated_at_ms': nowMs,
          },
          where: 'id = ?',
          whereArgs: <Object?>[playlist.id],
        );
        if (nextFav) {
          await txn.insert('favorites', <String, Object?>{
            'entity_type': 'playlist',
            'entity_id': playlist.id,
            'title': playlist.name,
            'subtitle': '${playlist.trackCount} tracks',
            'artwork_url': playlist.artworkPath,
            'created_at_ms': nowMs,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          await txn.delete(
            'favorites',
            where: 'entity_type = ? AND entity_id = ?',
            whereArgs: <Object?>['playlist', playlist.id],
          );
        }
      });
      return Result.success(nextFav);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to toggle favorite on ${playlist.id}',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update playlist favorite.', cause: error),
      );
    }
  }

  /// Adds one or more [tracks] to [playlistId] without duplicating existing
  /// track IDs.
  Future<Result<int>> addTracksToPlaylist({
    required String playlistId,
    required List<Track> tracks,
  }) async {
    if (tracks.isEmpty) {
      return const Result.success(0);
    }
    try {
      final db = await _databaseHelper.database;
      final plRows = await db.query(
        'playlists',
        columns: const <String>['is_smart'],
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
        limit: 1,
      );
      if (plRows.isEmpty) {
        return const Result.failure(
          ValidationFailure('Target playlist no longer exists.'),
        );
      }
      if (((plRows.first['is_smart'] as num?)?.toInt() ?? 0) == 1) {
        return const Result.failure(
          ValidationFailure(
            'Tracks cannot be manually added to smart playlists.',
          ),
        );
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      var addedCount = 0;

      await db.transaction((Transaction txn) async {
        final maxRows = await txn.rawQuery(
          'SELECT COALESCE(MAX(position), -1) AS max_pos '
          'FROM playlist_tracks WHERE playlist_id = ?',
          <Object?>[playlistId],
        );
        var nextPos = ((maxRows.first['max_pos'] as num?)?.toInt() ?? -1) + 1;

        for (final track in tracks) {
          await DatabaseHelper.upsertTrackOnExecutor(
            txn,
            track.toSqliteRow(nowMs: nowMs),
          );
          final existing = await txn.query(
            'playlist_tracks',
            columns: const <String>['track_id'],
            where: 'playlist_id = ? AND track_id = ?',
            whereArgs: <Object?>[playlistId, track.id],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert('playlist_tracks', <String, Object?>{
              'playlist_id': playlistId,
              'track_id': track.id,
              'position': nextPos++,
              'added_at_ms': nowMs,
            });
            addedCount++;
          }
        }
        await txn.update(
          'playlists',
          <String, Object?>{'updated_at_ms': nowMs},
          where: 'id = ?',
          whereArgs: <Object?>[playlistId],
        );
      });
      return Result.success(addedCount);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to add tracks to $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not add tracks to playlist.', cause: error),
      );
    }
  }

  /// Removes [trackId] from [playlistId] and compacts remaining positions.
  Future<Result<void>> removeTrackFromPlaylist({
    required String playlistId,
    required String trackId,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((Transaction txn) async {
        await txn.delete(
          'playlist_tracks',
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: <Object?>[playlistId, trackId],
        );
        final remaining = await txn.query(
          'playlist_tracks',
          columns: const <String>['track_id'],
          where: 'playlist_id = ?',
          whereArgs: <Object?>[playlistId],
          orderBy: 'position ASC',
        );
        for (var i = 0; i < remaining.length; i++) {
          await txn.update(
            'playlist_tracks',
            <String, Object?>{'position': i},
            where: 'playlist_id = ? AND track_id = ?',
            whereArgs: <Object?>[playlistId, remaining[i]['track_id']],
          );
        }
        await txn.update(
          'playlists',
          <String, Object?>{'updated_at_ms': nowMs},
          where: 'id = ?',
          whereArgs: <Object?>[playlistId],
        );
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to remove track from $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not remove track from playlist.', cause: error),
      );
    }
  }

  /// Persists a reordered track list inside [playlistId] using Flutter's
  /// `onReorderItem` index convention (`newIndex` already adjusted).
  Future<Result<void>> reorderPlaylistTracks({
    required String playlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'playlist_tracks',
        columns: const <String>['track_id'],
        where: 'playlist_id = ?',
        whereArgs: <Object?>[playlistId],
        orderBy: 'position ASC',
      );
      if (oldIndex < 0 ||
          oldIndex >= rows.length ||
          newIndex < 0 ||
          newIndex >= rows.length) {
        return const Result.success(null);
      }

      final ids = rows
          .map((Map<String, Object?> r) => r['track_id'] as String)
          .toList();
      final moved = ids.removeAt(oldIndex);
      ids.insert(newIndex, moved);

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((Transaction txn) async {
        for (var i = 0; i < ids.length; i++) {
          await txn.update(
            'playlist_tracks',
            <String, Object?>{'position': i},
            where: 'playlist_id = ? AND track_id = ?',
            whereArgs: <Object?>[playlistId, ids[i]],
          );
        }
        await txn.update(
          'playlists',
          <String, Object?>{'updated_at_ms': nowMs},
          where: 'id = ?',
          whereArgs: <Object?>[playlistId],
        );
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to reorder playlist $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not reorder playlist tracks.', cause: error),
      );
    }
  }

  /// Deep-copies [sourcePlaylistId] (metadata + ordered tracks) into a new
  /// playlist.
  Future<Result<PlaylistSummary>> duplicatePlaylist(
    String sourcePlaylistId, {
    String? newName,
  }) async {
    final detailRes = await getPlaylistDetail(sourcePlaylistId);
    if (detailRes case FailureResult<PlaylistDetailBundle?>(:final failure)) {
      return Result.failure(failure);
    }
    final detail = detailRes.valueOrNull;
    if (detail == null) {
      return const Result.failure(
        ValidationFailure('Source playlist could not be found.'),
      );
    }
    final copyName = (newName != null && newName.trim().isNotEmpty)
        ? newName.trim()
        : '${detail.summary.name} (Copy)';
    return createPlaylist(
      name: copyName,
      description: detail.summary.description,
      artworkPath: detail.summary.artworkPath,
      collectionTag: detail.summary.collectionTag,
      initialTracks: detail.tracks,
    );
  }

  /// Filters [tracks] to locally playable offline audio files (`local` or
  /// `download` with existing file / `content://` URI).
  static List<Track> filterOfflineTracks(
    List<Track> tracks, {
    bool verifyFileExists = true,
  }) {
    return tracks
        .where((Track track) {
          if (track.sourceType != TrackSourceType.local &&
              track.sourceType != TrackSourceType.download) {
            return false;
          }
          final path = track.localPath;
          if (path == null || path.trim().isEmpty) {
            return false;
          }
          if (!verifyFileExists) {
            return true;
          }
          final uri = Uri.tryParse(path);
          if (uri != null && uri.scheme == 'content') {
            return true;
          }
          final filePath = uri != null && uri.scheme == 'file'
              ? PathUtils.fromUri(uri)
              : path;
          return File(filePath).existsSync();
        })
        .toList(growable: false);
  }

  /// Exports a playlist to an `#EXTM3U` M3U8 string inside `compute()`.
  Future<Result<String>> exportPlaylistM3u8(String playlistId) async {
    final detailRes = await getPlaylistDetail(playlistId);
    if (detailRes case FailureResult<PlaylistDetailBundle?>(:final failure)) {
      return Result.failure(failure);
    }
    final detail = detailRes.valueOrNull;
    if (detail == null) {
      return const Result.failure(ValidationFailure('Playlist not found.'));
    }
    final encoded = await compute(_encodeM3u8InIsolate, <String, Object?>{
      'name': detail.summary.name,
      'tracks': detail.tracks
          .map((Track t) => t.toJson())
          .toList(growable: false),
    });
    return Result.success(encoded);
  }

  /// Exports a playlist to formatted JSON inside `compute()`.
  Future<Result<String>> exportPlaylistJson(String playlistId) async {
    final detailRes = await getPlaylistDetail(playlistId);
    if (detailRes case FailureResult<PlaylistDetailBundle?>(:final failure)) {
      return Result.failure(failure);
    }
    final detail = detailRes.valueOrNull;
    if (detail == null) {
      return const Result.failure(ValidationFailure('Playlist not found.'));
    }
    final encoded =
        await compute(_encodePlaylistJsonInIsolate, <String, Object?>{
          'formatVersion': AppConstants.backupFormatVersion,
          'name': detail.summary.name,
          'description': detail.summary.description,
          'collectionTag': detail.summary.collectionTag,
          'tracks': detail.tracks
              .map((Track t) => t.toJson())
              .toList(growable: false),
        });
    return Result.success(encoded);
  }

  /// Parses an M3U8 or JSON playlist payload in `compute()` and saves it to
  /// SQLite.
  Future<Result<PlaylistSummary>> importPlaylistContent({
    required String content,
    required String fileName,
  }) async {
    final ext = PathUtils.extension(fileName);
    final fallbackName = PathUtils.withoutExtension(
      PathUtils.basename(fileName),
    );

    final ImportedPlaylistData parsed;
    try {
      if (ext == '.json') {
        parsed = await compute(_parsePlaylistJsonInIsolate, content);
      } else {
        parsed = await compute(_parseM3u8InIsolate, <String, Object?>{
          'content': content,
          'fallbackName': fallbackName,
        });
      }
    } on FormatException catch (error) {
      return Result.failure(ValidationFailure(error.message, cause: error));
    } catch (error) {
      return Result.failure(
        ValidationFailure('Could not parse playlist file.', cause: error),
      );
    }

    return createPlaylist(
      name: parsed.name,
      description: parsed.description,
      collectionTag: parsed.collectionTag,
      initialTracks: parsed.tracks,
    );
  }

  /// Exports all user/smart playlists and their tracks into a portable JSON
  /// backup in `compute()`.
  Future<Result<String>> exportPlaylistsBackupJson() async {
    try {
      final db = await _databaseHelper.database;
      final playlists = await db.query('playlists');
      final playlistTracks = await db.query('playlist_tracks');
      final tracks = await db.rawQuery('''
        SELECT DISTINCT t.*
        FROM tracks t
        INNER JOIN playlist_tracks pt ON pt.track_id = t.id
        ''');

      final jsonString =
          await compute(_encodePlaylistJsonInIsolate, <String, Object?>{
            'formatVersion': AppConstants.backupFormatVersion,
            'exportedAtMs': DateTime.now().toUtc().millisecondsSinceEpoch,
            'playlists': playlists,
            'playlistTracks': playlistTracks,
            'tracks': tracks,
          });
      return Result.success(jsonString);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to export playlists backup',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not export playlists backup.', cause: error),
      );
    }
  }

  /// Validates and restores a playlists backup JSON in `compute()` inside an
  /// SQLite transaction.
  Future<Result<int>> restorePlaylistsBackupJson(String jsonText) async {
    final Map<String, Object?> parsed;
    try {
      parsed = await compute(_parsePlaylistsBackupInIsolate, jsonText);
    } on FormatException catch (error) {
      return Result.failure(ValidationFailure(error.message, cause: error));
    } catch (error) {
      return Result.failure(
        ValidationFailure('Invalid playlist backup file.', cause: error),
      );
    }

    try {
      final db = await _databaseHelper.database;
      final playlists = parsed['playlists'] as List<Map<String, Object?>>;
      final playlistTracks =
          parsed['playlistTracks'] as List<Map<String, Object?>>;
      final tracks = parsed['tracks'] as List<Map<String, Object?>>;

      await db.transaction((Transaction txn) async {
        for (final trackRow in tracks) {
          await DatabaseHelper.upsertTrackOnExecutor(txn, trackRow);
        }
        for (final plRow in playlists) {
          await txn.insert(
            'playlists',
            plRow,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final ptRow in playlistTracks) {
          await txn.insert(
            'playlist_tracks',
            ptRow,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
      return Result.success(playlists.length);
    } catch (error, stack) {
      _logger.error(
        'Playlists',
        'Failed to restore playlists backup',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not restore playlists backup.', cause: error),
      );
    }
  }

  PlaylistSummary _summaryFromRow(Map<String, Object?> row) {
    SmartPlaylistRule? rule;
    final rawRule = row['smart_rule_json'] as String?;
    if (rawRule != null && rawRule.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRule);
        if (decoded is Map<String, Object?>) {
          rule = SmartPlaylistRule.fromJson(decoded);
        }
      } catch (_) {
        rule = null;
      }
    }

    return PlaylistSummary(
      id: row['id'] as String,
      name: row['name'] as String? ?? 'Untitled Playlist',
      description: row['description'] as String?,
      artworkPath: row['artwork_path'] as String?,
      isSmart: ((row['is_smart'] as num?)?.toInt() ?? 0) == 1,
      smartRule: rule,
      isFavorite: ((row['is_favorite'] as num?)?.toInt() ?? 0) == 1,
      isPinned: ((row['is_pinned'] as num?)?.toInt() ?? 0) == 1,
      collectionTag: row['collection_tag'] as String?,
      trackCount: (row['track_count'] as num?)?.toInt() ?? 0,
      totalDurationMs: (row['total_duration_ms'] as num?)?.toInt() ?? 0,
      createdAtMs: (row['created_at_ms'] as num?)?.toInt() ?? 0,
      updatedAtMs: (row['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }
}

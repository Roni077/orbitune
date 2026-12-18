import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/m3u_pls_parser.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/radio/domain/radio_models.dart';
import 'package:sqflite/sqflite.dart';

/// Repository managing custom/saved internet radio stations in SQLite
/// `radio_stations`, M3U/PLS playlist import & export, and optional zero-key
/// open directory discovery (`FEAT-14-01` .. `FEAT-14-12`).
final class RadioRepository {
  /// Creates a [RadioRepository].
  RadioRepository({
    required this._databaseHelper,
    required this._connectivityService,
    required this._logger,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final DatabaseHelper _databaseHelper;
  final NetworkConnectivityService _connectivityService;
  final AppLogger _logger;
  final http.Client _httpClient;

  /// Releases the underlying HTTP client.
  void dispose() {
    _httpClient.close();
  }

  /// Queries stored radio stations with optional [category], [favoritesOnly],
  /// and text [query] filters.
  Future<Result<List<RadioStation>>> getStations({
    String? category,
    bool favoritesOnly = false,
    String query = '',
  }) async {
    try {
      final db = await _databaseHelper.database;
      final clauses = <String>[];
      final args = <Object?>[];

      if (favoritesOnly) {
        clauses.add('is_favorite = 1');
      }
      if (category != null && category.trim().isNotEmpty) {
        clauses.add('LOWER(category) = ?');
        args.add(category.trim().toLowerCase());
      }
      final q = query.trim().toLowerCase();
      if (q.isNotEmpty) {
        clauses.add(
          '(LOWER(name) LIKE ? OR LOWER(COALESCE(category, \'\')) LIKE ? '
          'OR LOWER(COALESCE(country, \'\')) LIKE ? OR LOWER(COALESCE(codec, \'\')) LIKE ?)',
        );
        final pattern = '%$q%';
        args.addAll(<Object?>[pattern, pattern, pattern, pattern]);
      }

      final rows = await db.query(
        'radio_stations',
        where: clauses.isEmpty ? null : clauses.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: 'is_favorite DESC, created_at_ms DESC, LOWER(name) ASC',
      );
      return Result.success(
        rows.map(RadioStation.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'Radio',
        'Failed to query radio stations',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load radio stations.', cause: error),
      );
    }
  }

  /// Returns distinct sorted non-empty station categories.
  Future<List<String>> getCategories() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.rawQuery('''
        SELECT DISTINCT category
        FROM radio_stations
        WHERE category IS NOT NULL AND TRIM(category) != ''
        ORDER BY LOWER(category) ASC
        ''');
      return rows
          .map((Map<String, Object?> r) => r['category'])
          .whereType<String>()
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  /// Validates and saves a custom or directory [RadioStation].
  Future<Result<RadioStation>> addStation({
    required String name,
    required String streamUrl,
    String? category,
    String? artworkUrl,
    String? country,
    String? codec,
    int? bitrateKbps,
    bool isCustom = true,
  }) async {
    final trimmedName = name.trim();
    final trimmedUrl = streamUrl.trim();
    if (trimmedName.isEmpty) {
      return const Result.failure(
        ValidationFailure('Station name is required.'),
      );
    }
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null ||
        !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
      return const Result.failure(
        ValidationFailure('Enter a valid HTTP or HTTPS radio stream URL.'),
      );
    }

    final host = uri.host.toLowerCase();
    if (AppConstants.youtubeHosts.contains(host)) {
      return const Result.failure(
        ValidationFailure(
          'Use Orbitune search or URL resolver for streaming links rather than Internet Radio.',
        ),
      );
    }

    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final detectedCodec = StreamingFormatDetector.detectFromUri(uri);
      final station = RadioStation(
        id: 'st_${trimmedUrl.hashCode.abs()}_$nowMs',
        name: trimmedName,
        streamUrl: trimmedUrl,
        category: _nullIfEmpty(category),
        artworkUrl: _nullIfEmpty(artworkUrl),
        country: _nullIfEmpty(country),
        codec:
            _nullIfEmpty(codec) ??
            (detectedCodec == AudioCodec.unknown ? null : detectedCodec.name),
        bitrateKbps: bitrateKbps,
        isFavorite: false,
        isCustom: isCustom,
        createdAtMs: nowMs,
      );

      // Avoid duplicates by stream URL.
      final existing = await db.query(
        'radio_stations',
        where: 'stream_url = ?',
        whereArgs: <Object?>[trimmedUrl],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final updated = RadioStation.fromSqliteRow(existing.first).copyWith(
          name: trimmedName,
          category: _nullIfEmpty(category),
          artworkUrl: _nullIfEmpty(artworkUrl),
          country: _nullIfEmpty(country),
          codec: station.codec,
          bitrateKbps: bitrateKbps,
        );
        await db.update(
          'radio_stations',
          updated.toSqliteRow(),
          where: 'id = ?',
          whereArgs: <Object?>[updated.id],
        );
        return Result.success(updated);
      }

      await db.insert(
        'radio_stations',
        station.toSqliteRow(nowMs: nowMs),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return Result.success(station);
    } catch (error, stack) {
      _logger.error(
        'Radio',
        'Failed to save radio station',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save radio station.', cause: error),
      );
    }
  }

  /// Updates an existing [station] in SQLite `radio_stations`.
  Future<Result<RadioStation>> updateStation(RadioStation station) async {
    if (station.name.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure('Station name is required.'),
      );
    }
    final uri = Uri.tryParse(station.streamUrl.trim());
    if (uri == null ||
        !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
      return const Result.failure(
        ValidationFailure('Enter a valid HTTP or HTTPS radio stream URL.'),
      );
    }
    try {
      final db = await _databaseHelper.database;
      final cleaned = station.copyWith(
        name: station.name.trim(),
        streamUrl: station.streamUrl.trim(),
        category: _nullIfEmpty(station.category),
        artworkUrl: _nullIfEmpty(station.artworkUrl),
        country: _nullIfEmpty(station.country),
      );
      await db.update(
        'radio_stations',
        cleaned.toSqliteRow(),
        where: 'id = ?',
        whereArgs: <Object?>[cleaned.id],
      );
      return Result.success(cleaned);
    } catch (error, stack) {
      _logger.error(
        'Radio',
        'Failed to update radio station ${station.id}',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update radio station.', cause: error),
      );
    }
  }

  /// Deletes a station from SQLite `radio_stations` by [stationId].
  Future<Result<void>> deleteStation(String stationId) async {
    try {
      final db = await _databaseHelper.database;
      await db.delete(
        'radio_stations',
        where: 'id = ?',
        whereArgs: <Object?>[stationId],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Radio',
        'Failed to delete radio station $stationId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not remove radio station.', cause: error),
      );
    }
  }

  /// Toggles the favorite flag for [stationId] and returns the new flag.
  Future<Result<bool>> toggleFavorite(String stationId) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'radio_stations',
        columns: const <String>['is_favorite'],
        where: 'id = ?',
        whereArgs: <Object?>[stationId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return const Result.failure(
          ValidationFailure('Radio station no longer exists.'),
        );
      }
      final current = ((rows.first['is_favorite'] as num?)?.toInt() ?? 0) == 1;
      final next = !current;
      await db.update(
        'radio_stations',
        <String, Object?>{'is_favorite': next ? 1 : 0},
        where: 'id = ?',
        whereArgs: <Object?>[stationId],
      );
      return Result.success(next);
    } catch (error, stack) {
      _logger.error(
        'Radio',
        'Failed to toggle radio favorite',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update favorite station.', cause: error),
      );
    }
  }

  /// Parses M3U / M3U8 / PLS playlist [content] and imports valid stations.
  Future<Result<List<RadioStation>>> importPlaylistText(
    String content, {
    String? sourceUrl,
    String? fallbackName,
  }) async {
    final entries = M3uPlsParser.parse(
      content,
      sourceUrl: sourceUrl,
      fallbackName: fallbackName,
    );
    if (entries.isEmpty) {
      return const Result.failure(
        ValidationFailure(
          'No valid HTTP/HTTPS radio streams found in playlist.',
        ),
      );
    }

    final saved = <RadioStation>[];
    for (final entry in entries) {
      final res = await addStation(
        name: entry.name,
        streamUrl: entry.streamUrl,
        category: entry.category,
        artworkUrl: entry.artworkUrl,
        codec: entry.codec,
        isCustom: true,
      );
      if (res case Success<RadioStation>(:final value)) {
        saved.add(value);
      }
    }
    return Result.success(saved);
  }

  /// Fetches a remote M3U / M3U8 / PLS playlist URL and imports its stations.
  Future<Result<List<RadioStation>>> importPlaylistFromUrl(
    Uri url, {
    String? fallbackName,
  }) async {
    if (!StreamingFormatDetector.isSupportedRemoteScheme(url.scheme)) {
      return const Result.failure(
        ValidationFailure('Use an HTTP or HTTPS playlist URL.'),
      );
    }
    final connected = await _connectivityService.isConnected();
    if (!connected) {
      return const Result.failure(
        NetworkFailure(
          'Internet connection is required to fetch this playlist.',
          isOffline: true,
        ),
      );
    }

    try {
      final response = await _httpClient
          .get(url)
          .timeout(AppConstants.streamConnectTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Result.failure(
          NetworkFailure(
            'Server returned HTTP ${response.statusCode} while reading playlist.',
          ),
        );
      }
      return importPlaylistText(
        response.body,
        sourceUrl: url.toString(),
        fallbackName: fallbackName,
      );
    } catch (error) {
      return Result.failure(
        NetworkFailure('Could not download radio playlist.', cause: error),
      );
    }
  }

  /// Exports [stations] as a standard `#EXTM3U` playlist string.
  String exportStationsAsM3u(List<RadioStation> stations) {
    final buf = StringBuffer('#EXTM3U\n');
    for (final st in stations) {
      final attrs = <String>[
        if (st.artworkUrl != null && st.artworkUrl!.isNotEmpty)
          'tvg-logo="${st.artworkUrl}"',
        if (st.category != null && st.category!.isNotEmpty)
          'group-title="${st.category}"',
      ].join(' ');
      final attrPrefix = attrs.isEmpty ? '' : ' $attrs';
      buf
        ..writeln('#EXTINF:-1$attrPrefix,${st.name}')
        ..writeln(st.streamUrl);
    }
    return buf.toString();
  }

  /// Queries the zero-key open Radio Browser directory for live public
  /// stations matching [query] or [tag].
  Future<Result<List<RadioStation>>> searchOpenDirectory({
    String query = '',
    String? tag,
    int limit = 25,
  }) async {
    final connected = await _connectivityService.isConnected();
    if (!connected) {
      return const Result.failure(
        NetworkFailure(
          'Internet connection required to browse the open radio directory.',
          isOffline: true,
        ),
      );
    }

    try {
      final trimmed = query.trim();
      final trimmedTag = tag?.trim() ?? '';
      final uri = (trimmed.isEmpty && trimmedTag.isEmpty)
          ? Uri.parse(
              '${AppConstants.radioBrowserBaseUrl}/stations/topclick/$limit',
            ).replace(
              queryParameters: const <String, String>{'hidebroken': 'true'},
            )
          : Uri.parse(
              '${AppConstants.radioBrowserBaseUrl}/stations/search',
            ).replace(
              queryParameters: <String, String>{
                if (trimmed.isNotEmpty) 'name': trimmed,
                if (trimmedTag.isNotEmpty) 'tag': trimmedTag,
                'hidebroken': 'true',
                'order': 'clickcount',
                'reverse': 'true',
                'limit': limit.toString(),
              },
            );

      final response = await _httpClient
          .get(
            uri,
            headers: const <String, String>{
              'User-Agent': 'Orbitune/1.0',
              'Accept': 'application/json',
            },
          )
          .timeout(AppConstants.streamConnectTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Result.failure(
          NetworkFailure(
            'Open radio directory returned HTTP ${response.statusCode}.',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List<Object?>) {
        return const Result.success(<RadioStation>[]);
      }

      final results = <RadioStation>[];
      for (final item in decoded) {
        if (item is! Map<String, Object?>) continue;
        final name = (item['name'] as String?)?.trim() ?? '';
        final url =
            ((item['url_resolved'] as String?) ?? (item['url'] as String?))
                ?.trim() ??
            '';
        final parsedUri = Uri.tryParse(url);
        if (name.isEmpty ||
            parsedUri == null ||
            !StreamingFormatDetector.isSupportedRemoteScheme(
              parsedUri.scheme,
            )) {
          continue;
        }
        final tags = (item['tags'] as String?)
            ?.split(',')
            .map((String s) => s.trim())
            .where((String s) => s.isNotEmpty)
            .toList(growable: false);
        final rawId =
            (item['stationuuid'] as String?) ?? url.hashCode.toString();
        results.add(
          RadioStation(
            id: rawId,
            name: name,
            streamUrl: url,
            category: (tags != null && tags.isNotEmpty) ? tags.first : null,
            artworkUrl: _nullIfEmpty(item['favicon'] as String?),
            country: _nullIfEmpty(item['country'] as String?),
            codec: _nullIfEmpty((item['codec'] as String?)?.toLowerCase()),
            bitrateKbps: (item['bitrate'] as num?)?.toInt(),
            isCustom: false,
          ),
        );
      }
      return Result.success(results);
    } catch (error) {
      return Result.failure(
        NetworkFailure('Could not reach open radio directory.', cause: error),
      );
    }
  }

  static String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

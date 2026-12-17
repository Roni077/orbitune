import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/playlists/data/playlist_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('PlaylistRepository & SQLite v2 migration', () {
    late Directory tempDir;
    late DatabaseHelper dbHelper;
    late PlaylistRepository repo;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_pl_test_');
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      repo = PlaylistRepository(
        databaseHelper: dbHelper,
        logger: logger,
        supportDirectoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      await dbHelper.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    const trackA = Track(
      id: 'tr_a',
      sourceType: TrackSourceType.directUrl,
      title: 'Solaris',
      artist: 'Nova',
      durationMs: 180000,
      streamUri: 'https://example.com/a.mp3',
      isDownloadable: true,
    );
    const trackB = Track(
      id: 'tr_b',
      sourceType: TrackSourceType.local,
      title: 'Driftwood',
      artist: 'Echo',
      durationMs: 240000,
      localPath: '/tmp/nonexistent_b.mp3',
    );
    const trackC = Track(
      id: 'tr_c',
      sourceType: TrackSourceType.youtubeMusic,
      title: 'Nightline',
      artist: 'Prism',
      durationMs: 200000,
    );

    test(
      'upgrades v1 schema to v2 with is_pinned and collection_tag',
      () async {
        final migDir = Directory.systemTemp.createTempSync('orbitune_v1v2_');
        final dbPath = PathUtils.join(migDir.path, 'v1v2.db');
        try {
          final v1 = DatabaseHelper(
            logger: AppLogger(),
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: dbPath,
            schemaVersion: 1,
          );
          await v1.database;
          await v1.close();

          final v2 = DatabaseHelper(
            logger: AppLogger(),
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: dbPath,
            schemaVersion: 2,
          );
          final upgraded = await v2.database;
          final cols = await upgraded.rawQuery('PRAGMA table_info(playlists)');
          final colNames = cols.map((row) => row['name'] as String).toSet();
          expect(
            colNames,
            containsAll(<String>['is_pinned', 'collection_tag']),
          );
          await v2.close();
        } finally {
          migDir.deleteSync(recursive: true);
        }
      },
    );

    test(
      'supports CRUD, reorder, remove, artwork, pin, favorite, duplicate, and smart rules',
      () async {
        final created = await repo.createPlaylist(
          name: 'Chill Mix',
          description: 'Evening vibes',
          collectionTag: 'Focus',
          initialTracks: const <Track>[trackA, trackB, trackC],
        );
        expect(created.isSuccess, isTrue);
        final pl = created.valueOrNull!;
        expect(pl.trackCount, 3);
        expect(pl.collectionTag, 'Focus');

        // Reorder first track to end (`onReorderItem` convention: 0 -> 2).
        await repo.reorderPlaylistTracks(
          playlistId: pl.id,
          oldIndex: 0,
          newIndex: 2,
        );
        var detail = (await repo.getPlaylistDetail(pl.id)).valueOrNull!;
        expect(detail.tracks.map((t) => t.id).toList(), <String>[
          'tr_b',
          'tr_c',
          'tr_a',
        ]);

        // Remove middle track.
        await repo.removeTrackFromPlaylist(playlistId: pl.id, trackId: 'tr_c');
        detail = (await repo.getPlaylistDetail(pl.id)).valueOrNull!;
        expect(detail.tracks.map((t) => t.id).toList(), <String>[
          'tr_b',
          'tr_a',
        ]);

        // Rename, update description & custom artwork.
        final srcArt = File(PathUtils.join(tempDir.path, 'cover.png'));
        srcArt.writeAsBytesSync(<int>[137, 80, 78, 71]);
        final artRes = await repo.setCustomArtwork(
          playlistId: pl.id,
          sourceImagePath: srcArt.path,
        );
        expect(artRes.isSuccess, isTrue);
        expect(File(artRes.valueOrNull!).existsSync(), isTrue);

        await repo.updatePlaylist(
          playlistId: pl.id,
          name: 'Deep Focus',
          description: 'Updated notes',
        );

        // Pin & Favorite toggle.
        final pinRes = await repo.togglePinned(pl.id);
        expect(pinRes.valueOrNull, isTrue);
        final favRes = await repo.toggleFavoritePlaylist(
          (await repo.getPlaylistDetail(pl.id)).valueOrNull!.summary,
        );
        expect(favRes.valueOrNull, isTrue);

        // Duplicate playlist.
        final dupRes = await repo.duplicatePlaylist(pl.id);
        expect(dupRes.isSuccess, isTrue);
        final dupDetail = (await repo.getPlaylistDetail(
          dupRes.valueOrNull!.id,
        )).valueOrNull!;
        expect(dupDetail.summary.name, 'Deep Focus (Copy)');
        expect(dupDetail.tracks.length, 2);

        // Smart playlists (`ensureBuiltInSmartPlaylists` + evaluation).
        await dbHelper.recordTrackPlay(
          trackId: 'tr_a',
          playedAtMs: DateTime.now().millisecondsSinceEpoch,
          durationPlayedMs: 45000,
          completed: false,
        );
        await repo.ensureBuiltInSmartPlaylists();
        final allPlaylists = (await repo.listPlaylists()).valueOrNull!;
        expect(allPlaylists.any((p) => p.id == 'smart_most_played'), isTrue);

        final mostPlayedDetail = (await repo.getPlaylistDetail(
          'smart_most_played',
        )).valueOrNull!;
        expect(mostPlayedDetail.tracks.map((t) => t.id), contains('tr_a'));

        // Offline track filtering (`FEAT-13-13`).
        final offlineFile = File(PathUtils.join(tempDir.path, 'offline.mp3'))
          ..writeAsBytesSync(<int>[1, 2, 3]);
        final offlineTrack = trackB.copyWith(localPath: offlineFile.path);
        final filtered = PlaylistRepository.filterOfflineTracks(<Track>[
          trackA,
          offlineTrack,
          trackC,
        ]);
        expect(filtered.map((t) => t.id).toList(), <String>['tr_b']);

        // Delete original playlist.
        await repo.deletePlaylist(pl.id);
        expect((await repo.getPlaylistDetail(pl.id)).valueOrNull, isNull);
      },
    );

    test(
      'exports and imports M3U8, JSON, and full playlist backups via compute()',
      () async {
        final pl = (await repo.createPlaylist(
          name: 'Portable Mix',
          description: 'Exportable list',
          collectionTag: 'Roadtrip',
          initialTracks: const <Track>[trackA, trackC],
        )).valueOrNull!;

        final m3u8 = (await repo.exportPlaylistM3u8(pl.id)).valueOrNull!;
        expect(m3u8, contains('#EXTM3U'));
        expect(m3u8, contains('#PLAYLIST:Portable Mix'));
        expect(m3u8, contains('https://example.com/a.mp3'));

        final importedM3u = (await repo.importPlaylistContent(
          content: m3u8,
          fileName: 'portable.m3u8',
        )).valueOrNull!;
        expect(importedM3u.name, 'Portable Mix');
        expect(importedM3u.trackCount, 2);

        final jsonExport = (await repo.exportPlaylistJson(pl.id)).valueOrNull!;
        final importedJson = (await repo.importPlaylistContent(
          content: jsonExport,
          fileName: 'portable.json',
        )).valueOrNull!;
        expect(importedJson.collectionTag, 'Roadtrip');
        expect(importedJson.trackCount, 2);

        // Full playlist backup & restore.
        final backupJson =
            (await repo.exportPlaylistsBackupJson()).valueOrNull!;
        await repo.deletePlaylist(pl.id);
        await repo.deletePlaylist(importedM3u.id);
        await repo.deletePlaylist(importedJson.id);
        expect((await repo.listPlaylists()).valueOrNull!, isEmpty);

        final restoredCount = (await repo.restorePlaylistsBackupJson(
          backupJson,
        )).valueOrNull!;
        expect(restoredCount, 3);
        expect((await repo.listPlaylists()).valueOrNull!.length, 3);
      },
    );
  });
}

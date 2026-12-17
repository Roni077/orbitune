import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/library/data/library_repository.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('LibraryRepository & Play Count Threshold', () {
    late DatabaseHelper dbHelper;
    late QueuePersistenceRepository persistence;
    late LibraryRepository libraryRepo;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      persistence = QueuePersistenceRepository(
        databaseHelper: dbHelper,
        logger: logger,
      );
      libraryRepo = LibraryRepository(databaseHelper: dbHelper, logger: logger);
    });

    tearDown(() => dbHelper.close());

    const onlineTrack = Track(
      id: 'lib_yt_1',
      sourceType: TrackSourceType.youtubeMusic,
      title: 'Aurora',
      artist: 'Luna',
      album: 'Skies',
      durationMs: 180000,
    );
    const localTrack = Track(
      id: 'lib_loc_1',
      sourceType: TrackSourceType.local,
      title: 'Acoustic Morning',
      artist: 'Breeze',
      durationMs: 40000,
      localPath: '/music/acoustic.mp3',
    );
    const downloadTrack = Track(
      id: 'lib_dl_1',
      sourceType: TrackSourceType.download,
      title: 'Zephyr',
      artist: 'Horizon',
      durationMs: 220000,
      localPath: '/downloads/zephyr.mp3',
      isDownloadable: true,
    );

    test(
      'enforces >=30s or >=50% listen threshold for play_count and tracks history',
      () async {
        // Short skip (<30s and <50%) logs history without incrementing play_count.
        await persistence.recordTrackPlay(
          onlineTrack,
          durationPlayedMs: 5000,
          completed: false,
        );
        var trackRow = (await dbHelper.getTrackById(onlineTrack.id))!;
        expect(trackRow['play_count'], 0);

        // Crossing 30s threshold qualifies and increments play_count once.
        await persistence.markTrackPlayQualified(
          onlineTrack,
          durationPlayedMs: 31000,
          completed: false,
        );
        trackRow = (await dbHelper.getTrackById(onlineTrack.id))!;
        expect(trackRow['play_count'], 1);

        // Crossing >= 50% on a 40s track (20s) qualifies even below 30s.
        await persistence.recordTrackPlay(
          localTrack,
          durationPlayedMs: 0,
          completed: false,
        );
        await persistence.markTrackPlayQualified(
          localTrack,
          durationPlayedMs: 21000,
          completed: false,
        );
        final localRow = (await dbHelper.getTrackById(localTrack.id))!;
        expect(localRow['play_count'], 1);

        final history = (await libraryRepo.getListeningHistory()).valueOrNull!;
        expect(history.length, 2);
        expect(history.first.track.id, localTrack.id);

        await libraryRepo.deleteHistoryEntry(history.first.historyId);
        expect(
          (await libraryRepo.getListeningHistory()).valueOrNull!.length,
          1,
        );

        final mostPlayed =
            (await libraryRepo.getMostPlayedTracks()).valueOrNull!;
        expect(mostPlayed.length, 2);

        await libraryRepo.clearListeningHistory();
        expect((await libraryRepo.getListeningHistory()).valueOrNull!, isEmpty);
        expect((await libraryRepo.getMostPlayedTracks()).valueOrNull!, isEmpty);
      },
    );

    test(
      'filters and sorts library tracks across online, local, and downloaded sources',
      () async {
        await dbHelper.upsertTrack(onlineTrack.toSqliteRow(nowMs: 100));
        await dbHelper.upsertTrack(localTrack.toSqliteRow(nowMs: 200));
        await dbHelper.upsertTrack(downloadTrack.toSqliteRow(nowMs: 300));

        final all = (await libraryRepo.getLibraryTracks()).valueOrNull!;
        expect(all.length, 3);

        final onlineOnly = (await libraryRepo.getLibraryTracks(
          filter: LibrarySourceFilter.online,
        )).valueOrNull!;
        expect(onlineOnly.map((t) => t.id).toList(), <String>['lib_yt_1']);

        final localOnly = (await libraryRepo.getLibraryTracks(
          filter: LibrarySourceFilter.local,
        )).valueOrNull!;
        expect(localOnly.map((t) => t.id).toList(), <String>['lib_loc_1']);

        final dlOnly = (await libraryRepo.getLibraryTracks(
          filter: LibrarySourceFilter.downloaded,
        )).valueOrNull!;
        expect(dlOnly.map((t) => t.id).toList(), <String>['lib_dl_1']);

        final sortedTitle = (await libraryRepo.getLibraryTracks(
          sort: LibraryTrackSort.title,
        )).valueOrNull!;
        expect(sortedTitle.map((t) => t.title).toList(), <String>[
          'Acoustic Morning',
          'Aurora',
          'Zephyr',
        ]);

        final queryFiltered = (await libraryRepo.getLibraryTracks(
          query: 'horizon',
        )).valueOrNull!;
        expect(queryFiltered.map((t) => t.id).toList(), <String>['lib_dl_1']);
      },
    );

    test(
      'loads favorites across songs, local_song, artists, albums, and playlists',
      () async {
        await persistence.toggleFavoriteSong(onlineTrack);
        await persistence.toggleFavoriteSong(localTrack);
        await dbHelper.toggleFavoriteEntity(
          entityType: 'artist',
          entityId: 'art_1',
          title: 'Luna',
        );
        await dbHelper.toggleFavoriteEntity(
          entityType: 'album',
          entityId: 'alb_1',
          title: 'Skies',
        );
        await dbHelper.toggleFavoriteEntity(
          entityType: 'playlist',
          entityId: 'pl_1',
          title: 'Starlight',
        );

        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.songs,
          )).valueOrNull!.map((e) => e.entityId),
          contains('lib_yt_1'),
        );
        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.localSongs,
          )).valueOrNull!.map((e) => e.entityId),
          contains('lib_loc_1'),
        );
        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.artists,
          )).valueOrNull!.length,
          1,
        );
        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.albums,
          )).valueOrNull!.length,
          1,
        );
        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.playlists,
          )).valueOrNull!.length,
          1,
        );

        await libraryRepo.removeFavorite(
          entityType: 'local_song',
          entityId: 'lib_loc_1',
        );
        expect(
          (await libraryRepo.getFavorites(
            FavoriteCategory.localSongs,
          )).valueOrNull!,
          isEmpty,
        );
      },
    );
  });
}

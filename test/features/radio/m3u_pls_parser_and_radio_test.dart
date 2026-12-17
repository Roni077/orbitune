import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/m3u_pls_parser.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/radio/data/radio_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('M3uPlsParser', () {
    test('parses M3U with EXTINF attributes and EXTGRP categories', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-logo="https://cdn.example.org/jazz.png" group-title="Jazz",Smooth Jazz FM
https://streams.example.org/jazz.mp3
#EXTGRP:Chill
#EXTINF:-1,Ambient Pulse
https://streams.example.org/ambient.aac
''';
      final entries = M3uPlsParser.parse(m3u);
      expect(entries, hasLength(2));
      expect(entries[0].name, 'Smooth Jazz FM');
      expect(entries[0].category, 'Jazz');
      expect(entries[0].artworkUrl, 'https://cdn.example.org/jazz.png');
      expect(entries[0].codec, 'mp3');
      expect(entries[1].category, 'Chill');
      expect(entries[1].codec, 'aac');
    });

    test('treats HLS .m3u8 media manifest as a single live stream', () {
      const hlsManifest = '''
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-TARGETDURATION:6
#EXTINF:6.0,
segment001.ts
''';
      final entries = M3uPlsParser.parse(
        hlsManifest,
        sourceUrl: 'https://live.example.org/radio/master.m3u8',
        fallbackName: 'Orbit Live HLS',
      );
      expect(entries, hasLength(1));
      expect(entries.first.name, 'Orbit Live HLS');
      expect(
        entries.first.streamUrl,
        'https://live.example.org/radio/master.m3u8',
      );
      expect(entries.first.codec, 'hls');
    });

    test('parses PLS INI playlist entries cleanly', () {
      const pls = '''
[playlist]
NumberOfEntries=2
File1=https://radio.example.org/rock.ogg
Title1=Classic Rock Radio
Length1=-1
File2=http://radio.example.org/news.mp3
Title2=World News
''';
      final entries = M3uPlsParser.parse(pls);
      expect(entries, hasLength(2));
      expect(entries[0].name, 'Classic Rock Radio');
      expect(entries[0].streamUrl, 'https://radio.example.org/rock.ogg');
      expect(entries[0].codec, 'ogg');
      expect(entries[1].name, 'World News');
    });
  });

  group('RadioRepository', () {
    late DatabaseHelper dbHelper;

    setUp(() {
      dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test(
      'supports CRUD, favorites, categories, search, M3U import/export, and Track mapping',
      () async {
        final repo = RadioRepository(
          databaseHelper: dbHelper,
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.none,
            ],
          ),
          logger: AppLogger(),
        );

        final addRes = await repo.addStation(
          name: 'Deep Space Radio',
          streamUrl: 'https://ice.example.org/space.mp3',
          category: 'Ambient',
          country: 'DE',
        );
        expect(addRes.isSuccess, isTrue);
        final station = addRes.valueOrNull!;
        final track = station.toTrack();
        expect(track.sourceType, TrackSourceType.radio);
        expect(track.isLiveStream, isTrue);
        expect(track.canDownload, isFalse);
        expect(track.streamUri, 'https://ice.example.org/space.mp3');

        // Toggle favorite & search filter
        final favRes = await repo.toggleFavorite(station.id);
        expect(favRes.valueOrNull, isTrue);

        final favList = await repo.getStations(favoritesOnly: true);
        expect(favList.valueOrNull, hasLength(1));

        final searchList = await repo.getStations(query: 'space');
        expect(searchList.valueOrNull, hasLength(1));

        final cats = await repo.getCategories();
        expect(cats, contains('Ambient'));

        // Export M3U and import PLS
        final exported = repo.exportStationsAsM3u(favList.valueOrNull!);
        expect(
          exported,
          contains('#EXTINF:-1 group-title="Ambient",Deep Space Radio'),
        );

        final imported = await repo.importPlaylistText('''
[playlist]
File1=https://stream.example.org/lofi.aac
Title1=Lo-Fi Study
''');
        expect(imported.valueOrNull, hasLength(1));

        final delRes = await repo.deleteStation(station.id);
        expect(delRes.isSuccess, isTrue);
      },
    );

    test('queries open Radio Browser directory when online', () async {
      final mockClient = MockClient((http.Request req) async {
        if (req.url.path.contains('/stations/search')) {
          return http.Response(
            jsonEncode(<Map<String, Object?>>[
              <String, Object?>{
                'stationuuid': 'rb-1',
                'name': 'Open Jazz',
                'url_resolved': 'https://jazz.example.org/live.mp3',
                'tags': 'jazz,chill',
                'country': 'France',
                'codec': 'MP3',
                'bitrate': 192,
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      });

      final repo = RadioRepository(
        databaseHelper: dbHelper,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.wifi,
          ],
        ),
        logger: AppLogger(),
        httpClient: mockClient,
      );

      final res = await repo.searchOpenDirectory(query: 'jazz');
      expect(res.isSuccess, isTrue);
      final list = res.valueOrNull!;
      expect(list, hasLength(1));
      expect(list.first.name, 'Open Jazz');
      expect(list.first.category, 'jazz');
      expect(list.first.bitrateKbps, 192);
    });
  });
}

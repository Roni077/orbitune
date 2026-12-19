import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/search/presentation/search_providers.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockYouTubeMusicRepository extends Mock
    implements YouTubeMusicRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
    registerFallbackValue(YtmSearchFilter.all);
    registerFallbackValue(YtmSearchScope.keyword);
  });

  group('SearchNotifier', () {
    late DatabaseHelper dbHelper;
    late _MockYouTubeMusicRepository mockRepo;
    late ProviderContainer container;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      mockRepo = _MockYouTubeMusicRepository();

      when(() => mockRepo.resolveUrl(any())).thenAnswer((Invocation inv) {
        final uri = inv.positionalArguments.first as Uri;
        if (uri.host.contains('youtube.com') &&
            uri.queryParameters['v'] != null) {
          final id = uri.queryParameters['v']!;
          return Result.success(
            YtmUrlTarget(
              kind: YtmUrlTargetKind.song,
              id: id,
              routePath: '/song/$id',
            ),
          );
        }
        return const Result.failure(ValidationFailure('Invalid URL'));
      });

      container = ProviderContainer(
        overrides: [
          databaseHelperProvider.overrideWithValue(dbHelper),
          youtubeMusicRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await dbHelper.close();
    });

    test(
      'debounces instant search, detects YouTube URLs, filters, sorts, and persists search history',
      () async {
        when(() => mockRepo.getSearchSuggestions('synth')).thenAnswer(
          (_) async => const Result.success(<String>['synthwave', 'synth pop']),
        );
        when(
          () => mockRepo.search(
            'synth',
            filter: any(named: 'filter'),
            scope: any(named: 'scope'),
          ),
        ).thenAnswer(
          (_) async => const Result.success(
            YtmSearchResults(
              query: 'synth',
              allItems: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 's1',
                  kind: YtmItemKind.song,
                  title: 'Zebra Pulse',
                  subtitle: 'Beta Artist',
                  durationMs: 240000,
                ),
                YtmDiscoveryItem(
                  id: 's2',
                  kind: YtmItemKind.song,
                  title: 'Alpha Wave',
                  subtitle: 'Gamma Artist',
                  durationMs: 120000,
                ),
                YtmDiscoveryItem(
                  id: 'a1',
                  kind: YtmItemKind.artist,
                  title: 'Alpha Synth',
                  subtitle: 'Artist',
                ),
              ],
              songs: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 's1',
                  kind: YtmItemKind.song,
                  title: 'Zebra Pulse',
                  subtitle: 'Beta Artist',
                  durationMs: 240000,
                ),
                YtmDiscoveryItem(
                  id: 's2',
                  kind: YtmItemKind.song,
                  title: 'Alpha Wave',
                  subtitle: 'Gamma Artist',
                  durationMs: 120000,
                ),
              ],
              artists: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'a1',
                  kind: YtmItemKind.artist,
                  title: 'Alpha Synth',
                  subtitle: 'Artist',
                ),
              ],
            ),
          ),
        );

        final notifier = container.read(searchNotifierProvider.notifier);
        await notifier.loadRecentSearches();

        // URL detection fires immediately without waiting for debounce.
        notifier.onQueryChanged('https://music.youtube.com/watch?v=testVid99');
        expect(
          container.read(searchNotifierProvider).detectedUrlTarget?.routePath,
          '/song/testVid99',
        );

        // Debounced instant search fires after 300ms.
        notifier.onQueryChanged('synth');
        for (
          var i = 0;
          i < 30 && container.read(searchNotifierProvider).suggestions.isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }

        var state = container.read(searchNotifierProvider);
        expect(state.suggestions, contains('synthwave'));
        expect(state.visibleItems.length, 3);

        // Submit saves to SQLite search_history.
        await notifier.submitSearch('synth');
        state = container.read(searchNotifierProvider);
        expect(state.recentSearches, contains('synth'));

        // Filter to songs + sort by title A-Z.
        await notifier.setFilter(YtmSearchFilter.songs);
        notifier.setSortOrder(YtmSortOrder.titleAsc);
        state = container.read(searchNotifierProvider);
        expect(
          state.visibleItems.map((YtmDiscoveryItem i) => i.title),
          equals(<String>['Alpha Wave', 'Zebra Pulse']),
        );

        // Sort by duration descending.
        notifier.setSortOrder(YtmSortOrder.durationDesc);
        expect(
          container.read(searchNotifierProvider).visibleItems.first.id,
          's1',
        );

        // Clear search history removes SQLite rows.
        await notifier.clearSearchHistory();
        expect(container.read(searchNotifierProvider).recentSearches, isEmpty);
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_shell_scaffold.dart';
import 'package:orbitune/features/details/presentation/album_details_screen.dart';
import 'package:orbitune/features/details/presentation/artist_details_screen.dart';
import 'package:orbitune/features/details/presentation/playlist_details_screen.dart';
import 'package:orbitune/features/details/presentation/song_details_screen.dart';
import 'package:orbitune/features/downloads/presentation/downloads_screen.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_screen.dart';
import 'package:orbitune/features/home/presentation/explore_screen.dart';
import 'package:orbitune/features/home/presentation/home_screen.dart';
import 'package:orbitune/features/library/presentation/favorites_screen.dart';
import 'package:orbitune/features/library/presentation/listening_history_screen.dart';
import 'package:orbitune/features/library/presentation/music_library_screen.dart';
import 'package:orbitune/features/local_music/presentation/local_music_screen.dart';
import 'package:orbitune/features/lyrics/presentation/lyrics_screen.dart';
import 'package:orbitune/features/onboarding/presentation/onboarding_screen.dart';
import 'package:orbitune/features/onboarding/presentation/splash_screen.dart';
import 'package:orbitune/features/player/presentation/now_playing_screen.dart';
import 'package:orbitune/features/player/presentation/queue_screen.dart';
import 'package:orbitune/features/player/presentation/widgets/orbitune_mini_player.dart';
import 'package:orbitune/features/radio/presentation/internet_radio_screen.dart';
import 'package:orbitune/features/search/presentation/search_results_screen.dart';
import 'package:orbitune/features/search/presentation/search_screen.dart';
import 'package:orbitune/features/settings/presentation/about_screen.dart';
import 'package:orbitune/features/settings/presentation/licenses_screen.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/settings/presentation/settings_screen.dart';
import 'package:orbitune/features/settings/presentation/settings_subscreens.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';

/// Creates the application [GoRouter] wired with all 23 routes and deep links.
GoRouter createAppRouter(
  WidgetRef ref, {
  String initialLocation = AppRoutes.splash,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'orbituneRootNavigator',
  );
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    redirect: (BuildContext context, GoRouterState state) {
      final deepLinkRoute = AppRoutes.resolveDeepLink(state.uri);
      if (deepLinkRoute != null && deepLinkRoute != state.uri.path) {
        return deepLinkRoute;
      }

      final completed = ref.read(settingsProvider).onboardingCompleted;
      final path = state.uri.path;
      if (completed && path == AppRoutes.onboarding) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _buildFadePage(
              context: context,
              state: state,
              child: const SplashScreen(),
            ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _buildFadePage(
              context: context,
              state: state,
              child: const OnboardingScreen(),
            ),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) => OrbituneShellScaffold(
              navigationShell: navigationShell,
              miniPlayer: const OrbituneMiniPlayer(),
            ),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (BuildContext context, GoRouterState state) =>
                    const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.explore,
                builder: (BuildContext context, GoRouterState state) =>
                    const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.search,
                builder: (BuildContext context, GoRouterState state) =>
                    const SearchScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'results',
                    builder: (BuildContext context, GoRouterState state) {
                      final query = state.uri.queryParameters['q'] ?? '';
                      final filterParam = state.uri.queryParameters['filter'];
                      final scopeParam = state.uri.queryParameters['scope'];
                      final filter = YtmSearchFilter.values.firstWhere(
                        (YtmSearchFilter e) => e.name == filterParam,
                        orElse: () => YtmSearchFilter.all,
                      );
                      final scope = YtmSearchScope.values.firstWhere(
                        (YtmSearchScope e) => e.name == scopeParam,
                        orElse: () => YtmSearchScope.keyword,
                      );
                      return SearchResultsScreen(
                        query: query,
                        initialFilter: filter,
                        initialScope: scope,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.library,
                builder: (BuildContext context, GoRouterState state) =>
                    const MusicLibraryScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.nowPlaying,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _buildFadePage(
              context: context,
              state: state,
              child: const NowPlayingScreen(),
            ),
      ),
      GoRoute(
        path: AppRoutes.queue,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const QueueScreen(),
      ),
      GoRoute(
        path: AppRoutes.songDetailsPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            SongDetailsScreen(
              songId: Uri.decodeComponent(state.pathParameters['id'] ?? ''),
            ),
      ),
      GoRoute(
        path: AppRoutes.artistDetailsPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            ArtistDetailsScreen(
              artistId: Uri.decodeComponent(state.pathParameters['id'] ?? ''),
            ),
      ),
      GoRoute(
        path: AppRoutes.albumDetailsPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            AlbumDetailsScreen(
              albumId: Uri.decodeComponent(state.pathParameters['id'] ?? ''),
            ),
      ),
      GoRoute(
        path: AppRoutes.playlistDetailsPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            PlaylistDetailsScreen(
              playlistId: Uri.decodeComponent(state.pathParameters['id'] ?? ''),
            ),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const FavoritesScreen(),
      ),
      GoRoute(
        path: AppRoutes.localMusic,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const LocalMusicScreen(),
      ),
      GoRoute(
        path: AppRoutes.history,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const ListeningHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.downloads,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const DownloadsScreen(),
      ),
      GoRoute(
        path: AppRoutes.lyrics,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const LyricsScreen(),
      ),
      GoRoute(
        path: AppRoutes.equalizer,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const EqualizerScreen(),
      ),
      GoRoute(
        path: AppRoutes.radio,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const InternetRadioScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'appearance',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsAppearanceScreen(),
          ),
          GoRoute(
            path: 'playback',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsPlaybackScreen(),
          ),
          GoRoute(
            path: 'network',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsNetworkScreen(),
          ),
          GoRoute(
            path: 'downloads',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsDownloadsScreen(),
          ),
          GoRoute(
            path: 'library',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsLibraryScreen(),
          ),
          GoRoute(
            path: 'storage',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsStorageScreen(),
          ),
          GoRoute(
            path: 'about',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const AboutScreen(),
          ),
          GoRoute(
            path: 'licenses',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) =>
                const LicensesScreen(),
          ),
        ],
      ),
    ],
  );
}

CustomTransitionPage<void> _buildFadePage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final duration = OrbituneDurations.resolve(context, OrbituneDurations.route);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          if (duration == Duration.zero) {
            return child;
          }
          return FadeTransition(opacity: animation, child: child);
        },
  );
}

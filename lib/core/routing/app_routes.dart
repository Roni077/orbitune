import 'package:orbitune/core/constants/app_constants.dart';

/// Canonical route paths and deep-link helpers covering all 23 Orbitune screens.
abstract final class AppRoutes {
  /// #1 Splash route.
  static const String splash = '/splash';

  /// #2 Onboarding route.
  static const String onboarding = '/onboarding';

  /// #3 Home tab root route.
  static const String home = '/home';

  /// #4 Explore tab root route.
  static const String explore = '/explore';

  /// #5 Search tab root route.
  static const String search = '/search';

  /// #6 Search results subroute.
  static const String searchResults = '/search/results';

  /// #7 Song details route pattern.
  static const String songDetailsPattern = '/song/:id';

  /// #8 Artist details route pattern.
  static const String artistDetailsPattern = '/artist/:id';

  /// #9 Album details route pattern.
  static const String albumDetailsPattern = '/album/:id';

  /// #10 Playlist details route pattern.
  static const String playlistDetailsPattern = '/playlist/:id';

  /// #11 Full-screen Now Playing route.
  static const String nowPlaying = '/now-playing';

  /// #12 Playback Queue route.
  static const String queue = '/queue';

  /// #13 Favorites route.
  static const String favorites = '/favorites';

  /// #14 Music Library tab root route.
  static const String library = '/library';

  /// #15 Local Music route.
  static const String localMusic = '/local';

  /// #16 Listening History route.
  static const String history = '/history';

  /// #17 Downloads route.
  static const String downloads = '/downloads';

  /// #18 Lyrics route.
  static const String lyrics = '/lyrics';

  /// #19 Equalizer route.
  static const String equalizer = '/equalizer';

  /// #20 Internet Radio route.
  static const String radio = '/radio';

  /// #21 Settings hub route.
  static const String settings = '/settings';

  /// Nested Settings: Appearance.
  static const String settingsAppearance = '/settings/appearance';

  /// Nested Settings: Playback & Audio.
  static const String settingsPlayback = '/settings/playback';

  /// Nested Settings: Network & Streaming.
  static const String settingsNetwork = '/settings/network';

  /// Nested Settings: Downloads.
  static const String settingsDownloads = '/settings/downloads';

  /// Nested Settings: Library & History.
  static const String settingsLibrary = '/settings/library';

  /// Nested Settings: Storage & Cache.
  static const String settingsStorage = '/settings/storage';

  /// #22 About route.
  static const String about = '/settings/about';

  /// #23 Open-Source Licenses route.
  static const String licenses = '/settings/licenses';

  /// Builds concrete Song Details route for [id].
  static String songDetails(String id) => '/song/${Uri.encodeComponent(id)}';

  /// Builds concrete Artist Details route for [id].
  static String artistDetails(String id) =>
      '/artist/${Uri.encodeComponent(id)}';

  /// Builds concrete Album Details route for [id].
  static String albumDetails(String id) => '/album/${Uri.encodeComponent(id)}';

  /// Builds concrete Playlist Details route for [id].
  static String playlistDetails(String id) =>
      '/playlist/${Uri.encodeComponent(id)}';

  /// Maps supported YouTube / YouTube Music / `orbitune://` URIs to routes.
  static String? resolveDeepLink(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'orbitune') {
      final host = uri.host.toLowerCase();
      final segments = host.isNotEmpty
          ? <String>[host, ...uri.pathSegments]
          : uri.pathSegments;
      return switch (segments) {
        ['song', final id] when id.isNotEmpty => songDetails(id),
        ['artist', final id] when id.isNotEmpty => artistDetails(id),
        ['album', final id] when id.isNotEmpty => albumDetails(id),
        ['playlist', final id] when id.isNotEmpty => playlistDetails(id),
        ['settings'] => settings,
        _ => null,
      };
    }

    if (scheme != 'http' && scheme != 'https') {
      return null;
    }

    final host = uri.host.toLowerCase();
    if (!AppConstants.youtubeHosts.contains(host)) {
      return null;
    }

    final videoId = uri.queryParameters['v'];
    final listId = uri.queryParameters['list'];

    return switch (uri.pathSegments) {
      ['watch'] when videoId != null && videoId.isNotEmpty => songDetails(
        videoId,
      ),
      ['playlist'] when listId != null && listId.isNotEmpty => playlistDetails(
        listId,
      ),
      ['channel', final id] when id.isNotEmpty => artistDetails(id),
      ['browse', final id] when id.isNotEmpty =>
        id.startsWith('UC') ? artistDetails(id) : albumDetails(id),
      [final shortId] when host == 'youtu.be' && shortId.isNotEmpty =>
        songDetails(shortId),
      _ => null,
    };
  }
}

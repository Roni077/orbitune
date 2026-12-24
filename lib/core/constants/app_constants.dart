/// Application-wide constants for Orbitune.
abstract final class AppConstants {
  /// Display name of the application.
  static const String appName = 'Orbitune';

  /// Repository license identifier.
  static const String licenseName = 'GPL-3.0';

  /// Open-source project tagline.
  static const String appTagline =
      'Free, open-source, zero-tracker online and offline music player.';

  /// SQLite database filename stored in the app databases directory.
  static const String databaseFileName = 'orbitune.db';

  /// Current SQLite schema version.
  static const int databaseSchemaVersion = 2;

  /// Current JSON backup format version.
  static const int backupFormatVersion = 1;

  /// Minimum listen duration in milliseconds required before incrementing play count.
  static const int playCountMinListenMs = 30000;

  /// Android MethodChannel name querying `MediaStore.Audio.Media`.
  static const String localMediaChannelName = 'com.orbitune.music/local_media';

  /// Subdirectory under app documents used for authorized offline downloads.
  static const String defaultDownloadsSubdir = 'orbitune_downloads';

  /// Subdirectory under app cache used for extracted local album artwork.
  static const String localArtworkCacheSubdir = 'local_artwork';

  /// Subdirectory under app support used for custom playlist artwork images.
  static const String playlistArtworkSubdir = 'playlist_artwork';

  /// Key used in `shared_preferences` to persist serialized settings.
  static const String settingsPrefsKey = 'orbitune.settings.v1';

  /// Maximum number of structured log entries retained in memory.
  static const int maxLogEntries = 1000;

  /// Android MethodChannel name exporting debug logs to `Download/Orbitune/`.
  static const String debugLogChannelName = 'com.orbitune.music/debug_log';

  /// Subdirectory under Android Downloads where exported debug logs are saved.
  static const String debugLogDownloadsSubdir = 'Orbitune';

  /// Filename for the rolling local snapshot of recent debug logs.
  static const String debugLogLatestFileName = 'orbitune_debug_latest.log';

  /// Subdirectory under app support storing per-session rolling debug logs.
  static const String sessionLogsSubdir = 'session_logs';

  /// Maximum number of session log files retained locally and in Downloads.
  static const int maxRetainedSessionLogs = 10;

  /// Maximum size in bytes for a single persisted session log file (2 MB).
  static const int maxSessionLogFileBytes = 2 * 1024 * 1024;

  /// Debounce interval before flushing buffered session log entries to disk.
  static const Duration sessionLogFlushInterval = Duration(seconds: 2);

  /// Default value for automatic per-session debug log export.
  static const bool autoSaveSessionLogsDefault = true;

  /// Default crossfade duration in seconds (`0` enables gapless mode).
  static const int defaultCrossfadeSeconds = 0;

  /// Maximum supported crossfade duration in seconds.
  static const int maxCrossfadeSeconds = 12;

  /// Default maximum disk cache size in megabytes.
  static const int defaultMaxCacheSizeMb = 256;

  /// Step duration in seconds for quick forward and backward seeking.
  static const int seekStepSeconds = 10;

  /// Network timeout applied when resolving or probing remote metadata/streams.
  static const Duration streamConnectTimeout = Duration(seconds: 15);

  /// Per-HTTP-request socket/read timeout used during stream manifest extraction.
  static const Duration streamRequestTimeout = Duration(seconds: 8);

  /// Total ceiling allowed across multi-client audio stream fallback resolution.
  static const Duration streamResolutionTimeout = Duration(seconds: 35);

  /// Maximum automatic reconnection attempts for interrupted remote streams.
  static const int maxReconnectAttempts = 3;

  /// Periodic interval for persisting active playback position to SQLite.
  static const Duration positionPersistInterval = Duration(seconds: 5);

  /// Selectable playback speed multipliers in the Now Playing speed sheet.
  static const List<double> supportedPlaybackSpeeds = <double>[
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    1.75,
    2.0,
  ];

  /// Number of frequency bars rendered by the Now Playing audio visualizer.
  static const int visualizerBarCount = 24;

  /// Android EventChannel name streaming normalized FFT visualizer bands.
  static const String visualizerChannelName = 'com.orbitune.music/visualizer';

  /// Android MethodChannel name controlling native audio DSP effects.
  static const String audioEffectsChannelName =
      'com.orbitune.music/audio_effects';

  /// Android MethodChannel name for WebView BotGuard / stream session recovery.
  static const String ytSessionChannelName = 'com.orbitune.music/yt_session';

  /// Open-source zero-key LRCLIB lyrics REST endpoint.
  static const String lrclibBaseUrl = 'https://lrclib.net/api';

  /// Open-source zero-key Radio Browser community directory endpoint.
  static const String radioBrowserBaseUrl =
      'https://de1.api.radio-browser.info/json';

  /// Standard 10-band equalizer center frequencies in Hertz.
  static const List<int> eqBandFrequenciesHz = <int>[
    31,
    62,
    125,
    250,
    500,
    1000,
    2000,
    4000,
    8000,
    16000,
  ];

  /// Default built-in 10-band equalizer preset gain curves in decibels.
  static const Map<String, List<double>> eqDefaultPresets =
      <String, List<double>>{
        'Flat': <double>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        'Bass Boost': <double>[6, 5, 4, 2, 0, 0, 0, 0, 1, 1],
        'Treble Boost': <double>[0, 0, 0, 0, 0, 1, 3, 5, 6, 7],
        'Vocal': <double>[-2, -1, 0, 2, 4, 5, 4, 2, 0, -1],
        'Rock': <double>[4, 3, 2, 0, -1, 0, 2, 3, 4, 4],
        'Pop': <double>[-1, 1, 3, 4, 3, 1, 0, 1, 2, 3],
        'Jazz': <double>[3, 2, 1, 2, -1, -1, 0, 1, 2, 3],
        'Classical': <double>[4, 3, 2, 1, -1, -1, 0, 2, 3, 4],
        'Electronic': <double>[5, 4, 2, 0, -2, 0, 2, 4, 5, 5],
      };

  /// Subdirectory under the app temp directory used for bounded stream cache.
  static const String audioCacheSubdir = 'audio_stream_cache';

  /// Notification channel ID for Android foreground media playback.
  static const String audioNotificationChannelId =
      'com.orbitune.music.channel.audio';

  /// Hosts recognized for YouTube and YouTube Music deep links.
  static const Set<String> youtubeHosts = <String>{
    'music.youtube.com',
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
  };

  /// `hive_ce` box name caching YouTube Music discovery and metadata payloads.
  static const String ytmCacheBoxName = 'ytm_metadata_cache';

  /// TTL for YouTube Music Home & Explore discovery sections.
  static const Duration homeCacheTtl = Duration(minutes: 30);

  /// TTL for YouTube Music catalog details (artist, album, playlist, song).
  static const Duration catalogCacheTtl = Duration(hours: 2);

  /// Debounce window applied before firing instant search suggestions/queries.
  static const Duration searchDebounceDuration = Duration(milliseconds: 300);

  /// Safety margin subtracted from YouTube stream `expire` timestamps.
  static const Duration streamUrlSafetyMargin = Duration(seconds: 60);

  /// Default ordered section identifiers shown on the customizable Home tab.
  static const List<String> defaultHomeSectionOrder = <String>[
    'continueListening',
    'recentlyPlayed',
    'quickFavorites',
    'dailyDiscovery',
    'recentlyAdded',
    'trending',
    'popularSongs',
    'popularAlbums',
    'popularArtists',
    'newReleases',
    'recommendedPlaylists',
    'suggestedMusic',
    'chartsPreview',
    'genresAndMoods',
  ];
}

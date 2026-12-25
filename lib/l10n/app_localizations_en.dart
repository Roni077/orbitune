// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Orbitune';

  @override
  String get appTagline => 'Free, open-source, zero-tracker music.';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navSearch => 'Search';

  @override
  String get navLibrary => 'Library';

  @override
  String get navMenuSemantic => 'Open navigation menu';

  @override
  String get drawerAudioSources => 'Audio & Library';

  @override
  String get drawerRadio => 'Internet Radio';

  @override
  String get drawerLocalMusic => 'Local Music';

  @override
  String get drawerDownloads => 'Downloads';

  @override
  String get drawerFavorites => 'Favorites';

  @override
  String get drawerHistory => 'Listening History';

  @override
  String get drawerAudioAndApp => 'Audio & App';

  @override
  String get drawerEqualizer => 'Equalizer';

  @override
  String get drawerSettings => 'Settings';

  @override
  String get drawerAbout => 'About Orbitune';

  @override
  String get drawerLicenses => 'Open-Source Licenses';

  @override
  String get splashLoading => 'Preparing your listening space…';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingAllowPermissions => 'Grant Audio & Notification Access';

  @override
  String get onboardingPermissionsGranted => 'Permissions enabled';

  @override
  String get onboardingTitle1 => 'Stream & Listen Without Limits';

  @override
  String get onboardingBody1 =>
      'Discover trending tracks, explore charts and moods, or play your local audio files — completely free, open-source, and with zero accounts or API keys.';

  @override
  String get onboardingTitle2 => 'Engineered for Sound & Background Play';

  @override
  String get onboardingBody2 =>
      'Gapless transitions, crossfade mixing, synced lyrics, internet radio, and hardware-accelerated EQ built directly into Android media controls.';

  @override
  String get onboardingTitle3 => 'Private by Design, Yours Forever';

  @override
  String get onboardingBody3 =>
      'Your playlists, play counts, and backups stay on your device in SQLite. Export or restore portable JSON backups anytime.';

  @override
  String phasePendingTitle(String screenName) {
    return '$screenName';
  }

  @override
  String phasePendingSubtitle(String phaseLabel) {
    return 'Ready in $phaseLabel. Navigation, theme tokens, and adaptive layout are wired.';
  }

  @override
  String get phasePendingAction => 'Open Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsThemeMode => 'Theme mode';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark (Obsidian)';

  @override
  String get settingsThemeAmoled => 'AMOLED Black';

  @override
  String get settingsDynamicColor => 'Dynamic color';

  @override
  String get settingsDynamicColorSubtitle =>
      'Adapt colors to your Android 12+ wallpaper';

  @override
  String get settingsThumbnailQuality => 'Thumbnail quality';

  @override
  String get settingsThumbnailLow => 'Low (Data saver)';

  @override
  String get settingsThumbnailMedium => 'Medium';

  @override
  String get settingsThumbnailHigh => 'High';

  @override
  String get settingsSectionNetwork => 'Network & Streaming';

  @override
  String get settingsSectionDownloads => 'Downloads';

  @override
  String get settingsSectionLibrary => 'Library & History';

  @override
  String get settingsSectionStorage => 'Storage & Cache';

  @override
  String get settingsAppearanceSummary =>
      'Theme, dynamic color, thumbnail quality, language';

  @override
  String get settingsPlaybackSummary =>
      'Audio quality, gapless, crossfade, equalizer';

  @override
  String get settingsNetworkSummary =>
      'Streaming network mode and buffer profile';

  @override
  String get settingsDownloadsSummary => 'Wi-Fi preference and download folder';

  @override
  String get settingsLibrarySummary => 'Clear playback and search history';

  @override
  String get settingsStorageSummary => 'Cache management, JSON backup, reset';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageZhHant => '繁體中文';

  @override
  String get settingsSectionPlayback => 'Playback & Audio';

  @override
  String get settingsAudioQuality => 'Streaming audio quality';

  @override
  String get settingsQualityLow => 'Low (Data Saver)';

  @override
  String get settingsQualityMedium => 'Medium';

  @override
  String get settingsQualityHigh => 'High';

  @override
  String get settingsQualityLossless => 'Best / Lossless';

  @override
  String get settingsGapless => 'Gapless playback';

  @override
  String get settingsGaplessSubtitle =>
      'Play consecutive tracks without silence';

  @override
  String get settingsCrossfade => 'Crossfade duration';

  @override
  String settingsCrossfadeValue(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds',
      one: '1 second',
      zero: 'Off (Gapless)',
    );
    return '$_temp0';
  }

  @override
  String get settingsVolumeNormalization => 'Volume normalization';

  @override
  String get settingsVolumeNormalizationSubtitle =>
      'Balance loudness across tracks and ReplayGain tags';

  @override
  String get settingsEqualizerLink => 'Equalizer & sound effects';

  @override
  String get settingsEqualizerSubtitle =>
      'Multi-band EQ, bass boost, virtualizer, and custom profiles';

  @override
  String get settingsSectionStreaming => 'Streaming & Downloads';

  @override
  String get settingsNetworkMode => 'Streaming network mode';

  @override
  String get settingsNetworkAll => 'Wi-Fi & Mobile data';

  @override
  String get settingsNetworkWifiOnly => 'Wi-Fi only';

  @override
  String get settingsNetworkDataSaver => 'Data-saving mode';

  @override
  String get settingsBufferProfile => 'Buffer size profile';

  @override
  String get settingsBufferLow => 'Low latency';

  @override
  String get settingsBufferBalanced => 'Balanced';

  @override
  String get settingsBufferHigh => 'High stability';

  @override
  String get settingsDownloadWifiOnly => 'Download on Wi-Fi only';

  @override
  String get settingsDownloadWifiOnlySubtitle =>
      'Pause authorized downloads on metered connections';

  @override
  String get settingsDownloadLocation => 'Download location';

  @override
  String get settingsDownloadLocationDefault => 'App music folder (default)';

  @override
  String get settingsNotifications => 'Playback notifications';

  @override
  String get settingsNotificationsSubtitle =>
      'Show media controls on lock screen and shade';

  @override
  String get settingsBackgroundPlay => 'Background playback';

  @override
  String get settingsBackgroundPlaySubtitle =>
      'Keep playing when the screen turns off or app minimizes';

  @override
  String get settingsSectionData => 'Data, Cache & Backup';

  @override
  String get settingsExportBackup => 'Export JSON backup';

  @override
  String get settingsExportBackupSubtitle =>
      'Save playlists, favorites, history, and settings';

  @override
  String get settingsImportBackup => 'Restore JSON backup';

  @override
  String get settingsImportBackupSubtitle => 'Import an Orbitune backup file';

  @override
  String get settingsClearPlaybackHistory => 'Clear playback history';

  @override
  String get settingsClearPlaybackHistorySubtitle =>
      'Remove played track logs and reset play counts';

  @override
  String get settingsClearSearchHistory => 'Clear search history';

  @override
  String get settingsClearSearchHistorySubtitle =>
      'Delete saved recent search queries';

  @override
  String get settingsClearCache => 'Clear cache';

  @override
  String get settingsClearCacheSubtitle =>
      'Free cached artwork and temporary stream metadata';

  @override
  String get settingsResetSettings => 'Reset application settings';

  @override
  String get settingsResetSettingsSubtitle =>
      'Restore all preferences to factory defaults';

  @override
  String get settingsSectionAbout => 'About & Legal';

  @override
  String settingsVersion(String version, String buildNumber) {
    return 'Version $version ($buildNumber)';
  }

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get dialogConfirm => 'Confirm';

  @override
  String get dialogClearPlaybackTitle => 'Clear playback history?';

  @override
  String get dialogClearPlaybackBody =>
      'This deletes all listening history entries and resets play counts in your local database.';

  @override
  String get dialogClearSearchTitle => 'Clear search history?';

  @override
  String get dialogClearSearchBody =>
      'All recent search queries stored locally will be deleted.';

  @override
  String get dialogResetTitle => 'Reset application settings?';

  @override
  String get dialogResetBody =>
      'All theme, audio, streaming, and language preferences will return to defaults.';

  @override
  String get feedbackPlaybackCleared => 'Playback history cleared.';

  @override
  String get feedbackSearchCleared => 'Search history cleared.';

  @override
  String get feedbackCacheCleared => 'Image and temporary caches cleared.';

  @override
  String get feedbackSettingsReset =>
      'Application settings restored to defaults.';

  @override
  String feedbackBackupExported(int count) {
    return 'Backup ready ($count bytes).';
  }

  @override
  String get feedbackBackupRestored => 'Backup restored successfully.';

  @override
  String get aboutTitle => 'About Orbitune';

  @override
  String get aboutOpenSourceTitle => '100% Free & Open Source (GPL-3.0)';

  @override
  String get aboutOpenSourceBody =>
      'Orbitune contains no ads, no subscriptions, no user accounts, no proprietary backend, no Firebase, and no hidden API keys.';

  @override
  String get aboutTechStackTitle => 'Architecture & Craft';

  @override
  String get aboutTechStackBody =>
      'Built with Flutter, Dart, Riverpod, Clean Architecture + MVVM, SQLite local persistence, and Material 3 Expressive design.';

  @override
  String get aboutLicensesButton => 'View Open-Source Licenses';

  @override
  String get licensesTitle => 'Open-Source Licenses';

  @override
  String get licensesSearchHint => 'Filter packages or licenses…';

  @override
  String get licensesEmpty => 'No matching license entries found.';

  @override
  String get licensesHeaderNotice =>
      'Orbitune is licensed under GPL-3.0. Bundled fonts (Space Grotesk & Inter) are licensed under SIL OFL 1.1.';

  @override
  String get errorRetry => 'Retry';

  @override
  String get screenNowPlaying => 'Now Playing';

  @override
  String get screenQueue => 'Queue';

  @override
  String get screenSongDetails => 'Song Details';

  @override
  String get screenArtistDetails => 'Artist Details';

  @override
  String get screenAlbumDetails => 'Album Details';

  @override
  String get screenPlaylistDetails => 'Playlist Details';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerNext => 'Next track';

  @override
  String get playerPrevious => 'Previous track';

  @override
  String get playerSeekForward => 'Seek forward 10 seconds';

  @override
  String get playerSeekBackward => 'Seek backward 10 seconds';

  @override
  String get playerShuffle => 'Shuffle';

  @override
  String get playerRepeatOff => 'Repeat off';

  @override
  String get playerRepeatAll => 'Repeat all';

  @override
  String get playerRepeatOne => 'Repeat one';

  @override
  String get playerFavorite => 'Toggle favorite';

  @override
  String get playerSpeed => 'Playback speed';

  @override
  String playerSpeedValue(String speed) {
    return '${speed}x';
  }

  @override
  String get playerLyrics => 'Lyrics';

  @override
  String get playerQueue => 'Queue';

  @override
  String get playerEqualizer => 'Equalizer';

  @override
  String get playerBuffering => 'Buffering…';

  @override
  String playerReconnecting(int attempt) {
    return 'Reconnecting ($attempt/3)…';
  }

  @override
  String get playerNothingPlaying => 'Nothing playing';

  @override
  String get playerLiveBadge => 'LIVE';

  @override
  String get playerClose => 'Collapse player';

  @override
  String get playerSongDetailsAction => 'View song details';

  @override
  String get queueEmptyTitle => 'Your queue is empty';

  @override
  String get queueEmptySubtitle =>
      'Play a track, album, or radio station to build your listening queue.';

  @override
  String get queueUpNext => 'Up Next';

  @override
  String get queueNowPlaying => 'Now Playing';

  @override
  String get queueClear => 'Clear queue';

  @override
  String get queueClearConfirmTitle => 'Clear playback queue?';

  @override
  String get queueClearConfirmBody =>
      'Playback will stop and all queued tracks will be removed.';

  @override
  String get queueSaveAsPlaylist => 'Save as playlist';

  @override
  String get queuePlaylistNameHint => 'Playlist name';

  @override
  String queueSavedPlaylist(String name) {
    return 'Saved queue as \"$name\".';
  }

  @override
  String get queuePlayNextAction => 'Play next';

  @override
  String get queueRemoveAction => 'Remove from queue';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeCustomizeSections => 'Customize Home';

  @override
  String get homeCustomizeHint =>
      'Show, hide, or drag sections to personalize your Home feed.';

  @override
  String get homeResetSections => 'Reset layout';

  @override
  String get homeOfflineBanner => 'Offline Mode — Showing local & cached music';

  @override
  String get homeStaleBadge => 'Updated earlier';

  @override
  String get homeSectionContinueListening => 'Continue Listening';

  @override
  String get homeSectionRecentlyPlayed => 'Recently Played';

  @override
  String get homeSectionQuickFavorites => 'Quick Favorites';

  @override
  String get homeSectionDailyDiscovery => 'Daily Music Discovery';

  @override
  String get homeSectionRecentlyAdded => 'Recently Added';

  @override
  String get homeSectionTrending => 'Trending Music';

  @override
  String get homeSectionPopularSongs => 'Popular Songs';

  @override
  String get homeSectionPopularAlbums => 'Popular Albums';

  @override
  String get homeSectionPopularArtists => 'Popular Artists';

  @override
  String get homeSectionNewReleases => 'New Releases';

  @override
  String get homeSectionRecommendedPlaylists => 'Recommended Playlists';

  @override
  String get homeSectionSuggestedMusic => 'Suggested Music';

  @override
  String get homeSectionChartsPreview => 'Music Charts';

  @override
  String get homeSectionGenresAndMoods => 'Genres & Moods';

  @override
  String get homeEmptyTitle => 'Your listening space is ready';

  @override
  String get homeEmptySubtitle =>
      'Search Orbitune or open Explore to start discovering tracks and building your personal feed.';

  @override
  String get homeOpenExplore => 'Open Explore';

  @override
  String get exploreTitle => 'Explore';

  @override
  String get exploreCharts => 'Music Charts';

  @override
  String get exploreTopSongs => 'Popular Songs';

  @override
  String get exploreTopVideos => 'Trending Videos';

  @override
  String get exploreTopArtists => 'Popular Artists';

  @override
  String get exploreNewReleases => 'New Releases';

  @override
  String get exploreGenres => 'Browse by Genre';

  @override
  String get exploreMoods => 'Browse by Mood';

  @override
  String get exploreCategoryEmpty =>
      'No playlists available for this category right now.';

  @override
  String get searchHint => 'Search songs, artists, albums…';

  @override
  String get searchRecentTitle => 'Recent searches';

  @override
  String get searchClearHistory => 'Clear all';

  @override
  String get searchSuggestionsTitle => 'Suggestions';

  @override
  String get searchUrlDetectedTitle => 'Orbitune stream link detected';

  @override
  String get searchUrlOpenAction => 'Open link';

  @override
  String get searchOpenUrlAction => 'Open streaming link';

  @override
  String get searchUrlDialogTitle => 'Open Streaming URL';

  @override
  String get searchUrlDialogHint =>
      'https://orbitune.app/watch?v=... or track link';

  @override
  String get searchUrlInvalid =>
      'Enter a valid Orbitune or supported streaming link.';

  @override
  String get searchBrowseGenresTitle => 'Browse by Genre';

  @override
  String searchResultsTitle(String query) {
    return 'Results for \"$query\"';
  }

  @override
  String get searchFilterAll => 'All';

  @override
  String get searchFilterSongs => 'Songs';

  @override
  String get searchFilterArtists => 'Artists';

  @override
  String get searchFilterAlbums => 'Albums';

  @override
  String get searchFilterPlaylists => 'Playlists';

  @override
  String get searchFilterVideos => 'Videos';

  @override
  String get searchScopeKeyword => 'Keywords';

  @override
  String get searchScopeGenre => 'Genre';

  @override
  String get searchScopeArtist => 'Artist';

  @override
  String get searchScopeAlbum => 'Album';

  @override
  String get searchSortLabel => 'Sort';

  @override
  String get searchSortRelevance => 'Relevance';

  @override
  String get searchSortTitle => 'Title (A–Z)';

  @override
  String get searchSortArtist => 'Artist (A–Z)';

  @override
  String get searchSortDuration => 'Duration';

  @override
  String get searchNoMatchesTitle => 'No matching music found';

  @override
  String get searchNoMatchesSubtitle =>
      'Try broader keywords or clear your active search filters.';

  @override
  String get searchClearFilters => 'Clear filters';

  @override
  String get detailsPlayAll => 'Play all';

  @override
  String get detailsShufflePlay => 'Shuffle';

  @override
  String get detailsQueueAll => 'Queue all';

  @override
  String get detailsFollowArtist => 'Follow';

  @override
  String get detailsFollowingArtist => 'Following';

  @override
  String get detailsShare => 'Share';

  @override
  String get detailsRelatedSongs => 'Related songs';

  @override
  String get detailsTopSongs => 'Top songs';

  @override
  String get detailsAlbums => 'Albums';

  @override
  String get detailsSingles => 'Singles & EPs';

  @override
  String get detailsVideos => 'Music videos';

  @override
  String get detailsFeaturedOn => 'Featured on';

  @override
  String get detailsSimilarArtists => 'Similar artists';

  @override
  String detailsTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
      zero: 'No tracks',
    );
    return '$_temp0';
  }

  @override
  String get detailsStreamingOnlyPolicy =>
      'Streaming only — downloads disabled per source policy';

  @override
  String get detailsStreamingOnlyDownloadLabel =>
      'Downloads disabled (Streaming only)';

  @override
  String get detailsDescriptionEmpty =>
      'No description provided for this release.';

  @override
  String detailsAddedToQueue(String title) {
    return 'Added \"$title\" to queue.';
  }

  @override
  String detailsPlayingNext(String title) {
    return 'Playing \"$title\" next.';
  }

  @override
  String get detailsOpenArtist => 'Open artist';

  @override
  String get detailsOpenAlbum => 'Open album';

  @override
  String get playlistAddToTitle => 'Add to playlist';

  @override
  String get playlistCreateAction => 'New playlist';

  @override
  String get playlistCreateTitle => 'Create playlist';

  @override
  String get playlistCreateSmartAction => 'Create smart playlist';

  @override
  String get playlistSmartRuleLabel => 'Smart playlist rule';

  @override
  String get playlistImportAction => 'Import playlist (M3U8 / JSON)';

  @override
  String get playlistBackupAction => 'Backup all playlists';

  @override
  String get playlistRestoreAction => 'Restore playlists backup';

  @override
  String get playlistNoneEditableTitle => 'No custom playlists yet';

  @override
  String get playlistNoneEditableSubtitle =>
      'Create a playlist to organize your favorite tracks and local songs.';

  @override
  String playlistAddedTrackFeedback(String name) {
    return 'Added to \"$name\".';
  }

  @override
  String playlistImportedFeedback(String name) {
    return 'Imported playlist \"$name\".';
  }

  @override
  String playlistRestoredFeedback(int count) {
    return 'Restored $count playlists.';
  }

  @override
  String playlistDuplicatedFeedback(String name) {
    return 'Duplicated \"$name\".';
  }

  @override
  String get playlistDescriptionHint => 'Description (optional)';

  @override
  String get playlistCollectionHint => 'Collection tag (e.g. Focus, Workout)';

  @override
  String get playlistSortPinned => 'Pinned first';

  @override
  String get playlistSortRecent => 'Recently created';

  @override
  String get playlistSortName => 'Name (A–Z)';

  @override
  String get playlistSortUpdated => 'Recently updated';

  @override
  String get playlistSortTrackCount => 'Most tracks';

  @override
  String get playlistPinAction => 'Pin playlist';

  @override
  String get playlistUnpinAction => 'Unpin playlist';

  @override
  String get playlistDuplicateAction => 'Duplicate playlist';

  @override
  String get playlistExportM3u8Action => 'Export as M3U8';

  @override
  String get playlistExportJsonAction => 'Export as JSON';

  @override
  String get playlistDeleteAction => 'Delete playlist';

  @override
  String get playlistEditAction => 'Edit playlist';

  @override
  String get playlistChangeArtworkAction => 'Custom artwork';

  @override
  String playlistDeleteConfirmBody(String name) {
    return 'Delete \"$name\"? Tracks remain in your library.';
  }

  @override
  String get playlistRemoveTrackAction => 'Remove from playlist';

  @override
  String get playlistOfflineOnlyFilter => 'Offline only';

  @override
  String get libraryPlaylistsSection => 'Playlists & Smart Mixes';

  @override
  String get libraryTracksSection => 'Personal Library Tracks';

  @override
  String get libraryCollectionsAll => 'All collections';

  @override
  String get librarySearchHint => 'Filter your library tracks…';

  @override
  String get librarySortPlayCount => 'Most played';

  @override
  String get libraryFilterOnline => 'Online';

  @override
  String get libraryFilterDownloaded => 'Downloaded';

  @override
  String get libraryFilterLocal => 'Local';

  @override
  String get libraryTracksEmptyTitle => 'Your library is empty';

  @override
  String get libraryTracksEmptySubtitle =>
      'Play tracks, download authorized audio, or scan local music files to build your library.';

  @override
  String get favoritesTabLocal => 'Local';

  @override
  String get favoritesEmptyTitle => 'No favorites here yet';

  @override
  String get favoritesEmptySubtitle =>
      'Tap the heart icon on any song, local track, artist, album, or playlist to save it here.';

  @override
  String get favoritesRemoveTooltip => 'Remove from favorites';

  @override
  String get historyTabTimeline => 'Timeline';

  @override
  String get historyTabMostPlayed => 'Most Played';

  @override
  String get historyEmptyTitle => 'No listening history yet';

  @override
  String get historyEmptySubtitle =>
      'Tracks you play across online streams and local storage will appear here.';

  @override
  String get historyMostPlayedEmptyTitle => 'No play counts recorded yet';

  @override
  String get historyMostPlayedEmptySubtitle =>
      'Listen past 30 seconds or half a track to build your most played ranking.';

  @override
  String get historyRemoveEntryTooltip => 'Remove entry';

  @override
  String historyPlayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String get localTabFolders => 'Folders';

  @override
  String get localTabRecentAndFav => 'Recent & Fav';

  @override
  String get localScanFolderAction => 'Scan folder';

  @override
  String get localRescanAction => 'Rescan device';

  @override
  String get localSearchHint => 'Filter local songs, artists, albums…';

  @override
  String get localSortTitle => 'Title';

  @override
  String get localSortArtist => 'Artist';

  @override
  String get localSortAlbum => 'Album';

  @override
  String get localSortDuration => 'Duration';

  @override
  String get localSortDateAdded => 'Date added';

  @override
  String get localEmptyTitle => 'No local audio files indexed';

  @override
  String get localEmptySubtitle =>
      'Grant audio permission and rescan your device or pick a music folder.';

  @override
  String get localGrantAndScanAction => 'Grant & scan';

  @override
  String get localOpenSettingsAction => 'Open app settings';

  @override
  String localScanFoundCount(int count) {
    return 'Indexed $count local audio files.';
  }

  @override
  String get localUnknownAlbum => 'Unknown Album';

  @override
  String get localRecentEmptyTitle => 'No local recents or favorites yet';

  @override
  String get localRecentEmptySubtitle =>
      'Play or favorite local tracks to see them here.';

  @override
  String get localFavoriteSongsHeading => 'Favorite Local Songs';

  @override
  String get downloadsAddUrlAction => 'Add authorized URL';

  @override
  String get downloadsStorageTitle => 'Offline Download Storage';

  @override
  String get downloadsEmptyTitle => 'No offline downloads yet';

  @override
  String get downloadsEmptySubtitle =>
      'Download authorized direct audio files for offline playback. Online catalog tracks remain streaming-only.';

  @override
  String get downloadsActiveSection => 'Active Queue';

  @override
  String get downloadsHistorySection => 'Downloaded & History';

  @override
  String get downloadsAuthorizedPolicyHint =>
      'Only authorized direct/CC/public-domain audio URLs are permitted. Streaming-only catalog links are blocked.';

  @override
  String get downloadsTrackTitleHint => 'Track title (optional)';

  @override
  String get downloadsArtistHint => 'Artist name (optional)';

  @override
  String get downloadsStatusPaused => 'Paused';

  @override
  String get downloadsStatusQueued => 'Queued';

  @override
  String get downloadsStatusFailed => 'Failed';

  @override
  String get downloadsStatusCanceled => 'Canceled';

  @override
  String get downloadsResumeAction => 'Resume';

  @override
  String get downloadsDownloadTrackAction => 'Download offline';

  @override
  String downloadsQueuedFeedback(String title) {
    return 'Queued \"$title\" for download.';
  }

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionDelete => 'Delete';

  @override
  String get lyricsTitle => 'Lyrics';

  @override
  String get lyricsNoTrackSubtitle =>
      'Play a song to view synchronized or static lyrics.';

  @override
  String get lyricsImportedSuccess => 'Custom lyrics imported.';

  @override
  String get lyricsEmptyTitle => 'No lyrics found';

  @override
  String get lyricsEmptySubtitle =>
      'Import an .lrc / .txt file or search online lyrics.';

  @override
  String get lyricsImportAction => 'Import .lrc / .txt';

  @override
  String get lyricsSearchOnlineAction => 'Search online lyrics';

  @override
  String get lyricsCustomizeAction => 'Customize lyrics';

  @override
  String lyricsOffsetLabel(int ms) {
    return 'Sync $ms ms';
  }

  @override
  String get lyricsFontSizeLabel => 'Font size';

  @override
  String get lyricsAlignmentLabel => 'Alignment';

  @override
  String get lyricsAlignCenter => 'Centered';

  @override
  String get lyricsAlignStart => 'Left';

  @override
  String get lyricsBackgroundLabel => 'Background';

  @override
  String get lyricsBgArtwork => 'Artwork';

  @override
  String get lyricsBgTheme => 'Theme';

  @override
  String get lyricsBgAmoled => 'AMOLED';

  @override
  String get lyricsBgFrosted => 'Frosted';

  @override
  String get equalizerTitle => 'Equalizer & DSP';

  @override
  String get equalizerSaveProfile => 'Save custom profile';

  @override
  String get equalizerResetFlat => 'Reset to Flat';

  @override
  String get equalizerEnableTitle => 'Enable Audio Equalizer';

  @override
  String equalizerEnabledSubtitle(String name) {
    return 'Active profile: $name';
  }

  @override
  String get equalizerDisabledSubtitle => 'Audio effects bypassed';

  @override
  String get equalizerPresetsLabel => 'Presets & Custom Profiles';

  @override
  String equalizerProfileSaved(String name) {
    return 'Saved profile \"$name\".';
  }

  @override
  String get equalizerBandsHeader => '10-Band Frequency Curve';

  @override
  String get equalizerEffectsHeader => 'Soundstage & Tone';

  @override
  String get equalizerBassBoost => 'Bass Booster';

  @override
  String get equalizerVirtualizer => 'Virtualizer';

  @override
  String get equalizerTreble => 'Treble Adjustment';

  @override
  String get equalizerBalance => 'Audio Balance';

  @override
  String get equalizerBalanceCenter => 'Center';

  @override
  String get equalizerReplayGain => 'ReplayGain';

  @override
  String equalizerReplayGainTrackValue(String db) {
    return 'Active track gain: $db dB';
  }

  @override
  String get equalizerReplayGainSubtitle =>
      'Apply embedded track loudness tags automatically';

  @override
  String get equalizerPreampLabel => 'ReplayGain / Normalization Preamp';

  @override
  String equalizerAppliedGainLabel(String db) {
    return 'Applied loudness adjustment: $db dB';
  }

  @override
  String get equalizerProfileNameHint => 'Profile name';

  @override
  String get radioTitle => 'Internet Radio';

  @override
  String get radioAddStation => 'Add Station';

  @override
  String get radioEditStation => 'Edit Station';

  @override
  String get radioBrowseDirectory => 'Open Radio Directory';

  @override
  String get radioImportPlaylist => 'Import M3U / PLS';

  @override
  String get radioExportM3u => 'Export M3U';

  @override
  String get radioLiveNowLabel => 'Live broadcast';

  @override
  String get radioSearchHint =>
      'Filter stations by name, category, or country…';

  @override
  String get radioNoMatchesTitle => 'No matching stations';

  @override
  String get radioNoMatchesSubtitle =>
      'Try clearing your search or category filter.';

  @override
  String get radioEmptyTitle => 'No radio stations yet';

  @override
  String get radioEmptySubtitle =>
      'Add a direct HTTP/HTTPS/HLS stream, import M3U/PLS, or browse the open directory.';

  @override
  String get radioClearFilters => 'Clear filters';

  @override
  String get radioDeleteConfirmTitle => 'Remove station?';

  @override
  String radioDeleteConfirmBody(String name) {
    return 'Remove \"$name\" from your saved radio stations?';
  }

  @override
  String get radioCategoryAll => 'All';

  @override
  String get radioCategoryFavorites => 'Favorites';

  @override
  String get radioStationNameHint => 'Station name';

  @override
  String get radioStationUrlHint => 'Stream URL (http/https/hls)';

  @override
  String get radioStationCategoryHint => 'Category (optional)';

  @override
  String get radioStationCountryHint => 'Country (optional)';

  @override
  String get radioStationArtworkHint => 'Artwork URL (optional)';

  @override
  String get radioInvalidUrlError => 'Enter a valid HTTP or HTTPS URL.';

  @override
  String radioImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations',
      one: '1 station',
    );
    return 'Imported $_temp0.';
  }

  @override
  String get radioImportFromFile => 'Pick .m3u / .m3u8 / .pls file';

  @override
  String get radioImportUrlHint => 'Playlist URL (.m3u / .m3u8 / .pls)';

  @override
  String get radioImportFromUrlAction => 'Import from URL';

  @override
  String get radioDirectorySearchHint => 'Search open directory stations…';

  @override
  String get radioSaveStationAction => 'Save station';

  @override
  String radioStationSavedFeedback(String name) {
    return 'Saved \"$name\" to Internet Radio.';
  }

  @override
  String get playerSleepTimer => 'Sleep timer';

  @override
  String get playerSleepTimerOff => 'Off';

  @override
  String playerSleepTimerMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get playerSleepEndOfTrack => 'End of current track';

  @override
  String get playerSleepActiveLabel => 'Sleep timer active';

  @override
  String get settingsAutoplay => 'Autoplay similar songs';

  @override
  String get settingsAutoplaySubtitle =>
      'Automatically add related tracks when the queue is about to end';

  @override
  String get commonLoadMore => 'Load more';

  @override
  String get settingsAutoSaveSessionLogs => 'Auto-save session logs';

  @override
  String get settingsAutoSaveSessionLogsSubtitle =>
      'Save redacted debug logs to Download/Orbitune after each session';

  @override
  String get settingsExportDebugLogs => 'Save debug logs to Downloads';

  @override
  String get settingsExportDebugLogsSubtitle =>
      'Export redacted playback and streaming diagnostics';

  @override
  String get settingsShareDebugLogsAction => 'Share';

  @override
  String feedbackDebugLogsSaved(String path) {
    return 'Debug logs saved to $path.';
  }

  @override
  String get feedbackDebugLogsSaveFailed => 'Could not save debug logs.';

  @override
  String get homeTabForYou => 'For You';

  @override
  String get homeTabTrending => 'Trending';

  @override
  String get homeTabReleases => 'Releases';

  @override
  String get homeTabMoods => 'Moods';

  @override
  String get homeQuickPicksTitle => 'Quick Picks';

  @override
  String get homeTabEmptyTitle => 'Nothing here yet';

  @override
  String get homeTabEmptySubtitle =>
      'Pull down to refresh or switch back to For You.';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homePlayingResume => 'Resume';
}

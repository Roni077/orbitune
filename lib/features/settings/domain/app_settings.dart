import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/core/constants/app_constants.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

/// Supported theme appearances in Orbitune.
enum AppThemeMode {
  /// Follow the Android / OS system brightness.
  system,

  /// High-clarity light theme.
  light,

  /// Obsidian dark theme (`#0F0F23`).
  dark,

  /// Pure OLED black theme (`#000000`).
  amoled,
}

/// Preferred streaming audio quality when multiple formats are available.
enum AudioQualityPreference {
  /// Lowest bandwidth audio stream.
  low,

  /// Balanced bitrate for mobile connections.
  medium,

  /// High bitrate audio stream.
  high,

  /// Highest available or lossless audio quality.
  lossless,
}

/// Streaming network policy configured by the user.
enum StreamingNetworkMode {
  /// Allow streaming on both Wi-Fi and cellular data.
  all,

  /// Restrict remote audio streaming to Wi-Fi connections.
  wifiOnly,

  /// Enable data-saving mode (lowest audio bitrate and compact artwork).
  dataSaver,
}

/// Player buffering profile for network resilience.
enum BufferProfile {
  /// Faster start with smaller buffer window.
  lowLatency,

  /// Default balanced buffer size.
  balanced,

  /// Larger buffer for unstable networks.
  highStability,
}

/// Text alignment modes for the Lyrics viewer.
enum LyricsAlignment {
  /// Centered lyrics lines.
  center,

  /// Leading / left-aligned lyrics lines.
  start,
}

/// Background styling modes for the Lyrics screen.
enum LyricsBackgroundMode {
  /// Dynamic artwork-derived gradient with contrast scrim.
  artworkGradient,

  /// Current Material theme surface color.
  themeSurface,

  /// Pure OLED black background.
  amoledBlack,

  /// Frosted dark translucent slate background.
  frostedDark,
}

/// User-selectable thumbnail image resolution preference.
enum ThumbnailQualityPreference {
  /// Compact thumbnails (fastest loading, lowest data & memory).
  low,

  /// Balanced thumbnail clarity for lists and cards.
  medium,

  /// Crisp high-resolution artwork on all screens.
  high,
}

/// Immutable user preferences persisted in `shared_preferences`.
@freezed
sealed class AppSettings with _$AppSettings {
  /// Creates an [AppSettings] snapshot with sensible open-source defaults.
  const factory AppSettings({
    @Default(AppThemeMode.dark) AppThemeMode themeMode,
    @Default(true) bool useDynamicColor,
    @Default(ThumbnailQualityPreference.high)
    ThumbnailQualityPreference thumbnailQuality,
    String? localeCode,
    @Default(false) bool onboardingCompleted,
    @Default(AppConstants.defaultCrossfadeSeconds) int crossfadeSeconds,
    @Default(true) bool gaplessPlayback,
    @Default(true) bool autoplayEnabled,
    @Default(AudioQualityPreference.high) AudioQualityPreference audioQuality,
    @Default(1.0) double playbackSpeed,
    @Default(false) bool equalizerEnabled,
    @Default('Flat') String activeEqualizerPreset,
    @Default(false) bool volumeNormalization,
    @Default(true) bool replayGainEnabled,
    @Default(0.0) double replayGainPreampDb,
    @Default(22.0) double lyricsFontSize,
    @Default(LyricsAlignment.center) LyricsAlignment lyricsAlignment,
    @Default(LyricsBackgroundMode.artworkGradient)
    LyricsBackgroundMode lyricsBackgroundMode,
    @Default(StreamingNetworkMode.all)
    StreamingNetworkMode streamingNetworkMode,
    @Default(BufferProfile.balanced) BufferProfile bufferProfile,
    @Default(true) bool downloadWifiOnly,
    String? downloadDirectoryPath,
    @Default(true) bool showNotifications,
    @Default(true) bool backgroundPlaybackEnabled,
    @Default(AppConstants.defaultMaxCacheSizeMb) int maxCacheSizeMb,
    @Default(AppConstants.autoSaveSessionLogsDefault) bool autoSaveSessionLogs,
    @Default(AppConstants.defaultHomeSectionOrder)
    List<String> homeSectionOrder,
    @Default(<String>[]) List<String> hiddenHomeSections,
  }) = _AppSettings;

  /// Deserializes [AppSettings] from a JSON map.
  factory AppSettings.fromJson(Map<String, Object?> json) =>
      _$AppSettingsFromJson(json);
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/features/player/domain/track.dart';

part 'playlist_models.freezed.dart';
part 'playlist_models.g.dart';

/// Supported smart-playlist rule types evaluated dynamically against SQLite.
enum SmartPlaylistKind {
  /// Tracks ordered by `play_count DESC`.
  mostPlayed,

  /// Tracks ordered by `created_at_ms DESC`.
  recentlyAdded,

  /// All favorited songs (`song` and `local_song`).
  favorites,

  /// Local device tracks (`TrackSourceType.local`).
  localOnly,

  /// Offline-playable tracks (`local` and `download`).
  downloadedOffline,

  /// User-configured rule combining source filter and minimum play count.
  custom,
}

/// Sort modes for user and smart playlists on Library (`#14`).
enum PlaylistSortOption {
  /// Pinned playlists first, then most recently updated.
  pinnedFirst,

  /// Most recently created playlists first (`created_at_ms DESC`).
  recentlyCreated,

  /// Alphabetical by playlist name.
  nameAsc,

  /// Most recently updated playlists first.
  recentlyUpdated,

  /// Highest track count first.
  trackCountDesc,
}

/// Serialized rule governing a smart playlist's dynamic track query.
@freezed
sealed class SmartPlaylistRule with _$SmartPlaylistRule {
  /// Creates a [SmartPlaylistRule].
  const factory SmartPlaylistRule({
    required SmartPlaylistKind kind,
    TrackSourceType? sourceFilter,
    @Default(0) int minPlayCount,
    @Default(50) int limit,
  }) = _SmartPlaylistRule;

  /// Deserializes a [SmartPlaylistRule] from JSON.
  factory SmartPlaylistRule.fromJson(Map<String, Object?> json) =>
      _$SmartPlaylistRuleFromJson(json);
}

/// Summary metadata for a local or smart playlist stored in SQLite `playlists`.
@freezed
sealed class PlaylistSummary with _$PlaylistSummary {
  /// Creates a [PlaylistSummary].
  const factory PlaylistSummary({
    required String id,
    required String name,
    String? description,
    String? artworkPath,
    @Default(false) bool isSmart,
    SmartPlaylistRule? smartRule,
    @Default(false) bool isFavorite,
    @Default(false) bool isPinned,
    String? collectionTag,
    @Default(0) int trackCount,
    @Default(0) int totalDurationMs,
    required int createdAtMs,
    required int updatedAtMs,
  }) = _PlaylistSummary;

  /// Deserializes a [PlaylistSummary] from JSON.
  factory PlaylistSummary.fromJson(Map<String, Object?> json) =>
      _$PlaylistSummaryFromJson(json);
}

/// Resolved playlist summary paired with its ordered tracks.
final class PlaylistDetailBundle {
  /// Creates a [PlaylistDetailBundle].
  const PlaylistDetailBundle({required this.summary, required this.tracks});

  /// Playlist metadata summary.
  final PlaylistSummary summary;

  /// Ordered tracks belonging to the playlist (or resolved by smart rule).
  final List<Track> tracks;
}

/// Result of importing a playlist file (`.m3u8`/`.m3u` or `.json`).
final class ImportedPlaylistData {
  /// Creates an [ImportedPlaylistData].
  const ImportedPlaylistData({
    required this.name,
    this.description,
    this.collectionTag,
    required this.tracks,
  });

  /// Parsed playlist name.
  final String name;

  /// Optional description.
  final String? description;

  /// Optional custom collection tag.
  final String? collectionTag;

  /// Parsed tracks ready to insert into SQLite.
  final List<Track> tracks;
}

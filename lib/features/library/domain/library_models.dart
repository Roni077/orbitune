import 'package:orbitune/features/player/domain/track.dart';

/// Source filter applied to tracks displayed in Music Library (`#14`).
enum LibrarySourceFilter {
  /// Show all tracks regardless of source.
  all,

  /// Online streaming sources (`youtubeMusic`, `directUrl`, `radio`).
  online,

  /// Authorized offline downloads (`download`).
  downloaded,

  /// Local device audio files (`local`).
  local,
}

/// Sort modes for tracks in Music Library (`#14`).
enum LibraryTrackSort {
  /// Most recently added (`created_at_ms DESC`).
  dateAdded,

  /// Alphabetical by track title.
  title,

  /// Alphabetical by artist name.
  artist,

  /// Highest play count first (`play_count DESC`).
  playCount,

  /// Longest duration first (`duration_ms DESC`).
  duration,
}

/// Tabs displayed on the Favorites screen (`#13`).
enum FavoriteCategory {
  /// Online and direct favorite songs (`entity_type = 'song'`).
  songs,

  /// Favorite local audio files (`entity_type = 'local_song'`).
  localSongs,

  /// Favorite artists (`entity_type = 'artist'`).
  artists,

  /// Favorite albums (`entity_type = 'album'`).
  albums,

  /// Favorite playlists (`entity_type = 'playlist'`).
  playlists,
}

/// Domain representation of a row in SQLite `favorites`.
final class FavoriteEntry {
  /// Creates a [FavoriteEntry].
  const FavoriteEntry({
    required this.entityType,
    required this.entityId,
    required this.title,
    this.subtitle,
    this.artworkUrl,
    this.track,
    required this.createdAtMs,
  });

  /// One of `song`, `local_song`, `artist`, `album`, or `playlist`.
  final String entityType;

  /// Target entity identifier.
  final String entityId;

  /// Primary display title.
  final String title;

  /// Artist, author, or count subtitle.
  final String? subtitle;

  /// Artwork URL or local image path.
  final String? artworkUrl;

  /// Full [Track] when [entityType] represents a song.
  final Track? track;

  /// Epoch milliseconds when favorited.
  final int createdAtMs;
}

/// Domain representation of a `playback_history` entry joined with `tracks`.
final class PlaybackHistoryEntry {
  /// Creates a [PlaybackHistoryEntry].
  const PlaybackHistoryEntry({
    required this.historyId,
    required this.track,
    required this.playedAtMs,
    required this.durationPlayedMs,
    required this.completed,
  });

  /// Primary key in `playback_history`.
  final int historyId;

  /// Played [Track].
  final Track track;

  /// Epoch milliseconds when playback started.
  final int playedAtMs;

  /// Listen duration recorded for this play event.
  final int durationPlayedMs;

  /// Whether playback reached completion.
  final bool completed;
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'lyrics_models.freezed.dart';
part 'lyrics_models.g.dart';

/// Origin source of a resolved [LyricsEntry].
enum LyricsSource {
  /// Embedded ID3 / Vorbis / MP4 tag inside a local audio file.
  embedded,

  /// Sidecar `.lrc` file co-located with a local or downloaded track.
  lrcSidecar,

  /// Manually imported `.lrc` or `.txt` lyrics file.
  imported,

  /// Plain lyrics retrieved from YouTube Music.
  ytMusic,

  /// Synced or plain lyrics retrieved from open-source LRCLIB.
  lrclib,
}

/// Persisted and resolved lyrics payload for a track (`lyrics_cache`).
@freezed
sealed class LyricsEntry with _$LyricsEntry {
  const LyricsEntry._();

  /// Creates a [LyricsEntry].
  const factory LyricsEntry({
    required String trackKey,
    String? syncedLrc,
    String? plainLyrics,
    required LyricsSource source,
    @Default(0) int offsetMs,
    @Default(0) int updatedAtMs,
  }) = _LyricsEntry;

  /// Deserializes a [LyricsEntry] from JSON.
  factory LyricsEntry.fromJson(Map<String, Object?> json) =>
      _$LyricsEntryFromJson(json);

  /// Reconstructs a [LyricsEntry] from an SQLite `lyrics_cache` row.
  factory LyricsEntry.fromSqliteRow(Map<String, Object?> row) {
    final sourceName = row['source'] as String? ?? 'imported';
    final mappedSource = switch (sourceName) {
      'embedded' => LyricsSource.embedded,
      'lrc_sidecar' || 'lrcSidecar' => LyricsSource.lrcSidecar,
      'ytmusic' || 'ytMusic' => LyricsSource.ytMusic,
      'lrclib' => LyricsSource.lrclib,
      _ => LyricsSource.imported,
    };
    return LyricsEntry(
      trackKey: row['track_key'] as String,
      syncedLrc: row['synced_lrc'] as String?,
      plainLyrics: row['plain_lyrics'] as String?,
      source: mappedSource,
      offsetMs: (row['offset_ms'] as num?)?.toInt() ?? 0,
      updatedAtMs: (row['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }

  /// Whether time-synced LRC timestamps are present.
  bool get hasSynced => syncedLrc != null && syncedLrc!.trim().isNotEmpty;

  /// Whether any synced or static lyrics text is available.
  bool get hasAny =>
      hasSynced || (plainLyrics != null && plainLyrics!.trim().isNotEmpty);

  /// Best available lyrics text (synced LRC preferred over plain text).
  String get displayText => hasSynced ? syncedLrc! : (plainLyrics ?? '');
}

import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'track.freezed.dart';
part 'track.g.dart';

/// Origin source classifying how a [Track] is resolved and whether it may be
/// downloaded for offline storage.
enum TrackSourceType {
  /// Streamed from YouTube Music (strictly streaming-only; never downloadable).
  youtubeMusic,

  /// Local audio file scanned from device storage.
  local,

  /// Authorized audio file downloaded to Orbitune offline storage.
  download,

  /// Direct HTTP/HTTPS/HLS/M3U8 audio URL.
  directUrl,

  /// Internet radio stream station.
  radio,
}

/// Supported audio container and streaming formats.
enum AudioCodec {
  /// MPEG-1/2 Audio Layer III.
  mp3,

  /// Advanced Audio Coding / M4A.
  aac,

  /// Free Lossless Audio Codec.
  flac,

  /// Ogg Vorbis / Opus.
  ogg,

  /// Waveform Audio File Format.
  wav,

  /// HTTP Live Streaming adaptive stream.
  hls,

  /// M3U8 playlist-backed HLS stream.
  m3u8,

  /// Unspecified or dynamically negotiated codec.
  unknown,
}

/// Immutable domain model representing a playable audio track across all
/// Orbitune sources.
@freezed
sealed class Track with _$Track {
  const Track._();

  /// Creates a [Track].
  const factory Track({
    required String id,
    required TrackSourceType sourceType,
    String? externalId,
    required String title,
    required String artist,
    String? album,
    String? albumId,
    String? artistId,
    @Default(0) int durationMs,
    String? artworkUrl,
    String? localPath,
    int? fileSizeBytes,
    @Default(AudioCodec.unknown) AudioCodec codec,
    int? bitrateKbps,
    double? replayGainDb,
    @Default(false) bool isDownloadable,
    @Default(0) int playCount,
    int? lastPlayedAtMs,
    @Default(0) int createdAtMs,
    @Default(0) int updatedAtMs,
    String? streamUri,
    Map<String, String>? headers,
    @Default(false) bool isLiveStream,
  }) = _Track;

  /// Deserializes a [Track] from a JSON map.
  factory Track.fromJson(Map<String, Object?> json) => _$TrackFromJson(json);

  /// Reconstructs a [Track] from an SQLite `tracks` table row.
  factory Track.fromSqliteRow(Map<String, Object?> row) {
    final sourceName = row['source_type'] as String? ?? 'directUrl';
    final codecName = row['codec'] as String? ?? 'unknown';
    final parsedSource = TrackSourceType.values.firstWhere(
      (TrackSourceType e) => e.name == sourceName,
      orElse: () => TrackSourceType.directUrl,
    );
    final extId = row['external_id'] as String?;
    final restoredStreamUri =
        (extId != null &&
            (extId.startsWith('http://') || extId.startsWith('https://')) &&
            (parsedSource == TrackSourceType.directUrl ||
                parsedSource == TrackSourceType.radio ||
                parsedSource == TrackSourceType.download))
        ? extId
        : null;
    return Track(
      id: row['id'] as String,
      sourceType: parsedSource,
      externalId: extId,
      title: row['title'] as String? ?? 'Unknown Title',
      artist: row['artist'] as String? ?? 'Unknown Artist',
      album: row['album'] as String?,
      albumId: row['album_id'] as String?,
      artistId: row['artist_id'] as String?,
      durationMs: (row['duration_ms'] as num?)?.toInt() ?? 0,
      artworkUrl: row['artwork_url'] as String?,
      localPath: row['local_path'] as String?,
      fileSizeBytes: (row['file_size_bytes'] as num?)?.toInt(),
      codec: AudioCodec.values.firstWhere(
        (AudioCodec e) => e.name == codecName,
        orElse: () => AudioCodec.unknown,
      ),
      bitrateKbps: (row['bitrate_kbps'] as num?)?.toInt(),
      replayGainDb: (row['replay_gain_db'] as num?)?.toDouble(),
      isDownloadable: ((row['is_downloadable'] as num?)?.toInt() ?? 0) == 1,
      playCount: (row['play_count'] as num?)?.toInt() ?? 0,
      lastPlayedAtMs: (row['last_played_at_ms'] as num?)?.toInt(),
      createdAtMs: (row['created_at_ms'] as num?)?.toInt() ?? 0,
      updatedAtMs: (row['updated_at_ms'] as num?)?.toInt() ?? 0,
      streamUri: restoredStreamUri,
    );
  }

  /// Reconstructs a [Track] from an `audio_service` [MediaItem].
  factory Track.fromMediaItem(MediaItem item) {
    final extras = item.extras ?? const <String, Object?>{};
    final rawTrackJson = extras['trackJson'];
    if (rawTrackJson is String && rawTrackJson.isNotEmpty) {
      final decoded = jsonDecode(rawTrackJson);
      if (decoded is Map<String, Object?>) {
        return Track.fromJson(decoded);
      }
    }
    final sourceName = extras['sourceType'] as String? ?? 'directUrl';
    final codecName = extras['codec'] as String? ?? 'unknown';
    return Track(
      id: item.id,
      sourceType: TrackSourceType.values.firstWhere(
        (TrackSourceType e) => e.name == sourceName,
        orElse: () => TrackSourceType.directUrl,
      ),
      externalId: extras['externalId'] as String?,
      title: item.title,
      artist: item.artist ?? 'Unknown Artist',
      album: item.album,
      albumId: extras['albumId'] as String?,
      artistId: extras['artistId'] as String?,
      durationMs: item.duration?.inMilliseconds ?? 0,
      artworkUrl: item.artUri?.toString(),
      localPath: extras['localPath'] as String?,
      codec: AudioCodec.values.firstWhere(
        (AudioCodec e) => e.name == codecName,
        orElse: () => AudioCodec.unknown,
      ),
      streamUri: extras['streamUri'] as String?,
      isLiveStream: extras['isLiveStream'] == true,
      isDownloadable: extras['isDownloadable'] == true,
    );
  }

  /// Duration of the track as a [Duration].
  Duration get duration => Duration(milliseconds: durationMs);

  /// Whether this track is eligible for authorized offline downloading.
  ///
  /// Enforces the YouTube Music ToS invariant: YouTube Music items are always
  /// streaming-only.
  bool get canDownload =>
      isDownloadable && sourceType != TrackSourceType.youtubeMusic;

  static final RegExp _topicSuffixPattern = RegExp(
    r'(?:^|\s+)[-–—]\s*topic\s*$',
    caseSensitive: false,
  );

  /// Trims whitespace and removes a trailing YouTube Music `- Topic` /
  /// `– Topic` / `— Topic` channel suffix (case-insensitive).
  static String normalizeArtistName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed.replaceFirst(_topicSuffixPattern, '').trim();
  }

  /// Whether playback relies on remote network transport rather than local
  /// storage.
  bool get isRemoteSource =>
      sourceType != TrackSourceType.local &&
      sourceType != TrackSourceType.download;

  /// Converts this track into an SQLite `tracks` row map.
  Map<String, Object?> toSqliteRow({int? nowMs}) {
    final timestamp = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    return <String, Object?>{
      'id': id,
      'source_type': sourceType.name,
      'external_id': externalId ?? streamUri,
      'title': title,
      'artist': artist,
      'album': album,
      'album_id': albumId,
      'artist_id': artistId,
      'duration_ms': durationMs,
      'artwork_url': artworkUrl,
      'local_path': localPath,
      'file_size_bytes': fileSizeBytes,
      'codec': codec.name,
      'bitrate_kbps': bitrateKbps,
      'replay_gain_db': replayGainDb,
      'is_downloadable': canDownload ? 1 : 0,
      'play_count': playCount,
      'last_played_at_ms': lastPlayedAtMs,
      'created_at_ms': createdAtMs > 0 ? createdAtMs : timestamp,
      'updated_at_ms': updatedAtMs > 0 ? updatedAtMs : timestamp,
    };
  }

  /// Converts this track into an `audio_service` [MediaItem] for system media
  /// notifications and lock-screen metadata.
  MediaItem toMediaItem() {
    Uri? artUri;
    final art = artworkUrl;
    if (art != null && art.isNotEmpty) {
      artUri = Uri.tryParse(art);
    }

    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      artUri: artUri,
      playable: true,
      extras: <String, Object?>{
        'sourceType': sourceType.name,
        'externalId': externalId,
        'albumId': albumId,
        'artistId': artistId,
        'localPath': localPath,
        'codec': codec.name,
        'streamUri': streamUri,
        'isLiveStream': isLiveStream,
        'isDownloadable': canDownload,
        'trackJson': jsonEncode(toJson()),
      },
    );
  }
}

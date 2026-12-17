import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';

part 'radio_models.freezed.dart';
part 'radio_models.g.dart';

/// Persisted internet radio station stored in SQLite `radio_stations`
/// (`FEAT-14-01` .. `FEAT-14-12`).
@freezed
sealed class RadioStation with _$RadioStation {
  const RadioStation._();

  /// Creates a [RadioStation].
  const factory RadioStation({
    required String id,
    required String name,
    required String streamUrl,
    String? category,
    String? artworkUrl,
    String? country,
    String? codec,
    int? bitrateKbps,
    @Default(false) bool isFavorite,
    @Default(true) bool isCustom,
    @Default(0) int createdAtMs,
  }) = _RadioStation;

  /// Deserializes a [RadioStation] from JSON.
  factory RadioStation.fromJson(Map<String, Object?> json) =>
      _$RadioStationFromJson(json);

  /// Reconstructs a [RadioStation] from an SQLite `radio_stations` row.
  factory RadioStation.fromSqliteRow(Map<String, Object?> row) {
    return RadioStation(
      id: row['id'] as String,
      name: row['name'] as String? ?? 'Internet Radio',
      streamUrl: row['stream_url'] as String,
      category: row['category'] as String?,
      artworkUrl: row['artwork_url'] as String?,
      country: row['country'] as String?,
      codec: row['codec'] as String?,
      bitrateKbps: (row['bitrate_kbps'] as num?)?.toInt(),
      isFavorite: ((row['is_favorite'] as num?)?.toInt() ?? 0) == 1,
      isCustom: ((row['is_custom'] as num?)?.toInt() ?? 1) == 1,
      createdAtMs: (row['created_at_ms'] as num?)?.toInt() ?? 0,
    );
  }

  /// Converts this station into an SQLite `radio_stations` row map.
  Map<String, Object?> toSqliteRow({int? nowMs}) {
    return <String, Object?>{
      'id': id,
      'name': name,
      'stream_url': streamUrl,
      'category': category,
      'artwork_url': artworkUrl,
      'country': country,
      'codec': codec,
      'bitrate_kbps': bitrateKbps,
      'is_favorite': isFavorite ? 1 : 0,
      'is_custom': isCustom ? 1 : 0,
      'created_at_ms': createdAtMs > 0
          ? createdAtMs
          : (nowMs ?? DateTime.now().millisecondsSinceEpoch),
    };
  }

  /// Maps this radio station to a playable live [Track] (`TrackSourceType.radio`).
  Track toTrack() {
    final parsedUri = Uri.tryParse(streamUrl);
    final resolvedCodec = _parseCodec(codec, parsedUri);
    final subtitle = <String>[
      if (category != null && category!.trim().isNotEmpty) category!.trim(),
      if (country != null && country!.trim().isNotEmpty) country!.trim(),
    ].join(' • ');

    return Track(
      id: 'radio_$id',
      sourceType: TrackSourceType.radio,
      externalId: streamUrl,
      title: name,
      artist: subtitle.isNotEmpty ? subtitle : 'Internet Radio',
      artworkUrl: artworkUrl,
      codec: resolvedCodec,
      bitrateKbps: bitrateKbps,
      isDownloadable: false,
      streamUri: streamUrl,
      isLiveStream: true,
    );
  }

  static AudioCodec _parseCodec(String? rawCodec, Uri? uri) {
    if (rawCodec != null && rawCodec.trim().isNotEmpty) {
      final normalized = rawCodec.trim().toLowerCase();
      for (final value in AudioCodec.values) {
        if (value.name == normalized) {
          return value;
        }
      }
      if (normalized.contains('aac')) return AudioCodec.aac;
      if (normalized.contains('mp3') || normalized.contains('mpeg')) {
        return AudioCodec.mp3;
      }
      if (normalized.contains('ogg') || normalized.contains('vorbis')) {
        return AudioCodec.ogg;
      }
      if (normalized.contains('flac')) return AudioCodec.flac;
      if (normalized.contains('hls') || normalized.contains('m3u8')) {
        return AudioCodec.hls;
      }
    }
    if (uri != null) {
      return StreamingFormatDetector.detectFromUri(uri);
    }
    return AudioCodec.unknown;
  }
}

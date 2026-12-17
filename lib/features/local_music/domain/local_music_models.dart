import 'package:orbitune/features/player/domain/track.dart';

/// Supported sort orders on Local Music (`#15`).
enum LocalTrackSort {
  /// Alphabetical by track title (`FEAT-16-08`).
  title,

  /// Alphabetical by artist name (`FEAT-16-09`).
  artist,

  /// Alphabetical by album name (`FEAT-16-10`).
  album,

  /// Longest duration first (`FEAT-16-11`).
  duration,

  /// Most recently added first (`FEAT-16-12`).
  dateAdded,
}

/// Raw audio file candidate returned by [LocalMediaScanner] before metadata
/// enrichment.
final class LocalAudioCandidate {
  /// Creates a [LocalAudioCandidate].
  const LocalAudioCandidate({
    required this.id,
    required this.uri,
    this.filePath,
    this.title,
    this.artist,
    this.album,
    this.albumId,
    this.durationMs = 0,
    this.sizeBytes,
    this.dateAddedMs = 0,
    this.mimeType,
  });

  /// MediaStore or deterministic file identifier.
  final String id;

  /// `content://` or `file://` URI.
  final String uri;

  /// Direct filesystem path when readable by Dart.
  final String? filePath;

  /// Optional title reported by MediaStore.
  final String? title;

  /// Optional artist reported by MediaStore.
  final String? artist;

  /// Optional album reported by MediaStore.
  final String? album;

  /// Optional MediaStore album ID.
  final String? albumId;

  /// Duration in milliseconds.
  final int durationMs;

  /// File size in bytes.
  final int? sizeBytes;

  /// Date added in epoch milliseconds.
  final int dateAddedMs;

  /// Audio MIME type.
  final String? mimeType;
}

/// Extracted ID3/Vorbis/MP4 metadata, artwork path, ReplayGain, and lyrics for a
/// local audio file.
final class ExtractedLocalMetadata {
  /// Creates an [ExtractedLocalMetadata].
  const ExtractedLocalMetadata({
    this.title,
    this.artist,
    this.album,
    this.durationMs,
    this.bitrateKbps,
    this.trackNumber,
    this.replayGainDb,
    this.embeddedLyrics,
    this.artworkFilePath,
  });

  /// Extracted tag title.
  final String? title;

  /// Extracted tag artist.
  final String? artist;

  /// Extracted tag album.
  final String? album;

  /// Extracted duration in milliseconds.
  final int? durationMs;

  /// Extracted bitrate in kbps.
  final int? bitrateKbps;

  /// Extracted track number within album.
  final int? trackNumber;

  /// Extracted ReplayGain track adjustment in dB.
  final double? replayGainDb;

  /// Embedded USLT/SYLT/LYRICS text if present.
  final String? embeddedLyrics;

  /// Cached extracted cover artwork file path on disk.
  final String? artworkFilePath;
}

/// Directory bucket grouping local tracks via `package:path` (`FEAT-16-02`).
final class LocalFolderGroup {
  /// Creates a [LocalFolderGroup].
  const LocalFolderGroup({
    required this.folderPath,
    required this.folderName,
    required this.tracks,
  });

  /// Canonical parent directory path.
  final String folderPath;

  /// Human-readable folder name (`PathUtils.basename`).
  final String folderName;

  /// Tracks stored directly inside [folderPath].
  final List<Track> tracks;
}

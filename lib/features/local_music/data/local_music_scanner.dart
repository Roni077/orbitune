import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:permission_handler/permission_handler.dart';

const Set<String> _supportedLocalExtensions = <String>{
  '.mp3',
  '.m4a',
  '.aac',
  '.flac',
  '.ogg',
  '.opus',
  '.wav',
};

/// Abstraction over platform MediaStore and folder scanning for testability.
abstract interface class LocalMediaScanner {
  /// Scans device audio via Android `MediaStore.Audio.Media`.
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore();

  /// Recursively scans [directoryPath] for supported audio files.
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(String directoryPath);
}

/// Default [LocalMediaScanner] backed by `LocalMediaStoreChannel.kt` and
/// `permission_handler`.
final class MethodChannelLocalMediaScanner implements LocalMediaScanner {
  /// Creates a [MethodChannelLocalMediaScanner].
  MethodChannelLocalMediaScanner({
    MethodChannel? channel,
    this._permissionRequester,
  }) : _channel =
           channel ?? const MethodChannel(AppConstants.localMediaChannelName);

  final MethodChannel _channel;
  final Future<bool> Function()? _permissionRequester;

  Future<Result<void>> _ensurePermission() async {
    final customRequester = _permissionRequester;
    if (customRequester != null) {
      final ok = await customRequester();
      if (!ok) {
        return const Result.failure(
          PermissionFailure(
            'Audio storage permission is needed to scan local music.',
            permissionName: 'READ_MEDIA_AUDIO',
          ),
        );
      }
      return const Result.success(null);
    }

    if (!Platform.isAndroid) {
      return const Result.success(null);
    }

    var status = await Permission.audio.status;
    if (!status.isGranted) {
      status = await Permission.audio.request();
    }
    if (!status.isGranted) {
      var legacy = await Permission.storage.status;
      if (!legacy.isGranted) {
        legacy = await Permission.storage.request();
      }
      if (legacy.isGranted) {
        return const Result.success(null);
      }
      return Result.failure(
        PermissionFailure(
          'Allow audio permission to browse and play local music files.',
          permissionName: 'READ_MEDIA_AUDIO',
          isPermanentlyDenied:
              status.isPermanentlyDenied || legacy.isPermanentlyDenied,
        ),
      );
    }
    return const Result.success(null);
  }

  @override
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore() async {
    final perm = await _ensurePermission();
    if (perm case FailureResult<void>(:final failure)) {
      return Result.failure(failure);
    }

    try {
      final rawList = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'scanAudioFiles',
      );
      if (rawList == null) {
        return const Result.success(<LocalAudioCandidate>[]);
      }
      final candidates = <LocalAudioCandidate>[];
      for (final raw in rawList) {
        final id = raw['id']?.toString();
        final uri = raw['uri']?.toString();
        if (id == null || uri == null) continue;
        candidates.add(
          LocalAudioCandidate(
            id: 'local_$id',
            uri: uri,
            filePath: raw['filePath']?.toString(),
            title: raw['title']?.toString(),
            artist: raw['artist']?.toString(),
            album: raw['album']?.toString(),
            albumId: raw['albumId']?.toString(),
            durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
            sizeBytes: (raw['sizeBytes'] as num?)?.toInt(),
            dateAddedMs: (raw['dateAddedMs'] as num?)?.toInt() ?? 0,
            mimeType: raw['mimeType']?.toString(),
          ),
        );
      }
      return Result.success(candidates);
    } on PlatformException catch (error) {
      if (error.code == 'PERMISSION_DENIED') {
        return const Result.failure(
          PermissionFailure(
            'Allow audio storage permission to scan local files.',
            permissionName: 'READ_MEDIA_AUDIO',
          ),
        );
      }
      return Result.failure(
        UnexpectedFailure(
          error.message ?? 'Could not scan device music library.',
          cause: error,
        ),
      );
    } on MissingPluginException {
      return const Result.success(<LocalAudioCandidate>[]);
    }
  }

  @override
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(
    String directoryPath,
  ) async {
    try {
      final canonical = PathUtils.canonicalize(directoryPath);
      final dir = Directory(canonical);
      if (!await dir.exists()) {
        return const Result.failure(
          ValidationFailure('Selected folder does not exist.'),
        );
      }

      final candidates = <LocalAudioCandidate>[];
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final ext = PathUtils.extension(entity.path);
        if (!_supportedLocalExtensions.contains(ext)) continue;

        final stat = await entity.stat();
        final canonicalFile = PathUtils.canonicalize(entity.path);
        candidates.add(
          LocalAudioCandidate(
            id: 'local_file_${canonicalFile.hashCode.abs()}',
            uri: PathUtils.toUri(canonicalFile).toString(),
            filePath: canonicalFile,
            title: PathUtils.withoutExtension(
              PathUtils.basename(canonicalFile),
            ),
            sizeBytes: stat.size,
            dateAddedMs: stat.modified.millisecondsSinceEpoch,
          ),
        );
      }
      return Result.success(candidates);
    } catch (error) {
      return Result.failure(
        UnexpectedFailure('Could not scan selected folder.', cause: error),
      );
    }
  }
}

/// Top-level isolate function extracting ID3/Vorbis/MP4 metadata, ReplayGain,
/// embedded lyrics, and cover art bytes via `audio_metadata_reader`.
Map<String, Object?> _extractMetadataInIsolate(Map<String, Object?> input) {
  final filePath = input['filePath'] as String;
  final artworkDirPath = input['artworkDirPath'] as String?;
  final trackId = input['trackId'] as String;
  final file = File(filePath);
  if (!file.existsSync()) {
    return const <String, Object?>{};
  }

  String? title;
  String? artist;
  String? album;
  int? durationMs;
  int? bitrateKbps;
  int? trackNumber;
  String? embeddedLyrics;
  String? artworkPath;
  double? replayGainDb;

  try {
    final meta = readMetadata(file, getImage: true);
    title = meta.title?.trim();
    artist = meta.artist?.trim();
    album = meta.album?.trim();
    durationMs = meta.duration?.inMilliseconds;
    bitrateKbps = meta.bitrate != null ? (meta.bitrate! / 1000).round() : null;
    trackNumber = meta.trackNumber;
    embeddedLyrics = meta.lyrics?.trim();

    if (meta.pictures.isNotEmpty &&
        artworkDirPath != null &&
        artworkDirPath.isNotEmpty) {
      final pic = meta.pictures.first;
      if (pic.bytes.isNotEmpty) {
        final ext = pic.mimetype.toLowerCase().contains('png')
            ? '.png'
            : '.jpg';
        final dir = Directory(artworkDirPath);
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        final outPath = PathUtils.join(artworkDirPath, '$trackId$ext');
        File(outPath).writeAsBytesSync(pic.bytes, flush: true);
        artworkPath = outPath;
      }
    }
  } catch (_) {
    // Graceful fallback if container has unsupported or corrupt tags.
  }

  try {
    final tag = readAllMetadata(file, getImage: false);
    if (tag is VorbisMetadata) {
      final rawGain =
          tag.replayGainTrackGain.firstOrNull ??
          tag.replayGainAlbumGain.firstOrNull;
      replayGainDb ??= _parseReplayGainDb(rawGain);
      embeddedLyrics ??= tag.lyric?.trim();
    } else if (tag is Mp3Metadata) {
      final rawGain =
          tag.customMetadata['REPLAYGAIN_TRACK_GAIN'] ??
          tag.customMetadata['replaygain_track_gain'] ??
          tag.customMetadata['REPLAYGAIN_ALBUM_GAIN'];
      replayGainDb ??= _parseReplayGainDb(rawGain);
      embeddedLyrics ??= tag.lyric?.trim();
    }
  } catch (_) {
    // Ignore optional ReplayGain tag parse errors.
  }

  return <String, Object?>{
    'title': title,
    'artist': artist,
    'album': album,
    'durationMs': durationMs,
    'bitrateKbps': bitrateKbps,
    'trackNumber': trackNumber,
    'replayGainDb': replayGainDb,
    'embeddedLyrics': embeddedLyrics,
    'artworkFilePath': artworkPath,
  };
}

double? _parseReplayGainDb(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final cleaned = raw.toLowerCase().replaceAll('db', '').trim();
  return double.tryParse(cleaned);
}

/// Extracts metadata, ReplayGain, embedded lyrics, and cover art from a local
/// audio file in a background isolate.
Future<ExtractedLocalMetadata> extractLocalAudioMetadata({
  required String filePath,
  required String trackId,
  String? artworkDirPath,
}) async {
  final raw = await compute(_extractMetadataInIsolate, <String, Object?>{
    'filePath': filePath,
    'trackId': trackId,
    'artworkDirPath': artworkDirPath,
  });
  return ExtractedLocalMetadata(
    title: raw['title'] as String?,
    artist: raw['artist'] as String?,
    album: raw['album'] as String?,
    durationMs: (raw['durationMs'] as num?)?.toInt(),
    bitrateKbps: (raw['bitrateKbps'] as num?)?.toInt(),
    trackNumber: (raw['trackNumber'] as num?)?.toInt(),
    replayGainDb: (raw['replayGainDb'] as num?)?.toDouble(),
    embeddedLyrics: raw['embeddedLyrics'] as String?,
    artworkFilePath: raw['artworkFilePath'] as String?,
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:path_provider/path_provider.dart';

/// Manages bounded disk cache files for progressive audio streams.
final class StreamingCacheManager {
  /// Creates a [StreamingCacheManager].
  StreamingCacheManager({required this._logger, this._baseDirectoryProvider});

  final AppLogger _logger;
  final Future<Directory> Function()? _baseDirectoryProvider;

  /// Resolves and ensures the audio stream cache directory exists.
  Future<Directory> resolveCacheDirectory() async {
    final base = _baseDirectoryProvider != null
        ? await _baseDirectoryProvider()
        : await getTemporaryDirectory();
    final cacheDir = Directory(
      PathUtils.join(base.path, AppConstants.audioCacheSubdir),
    );
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  /// Resolves a deterministic local cache [File] for [trackId] and [uri],
  /// cleaning up empty/corrupt zero-byte leftovers from aborted streams.
  Future<File> cacheFileFor(String trackId, Uri uri) async {
    final dir = await resolveCacheDirectory();
    final safeKey = base64Url.encode(utf8.encode(trackId)).replaceAll('=', '');
    final ext = PathUtils.extension(uri.path);
    final fileName = ext.isEmpty ? '$safeKey.audio' : '$safeKey$ext';
    final file = File(PathUtils.join(dir.path, fileName));
    if (await file.exists()) {
      final length = await file.length();
      if (length == 0) {
        await file.delete();
      }
    }
    return file;
  }

  /// Removes any cached audio file associated with [trackId].
  Future<void> invalidateTrack(String trackId) async {
    try {
      final dir = await resolveCacheDirectory();
      final safeKey = base64Url
          .encode(utf8.encode(trackId))
          .replaceAll('=', '');
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File &&
            PathUtils.basename(entity.path).startsWith(safeKey)) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Ignore cleanup errors on cache invalidation.
    }
  }

  /// Evicts oldest cached stream files whenever total cached bytes exceed
  /// [maxCacheSizeMb].
  Future<void> enforceLimit(int maxCacheSizeMb) async {
    if (maxCacheSizeMb <= 0) {
      await clearCache();
      return;
    }

    try {
      final dir = await resolveCacheDirectory();
      final entries = <({File file, int bytes, DateTime modified})>[];
      var totalBytes = 0;

      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final stat = await entity.stat();
          totalBytes += stat.size;
          entries.add((
            file: entity,
            bytes: stat.size,
            modified: stat.modified,
          ));
        }
      }

      final limitBytes = maxCacheSizeMb * 1024 * 1024;
      if (totalBytes <= limitBytes) {
        return;
      }

      entries.sort((a, b) => a.modified.compareTo(b.modified));
      for (final entry in entries) {
        if (totalBytes <= limitBytes) {
          break;
        }
        await entry.file.delete();
        totalBytes -= entry.bytes;
      }
    } catch (error, stack) {
      _logger.warning(
        'StreamingCache',
        'Failed to enforce stream cache limit: $error',
      );
      _logger.debug('StreamingCache', stack.toString());
    }
  }

  /// Deletes all cached progressive audio files.
  Future<void> clearCache() async {
    try {
      final dir = await resolveCacheDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (error) {
      _logger.warning(
        'StreamingCache',
        'Failed to clear audio stream cache: $error',
      );
    }
  }
}

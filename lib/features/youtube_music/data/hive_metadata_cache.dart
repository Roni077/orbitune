import 'dart:convert';

import 'package:hive_ce/hive.dart';
import 'package:orbitune/core/logging/app_logger.dart';

/// Represents a decoded JSON entry retrieved from [HiveMetadataCache].
final class MetadataCacheEntry {
  /// Creates a [MetadataCacheEntry].
  const MetadataCacheEntry({
    required this.payload,
    required this.isStale,
    required this.cachedAtMs,
  });

  /// Decoded JSON map payload.
  final Map<String, Object?> payload;

  /// `true` when the entry exceeded its TTL and is only valid as an offline
  /// fallback.
  final bool isStale;

  /// Epoch timestamp in milliseconds when the entry was written.
  final int cachedAtMs;
}

/// TTL-aware JSON cache backed by a `hive_ce` [Box<String>] with an automatic
/// in-memory fallback when running in host tests without Hive initialized.
final class HiveMetadataCache {
  /// Creates a [HiveMetadataCache].
  HiveMetadataCache({
    required this._logger,
    this._box,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppLogger _logger;
  final Box<String>? _box;
  final DateTime Function() _clock;
  final Map<String, String> _memoryFallback = <String, String>{};
  static const int _maxMemoryFallbackEntries = 80;

  /// Reads a cached payload for [key].
  ///
  /// When [allowStale] is `false`, expired entries return `null`.
  /// When [allowStale] is `true`, expired entries are returned with
  /// `isStale = true`.
  MetadataCacheEntry? read(String key, {bool allowStale = false}) {
    final raw = _box?.get(key) ?? _memoryFallback[key];
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      final envelope = decoded.map(
        (Object? k, Object? v) => MapEntry(k.toString(), v),
      );
      final cachedAtMs = (envelope['cachedAtMs'] as num?)?.toInt();
      final ttlMs = (envelope['ttlMs'] as num?)?.toInt();
      final payloadRaw = envelope['payload'];
      if (cachedAtMs == null || ttlMs == null || payloadRaw is! Map) {
        return null;
      }

      final payload = payloadRaw.map(
        (Object? k, Object? v) => MapEntry(k.toString(), v),
      );
      final nowMs = _clock().millisecondsSinceEpoch;
      final isExpired = nowMs - cachedAtMs > ttlMs;

      if (isExpired && !allowStale) {
        return null;
      }
      return MetadataCacheEntry(
        payload: payload,
        isStale: isExpired,
        cachedAtMs: cachedAtMs,
      );
    } catch (error) {
      _logger.warning('HiveCache', 'Ignoring corrupt cache key "$key": $error');
      return null;
    }
  }

  /// Writes [payload] under [key] with [ttl].
  Future<void> write(
    String key,
    Map<String, Object?> payload, {
    required Duration ttl,
  }) async {
    final encoded = jsonEncode(<String, Object?>{
      'cachedAtMs': _clock().millisecondsSinceEpoch,
      'ttlMs': ttl.inMilliseconds,
      'payload': payload,
    });
    final box = _box;
    if (box != null && box.isOpen) {
      await box.put(key, encoded);
      return;
    }
    _memoryFallback.remove(key);
    _memoryFallback[key] = encoded;
    while (_memoryFallback.length > _maxMemoryFallbackEntries) {
      _memoryFallback.remove(_memoryFallback.keys.first);
    }
  }

  /// Evicts expired or corrupt entries from both the Hive box and in-memory
  /// fallback, returning the number of removed keys.
  Future<int> pruneExpired() async {
    final nowMs = _clock().millisecondsSinceEpoch;
    var removed = 0;

    bool isExpiredOrCorrupt(String raw) {
      if (raw.isEmpty) {
        return true;
      }
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) {
          return true;
        }
        final cachedAtMs = (decoded['cachedAtMs'] as num?)?.toInt();
        final ttlMs = (decoded['ttlMs'] as num?)?.toInt();
        final payload = decoded['payload'];
        if (cachedAtMs == null || ttlMs == null || payload is! Map) {
          return true;
        }
        return nowMs - cachedAtMs > ttlMs;
      } catch (_) {
        return true;
      }
    }

    final memoryExpired = <String>[];
    for (final entry in _memoryFallback.entries) {
      if (isExpiredOrCorrupt(entry.value)) {
        memoryExpired.add(entry.key);
      }
    }
    for (final key in memoryExpired) {
      _memoryFallback.remove(key);
      removed++;
    }

    final box = _box;
    if (box != null && box.isOpen) {
      final boxExpired = <dynamic>[];
      for (final key in box.keys) {
        final raw = box.get(key);
        if (raw == null || isExpiredOrCorrupt(raw)) {
          boxExpired.add(key);
        }
      }
      if (boxExpired.isNotEmpty) {
        await box.deleteAll(boxExpired);
        removed += boxExpired.length;
      }
    }

    if (removed > 0) {
      _logger.info(
        'HiveCache',
        'Pruned $removed expired or corrupt cache entries',
      );
    }
    return removed;
  }

  /// Clears all entries from both the Hive box and in-memory fallback.
  Future<void> clear() async {
    _memoryFallback.clear();
    final box = _box;
    if (box != null && box.isOpen) {
      await box.clear();
    }
    _logger.info('HiveCache', 'Cleared YouTube Music metadata cache');
  }
}

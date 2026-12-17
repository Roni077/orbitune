import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:sqflite/sqflite.dart';

/// Tables included in user-facing JSON backups (ordered by foreign-key safety).
const List<String> _backupTables = <String>[
  'tracks',
  'favorites',
  'playlists',
  'playlist_tracks',
  'playback_history',
  'search_history',
  'radio_stations',
  'lyrics_cache',
  'equalizer_profiles',
];

/// Validated backup payload parsed in a background isolate.
final class BackupPayload {
  /// Creates a validated [BackupPayload].
  const BackupPayload({
    required this.formatVersion,
    required this.exportedAtMs,
    required this.tables,
    this.settings,
  });

  /// Schema format version of the backup file.
  final int formatVersion;

  /// Epoch milliseconds when the backup was generated.
  final int exportedAtMs;

  /// Table rows keyed by SQLite table name.
  final Map<String, List<Map<String, Object?>>> tables;

  /// Optional serialized settings snapshot.
  final Map<String, Object?>? settings;
}

/// Top-level isolate entrypoint serializing a backup map to formatted JSON.
String _encodeBackupInIsolate(Map<String, Object?> rawPayload) =>
    const JsonEncoder.withIndent('  ').convert(rawPayload);

/// Top-level isolate entrypoint validating and parsing a backup JSON string.
BackupPayload _decodeAndValidateBackupInIsolate(String jsonText) {
  final Object? decoded = jsonDecode(jsonText);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Backup root must be a JSON object.');
  }

  switch (decoded) {
    case {
      'formatVersion': final int version,
      'exportedAtMs': final int exportedAtMs,
      'tables': final Map<String, Object?> rawTables,
    }:
      if (version < 1 || version > AppConstants.backupFormatVersion) {
        throw FormatException('Unsupported backup version: $version.');
      }

      final parsedTables = <String, List<Map<String, Object?>>>{};
      for (final table in _backupTables) {
        final rawRows = rawTables[table];
        if (rawRows == null) {
          parsedTables[table] = <Map<String, Object?>>[];
          continue;
        }
        if (rawRows is! List<Object?>) {
          throw FormatException('Backup table "$table" must be a JSON list.');
        }

        final typedRows = <Map<String, Object?>>[];
        for (final row in rawRows) {
          if (row is! Map<String, Object?>) {
            throw FormatException(
              'Backup row in "$table" must be a JSON object.',
            );
          }
          typedRows.add(Map<String, Object?>.from(row));
        }
        parsedTables[table] = typedRows;
      }

      final rawSettings = decoded['settings'];
      if (rawSettings != null && rawSettings is! Map<String, Object?>) {
        throw const FormatException('Backup settings must be a JSON object.');
      }

      return BackupPayload(
        formatVersion: version,
        exportedAtMs: exportedAtMs,
        tables: parsedTables,
        settings: rawSettings is Map<String, Object?>
            ? Map<String, Object?>.from(rawSettings)
            : null,
      );

    default:
      throw const FormatException(
        'Backup JSON is missing required metadata (formatVersion, exportedAtMs, tables).',
      );
  }
}

/// Offloads JSON backup export and transactional SQLite restoration via `compute()`.
final class BackupService {
  /// Creates a [BackupService] backed by [databaseHelper] and [logger].
  const BackupService({required this._databaseHelper, required this._logger});

  final DatabaseHelper _databaseHelper;
  final AppLogger _logger;

  /// Exports user library data and optional [settingsSnapshot] to a JSON string.
  Future<Result<String>> exportToJson({
    Map<String, Object?>? settingsSnapshot,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final tables = <String, List<Map<String, Object?>>>{};

      for (final table in _backupTables) {
        tables[table] = await db.query(table);
      }

      final payload = <String, Object?>{
        'formatVersion': AppConstants.backupFormatVersion,
        'exportedAtMs': DateTime.now().toUtc().millisecondsSinceEpoch,
        'app': AppConstants.appName,
        'tables': tables,
        'settings': ?settingsSnapshot,
      };

      final jsonString = await compute(_encodeBackupInIsolate, payload);
      _logger.info(
        'Backup',
        'Exported JSON backup (${jsonString.length} chars)',
      );
      return Result.success(jsonString);
    } catch (error, stack) {
      _logger.error(
        'Backup',
        'Failed to export backup JSON',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not export backup data.', cause: error),
      );
    }
  }

  /// Validates [jsonText] in a background isolate and restores SQLite atomically.
  ///
  /// Returns any bundled settings snapshot in the restored [BackupPayload].
  Future<Result<BackupPayload>> restoreFromJson(String jsonText) async {
    final BackupPayload payload;
    try {
      payload = await compute(_decodeAndValidateBackupInIsolate, jsonText);
    } on FormatException catch (error) {
      return Result.failure(ValidationFailure(error.message, cause: error));
    } catch (error, stack) {
      _logger.error(
        'Backup',
        'Failed to parse backup JSON',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        ValidationFailure(
          'Selected backup file could not be read.',
          cause: error,
        ),
      );
    }

    try {
      final db = await _databaseHelper.database;
      await db.transaction((txn) async {
        // Delete child tables before parent tables to honor foreign keys.
        for (final table in _backupTables.reversed) {
          await txn.delete(table);
        }

        for (final table in _backupTables) {
          final rows = payload.tables[table] ?? const <Map<String, Object?>>[];
          for (final row in rows) {
            await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });

      _logger.info(
        'Backup',
        'Restored backup v${payload.formatVersion} successfully',
      );
      return Result.success(payload);
    } catch (error, stack) {
      _logger.error(
        'Backup',
        'Failed to restore backup into SQLite',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not restore backup data.', cause: error),
      );
    }
  }
}

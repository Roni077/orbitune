import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/database/backup_service.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/error_handler.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/logging/session_log_writer.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Singleton structured logger provider.
final appLoggerProvider = Provider<AppLogger>((ref) => AppLogger());

/// Exporter saving redacted diagnostic logs to Downloads or local snapshot.
final debugLogExporterProvider = Provider<DebugLogExporter>(
  (ref) => DebugLogExporter(),
);

/// Persistent per-session diagnostic log writer.
final sessionLogWriterProvider = Provider<SessionLogWriter>((ref) {
  final writer = SessionLogWriter(
    logger: ref.watch(appLoggerProvider),
    exporter: ref.watch(debugLogExporterProvider),
  );
  ref.onDispose(writer.dispose);
  return writer;
});

/// Singleton centralized error handler provider.
final errorHandlerProvider = Provider<ErrorHandler>(
  (ref) => ErrorHandler(ref.watch(appLoggerProvider)),
);

/// Shared preferences instance overridden at startup in `main.dart`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at app startup.',
  ),
);

/// Versioned SQLite helper provider.
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  final helper = DatabaseHelper(logger: ref.watch(appLoggerProvider));
  ref.onDispose(() {
    helper.close();
  });
  return helper;
});

/// JSON backup and restore service provider.
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    databaseHelper: ref.watch(databaseHelperProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Application version and build metadata provider.
final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

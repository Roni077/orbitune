import 'package:orbitune/core/database/backup_service.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/settings/data/settings_repository.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_notifier.g.dart';

/// Provides the [SettingsRepository] instance.
@riverpod
SettingsRepository settingsRepository(Ref ref) {
  return SettingsRepository(
    preferences: ref.watch(sharedPreferencesProvider),
    logger: ref.watch(appLoggerProvider),
  );
}

/// Manages reactive [AppSettings] state and Settings screen actions.
@riverpod
class SettingsNotifier extends _$SettingsNotifier {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  /// Updates [state] using [transform] and persists the result.
  Future<Result<void>> updateSettings(
    AppSettings Function(AppSettings current) transform,
  ) async {
    final updated = transform(state);
    state = updated;
    return ref.read(settingsRepositoryProvider).save(updated);
  }

  /// Marks onboarding complete so subsequent launches enter `/home` directly.
  Future<Result<void>> completeOnboarding() =>
      updateSettings((AppSettings s) => s.copyWith(onboardingCompleted: true));

  /// Clears all SQLite playback history and resets play counts.
  Future<Result<int>> clearPlaybackHistory() =>
      ref.read(databaseHelperProvider).clearPlaybackHistory();

  /// Clears all SQLite search history entries.
  Future<Result<int>> clearSearchHistory() =>
      ref.read(databaseHelperProvider).clearSearchHistory();

  /// Clears image, temporary, and YouTube Music metadata caches.
  Future<Result<void>> clearCache() async {
    await ref.read(youtubeMusicRepositoryProvider).clearMetadataCache();
    return ref.read(settingsRepositoryProvider).clearCache();
  }

  /// Resets settings to defaults while preserving onboarding completion.
  Future<Result<AppSettings>> resetSettings() async {
    final result = await ref.read(settingsRepositoryProvider).reset();
    if (result case Success<AppSettings>(:final value)) {
      state = value;
      ref.read(sessionLogWriterProvider).setEnabled(value.autoSaveSessionLogs);
    }
    return result;
  }

  /// Exports SQLite user data and current settings as JSON in a background isolate.
  Future<Result<String>> exportBackupJson() => ref
      .read(backupServiceProvider)
      .exportToJson(settingsSnapshot: state.toJson());

  /// Validates and restores a JSON backup string transactionally.
  Future<Result<BackupPayload>> restoreBackupJson(String jsonText) async {
    final result = await ref
        .read(backupServiceProvider)
        .restoreFromJson(jsonText);
    if (result case Success<BackupPayload>(:final value)) {
      final restoredSettings = value.settings;
      if (restoredSettings != null) {
        try {
          final parsed = AppSettings.fromJson(restoredSettings);
          state = parsed;
          ref
              .read(sessionLogWriterProvider)
              .setEnabled(parsed.autoSaveSessionLogs);
          await ref.read(settingsRepositoryProvider).save(parsed);
        } catch (_) {
          // Keep existing valid settings if an older backup omits/changes fields.
        }
      }
    }
    return result;
  }
}

import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists [AppSettings] in `shared_preferences` and manages cache cleanup.
final class SettingsRepository {
  /// Creates a [SettingsRepository].
  const SettingsRepository({
    required this._preferences,
    required this._logger,
    this._emptyDiskCache,
  });

  final SharedPreferences _preferences;
  final AppLogger _logger;
  final Future<void> Function()? _emptyDiskCache;

  /// Loads persisted settings or falls back to defaults on first launch/error.
  AppSettings load() {
    final raw = _preferences.getString(AppConstants.settingsPrefsKey);
    if (raw == null || raw.isEmpty) {
      return const AppSettings();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return AppSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppSettings.fromJson(
          decoded.map(
            (Object? key, Object? value) => MapEntry(key.toString(), value),
          ),
        );
      }
    } catch (error, stack) {
      _logger.warning(
        'Settings',
        'Invalid saved settings JSON; resetting to defaults',
        error: error,
        stackTrace: stack,
      );
    }
    return const AppSettings();
  }

  /// Persists [settings] to `shared_preferences`.
  Future<Result<void>> save(AppSettings settings) async {
    try {
      final encoded = jsonEncode(settings.toJson());
      await _preferences.setString(AppConstants.settingsPrefsKey, encoded);
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Settings',
        'Failed to save application settings',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save settings.', cause: error),
      );
    }
  }

  /// Restores default [AppSettings] (preserving onboarding completion if desired).
  Future<Result<AppSettings>> reset({bool keepOnboardingState = true}) async {
    final current = load();
    final defaults = AppSettings(
      onboardingCompleted: keepOnboardingState && current.onboardingCompleted,
    );
    final saved = await save(defaults);
    return saved.fold(
      onSuccess: (_) {
        _logger.info('Settings', 'Reset settings to defaults');
        return Result.success(defaults);
      },
      onFailure: Result.failure,
    );
  }

  /// Clears in-memory image cache and bounded disk cache.
  Future<Result<void>> clearCache() async {
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      final clearer = _emptyDiskCache;
      if (clearer != null) {
        await clearer();
      } else {
        await DefaultCacheManager().emptyCache();
        await OrbituneArtworkCacheManager.instance.emptyCache();
      }
      _logger.info('Settings', 'Cleared image and temporary caches');
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Settings',
        'Failed to clear cache',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not clear application cache.', cause: error),
      );
    }
  }
}

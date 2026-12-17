import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/settings/data/settings_repository.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsRepository', () {
    test(
      'loads defaults, saves, handles invalid JSON, resets, and clears cache',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        var diskCacheCleared = false;

        final repo = SettingsRepository(
          preferences: prefs,
          logger: AppLogger(),
          emptyDiskCache: () async {
            diskCacheCleared = true;
          },
        );

        expect(repo.load(), const AppSettings());

        const updated = AppSettings(
          themeMode: AppThemeMode.amoled,
          useDynamicColor: false,
          localeCode: 'es',
          onboardingCompleted: true,
          crossfadeSeconds: 6,
          gaplessPlayback: false,
          audioQuality: AudioQualityPreference.lossless,
          streamingNetworkMode: StreamingNetworkMode.wifiOnly,
          downloadDirectoryPath: '/music/orbitune',
        );

        final saveResult = await repo.save(updated);
        expect(saveResult.isSuccess, isTrue);
        expect(repo.load(), updated);

        // Reset preserves onboardingCompleted by default.
        final resetResult = await repo.reset();
        expect(resetResult.isSuccess, isTrue);
        expect(
          resetResult.valueOrNull,
          const AppSettings(onboardingCompleted: true),
        );

        // Corrupt JSON falls back cleanly.
        await prefs.setString(AppConstants.settingsPrefsKey, 'corrupted');
        expect(repo.load(), const AppSettings());

        final cacheResult = await repo.clearCache();
        expect(cacheResult.isSuccess, isTrue);
        expect(diskCacheCleared, isTrue);
      },
    );
  });
}

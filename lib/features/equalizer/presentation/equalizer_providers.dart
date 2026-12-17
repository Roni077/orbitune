import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/data/equalizer_repository.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';

/// Provides the platform [AudioEffectsBackend].
final audioEffectsBackendProvider = Provider<AudioEffectsBackend>((Ref ref) {
  const backend = MethodChannelAudioEffectsBackend();
  ref.onDispose(() {
    unawaited(backend.disposeEffects());
  });
  return backend;
});

/// Provides Orbitune's [EqualizerRepository].
final equalizerRepositoryProvider = Provider<EqualizerRepository>(
  (Ref ref) => EqualizerRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    backend: ref.watch(audioEffectsBackendProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Reactive ViewModel managing equalizer presets, custom profiles, bass boost,
/// virtualizer, treble, stereo balance, ReplayGain, and volume normalization.
final equalizerControllerProvider =
    AsyncNotifierProvider<EqualizerControllerNotifier, EqualizerState>(
      EqualizerControllerNotifier.new,
    );

/// Riverpod [AsyncNotifier] synchronizing SQLite profiles, [AppSettings], and
/// live player `audioSessionId` / `replayGainDb` changes to native DSP.
class EqualizerControllerNotifier extends AsyncNotifier<EqualizerState> {
  @override
  Future<EqualizerState> build() async {
    final repo = ref.watch(equalizerRepositoryProvider);
    final handler = ref.watch(audioHandlerProvider);
    final audioSessionId = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => s.audioSessionId,
      ),
    );
    final trackReplayGainDb = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => s.currentTrack?.replayGainDb,
      ),
    );
    final eqSettings = ref.watch(
      settingsProvider.select(
        (AppSettings s) => (
          enabled: s.equalizerEnabled,
          presetName: s.activeEqualizerPreset,
          normalization: s.volumeNormalization,
          replayGain: s.replayGainEnabled,
          preamp: s.replayGainPreampDb,
        ),
      ),
    );

    final caps = await repo.getCapabilities();
    final profilesRes = await repo.getProfiles();
    final profiles =
        profilesRes.valueOrNull ??
        <EqualizerProfile>[EqualizerRepository.flatPreset];
    final active = profiles.firstWhere(
      (EqualizerProfile p) => p.name == eqSettings.presetName,
      orElse: () => profiles.first,
    );

    final appliedDb = await repo.applyAudioEffects(
      audioHandler: handler,
      audioSessionId: audioSessionId,
      equalizerEnabled: eqSettings.enabled,
      profile: active,
      volumeNormalization: eqSettings.normalization,
      replayGainEnabled: eqSettings.replayGain,
      replayGainPreampDb: eqSettings.preamp,
      trackReplayGainDb: trackReplayGainDb,
      knownCapabilities: caps,
    );

    return EqualizerState(
      activeProfile: active,
      profiles: profiles,
      capabilities: caps,
      appliedLoudnessDb: appliedDb,
      activeTrackReplayGainDb: trackReplayGainDb,
      audioSessionId: audioSessionId,
    );
  }

  /// Enables or disables the equalizer DSP pipeline.
  Future<void> setEnabled(bool enabled) async {
    await ref
        .read(settingsProvider.notifier)
        .updateSettings(
          (AppSettings s) => s.copyWith(equalizerEnabled: enabled),
        );
  }

  /// Selects an existing preset or custom [profile].
  Future<void> selectProfile(EqualizerProfile profile) async {
    await ref
        .read(settingsProvider.notifier)
        .updateSettings(
          (AppSettings s) => s.copyWith(activeEqualizerPreset: profile.name),
        );
    final current = state.asData?.value;
    if (current != null) {
      await _applyAndSetState(current.copyWith(activeProfile: profile));
    }
  }

  /// Updates a single frequency band gain (`-12.0` .. `+12.0` dB).
  Future<void> updateBand(int index, double gainDb) async {
    final current = state.asData?.value;
    if (current == null ||
        index < 0 ||
        index >= current.activeProfile.bandGainsDb.length) {
      return;
    }
    final nextBands = List<double>.of(current.activeProfile.bandGainsDb)
      ..[index] = gainDb.clamp(-12.0, 12.0);
    await _persistActiveAdjustment(
      current,
      current.activeProfile.copyWith(bandGainsDb: nextBands),
    );
  }

  /// Updates Bass Booster strength (`0` .. `1000`).
  Future<void> setBassBoost(int strength) async {
    final current = state.asData?.value;
    if (current == null) return;
    await _persistActiveAdjustment(
      current,
      current.activeProfile.copyWith(bassBoost: strength.clamp(0, 1000)),
    );
  }

  /// Updates Virtualizer spatial width strength (`0` .. `1000`).
  Future<void> setVirtualizer(int strength) async {
    final current = state.asData?.value;
    if (current == null) return;
    await _persistActiveAdjustment(
      current,
      current.activeProfile.copyWith(virtualizer: strength.clamp(0, 1000)),
    );
  }

  /// Updates high-frequency Treble adjustment (`-12.0` .. `+12.0` dB).
  Future<void> setTreble(double trebleDb) async {
    final current = state.asData?.value;
    if (current == null) return;
    await _persistActiveAdjustment(
      current,
      current.activeProfile.copyWith(trebleDb: trebleDb.clamp(-12.0, 12.0)),
    );
  }

  /// Updates stereo Left/Right balance (`-1.0` .. `+1.0`).
  Future<void> setBalance(double balance) async {
    final current = state.asData?.value;
    if (current == null) return;
    await _persistActiveAdjustment(
      current,
      current.activeProfile.copyWith(balance: balance.clamp(-1.0, 1.0)),
    );
  }

  /// Saves the current curve & effects as a new named custom profile.
  Future<Result<EqualizerProfile>> saveCustomProfile(String name) async {
    final current = state.asData?.value;
    if (current == null) {
      return const Result.failure(
        ValidationFailure('Equalizer is not initialized yet.'),
      );
    }
    final res = await ref
        .read(equalizerRepositoryProvider)
        .saveCustomProfile(name: name, base: current.activeProfile);
    if (res case Success<EqualizerProfile>(:final value)) {
      await ref
          .read(settingsProvider.notifier)
          .updateSettings(
            (AppSettings s) => s.copyWith(activeEqualizerPreset: value.name),
          );
      final profilesRes = await ref
          .read(equalizerRepositoryProvider)
          .getProfiles();
      await _applyAndSetState(
        current.copyWith(
          activeProfile: value,
          profiles: profilesRes.valueOrNull ?? current.profiles,
        ),
      );
    }
    return res;
  }

  /// Deletes a user-saved custom profile.
  Future<Result<void>> deleteCustomProfile(String profileId) async {
    final res = await ref
        .read(equalizerRepositoryProvider)
        .deleteCustomProfile(profileId);
    if (res.isSuccess) {
      final profilesRes = await ref
          .read(equalizerRepositoryProvider)
          .getProfiles();
      final list =
          profilesRes.valueOrNull ??
          <EqualizerProfile>[EqualizerRepository.flatPreset];
      final current = state.asData?.value;
      if (current != null) {
        final nextActive = current.activeProfile.id == profileId
            ? list.first
            : current.activeProfile;
        if (current.activeProfile.id == profileId) {
          await ref
              .read(settingsProvider.notifier)
              .updateSettings(
                (AppSettings s) =>
                    s.copyWith(activeEqualizerPreset: nextActive.name),
              );
        }
        await _applyAndSetState(
          current.copyWith(activeProfile: nextActive, profiles: list),
        );
      }
    }
    return res;
  }

  /// Resets the active curve to Flat (`0 dB` across all bands, effects zeroed).
  Future<void> resetToFlat() async {
    await selectProfile(EqualizerRepository.flatPreset);
  }

  Future<void> _persistActiveAdjustment(
    EqualizerState current,
    EqualizerProfile modified,
  ) async {
    // Adjusting a built-in preset automatically saves/updates a 'Custom' slot
    // so built-in presets stay clean and reproducible.
    final target = modified.isPreset
        ? modified.copyWith(
            id: 'custom_user_active',
            name: 'Custom',
            isPreset: false,
          )
        : modified;
    final savedRes = await ref
        .read(equalizerRepositoryProvider)
        .saveProfile(target);
    final saved = savedRes.valueOrNull ?? target;

    if (ref.read(settingsProvider).activeEqualizerPreset != saved.name) {
      await ref
          .read(settingsProvider.notifier)
          .updateSettings(
            (AppSettings s) => s.copyWith(activeEqualizerPreset: saved.name),
          );
    }
    final profilesRes = await ref
        .read(equalizerRepositoryProvider)
        .getProfiles();
    await _applyAndSetState(
      current.copyWith(
        activeProfile: saved,
        profiles: profilesRes.valueOrNull ?? current.profiles,
      ),
    );
  }

  Future<void> _applyAndSetState(EqualizerState nextState) async {
    final settings = ref.read(settingsProvider);
    final appliedDb = await ref
        .read(equalizerRepositoryProvider)
        .applyAudioEffects(
          audioHandler: ref.read(audioHandlerProvider),
          audioSessionId: nextState.audioSessionId,
          equalizerEnabled: settings.equalizerEnabled,
          profile: nextState.activeProfile,
          volumeNormalization: settings.volumeNormalization,
          replayGainEnabled: settings.replayGainEnabled,
          replayGainPreampDb: settings.replayGainPreampDb,
          trackReplayGainDb: nextState.activeTrackReplayGainDb,
          knownCapabilities: nextState.capabilities,
        );
    state = AsyncValue<EqualizerState>.data(
      nextState.copyWith(appliedLoudnessDb: appliedDb),
    );
  }
}

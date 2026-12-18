import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#19` — Audio Equalizer & DSP (`FEAT-12-01` .. `FEAT-12-10`)
/// providing 10-band EQ, presets, custom profile saving, Bass Boost,
/// Virtualizer, Treble, Stereo Balance, Volume Normalization, and ReplayGain.
class EqualizerScreen extends ConsumerWidget {
  /// Creates an [EqualizerScreen].
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final eqAsync = ref.watch(equalizerControllerProvider);
    final settings = ref.watch(settingsProvider);
    final eqNotifier = ref.read(equalizerControllerProvider.notifier);
    final tokens = OrbituneDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      key: const ValueKey<String>('equalizer_screen'),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: true,
            title: Text(l10n.equalizerTitle),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('equalizer_save_profile_btn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.equalizerSaveProfile,
                onPressed: eqAsync.hasValue
                    ? () => _showSaveProfileDialog(context, ref)
                    : null,
                icon: const Icon(Icons.save_outlined),
              ),
              IconButton(
                key: const ValueKey<String>('equalizer_reset_btn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.equalizerResetFlat,
                onPressed: eqAsync.hasValue
                    ? () {
                        HapticFeedback.selectionClick();
                        eqNotifier.resetToFlat();
                      }
                    : null,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          eqAsync.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.all(tokens.pagePadding),
              sliver: SliverList.builder(
                itemCount: 4,
                itemBuilder: (BuildContext context, int index) =>
                    const OrbituneShimmerTile(),
              ),
            ),
            error: (Object error, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: OrbituneErrorState(
                failure: error is AppFailure
                    ? error
                    : UnexpectedFailure(error.toString(), cause: error),
                actionLabel: l10n.errorRetry,
                onRetry: () => ref.invalidate(equalizerControllerProvider),
              ),
            ),
            data: (EqualizerState eqState) {
              final profile = eqState.activeProfile;
              final enabled = settings.equalizerEnabled;

              return SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: OrbituneBreakpoints.maxDashboardWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        tokens.pagePadding,
                        8,
                        tokens.pagePadding,
                        32,
                      ),
                      child: LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              final isWide =
                                  constraints.maxWidth >=
                                  OrbituneBreakpoints.medium;

                              final headerAndPresets = Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Card(
                                    child: SwitchListTile(
                                      key: const ValueKey<String>(
                                        'equalizer_enable_switch',
                                      ),
                                      secondary: Icon(
                                        Icons.equalizer_rounded,
                                        color: enabled
                                            ? tokens.playAccent
                                            : scheme.onSurfaceVariant,
                                      ),
                                      title: Text(l10n.equalizerEnableTitle),
                                      subtitle: Text(
                                        enabled
                                            ? l10n.equalizerEnabledSubtitle(
                                                profile.name,
                                              )
                                            : l10n.equalizerDisabledSubtitle,
                                      ),
                                      value: enabled,
                                      onChanged: (bool value) {
                                        HapticFeedback.lightImpact();
                                        eqNotifier.setEnabled(value);
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    l10n.equalizerPresetsLabel,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 48,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: eqState.profiles.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 8),
                                      itemBuilder:
                                          (BuildContext context, int index) {
                                            final item =
                                                eqState.profiles[index];
                                            final selected =
                                                item.id == profile.id;
                                            return InputChip(
                                              key: ValueKey<String>(
                                                'eq_profile_${item.id}',
                                              ),
                                              label: Text(item.name),
                                              selected: selected,
                                              selectedColor:
                                                  scheme.primaryContainer,
                                              checkmarkColor:
                                                  scheme.onPrimaryContainer,
                                              deleteIconColor: selected
                                                  ? scheme.onPrimaryContainer
                                                  : scheme.onSurfaceVariant,
                                              labelStyle: TextStyle(
                                                color: selected
                                                    ? scheme.onPrimaryContainer
                                                    : scheme.onSurface,
                                              ),
                                              onPressed: () {
                                                HapticFeedback.selectionClick();
                                                eqNotifier.selectProfile(item);
                                              },
                                              onDeleted: item.isPreset
                                                  ? null
                                                  : () => eqNotifier
                                                        .deleteCustomProfile(
                                                          item.id,
                                                        ),
                                            );
                                          },
                                    ),
                                  ),
                                ],
                              );

                              final bandsCard = _EqualizerBandsCard(
                                enabled: enabled,
                                profile: profile,
                                onBandChanged: eqNotifier.updateBand,
                              );

                              final effectsCard = _DspEffectsAndLoudnessCard(
                                enabled: enabled,
                                eqState: eqState,
                              );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  headerAndPresets,
                                  const SizedBox(height: 16),
                                  if (isWide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Expanded(flex: 6, child: bandsCard),
                                        const SizedBox(width: 16),
                                        Expanded(flex: 5, child: effectsCard),
                                      ],
                                    )
                                  else ...<Widget>[
                                    bandsCard,
                                    const SizedBox(height: 16),
                                    effectsCard,
                                  ],
                                ],
                              );
                            },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showSaveProfileDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => const _SaveProfileDialog(),
    );
    if (name == null || name.trim().isEmpty) return;

    final res = await ref
        .read(equalizerControllerProvider.notifier)
        .saveCustomProfile(name.trim());
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final msg = switch (res) {
      Success<EqualizerProfile>(:final value) => l10n.equalizerProfileSaved(
        value.name,
      ),
      FailureResult<EqualizerProfile>(:final failure) => failure.message,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _EqualizerBandsCard extends StatelessWidget {
  const _EqualizerBandsCard({
    required this.enabled,
    required this.profile,
    required this.onBandChanged,
  });

  final bool enabled;
  final EqualizerProfile profile;
  final Future<void> Function(int index, double gainDb) onBandChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const freqs = AppConstants.eqBandFrequenciesHz;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.equalizerBandsHeader, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 236,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bandCount = profile.bandGainsDb.length;
                  final compactFit = constraints.maxWidth >= 280;
                  final bandTheme = theme.sliderTheme.copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 7,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                    padding: EdgeInsets.zero,
                  );

                  Widget buildBandColumn(int i, {double? fixedWidth}) {
                    final gain = profile.bandGainsDb[i].clamp(-12.0, 12.0);
                    final hz = i < freqs.length ? freqs[i] : 1000;
                    final freqLabel = hz >= 1000
                        ? '${(hz / 1000).round()}k'
                        : '$hz';

                    final col = Column(
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${gain >= 0 ? '+' : ''}${gain.toStringAsFixed(0)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: enabled
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: SliderTheme(
                            data: bandTheme,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Slider(
                                key: ValueKey<String>('eq_band_slider_$i'),
                                value: gain,
                                min: -12.0,
                                max: 12.0,
                                divisions: 48,
                                onChanged: enabled
                                    ? (double value) => onBandChanged(i, value)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            freqLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );

                    if (fixedWidth != null) {
                      return SizedBox(width: fixedWidth, child: col);
                    }
                    return Expanded(child: col);
                  }

                  if (compactFit) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List<Widget>.generate(
                        bandCount,
                        (int i) => buildBandColumn(i),
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: bandCount,
                    separatorBuilder: (_, _) => const SizedBox(width: 4),
                    itemBuilder: (BuildContext context, int i) =>
                        buildBandColumn(i, fixedWidth: 44),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DspEffectsAndLoudnessCard extends ConsumerWidget {
  const _DspEffectsAndLoudnessCard({
    required this.enabled,
    required this.eqState,
  });

  final bool enabled;
  final EqualizerState eqState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final eqNotifier = ref.read(equalizerControllerProvider.notifier);
    final profile = eqState.activeProfile;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bassPercent = (profile.bassBoost / 10).round();
    final virtPercent = (profile.virtualizer / 10).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.equalizerEffectsHeader,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                _LabeledSliderRow(
                  sliderKey: const ValueKey<String>('eq_bass_boost_slider'),
                  label: l10n.equalizerBassBoost,
                  valueText: '$bassPercent%',
                  value: profile.bassBoost.toDouble(),
                  min: 0,
                  max: 1000,
                  divisions: 20,
                  onChanged: enabled
                      ? (double v) => eqNotifier.setBassBoost(v.round())
                      : null,
                ),
                _LabeledSliderRow(
                  sliderKey: const ValueKey<String>('eq_virtualizer_slider'),
                  label: l10n.equalizerVirtualizer,
                  valueText: '$virtPercent%',
                  value: profile.virtualizer.toDouble(),
                  min: 0,
                  max: 1000,
                  divisions: 20,
                  onChanged: enabled
                      ? (double v) => eqNotifier.setVirtualizer(v.round())
                      : null,
                ),
                _LabeledSliderRow(
                  sliderKey: const ValueKey<String>('eq_treble_slider'),
                  label: l10n.equalizerTreble,
                  valueText:
                      '${profile.trebleDb >= 0 ? '+' : ''}${profile.trebleDb.toStringAsFixed(1)} dB',
                  value: profile.trebleDb,
                  min: -12,
                  max: 12,
                  divisions: 24,
                  onChanged: enabled
                      ? (double v) => eqNotifier.setTreble(v)
                      : null,
                ),
                _LabeledSliderRow(
                  sliderKey: const ValueKey<String>('eq_balance_slider'),
                  label: l10n.equalizerBalance,
                  valueText: _balanceLabel(l10n, profile.balance),
                  value: profile.balance,
                  min: -1.0,
                  max: 1.0,
                  divisions: 20,
                  onChanged: enabled
                      ? (double v) => eqNotifier.setBalance(v)
                      : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SwitchListTile(
                  key: const ValueKey<String>('eq_normalization_switch'),
                  title: Text(l10n.settingsVolumeNormalization),
                  subtitle: Text(l10n.settingsVolumeNormalizationSubtitle),
                  value: settings.volumeNormalization,
                  onChanged: (bool value) {
                    HapticFeedback.lightImpact();
                    settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(volumeNormalization: value),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey<String>('eq_replaygain_switch'),
                  title: Text(l10n.equalizerReplayGain),
                  subtitle: Text(
                    eqState.activeTrackReplayGainDb != null
                        ? l10n.equalizerReplayGainTrackValue(
                            eqState.activeTrackReplayGainDb!.toStringAsFixed(2),
                          )
                        : l10n.equalizerReplayGainSubtitle,
                  ),
                  value: settings.replayGainEnabled,
                  onChanged: (bool value) {
                    HapticFeedback.lightImpact();
                    settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(replayGainEnabled: value),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _LabeledSliderRow(
                    sliderKey: const ValueKey<String>('eq_preamp_slider'),
                    label: l10n.equalizerPreampLabel,
                    valueText:
                        '${settings.replayGainPreampDb >= 0 ? '+' : ''}${settings.replayGainPreampDb.toStringAsFixed(1)} dB',
                    value: settings.replayGainPreampDb.clamp(-6.0, 6.0),
                    min: -6.0,
                    max: 6.0,
                    divisions: 24,
                    onChanged:
                        (settings.replayGainEnabled ||
                            settings.volumeNormalization)
                        ? (double v) => settingsNotifier.updateSettings(
                            (AppSettings s) =>
                                s.copyWith(replayGainPreampDb: v),
                          )
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    l10n.equalizerAppliedGainLabel(
                      eqState.appliedLoudnessDb.toStringAsFixed(1),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _balanceLabel(AppLocalizations l10n, double balance) {
    if (balance.abs() < 0.05) {
      return l10n.equalizerBalanceCenter;
    }
    final pct = (balance.abs() * 100).round();
    return balance < 0 ? 'L $pct%' : 'R $pct%';
  }
}

class _LabeledSliderRow extends StatelessWidget {
  const _LabeledSliderRow({
    required this.sliderKey,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final Key sliderKey;
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              valueText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: onChanged != null
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SaveProfileDialog extends StatefulWidget {
  const _SaveProfileDialog();

  @override
  State<_SaveProfileDialog> createState() => _SaveProfileDialogState();
}

class _SaveProfileDialogState extends State<_SaveProfileDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.equalizerSaveProfile),
      content: TextField(
        key: const ValueKey<String>('eq_save_profile_name_field'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: l10n.equalizerProfileNameHint,
        ),
        textInputAction: TextInputAction.done,
        onSubmitted: (String value) => Navigator.of(context).pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('eq_save_profile_confirm_btn'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}

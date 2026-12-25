import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/home/presentation/widgets/home_section_customizer_sheet.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Optional callback picking a custom download directory path.
typedef DirectoryPickerCallback = Future<String?> Function();

/// Optional callback exporting serialized JSON backup text.
typedef BackupExporterCallback = Future<void> Function(String jsonText);

/// Optional callback reading serialized JSON backup text from user storage.
typedef BackupImporterCallback = Future<String?> Function();

/// Optional callback sharing exported redacted debug log text.
typedef DebugLogShareCallback = Future<void> Function(String logText);

/// Shared tonal card grouping container for Settings and its subscreens.
class SettingsGroupCard extends StatelessWidget {
  /// Creates a [SettingsGroupCard].
  const SettingsGroupCard({required this.children, super.key});

  /// Tile children stacked inside the tonal card.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isAmoled = scheme.surface == Colors.black;

    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: isAmoled
            ? BorderSide(color: tokens.amoledBorder)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

/// Shared compact subscreen scaffold for nested Settings pages.
class _SettingsSubScaffold extends StatelessWidget {
  const _SettingsSubScaffold({
    required this.screenKey,
    required this.title,
    required this.children,
  });

  final Key screenKey;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = OrbituneDesignTokens.of(context);
    return Scaffold(
      key: screenKey,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          OrbituneSpacing.sm,
          tokens.pagePadding,
          OrbituneSpacing.xxl,
        ),
        children: <Widget>[
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: OrbituneBreakpoints.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens a Material 3 Expressive modal bottom sheet selector with radio choices.
Future<void> _showOptionSheet<T>({
  required BuildContext context,
  required String title,
  required T currentValue,
  required List<({T value, String label, String? subtitle})> options,
  required ValueChanged<T> onSelected,
}) {
  final theme = Theme.of(context);
  final tokens = OrbituneDesignTokens.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(tokens.sheetRadius),
      ),
    ),
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: OrbituneSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  OrbituneSpacing.xs,
                  tokens.pagePadding,
                  OrbituneSpacing.sm,
                ),
                child: Text(title, style: theme.textTheme.titleLarge),
              ),
              const Divider(height: 1),
              RadioGroup<T>(
                groupValue: currentValue,
                onChanged: (T? val) {
                  if (val != null) {
                    HapticFeedback.lightImpact();
                    onSelected(val);
                    Navigator.of(sheetContext).pop();
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: options
                      .map(
                        (option) => RadioListTile<T>(
                          value: option.value,
                          title: Text(option.label),
                          subtitle: option.subtitle != null
                              ? Text(option.subtitle!)
                              : null,
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Nested Settings: Appearance (theme, dynamic color, thumbnail quality,
/// language, and Home section customization).
class SettingsAppearanceScreen extends ConsumerWidget {
  /// Creates a [SettingsAppearanceScreen].
  const SettingsAppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_appearance_screen'),
      title: l10n.settingsSectionAppearance,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('setting_theme_mode'),
              leading: const Icon(Icons.palette_outlined),
              title: Text(l10n.settingsThemeMode),
              subtitle: Text(_themeModeLabel(l10n, settings.themeMode)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<AppThemeMode>(
                context: context,
                title: l10n.settingsThemeMode,
                currentValue: settings.themeMode,
                options:
                    <({String label, String? subtitle, AppThemeMode value})>[
                      (
                        value: AppThemeMode.system,
                        label: l10n.settingsThemeSystem,
                        subtitle: null,
                      ),
                      (
                        value: AppThemeMode.light,
                        label: l10n.settingsThemeLight,
                        subtitle: null,
                      ),
                      (
                        value: AppThemeMode.dark,
                        label: l10n.settingsThemeDark,
                        subtitle: null,
                      ),
                      (
                        value: AppThemeMode.amoled,
                        label: l10n.settingsThemeAmoled,
                        subtitle: null,
                      ),
                    ],
                onSelected: (AppThemeMode val) => notifier.updateSettings(
                  (AppSettings s) => s.copyWith(themeMode: val),
                ),
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_dynamic_color'),
              secondary: const Icon(Icons.auto_awesome_outlined),
              title: Text(l10n.settingsDynamicColor),
              subtitle: Text(l10n.settingsDynamicColorSubtitle),
              value: settings.useDynamicColor,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(useDynamicColor: value),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_thumbnail_quality'),
              leading: const Icon(Icons.image_outlined),
              title: Text(l10n.settingsThumbnailQuality),
              subtitle: Text(
                _thumbnailQualityLabel(l10n, settings.thumbnailQuality),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<ThumbnailQualityPreference>(
                context: context,
                title: l10n.settingsThumbnailQuality,
                currentValue: settings.thumbnailQuality,
                options:
                    <
                      ({
                        String label,
                        String? subtitle,
                        ThumbnailQualityPreference value,
                      })
                    >[
                      (
                        value: ThumbnailQualityPreference.low,
                        label: l10n.settingsThumbnailLow,
                        subtitle: null,
                      ),
                      (
                        value: ThumbnailQualityPreference.medium,
                        label: l10n.settingsThumbnailMedium,
                        subtitle: null,
                      ),
                      (
                        value: ThumbnailQualityPreference.high,
                        label: l10n.settingsThumbnailHigh,
                        subtitle: null,
                      ),
                    ],
                onSelected: (ThumbnailQualityPreference val) =>
                    notifier.updateSettings(
                      (AppSettings s) => s.copyWith(thumbnailQuality: val),
                    ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_language'),
              leading: const Icon(Icons.translate_rounded),
              title: Text(l10n.settingsLanguage),
              subtitle: Text(_localeLabel(l10n, settings.localeCode)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<String>(
                context: context,
                title: l10n.settingsLanguage,
                currentValue: settings.localeCode ?? '',
                options: <({String label, String? subtitle, String value})>[
                  (
                    value: '',
                    label: l10n.settingsLanguageSystem,
                    subtitle: null,
                  ),
                  (value: 'en', label: l10n.settingsLanguageEn, subtitle: null),
                  (value: 'es', label: l10n.settingsLanguageEs, subtitle: null),
                  (value: 'zh', label: l10n.settingsLanguageZh, subtitle: null),
                  (
                    value: 'zh_Hant',
                    label: l10n.settingsLanguageZhHant,
                    subtitle: null,
                  ),
                ],
                onSelected: (String val) => notifier.updateSettings(
                  (AppSettings s) =>
                      s.copyWith(localeCode: val.isEmpty ? null : val),
                ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_customize_home'),
              leading: const Icon(Icons.dashboard_customize_outlined),
              title: Text(l10n.homeCustomizeSections),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                HapticFeedback.lightImpact();
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => const HomeSectionCustomizerSheet(),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Nested Settings: Playback & Audio.
class SettingsPlaybackScreen extends ConsumerWidget {
  /// Creates a [SettingsPlaybackScreen].
  const SettingsPlaybackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_playback_screen'),
      title: l10n.settingsSectionPlayback,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('setting_audio_quality'),
              leading: const Icon(Icons.high_quality_outlined),
              title: Text(l10n.settingsAudioQuality),
              subtitle: Text(_qualityLabel(l10n, settings.audioQuality)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<AudioQualityPreference>(
                context: context,
                title: l10n.settingsAudioQuality,
                currentValue: settings.audioQuality,
                options:
                    <
                      ({
                        String label,
                        String? subtitle,
                        AudioQualityPreference value,
                      })
                    >[
                      (
                        value: AudioQualityPreference.low,
                        label: l10n.settingsQualityLow,
                        subtitle: null,
                      ),
                      (
                        value: AudioQualityPreference.medium,
                        label: l10n.settingsQualityMedium,
                        subtitle: null,
                      ),
                      (
                        value: AudioQualityPreference.high,
                        label: l10n.settingsQualityHigh,
                        subtitle: null,
                      ),
                      (
                        value: AudioQualityPreference.lossless,
                        label: l10n.settingsQualityLossless,
                        subtitle: null,
                      ),
                    ],
                onSelected: (AudioQualityPreference val) =>
                    notifier.updateSettings(
                      (AppSettings s) => s.copyWith(audioQuality: val),
                    ),
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_gapless'),
              secondary: const Icon(Icons.linear_scale_rounded),
              title: Text(l10n.settingsGapless),
              subtitle: Text(l10n.settingsGaplessSubtitle),
              value: settings.gaplessPlayback,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(gaplessPlayback: value),
                );
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_autoplay'),
              secondary: const Icon(Icons.auto_awesome_motion_rounded),
              title: Text(l10n.settingsAutoplay),
              subtitle: Text(l10n.settingsAutoplaySubtitle),
              value: settings.autoplayEnabled,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(autoplayEnabled: value),
                );
              },
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbituneSpacing.lg,
                OrbituneSpacing.md,
                OrbituneSpacing.lg,
                OrbituneSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.settingsCrossfade,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        l10n.settingsCrossfadeValue(settings.crossfadeSeconds),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    key: const ValueKey<String>('setting_crossfade'),
                    value: settings.crossfadeSeconds.toDouble(),
                    min: 0,
                    max: 12,
                    divisions: 12,
                    label: l10n.settingsCrossfadeValue(
                      settings.crossfadeSeconds,
                    ),
                    onChanged: (double value) {
                      notifier.updateSettings(
                        (AppSettings s) =>
                            s.copyWith(crossfadeSeconds: value.round()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_normalization'),
              secondary: const Icon(Icons.graphic_eq_rounded),
              title: Text(l10n.settingsVolumeNormalization),
              subtitle: Text(l10n.settingsVolumeNormalizationSubtitle),
              value: settings.volumeNormalization,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(volumeNormalization: value),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_equalizer_link'),
              leading: const Icon(Icons.equalizer_rounded),
              title: Text(l10n.settingsEqualizerLink),
              subtitle: Text(l10n.settingsEqualizerSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(AppRoutes.equalizer),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_background_playback'),
              secondary: const Icon(Icons.play_circle_outline_rounded),
              title: Text(l10n.settingsBackgroundPlay),
              subtitle: Text(l10n.settingsBackgroundPlaySubtitle),
              value: settings.backgroundPlaybackEnabled,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) =>
                      s.copyWith(backgroundPlaybackEnabled: value),
                );
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_notifications'),
              secondary: const Icon(Icons.notifications_outlined),
              title: Text(l10n.settingsNotifications),
              subtitle: Text(l10n.settingsNotificationsSubtitle),
              value: settings.showNotifications,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(showNotifications: value),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Nested Settings: Network & Streaming.
class SettingsNetworkScreen extends ConsumerWidget {
  /// Creates a [SettingsNetworkScreen].
  const SettingsNetworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_network_screen'),
      title: l10n.settingsSectionNetwork,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('setting_network_mode'),
              leading: const Icon(Icons.wifi_rounded),
              title: Text(l10n.settingsNetworkMode),
              subtitle: Text(
                _networkModeLabel(l10n, settings.streamingNetworkMode),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<StreamingNetworkMode>(
                context: context,
                title: l10n.settingsNetworkMode,
                currentValue: settings.streamingNetworkMode,
                options:
                    <
                      ({
                        String label,
                        String? subtitle,
                        StreamingNetworkMode value,
                      })
                    >[
                      (
                        value: StreamingNetworkMode.all,
                        label: l10n.settingsNetworkAll,
                        subtitle: null,
                      ),
                      (
                        value: StreamingNetworkMode.wifiOnly,
                        label: l10n.settingsNetworkWifiOnly,
                        subtitle: null,
                      ),
                      (
                        value: StreamingNetworkMode.dataSaver,
                        label: l10n.settingsNetworkDataSaver,
                        subtitle: null,
                      ),
                    ],
                onSelected: (StreamingNetworkMode val) =>
                    notifier.updateSettings(
                      (AppSettings s) => s.copyWith(streamingNetworkMode: val),
                    ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_buffer_profile'),
              leading: const Icon(Icons.speed_rounded),
              title: Text(l10n.settingsBufferProfile),
              subtitle: Text(_bufferLabel(l10n, settings.bufferProfile)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showOptionSheet<BufferProfile>(
                context: context,
                title: l10n.settingsBufferProfile,
                currentValue: settings.bufferProfile,
                options:
                    <({String label, String? subtitle, BufferProfile value})>[
                      (
                        value: BufferProfile.lowLatency,
                        label: l10n.settingsBufferLow,
                        subtitle: null,
                      ),
                      (
                        value: BufferProfile.balanced,
                        label: l10n.settingsBufferBalanced,
                        subtitle: null,
                      ),
                      (
                        value: BufferProfile.highStability,
                        label: l10n.settingsBufferHigh,
                        subtitle: null,
                      ),
                    ],
                onSelected: (BufferProfile val) => notifier.updateSettings(
                  (AppSettings s) => s.copyWith(bufferProfile: val),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Nested Settings: Downloads.
class SettingsDownloadsScreen extends ConsumerWidget {
  /// Creates a [SettingsDownloadsScreen].
  const SettingsDownloadsScreen({this.onPickDirectory, super.key});

  /// Optional directory picker hook for tests.
  final DirectoryPickerCallback? onPickDirectory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final folderLabel = settings.downloadDirectoryPath == null
        ? l10n.settingsDownloadLocationDefault
        : PathUtils.basename(settings.downloadDirectoryPath!);

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_downloads_screen'),
      title: l10n.settingsSectionDownloads,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            SwitchListTile(
              key: const ValueKey<String>('setting_download_wifi_only'),
              secondary: const Icon(Icons.wifi_tethering_rounded),
              title: Text(l10n.settingsDownloadWifiOnly),
              subtitle: Text(l10n.settingsDownloadWifiOnlySubtitle),
              value: settings.downloadWifiOnly,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(downloadWifiOnly: value),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_download_location'),
              leading: const Icon(Icons.folder_outlined),
              title: Text(l10n.settingsDownloadLocation),
              subtitle: Text(folderLabel),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _pickDownloadFolder(notifier),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDownloadFolder(SettingsNotifier notifier) async {
    final picker = onPickDirectory;
    final String? picked;
    if (picker != null) {
      picked = await picker();
    } else {
      final uri = await FilePicker.pickDirectory();
      picked = uri == null
          ? null
          : (uri.scheme == 'file' ? PathUtils.fromUri(uri) : uri.toString());
    }
    if (picked == null || picked.isEmpty) {
      return;
    }
    final safePath = picked.startsWith('content://')
        ? picked
        : PathUtils.canonicalize(picked);
    await notifier.updateSettings(
      (AppSettings s) => s.copyWith(downloadDirectoryPath: safePath),
    );
  }
}

/// Nested Settings: Library & History.
class SettingsLibraryScreen extends ConsumerWidget {
  /// Creates a [SettingsLibraryScreen].
  const SettingsLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(settingsProvider.notifier);

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_library_screen'),
      title: l10n.settingsSectionLibrary,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('setting_clear_playback'),
              leading: const Icon(Icons.history_toggle_off_rounded),
              title: Text(l10n.settingsClearPlaybackHistory),
              subtitle: Text(l10n.settingsClearPlaybackHistorySubtitle),
              onTap: () => _confirmSettingsAction(
                context: context,
                title: l10n.dialogClearPlaybackTitle,
                body: l10n.dialogClearPlaybackBody,
                confirmLabel: l10n.dialogConfirm,
                cancelLabel: l10n.dialogCancel,
                onConfirmed: () async {
                  final result = await notifier.clearPlaybackHistory();
                  if (context.mounted) {
                    _showSettingsResultSnack(
                      context,
                      ref,
                      result,
                      l10n.feedbackPlaybackCleared,
                    );
                  }
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_clear_search'),
              leading: const Icon(Icons.manage_search_rounded),
              title: Text(l10n.settingsClearSearchHistory),
              subtitle: Text(l10n.settingsClearSearchHistorySubtitle),
              onTap: () => _confirmSettingsAction(
                context: context,
                title: l10n.dialogClearSearchTitle,
                body: l10n.dialogClearSearchBody,
                confirmLabel: l10n.dialogConfirm,
                cancelLabel: l10n.dialogCancel,
                onConfirmed: () async {
                  final result = await notifier.clearSearchHistory();
                  if (context.mounted) {
                    _showSettingsResultSnack(
                      context,
                      ref,
                      result,
                      l10n.feedbackSearchCleared,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Nested Settings: Storage, Cache & Backup.
class SettingsStorageScreen extends ConsumerStatefulWidget {
  /// Creates a [SettingsStorageScreen].
  const SettingsStorageScreen({
    this.onExportBackup,
    this.onImportBackup,
    this.onShareDebugLogs,
    super.key,
  });

  /// Optional backup export hook for tests.
  final BackupExporterCallback? onExportBackup;

  /// Optional backup import hook for tests.
  final BackupImporterCallback? onImportBackup;

  /// Optional debug log share hook for tests.
  final DebugLogShareCallback? onShareDebugLogs;

  @override
  ConsumerState<SettingsStorageScreen> createState() =>
      _SettingsStorageScreenState();
}

class _SettingsStorageScreenState extends ConsumerState<SettingsStorageScreen> {
  bool _isExportingDebugLogs = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return _SettingsSubScaffold(
      screenKey: const ValueKey<String>('settings_storage_screen'),
      title: l10n.settingsSectionStorage,
      children: <Widget>[
        SettingsGroupCard(
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('setting_clear_cache'),
              leading: const Icon(Icons.cleaning_services_outlined),
              title: Text(l10n.settingsClearCache),
              subtitle: Text(l10n.settingsClearCacheSubtitle),
              onTap: () async {
                HapticFeedback.lightImpact();
                final result = await notifier.clearCache();
                if (context.mounted) {
                  _showSettingsResultSnack(
                    context,
                    ref,
                    result,
                    l10n.feedbackCacheCleared,
                  );
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_export_backup'),
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(l10n.settingsExportBackup),
              subtitle: Text(l10n.settingsExportBackupSubtitle),
              onTap: () => _exportBackup(context, ref, l10n),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_import_backup'),
              leading: const Icon(Icons.restore_page_outlined),
              title: Text(l10n.settingsImportBackup),
              subtitle: Text(l10n.settingsImportBackupSubtitle),
              onTap: () => _importBackup(context, ref, l10n),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('setting_auto_save_session_logs'),
              secondary: const Icon(Icons.save_alt_rounded),
              title: Text(l10n.settingsAutoSaveSessionLogs),
              subtitle: Text(l10n.settingsAutoSaveSessionLogsSubtitle),
              value: settings.autoSaveSessionLogs,
              onChanged: (bool value) {
                HapticFeedback.lightImpact();
                notifier.updateSettings(
                  (AppSettings s) => s.copyWith(autoSaveSessionLogs: value),
                );
                ref.read(sessionLogWriterProvider).setEnabled(value);
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_export_debug_logs'),
              enabled: !_isExportingDebugLogs,
              leading: const Icon(Icons.bug_report_outlined),
              title: Text(l10n.settingsExportDebugLogs),
              subtitle: Text(l10n.settingsExportDebugLogsSubtitle),
              trailing: _isExportingDebugLogs
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: _isExportingDebugLogs
                  ? null
                  : () => _exportDebugLogs(context, l10n),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey<String>('setting_reset_settings'),
              leading: Icon(Icons.restart_alt_rounded, color: scheme.error),
              title: Text(
                l10n.settingsResetSettings,
                style: TextStyle(color: scheme.error),
              ),
              subtitle: Text(l10n.settingsResetSettingsSubtitle),
              onTap: () => _confirmSettingsAction(
                context: context,
                title: l10n.dialogResetTitle,
                body: l10n.dialogResetBody,
                confirmLabel: l10n.dialogConfirm,
                cancelLabel: l10n.dialogCancel,
                onConfirmed: () async {
                  final result = await notifier.resetSettings();
                  if (context.mounted) {
                    _showSettingsResultSnack(
                      context,
                      ref,
                      result,
                      l10n.feedbackSettingsReset,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _exportDebugLogs(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    if (_isExportingDebugLogs) return;
    HapticFeedback.lightImpact();
    setState(() => _isExportingDebugLogs = true);

    final logger = ref.read(appLoggerProvider);
    final packageInfo = ref.read(packageInfoProvider).asData?.value;
    final header = <String>[
      if (packageInfo != null)
        'AppVersion: ${packageInfo.version}+${packageInfo.buildNumber}',
      'Platform: ${defaultTargetPlatform.name}',
    ].join('\n');

    try {
      final exporter = ref.read(debugLogExporterProvider);
      final nativeLogs = await exporter.drainNativeLogs();
      final result = await exporter.exportToDownloads(
        logger,
        header: header,
        nativeLogs: nativeLogs,
      );
      if (!context.mounted) return;
      switch (result) {
        case Success<DebugLogExportResult>(:final value):
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.feedbackDebugLogsSaved(value.displayPath)),
                action: SnackBarAction(
                  key: const ValueKey<String>('debug_logs_share_action'),
                  label: l10n.settingsShareDebugLogsAction,
                  onPressed: () => _shareDebugLogs(
                    logger.exportText(header: header, nativeLogs: nativeLogs),
                  ),
                ),
              ),
            );
        case FailureResult<DebugLogExportResult>(:final failure):
          final translated = ref
              .read(errorHandlerProvider)
              .userMessage(failure);
          final message = translated.trim().isNotEmpty
              ? translated
              : l10n.feedbackDebugLogsSaveFailed;
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingDebugLogs = false);
      }
    }
  }

  Future<void> _shareDebugLogs(String logText) async {
    try {
      final shareHook = widget.onShareDebugLogs;
      if (shareHook != null) {
        await shareHook(logText);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: logText, subject: 'Orbitune Debug Log'),
        );
      }
    } catch (error, stackTrace) {
      ref
          .read(appLoggerProvider)
          .warning(
            'SettingsStorage',
            'Failed to share debug logs: $error',
            error: error,
            stackTrace: stackTrace,
          );
    }
  }

  Future<void> _exportBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await ref.read(settingsProvider.notifier).exportBackupJson();
    if (!context.mounted) return;
    switch (result) {
      case Success<String>(:final value):
        final exporter = widget.onExportBackup;
        if (exporter != null) {
          await exporter(value);
        } else {
          final bytes = Uint8List.fromList(utf8.encode(value));
          final savedUri = await FilePicker.saveFile(
            fileName: 'orbitune_backup.json',
            bytes: bytes,
            mimeType: 'application/json',
          );
          if (savedUri == null) {
            await SharePlus.instance.share(
              ShareParams(text: value, subject: 'Orbitune Backup'),
            );
          }
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.feedbackBackupExported(value.length))),
          );
        }
      case FailureResult<String>(:final failure):
        _showSettingsFailureSnack(context, ref, failure);
    }
  }

  Future<void> _importBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    String? jsonText;
    final importer = widget.onImportBackup;
    if (importer != null) {
      jsonText = await importer();
    } else {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['json'],
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        jsonText = utf8.decode(bytes);
      }
    }
    if (jsonText == null || jsonText.isEmpty) return;
    final result = await ref
        .read(settingsProvider.notifier)
        .restoreBackupJson(jsonText);
    if (!context.mounted) return;
    _showSettingsResultSnack(context, ref, result, l10n.feedbackBackupRestored);
  }
}

Future<void> _confirmSettingsAction({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  required Future<void> Function() onConfirmed,
}) async {
  HapticFeedback.mediumImpact();
  final accepted = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          key: const ValueKey<String>('dialog_confirm_btn'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  if (accepted ?? false) {
    await onConfirmed();
  }
}

void _showSettingsResultSnack<T>(
  BuildContext context,
  WidgetRef ref,
  Result<T> result,
  String successMessage,
) {
  switch (result) {
    case Success<T>():
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(successMessage)));
    case FailureResult<T>(:final failure):
      _showSettingsFailureSnack(context, ref, failure);
  }
}

void _showSettingsFailureSnack(
  BuildContext context,
  WidgetRef ref,
  AppFailure failure,
) {
  final msg = ref.read(errorHandlerProvider).userMessage(failure);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

String _themeModeLabel(AppLocalizations l10n, AppThemeMode mode) =>
    switch (mode) {
      AppThemeMode.system => l10n.settingsThemeSystem,
      AppThemeMode.light => l10n.settingsThemeLight,
      AppThemeMode.dark => l10n.settingsThemeDark,
      AppThemeMode.amoled => l10n.settingsThemeAmoled,
    };

String _thumbnailQualityLabel(
  AppLocalizations l10n,
  ThumbnailQualityPreference quality,
) => switch (quality) {
  ThumbnailQualityPreference.low => l10n.settingsThumbnailLow,
  ThumbnailQualityPreference.medium => l10n.settingsThumbnailMedium,
  ThumbnailQualityPreference.high => l10n.settingsThumbnailHigh,
};

String _localeLabel(AppLocalizations l10n, String? code) => switch (code) {
  'en' => l10n.settingsLanguageEn,
  'es' => l10n.settingsLanguageEs,
  'zh' => l10n.settingsLanguageZh,
  'zh_Hant' => l10n.settingsLanguageZhHant,
  _ => l10n.settingsLanguageSystem,
};

String _qualityLabel(AppLocalizations l10n, AudioQualityPreference quality) =>
    switch (quality) {
      AudioQualityPreference.low => l10n.settingsQualityLow,
      AudioQualityPreference.medium => l10n.settingsQualityMedium,
      AudioQualityPreference.high => l10n.settingsQualityHigh,
      AudioQualityPreference.lossless => l10n.settingsQualityLossless,
    };

String _networkModeLabel(AppLocalizations l10n, StreamingNetworkMode mode) =>
    switch (mode) {
      StreamingNetworkMode.all => l10n.settingsNetworkAll,
      StreamingNetworkMode.wifiOnly => l10n.settingsNetworkWifiOnly,
      StreamingNetworkMode.dataSaver => l10n.settingsNetworkDataSaver,
    };

String _bufferLabel(AppLocalizations l10n, BufferProfile profile) =>
    switch (profile) {
      BufferProfile.lowLatency => l10n.settingsBufferLow,
      BufferProfile.balanced => l10n.settingsBufferBalanced,
      BufferProfile.highStability => l10n.settingsBufferHigh,
    };

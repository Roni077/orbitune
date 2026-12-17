import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/utils/path_utils.dart';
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

/// #21 Settings screen covering appearance, playback, streaming, storage,
/// backup/restore, history clearing, cache management, and reset actions.
class SettingsScreen extends ConsumerWidget {
  /// Creates a [SettingsScreen].
  const SettingsScreen({
    this.onPickDirectory,
    this.onExportBackup,
    this.onImportBackup,
    super.key,
  });

  /// Optional directory picker hook for tests.
  final DirectoryPickerCallback? onPickDirectory;

  /// Optional backup export hook for tests.
  final BackupExporterCallback? onExportBackup;

  /// Optional backup import hook for tests.
  final BackupImporterCallback? onImportBackup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final packageInfoAsync = ref.watch(packageInfoProvider);
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return Scaffold(
      key: const ValueKey<String>('settings_screen'),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar.large(title: Text(l10n.settingsTitle)),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: OrbituneBreakpoints.maxContentWidth,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    8,
                    tokens.pagePadding,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _SectionHeader(title: l10n.settingsSectionAppearance),
                      _SettingsGroupCard(
                        children: <Widget>[
                          ListTile(
                            key: const ValueKey<String>('setting_theme_mode'),
                            leading: const Icon(Icons.palette_outlined),
                            title: Text(l10n.settingsThemeMode),
                            subtitle: Text(
                              _themeModeLabel(l10n, settings.themeMode),
                            ),
                            trailing: DropdownButton<AppThemeMode>(
                              key: const ValueKey<String>(
                                'theme_mode_dropdown',
                              ),
                              value: settings.themeMode,
                              underline: const SizedBox.shrink(),
                              onChanged: (AppThemeMode? value) {
                                if (value != null) {
                                  HapticFeedback.lightImpact();
                                  notifier.updateSettings(
                                    (AppSettings s) =>
                                        s.copyWith(themeMode: value),
                                  );
                                }
                              },
                              items: <DropdownMenuItem<AppThemeMode>>[
                                DropdownMenuItem(
                                  value: AppThemeMode.system,
                                  child: Text(l10n.settingsThemeSystem),
                                ),
                                DropdownMenuItem(
                                  value: AppThemeMode.light,
                                  child: Text(l10n.settingsThemeLight),
                                ),
                                DropdownMenuItem(
                                  value: AppThemeMode.dark,
                                  child: Text(l10n.settingsThemeDark),
                                ),
                                DropdownMenuItem(
                                  value: AppThemeMode.amoled,
                                  child: Text(l10n.settingsThemeAmoled),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey<String>(
                              'setting_dynamic_color',
                            ),
                            secondary: const Icon(Icons.auto_awesome_outlined),
                            title: Text(l10n.settingsDynamicColor),
                            subtitle: Text(l10n.settingsDynamicColorSubtitle),
                            value: settings.useDynamicColor,
                            onChanged: (bool value) {
                              HapticFeedback.lightImpact();
                              notifier.updateSettings(
                                (AppSettings s) =>
                                    s.copyWith(useDynamicColor: value),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>('setting_language'),
                            leading: const Icon(Icons.translate_rounded),
                            title: Text(l10n.settingsLanguage),
                            subtitle: Text(
                              _localeLabel(l10n, settings.localeCode),
                            ),
                            trailing: DropdownButton<String?>(
                              key: const ValueKey<String>('language_dropdown'),
                              value: settings.localeCode,
                              underline: const SizedBox.shrink(),
                              onChanged: (String? value) {
                                HapticFeedback.lightImpact();
                                notifier.updateSettings(
                                  (AppSettings s) =>
                                      s.copyWith(localeCode: value),
                                );
                              },
                              items: <DropdownMenuItem<String?>>[
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(l10n.settingsLanguageSystem),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'en',
                                  child: Text(l10n.settingsLanguageEn),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'es',
                                  child: Text(l10n.settingsLanguageEs),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _SectionHeader(title: l10n.settingsSectionPlayback),
                      _SettingsGroupCard(
                        children: <Widget>[
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_audio_quality',
                            ),
                            leading: const Icon(Icons.high_quality_outlined),
                            title: Text(l10n.settingsAudioQuality),
                            subtitle: Text(
                              _qualityLabel(l10n, settings.audioQuality),
                            ),
                            trailing: DropdownButton<AudioQualityPreference>(
                              value: settings.audioQuality,
                              underline: const SizedBox.shrink(),
                              onChanged: (AudioQualityPreference? value) {
                                if (value != null) {
                                  HapticFeedback.lightImpact();
                                  notifier.updateSettings(
                                    (AppSettings s) =>
                                        s.copyWith(audioQuality: value),
                                  );
                                }
                              },
                              items: <DropdownMenuItem<AudioQualityPreference>>[
                                DropdownMenuItem(
                                  value: AudioQualityPreference.low,
                                  child: Text(l10n.settingsQualityLow),
                                ),
                                DropdownMenuItem(
                                  value: AudioQualityPreference.medium,
                                  child: Text(l10n.settingsQualityMedium),
                                ),
                                DropdownMenuItem(
                                  value: AudioQualityPreference.high,
                                  child: Text(l10n.settingsQualityHigh),
                                ),
                                DropdownMenuItem(
                                  value: AudioQualityPreference.lossless,
                                  child: Text(l10n.settingsQualityLossless),
                                ),
                              ],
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
                                (AppSettings s) => s.copyWith(
                                  gaplessPlayback: value,
                                  crossfadeSeconds: value
                                      ? 0
                                      : s.crossfadeSeconds,
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Text(
                                      l10n.settingsCrossfade,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    Text(
                                      l10n.settingsCrossfadeValue(
                                        settings.crossfadeSeconds,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: scheme.primary),
                                    ),
                                  ],
                                ),
                                Slider(
                                  key: const ValueKey<String>(
                                    'setting_crossfade_slider',
                                  ),
                                  value: settings.crossfadeSeconds.toDouble(),
                                  min: 0,
                                  max: 12,
                                  divisions: 12,
                                  label: l10n.settingsCrossfadeValue(
                                    settings.crossfadeSeconds,
                                  ),
                                  onChanged: (double value) {
                                    final secs = value.round();
                                    notifier.updateSettings(
                                      (AppSettings s) => s.copyWith(
                                        crossfadeSeconds: secs,
                                        gaplessPlayback: secs == 0,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey<String>(
                              'setting_normalization',
                            ),
                            secondary: const Icon(Icons.graphic_eq_rounded),
                            title: Text(l10n.settingsVolumeNormalization),
                            subtitle: Text(
                              l10n.settingsVolumeNormalizationSubtitle,
                            ),
                            value: settings.volumeNormalization,
                            onChanged: (bool value) {
                              HapticFeedback.lightImpact();
                              notifier.updateSettings(
                                (AppSettings s) =>
                                    s.copyWith(volumeNormalization: value),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_equalizer_link',
                            ),
                            leading: const Icon(Icons.equalizer_rounded),
                            title: Text(l10n.settingsEqualizerLink),
                            subtitle: Text(l10n.settingsEqualizerSubtitle),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(AppRoutes.equalizer),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _SectionHeader(title: l10n.settingsSectionStreaming),
                      _SettingsGroupCard(
                        children: <Widget>[
                          ListTile(
                            key: const ValueKey<String>('setting_network_mode'),
                            leading: const Icon(Icons.wifi_tethering_rounded),
                            title: Text(l10n.settingsNetworkMode),
                            subtitle: Text(
                              _networkModeLabel(
                                l10n,
                                settings.streamingNetworkMode,
                              ),
                            ),
                            trailing: DropdownButton<StreamingNetworkMode>(
                              value: settings.streamingNetworkMode,
                              underline: const SizedBox.shrink(),
                              onChanged: (StreamingNetworkMode? value) {
                                if (value != null) {
                                  HapticFeedback.lightImpact();
                                  notifier.updateSettings(
                                    (AppSettings s) =>
                                        s.copyWith(streamingNetworkMode: value),
                                  );
                                }
                              },
                              items: <DropdownMenuItem<StreamingNetworkMode>>[
                                DropdownMenuItem(
                                  value: StreamingNetworkMode.all,
                                  child: Text(l10n.settingsNetworkAll),
                                ),
                                DropdownMenuItem(
                                  value: StreamingNetworkMode.wifiOnly,
                                  child: Text(l10n.settingsNetworkWifiOnly),
                                ),
                                DropdownMenuItem(
                                  value: StreamingNetworkMode.dataSaver,
                                  child: Text(l10n.settingsNetworkDataSaver),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_buffer_profile',
                            ),
                            leading: const Icon(Icons.speed_rounded),
                            title: Text(l10n.settingsBufferProfile),
                            subtitle: Text(
                              _bufferLabel(l10n, settings.bufferProfile),
                            ),
                            trailing: DropdownButton<BufferProfile>(
                              value: settings.bufferProfile,
                              underline: const SizedBox.shrink(),
                              onChanged: (BufferProfile? value) {
                                if (value != null) {
                                  HapticFeedback.lightImpact();
                                  notifier.updateSettings(
                                    (AppSettings s) =>
                                        s.copyWith(bufferProfile: value),
                                  );
                                }
                              },
                              items: <DropdownMenuItem<BufferProfile>>[
                                DropdownMenuItem(
                                  value: BufferProfile.lowLatency,
                                  child: Text(l10n.settingsBufferLow),
                                ),
                                DropdownMenuItem(
                                  value: BufferProfile.balanced,
                                  child: Text(l10n.settingsBufferBalanced),
                                ),
                                DropdownMenuItem(
                                  value: BufferProfile.highStability,
                                  child: Text(l10n.settingsBufferHigh),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey<String>(
                              'setting_download_wifi',
                            ),
                            secondary: const Icon(
                              Icons.download_for_offline_outlined,
                            ),
                            title: Text(l10n.settingsDownloadWifiOnly),
                            subtitle: Text(
                              l10n.settingsDownloadWifiOnlySubtitle,
                            ),
                            value: settings.downloadWifiOnly,
                            onChanged: (bool value) {
                              HapticFeedback.lightImpact();
                              notifier.updateSettings(
                                (AppSettings s) =>
                                    s.copyWith(downloadWifiOnly: value),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_download_location',
                            ),
                            leading: const Icon(Icons.folder_open_rounded),
                            title: Text(l10n.settingsDownloadLocation),
                            subtitle: Text(
                              settings.downloadDirectoryPath ??
                                  l10n.settingsDownloadLocationDefault,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => _pickDownloadFolder(notifier),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey<String>(
                              'setting_notifications',
                            ),
                            secondary: const Icon(
                              Icons.notifications_none_rounded,
                            ),
                            title: Text(l10n.settingsNotifications),
                            subtitle: Text(l10n.settingsNotificationsSubtitle),
                            value: settings.showNotifications,
                            onChanged: (bool value) {
                              HapticFeedback.lightImpact();
                              notifier.updateSettings(
                                (AppSettings s) =>
                                    s.copyWith(showNotifications: value),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey<String>(
                              'setting_background_play',
                            ),
                            secondary: const Icon(
                              Icons.play_circle_outline_rounded,
                            ),
                            title: Text(l10n.settingsBackgroundPlay),
                            subtitle: Text(l10n.settingsBackgroundPlaySubtitle),
                            value: settings.backgroundPlaybackEnabled,
                            onChanged: (bool value) {
                              HapticFeedback.lightImpact();
                              notifier.updateSettings(
                                (AppSettings s) => s.copyWith(
                                  backgroundPlaybackEnabled: value,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _SectionHeader(title: l10n.settingsSectionData),
                      _SettingsGroupCard(
                        children: <Widget>[
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_export_backup',
                            ),
                            leading: const Icon(Icons.upload_file_rounded),
                            title: Text(l10n.settingsExportBackup),
                            subtitle: Text(l10n.settingsExportBackupSubtitle),
                            onTap: () => _exportBackup(context, ref, l10n),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_import_backup',
                            ),
                            leading: const Icon(Icons.restore_page_outlined),
                            title: Text(l10n.settingsImportBackup),
                            subtitle: Text(l10n.settingsImportBackupSubtitle),
                            onTap: () => _importBackup(context, ref, l10n),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_clear_playback',
                            ),
                            leading: const Icon(
                              Icons.history_toggle_off_rounded,
                            ),
                            title: Text(l10n.settingsClearPlaybackHistory),
                            subtitle: Text(
                              l10n.settingsClearPlaybackHistorySubtitle,
                            ),
                            onTap: () => _confirmAction(
                              context: context,
                              title: l10n.dialogClearPlaybackTitle,
                              body: l10n.dialogClearPlaybackBody,
                              confirmLabel: l10n.dialogConfirm,
                              cancelLabel: l10n.dialogCancel,
                              onConfirmed: () async {
                                final result = await notifier
                                    .clearPlaybackHistory();
                                if (context.mounted) {
                                  _showResultSnack(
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
                            leading: const Icon(Icons.search_off_rounded),
                            title: Text(l10n.settingsClearSearchHistory),
                            subtitle: Text(
                              l10n.settingsClearSearchHistorySubtitle,
                            ),
                            onTap: () => _confirmAction(
                              context: context,
                              title: l10n.dialogClearSearchTitle,
                              body: l10n.dialogClearSearchBody,
                              confirmLabel: l10n.dialogConfirm,
                              cancelLabel: l10n.dialogCancel,
                              onConfirmed: () async {
                                final result = await notifier
                                    .clearSearchHistory();
                                if (context.mounted) {
                                  _showResultSnack(
                                    context,
                                    ref,
                                    result,
                                    l10n.feedbackSearchCleared,
                                  );
                                }
                              },
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>('setting_clear_cache'),
                            leading: const Icon(
                              Icons.cleaning_services_outlined,
                            ),
                            title: Text(l10n.settingsClearCache),
                            subtitle: Text(l10n.settingsClearCacheSubtitle),
                            onTap: () async {
                              final result = await notifier.clearCache();
                              if (context.mounted) {
                                _showResultSnack(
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
                            key: const ValueKey<String>(
                              'setting_reset_settings',
                            ),
                            leading: Icon(
                              Icons.restart_alt_rounded,
                              color: scheme.error,
                            ),
                            title: Text(
                              l10n.settingsResetSettings,
                              style: TextStyle(color: scheme.error),
                            ),
                            subtitle: Text(l10n.settingsResetSettingsSubtitle),
                            onTap: () => _confirmAction(
                              context: context,
                              title: l10n.dialogResetTitle,
                              body: l10n.dialogResetBody,
                              confirmLabel: l10n.dialogConfirm,
                              cancelLabel: l10n.dialogCancel,
                              onConfirmed: () async {
                                final result = await notifier.resetSettings();
                                if (context.mounted) {
                                  _showResultSnack(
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
                      const SizedBox(height: 20),
                      _SectionHeader(title: l10n.settingsSectionAbout),
                      _SettingsGroupCard(
                        children: <Widget>[
                          ListTile(
                            key: const ValueKey<String>('setting_about_link'),
                            leading: const Icon(Icons.info_outline_rounded),
                            title: Text(l10n.drawerAbout),
                            subtitle: Text(
                              packageInfoAsync.when(
                                data: (info) => l10n.settingsVersion(
                                  info.version,
                                  info.buildNumber,
                                ),
                                loading: () => l10n.appTitle,
                                error: (_, _) => l10n.appTitle,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(AppRoutes.about),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            key: const ValueKey<String>(
                              'setting_licenses_link',
                            ),
                            leading: const Icon(Icons.description_outlined),
                            title: Text(l10n.drawerLicenses),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(AppRoutes.licenses),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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

  Future<void> _exportBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await ref.read(settingsProvider.notifier).exportBackupJson();
    if (!context.mounted) {
      return;
    }

    switch (result) {
      case Success<String>(:final value):
        final exporter = onExportBackup;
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
        _showFailureSnack(context, ref, failure);
    }
  }

  Future<void> _importBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    String? jsonText;
    final importer = onImportBackup;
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

    if (jsonText == null || jsonText.isEmpty) {
      return;
    }

    final result = await ref
        .read(settingsProvider.notifier)
        .restoreBackupJson(jsonText);
    if (!context.mounted) {
      return;
    }

    _showResultSnack(context, ref, result, l10n.feedbackBackupRestored);
  }

  Future<void> _confirmAction({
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

  void _showResultSnack<T>(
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
        _showFailureSnack(context, ref, failure);
    }
  }

  void _showFailureSnack(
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

  String _localeLabel(AppLocalizations l10n, String? code) => switch (code) {
    'en' => l10n.settingsLanguageEn,
    'es' => l10n.settingsLanguageEs,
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
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});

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

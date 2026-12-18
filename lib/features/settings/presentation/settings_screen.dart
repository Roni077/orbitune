import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/settings/presentation/settings_subscreens.dart';
import 'package:orbitune/l10n/app_localizations.dart';

export 'settings_subscreens.dart'
    show
        BackupExporterCallback,
        BackupImporterCallback,
        DirectoryPickerCallback;

/// #21 Settings hub routing cleanly to nested Settings subscreens.
class SettingsScreen extends ConsumerWidget {
  /// Creates a [SettingsScreen].
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final packageInfoAsync = ref.watch(packageInfoProvider);
    final tokens = OrbituneDesignTokens.of(context);

    return Scaffold(
      key: const ValueKey<String>('settings_screen'),
      appBar: AppBar(title: Text(l10n.settingsTitle)),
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
              child: SettingsGroupCard(
                children: <Widget>[
                  ListTile(
                    key: const ValueKey<String>('settings_nav_appearance'),
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(l10n.settingsSectionAppearance),
                    subtitle: Text(l10n.settingsAppearanceSummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsAppearance),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey<String>('settings_nav_playback'),
                    leading: const Icon(Icons.tune_rounded),
                    title: Text(l10n.settingsSectionPlayback),
                    subtitle: Text(l10n.settingsPlaybackSummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsPlayback),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey<String>('settings_nav_network'),
                    leading: const Icon(Icons.wifi_rounded),
                    title: Text(l10n.settingsSectionNetwork),
                    subtitle: Text(l10n.settingsNetworkSummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsNetwork),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey<String>('settings_nav_downloads'),
                    leading: const Icon(Icons.download_outlined),
                    title: Text(l10n.settingsSectionDownloads),
                    subtitle: Text(l10n.settingsDownloadsSummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsDownloads),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey<String>('settings_nav_library'),
                    leading: const Icon(Icons.library_music_outlined),
                    title: Text(l10n.settingsSectionLibrary),
                    subtitle: Text(l10n.settingsLibrarySummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsLibrary),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey<String>('settings_nav_storage'),
                    leading: const Icon(Icons.storage_rounded),
                    title: Text(l10n.settingsSectionStorage),
                    subtitle: Text(l10n.settingsStorageSummary),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.settingsStorage),
                  ),
                  const Divider(height: 1),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

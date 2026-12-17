import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Inherited handle allowing nested branch screens to open the root drawer.
class OrbituneShellScope extends InheritedWidget {
  /// Creates an [OrbituneShellScope].
  const OrbituneShellScope({
    required this.openDrawer,
    required this.isCompact,
    required super.child,
    super.key,
  });

  /// Callback opening the root [Scaffold]'s `NavigationDrawer`.
  final VoidCallback openDrawer;

  /// Whether the shell is currently in compact (`< 600dp`) bottom-nav layout.
  final bool isCompact;

  /// Looks up the nearest [OrbituneShellScope], if any.
  static OrbituneShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OrbituneShellScope>();

  @override
  bool updateShouldNotify(OrbituneShellScope oldWidget) =>
      openDrawer != oldWidget.openDrawer || isCompact != oldWidget.isCompact;
}

/// Adaptive 4-tab navigation shell hosting bottom bar / rail, drawer, and
/// optional docked mini-player slot.
class OrbituneShellScaffold extends StatefulWidget {
  /// Creates an [OrbituneShellScaffold].
  const OrbituneShellScaffold({
    required this.navigationShell,
    this.miniPlayer,
    super.key,
  });

  /// `go_router` stateful navigation shell managing the 4 root branches.
  final StatefulNavigationShell navigationShell;

  /// Optional docked mini-player widget shown when playback is active.
  final Widget? miniPlayer;

  @override
  State<OrbituneShellScaffold> createState() => _OrbituneShellScaffoldState();
}

class _OrbituneShellScaffoldState extends State<OrbituneShellScaffold> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectBranch(int index) {
    HapticFeedback.lightImpact();
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final miniPlayer = widget.miniPlayer;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final width = constraints.maxWidth;
        final isMedium = width >= OrbituneBreakpoints.medium;
        final isExpanded = width >= OrbituneBreakpoints.expanded;

        return OrbituneShellScope(
          openDrawer: _openDrawer,
          isCompact: !isMedium,
          child: Scaffold(
            key: _scaffoldKey,
            drawer: _OrbituneNavigationDrawer(
              l10n: l10n,
              onNavigate: (String route) {
                Navigator.of(context).pop();
                context.push(route);
              },
            ),
            body: SafeArea(
              top: false,
              bottom: !isMedium,
              child: isMedium
                  ? Row(
                      children: <Widget>[
                        NavigationRail(
                          key: const ValueKey<String>('orbitune_nav_rail'),
                          selectedIndex: widget.navigationShell.currentIndex,
                          extended: isExpanded,
                          backgroundColor: scheme.surfaceContainerLow,
                          labelType: isExpanded
                              ? NavigationRailLabelType.none
                              : NavigationRailLabelType.all,
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: IconButton(
                              key: const ValueKey<String>(
                                'rail_drawer_menu_button',
                              ),
                              tooltip: l10n.navMenuSemantic,
                              onPressed: _openDrawer,
                              icon: const Icon(Icons.menu_rounded),
                            ),
                          ),
                          onDestinationSelected: _selectBranch,
                          destinations: <NavigationRailDestination>[
                            NavigationRailDestination(
                              icon: const Icon(Icons.home_outlined),
                              selectedIcon: const Icon(Icons.home_rounded),
                              label: Text(l10n.navHome),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.explore_outlined),
                              selectedIcon: const Icon(Icons.explore_rounded),
                              label: Text(l10n.navExplore),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.search_outlined),
                              selectedIcon: const Icon(Icons.search_rounded),
                              label: Text(l10n.navSearch),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.library_music_outlined),
                              selectedIcon: const Icon(
                                Icons.library_music_rounded,
                              ),
                              label: Text(l10n.navLibrary),
                            ),
                          ],
                        ),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: scheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              Expanded(child: widget.navigationShell),
                              ?miniPlayer,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: <Widget>[
                        Expanded(child: widget.navigationShell),
                        ?miniPlayer,
                      ],
                    ),
            ),
            bottomNavigationBar: isMedium
                ? null
                : NavigationBar(
                    key: const ValueKey<String>('orbitune_bottom_nav'),
                    height: 80,
                    backgroundColor: scheme.surfaceContainerLow,
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: _selectBranch,
                    destinations: <NavigationDestination>[
                      NavigationDestination(
                        key: const ValueKey<String>('nav_tab_home'),
                        icon: const Icon(Icons.home_outlined),
                        selectedIcon: const Icon(Icons.home_rounded),
                        label: l10n.navHome,
                      ),
                      NavigationDestination(
                        key: const ValueKey<String>('nav_tab_explore'),
                        icon: const Icon(Icons.explore_outlined),
                        selectedIcon: const Icon(Icons.explore_rounded),
                        label: l10n.navExplore,
                      ),
                      NavigationDestination(
                        key: const ValueKey<String>('nav_tab_search'),
                        icon: const Icon(Icons.search_outlined),
                        selectedIcon: const Icon(Icons.search_rounded),
                        label: l10n.navSearch,
                      ),
                      NavigationDestination(
                        key: const ValueKey<String>('nav_tab_library'),
                        icon: const Icon(Icons.library_music_outlined),
                        selectedIcon: const Icon(Icons.library_music_rounded),
                        label: l10n.navLibrary,
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _OrbituneNavigationDrawer extends StatelessWidget {
  const _OrbituneNavigationDrawer({
    required this.l10n,
    required this.onNavigate,
  });

  final AppLocalizations l10n;
  final void Function(String route) onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currentUri = GoRouterState.of(context).uri.path;

    final items = <({String route, IconData icon, String label, String key})>[
      (
        route: AppRoutes.radio,
        icon: Icons.radio_rounded,
        label: l10n.drawerRadio,
        key: 'drawer_radio',
      ),
      (
        route: AppRoutes.localMusic,
        icon: Icons.audio_file_rounded,
        label: l10n.drawerLocalMusic,
        key: 'drawer_local',
      ),
      (
        route: AppRoutes.downloads,
        icon: Icons.download_done_rounded,
        label: l10n.drawerDownloads,
        key: 'drawer_downloads',
      ),
      (
        route: AppRoutes.favorites,
        icon: Icons.favorite_rounded,
        label: l10n.drawerFavorites,
        key: 'drawer_favorites',
      ),
      (
        route: AppRoutes.history,
        icon: Icons.history_rounded,
        label: l10n.drawerHistory,
        key: 'drawer_history',
      ),
    ];

    final appItems =
        <({String route, IconData icon, String label, String key})>[
          (
            route: AppRoutes.equalizer,
            icon: Icons.equalizer_rounded,
            label: l10n.drawerEqualizer,
            key: 'drawer_equalizer',
          ),
          (
            route: AppRoutes.settings,
            icon: Icons.settings_rounded,
            label: l10n.drawerSettings,
            key: 'drawer_settings',
          ),
          (
            route: AppRoutes.about,
            icon: Icons.info_outline_rounded,
            label: l10n.drawerAbout,
            key: 'drawer_about',
          ),
          (
            route: AppRoutes.licenses,
            icon: Icons.description_outlined,
            label: l10n.drawerLicenses,
            key: 'drawer_licenses',
          ),
        ];

    final allEntries =
        <({String route, IconData icon, String label, String key})>[
          ...items,
          ...appItems,
        ];
    final selectedIndex = allEntries.indexWhere((e) => e.route == currentUri);

    return NavigationDrawer(
      key: const ValueKey<String>('orbitune_nav_drawer'),
      selectedIndex: selectedIndex >= 0 ? selectedIndex : null,
      onDestinationSelected: (int index) => onNavigate(allEntries[index].route),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.graphic_eq_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.appTitle, style: theme.textTheme.titleLarge),
                    Text(
                      l10n.appTagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 16, 8),
          child: Text(
            l10n.drawerAudioSources,
            style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
        ),
        for (final item in items)
          NavigationDrawerDestination(
            key: ValueKey<String>(item.key),
            icon: Icon(item.icon),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 212),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Divider(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 4, 16, 8),
          child: Text(
            l10n.drawerAudioAndApp,
            style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
        ),
        for (final item in appItems)
          NavigationDrawerDestination(
            key: ValueKey<String>(item.key),
            icon: Icon(item.icon),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 212),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }
}

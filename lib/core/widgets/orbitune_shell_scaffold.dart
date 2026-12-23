import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_bottom_nav_bar.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Inherited handle exposing responsive layout metadata to shell branches.
class OrbituneShellScope extends InheritedWidget {
  /// Creates an [OrbituneShellScope].
  const OrbituneShellScope({
    required this.isCompact,
    required super.child,
    super.key,
  });

  /// Whether the shell is currently in compact (`< 600dp`) bottom-nav layout.
  final bool isCompact;

  /// Looks up the nearest [OrbituneShellScope], if any.
  static OrbituneShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OrbituneShellScope>();

  @override
  bool updateShouldNotify(OrbituneShellScope oldWidget) =>
      isCompact != oldWidget.isCompact;
}

/// Adaptive 4-tab navigation shell hosting bottom bar / rail and optional
/// docked mini-player slot.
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
          isCompact: !isMedium,
          child: Scaffold(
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
                          trailing: Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: IconButton(
                                  key: const ValueKey<String>(
                                    'rail_settings_button',
                                  ),
                                  tooltip: l10n.drawerSettings,
                                  onPressed: () =>
                                      context.push(AppRoutes.settings),
                                  icon: const Icon(Icons.settings_outlined),
                                ),
                              ),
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
                : OrbituneBottomNavBar(
                    key: const ValueKey<String>('orbitune_bottom_nav'),
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: _selectBranch,
                    destinations: <OrbituneBottomNavDestination>[
                      OrbituneBottomNavDestination(
                        key: const ValueKey<String>('nav_tab_home'),
                        icon: Icons.home_outlined,
                        selectedIcon: Icons.home_rounded,
                        label: l10n.navHome,
                      ),
                      OrbituneBottomNavDestination(
                        key: const ValueKey<String>('nav_tab_explore'),
                        icon: Icons.explore_outlined,
                        selectedIcon: Icons.explore_rounded,
                        label: l10n.navExplore,
                      ),
                      OrbituneBottomNavDestination(
                        key: const ValueKey<String>('nav_tab_search'),
                        icon: Icons.search_outlined,
                        selectedIcon: Icons.search_rounded,
                        label: l10n.navSearch,
                      ),
                      OrbituneBottomNavDestination(
                        key: const ValueKey<String>('nav_tab_library'),
                        icon: Icons.library_music_outlined,
                        selectedIcon: Icons.library_music_rounded,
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

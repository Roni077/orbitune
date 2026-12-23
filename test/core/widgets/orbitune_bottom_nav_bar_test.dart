import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_bottom_nav_bar.dart';

const List<OrbituneBottomNavDestination> _englishDestinations =
    <OrbituneBottomNavDestination>[
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_home'),
        selectedIcon: Icons.home_rounded,
        label: 'Home',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_explore'),
        selectedIcon: Icons.explore_rounded,
        label: 'Explore',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_search'),
        selectedIcon: Icons.search_rounded,
        label: 'Search',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_library'),
        selectedIcon: Icons.library_music_rounded,
        label: 'Library',
      ),
    ];

const List<OrbituneBottomNavDestination> _spanishDestinations =
    <OrbituneBottomNavDestination>[
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_home'),
        selectedIcon: Icons.home_rounded,
        label: 'Inicio',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_explore'),
        selectedIcon: Icons.explore_rounded,
        label: 'Explorar',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_search'),
        selectedIcon: Icons.search_rounded,
        label: 'Buscar',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_library'),
        selectedIcon: Icons.library_music_rounded,
        label: 'Biblioteca',
      ),
    ];

Widget _buildHarness({
  required ThemeData theme,
  required List<OrbituneBottomNavDestination> destinations,
  required int selectedIndex,
  required ValueChanged<int> onDestinationSelected,
  MediaQueryData mediaQuery = const MediaQueryData(size: Size(390, 844)),
}) {
  return MediaQuery(
    data: mediaQuery,
    child: MaterialApp(
      theme: theme,
      home: Scaffold(
        body: const SizedBox.expand(key: ValueKey<String>('test_body')),
        bottomNavigationBar: OrbituneBottomNavBar(
          key: const ValueKey<String>('orbitune_bottom_nav'),
          destinations: destinations,
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
        ),
      ),
    ),
  );
}

AnimatedContainer _tabContainer(WidgetTester tester, Key key) =>
    tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(AnimatedContainer),
      ),
    );

void main() {
  group('OrbituneBottomNavBar', () {
    testWidgets(
      'renders icon and primary stadium pill for active tab and text only for inactive tabs',
      (WidgetTester tester) async {
        final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
        final scheme = theme.colorScheme;
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHarness(
            theme: theme,
            destinations: _englishDestinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Icon), findsOneWidget);
        expect(find.byIcon(Icons.home_rounded), findsOneWidget);
        expect(find.byIcon(Icons.explore_rounded), findsNothing);
        expect(find.byIcon(Icons.search_rounded), findsNothing);
        expect(find.byIcon(Icons.library_music_rounded), findsNothing);

        final activeContainer = _tabContainer(
          tester,
          const ValueKey<String>('nav_tab_home'),
        );
        final activeDecoration = activeContainer.decoration! as ShapeDecoration;
        expect(activeDecoration.color, scheme.primary);
        expect(activeDecoration.shape, isA<StadiumBorder>());

        final activeIcon = tester.widget<Icon>(find.byIcon(Icons.home_rounded));
        expect(activeIcon.color, scheme.onPrimary);

        final activeLabel = tester.widget<Text>(find.text('Home'));
        expect(activeLabel.style?.color, scheme.onPrimary);

        for (final tab in _englishDestinations.skip(1)) {
          final inactiveContainer = _tabContainer(tester, tab.key!);
          final inactiveDecoration =
              inactiveContainer.decoration! as ShapeDecoration;
          expect(inactiveDecoration.color, Colors.transparent);

          final inactiveLabel = tester.widget<Text>(find.text(tab.label));
          expect(inactiveLabel.style?.color, scheme.onSurfaceVariant);
        }
      },
    );

    testWidgets(
      'stays pinned to navBarHeight inside Scaffold.bottomNavigationBar and absorbs bottom safe area',
      (WidgetTester tester) async {
        final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHarness(
            theme: theme,
            destinations: _englishDestinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        );
        await tester.pumpAndSettle();

        final expectedHeight = OrbituneDesignTokens.darkDefaults.navBarHeight;
        expect(
          tester.getSize(find.byType(OrbituneBottomNavBar)).height,
          expectedHeight,
        );
        expect(
          tester
              .getSize(find.byKey(const ValueKey<String>('test_body')))
              .height,
          844 - expectedHeight,
        );

        await tester.pumpWidget(
          _buildHarness(
            theme: theme,
            destinations: _englishDestinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            mediaQuery: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(bottom: 24),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSize(find.byType(OrbituneBottomNavBar)).height,
          expectedHeight + 24,
        );
      },
    );

    testWidgets(
      'invokes onDestinationSelected and moves active pill on tap and re-tap',
      (WidgetTester tester) async {
        final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
        final taps = <int>[];
        var selectedIndex = 0;

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return _buildHarness(
                theme: theme,
                destinations: _englishDestinations,
                selectedIndex: selectedIndex,
                onDestinationSelected: (int index) {
                  taps.add(index);
                  setState(() => selectedIndex = index);
                },
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final sequence = <(ValueKey<String>, IconData)>[
          (const ValueKey<String>('nav_tab_explore'), Icons.explore_rounded),
          (const ValueKey<String>('nav_tab_search'), Icons.search_rounded),
          (
            const ValueKey<String>('nav_tab_library'),
            Icons.library_music_rounded,
          ),
          (
            const ValueKey<String>('nav_tab_library'),
            Icons.library_music_rounded,
          ),
        ];

        for (final (key, expectedIcon) in sequence) {
          await tester.tap(find.byKey(key));
          await tester.pumpAndSettle();
          expect(find.byType(Icon), findsOneWidget);
          expect(find.byIcon(expectedIcon), findsOneWidget);
        }

        expect(taps, <int>[1, 2, 3, 3]);
      },
    );

    for (final (name, theme) in <(String, ThemeData)>[
      ('Light', AppTheme.light(useDynamicColor: false)),
      ('Obsidian Dark', AppTheme.dark(amoled: false, useDynamicColor: false)),
      ('AMOLED', AppTheme.dark(amoled: true, useDynamicColor: false)),
    ]) {
      testWidgets(
        'meets tap target, contrast, and deduplicated semantics guidelines on $name theme',
        (WidgetTester tester) async {
          final handle = tester.ensureSemantics();
          try {
            await tester.binding.setSurfaceSize(const Size(390, 844));
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpWidget(
              _buildHarness(
                theme: theme,
                destinations: _englishDestinations,
                selectedIndex: 1,
                onDestinationSelected: (_) {},
              ),
            );
            await tester.pumpAndSettle();

            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));

            for (var i = 0; i < _englishDestinations.length; i++) {
              final tab = _englishDestinations[i];
              final data = tester
                  .getSemantics(find.byKey(tab.key!))
                  .getSemanticsData();
              expect(data.label, tab.label);
              expect(data.flagsCollection.isButton, isTrue);
              expect(
                data.flagsCollection.isSelected,
                i == 1 ? Tristate.isTrue : Tristate.isFalse,
              );
            }
          } finally {
            handle.dispose();
          }
        },
      );
    }

    testWidgets(
      'renders Spanish labels on narrow 360dp viewport at 1.4x text scale without overflow',
      (WidgetTester tester) async {
        final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (var i = 0; i < _spanishDestinations.length; i++) {
          await tester.pumpWidget(
            _buildHarness(
              theme: theme,
              destinations: _spanishDestinations,
              selectedIndex: i,
              onDestinationSelected: (_) {},
              mediaQuery: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(1.4),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(Icon), findsOneWidget);
          expect(
            find.byIcon(_spanishDestinations[i].selectedIcon),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets('transitions immediately when reduced motion is enabled', (
      WidgetTester tester,
    ) async {
      final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
      final scheme = theme.colorScheme;
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const reducedMotion = MediaQueryData(
        size: Size(390, 844),
        disableAnimations: true,
      );

      await tester.pumpWidget(
        _buildHarness(
          theme: theme,
          destinations: _englishDestinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          mediaQuery: reducedMotion,
        ),
      );
      await tester.pump();

      await tester.pumpWidget(
        _buildHarness(
          theme: theme,
          destinations: _englishDestinations,
          selectedIndex: 2,
          onDestinationSelected: (_) {},
          mediaQuery: reducedMotion,
        ),
      );
      await tester.pump();

      final searchContainer = _tabContainer(
        tester,
        const ValueKey<String>('nav_tab_search'),
      );
      expect(searchContainer.duration, Duration.zero);
      expect(
        (searchContainer.decoration! as ShapeDecoration).color,
        scheme.primary,
      );
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsNothing);
    });
  });
}

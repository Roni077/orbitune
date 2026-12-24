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
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: 'Home',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_explore'),
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: 'Explore',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_search'),
        icon: Icons.search_outlined,
        selectedIcon: Icons.search_rounded,
        label: 'Search',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_library'),
        icon: Icons.library_music_outlined,
        selectedIcon: Icons.library_music_rounded,
        label: 'Library',
      ),
    ];

const List<OrbituneBottomNavDestination> _spanishDestinations =
    <OrbituneBottomNavDestination>[
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_home'),
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: 'Inicio',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_explore'),
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: 'Explorar',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_search'),
        icon: Icons.search_outlined,
        selectedIcon: Icons.search_rounded,
        label: 'Buscar',
      ),
      OrbituneBottomNavDestination(
        key: ValueKey<String>('nav_tab_library'),
        icon: Icons.library_music_outlined,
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

Finder _tabContainerFinder(Key key) => find.descendant(
  of: find.byKey(key),
  matching: find.byType(AnimatedContainer),
);

AnimatedContainer _tabContainer(WidgetTester tester, Key key) =>
    tester.widget<AnimatedContainer>(_tabContainerFinder(key));

AnimatedDefaultTextStyle _tabTextStyleWidget(WidgetTester tester, Key key) =>
    tester.widget<AnimatedDefaultTextStyle>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(AnimatedDefaultTextStyle),
      ),
    );

void main() {
  group('OrbituneBottomNavBar', () {
    testWidgets(
      'renders stacked icon pill above label for active and inactive tabs',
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

        expect(find.byType(Icon), findsNWidgets(4));
        expect(
          find.descendant(
            of: find.byType(OrbituneBottomNavBar),
            matching: find.byType(Text),
          ),
          findsNWidgets(4),
        );

        const activeKey = ValueKey<String>('nav_tab_home');
        final activeContainer = _tabContainer(tester, activeKey);
        final activeDecoration = activeContainer.decoration! as ShapeDecoration;
        expect(activeDecoration.color, scheme.primary);
        expect(activeDecoration.shape, isA<StadiumBorder>());
        expect(
          tester.getSize(_tabContainerFinder(activeKey)),
          const Size(56, 32),
        );

        final activeIconFinder = find.byIcon(Icons.home_rounded);
        final activeIcon = tester.widget<Icon>(activeIconFinder);
        expect(activeIcon.size, 24);
        expect(activeIcon.color, scheme.onPrimary);
        expect(find.byIcon(Icons.home_outlined), findsNothing);

        final activeLabelFinder = find.text('Home');
        final activeLabelStyle = DefaultTextStyle.of(
          tester.element(activeLabelFinder),
        ).style;
        expect(activeLabelStyle.color, scheme.primary);
        expect(activeLabelStyle.fontWeight, FontWeight.w600);
        expect(
          tester.getRect(activeLabelFinder).top,
          greaterThanOrEqualTo(tester.getRect(activeIconFinder).bottom),
        );

        for (final tab in _englishDestinations.skip(1)) {
          final inactiveContainer = _tabContainer(tester, tab.key!);
          final inactiveDecoration =
              inactiveContainer.decoration! as ShapeDecoration;
          expect(inactiveDecoration.color, Colors.transparent);
          expect(inactiveDecoration.shape, isA<StadiumBorder>());
          expect(
            tester.getSize(_tabContainerFinder(tab.key!)),
            const Size(32, 32),
          );

          expect(find.byIcon(tab.selectedIcon), findsNothing);
          final inactiveIconFinder = find.byIcon(tab.icon);
          final inactiveIcon = tester.widget<Icon>(inactiveIconFinder);
          expect(inactiveIcon.size, 24);
          expect(inactiveIcon.color, scheme.onSurfaceVariant);

          final inactiveLabelFinder = find.text(tab.label);
          expect(inactiveLabelFinder, findsOneWidget);
          final inactiveLabelStyle = DefaultTextStyle.of(
            tester.element(inactiveLabelFinder),
          ).style;
          expect(inactiveLabelStyle.color, scheme.onSurfaceVariant);
          expect(inactiveLabelStyle.fontWeight, FontWeight.w500);
          expect(
            tester.getRect(inactiveLabelFinder).top,
            greaterThanOrEqualTo(tester.getRect(inactiveIconFinder).bottom),
          );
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
        final scheme = theme.colorScheme;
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

        final sequence = <int>[1, 2, 3, 3];

        for (final expectedIndex in sequence) {
          final selected = _englishDestinations[expectedIndex];
          await tester.tap(find.byKey(selected.key!));
          await tester.pumpAndSettle();

          expect(find.byType(Icon), findsNWidgets(4));
          expect(
            find.descendant(
              of: find.byType(OrbituneBottomNavBar),
              matching: find.byType(Text),
            ),
            findsNWidgets(4),
          );

          final activeContainer = _tabContainer(tester, selected.key!);
          expect(
            (activeContainer.decoration! as ShapeDecoration).color,
            scheme.primary,
          );
          expect(
            tester.getSize(_tabContainerFinder(selected.key!)),
            const Size(56, 32),
          );
          final activeIcon = tester.widget<Icon>(
            find.byIcon(selected.selectedIcon),
          );
          expect(activeIcon.size, 24);
          expect(activeIcon.color, scheme.onPrimary);
          expect(find.byIcon(selected.icon), findsNothing);
          expect(find.text(selected.label), findsOneWidget);

          for (var i = 0; i < _englishDestinations.length; i++) {
            if (i == expectedIndex) {
              continue;
            }
            final other = _englishDestinations[i];
            final otherContainer = _tabContainer(tester, other.key!);
            expect(
              (otherContainer.decoration! as ShapeDecoration).color,
              Colors.transparent,
            );
            expect(
              tester.getSize(_tabContainerFinder(other.key!)),
              const Size(32, 32),
            );
            expect(tester.widget<Icon>(find.byIcon(other.icon)).size, 24);
            expect(find.byIcon(other.selectedIcon), findsNothing);
            expect(find.text(other.label), findsOneWidget);
          }
        }

        expect(taps, <int>[1, 2, 3, 3]);
      },
    );

    testWidgets(
      'spans edge-to-edge with symmetric outer insets, equal-width slots, and zero horizontal shift',
      (WidgetTester tester) async {
        final theme = AppTheme.dark(amoled: false, useDynamicColor: false);
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        List<Rect>? baselineRects;

        for (var i = 0; i < _englishDestinations.length; i++) {
          await tester.pumpWidget(
            _buildHarness(
              theme: theme,
              destinations: _englishDestinations,
              selectedIndex: i,
              onDestinationSelected: (_) {},
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          final barRect = tester.getRect(
            find.byKey(const ValueKey<String>('orbitune_bottom_nav')),
          );
          expect(barRect.left, 0.0);
          expect(barRect.right, 390.0);

          final tabRects = <Rect>[
            for (final tab in _englishDestinations)
              tester.getRect(find.byKey(tab.key!)),
          ];
          final leftInset = tabRects.first.left - barRect.left;
          final rightInset = barRect.right - tabRects.last.right;
          expect(
            (leftInset - OrbituneSpacing.sm).abs(),
            lessThanOrEqualTo(1.0),
          );
          expect(
            (rightInset - OrbituneSpacing.sm).abs(),
            lessThanOrEqualTo(1.0),
          );
          expect((leftInset - rightInset).abs(), lessThanOrEqualTo(1.0));

          final firstWidth = tabRects.first.width;
          for (var j = 0; j < tabRects.length; j++) {
            expect(
              (tabRects[j].width - firstWidth).abs(),
              lessThanOrEqualTo(1.0),
            );
            if (j < tabRects.length - 1) {
              expect(
                (tabRects[j + 1].left - tabRects[j].right).abs(),
                lessThanOrEqualTo(1.0),
              );
            }
          }

          baselineRects ??= tabRects;
          for (var j = 0; j < tabRects.length; j++) {
            expect(
              (tabRects[j].left - baselineRects[j].left).abs(),
              lessThanOrEqualTo(0.5),
            );
            expect(
              (tabRects[j].right - baselineRects[j].right).abs(),
              lessThanOrEqualTo(0.5),
            );
          }
        }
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
          expect(find.byType(Icon), findsNWidgets(4));
          expect(
            find.descendant(
              of: find.byType(OrbituneBottomNavBar),
              matching: find.byType(Text),
            ),
            findsNWidgets(4),
          );

          final selected = _spanishDestinations[i];
          final selectedIconFinder = find.byIcon(selected.selectedIcon);
          expect(tester.widget<Icon>(selectedIconFinder).size, 24);
          expect(find.byIcon(selected.icon), findsNothing);
          final selectedLabelFinder = find.text(selected.label);
          expect(selectedLabelFinder, findsOneWidget);
          expect(
            tester.getRect(selectedLabelFinder).top,
            greaterThanOrEqualTo(tester.getRect(selectedIconFinder).bottom),
          );

          for (var j = 0; j < _spanishDestinations.length; j++) {
            if (j == i) {
              continue;
            }
            final other = _spanishDestinations[j];
            final otherIconFinder = find.byIcon(other.icon);
            expect(tester.widget<Icon>(otherIconFinder).size, 24);
            expect(find.byIcon(other.selectedIcon), findsNothing);
            final otherLabelFinder = find.text(other.label);
            expect(otherLabelFinder, findsOneWidget);
            expect(
              tester.getRect(otherLabelFinder).top,
              greaterThanOrEqualTo(tester.getRect(otherIconFinder).bottom),
            );
          }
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

      const homeKey = ValueKey<String>('nav_tab_home');
      const searchKey = ValueKey<String>('nav_tab_search');

      final searchContainer = _tabContainer(tester, searchKey);
      expect(searchContainer.duration, Duration.zero);
      expect(
        (searchContainer.decoration! as ShapeDecoration).color,
        scheme.primary,
      );
      expect(
        tester.getSize(_tabContainerFinder(searchKey)),
        const Size(56, 32),
      );
      expect(_tabTextStyleWidget(tester, searchKey).duration, Duration.zero);
      final searchLabelStyle = DefaultTextStyle.of(
        tester.element(find.text('Search')),
      ).style;
      expect(searchLabelStyle.color, scheme.primary);
      expect(searchLabelStyle.fontWeight, FontWeight.w600);

      final homeContainer = _tabContainer(tester, homeKey);
      expect(homeContainer.duration, Duration.zero);
      expect(
        (homeContainer.decoration! as ShapeDecoration).color,
        Colors.transparent,
      );
      expect(tester.getSize(_tabContainerFinder(homeKey)), const Size(32, 32));
      expect(_tabTextStyleWidget(tester, homeKey).duration, Duration.zero);
      final homeLabelStyle = DefaultTextStyle.of(
        tester.element(find.text('Home')),
      ).style;
      expect(homeLabelStyle.color, scheme.onSurfaceVariant);
      expect(homeLabelStyle.fontWeight, FontWeight.w500);

      expect(
        find.descendant(
          of: find.byType(OrbituneBottomNavBar),
          matching: find.byType(AnimatedSize),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(OrbituneBottomNavBar),
          matching: find.byType(AnimatedOpacity),
        ),
        findsNothing,
      );

      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_outlined), findsNothing);
      expect(find.byIcon(Icons.home_rounded), findsNothing);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}

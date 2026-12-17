import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Maps a Home section identifier to its localized title.
String localizedHomeSectionTitle(AppLocalizations l10n, String sectionId) {
  return switch (sectionId) {
    'continueListening' => l10n.homeSectionContinueListening,
    'recentlyPlayed' => l10n.homeSectionRecentlyPlayed,
    'quickFavorites' => l10n.homeSectionQuickFavorites,
    'dailyDiscovery' => l10n.homeSectionDailyDiscovery,
    'recentlyAdded' => l10n.homeSectionRecentlyAdded,
    'trending' => l10n.homeSectionTrending,
    'popularSongs' => l10n.homeSectionPopularSongs,
    'popularAlbums' => l10n.homeSectionPopularAlbums,
    'popularArtists' => l10n.homeSectionPopularArtists,
    'newReleases' => l10n.homeSectionNewReleases,
    'recommendedPlaylists' => l10n.homeSectionRecommendedPlaylists,
    'suggestedMusic' => l10n.homeSectionSuggestedMusic,
    'chartsPreview' => l10n.homeSectionChartsPreview,
    'genresAndMoods' => l10n.homeSectionGenresAndMoods,
    _ => sectionId,
  };
}

/// Modal bottom sheet allowing users to show, hide, and reorder Home dashboard
/// sections (`FEAT-06-01`).
class HomeSectionCustomizerSheet extends ConsumerWidget {
  /// Creates a [HomeSectionCustomizerSheet].
  const HomeSectionCustomizerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final settings = ref.watch(settingsProvider);

    final order = _normalizedOrder(settings.homeSectionOrder);
    final hidden = settings.hiddenHomeSections.toSet();

    return SafeArea(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 540, maxWidth: 640),
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                4,
                tokens.pagePadding,
                8,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.homeCustomizeSections,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.homeCustomizeHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const ValueKey<String>('home_reset_sections_btn'),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      ref
                          .read(settingsProvider.notifier)
                          .updateSettings(
                            (AppSettings s) => s.copyWith(
                              homeSectionOrder:
                                  AppConstants.defaultHomeSectionOrder,
                              hiddenHomeSections: const <String>[],
                            ),
                          );
                    },
                    child: Text(l10n.homeResetSections),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ReorderableListView.builder(
                itemCount: order.length,
                onReorderItem: (int oldIndex, int newIndex) {
                  HapticFeedback.selectionClick();
                  final updated = List<String>.of(order);
                  final item = updated.removeAt(oldIndex);
                  updated.insert(newIndex, item);
                  ref
                      .read(settingsProvider.notifier)
                      .updateSettings(
                        (AppSettings s) =>
                            s.copyWith(homeSectionOrder: updated),
                      );
                },
                itemBuilder: (BuildContext context, int index) {
                  final id = order[index];
                  final visible = !hidden.contains(id);
                  return SwitchListTile(
                    key: ValueKey<String>('home_customizer_row_$id'),
                    secondary: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_handle_rounded),
                    ),
                    title: Text(localizedHomeSectionTitle(l10n, id)),
                    value: visible,
                    onChanged: (bool nextVisible) {
                      HapticFeedback.lightImpact();
                      final nextHidden = Set<String>.of(hidden);
                      if (nextVisible) {
                        nextHidden.remove(id);
                      } else {
                        nextHidden.add(id);
                      }
                      ref
                          .read(settingsProvider.notifier)
                          .updateSettings(
                            (AppSettings s) => s.copyWith(
                              hiddenHomeSections: nextHidden.toList(
                                growable: false,
                              ),
                            ),
                          );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _normalizedOrder(List<String> saved) {
    final result = <String>[];
    for (final id in saved) {
      if (AppConstants.defaultHomeSectionOrder.contains(id) &&
          !result.contains(id)) {
        result.add(id);
      }
    }
    for (final id in AppConstants.defaultHomeSectionOrder) {
      if (!result.contains(id)) {
        result.add(id);
      }
    }
    return result;
  }
}

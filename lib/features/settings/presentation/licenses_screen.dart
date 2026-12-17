import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Aggregated package license entry displayed in [LicensesScreen].
@immutable
final class PackageLicenseGroup {
  /// Creates a [PackageLicenseGroup].
  const PackageLicenseGroup({
    required this.packageName,
    required this.paragraphs,
  });

  /// Name of the open-source package or bundled font family.
  final String packageName;

  /// Combined license notice paragraphs.
  final List<String> paragraphs;
}

/// #23 Searchable Open-Source Licenses screen including Orbitune GPL-3.0,
/// bundled SIL OFL 1.1 fonts, and `LicenseRegistry` entries.
class LicensesScreen extends StatefulWidget {
  /// Creates a [LicensesScreen].
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<PackageLicenseGroup>> _licensesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _licensesFuture = _loadLicenses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<PackageLicenseGroup>> _loadLicenses() async {
    final grouped = <String, List<String>>{
      'orbitune (Application)': <String>[
        'Licensed under the GNU General Public License v3.0 (GPL-3.0).',
      ],
      'Space Grotesk Font (SIL OFL 1.1)': <String>[
        'Offline variable display font bundled under assets/fonts/OFL-SpaceGrotesk.txt.',
      ],
      'Inter Font (SIL OFL 1.1)': <String>[
        'Offline variable UI font bundled under assets/fonts/OFL-Inter.txt.',
      ],
    };

    await for (final LicenseEntry entry in LicenseRegistry.licenses) {
      final text = entry.paragraphs.map((p) => p.text).join('\n\n');
      for (final String pkg in entry.packages) {
        grouped.putIfAbsent(pkg, () => <String>[]).add(text);
      }
    }

    final names = grouped.keys.toList()..sort();
    return names
        .map(
          (String name) => PackageLicenseGroup(
            packageName: name,
            paragraphs: grouped[name]!,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return Scaffold(
      key: const ValueKey<String>('licenses_screen'),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar.large(title: Text(l10n.licensesTitle)),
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
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Card(
                        color: scheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.cardRadius,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.licensesHeaderNotice,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey<String>('licenses_search_field'),
                        controller: _searchController,
                        onChanged: (String value) =>
                            setState(() => _query = value.trim().toLowerCase()),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          hintText: l10n.licensesSearchHint,
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          FutureBuilder<List<PackageLicenseGroup>>(
            future: _licensesFuture,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<List<PackageLicenseGroup>> snapshot,
                ) {
                  if (!snapshot.hasData) {
                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) => Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: OrbituneBreakpoints.maxContentWidth,
                            ),
                            child: const OrbituneShimmerTile(),
                          ),
                        ),
                        childCount: 6,
                      ),
                    );
                  }

                  final items = snapshot.data!.where((
                    PackageLicenseGroup group,
                  ) {
                    if (_query.isEmpty) {
                      return true;
                    }
                    return group.packageName.toLowerCase().contains(_query) ||
                        group.paragraphs.any(
                          (String p) => p.toLowerCase().contains(_query),
                        );
                  }).toList();

                  if (items.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: OrbituneEmptyState(
                        title: l10n.licensesTitle,
                        subtitle: l10n.licensesEmpty,
                        fallbackIcon: Icons.description_outlined,
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      tokens.pagePadding,
                      0,
                      tokens.pagePadding,
                      32,
                    ),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (BuildContext context, int index) {
                        final group = items[index];
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: OrbituneBreakpoints.maxContentWidth,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Card(
                                color: scheme.surfaceContainer,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.cardRadius,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ExpansionTile(
                                  title: Text(
                                    group.packageName,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  subtitle: Text(
                                    '${group.paragraphs.length} license notice(s)',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        16,
                                      ),
                                      child: SelectableText(
                                        group.paragraphs.join('\n\n---\n\n'),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
          ),
        ],
      ),
    );
  }
}

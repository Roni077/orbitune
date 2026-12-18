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
      appBar: AppBar(title: Text(l10n.licensesTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: OrbituneBreakpoints.maxContentWidth,
          ),
          child: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  OrbituneSpacing.sm,
                  tokens.pagePadding,
                  OrbituneSpacing.sm,
                ),
                child: TextField(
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
              ),
              Expanded(
                child: FutureBuilder<List<PackageLicenseGroup>>(
                  future: _licensesFuture,
                  builder:
                      (
                        BuildContext context,
                        AsyncSnapshot<List<PackageLicenseGroup>> snapshot,
                      ) {
                        if (!snapshot.hasData) {
                          return ListView.builder(
                            itemCount: 6,
                            itemBuilder: (_, _) => const OrbituneShimmerTile(),
                          );
                        }

                        final items = snapshot.data!.where((
                          PackageLicenseGroup group,
                        ) {
                          if (_query.isEmpty) return true;
                          return group.packageName.toLowerCase().contains(
                                _query,
                              ) ||
                              group.paragraphs.any(
                                (String p) => p.toLowerCase().contains(_query),
                              );
                        }).toList();

                        if (items.isEmpty) {
                          return OrbituneEmptyState(
                            title: l10n.licensesTitle,
                            subtitle: l10n.licensesEmpty,
                            fallbackIcon: Icons.description_outlined,
                          );
                        }

                        return ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            tokens.pagePadding,
                            OrbituneSpacing.xs,
                            tokens.pagePadding,
                            OrbituneSpacing.xl,
                          ),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: scheme.outlineVariant.withValues(alpha: 0.3),
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final group = items[index];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: OrbituneSpacing.sm,
                                vertical: OrbituneSpacing.xs,
                              ),
                              title: Text(
                                group.packageName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                              subtitle: Text(
                                '${group.paragraphs.length} license notice(s)',
                                style: theme.textTheme.bodySmall,
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                              ),
                              onTap: () => _showLicenseDialog(context, group),
                            );
                          },
                        );
                      },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLicenseDialog(
    BuildContext context,
    PackageLicenseGroup group,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(group.packageName),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              group.paragraphs.join('\n\n---\n\n'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.dialogConfirm),
          ),
        ],
      ),
    );
  }
}

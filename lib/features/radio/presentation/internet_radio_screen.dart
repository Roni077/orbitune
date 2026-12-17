import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/radio/domain/radio_models.dart';
import 'package:orbitune/features/radio/presentation/radio_providers.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Optional callback picking raw M3U/PLS playlist text in widget tests.
typedef RadioPlaylistImporterCallback = Future<String?> Function();

/// Screen `#20` — Internet Radio (`FEAT-14-01` .. `FEAT-14-12`) supporting
/// custom HTTP/HTTPS/HLS/M3U8/MP3/AAC/OGG/FLAC/WAV stations, M3U/PLS import &
/// export, categories, search, favorites, open directory discovery, and
/// background ICY playback.
class InternetRadioScreen extends ConsumerWidget {
  /// Creates an [InternetRadioScreen].
  const InternetRadioScreen({this.onPickPlaylistFile, super.key});

  /// Optional `.m3u` / `.pls` file picker override for widget tests.
  final RadioPlaylistImporterCallback? onPickPlaylistFile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final radioAsync = ref.watch(radioLibraryProvider);
    final snapshot = ref.watch(playerNotifierProvider);
    final notifier = ref.read(radioLibraryProvider.notifier);
    final tokens = OrbituneDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;

    final activeTrack = snapshot.currentTrack;
    final isPlayingRadio =
        activeTrack != null && activeTrack.sourceType == TrackSourceType.radio;

    return Scaffold(
      key: const ValueKey<String>('internet_radio_screen'),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey<String>('radio_add_station_fab'),
        onPressed: () => _showStationEditorDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.radioAddStation),
      ),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar.large(
            title: Text(l10n.radioTitle),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('radio_directory_btn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.radioBrowseDirectory,
                onPressed: () => _showOpenDirectorySheet(context, ref),
                icon: const Icon(Icons.public_rounded),
              ),
              IconButton(
                key: const ValueKey<String>('radio_import_btn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.radioImportPlaylist,
                onPressed: () => _showImportSheet(context, ref),
                icon: const Icon(Icons.playlist_add_rounded),
              ),
              if (radioAsync.asData?.value.stations.isNotEmpty ?? false)
                IconButton(
                  key: const ValueKey<String>('radio_export_btn'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: l10n.radioExportM3u,
                  onPressed: () {
                    final stations = radioAsync.asData!.value.stations;
                    final m3u = ref
                        .read(radioRepositoryProvider)
                        .exportStationsAsM3u(stations);
                    SharePlus.instance.share(ShareParams(text: m3u));
                  },
                  icon: const Icon(Icons.share_rounded),
                ),
            ],
          ),
          if (isPlayingRadio)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  8,
                  tokens.pagePadding,
                  4,
                ),
                child: Card(
                  color: scheme.primaryContainer,
                  child: ListTile(
                    leading: Icon(
                      Icons.sensors_rounded,
                      color: tokens.playAccent,
                    ),
                    title: Text(
                      activeTrack.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    subtitle: Text(
                      snapshot.liveStreamTitle ?? l10n.radioLiveNowLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    trailing: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: snapshot.playing
                          ? l10n.playerPause
                          : l10n.playerPlay,
                      onPressed: () => ref
                          .read(playerNotifierProvider.notifier)
                          .togglePlayPause(),
                      icon: Icon(
                        snapshot.playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                8,
                tokens.pagePadding,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    key: const ValueKey<String>('radio_search_field'),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: l10n.radioSearchHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onChanged: notifier.setSearchQuery,
                  ),
                  const SizedBox(height: 10),
                  if (radioAsync.hasValue)
                    SizedBox(
                      height: 44,
                      child: _RadioCategoryBar(
                        state: radioAsync.asData!.value,
                        onFilterChanged: notifier.setFilter,
                      ),
                    ),
                ],
              ),
            ),
          ),
          radioAsync.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.all(tokens.pagePadding),
              sliver: SliverList.builder(
                itemCount: 6,
                itemBuilder: (BuildContext context, int index) =>
                    const OrbituneShimmerTile(),
              ),
            ),
            error: (Object error, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: OrbituneErrorState(
                failure: error is AppFailure
                    ? error
                    : UnexpectedFailure(error.toString(), cause: error),
                actionLabel: l10n.errorRetry,
                onRetry: notifier.refresh,
              ),
            ),
            data: (RadioLibraryState state) {
              if (state.stations.isEmpty) {
                final hasFilter =
                    state.favoritesOnly ||
                    state.selectedCategory != null ||
                    state.query.trim().isNotEmpty;
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: OrbituneEmptyState(
                    title: hasFilter
                        ? l10n.radioNoMatchesTitle
                        : l10n.radioEmptyTitle,
                    subtitle: hasFilter
                        ? l10n.radioNoMatchesSubtitle
                        : l10n.radioEmptySubtitle,
                    actionLabel: hasFilter
                        ? l10n.radioClearFilters
                        : l10n.radioAddStation,
                    onAction: hasFilter
                        ? () {
                            notifier.setFilter(
                              category: null,
                              favoritesOnly: false,
                            );
                            notifier.setSearchQuery('');
                          }
                        : () => _showStationEditorDialog(context, ref),
                  ),
                );
              }

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  4,
                  tokens.pagePadding,
                  96,
                ),
                sliver: SliverLayoutBuilder(
                  builder: (BuildContext context, constraints) {
                    final crossAxisWidth = constraints.crossAxisExtent;
                    if (crossAxisWidth >= OrbituneBreakpoints.medium) {
                      return SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 340,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 112,
                            ),
                        itemCount: state.stations.length,
                        itemBuilder: (BuildContext context, int index) {
                          final station = state.stations[index];
                          return _RadioStationCard(
                            station: station,
                            isPlaying:
                                isPlayingRadio &&
                                activeTrack.id == 'radio_${station.id}',
                            onPlay: () => _playStation(context, ref, station),
                            onToggleFavorite: () =>
                                notifier.toggleFavorite(station.id),
                            onEdit: () => _showStationEditorDialog(
                              context,
                              ref,
                              existing: station,
                            ),
                            onDelete: () =>
                                _confirmDelete(context, ref, station),
                          );
                        },
                      );
                    }

                    return SliverList.separated(
                      itemCount: state.stations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final station = state.stations[index];
                        return _RadioStationCard(
                          station: station,
                          isPlaying:
                              isPlayingRadio &&
                              activeTrack.id == 'radio_${station.id}',
                          onPlay: () => _playStation(context, ref, station),
                          onToggleFavorite: () =>
                              notifier.toggleFavorite(station.id),
                          onEdit: () => _showStationEditorDialog(
                            context,
                            ref,
                            existing: station,
                          ),
                          onDelete: () => _confirmDelete(context, ref, station),
                        );
                      },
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

  Future<void> _playStation(
    BuildContext context,
    WidgetRef ref,
    RadioStation station,
  ) async {
    HapticFeedback.lightImpact();
    final res = await ref
        .read(radioLibraryProvider.notifier)
        .playStation(station);
    if (!context.mounted) return;
    if (res case FailureResult<void>(:final failure)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _showStationEditorDialog(
    BuildContext context,
    WidgetRef ref, {
    RadioStation? existing,
  }) async {
    final result = await showDialog<_RadioFormData>(
      context: context,
      builder: (BuildContext ctx) => _RadioStationDialog(existing: existing),
    );
    if (result == null) return;

    final notifier = ref.read(radioLibraryProvider.notifier);
    final res = existing == null
        ? await notifier.addStation(
            name: result.name,
            streamUrl: result.streamUrl,
            category: result.category,
            country: result.country,
            artworkUrl: result.artworkUrl,
          )
        : await notifier.updateStation(
            existing.copyWith(
              name: result.name,
              streamUrl: result.streamUrl,
              category: result.category,
              country: result.country,
              artworkUrl: result.artworkUrl,
            ),
          );

    if (!context.mounted) return;
    if (res case FailureResult<RadioStation>(:final failure)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RadioStation station,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.radioDeleteConfirmTitle),
        content: Text(l10n.radioDeleteConfirmBody(station.name)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(radioLibraryProvider.notifier).deleteStation(station.id);
    }
  }

  Future<void> _showImportSheet(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) =>
          _ImportPlaylistSheet(onPickPlaylistFile: onPickPlaylistFile),
    );
  }

  Future<void> _showOpenDirectorySheet(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) => const _OpenRadioDirectorySheet(),
    );
  }
}

class _RadioCategoryBar extends StatelessWidget {
  const _RadioCategoryBar({required this.state, required this.onFilterChanged});

  final RadioLibraryState state;
  final Future<void> Function({String? category, bool? favoritesOnly})
  onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListView(
      scrollDirection: Axis.horizontal,
      children: <Widget>[
        ChoiceChip(
          key: const ValueKey<String>('radio_filter_all'),
          label: Text(l10n.radioCategoryAll),
          selected: !state.favoritesOnly && state.selectedCategory == null,
          onSelected: (_) =>
              onFilterChanged(category: null, favoritesOnly: false),
        ),
        const SizedBox(width: 8),
        ChoiceChip(
          key: const ValueKey<String>('radio_filter_favorites'),
          label: Text(l10n.radioCategoryFavorites),
          selected: state.favoritesOnly,
          onSelected: (bool sel) => onFilterChanged(
            category: state.selectedCategory,
            favoritesOnly: sel,
          ),
        ),
        for (final category in state.categories) ...<Widget>[
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(category),
            selected: state.selectedCategory == category,
            onSelected: (bool sel) => onFilterChanged(
              category: sel ? category : null,
              favoritesOnly: state.favoritesOnly,
            ),
          ),
        ],
      ],
    );
  }
}

class _RadioStationCard extends StatelessWidget {
  const _RadioStationCard({
    required this.station,
    required this.isPlaying,
    required this.onPlay,
    required this.onToggleFavorite,
    required this.onEdit,
    required this.onDelete,
  });

  final RadioStation station;
  final bool isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onToggleFavorite;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    final subtitleParts = <String>[
      if (station.category != null && station.category!.isNotEmpty)
        station.category!,
      if (station.country != null && station.country!.isNotEmpty)
        station.country!,
      if (station.codec != null && station.codec!.isNotEmpty)
        station.codec!.toUpperCase(),
      if (station.bitrateKbps != null && station.bitrateKbps! > 0)
        '${station.bitrateKbps} kbps',
    ];

    return Card(
      key: ValueKey<String>('radio_station_${station.id}'),
      color: isPlaying ? scheme.primaryContainer.withValues(alpha: 0.45) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              ArtworkImage(
                artworkUrl: station.artworkUrl,
                size: 52,
                borderRadius: 12,
                fallbackIcon: Icons.radio_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      station.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isPlaying ? scheme.primary : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.isEmpty
                          ? station.streamUrl
                          : subtitleParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>('radio_fav_${station.id}'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.playerFavorite,
                color: station.isFavorite
                    ? Colors.redAccent
                    : scheme.onSurfaceVariant,
                onPressed: onToggleFavorite,
                icon: Icon(
                  station.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
              ),
              PopupMenuButton<String>(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onSelected: (String value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (BuildContext ctx) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(l10n.actionEdit),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(l10n.actionDelete),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _RadioFormData {
  const _RadioFormData({
    required this.name,
    required this.streamUrl,
    this.category,
    this.country,
    this.artworkUrl,
  });

  final String name;
  final String streamUrl;
  final String? category;
  final String? country;
  final String? artworkUrl;
}

class _RadioStationDialog extends StatefulWidget {
  const _RadioStationDialog({this.existing});

  final RadioStation? existing;

  @override
  State<_RadioStationDialog> createState() => _RadioStationDialogState();
}

class _RadioStationDialogState extends State<_RadioStationDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;
  late final TextEditingController _categoryController;
  late final TextEditingController _countryController;
  late final TextEditingController _artController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _urlController = TextEditingController(text: e?.streamUrl ?? '');
    _categoryController = TextEditingController(text: e?.category ?? '');
    _countryController = TextEditingController(text: e?.country ?? '');
    _artController = TextEditingController(text: e?.artworkUrl ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _categoryController.dispose();
    _countryController.dispose();
    _artController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.existing == null ? l10n.radioAddStation : l10n.radioEditStation,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('radio_dialog_name'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.radioStationNameHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('radio_dialog_url'),
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.radioStationUrlHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('radio_dialog_category'),
              controller: _categoryController,
              decoration: InputDecoration(
                labelText: l10n.radioStationCategoryHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _countryController,
              decoration: InputDecoration(
                labelText: l10n.radioStationCountryHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _artController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.radioStationArtworkHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('radio_dialog_save'),
          onPressed: () => Navigator.of(context).pop(
            _RadioFormData(
              name: _nameController.text,
              streamUrl: _urlController.text,
              category: _categoryController.text,
              country: _countryController.text,
              artworkUrl: _artController.text,
            ),
          ),
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}

class _ImportPlaylistSheet extends ConsumerStatefulWidget {
  const _ImportPlaylistSheet({this.onPickPlaylistFile});

  final RadioPlaylistImporterCallback? onPickPlaylistFile;

  @override
  ConsumerState<_ImportPlaylistSheet> createState() =>
      _ImportPlaylistSheetState();
}

class _ImportPlaylistSheetState extends ConsumerState<_ImportPlaylistSheet> {
  final TextEditingController _urlController = TextEditingController();
  bool _busy = false;
  String? _errorText;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _importFromFile() async {
    setState(() {
      _busy = true;
      _errorText = null;
    });
    String? raw;
    if (widget.onPickPlaylistFile != null) {
      raw = await widget.onPickPlaylistFile!();
    } else {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['m3u', 'm3u8', 'pls'],
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        raw = utf8.decode(bytes, allowMalformed: true);
      }
    }
    if (!mounted) return;
    if (raw == null || raw.trim().isEmpty) {
      setState(() => _busy = false);
      return;
    }
    final res = await ref
        .read(radioLibraryProvider.notifier)
        .importPlaylistText(raw);
    if (!mounted) return;
    _handleImportResult(res);
  }

  Future<void> _importFromUrl() async {
    final uri = Uri.tryParse(_urlController.text.trim());
    if (uri == null) {
      setState(
        () => _errorText = AppLocalizations.of(context)!.radioInvalidUrlError,
      );
      return;
    }
    setState(() {
      _busy = true;
      _errorText = null;
    });
    final res = await ref
        .read(radioLibraryProvider.notifier)
        .importPlaylistFromUrl(uri);
    if (!mounted) return;
    _handleImportResult(res);
  }

  void _handleImportResult(Result<List<RadioStation>> res) {
    final l10n = AppLocalizations.of(context)!;
    switch (res) {
      case Success<List<RadioStation>>(:final value):
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.radioImportedCount(value.length))),
        );
      case FailureResult<List<RadioStation>>(:final failure):
        setState(() {
          _busy = false;
          _errorText = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.radioImportPlaylist,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const ValueKey<String>('radio_import_file_btn'),
                onPressed: _busy ? null : _importFromFile,
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(l10n.radioImportFromFile),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey<String>('radio_import_url_field'),
                controller: _urlController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: l10n.radioImportUrlHint,
                  border: const OutlineInputBorder(),
                  errorText: _errorText,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const ValueKey<String>('radio_import_url_submit'),
                onPressed: _busy ? null : _importFromUrl,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.radioImportFromUrlAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenRadioDirectorySheet extends ConsumerStatefulWidget {
  const _OpenRadioDirectorySheet();

  @override
  ConsumerState<_OpenRadioDirectorySheet> createState() =>
      _OpenRadioDirectorySheetState();
}

class _OpenRadioDirectorySheetState
    extends ConsumerState<_OpenRadioDirectorySheet> {
  final TextEditingController _searchController = TextEditingController();
  bool _loading = false;
  String? _error;
  List<RadioStation> _results = const <RadioStation>[];

  @override
  void initState() {
    super.initState();
    _runSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ref
        .read(radioRepositoryProvider)
        .searchOpenDirectory(query: _searchController.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      switch (res) {
        case Success<List<RadioStation>>(:final value):
          _results = value;
        case FailureResult<List<RadioStation>>(:final failure):
          _error = failure.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.radioBrowseDirectory,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: l10n.radioDirectorySearchHint,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _runSearch(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: _loading ? null : _runSearch,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? ListView.builder(
                        itemCount: 5,
                        itemBuilder: (BuildContext ctx, int idx) =>
                            const OrbituneShimmerTile(),
                      )
                    : _error != null
                    ? OrbituneErrorState(
                        failure: UnexpectedFailure(_error!),
                        actionLabel: l10n.errorRetry,
                        onRetry: _runSearch,
                      )
                    : _results.isEmpty
                    ? OrbituneEmptyState(
                        title: l10n.radioNoMatchesTitle,
                        subtitle: l10n.radioNoMatchesSubtitle,
                      )
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (BuildContext ctx, int index) {
                          final station = _results[index];
                          return ListTile(
                            leading: ArtworkImage(
                              artworkUrl: station.artworkUrl,
                              size: 44,
                              borderRadius: 10,
                              fallbackIcon: Icons.radio_rounded,
                            ),
                            title: Text(
                              station.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              <String>[
                                if (station.category != null) station.category!,
                                if (station.country != null) station.country!,
                                if (station.bitrateKbps != null &&
                                    station.bitrateKbps! > 0)
                                  '${station.bitrateKbps} kbps',
                              ].join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              tooltip: l10n.radioSaveStationAction,
                              onPressed: () async {
                                await ref
                                    .read(radioLibraryProvider.notifier)
                                    .addStation(
                                      name: station.name,
                                      streamUrl: station.streamUrl,
                                      category: station.category,
                                      artworkUrl: station.artworkUrl,
                                      country: station.country,
                                      codec: station.codec,
                                      bitrateKbps: station.bitrateKbps,
                                      isCustom: false,
                                    );
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.radioStationSavedFeedback(
                                        station.name,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                              ),
                            ),
                            onTap: () => ref
                                .read(radioLibraryProvider.notifier)
                                .playStation(station),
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
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Opens a Material 3 bottom sheet allowing the user to add [tracks] to an
/// existing playlist or create a new playlist on the spot.
Future<void> showAddToPlaylistSheet(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
) async {
  if (tracks.isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddToPlaylistSheet(tracks: tracks),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({required this.tracks});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);
    final asyncPlaylists = ref.watch(playlistsProvider);

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (BuildContext sheetContext, ScrollController controller) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.playlistAddToTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const ValueKey<String>('add_to_playlist_new_btn'),
                      onPressed: () => _createAndAdd(sheetContext, ref, l10n),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.playlistCreateAction),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Expanded(
                child: asyncPlaylists.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (Object err, _) => Center(child: Text(err.toString())),
                  data: (Result<List<PlaylistSummary>> res) {
                    final all = res.valueOrNull ?? const <PlaylistSummary>[];
                    final editable = all
                        .where((PlaylistSummary p) => !p.isSmart)
                        .toList(growable: false);
                    if (editable.isEmpty) {
                      return OrbituneEmptyState(
                        title: l10n.playlistNoneEditableTitle,
                        subtitle: l10n.playlistNoneEditableSubtitle,
                        actionLabel: l10n.playlistCreateAction,
                        onAction: () => _createAndAdd(sheetContext, ref, l10n),
                      );
                    }
                    return ListView.builder(
                      controller: controller,
                      itemCount: editable.length,
                      itemBuilder: (BuildContext context, int index) {
                        final playlist = editable[index];
                        return ListTile(
                          key: ValueKey<String>(
                            'add_to_playlist_item_${playlist.id}',
                          ),
                          leading: ArtworkImage(
                            artworkUrl: playlist.artworkPath,
                            size: 48,
                            borderRadius: 10,
                          ),
                          title: Text(
                            playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            l10n.detailsTracksCount(playlist.trackCount),
                          ),
                          onTap: () async {
                            HapticFeedback.lightImpact();
                            final messenger = ScaffoldMessenger.of(context);
                            Navigator.of(sheetContext).pop();
                            final res = await ref
                                .read(playlistRepositoryProvider)
                                .addTracksToPlaylist(
                                  playlistId: playlist.id,
                                  tracks: tracks,
                                );
                            ref.invalidate(playlistsProvider);
                            ref.invalidate(
                              playlistDetailsProvider(playlist.id),
                            );
                            final msg = res.fold(
                              onSuccess: (_) => l10n.playlistAddedTrackFeedback(
                                playlist.name,
                              ),
                              onFailure: (AppFailure f) => f.message,
                            );
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(content: Text(msg)));
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _createAndAdd(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final created = await showDialog<String>(
      context: context,
      builder: (_) => _NewPlaylistNameDialog(l10n: l10n),
    );
    if (created == null || created.isEmpty || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final res = await ref
        .read(playlistRepositoryProvider)
        .createPlaylist(name: created, initialTracks: tracks);
    ref.invalidate(playlistsProvider);
    final msg = res.fold(
      onSuccess: (PlaylistSummary pl) =>
          l10n.playlistAddedTrackFeedback(pl.name),
      onFailure: (AppFailure f) => f.message,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _NewPlaylistNameDialog extends StatefulWidget {
  const _NewPlaylistNameDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_NewPlaylistNameDialog> createState() => _NewPlaylistNameDialogState();
}

class _NewPlaylistNameDialogState extends State<_NewPlaylistNameDialog> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.playlistCreateTitle),
      content: TextField(
        key: const ValueKey<String>('new_playlist_name_field'),
        controller: _nameController,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.queuePlaylistNameHint),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('new_playlist_confirm_btn'),
          onPressed: () =>
              Navigator.of(context).pop(_nameController.text.trim()),
          child: Text(l10n.dialogConfirm),
        ),
      ],
    );
  }
}

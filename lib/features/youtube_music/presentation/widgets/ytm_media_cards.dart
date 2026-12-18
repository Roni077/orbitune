import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_animated_card.dart';
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/presentation/widgets/add_to_playlist_sheet.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Shared navigation and playback helpers for [YtmDiscoveryItem] cards/tiles.
abstract final class YtmItemActions {
  /// Navigates to the detail page or plays a song/video when tapped.
  ///
  /// When [contextItems] is supplied for a playable item, all playable entries
  /// in [contextItems] are queued starting from [item] so Skip Next/Previous
  /// work seamlessly.
  static Future<void> openItem(
    BuildContext context,
    WidgetRef ref,
    YtmDiscoveryItem item, {
    List<YtmDiscoveryItem>? contextItems,
  }) async {
    switch (item.kind) {
      case YtmItemKind.song:
      case YtmItemKind.video:
        if (contextItems != null) {
          final playable = contextItems
              .where((YtmDiscoveryItem e) => e.isPlayable)
              .toList(growable: false);
          final idx = playable.indexWhere(
            (YtmDiscoveryItem e) => e.id == item.id,
          );
          if (playable.length > 1 && idx >= 0) {
            await playQueueWithFeedback(
              context,
              ref,
              playable.map((YtmDiscoveryItem e) => e.toTrack()).toList(),
              initialIndex: idx,
            );
            return;
          }
        }
        await playTrackWithFeedback(context, ref, item.toTrack());
      case YtmItemKind.artist:
        await context.push(AppRoutes.artistDetails(item.id));
      case YtmItemKind.album:
        await context.push(AppRoutes.albumDetails(item.id));
      case YtmItemKind.playlist:
        await context.push(AppRoutes.playlistDetails(item.id));
    }
  }

  /// Opens the detail page for any [YtmDiscoveryItem] (including Song `#7`).
  static Future<void> openDetails(BuildContext context, YtmDiscoveryItem item) {
    return switch (item.kind) {
      YtmItemKind.song ||
      YtmItemKind.video => context.push(AppRoutes.songDetails(item.id)),
      YtmItemKind.artist => context.push(AppRoutes.artistDetails(item.id)),
      YtmItemKind.album => context.push(AppRoutes.albumDetails(item.id)),
      YtmItemKind.playlist => context.push(AppRoutes.playlistDetails(item.id)),
    };
  }

  /// Plays [track] and surfaces any typed [AppFailure] via a friendly SnackBar.
  static Future<void> playTrackWithFeedback(
    BuildContext context,
    WidgetRef ref,
    Track track,
  ) async {
    final res = await ref
        .read(playerNotifierProvider.notifier)
        .playTrack(track);
    if (!context.mounted) return;
    if (res case FailureResult<void>(:final failure)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  /// Plays [tracks] starting at [initialIndex] with failure feedback.
  static Future<void> playQueueWithFeedback(
    BuildContext context,
    WidgetRef ref,
    List<Track> tracks, {
    int initialIndex = 0,
  }) async {
    if (tracks.isEmpty) return;
    final res = await ref
        .read(playerNotifierProvider.notifier)
        .playQueue(tracks, initialIndex: initialIndex);
    if (!context.mounted) return;
    if (res case FailureResult<void>(:final failure)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  /// Shows a bottom sheet of actions for a [Track] (including the streaming-only
  /// download block notice for YouTube Music tracks).
  static Future<void> showTrackContextSheet(
    BuildContext context,
    WidgetRef ref,
    Track track,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isYouTube = track.sourceType == TrackSourceType.youtubeMusic;

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.sheetRadius),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  leading: ArtworkImage(
                    artworkUrl: track.artworkUrl,
                    localPath: track.localPath,
                    size: 48,
                    borderRadius: tokens.artworkRadius,
                  ),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.play_arrow_rounded),
                  title: Text(l10n.playerPlay),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    playTrackWithFeedback(context, ref, track);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_play_rounded),
                  title: Text(l10n.queuePlayNextAction),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final res = await ref
                        .read(playerNotifierProvider.notifier)
                        .playNext(track);
                    if (!context.mounted) return;
                    final msg = res.fold(
                      onSuccess: (_) => l10n.detailsPlayingNext(track.title),
                      onFailure: (AppFailure f) => f.message,
                    );
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(msg)));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_to_queue_rounded),
                  title: Text(l10n.detailsQueueAll),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final res = await ref
                        .read(playerNotifierProvider.notifier)
                        .addToQueue(track);
                    if (!context.mounted) return;
                    final msg = res.fold(
                      onSuccess: (_) => l10n.detailsAddedToQueue(track.title),
                      onFailure: (AppFailure f) => f.message,
                    );
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(msg)));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: Text(l10n.playlistAddToTitle),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showAddToPlaylistSheet(context, ref, <Track>[track]);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.favorite_border_rounded),
                  title: Text(l10n.playerFavorite),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await ref
                        .read(playerNotifierProvider.notifier)
                        .toggleFavorite(track);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(l10n.playerSongDetailsAction),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.songDetails(track.id));
                  },
                ),
                if (track.artistId != null && track.artistId!.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(l10n.detailsOpenArtist),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(AppRoutes.artistDetails(track.artistId!));
                    },
                  ),
                if (track.albumId != null && track.albumId!.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.album_outlined),
                    title: Text(l10n.detailsOpenAlbum),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(AppRoutes.albumDetails(track.albumId!));
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: Text(l10n.detailsShare),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    final link = isYouTube
                        ? 'https://music.youtube.com/watch?v=${track.id}'
                        : '${track.title} — ${track.artist}';
                    SharePlus.instance.share(ShareParams(text: link));
                  },
                ),
                if (track.canDownload)
                  ListTile(
                    key: const ValueKey<String>(
                      'sheet_download_authorized_btn',
                    ),
                    leading: const Icon(Icons.download_rounded),
                    title: Text(l10n.downloadsDownloadTrackAction),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.of(sheetContext).pop();
                      final res = await ref
                          .read(downloadManagerProvider)
                          .enqueueTrack(track);
                      final msg = res.fold(
                        onSuccess: (DownloadTaskRecord r) =>
                            l10n.downloadsQueuedFeedback(r.title),
                        onFailure: (AppFailure f) => f.message,
                      );
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(content: Text(msg)));
                    },
                  ),
                if (isYouTube)
                  ListTile(
                    enabled: false,
                    leading: Icon(
                      Icons.download_for_offline_outlined,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    title: Text(l10n.detailsStreamingOnlyDownloadLabel),
                    subtitle: Text(l10n.detailsStreamingOnlyPolicy),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 140dp square horizontal carousel card for songs, albums, artists, and
/// playlists.
class YtmSquareCard extends StatelessWidget {
  /// Creates a [YtmSquareCard].
  const YtmSquareCard({
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.dataSaver = false,
    this.index = 0,
    super.key,
  });

  /// Discovery entity displayed on the card.
  final YtmDiscoveryItem item;

  /// Primary tap callback.
  final VoidCallback onTap;

  /// Optional long-press context menu callback.
  final VoidCallback? onLongPress;

  /// Reduces artwork cache width in Data-Saver mode.
  final bool dataSaver;

  /// Staggered animation index.
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isArtist = item.kind == YtmItemKind.artist;

    return SizedBox(
      width: 148,
      child: OrbituneAnimatedCard(
        index: index,
        padding: const EdgeInsets.all(8),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: isArtist
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ArtworkImage(
              artworkUrl: item.artworkUrl,
              size: 132,
              borderRadius: isArtist ? 66 : tokens.artworkRadius,
              dataSaver: dataSaver,
              iconSize: 48,
              fallbackIcon: isArtist
                  ? Icons.person_rounded
                  : Icons.music_note_rounded,
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: isArtist ? TextAlign.center : TextAlign.start,
              style: theme.textTheme.titleSmall,
            ),
            if (item.subtitle.isNotEmpty) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: isArtist ? TextAlign.center : TextAlign.start,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Accessible row tile for a [YtmDiscoveryItem] with type badge, duration, and
/// optional trailing action menu.
class YtmMediaTile extends StatelessWidget {
  /// Creates a [YtmMediaTile].
  const YtmMediaTile({
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
    this.leadingIndex,
    this.dataSaver = false,
    super.key,
  });

  /// Discovery item rendered in the row.
  final YtmDiscoveryItem item;

  /// Primary tap callback.
  final VoidCallback onTap;

  /// Optional long-press callback.
  final VoidCallback? onLongPress;

  /// Optional trailing more button callback.
  final VoidCallback? onMorePressed;

  /// Optional 1-based rank/track number shown at the leading edge.
  final int? leadingIndex;

  /// Reduces artwork decode dimensions in Data-Saver mode.
  final bool dataSaver;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isArtist = item.kind == YtmItemKind.artist;
    final durationLabel = item.durationMs > 0
        ? _formatDuration(Duration(milliseconds: item.durationMs))
        : null;
    final subtitleParts = <String>[
      if (item.subtitle.isNotEmpty) item.subtitle,
      if (item.year != null) '${item.year}',
      ?durationLabel,
    ];

    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: tokens.pagePadding,
        vertical: 4,
      ),
      minVerticalPadding: 8,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (leadingIndex != null) ...<Widget>[
            SizedBox(
              width: 28,
              child: Text(
                '$leadingIndex',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          ArtworkImage(
            artworkUrl: item.artworkUrl,
            size: 52,
            borderRadius: isArtist ? 26 : tokens.artworkRadius,
            dataSaver: dataSaver,
            fallbackIcon: isArtist
                ? Icons.person_rounded
                : Icons.music_note_rounded,
          ),
        ],
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium,
      ),
      subtitle: subtitleParts.isEmpty
          ? null
          : Text(
              subtitleParts.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
      trailing: onMorePressed != null
          ? IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              onPressed: () {
                HapticFeedback.lightImpact();
                onMorePressed!();
              },
              icon: const Icon(Icons.more_vert_rounded),
            )
          : (item.isPlayable
                ? Icon(Icons.play_arrow_rounded, color: scheme.primary)
                : Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  )),
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      onLongPress: onLongPress == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              onLongPress!();
            },
    );
  }

  static String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

/// Section header row with optional trailing action button.
class OrbituneSectionHeader extends StatelessWidget {
  /// Creates an [OrbituneSectionHeader].
  const OrbituneSectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    this.topPadding = OrbituneSpacing.md,
    super.key,
  });

  /// Section title rendered in `headlineSmall`.
  final String title;

  /// Optional action button label.
  final String? actionLabel;

  /// Optional action button callback.
  final VoidCallback? onAction;

  /// Top padding above the section title.
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        topPadding,
        tokens.pagePadding,
        OrbituneSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

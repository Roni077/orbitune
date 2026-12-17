import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#17` — Authorized-Only Download Manager (`FEAT-13-01..14`).
class DownloadsScreen extends ConsumerWidget {
  /// Creates a [DownloadsScreen].
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final asyncTasks = ref.watch(downloadsListProvider);
    final asyncStorage = ref.watch(downloadStorageStatsProvider);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('downloads_screen'),
      appBar: AppBar(
        title: Text(l10n.drawerDownloads),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('downloads_add_url_btn'),
            tooltip: l10n.downloadsAddUrlAction,
            onPressed: () => _showAddUrlDialog(context, ref, l10n),
            icon: const Icon(Icons.add_link_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: CustomScrollView(
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: Card(
                    color: scheme.surfaceContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: asyncStorage.when(
                        loading: () => const SizedBox(
                          height: 64,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text('…'),
                          ),
                        ),
                        error: (Object e, _) => Text(e.toString()),
                        data: (DownloadStorageStats stats) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.sd_storage_outlined,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.downloadsStorageTitle,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  _formatBytes(stats.totalBytes),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.primary,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${l10n.detailsTracksCount(stats.fileCount)} · ${stats.directoryPath}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'downloads_pick_folder_btn',
                                  ),
                                  onPressed: () async {
                                    final uri =
                                        await FilePicker.pickDirectory();
                                    if (uri == null) return;
                                    final picked = uri.scheme == 'file'
                                        ? PathUtils.fromUri(uri)
                                        : uri.toString();
                                    if (picked.isNotEmpty) {
                                      await ref
                                          .read(settingsProvider.notifier)
                                          .updateSettings(
                                            (AppSettings s) => s.copyWith(
                                              downloadDirectoryPath: picked,
                                            ),
                                          );
                                    }
                                  },
                                  icon: const Icon(Icons.folder_open_rounded),
                                  label: Text(l10n.settingsDownloadLocation),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _showAddUrlDialog(context, ref, l10n),
                                  icon: const Icon(Icons.download_rounded),
                                  label: Text(l10n.downloadsAddUrlAction),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              asyncTasks.when(
                loading: () =>
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                error: (Object err, _) => SliverToBoxAdapter(
                  child: Center(child: Text(err.toString())),
                ),
                data: (List<DownloadTaskRecord> tasks) {
                  if (tasks.isEmpty) {
                    return SliverToBoxAdapter(
                      child: OrbituneEmptyState(
                        title: l10n.downloadsEmptyTitle,
                        subtitle: l10n.downloadsEmptySubtitle,
                        actionLabel: l10n.downloadsAddUrlAction,
                        onAction: () => _showAddUrlDialog(context, ref, l10n),
                      ),
                    );
                  }

                  final active = tasks
                      .where(
                        (DownloadTaskRecord t) =>
                            t.status == DownloadStatus.queued ||
                            t.status == DownloadStatus.downloading ||
                            t.status == DownloadStatus.paused,
                      )
                      .toList(growable: false);
                  final history = tasks
                      .where(
                        (DownloadTaskRecord t) =>
                            t.status == DownloadStatus.completed ||
                            t.status == DownloadStatus.failed ||
                            t.status == DownloadStatus.canceled,
                      )
                      .toList(growable: false);

                  return SliverList(
                    delegate: SliverChildListDelegate(<Widget>[
                      if (active.isNotEmpty) ...<Widget>[
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            tokens.pagePadding,
                            8,
                            tokens.pagePadding,
                            4,
                          ),
                          child: Text(
                            l10n.downloadsActiveSection,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        for (final task in active)
                          _DownloadTile(task: task, dataSaver: dataSaver),
                      ],
                      if (history.isNotEmpty) ...<Widget>[
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            tokens.pagePadding,
                            16,
                            tokens.pagePadding,
                            4,
                          ),
                          child: Text(
                            l10n.downloadsHistorySection,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        for (final task in history)
                          _DownloadTile(task: task, dataSaver: dataSaver),
                      ],
                      const SizedBox(height: 32),
                    ]),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddUrlDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result =
        await showDialog<({String url, String title, String artist})>(
          context: context,
          builder: (_) => _AddAuthorizedUrlDialog(l10n: l10n),
        );
    if (result == null || result.url.isEmpty || !context.mounted) return;
    final res = await ref
        .read(downloadManagerProvider)
        .enqueueAuthorizedUrl(
          url: result.url,
          title: result.title,
          artist: result.artist,
        );
    if (!context.mounted) return;
    if (res case FailureResult<DownloadTaskRecord>(:final failure)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class _DownloadTile extends ConsumerWidget {
  const _DownloadTile({required this.task, required this.dataSaver});

  final DownloadTaskRecord task;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final manager = ref.read(downloadManagerProvider);

    final subtitleText = switch (task.status) {
      DownloadStatus.downloading =>
        '${DownloadsScreen._formatBytes(task.bytesReceived)}'
            '${task.totalBytes > 0 ? ' / ${DownloadsScreen._formatBytes(task.totalBytes)}' : ''}',
      DownloadStatus.paused =>
        '${l10n.downloadsStatusPaused} · ${DownloadsScreen._formatBytes(task.bytesReceived)}',
      DownloadStatus.queued => l10n.downloadsStatusQueued,
      DownloadStatus.completed =>
        '${task.artist} · ${DownloadsScreen._formatBytes(task.totalBytes)}',
      DownloadStatus.failed => task.errorMessage ?? l10n.downloadsStatusFailed,
      DownloadStatus.canceled => l10n.downloadsStatusCanceled,
    };

    return Card(
      key: ValueKey<String>('download_item_${task.id}'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: scheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ListTile(
            leading: ArtworkImage(
              artworkUrl: task.artworkUrl,
              size: 48,
              borderRadius: 10,
              dataSaver: dataSaver,
            ),
            title: Text(
              task.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              subtitleText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: task.status == DownloadStatus.failed
                  ? TextStyle(color: scheme.error)
                  : null,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (task.status == DownloadStatus.downloading ||
                    task.status == DownloadStatus.queued)
                  IconButton(
                    key: ValueKey<String>('download_pause_${task.id}'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: l10n.playerPause,
                    icon: const Icon(Icons.pause_rounded),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      manager.pauseDownload(task.id);
                    },
                  ),
                if (task.status == DownloadStatus.paused ||
                    task.status == DownloadStatus.failed)
                  IconButton(
                    key: ValueKey<String>('download_resume_${task.id}'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: l10n.downloadsResumeAction,
                    icon: const Icon(Icons.play_arrow_rounded),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      manager.resumeDownload(task.id);
                    },
                  ),
                if (task.status == DownloadStatus.downloading ||
                    task.status == DownloadStatus.queued ||
                    task.status == DownloadStatus.paused)
                  IconButton(
                    key: ValueKey<String>('download_cancel_${task.id}'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: l10n.dialogCancel,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => manager.cancelDownload(task.id),
                  )
                else
                  IconButton(
                    key: ValueKey<String>('download_delete_${task.id}'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: l10n.playlistDeleteAction,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => manager.deleteDownload(task.id),
                  ),
              ],
            ),
            onTap: task.status == DownloadStatus.completed
                ? () {
                    final offlineTrack = Track(
                      id: task.trackId,
                      sourceType: TrackSourceType.download,
                      externalId: task.sourceUrl,
                      title: task.title,
                      artist: task.artist,
                      album: task.album,
                      artworkUrl: task.artworkUrl,
                      localPath: task.localPath,
                      fileSizeBytes: task.totalBytes,
                      streamUri: task.sourceUrl,
                      isDownloadable: true,
                    );
                    YtmItemActions.playTrackWithFeedback(
                      context,
                      ref,
                      offlineTrack,
                    );
                  }
                : null,
          ),
          if (task.status == DownloadStatus.downloading ||
              task.status == DownloadStatus.paused)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: LinearProgressIndicator(
                value: task.progress,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddAuthorizedUrlDialog extends StatefulWidget {
  const _AddAuthorizedUrlDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_AddAuthorizedUrlDialog> createState() =>
      _AddAuthorizedUrlDialogState();
}

class _AddAuthorizedUrlDialogState extends State<_AddAuthorizedUrlDialog> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _artistController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _artistController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.downloadsAddUrlAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.downloadsAuthorizedPolicyHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('downloads_url_input'),
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Audio URL (https://...)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('downloads_title_input'),
              controller: _titleController,
              decoration: InputDecoration(
                labelText: l10n.downloadsTrackTitleHint,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('downloads_artist_input'),
              controller: _artistController,
              decoration: InputDecoration(labelText: l10n.downloadsArtistHint),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('downloads_url_confirm_btn'),
          onPressed: () => Navigator.of(context).pop((
            url: _urlController.text.trim(),
            title: _titleController.text.trim(),
            artist: _artistController.text.trim(),
          )),
          child: Text(l10n.dialogConfirm),
        ),
      ],
    );
  }
}

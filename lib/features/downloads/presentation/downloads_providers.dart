import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/features/downloads/data/download_manager.dart';
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';

/// Singleton [DownloadManager] wired to SQLite, network policy, and user
/// download location settings.
final downloadManagerProvider = Provider<DownloadManager>((Ref ref) {
  final manager = DownloadManager(
    databaseHelper: ref.watch(databaseHelperProvider),
    connectivityService: ref.watch(networkConnectivityServiceProvider),
    logger: ref.watch(appLoggerProvider),
    customDirectoryReader: () =>
        ref.read(settingsProvider).downloadDirectoryPath,
    wifiOnlyReader: () => ref.read(settingsProvider).downloadWifiOnly,
  );
  unawaited(manager.initialize());
  ref.onDispose(() {
    unawaited(manager.dispose());
  });
  return manager;
});

/// Reactive stream of all active, queued, paused, and historical downloads.
final downloadsListProvider = StreamProvider<List<DownloadTaskRecord>>((
  Ref ref,
) {
  final manager = ref.watch(downloadManagerProvider);
  return manager.tasksStream;
});

/// Computes storage breakdown across completed downloads whenever task state
/// or target directory changes.
final downloadStorageStatsProvider = FutureProvider<DownloadStorageStats>((
  Ref ref,
) {
  ref.watch(downloadsListProvider);
  ref.watch(settingsProvider.select((s) => s.downloadDirectoryPath));
  return ref.watch(downloadManagerProvider).getStorageStats();
});

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/error_handler.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/logging/debug_log_exporter.dart';
import 'package:orbitune/core/logging/session_log_writer.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/data/settings_repository.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/features/youtube_music/data/youtube_music_repository_impl.dart';
import 'package:orbitune/features/youtube_music/data/yt_session_bridge.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/data/ytm_client_adapter.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bootstraps Orbitune inside [ErrorHandler.runGuarded] with bounded image
/// caching, deferred cache pruning, Hive metadata cache, and [OrbituneAudioHandler].
Future<void> main() async {
  final logger = AppLogger();
  attachPackageLogging(logger);
  final errorHandler = ErrorHandler(logger);

  await errorHandler.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Bound in-memory decoded image cache for low-memory Android devices.
    PaintingBinding.instance.imageCache
      ..maximumSize = 150
      ..maximumSizeBytes = 64 << 20;

    final preferences = await SharedPreferences.getInstance();
    final initialSettings = SettingsRepository(
      preferences: preferences,
      logger: logger,
    ).load();
    final debugLogExporter = DebugLogExporter();
    final sessionLogWriter = SessionLogWriter(
      logger: logger,
      exporter: debugLogExporter,
      enabled: initialSettings.autoSaveSessionLogs,
    );
    var appVersion = 'unknown';
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {
      // Non-fatal fallback when platform package info is unavailable.
    }
    await sessionLogWriter.initialize(appVersion: appVersion);
    errorHandler.onFatalError = sessionLogWriter.exportOnFatalError;
    final databaseHelper = DatabaseHelper(logger: logger);
    final connectivityService = NetworkConnectivityService();
    final streamingCacheManager = StreamingCacheManager(logger: logger);

    Box<String>? ytmCacheBox;
    try {
      await Hive.initFlutter();
      ytmCacheBox = await Hive.openBox<String>(AppConstants.ytmCacheBoxName);
    } catch (error) {
      logger.warning(
        'HiveCache',
        'Hive initialization fallback to memory cache: $error',
      );
    }

    final metadataCache = HiveMetadataCache(logger: logger, box: ytmCacheBox);
    final sessionBridge = MethodChannelYouTubeSessionBridge(logger: logger);
    final streamResolver = YtStreamResolver(
      client: YoutubeExplodeStreamClient(
        sessionBridge: sessionBridge,
        logger: logger,
      ),
      logger: logger,
      sessionBridge: sessionBridge,
    );
    final ytmRepository = YouTubeMusicRepositoryImpl(
      client: DartYtMusicClientAdapter(),
      cache: metadataCache,
      streamResolver: streamResolver,
      connectivityService: connectivityService,
      logger: logger,
    );
    final ytDelegate = createYouTubeStreamDelegate(
      ytmRepository,
      onReportFailure: streamResolver.reportFailure,
    );

    OrbituneAudioHandler audioHandler;
    try {
      audioHandler = await AudioService.init<OrbituneAudioHandler>(
        builder: () => createOrbituneAudioHandler(
          databaseHelper: databaseHelper,
          logger: logger,
          connectivityService: connectivityService,
          cacheManager: streamingCacheManager,
          youTubeDelegate: ytDelegate,
          onInvalidateStream: streamResolver.invalidate,
          onReportStreamFailure: streamResolver.reportFailure,
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: AppConstants.audioNotificationChannelId,
          androidNotificationChannelName: 'Orbitune Playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (error) {
      logger.warning(
        'AudioService',
        'AudioService.init fallback to in-process handler: $error',
      );
      audioHandler = createOrbituneAudioHandler(
        databaseHelper: databaseHelper,
        logger: logger,
        connectivityService: connectivityService,
        cacheManager: streamingCacheManager,
        youTubeDelegate: ytDelegate,
        onInvalidateStream: streamResolver.invalidate,
        onReportStreamFailure: streamResolver.reportFailure,
      );
    }

    // Defer non-critical cache pruning and prior-session log recovery until
    // after the first frame renders.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(sessionLogWriter.exportPendingPreviousSessions());
      unawaited(metadataCache.pruneExpired());
      unawaited(
        streamingCacheManager.enforceLimit(initialSettings.maxCacheSizeMb),
      );
    });

    runApp(
      ProviderScope(
        overrides: [
          appLoggerProvider.overrideWithValue(logger),
          debugLogExporterProvider.overrideWithValue(debugLogExporter),
          sessionLogWriterProvider.overrideWithValue(sessionLogWriter),
          errorHandlerProvider.overrideWithValue(errorHandler),
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseHelperProvider.overrideWithValue(databaseHelper),
          networkConnectivityServiceProvider.overrideWithValue(
            connectivityService,
          ),
          streamingCacheManagerProvider.overrideWithValue(
            streamingCacheManager,
          ),
          hiveCacheBoxProvider.overrideWithValue(ytmCacheBox),
          hiveMetadataCacheProvider.overrideWithValue(metadataCache),
          ytStreamResolverProvider.overrideWithValue(streamResolver),
          youtubeMusicRepositoryProvider.overrideWithValue(ytmRepository),
          audioHandlerProvider.overrideWithValue(audioHandler),
        ],
        child: const OrbituneApp(),
      ),
    );
  });
}

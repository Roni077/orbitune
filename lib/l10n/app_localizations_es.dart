// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Orbitune';

  @override
  String get appTagline =>
      'Música libre, de código abierto y sin rastreadores.';

  @override
  String get navHome => 'Inicio';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navSearch => 'Buscar';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navMenuSemantic => 'Abrir menú de navegación';

  @override
  String get drawerAudioSources => 'Audio y Biblioteca';

  @override
  String get drawerRadio => 'Radio por Internet';

  @override
  String get drawerLocalMusic => 'Música Local';

  @override
  String get drawerDownloads => 'Descargas';

  @override
  String get drawerFavorites => 'Favoritos';

  @override
  String get drawerHistory => 'Historial';

  @override
  String get drawerAudioAndApp => 'Audio y Aplicación';

  @override
  String get drawerEqualizer => 'Ecualizador';

  @override
  String get drawerSettings => 'Ajustes';

  @override
  String get drawerAbout => 'Acerca de Orbitune';

  @override
  String get drawerLicenses => 'Licencias de Código Abierto';

  @override
  String get splashLoading => 'Preparando tu espacio musical…';

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get onboardingGetStarted => 'Comenzar';

  @override
  String get onboardingAllowPermissions =>
      'Conceder acceso de audio y notificaciones';

  @override
  String get onboardingPermissionsGranted => 'Permisos activados';

  @override
  String get onboardingTitle1 => 'Escucha sin límites';

  @override
  String get onboardingBody1 =>
      'Descubre tendencias, listas y estados de ánimo o reproduce tu música local sin cuentas, suscripciones ni claves API.';

  @override
  String get onboardingTitle2 => 'Sonido y reproducción en segundo plano';

  @override
  String get onboardingBody2 =>
      'Reproducción sin pausas, fundido cruzado, letras sincronizadas, radio y ecualizador integrados con Android.';

  @override
  String get onboardingTitle3 => 'Privado por diseño, siempre tuyo';

  @override
  String get onboardingBody3 =>
      'Tus listas e historial permanecen en tu dispositivo con SQLite. Exporta o restaura copias JSON cuando quieras.';

  @override
  String phasePendingTitle(String screenName) {
    return '$screenName';
  }

  @override
  String phasePendingSubtitle(String phaseLabel) {
    return 'Disponible en $phaseLabel. La navegación, el tema y el diseño adaptable ya están listos.';
  }

  @override
  String get phasePendingAction => 'Abrir ajustes';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSectionAppearance => 'Apariencia';

  @override
  String get settingsThemeMode => 'Modo de tema';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro (Obsidiana)';

  @override
  String get settingsThemeAmoled => 'Negro AMOLED';

  @override
  String get settingsDynamicColor => 'Color dinámico';

  @override
  String get settingsDynamicColorSubtitle =>
      'Adaptar colores al fondo de Android 12+';

  @override
  String get settingsThumbnailQuality => 'Calidad de miniaturas';

  @override
  String get settingsThumbnailLow => 'Baja (Ahorro)';

  @override
  String get settingsThumbnailMedium => 'Media';

  @override
  String get settingsThumbnailHigh => 'Alta';

  @override
  String get settingsSectionNetwork => 'Red y Transmisión';

  @override
  String get settingsSectionDownloads => 'Descargas';

  @override
  String get settingsSectionLibrary => 'Biblioteca e Historial';

  @override
  String get settingsSectionStorage => 'Almacenamiento y Caché';

  @override
  String get settingsAppearanceSummary =>
      'Tema, color dinámico, calidad de miniaturas, idioma';

  @override
  String get settingsPlaybackSummary =>
      'Calidad de audio, sin pausas, fundido, ecualizador';

  @override
  String get settingsNetworkSummary => 'Modo de red y perfil de búfer';

  @override
  String get settingsDownloadsSummary =>
      'Preferencia Wi-Fi y carpeta de descargas';

  @override
  String get settingsLibrarySummary =>
      'Borrar historial de reproducción y búsqueda';

  @override
  String get settingsStorageSummary =>
      'Gestión de caché, copia JSON y restablecimiento';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Predeterminado del sistema';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageZhHant => '繁體中文';

  @override
  String get settingsSectionPlayback => 'Reproducción y Audio';

  @override
  String get settingsAudioQuality => 'Calidad de audio';

  @override
  String get settingsQualityLow => 'Baja (Ahorro)';

  @override
  String get settingsQualityMedium => 'Media';

  @override
  String get settingsQualityHigh => 'Alta';

  @override
  String get settingsQualityLossless => 'Máxima / Sin pérdida';

  @override
  String get settingsGapless => 'Reproducción sin pausas';

  @override
  String get settingsGaplessSubtitle =>
      'Reproducir pistas consecutivas sin silencios';

  @override
  String get settingsCrossfade => 'Duración de fundido cruzado';

  @override
  String settingsCrossfadeValue(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds segundos',
      one: '1 segundo',
      zero: 'Desactivado',
    );
    return '$_temp0';
  }

  @override
  String get settingsVolumeNormalization => 'Normalización de volumen';

  @override
  String get settingsVolumeNormalizationSubtitle =>
      'Equilibrar sonoridad y etiquetas ReplayGain';

  @override
  String get settingsEqualizerLink => 'Ecualizador y efectos';

  @override
  String get settingsEqualizerSubtitle =>
      'EQ multibanda, refuerzo de graves y perfiles';

  @override
  String get settingsSectionStreaming => 'Transmisión y Descargas';

  @override
  String get settingsNetworkMode => 'Modo de red';

  @override
  String get settingsNetworkAll => 'Wi-Fi y datos móviles';

  @override
  String get settingsNetworkWifiOnly => 'Solo Wi-Fi';

  @override
  String get settingsNetworkDataSaver => 'Modo ahorro de datos';

  @override
  String get settingsBufferProfile => 'Perfil de búfer';

  @override
  String get settingsBufferLow => 'Baja latencia';

  @override
  String get settingsBufferBalanced => 'Equilibrado';

  @override
  String get settingsBufferHigh => 'Alta estabilidad';

  @override
  String get settingsDownloadWifiOnly => 'Descargar solo con Wi-Fi';

  @override
  String get settingsDownloadWifiOnlySubtitle =>
      'Pausar descargas autorizadas en redes móviles';

  @override
  String get settingsDownloadLocation => 'Carpeta de descargas';

  @override
  String get settingsDownloadLocationDefault =>
      'Carpeta de música de la app (predeterminada)';

  @override
  String get settingsNotifications => 'Notificaciones de reproducción';

  @override
  String get settingsNotificationsSubtitle =>
      'Mostrar controles en pantalla de bloqueo';

  @override
  String get settingsBackgroundPlay => 'Reproducción en segundo plano';

  @override
  String get settingsBackgroundPlaySubtitle =>
      'Seguir reproduciendo con la pantalla apagada';

  @override
  String get settingsSectionData => 'Datos, Caché y Copia';

  @override
  String get settingsExportBackup => 'Exportar copia JSON';

  @override
  String get settingsExportBackupSubtitle =>
      'Guardar listas, favoritos, historial y ajustes';

  @override
  String get settingsImportBackup => 'Restaurar copia JSON';

  @override
  String get settingsImportBackupSubtitle =>
      'Importar un archivo de copia de Orbitune';

  @override
  String get settingsClearPlaybackHistory => 'Borrar historial de reproducción';

  @override
  String get settingsClearPlaybackHistorySubtitle =>
      'Eliminar registros y reiniciar conteos';

  @override
  String get settingsClearSearchHistory => 'Borrar historial de búsqueda';

  @override
  String get settingsClearSearchHistorySubtitle =>
      'Eliminar búsquedas recientes guardadas';

  @override
  String get settingsClearCache => 'Borrar caché';

  @override
  String get settingsClearCacheSubtitle => 'Liberar carátulas y caché temporal';

  @override
  String get settingsResetSettings => 'Restablecer ajustes';

  @override
  String get settingsResetSettingsSubtitle =>
      'Restaurar preferencias predeterminadas';

  @override
  String get settingsSectionAbout => 'Información y Licencias';

  @override
  String settingsVersion(String version, String buildNumber) {
    return 'Versión $version ($buildNumber)';
  }

  @override
  String get dialogCancel => 'Cancelar';

  @override
  String get dialogConfirm => 'Confirmar';

  @override
  String get dialogClearPlaybackTitle => '¿Borrar historial de reproducción?';

  @override
  String get dialogClearPlaybackBody =>
      'Se eliminará todo el historial de escucha y se reiniciarán los conteos locales.';

  @override
  String get dialogClearSearchTitle => '¿Borrar historial de búsqueda?';

  @override
  String get dialogClearSearchBody =>
      'Se eliminarán todas las consultas recientes guardadas.';

  @override
  String get dialogResetTitle => '¿Restablecer todos los ajustes?';

  @override
  String get dialogResetBody =>
      'Todas las preferencias de tema, audio, red e idioma volverán a sus valores iniciales.';

  @override
  String get feedbackPlaybackCleared => 'Historial de reproducción borrado.';

  @override
  String get feedbackSearchCleared => 'Historial de búsqueda borrado.';

  @override
  String get feedbackCacheCleared => 'Caché liberada.';

  @override
  String get feedbackSettingsReset => 'Ajustes restablecidos.';

  @override
  String feedbackBackupExported(int count) {
    return 'Copia lista ($count bytes).';
  }

  @override
  String get feedbackBackupRestored => 'Copia restaurada correctamente.';

  @override
  String get aboutTitle => 'Acerca de Orbitune';

  @override
  String get aboutOpenSourceTitle => '100% Libre y Código Abierto (GPL-3.0)';

  @override
  String get aboutOpenSourceBody =>
      'Orbitune no tiene anuncios, suscripciones, cuentas obligatorias, Firebase ni claves API ocultas.';

  @override
  String get aboutTechStackTitle => 'Arquitectura y Diseño';

  @override
  String get aboutTechStackBody =>
      'Construido con Flutter, Dart, Riverpod, Clean Architecture + MVVM, SQLite local y Material 3 Expressive.';

  @override
  String get aboutLicensesButton => 'Ver Licencias de Código Abierto';

  @override
  String get licensesTitle => 'Licencias de Código Abierto';

  @override
  String get licensesSearchHint => 'Filtrar paquetes o licencias…';

  @override
  String get licensesEmpty => 'No se encontraron licencias coincidentes.';

  @override
  String get licensesHeaderNotice =>
      'Orbitune se distribuye bajo GPL-3.0. Las fuentes incluidas (Space Grotesk e Inter) usan SIL OFL 1.1.';

  @override
  String get errorRetry => 'Reintentar';

  @override
  String get screenNowPlaying => 'Reproduciendo';

  @override
  String get screenQueue => 'Cola';

  @override
  String get screenSongDetails => 'Detalles de la canción';

  @override
  String get screenArtistDetails => 'Detalles del artista';

  @override
  String get screenAlbumDetails => 'Detalles del álbum';

  @override
  String get screenPlaylistDetails => 'Detalles de la lista';

  @override
  String get playerPlay => 'Reproducir';

  @override
  String get playerPause => 'Pausar';

  @override
  String get playerNext => 'Siguiente pista';

  @override
  String get playerPrevious => 'Pista anterior';

  @override
  String get playerSeekForward => 'Adelantar 10 segundos';

  @override
  String get playerSeekBackward => 'Retroceder 10 segundos';

  @override
  String get playerShuffle => 'Aleatorio';

  @override
  String get playerRepeatOff => 'No repetir';

  @override
  String get playerRepeatAll => 'Repetir todo';

  @override
  String get playerRepeatOne => 'Repetir una';

  @override
  String get playerFavorite => 'Alternar favorito';

  @override
  String get playerSpeed => 'Velocidad de reproducción';

  @override
  String playerSpeedValue(String speed) {
    return '${speed}x';
  }

  @override
  String get playerLyrics => 'Letras';

  @override
  String get playerQueue => 'Cola';

  @override
  String get playerEqualizer => 'Ecualizador';

  @override
  String get playerBuffering => 'Almacenando en búfer…';

  @override
  String playerReconnecting(int attempt) {
    return 'Reconectando ($attempt/3)…';
  }

  @override
  String get playerNothingPlaying => 'Nada en reproducción';

  @override
  String get playerLiveBadge => 'EN VIVO';

  @override
  String get playerClose => 'Contraer reproductor';

  @override
  String get playerSongDetailsAction => 'Ver detalles de la canción';

  @override
  String get queueEmptyTitle => 'Tu cola está vacía';

  @override
  String get queueEmptySubtitle =>
      'Reproduce una pista, álbum o emisora para crear tu cola.';

  @override
  String get queueUpNext => 'A continuación';

  @override
  String get queueNowPlaying => 'Sonando ahora';

  @override
  String get queueClear => 'Vaciar cola';

  @override
  String get queueClearConfirmTitle => '¿Vaciar la cola de reproducción?';

  @override
  String get queueClearConfirmBody =>
      'Se detendrá la reproducción y se quitarán todas las pistas en cola.';

  @override
  String get queueSaveAsPlaylist => 'Guardar como lista';

  @override
  String get queuePlaylistNameHint => 'Nombre de la lista';

  @override
  String queueSavedPlaylist(String name) {
    return 'Cola guardada como \"$name\".';
  }

  @override
  String get queuePlayNextAction => 'Reproducir siguiente';

  @override
  String get queueRemoveAction => 'Quitar de la cola';

  @override
  String get homeGreetingMorning => 'Buenos días';

  @override
  String get homeGreetingAfternoon => 'Buenas tardes';

  @override
  String get homeGreetingEvening => 'Buenas noches';

  @override
  String get homeCustomizeSections => 'Personalizar Inicio';

  @override
  String get homeCustomizeHint =>
      'Muestra, oculta o arrastra secciones para personalizar tu pantalla de inicio.';

  @override
  String get homeResetSections => 'Restablecer diseño';

  @override
  String get homeOfflineBanner =>
      'Modo sin conexión — Mostrando música local y en caché';

  @override
  String get homeStaleBadge => 'Actualizado antes';

  @override
  String get homeSectionContinueListening => 'Seguir escuchando';

  @override
  String get homeSectionRecentlyPlayed => 'Reproducido recientemente';

  @override
  String get homeSectionQuickFavorites => 'Favoritos rápidos';

  @override
  String get homeSectionDailyDiscovery => 'Descubrimiento diario';

  @override
  String get homeSectionRecentlyAdded => 'Agregado recientemente';

  @override
  String get homeSectionTrending => 'Música en tendencia';

  @override
  String get homeSectionPopularSongs => 'Canciones populares';

  @override
  String get homeSectionPopularAlbums => 'Álbumes populares';

  @override
  String get homeSectionPopularArtists => 'Artistas populares';

  @override
  String get homeSectionNewReleases => 'Nuevos lanzamientos';

  @override
  String get homeSectionRecommendedPlaylists => 'Listas recomendadas';

  @override
  String get homeSectionSuggestedMusic => 'Música sugerida';

  @override
  String get homeSectionChartsPreview => 'Listas de éxitos';

  @override
  String get homeSectionGenresAndMoods => 'Géneros y estados de ánimo';

  @override
  String get homeEmptyTitle => 'Tu espacio musical está listo';

  @override
  String get homeEmptySubtitle =>
      'Busca en Orbitune o abre Explorar para descubrir pistas y construir tu inicio.';

  @override
  String get homeOpenExplore => 'Abrir Explorar';

  @override
  String get exploreTitle => 'Explorar';

  @override
  String get exploreCharts => 'Listas de éxitos';

  @override
  String get exploreTopSongs => 'Canciones populares';

  @override
  String get exploreTopVideos => 'Videos en tendencia';

  @override
  String get exploreTopArtists => 'Artistas populares';

  @override
  String get exploreNewReleases => 'Nuevos lanzamientos';

  @override
  String get exploreGenres => 'Explorar por género';

  @override
  String get exploreMoods => 'Explorar por estado de ánimo';

  @override
  String get exploreCategoryEmpty =>
      'No hay listas disponibles para esta categoría ahora.';

  @override
  String get searchHint => 'Busca canciones, artistas, álbumes…';

  @override
  String get searchRecentTitle => 'Búsquedas recientes';

  @override
  String get searchClearHistory => 'Borrar todo';

  @override
  String get searchSuggestionsTitle => 'Sugerencias';

  @override
  String get searchUrlDetectedTitle => 'Enlace de transmisión detectado';

  @override
  String get searchUrlOpenAction => 'Abrir enlace';

  @override
  String get searchOpenUrlAction => 'Abrir enlace en línea';

  @override
  String get searchUrlDialogTitle => 'Abrir URL de transmisión';

  @override
  String get searchUrlDialogHint =>
      'https://orbitune.app/watch?v=... o enlace de pista';

  @override
  String get searchUrlInvalid =>
      'Introduce un enlace válido de Orbitune o transmisión compatible.';

  @override
  String get searchBrowseGenresTitle => 'Explorar por género';

  @override
  String searchResultsTitle(String query) {
    return 'Resultados para \"$query\"';
  }

  @override
  String get searchFilterAll => 'Todo';

  @override
  String get searchFilterSongs => 'Canciones';

  @override
  String get searchFilterArtists => 'Artistas';

  @override
  String get searchFilterAlbums => 'Álbumes';

  @override
  String get searchFilterPlaylists => 'Listas';

  @override
  String get searchFilterVideos => 'Videos';

  @override
  String get searchScopeKeyword => 'Palabras';

  @override
  String get searchScopeGenre => 'Género';

  @override
  String get searchScopeArtist => 'Artista';

  @override
  String get searchScopeAlbum => 'Álbum';

  @override
  String get searchSortLabel => 'Ordenar';

  @override
  String get searchSortRelevance => 'Relevancia';

  @override
  String get searchSortTitle => 'Título (A–Z)';

  @override
  String get searchSortArtist => 'Artista (A–Z)';

  @override
  String get searchSortDuration => 'Duración';

  @override
  String get searchNoMatchesTitle => 'No se encontró música coincidente';

  @override
  String get searchNoMatchesSubtitle =>
      'Prueba con términos más amplios o limpia los filtros activos.';

  @override
  String get searchClearFilters => 'Limpiar filtros';

  @override
  String get detailsPlayAll => 'Reproducir todo';

  @override
  String get detailsShufflePlay => 'Aleatorio';

  @override
  String get detailsQueueAll => 'Añadir todo';

  @override
  String get detailsFollowArtist => 'Seguir';

  @override
  String get detailsFollowingArtist => 'Siguiendo';

  @override
  String get detailsShare => 'Compartir';

  @override
  String get detailsRelatedSongs => 'Canciones relacionadas';

  @override
  String get detailsTopSongs => 'Canciones principales';

  @override
  String get detailsAlbums => 'Álbumes';

  @override
  String get detailsSingles => 'Sencillos y EPs';

  @override
  String get detailsVideos => 'Videos musicales';

  @override
  String get detailsFeaturedOn => 'Incluido en';

  @override
  String get detailsSimilarArtists => 'Artistas similares';

  @override
  String detailsTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistas',
      one: '1 pista',
      zero: 'Sin pistas',
    );
    return '$_temp0';
  }

  @override
  String get detailsStreamingOnlyPolicy =>
      'Solo reproducción en línea — descargas desactivadas por política';

  @override
  String get detailsStreamingOnlyDownloadLabel =>
      'Descargas desactivadas (solo en línea)';

  @override
  String get detailsDescriptionEmpty =>
      'No hay descripción disponible para este lanzamiento.';

  @override
  String detailsAddedToQueue(String title) {
    return 'Se añadió \"$title\" a la cola.';
  }

  @override
  String detailsPlayingNext(String title) {
    return '\"$title\" sonará a continuación.';
  }

  @override
  String get detailsOpenArtist => 'Abrir artista';

  @override
  String get detailsOpenAlbum => 'Abrir álbum';

  @override
  String get playlistAddToTitle => 'Añadir a lista';

  @override
  String get playlistCreateAction => 'Nueva lista';

  @override
  String get playlistCreateTitle => 'Crear lista de reproducción';

  @override
  String get playlistCreateSmartAction => 'Crear lista inteligente';

  @override
  String get playlistSmartRuleLabel => 'Regla de lista inteligente';

  @override
  String get playlistImportAction => 'Importar lista (M3U8 / JSON)';

  @override
  String get playlistBackupAction => 'Respaldar todas las listas';

  @override
  String get playlistRestoreAction => 'Restaurar respaldo de listas';

  @override
  String get playlistNoneEditableTitle => 'Aún no hay listas personalizadas';

  @override
  String get playlistNoneEditableSubtitle =>
      'Crea una lista para organizar tus pistas favoritas y música local.';

  @override
  String playlistAddedTrackFeedback(String name) {
    return 'Añadido a \"$name\".';
  }

  @override
  String playlistImportedFeedback(String name) {
    return 'Lista \"$name\" importada.';
  }

  @override
  String playlistRestoredFeedback(int count) {
    return 'Se restauraron $count listas.';
  }

  @override
  String playlistDuplicatedFeedback(String name) {
    return 'Se duplicó \"$name\".';
  }

  @override
  String get playlistDescriptionHint => 'Descripción (opcional)';

  @override
  String get playlistCollectionHint =>
      'Etiqueta de colección (ej. Enfoque, Gimnasio)';

  @override
  String get playlistSortPinned => 'Fijadas primero';

  @override
  String get playlistSortRecent => 'Creadas recientemente';

  @override
  String get playlistSortName => 'Nombre (A–Z)';

  @override
  String get playlistSortUpdated => 'Actualizadas recientemente';

  @override
  String get playlistSortTrackCount => 'Más pistas';

  @override
  String get playlistPinAction => 'Fijar lista';

  @override
  String get playlistUnpinAction => 'Desfijar lista';

  @override
  String get playlistDuplicateAction => 'Duplicar lista';

  @override
  String get playlistExportM3u8Action => 'Exportar como M3U8';

  @override
  String get playlistExportJsonAction => 'Exportar como JSON';

  @override
  String get playlistDeleteAction => 'Eliminar lista';

  @override
  String get playlistEditAction => 'Editar lista';

  @override
  String get playlistChangeArtworkAction => 'Portada personalizada';

  @override
  String playlistDeleteConfirmBody(String name) {
    return '¿Eliminar \"$name\"? Las pistas seguirán en tu biblioteca.';
  }

  @override
  String get playlistRemoveTrackAction => 'Quitar de la lista';

  @override
  String get playlistOfflineOnlyFilter => 'Solo sin conexión';

  @override
  String get libraryPlaylistsSection => 'Listas y mezclas inteligentes';

  @override
  String get libraryTracksSection => 'Pistas de la biblioteca';

  @override
  String get libraryCollectionsAll => 'Todas las colecciones';

  @override
  String get librarySearchHint => 'Filtrar pistas de tu biblioteca…';

  @override
  String get librarySortPlayCount => 'Más reproducidas';

  @override
  String get libraryFilterOnline => 'En línea';

  @override
  String get libraryFilterDownloaded => 'Descargadas';

  @override
  String get libraryFilterLocal => 'Local';

  @override
  String get libraryTracksEmptyTitle => 'Tu biblioteca está vacía';

  @override
  String get libraryTracksEmptySubtitle =>
      'Reproduce pistas, descarga audio autorizado o escanea música local.';

  @override
  String get favoritesTabLocal => 'Local';

  @override
  String get favoritesEmptyTitle => 'Aún no hay favoritos aquí';

  @override
  String get favoritesEmptySubtitle =>
      'Toca el corazón en cualquier canción, artista, álbum o lista para guardarlo aquí.';

  @override
  String get favoritesRemoveTooltip => 'Quitar de favoritos';

  @override
  String get historyTabTimeline => 'Cronología';

  @override
  String get historyTabMostPlayed => 'Más escuchadas';

  @override
  String get historyEmptyTitle => 'Aún no hay historial de reproducción';

  @override
  String get historyEmptySubtitle =>
      'Las pistas que reproduzcas aparecerán aquí.';

  @override
  String get historyMostPlayedEmptyTitle =>
      'Aún no hay conteo de reproducciones';

  @override
  String get historyMostPlayedEmptySubtitle =>
      'Escucha más de 30 segundos o la mitad de una pista para registrar reproducciones.';

  @override
  String get historyRemoveEntryTooltip => 'Eliminar entrada';

  @override
  String historyPlayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
    );
    return '$_temp0';
  }

  @override
  String get localTabFolders => 'Carpetas';

  @override
  String get localTabRecentAndFav => 'Recientes y Fav';

  @override
  String get localScanFolderAction => 'Escanear carpeta';

  @override
  String get localRescanAction => 'Reescanear dispositivo';

  @override
  String get localSearchHint => 'Filtrar canciones, artistas, álbumes locales…';

  @override
  String get localSortTitle => 'Título';

  @override
  String get localSortArtist => 'Artista';

  @override
  String get localSortAlbum => 'Álbum';

  @override
  String get localSortDuration => 'Duración';

  @override
  String get localSortDateAdded => 'Fecha agregada';

  @override
  String get localEmptyTitle => 'No hay archivos locales indexados';

  @override
  String get localEmptySubtitle =>
      'Concede el permiso de audio y reescanea tu dispositivo o elige una carpeta.';

  @override
  String get localGrantAndScanAction => 'Conceder y escanear';

  @override
  String get localOpenSettingsAction => 'Abrir ajustes';

  @override
  String localScanFoundCount(int count) {
    return 'Se indexaron $count archivos de audio locales.';
  }

  @override
  String get localUnknownAlbum => 'Álbum desconocido';

  @override
  String get localRecentEmptyTitle => 'Sin recientes ni favoritos locales';

  @override
  String get localRecentEmptySubtitle =>
      'Reproduce o marca como favoritas pistas locales para verlas aquí.';

  @override
  String get localFavoriteSongsHeading => 'Canciones locales favoritas';

  @override
  String get downloadsAddUrlAction => 'Añadir URL autorizada';

  @override
  String get downloadsStorageTitle => 'Almacenamiento de descargas';

  @override
  String get downloadsEmptyTitle => 'Aún no hay descargas sin conexión';

  @override
  String get downloadsEmptySubtitle =>
      'Descarga archivos de audio autorizados. El catálogo en línea es solo para reproducción en línea.';

  @override
  String get downloadsActiveSection => 'Cola activa';

  @override
  String get downloadsHistorySection => 'Descargadas e historial';

  @override
  String get downloadsAuthorizedPolicyHint =>
      'Solo se permiten URLs directas autorizadas o de dominio público. Los enlaces de catálogo en línea están bloqueados.';

  @override
  String get downloadsTrackTitleHint => 'Título de pista (opcional)';

  @override
  String get downloadsArtistHint => 'Nombre del artista (opcional)';

  @override
  String get downloadsStatusPaused => 'Pausado';

  @override
  String get downloadsStatusQueued => 'En cola';

  @override
  String get downloadsStatusFailed => 'Error';

  @override
  String get downloadsStatusCanceled => 'Cancelado';

  @override
  String get downloadsResumeAction => 'Reanudar';

  @override
  String get downloadsDownloadTrackAction => 'Descargar sin conexión';

  @override
  String downloadsQueuedFeedback(String title) {
    return '\"$title\" añadido a la cola de descargas.';
  }

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionSave => 'Guardar';

  @override
  String get actionEdit => 'Editar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get lyricsTitle => 'Letras';

  @override
  String get lyricsNoTrackSubtitle =>
      'Reproduce una canción para ver letras sincronizadas o estáticas.';

  @override
  String get lyricsImportedSuccess => 'Letras personalizadas importadas.';

  @override
  String get lyricsEmptyTitle => 'No se encontraron letras';

  @override
  String get lyricsEmptySubtitle =>
      'Importa un archivo .lrc / .txt o busca letras en línea.';

  @override
  String get lyricsImportAction => 'Importar .lrc / .txt';

  @override
  String get lyricsSearchOnlineAction => 'Buscar letras en línea';

  @override
  String get lyricsCustomizeAction => 'Personalizar letras';

  @override
  String lyricsOffsetLabel(int ms) {
    return 'Sincronía $ms ms';
  }

  @override
  String get lyricsFontSizeLabel => 'Tamaño de fuente';

  @override
  String get lyricsAlignmentLabel => 'Alineación';

  @override
  String get lyricsAlignCenter => 'Centrado';

  @override
  String get lyricsAlignStart => 'Izquierda';

  @override
  String get lyricsBackgroundLabel => 'Fondo';

  @override
  String get lyricsBgArtwork => 'Carátula';

  @override
  String get lyricsBgTheme => 'Tema';

  @override
  String get lyricsBgAmoled => 'AMOLED';

  @override
  String get lyricsBgFrosted => 'Esmerilado';

  @override
  String get equalizerTitle => 'Ecualizador y DSP';

  @override
  String get equalizerSaveProfile => 'Guardar perfil';

  @override
  String get equalizerResetFlat => 'Restablecer a Plano';

  @override
  String get equalizerEnableTitle => 'Activar ecualizador de audio';

  @override
  String equalizerEnabledSubtitle(String name) {
    return 'Perfil activo: $name';
  }

  @override
  String get equalizerDisabledSubtitle => 'Efectos de audio desactivados';

  @override
  String get equalizerPresetsLabel => 'Preajustes y perfiles personalizados';

  @override
  String equalizerProfileSaved(String name) {
    return 'Perfil \"$name\" guardado.';
  }

  @override
  String get equalizerBandsHeader => 'Curva de frecuencia de 10 bandas';

  @override
  String get equalizerEffectsHeader => 'Escena sonora y tono';

  @override
  String get equalizerBassBoost => 'Refuerzo de graves';

  @override
  String get equalizerVirtualizer => 'Virtualizador';

  @override
  String get equalizerTreble => 'Ajuste de agudos';

  @override
  String get equalizerBalance => 'Balance de audio';

  @override
  String get equalizerBalanceCenter => 'Centro';

  @override
  String get equalizerReplayGain => 'ReplayGain';

  @override
  String equalizerReplayGainTrackValue(String db) {
    return 'Ganancia de pista activa: $db dB';
  }

  @override
  String get equalizerReplayGainSubtitle =>
      'Aplicar etiquetas de volumen de pista automáticamente';

  @override
  String get equalizerPreampLabel =>
      'Preamplificación ReplayGain / Normalización';

  @override
  String equalizerAppliedGainLabel(String db) {
    return 'Ajuste de volumen aplicado: $db dB';
  }

  @override
  String get equalizerProfileNameHint => 'Nombre del perfil';

  @override
  String get radioTitle => 'Radio por Internet';

  @override
  String get radioAddStation => 'Añadir emisora';

  @override
  String get radioEditStation => 'Editar emisora';

  @override
  String get radioBrowseDirectory => 'Directorio abierto de radio';

  @override
  String get radioImportPlaylist => 'Importar M3U / PLS';

  @override
  String get radioExportM3u => 'Exportar M3U';

  @override
  String get radioLiveNowLabel => 'Transmisión en vivo';

  @override
  String get radioSearchHint =>
      'Filtrar emisoras por nombre, categoría o país…';

  @override
  String get radioNoMatchesTitle => 'Sin emisoras coincidentes';

  @override
  String get radioNoMatchesSubtitle =>
      'Prueba limpiar la búsqueda o el filtro de categoría.';

  @override
  String get radioEmptyTitle => 'Aún no hay emisoras de radio';

  @override
  String get radioEmptySubtitle =>
      'Añade una URL HTTP/HTTPS/HLS, importa M3U/PLS o explora el directorio abierto.';

  @override
  String get radioClearFilters => 'Limpiar filtros';

  @override
  String get radioDeleteConfirmTitle => '¿Eliminar emisora?';

  @override
  String radioDeleteConfirmBody(String name) {
    return '¿Eliminar \"$name\" de tus emisoras guardadas?';
  }

  @override
  String get radioCategoryAll => 'Todas';

  @override
  String get radioCategoryFavorites => 'Favoritas';

  @override
  String get radioStationNameHint => 'Nombre de la emisora';

  @override
  String get radioStationUrlHint => 'URL de transmisión (http/https/hls)';

  @override
  String get radioStationCategoryHint => 'Categoría (opcional)';

  @override
  String get radioStationCountryHint => 'País (opcional)';

  @override
  String get radioStationArtworkHint => 'URL de portada (opcional)';

  @override
  String get radioInvalidUrlError => 'Introduce una URL HTTP o HTTPS válida.';

  @override
  String radioImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras importadas',
      one: '1 emisora importada',
    );
    return '$_temp0.';
  }

  @override
  String get radioImportFromFile => 'Elegir archivo .m3u / .m3u8 / .pls';

  @override
  String get radioImportUrlHint => 'URL de lista (.m3u / .m3u8 / .pls)';

  @override
  String get radioImportFromUrlAction => 'Importar desde URL';

  @override
  String get radioDirectorySearchHint =>
      'Buscar emisoras en el directorio abierto…';

  @override
  String get radioSaveStationAction => 'Guardar emisora';

  @override
  String radioStationSavedFeedback(String name) {
    return '\"$name\" guardado en Radio por Internet.';
  }

  @override
  String get playerSleepTimer => 'Temporizador de apagado';

  @override
  String get playerSleepTimerOff => 'Desactivado';

  @override
  String playerSleepTimerMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get playerSleepEndOfTrack => 'Al terminar la pista actual';

  @override
  String get playerSleepActiveLabel => 'Temporizador activo';

  @override
  String get settingsAutoplay => 'Reproducir similares automáticamente';

  @override
  String get settingsAutoplaySubtitle =>
      'Añade pistas relacionadas cuando la cola esté por terminar';

  @override
  String get commonLoadMore => 'Cargar más';

  @override
  String get settingsAutoSaveSessionLogs =>
      'Guardar registros de sesión automáticamente';

  @override
  String get settingsAutoSaveSessionLogsSubtitle =>
      'Guarda registros redactados en Download/Orbitune tras cada sesión';

  @override
  String get settingsExportDebugLogs => 'Guardar registros en Descargas';

  @override
  String get settingsExportDebugLogsSubtitle =>
      'Exportar diagnósticos redactados de reproducción y streaming';

  @override
  String get settingsShareDebugLogsAction => 'Compartir';

  @override
  String feedbackDebugLogsSaved(String path) {
    return 'Registros guardados en $path.';
  }

  @override
  String get feedbackDebugLogsSaveFailed =>
      'No se pudieron guardar los registros.';

  @override
  String get homeTabForYou => 'Para ti';

  @override
  String get homeTabTrending => 'Tendencias';

  @override
  String get homeTabReleases => 'Lanzamientos';

  @override
  String get homeTabMoods => 'Ánimo';

  @override
  String get homeQuickPicksTitle => 'Selección rápida';

  @override
  String get homeTabEmptyTitle => 'Aún no hay nada aquí';

  @override
  String get homeTabEmptySubtitle =>
      'Desliza hacia abajo para actualizar o vuelve a Para ti.';

  @override
  String get homeSeeAll => 'Ver todo';

  @override
  String get homePlayingResume => 'Continuar';
}

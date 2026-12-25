// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Orbitune';

  @override
  String get appTagline => '免费、开源、无追踪的音乐播放器。';

  @override
  String get navHome => '首页';

  @override
  String get navExplore => '探索';

  @override
  String get navSearch => '搜索';

  @override
  String get navLibrary => '音乐库';

  @override
  String get navMenuSemantic => '打开导航菜单';

  @override
  String get drawerAudioSources => '音频与音乐库';

  @override
  String get drawerRadio => '网络电台';

  @override
  String get drawerLocalMusic => '本地音乐';

  @override
  String get drawerDownloads => '下载';

  @override
  String get drawerFavorites => '收藏';

  @override
  String get drawerHistory => '收听历史';

  @override
  String get drawerAudioAndApp => '音频与应用';

  @override
  String get drawerEqualizer => '均衡器';

  @override
  String get drawerSettings => '设置';

  @override
  String get drawerAbout => '关于 Orbitune';

  @override
  String get drawerLicenses => '开源许可';

  @override
  String get splashLoading => '正在准备你的聆听空间…';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingAllowPermissions => '授予音频与通知权限';

  @override
  String get onboardingPermissionsGranted => '权限已启用';

  @override
  String get onboardingTitle1 => '畅享无限聆听';

  @override
  String get onboardingBody1 =>
      '发现热门曲目、浏览榜单与心情，或播放本地音频文件——完全免费、开源，无需账号或 API 密钥。';

  @override
  String get onboardingTitle2 => '专为好声音与后台播放打造';

  @override
  String get onboardingBody2 =>
      '无缝播放、淡入淡出混音、同步歌词、网络电台和硬件加速均衡器，深度集成 Android 媒体控制。';

  @override
  String get onboardingTitle3 => '隐私为先，数据归你所有';

  @override
  String get onboardingBody3 =>
      '你的歌单、播放次数和备份都保存在设备本地 SQLite 数据库中，随时导出或恢复便携式 JSON 备份。';

  @override
  String phasePendingTitle(String screenName) {
    return '$screenName';
  }

  @override
  String phasePendingSubtitle(String phaseLabel) {
    return '将于 $phaseLabel 就绪。导航、主题令牌与自适应布局已完成接入。';
  }

  @override
  String get phasePendingAction => '打开设置';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionAppearance => '外观';

  @override
  String get settingsThemeMode => '主题模式';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色（黑曜石）';

  @override
  String get settingsThemeAmoled => 'AMOLED 纯黑';

  @override
  String get settingsDynamicColor => '动态取色';

  @override
  String get settingsDynamicColorSubtitle => '根据 Android 12+ 壁纸自动调整配色';

  @override
  String get settingsThumbnailQuality => '封面清晰度';

  @override
  String get settingsThumbnailLow => '低（省流量）';

  @override
  String get settingsThumbnailMedium => '中';

  @override
  String get settingsThumbnailHigh => '高';

  @override
  String get settingsSectionNetwork => '网络与流媒体';

  @override
  String get settingsSectionDownloads => '下载';

  @override
  String get settingsSectionLibrary => '音乐库与历史';

  @override
  String get settingsSectionStorage => '存储与缓存';

  @override
  String get settingsAppearanceSummary => '主题、动态取色、封面清晰度、语言';

  @override
  String get settingsPlaybackSummary => '音质、无缝播放、淡入淡出、均衡器';

  @override
  String get settingsNetworkSummary => '流媒体网络模式与缓冲配置';

  @override
  String get settingsDownloadsSummary => 'Wi-Fi 偏好与下载文件夹';

  @override
  String get settingsLibrarySummary => '清除播放与搜索历史';

  @override
  String get settingsStorageSummary => '缓存管理、JSON 备份与重置';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageSystem => '系统默认';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageZhHant => '繁體中文';

  @override
  String get settingsSectionPlayback => '播放与音频';

  @override
  String get settingsAudioQuality => '流媒体音质';

  @override
  String get settingsQualityLow => '低（省流量）';

  @override
  String get settingsQualityMedium => '中';

  @override
  String get settingsQualityHigh => '高';

  @override
  String get settingsQualityLossless => '最佳 / 无损';

  @override
  String get settingsGapless => '无缝播放';

  @override
  String get settingsGaplessSubtitle => '连续播放相邻曲目，不留静音间隔';

  @override
  String get settingsCrossfade => '淡入淡出时长';

  @override
  String settingsCrossfadeValue(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds 秒',
      zero: '关闭（无缝）',
    );
    return '$_temp0';
  }

  @override
  String get settingsVolumeNormalization => '音量标准化';

  @override
  String get settingsVolumeNormalizationSubtitle =>
      '平衡不同曲目的响度并应用 ReplayGain 标签';

  @override
  String get settingsEqualizerLink => '均衡器与音效';

  @override
  String get settingsEqualizerSubtitle => '多段均衡器、低音增强、虚拟环绕及自定义配置';

  @override
  String get settingsSectionStreaming => '流媒体与下载';

  @override
  String get settingsNetworkMode => '流媒体网络模式';

  @override
  String get settingsNetworkAll => 'Wi-Fi 与移动数据';

  @override
  String get settingsNetworkWifiOnly => '仅 Wi-Fi';

  @override
  String get settingsNetworkDataSaver => '省流量模式';

  @override
  String get settingsBufferProfile => '缓冲大小配置';

  @override
  String get settingsBufferLow => '低延迟';

  @override
  String get settingsBufferBalanced => '均衡';

  @override
  String get settingsBufferHigh => '高稳定性';

  @override
  String get settingsDownloadWifiOnly => '仅在 Wi-Fi 下下载';

  @override
  String get settingsDownloadWifiOnlySubtitle => '在计费网络下暂停授权下载';

  @override
  String get settingsDownloadLocation => '下载位置';

  @override
  String get settingsDownloadLocationDefault => '应用音乐文件夹（默认）';

  @override
  String get settingsNotifications => '播放通知';

  @override
  String get settingsNotificationsSubtitle => '在锁屏和通知栏显示媒体控制';

  @override
  String get settingsBackgroundPlay => '后台播放';

  @override
  String get settingsBackgroundPlaySubtitle => '熄屏或切换至后台时继续播放';

  @override
  String get settingsSectionData => '数据、缓存与备份';

  @override
  String get settingsExportBackup => '导出 JSON 备份';

  @override
  String get settingsExportBackupSubtitle => '保存歌单、收藏、历史记录和设置';

  @override
  String get settingsImportBackup => '恢复 JSON 备份';

  @override
  String get settingsImportBackupSubtitle => '导入 Orbitune 备份文件';

  @override
  String get settingsClearPlaybackHistory => '清除播放历史';

  @override
  String get settingsClearPlaybackHistorySubtitle => '删除播放记录并重置播放次数';

  @override
  String get settingsClearSearchHistory => '清除搜索历史';

  @override
  String get settingsClearSearchHistorySubtitle => '删除已保存的最近搜索词';

  @override
  String get settingsClearCache => '清除缓存';

  @override
  String get settingsClearCacheSubtitle => '清理缓存的封面图片和临时流媒体元数据';

  @override
  String get settingsResetSettings => '重置应用设置';

  @override
  String get settingsResetSettingsSubtitle => '将所有偏好恢复为默认设置';

  @override
  String get settingsSectionAbout => '关于与法律信息';

  @override
  String settingsVersion(String version, String buildNumber) {
    return '版本 $version ($buildNumber)';
  }

  @override
  String get dialogCancel => '取消';

  @override
  String get dialogConfirm => '确认';

  @override
  String get dialogClearPlaybackTitle => '清除播放历史？';

  @override
  String get dialogClearPlaybackBody => '这将删除所有收听历史记录，并重置本地数据库中的播放次数。';

  @override
  String get dialogClearSearchTitle => '清除搜索历史？';

  @override
  String get dialogClearSearchBody => '本地保存的所有最近搜索记录都将被删除。';

  @override
  String get dialogResetTitle => '重置应用设置？';

  @override
  String get dialogResetBody => '所有主题、音频、流媒体和语言偏好都将恢复为默认值。';

  @override
  String get feedbackPlaybackCleared => '播放历史已清除。';

  @override
  String get feedbackSearchCleared => '搜索历史已清除。';

  @override
  String get feedbackCacheCleared => '图片和临时缓存已清除。';

  @override
  String get feedbackSettingsReset => '应用设置已恢复为默认值。';

  @override
  String feedbackBackupExported(int count) {
    return '备份已就绪（$count 字节）。';
  }

  @override
  String get feedbackBackupRestored => '备份已成功恢复。';

  @override
  String get aboutTitle => '关于 Orbitune';

  @override
  String get aboutOpenSourceTitle => '100% 免费开源（GPL-3.0）';

  @override
  String get aboutOpenSourceBody =>
      'Orbitune 不含广告、订阅、用户账号、私有后端、Firebase 或隐藏的 API 密钥。';

  @override
  String get aboutTechStackTitle => '架构与工艺';

  @override
  String get aboutTechStackBody =>
      '基于 Flutter、Dart、Riverpod、Clean Architecture + MVVM、本地 SQLite 存储与 Material 3 Expressive 设计构建。';

  @override
  String get aboutLicensesButton => '查看开源许可';

  @override
  String get licensesTitle => '开源许可';

  @override
  String get licensesSearchHint => '筛选软件包或许可协议…';

  @override
  String get licensesEmpty => '未找到匹配的许可条目。';

  @override
  String get licensesHeaderNotice =>
      'Orbitune 基于 GPL-3.0 协议开源。内置字体（Space Grotesk 与 Inter）采用 SIL OFL 1.1 协议。';

  @override
  String get errorRetry => '重试';

  @override
  String get screenNowPlaying => '正在播放';

  @override
  String get screenQueue => '播放队列';

  @override
  String get screenSongDetails => '歌曲详情';

  @override
  String get screenArtistDetails => '艺人详情';

  @override
  String get screenAlbumDetails => '专辑详情';

  @override
  String get screenPlaylistDetails => '歌单详情';

  @override
  String get playerPlay => '播放';

  @override
  String get playerPause => '暂停';

  @override
  String get playerNext => '下一曲';

  @override
  String get playerPrevious => '上一曲';

  @override
  String get playerSeekForward => '快进 10 秒';

  @override
  String get playerSeekBackward => '快退 10 秒';

  @override
  String get playerShuffle => '随机播放';

  @override
  String get playerRepeatOff => '关闭循环';

  @override
  String get playerRepeatAll => '列表循环';

  @override
  String get playerRepeatOne => '单曲循环';

  @override
  String get playerFavorite => '收藏 / 取消收藏';

  @override
  String get playerSpeed => '播放速度';

  @override
  String playerSpeedValue(String speed) {
    return '${speed}x';
  }

  @override
  String get playerLyrics => '歌词';

  @override
  String get playerQueue => '队列';

  @override
  String get playerEqualizer => '均衡器';

  @override
  String get playerBuffering => '正在缓冲…';

  @override
  String playerReconnecting(int attempt) {
    return '正在重连（$attempt/3）…';
  }

  @override
  String get playerNothingPlaying => '当前无播放内容';

  @override
  String get playerLiveBadge => '直播';

  @override
  String get playerClose => '收起播放器';

  @override
  String get playerSongDetailsAction => '查看歌曲详情';

  @override
  String get queueEmptyTitle => '播放队列为空';

  @override
  String get queueEmptySubtitle => '播放一首曲目、专辑或电台即可构建播放队列。';

  @override
  String get queueUpNext => '接下来播放';

  @override
  String get queueNowPlaying => '正在播放';

  @override
  String get queueClear => '清空队列';

  @override
  String get queueClearConfirmTitle => '清空播放队列？';

  @override
  String get queueClearConfirmBody => '播放将停止，且队列中的所有曲目将被移除。';

  @override
  String get queueSaveAsPlaylist => '保存为歌单';

  @override
  String get queuePlaylistNameHint => '歌单名称';

  @override
  String queueSavedPlaylist(String name) {
    return '已将队列保存为“$name”。';
  }

  @override
  String get queuePlayNextAction => '下一首播放';

  @override
  String get queueRemoveAction => '从队列移除';

  @override
  String get homeGreetingMorning => '早上好';

  @override
  String get homeGreetingAfternoon => '下午好';

  @override
  String get homeGreetingEvening => '晚上好';

  @override
  String get homeCustomizeSections => '自定义首页';

  @override
  String get homeCustomizeHint => '显示、隐藏或拖动板块，个性化你的首页内容。';

  @override
  String get homeResetSections => '重置布局';

  @override
  String get homeOfflineBanner => '离线模式 — 显示本地与缓存音乐';

  @override
  String get homeStaleBadge => '较早更新';

  @override
  String get homeSectionContinueListening => '继续收听';

  @override
  String get homeSectionRecentlyPlayed => '最近播放';

  @override
  String get homeSectionQuickFavorites => '快速收藏';

  @override
  String get homeSectionDailyDiscovery => '每日推荐';

  @override
  String get homeSectionRecentlyAdded => '最近添加';

  @override
  String get homeSectionTrending => '热门趋势';

  @override
  String get homeSectionPopularSongs => '热门歌曲';

  @override
  String get homeSectionPopularAlbums => '热门专辑';

  @override
  String get homeSectionPopularArtists => '热门艺人';

  @override
  String get homeSectionNewReleases => '新发行';

  @override
  String get homeSectionRecommendedPlaylists => '推荐歌单';

  @override
  String get homeSectionSuggestedMusic => '猜你喜欢';

  @override
  String get homeSectionChartsPreview => '音乐榜单';

  @override
  String get homeSectionGenresAndMoods => '流派与心情';

  @override
  String get homeEmptyTitle => '你的聆听空间已就绪';

  @override
  String get homeEmptySubtitle => '在 Orbitune 中搜索或打开探索，开始发现音乐并打造专属首页。';

  @override
  String get homeOpenExplore => '打开探索';

  @override
  String get exploreTitle => '探索';

  @override
  String get exploreCharts => '音乐榜单';

  @override
  String get exploreTopSongs => '热门歌曲';

  @override
  String get exploreTopVideos => '热门视频';

  @override
  String get exploreTopArtists => '热门艺人';

  @override
  String get exploreNewReleases => '新发行';

  @override
  String get exploreGenres => '按流派浏览';

  @override
  String get exploreMoods => '按心情浏览';

  @override
  String get exploreCategoryEmpty => '该分类下暂时没有可用歌单。';

  @override
  String get searchHint => '搜索歌曲、艺人、专辑…';

  @override
  String get searchRecentTitle => '最近搜索';

  @override
  String get searchClearHistory => '全部清除';

  @override
  String get searchSuggestionsTitle => '搜索建议';

  @override
  String get searchUrlDetectedTitle => '检测到 Orbitune 串流链接';

  @override
  String get searchUrlOpenAction => '打开链接';

  @override
  String get searchOpenUrlAction => '打开串流链接';

  @override
  String get searchUrlDialogTitle => '打开串流链接';

  @override
  String get searchUrlDialogHint => 'https://orbitune.app/watch?v=... 或曲目链接';

  @override
  String get searchUrlInvalid => '请输入有效的 Orbitune 或受支持的串流链接。';

  @override
  String get searchBrowseGenresTitle => '按流派浏览';

  @override
  String searchResultsTitle(String query) {
    return '“$query”的搜索结果';
  }

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterSongs => '歌曲';

  @override
  String get searchFilterArtists => '艺人';

  @override
  String get searchFilterAlbums => '专辑';

  @override
  String get searchFilterPlaylists => '歌单';

  @override
  String get searchFilterVideos => '视频';

  @override
  String get searchScopeKeyword => '关键词';

  @override
  String get searchScopeGenre => '流派';

  @override
  String get searchScopeArtist => '艺人';

  @override
  String get searchScopeAlbum => '专辑';

  @override
  String get searchSortLabel => '排序';

  @override
  String get searchSortRelevance => '相关度';

  @override
  String get searchSortTitle => '标题（A–Z）';

  @override
  String get searchSortArtist => '艺人（A–Z）';

  @override
  String get searchSortDuration => '时长';

  @override
  String get searchNoMatchesTitle => '未找到匹配的音乐';

  @override
  String get searchNoMatchesSubtitle => '请尝试更宽泛的关键词或清除当前筛选条件。';

  @override
  String get searchClearFilters => '清除筛选';

  @override
  String get detailsPlayAll => '全部播放';

  @override
  String get detailsShufflePlay => '随机播放';

  @override
  String get detailsQueueAll => '全部加入队列';

  @override
  String get detailsFollowArtist => '关注';

  @override
  String get detailsFollowingArtist => '已关注';

  @override
  String get detailsShare => '分享';

  @override
  String get detailsRelatedSongs => '相关歌曲';

  @override
  String get detailsTopSongs => '热门歌曲';

  @override
  String get detailsAlbums => '专辑';

  @override
  String get detailsSingles => '单曲与 EP';

  @override
  String get detailsVideos => '音乐视频';

  @override
  String get detailsFeaturedOn => '收录于';

  @override
  String get detailsSimilarArtists => '相似艺人';

  @override
  String detailsTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首曲目',
      zero: '暂无曲目',
    );
    return '$_temp0';
  }

  @override
  String get detailsStreamingOnlyPolicy => '仅限在线播放 — 根据来源策略已禁用下载';

  @override
  String get detailsStreamingOnlyDownloadLabel => '已禁用下载（仅限在线播放）';

  @override
  String get detailsDescriptionEmpty => '该发行内容暂无简介。';

  @override
  String detailsAddedToQueue(String title) {
    return '已将“$title”加入队列。';
  }

  @override
  String detailsPlayingNext(String title) {
    return '接下来将播放“$title”。';
  }

  @override
  String get detailsOpenArtist => '打开艺人主页';

  @override
  String get detailsOpenAlbum => '打开专辑';

  @override
  String get playlistAddToTitle => '添加到歌单';

  @override
  String get playlistCreateAction => '新建歌单';

  @override
  String get playlistCreateTitle => '创建歌单';

  @override
  String get playlistCreateSmartAction => '创建智能歌单';

  @override
  String get playlistSmartRuleLabel => '智能歌单规则';

  @override
  String get playlistImportAction => '导入歌单（M3U8 / JSON）';

  @override
  String get playlistBackupAction => '备份所有歌单';

  @override
  String get playlistRestoreAction => '恢复歌单备份';

  @override
  String get playlistNoneEditableTitle => '暂无自定义歌单';

  @override
  String get playlistNoneEditableSubtitle => '创建歌单来整理你喜爱的曲目和本地音乐。';

  @override
  String playlistAddedTrackFeedback(String name) {
    return '已添加到“$name”。';
  }

  @override
  String playlistImportedFeedback(String name) {
    return '已导入歌单“$name”。';
  }

  @override
  String playlistRestoredFeedback(int count) {
    return '已恢复 $count 个歌单。';
  }

  @override
  String playlistDuplicatedFeedback(String name) {
    return '已复制“$name”。';
  }

  @override
  String get playlistDescriptionHint => '简介（可选）';

  @override
  String get playlistCollectionHint => '分类标签（例如：专注、健身）';

  @override
  String get playlistSortPinned => '置顶优先';

  @override
  String get playlistSortRecent => '最近创建';

  @override
  String get playlistSortName => '名称（A–Z）';

  @override
  String get playlistSortUpdated => '最近更新';

  @override
  String get playlistSortTrackCount => '曲目最多';

  @override
  String get playlistPinAction => '置顶歌单';

  @override
  String get playlistUnpinAction => '取消置顶';

  @override
  String get playlistDuplicateAction => '复制歌单';

  @override
  String get playlistExportM3u8Action => '导出为 M3U8';

  @override
  String get playlistExportJsonAction => '导出为 JSON';

  @override
  String get playlistDeleteAction => '删除歌单';

  @override
  String get playlistEditAction => '编辑歌单';

  @override
  String get playlistChangeArtworkAction => '自定义封面';

  @override
  String playlistDeleteConfirmBody(String name) {
    return '删除“$name”？曲目仍会保留在你的音乐库中。';
  }

  @override
  String get playlistRemoveTrackAction => '从歌单移除';

  @override
  String get playlistOfflineOnlyFilter => '仅离线';

  @override
  String get libraryPlaylistsSection => '歌单与智能合集';

  @override
  String get libraryTracksSection => '音乐库曲目';

  @override
  String get libraryCollectionsAll => '全部合集';

  @override
  String get librarySearchHint => '筛选音乐库曲目…';

  @override
  String get librarySortPlayCount => '播放最多';

  @override
  String get libraryFilterOnline => '在线';

  @override
  String get libraryFilterDownloaded => '已下载';

  @override
  String get libraryFilterLocal => '本地';

  @override
  String get libraryTracksEmptyTitle => '音乐库为空';

  @override
  String get libraryTracksEmptySubtitle => '播放曲目、下载已授权音频或扫描本地音乐文件以充实你的音乐库。';

  @override
  String get favoritesTabLocal => '本地';

  @override
  String get favoritesEmptyTitle => '这里还没有收藏';

  @override
  String get favoritesEmptySubtitle => '点击任意歌曲、本地曲目、艺人、专辑或歌单上的爱心即可收藏。';

  @override
  String get favoritesRemoveTooltip => '取消收藏';

  @override
  String get historyTabTimeline => '时间线';

  @override
  String get historyTabMostPlayed => '最常播放';

  @override
  String get historyEmptyTitle => '暂无收听历史';

  @override
  String get historyEmptySubtitle => '你播放过的在线与本地曲目都会显示在这里。';

  @override
  String get historyMostPlayedEmptyTitle => '暂无播放次数统计';

  @override
  String get historyMostPlayedEmptySubtitle => '收听超过 30 秒或半首曲目后将计入最常播放榜单。';

  @override
  String get historyRemoveEntryTooltip => '删除记录';

  @override
  String historyPlayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '播放 $count 次',
    );
    return '$_temp0';
  }

  @override
  String get localTabFolders => '文件夹';

  @override
  String get localTabRecentAndFav => '最近与收藏';

  @override
  String get localScanFolderAction => '扫描文件夹';

  @override
  String get localRescanAction => '重新扫描设备';

  @override
  String get localSearchHint => '筛选本地歌曲、艺人、专辑…';

  @override
  String get localSortTitle => '标题';

  @override
  String get localSortArtist => '艺人';

  @override
  String get localSortAlbum => '专辑';

  @override
  String get localSortDuration => '时长';

  @override
  String get localSortDateAdded => '添加日期';

  @override
  String get localEmptyTitle => '未索引到本地音频文件';

  @override
  String get localEmptySubtitle => '授予音频权限并重新扫描设备，或手动选择音乐文件夹。';

  @override
  String get localGrantAndScanAction => '授权并扫描';

  @override
  String get localOpenSettingsAction => '打开应用设置';

  @override
  String localScanFoundCount(int count) {
    return '已索引 $count 个本地音频文件。';
  }

  @override
  String get localUnknownAlbum => '未知专辑';

  @override
  String get localRecentEmptyTitle => '暂无本地最近播放或收藏';

  @override
  String get localRecentEmptySubtitle => '播放或收藏本地曲目后会显示在这里。';

  @override
  String get localFavoriteSongsHeading => '收藏的本地歌曲';

  @override
  String get downloadsAddUrlAction => '添加已授权 URL';

  @override
  String get downloadsStorageTitle => '离线下载存储';

  @override
  String get downloadsEmptyTitle => '暂无离线下载';

  @override
  String get downloadsEmptySubtitle => '下载已授权的直链音频以便离线播放。在线目录曲目仅限在线播放。';

  @override
  String get downloadsActiveSection => '当前队列';

  @override
  String get downloadsHistorySection => '已下载与历史';

  @override
  String get downloadsAuthorizedPolicyHint =>
      '仅允许已授权的直链、CC 或公共领域音频 URL。仅限在线播放的目录链接将被拦截。';

  @override
  String get downloadsTrackTitleHint => '曲目标题（可选）';

  @override
  String get downloadsArtistHint => '艺人名称（可选）';

  @override
  String get downloadsStatusPaused => '已暂停';

  @override
  String get downloadsStatusQueued => '排队中';

  @override
  String get downloadsStatusFailed => '失败';

  @override
  String get downloadsStatusCanceled => '已取消';

  @override
  String get downloadsResumeAction => '继续';

  @override
  String get downloadsDownloadTrackAction => '下载到本地';

  @override
  String downloadsQueuedFeedback(String title) {
    return '已将“$title”加入下载队列。';
  }

  @override
  String get actionCancel => '取消';

  @override
  String get actionSave => '保存';

  @override
  String get actionEdit => '编辑';

  @override
  String get actionDelete => '删除';

  @override
  String get lyricsTitle => '歌词';

  @override
  String get lyricsNoTrackSubtitle => '播放一首歌曲以查看同步或静态歌词。';

  @override
  String get lyricsImportedSuccess => '已导入自定义歌词。';

  @override
  String get lyricsEmptyTitle => '未找到歌词';

  @override
  String get lyricsEmptySubtitle => '导入 .lrc / .txt 文件或在线搜索歌词。';

  @override
  String get lyricsImportAction => '导入 .lrc / .txt';

  @override
  String get lyricsSearchOnlineAction => '在线搜索歌词';

  @override
  String get lyricsCustomizeAction => '自定义歌词';

  @override
  String lyricsOffsetLabel(int ms) {
    return '同步偏移 $ms ms';
  }

  @override
  String get lyricsFontSizeLabel => '字体大小';

  @override
  String get lyricsAlignmentLabel => '对齐方式';

  @override
  String get lyricsAlignCenter => '居中';

  @override
  String get lyricsAlignStart => '靠左';

  @override
  String get lyricsBackgroundLabel => '背景样式';

  @override
  String get lyricsBgArtwork => '封面';

  @override
  String get lyricsBgTheme => '主题';

  @override
  String get lyricsBgAmoled => 'AMOLED';

  @override
  String get lyricsBgFrosted => '磨砂';

  @override
  String get equalizerTitle => '均衡器与 DSP';

  @override
  String get equalizerSaveProfile => '保存自定义配置';

  @override
  String get equalizerResetFlat => '重置为平坦';

  @override
  String get equalizerEnableTitle => '启用音频均衡器';

  @override
  String equalizerEnabledSubtitle(String name) {
    return '当前配置：$name';
  }

  @override
  String get equalizerDisabledSubtitle => '音效已旁路';

  @override
  String get equalizerPresetsLabel => '预设与自定义配置';

  @override
  String equalizerProfileSaved(String name) {
    return '已保存配置“$name”。';
  }

  @override
  String get equalizerBandsHeader => '10 段频率曲线';

  @override
  String get equalizerEffectsHeader => '声场与音色';

  @override
  String get equalizerBassBoost => '低音增强';

  @override
  String get equalizerVirtualizer => '虚拟环绕';

  @override
  String get equalizerTreble => '高音调节';

  @override
  String get equalizerBalance => '声道平衡';

  @override
  String get equalizerBalanceCenter => '居中';

  @override
  String get equalizerReplayGain => 'ReplayGain';

  @override
  String equalizerReplayGainTrackValue(String db) {
    return '当前曲目增益：$db dB';
  }

  @override
  String get equalizerReplayGainSubtitle => '自动应用曲目内嵌的响度标签';

  @override
  String get equalizerPreampLabel => 'ReplayGain / 标准化前级增益';

  @override
  String equalizerAppliedGainLabel(String db) {
    return '已应用的响度调整：$db dB';
  }

  @override
  String get equalizerProfileNameHint => '配置名称';

  @override
  String get radioTitle => '网络电台';

  @override
  String get radioAddStation => '添加电台';

  @override
  String get radioEditStation => '编辑电台';

  @override
  String get radioBrowseDirectory => '打开电台目录';

  @override
  String get radioImportPlaylist => '导入 M3U / PLS';

  @override
  String get radioExportM3u => '导出 M3U';

  @override
  String get radioLiveNowLabel => '正在直播';

  @override
  String get radioSearchHint => '按名称、分类或国家筛选电台…';

  @override
  String get radioNoMatchesTitle => '没有匹配的电台';

  @override
  String get radioNoMatchesSubtitle => '请尝试清除搜索关键词或分类筛选。';

  @override
  String get radioEmptyTitle => '暂无电台';

  @override
  String get radioEmptySubtitle => '添加 HTTP/HTTPS/HLS 直链、导入 M3U/PLS，或浏览开源电台目录。';

  @override
  String get radioClearFilters => '清除筛选';

  @override
  String get radioDeleteConfirmTitle => '移除电台？';

  @override
  String radioDeleteConfirmBody(String name) {
    return '从已保存的网络电台中移除“$name”？';
  }

  @override
  String get radioCategoryAll => '全部';

  @override
  String get radioCategoryFavorites => '收藏';

  @override
  String get radioStationNameHint => '电台名称';

  @override
  String get radioStationUrlHint => '串流 URL（http/https/hls）';

  @override
  String get radioStationCategoryHint => '分类（可选）';

  @override
  String get radioStationCountryHint => '国家/地区（可选）';

  @override
  String get radioStationArtworkHint => '封面 URL（可选）';

  @override
  String get radioInvalidUrlError => '请输入有效的 HTTP 或 HTTPS URL。';

  @override
  String radioImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个电台。',
    );
    return '$_temp0';
  }

  @override
  String get radioImportFromFile => '选择 .m3u / .m3u8 / .pls 文件';

  @override
  String get radioImportUrlHint => '播放列表 URL（.m3u / .m3u8 / .pls）';

  @override
  String get radioImportFromUrlAction => '从 URL 导入';

  @override
  String get radioDirectorySearchHint => '搜索开源电台目录…';

  @override
  String get radioSaveStationAction => '保存电台';

  @override
  String radioStationSavedFeedback(String name) {
    return '已将“$name”保存到网络电台。';
  }

  @override
  String get playerSleepTimer => '睡眠定时器';

  @override
  String get playerSleepTimerOff => '关闭';

  @override
  String playerSleepTimerMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get playerSleepEndOfTrack => '当前曲目结束后停止';

  @override
  String get playerSleepActiveLabel => '睡眠定时器已启用';

  @override
  String get settingsAutoplay => '自动播放相似歌曲';

  @override
  String get settingsAutoplaySubtitle => '队列即将结束时自动添加相关曲目';

  @override
  String get commonLoadMore => '加载更多';

  @override
  String get settingsAutoSaveSessionLogs => '自动保存会话日志';

  @override
  String get settingsAutoSaveSessionLogsSubtitle =>
      '每次会话后将脱敏调试日志保存至 Download/Orbitune';

  @override
  String get settingsExportDebugLogs => '保存调试日志到下载目录';

  @override
  String get settingsExportDebugLogsSubtitle => '导出脱敏后的播放与流媒体诊断日志';

  @override
  String get settingsShareDebugLogsAction => '分享';

  @override
  String feedbackDebugLogsSaved(String path) {
    return '调试日志已保存至 $path。';
  }

  @override
  String get feedbackDebugLogsSaveFailed => '无法保存调试日志。';

  @override
  String get homeTabForYou => '推荐';

  @override
  String get homeTabTrending => '趋势';

  @override
  String get homeTabReleases => '新发行';

  @override
  String get homeTabMoods => '心情';

  @override
  String get homeQuickPicksTitle => '精选推荐';

  @override
  String get homeTabEmptyTitle => '这里暂时没有内容';

  @override
  String get homeTabEmptySubtitle => '下拉刷新，或切换回“推荐”。';

  @override
  String get homeSeeAll => '查看全部';

  @override
  String get homePlayingResume => '继续播放';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'Orbitune';

  @override
  String get appTagline => '免費、開源、零追蹤的音樂播放器。';

  @override
  String get navHome => '首頁';

  @override
  String get navExplore => '探索';

  @override
  String get navSearch => '搜尋';

  @override
  String get navLibrary => '音樂庫';

  @override
  String get navMenuSemantic => '開啟導覽選單';

  @override
  String get drawerAudioSources => '音訊與音樂庫';

  @override
  String get drawerRadio => '網路電台';

  @override
  String get drawerLocalMusic => '本機音樂';

  @override
  String get drawerDownloads => '下載';

  @override
  String get drawerFavorites => '我的最愛';

  @override
  String get drawerHistory => '收聽紀錄';

  @override
  String get drawerAudioAndApp => '音訊與應用程式';

  @override
  String get drawerEqualizer => '等化器';

  @override
  String get drawerSettings => '設定';

  @override
  String get drawerAbout => '關於 Orbitune';

  @override
  String get drawerLicenses => '開源授權';

  @override
  String get splashLoading => '正在準備你的聆聽空間…';

  @override
  String get onboardingSkip => '略過';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingGetStarted => '開始使用';

  @override
  String get onboardingAllowPermissions => '授予音訊與通知權限';

  @override
  String get onboardingPermissionsGranted => '權限已啟用';

  @override
  String get onboardingTitle1 => '暢享無限聆聽';

  @override
  String get onboardingBody1 =>
      '發掘熱門曲目、瀏覽排行榜與心情，或播放你的本機音訊檔案——完全免費、開源，無須帳號或 API 金鑰。';

  @override
  String get onboardingTitle2 => '專為好聲音與背景播放打造';

  @override
  String get onboardingBody2 =>
      '無縫播放、交叉淡入混音、同步歌詞、網路電台與硬體加速等化器，深度整合 Android 媒體控制。';

  @override
  String get onboardingTitle3 => '隱私優先，資料歸你所有';

  @override
  String get onboardingBody3 =>
      '你的播放清單、播放次數與備份都儲存在裝置本機 SQLite 資料庫中，隨時匯出或還原可攜式 JSON 備份。';

  @override
  String phasePendingTitle(String screenName) {
    return '$screenName';
  }

  @override
  String phasePendingSubtitle(String phaseLabel) {
    return '將於 $phaseLabel 就緒。導覽、主題權杖與自適應版面已完成串接。';
  }

  @override
  String get phasePendingAction => '開啟設定';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSectionAppearance => '外觀';

  @override
  String get settingsThemeMode => '主題模式';

  @override
  String get settingsThemeSystem => '跟隨系統';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeDark => '深色（黑曜石）';

  @override
  String get settingsThemeAmoled => 'AMOLED 純黑';

  @override
  String get settingsDynamicColor => '動態色彩';

  @override
  String get settingsDynamicColorSubtitle => '依 Android 12+ 桌布自動調整配色';

  @override
  String get settingsThumbnailQuality => '縮圖畫質';

  @override
  String get settingsThumbnailLow => '低（省流量）';

  @override
  String get settingsThumbnailMedium => '中';

  @override
  String get settingsThumbnailHigh => '高';

  @override
  String get settingsSectionNetwork => '網路與串流';

  @override
  String get settingsSectionDownloads => '下載';

  @override
  String get settingsSectionLibrary => '音樂庫與紀錄';

  @override
  String get settingsSectionStorage => '儲存空間與快取';

  @override
  String get settingsAppearanceSummary => '主題、動態色彩、縮圖畫質、語言';

  @override
  String get settingsPlaybackSummary => '音質、無縫播放、交叉淡入、等化器';

  @override
  String get settingsNetworkSummary => '串流網路模式與緩衝設定檔';

  @override
  String get settingsDownloadsSummary => 'Wi-Fi 偏好與下載資料夾';

  @override
  String get settingsLibrarySummary => '清除播放與搜尋紀錄';

  @override
  String get settingsStorageSummary => '快取管理、JSON 備份與重設';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageSystem => '系統預設';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageZhHant => '繁體中文';

  @override
  String get settingsSectionPlayback => '播放與音訊';

  @override
  String get settingsAudioQuality => '串流音質';

  @override
  String get settingsQualityLow => '低（省流量）';

  @override
  String get settingsQualityMedium => '中';

  @override
  String get settingsQualityHigh => '高';

  @override
  String get settingsQualityLossless => '最佳 / 無損';

  @override
  String get settingsGapless => '無縫播放';

  @override
  String get settingsGaplessSubtitle => '連續播放相鄰曲目，不留靜音間隔';

  @override
  String get settingsCrossfade => '交叉淡入時長';

  @override
  String settingsCrossfadeValue(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds 秒',
      zero: '關閉（無縫）',
    );
    return '$_temp0';
  }

  @override
  String get settingsVolumeNormalization => '音量標準化';

  @override
  String get settingsVolumeNormalizationSubtitle =>
      '平衡不同曲目的響度並套用 ReplayGain 標籤';

  @override
  String get settingsEqualizerLink => '等化器與音效';

  @override
  String get settingsEqualizerSubtitle => '多段等化器、低音增強、虛擬環繞與自訂設定檔';

  @override
  String get settingsSectionStreaming => '串流與下載';

  @override
  String get settingsNetworkMode => '串流網路模式';

  @override
  String get settingsNetworkAll => 'Wi-Fi 與行動數據';

  @override
  String get settingsNetworkWifiOnly => '僅限 Wi-Fi';

  @override
  String get settingsNetworkDataSaver => '省流量模式';

  @override
  String get settingsBufferProfile => '緩衝大小設定檔';

  @override
  String get settingsBufferLow => '低延遲';

  @override
  String get settingsBufferBalanced => '平衡';

  @override
  String get settingsBufferHigh => '高穩定性';

  @override
  String get settingsDownloadWifiOnly => '僅在 Wi-Fi 下下載';

  @override
  String get settingsDownloadWifiOnlySubtitle => '在計費網路下暫停授權下載';

  @override
  String get settingsDownloadLocation => '下載位置';

  @override
  String get settingsDownloadLocationDefault => '應用程式音樂資料夾（預設）';

  @override
  String get settingsNotifications => '播放通知';

  @override
  String get settingsNotificationsSubtitle => '在鎖定畫面與通知欄顯示媒體控制';

  @override
  String get settingsBackgroundPlay => '背景播放';

  @override
  String get settingsBackgroundPlaySubtitle => '關閉螢幕或切換至背景時繼續播放';

  @override
  String get settingsSectionData => '資料、快取與備份';

  @override
  String get settingsExportBackup => '匯出 JSON 備份';

  @override
  String get settingsExportBackupSubtitle => '儲存播放清單、我的最愛、紀錄與設定';

  @override
  String get settingsImportBackup => '還原 JSON 備份';

  @override
  String get settingsImportBackupSubtitle => '匯入 Orbitune 備份檔案';

  @override
  String get settingsClearPlaybackHistory => '清除播放紀錄';

  @override
  String get settingsClearPlaybackHistorySubtitle => '移除播放紀錄並重設播放次數';

  @override
  String get settingsClearSearchHistory => '清除搜尋紀錄';

  @override
  String get settingsClearSearchHistorySubtitle => '刪除已儲存的近期搜尋字詞';

  @override
  String get settingsClearCache => '清除快取';

  @override
  String get settingsClearCacheSubtitle => '釋放已快取的封面圖片與暫存串流中繼資料';

  @override
  String get settingsResetSettings => '重設應用程式設定';

  @override
  String get settingsResetSettingsSubtitle => '將所有偏好設定還原為預設值';

  @override
  String get settingsSectionAbout => '關於與法律資訊';

  @override
  String settingsVersion(String version, String buildNumber) {
    return '版本 $version ($buildNumber)';
  }

  @override
  String get dialogCancel => '取消';

  @override
  String get dialogConfirm => '確認';

  @override
  String get dialogClearPlaybackTitle => '清除播放紀錄？';

  @override
  String get dialogClearPlaybackBody => '這將刪除所有收聽紀錄，並重設本機資料庫中的播放次數。';

  @override
  String get dialogClearSearchTitle => '清除搜尋紀錄？';

  @override
  String get dialogClearSearchBody => '儲存在本機的所有近期搜尋紀錄都將被刪除。';

  @override
  String get dialogResetTitle => '重設應用程式設定？';

  @override
  String get dialogResetBody => '所有主題、音訊、串流與語言偏好都將恢復為預設值。';

  @override
  String get feedbackPlaybackCleared => '播放紀錄已清除。';

  @override
  String get feedbackSearchCleared => '搜尋紀錄已清除。';

  @override
  String get feedbackCacheCleared => '圖片與暫存快取已清除。';

  @override
  String get feedbackSettingsReset => '應用程式設定已還原為預設值。';

  @override
  String feedbackBackupExported(int count) {
    return '備份已就緒（$count 位元組）。';
  }

  @override
  String get feedbackBackupRestored => '備份已成功還原。';

  @override
  String get aboutTitle => '關於 Orbitune';

  @override
  String get aboutOpenSourceTitle => '100% 免費開源（GPL-3.0）';

  @override
  String get aboutOpenSourceBody =>
      'Orbitune 不含廣告、訂閱、使用者帳號、專有後端、Firebase 或隱藏的 API 金鑰。';

  @override
  String get aboutTechStackTitle => '架構與工藝';

  @override
  String get aboutTechStackBody =>
      '採用 Flutter、Dart、Riverpod、Clean Architecture + MVVM、本機 SQLite 儲存空間與 Material 3 Expressive 設計打造。';

  @override
  String get aboutLicensesButton => '檢視開源授權';

  @override
  String get licensesTitle => '開源授權';

  @override
  String get licensesSearchHint => '篩選套件或授權條款…';

  @override
  String get licensesEmpty => '找不到符合條件的授權項目。';

  @override
  String get licensesHeaderNotice =>
      'Orbitune 採用 GPL-3.0 授權。內建字型（Space Grotesk 與 Inter）採用 SIL OFL 1.1 授權。';

  @override
  String get errorRetry => '重試';

  @override
  String get screenNowPlaying => '正在播放';

  @override
  String get screenQueue => '播放佇列';

  @override
  String get screenSongDetails => '歌曲詳情';

  @override
  String get screenArtistDetails => '演出者詳情';

  @override
  String get screenAlbumDetails => '專輯詳情';

  @override
  String get screenPlaylistDetails => '播放清單詳情';

  @override
  String get playerPlay => '播放';

  @override
  String get playerPause => '暫停';

  @override
  String get playerNext => '下一首';

  @override
  String get playerPrevious => '上一首';

  @override
  String get playerSeekForward => '快轉 10 秒';

  @override
  String get playerSeekBackward => '倒轉 10 秒';

  @override
  String get playerShuffle => '隨機播放';

  @override
  String get playerRepeatOff => '關閉重複播放';

  @override
  String get playerRepeatAll => '全部重複';

  @override
  String get playerRepeatOne => '單曲重複';

  @override
  String get playerFavorite => '加入 / 移除我的最愛';

  @override
  String get playerSpeed => '播放速度';

  @override
  String playerSpeedValue(String speed) {
    return '${speed}x';
  }

  @override
  String get playerLyrics => '歌詞';

  @override
  String get playerQueue => '佇列';

  @override
  String get playerEqualizer => '等化器';

  @override
  String get playerBuffering => '正在緩衝…';

  @override
  String playerReconnecting(int attempt) {
    return '正在重新連線（$attempt/3）…';
  }

  @override
  String get playerNothingPlaying => '目前無播放內容';

  @override
  String get playerLiveBadge => '直播';

  @override
  String get playerClose => '收合播放器';

  @override
  String get playerSongDetailsAction => '檢視歌曲詳情';

  @override
  String get queueEmptyTitle => '你的播放佇列是空的';

  @override
  String get queueEmptySubtitle => '播放曲目、專輯或電台以建立播放佇列。';

  @override
  String get queueUpNext => '接下來播放';

  @override
  String get queueNowPlaying => '正在播放';

  @override
  String get queueClear => '清空佇列';

  @override
  String get queueClearConfirmTitle => '清空播放佇列？';

  @override
  String get queueClearConfirmBody => '播放將停止，且佇列中的所有曲目都會被移除。';

  @override
  String get queueSaveAsPlaylist => '儲存為播放清單';

  @override
  String get queuePlaylistNameHint => '播放清單名稱';

  @override
  String queueSavedPlaylist(String name) {
    return '已將佇列儲存為「$name」。';
  }

  @override
  String get queuePlayNextAction => '下一首播放';

  @override
  String get queueRemoveAction => '從佇列移除';

  @override
  String get homeGreetingMorning => '早安';

  @override
  String get homeGreetingAfternoon => '午安';

  @override
  String get homeGreetingEvening => '晚安';

  @override
  String get homeCustomizeSections => '自訂首頁';

  @override
  String get homeCustomizeHint => '顯示、隱藏或拖曳區塊，打造個人化的首頁動態。';

  @override
  String get homeResetSections => '重設版面';

  @override
  String get homeOfflineBanner => '離線模式 — 顯示本機與快取音樂';

  @override
  String get homeStaleBadge => '較早更新';

  @override
  String get homeSectionContinueListening => '繼續收聽';

  @override
  String get homeSectionRecentlyPlayed => '最近播放';

  @override
  String get homeSectionQuickFavorites => '快速最愛';

  @override
  String get homeSectionDailyDiscovery => '每日音樂探索';

  @override
  String get homeSectionRecentlyAdded => '最近新增';

  @override
  String get homeSectionTrending => '熱門趨勢';

  @override
  String get homeSectionPopularSongs => '熱門歌曲';

  @override
  String get homeSectionPopularAlbums => '熱門專輯';

  @override
  String get homeSectionPopularArtists => '熱門演出者';

  @override
  String get homeSectionNewReleases => '最新發行';

  @override
  String get homeSectionRecommendedPlaylists => '推薦播放清單';

  @override
  String get homeSectionSuggestedMusic => '為你建議';

  @override
  String get homeSectionChartsPreview => '音樂排行榜';

  @override
  String get homeSectionGenresAndMoods => '類型與心情';

  @override
  String get homeEmptyTitle => '你的聆聽空間已就緒';

  @override
  String get homeEmptySubtitle => '搜尋 Orbitune 或開啟探索，開始發掘曲目並建立個人化首頁。';

  @override
  String get homeOpenExplore => '開啟探索';

  @override
  String get exploreTitle => '探索';

  @override
  String get exploreCharts => '音樂排行榜';

  @override
  String get exploreTopSongs => '熱門歌曲';

  @override
  String get exploreTopVideos => '熱門影片';

  @override
  String get exploreTopArtists => '熱門演出者';

  @override
  String get exploreNewReleases => '最新發行';

  @override
  String get exploreGenres => '依類型瀏覽';

  @override
  String get exploreMoods => '依心情瀏覽';

  @override
  String get exploreCategoryEmpty => '此分類目前沒有可用的播放清單。';

  @override
  String get searchHint => '搜尋歌曲、演出者、專輯…';

  @override
  String get searchRecentTitle => '最近搜尋';

  @override
  String get searchClearHistory => '全部清除';

  @override
  String get searchSuggestionsTitle => '搜尋建議';

  @override
  String get searchUrlDetectedTitle => '偵測到 Orbitune 串流連結';

  @override
  String get searchUrlOpenAction => '開啟連結';

  @override
  String get searchOpenUrlAction => '開啟串流連結';

  @override
  String get searchUrlDialogTitle => '開啟串流 URL';

  @override
  String get searchUrlDialogHint => 'https://orbitune.app/watch?v=... 或曲目連結';

  @override
  String get searchUrlInvalid => '請輸入有效的 Orbitune 或支援的串流連結。';

  @override
  String get searchBrowseGenresTitle => '依類型瀏覽';

  @override
  String searchResultsTitle(String query) {
    return '「$query」的搜尋結果';
  }

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterSongs => '歌曲';

  @override
  String get searchFilterArtists => '演出者';

  @override
  String get searchFilterAlbums => '專輯';

  @override
  String get searchFilterPlaylists => '播放清單';

  @override
  String get searchFilterVideos => '影片';

  @override
  String get searchScopeKeyword => '關鍵字';

  @override
  String get searchScopeGenre => '類型';

  @override
  String get searchScopeArtist => '演出者';

  @override
  String get searchScopeAlbum => '專輯';

  @override
  String get searchSortLabel => '排序';

  @override
  String get searchSortRelevance => '相關性';

  @override
  String get searchSortTitle => '標題（A–Z）';

  @override
  String get searchSortArtist => '演出者（A–Z）';

  @override
  String get searchSortDuration => '時長';

  @override
  String get searchNoMatchesTitle => '找不到符合的音樂';

  @override
  String get searchNoMatchesSubtitle => '請嘗試更廣泛的關鍵字或清除目前的搜尋篩選條件。';

  @override
  String get searchClearFilters => '清除篩選條件';

  @override
  String get detailsPlayAll => '全部播放';

  @override
  String get detailsShufflePlay => '隨機播放';

  @override
  String get detailsQueueAll => '全部加入佇列';

  @override
  String get detailsFollowArtist => '追蹤';

  @override
  String get detailsFollowingArtist => '已追蹤';

  @override
  String get detailsShare => '分享';

  @override
  String get detailsRelatedSongs => '相關歌曲';

  @override
  String get detailsTopSongs => '熱門歌曲';

  @override
  String get detailsAlbums => '專輯';

  @override
  String get detailsSingles => '單曲與 EP';

  @override
  String get detailsVideos => '音樂影片';

  @override
  String get detailsFeaturedOn => '收錄於';

  @override
  String get detailsSimilarArtists => '相似演出者';

  @override
  String detailsTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首曲目',
      zero: '沒有曲目',
    );
    return '$_temp0';
  }

  @override
  String get detailsStreamingOnlyPolicy => '僅限線上串流 — 依來源政策已停用下載';

  @override
  String get detailsStreamingOnlyDownloadLabel => '已停用下載（僅限線上串流）';

  @override
  String get detailsDescriptionEmpty => '此發行內容未提供說明。';

  @override
  String detailsAddedToQueue(String title) {
    return '已將「$title」加入佇列。';
  }

  @override
  String detailsPlayingNext(String title) {
    return '接下來將播放「$title」。';
  }

  @override
  String get detailsOpenArtist => '開啟演出者頁面';

  @override
  String get detailsOpenAlbum => '開啟專輯';

  @override
  String get playlistAddToTitle => '加入播放清單';

  @override
  String get playlistCreateAction => '新增播放清單';

  @override
  String get playlistCreateTitle => '建立播放清單';

  @override
  String get playlistCreateSmartAction => '建立智慧播放清單';

  @override
  String get playlistSmartRuleLabel => '智慧播放清單規則';

  @override
  String get playlistImportAction => '匯入播放清單（M3U8 / JSON）';

  @override
  String get playlistBackupAction => '備份所有播放清單';

  @override
  String get playlistRestoreAction => '還原播放清單備份';

  @override
  String get playlistNoneEditableTitle => '尚無自訂播放清單';

  @override
  String get playlistNoneEditableSubtitle => '建立播放清單來整理你喜愛的曲目與本機歌曲。';

  @override
  String playlistAddedTrackFeedback(String name) {
    return '已加入「$name」。';
  }

  @override
  String playlistImportedFeedback(String name) {
    return '已匯入播放清單「$name」。';
  }

  @override
  String playlistRestoredFeedback(int count) {
    return '已還原 $count 個播放清單。';
  }

  @override
  String playlistDuplicatedFeedback(String name) {
    return '已複製「$name」。';
  }

  @override
  String get playlistDescriptionHint => '說明（選填）';

  @override
  String get playlistCollectionHint => '收藏標籤（例如：專注、運動）';

  @override
  String get playlistSortPinned => '已釘選優先';

  @override
  String get playlistSortRecent => '最近建立';

  @override
  String get playlistSortName => '名稱（A–Z）';

  @override
  String get playlistSortUpdated => '最近更新';

  @override
  String get playlistSortTrackCount => '曲目最多';

  @override
  String get playlistPinAction => '釘選播放清單';

  @override
  String get playlistUnpinAction => '取消釘選';

  @override
  String get playlistDuplicateAction => '複製播放清單';

  @override
  String get playlistExportM3u8Action => '匯出為 M3U8';

  @override
  String get playlistExportJsonAction => '匯出為 JSON';

  @override
  String get playlistDeleteAction => '刪除播放清單';

  @override
  String get playlistEditAction => '編輯播放清單';

  @override
  String get playlistChangeArtworkAction => '自訂封面';

  @override
  String playlistDeleteConfirmBody(String name) {
    return '確定要刪除「$name」？曲目仍會保留在你的音樂庫中。';
  }

  @override
  String get playlistRemoveTrackAction => '從播放清單移除';

  @override
  String get playlistOfflineOnlyFilter => '僅限離線';

  @override
  String get libraryPlaylistsSection => '播放清單與智慧合輯';

  @override
  String get libraryTracksSection => '個人音樂庫曲目';

  @override
  String get libraryCollectionsAll => '所有收藏';

  @override
  String get librarySearchHint => '篩選音樂庫曲目…';

  @override
  String get librarySortPlayCount => '最常播放';

  @override
  String get libraryFilterOnline => '線上';

  @override
  String get libraryFilterDownloaded => '已下載';

  @override
  String get libraryFilterLocal => '本機';

  @override
  String get libraryTracksEmptyTitle => '你的音樂庫是空的';

  @override
  String get libraryTracksEmptySubtitle => '播放曲目、下載授權音訊或掃描本機音樂檔案，以建立你的音樂庫。';

  @override
  String get favoritesTabLocal => '本機';

  @override
  String get favoritesEmptyTitle => '這裡還沒有我的最愛';

  @override
  String get favoritesEmptySubtitle => '點選任何歌曲、本機曲目、演出者、專輯或播放清單上的愛心圖示即可收藏。';

  @override
  String get favoritesRemoveTooltip => '從我的最愛移除';

  @override
  String get historyTabTimeline => '時間軸';

  @override
  String get historyTabMostPlayed => '最常播放';

  @override
  String get historyEmptyTitle => '尚無收聽紀錄';

  @override
  String get historyEmptySubtitle => '你播放過的線上串流與本機曲目都會顯示在這裡。';

  @override
  String get historyMostPlayedEmptyTitle => '尚無播放次數紀錄';

  @override
  String get historyMostPlayedEmptySubtitle => '收聽超過 30 秒或半首曲目，即可建立最常播放排行榜。';

  @override
  String get historyRemoveEntryTooltip => '移除紀錄';

  @override
  String historyPlayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '播放 $count 次',
    );
    return '$_temp0';
  }

  @override
  String get localTabFolders => '資料夾';

  @override
  String get localTabRecentAndFav => '最近與最愛';

  @override
  String get localScanFolderAction => '掃描資料夾';

  @override
  String get localRescanAction => '重新掃描裝置';

  @override
  String get localSearchHint => '篩選本機歌曲、演出者、專輯…';

  @override
  String get localSortTitle => '標題';

  @override
  String get localSortArtist => '演出者';

  @override
  String get localSortAlbum => '專輯';

  @override
  String get localSortDuration => '時長';

  @override
  String get localSortDateAdded => '新增日期';

  @override
  String get localEmptyTitle => '未索引到本機音訊檔案';

  @override
  String get localEmptySubtitle => '授予音訊權限並重新掃描裝置，或手動選擇音樂資料夾。';

  @override
  String get localGrantAndScanAction => '授權並掃描';

  @override
  String get localOpenSettingsAction => '開啟應用程式設定';

  @override
  String localScanFoundCount(int count) {
    return '已索引 $count 個本機音訊檔案。';
  }

  @override
  String get localUnknownAlbum => '未知專輯';

  @override
  String get localRecentEmptyTitle => '尚無本機最近播放或最愛';

  @override
  String get localRecentEmptySubtitle => '播放或收藏本機曲目後即可在此檢視。';

  @override
  String get localFavoriteSongsHeading => '最愛的本機歌曲';

  @override
  String get downloadsAddUrlAction => '新增已授權 URL';

  @override
  String get downloadsStorageTitle => '離線下載儲存空間';

  @override
  String get downloadsEmptyTitle => '尚無離線下載';

  @override
  String get downloadsEmptySubtitle => '下載已授權的直連音訊檔案以供離線播放。線上目錄曲目僅限線上串流。';

  @override
  String get downloadsActiveSection => '進行中佇列';

  @override
  String get downloadsHistorySection => '已下載與紀錄';

  @override
  String get downloadsAuthorizedPolicyHint =>
      '僅允許已授權的直連、CC 或公有領域音訊 URL。僅限串流的目錄連結將被封鎖。';

  @override
  String get downloadsTrackTitleHint => '曲目標題（選填）';

  @override
  String get downloadsArtistHint => '演出者名稱（選填）';

  @override
  String get downloadsStatusPaused => '已暫停';

  @override
  String get downloadsStatusQueued => '排隊中';

  @override
  String get downloadsStatusFailed => '失敗';

  @override
  String get downloadsStatusCanceled => '已取消';

  @override
  String get downloadsResumeAction => '繼續';

  @override
  String get downloadsDownloadTrackAction => '下載離線播放';

  @override
  String downloadsQueuedFeedback(String title) {
    return '已將「$title」加入下載佇列。';
  }

  @override
  String get actionCancel => '取消';

  @override
  String get actionSave => '儲存';

  @override
  String get actionEdit => '編輯';

  @override
  String get actionDelete => '刪除';

  @override
  String get lyricsTitle => '歌詞';

  @override
  String get lyricsNoTrackSubtitle => '播放歌曲以檢視同步或靜態歌詞。';

  @override
  String get lyricsImportedSuccess => '已匯入自訂歌詞。';

  @override
  String get lyricsEmptyTitle => '找不到歌詞';

  @override
  String get lyricsEmptySubtitle => '匯入 .lrc / .txt 檔案或搜尋線上歌詞。';

  @override
  String get lyricsImportAction => '匯入 .lrc / .txt';

  @override
  String get lyricsSearchOnlineAction => '搜尋線上歌詞';

  @override
  String get lyricsCustomizeAction => '自訂歌詞';

  @override
  String lyricsOffsetLabel(int ms) {
    return '同步偏移 $ms ms';
  }

  @override
  String get lyricsFontSizeLabel => '字型大小';

  @override
  String get lyricsAlignmentLabel => '對齊方式';

  @override
  String get lyricsAlignCenter => '置中';

  @override
  String get lyricsAlignStart => '靠左';

  @override
  String get lyricsBackgroundLabel => '背景樣式';

  @override
  String get lyricsBgArtwork => '封面';

  @override
  String get lyricsBgTheme => '主題';

  @override
  String get lyricsBgAmoled => 'AMOLED';

  @override
  String get lyricsBgFrosted => '毛玻璃';

  @override
  String get equalizerTitle => '等化器與 DSP';

  @override
  String get equalizerSaveProfile => '儲存自訂設定檔';

  @override
  String get equalizerResetFlat => '重設為平坦';

  @override
  String get equalizerEnableTitle => '啟用音訊等化器';

  @override
  String equalizerEnabledSubtitle(String name) {
    return '目前設定檔：$name';
  }

  @override
  String get equalizerDisabledSubtitle => '音訊效果已略過';

  @override
  String get equalizerPresetsLabel => '預設與自訂設定檔';

  @override
  String equalizerProfileSaved(String name) {
    return '已儲存設定檔「$name」。';
  }

  @override
  String get equalizerBandsHeader => '10 段頻率曲線';

  @override
  String get equalizerEffectsHeader => '音場與音色';

  @override
  String get equalizerBassBoost => '低音增強';

  @override
  String get equalizerVirtualizer => '虛擬環繞';

  @override
  String get equalizerTreble => '高音調整';

  @override
  String get equalizerBalance => '音訊平衡';

  @override
  String get equalizerBalanceCenter => '置中';

  @override
  String get equalizerReplayGain => 'ReplayGain';

  @override
  String equalizerReplayGainTrackValue(String db) {
    return '目前曲目增益：$db dB';
  }

  @override
  String get equalizerReplayGainSubtitle => '自動套用曲目內嵌的響度標籤';

  @override
  String get equalizerPreampLabel => 'ReplayGain / 標準化前級增益';

  @override
  String equalizerAppliedGainLabel(String db) {
    return '已套用的響度調整：$db dB';
  }

  @override
  String get equalizerProfileNameHint => '設定檔名稱';

  @override
  String get radioTitle => '網路電台';

  @override
  String get radioAddStation => '新增電台';

  @override
  String get radioEditStation => '編輯電台';

  @override
  String get radioBrowseDirectory => '開啟電台目錄';

  @override
  String get radioImportPlaylist => '匯入 M3U / PLS';

  @override
  String get radioExportM3u => '匯出 M3U';

  @override
  String get radioLiveNowLabel => '直播中';

  @override
  String get radioSearchHint => '依名稱、分類或國家篩選電台…';

  @override
  String get radioNoMatchesTitle => '沒有符合的電台';

  @override
  String get radioNoMatchesSubtitle => '請嘗試清除搜尋字詞或分類篩選條件。';

  @override
  String get radioEmptyTitle => '尚無網路電台';

  @override
  String get radioEmptySubtitle => '新增 HTTP/HTTPS/HLS 直連串流、匯入 M3U/PLS，或瀏覽開放目錄。';

  @override
  String get radioClearFilters => '清除篩選條件';

  @override
  String get radioDeleteConfirmTitle => '移除電台？';

  @override
  String radioDeleteConfirmBody(String name) {
    return '從已儲存的網路電台中移除「$name」？';
  }

  @override
  String get radioCategoryAll => '全部';

  @override
  String get radioCategoryFavorites => '我的最愛';

  @override
  String get radioStationNameHint => '電台名稱';

  @override
  String get radioStationUrlHint => '串流 URL（http/https/hls）';

  @override
  String get radioStationCategoryHint => '分類（選填）';

  @override
  String get radioStationCountryHint => '國家/地區（選填）';

  @override
  String get radioStationArtworkHint => '封面 URL（選填）';

  @override
  String get radioInvalidUrlError => '請輸入有效的 HTTP 或 HTTPS URL。';

  @override
  String radioImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已匯入 $count 個電台。',
    );
    return '$_temp0';
  }

  @override
  String get radioImportFromFile => '選擇 .m3u / .m3u8 / .pls 檔案';

  @override
  String get radioImportUrlHint => '播放清單 URL（.m3u / .m3u8 / .pls）';

  @override
  String get radioImportFromUrlAction => '從 URL 匯入';

  @override
  String get radioDirectorySearchHint => '搜尋開放目錄電台…';

  @override
  String get radioSaveStationAction => '儲存電台';

  @override
  String radioStationSavedFeedback(String name) {
    return '已將「$name」儲存至網路電台。';
  }

  @override
  String get playerSleepTimer => '睡眠定時器';

  @override
  String get playerSleepTimerOff => '關閉';

  @override
  String playerSleepTimerMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String get playerSleepEndOfTrack => '目前曲目結束後停止';

  @override
  String get playerSleepActiveLabel => '睡眠定時器已啟用';

  @override
  String get settingsAutoplay => '自動播放相似歌曲';

  @override
  String get settingsAutoplaySubtitle => '佇列即將結束時自動加入相關曲目';

  @override
  String get commonLoadMore => '載入更多';

  @override
  String get settingsAutoSaveSessionLogs => '自動儲存工作階段紀錄';

  @override
  String get settingsAutoSaveSessionLogsSubtitle =>
      '每次工作階段結束後將已遮罩的偵錯紀錄儲存至 Download/Orbitune';

  @override
  String get settingsExportDebugLogs => '將偵錯紀錄儲存至下載資料夾';

  @override
  String get settingsExportDebugLogsSubtitle => '匯出已遮罩的播放與串流診斷紀錄';

  @override
  String get settingsShareDebugLogsAction => '分享';

  @override
  String feedbackDebugLogsSaved(String path) {
    return '偵錯紀錄已儲存至 $path。';
  }

  @override
  String get feedbackDebugLogsSaveFailed => '無法儲存偵錯紀錄。';

  @override
  String get homeTabForYou => '為你推薦';

  @override
  String get homeTabTrending => '熱門趨勢';

  @override
  String get homeTabReleases => '最新發行';

  @override
  String get homeTabMoods => '心情';

  @override
  String get homeQuickPicksTitle => '精選推薦';

  @override
  String get homeTabEmptyTitle => '這裡目前還沒有內容';

  @override
  String get homeTabEmptySubtitle => '下拉重新整理，或切換回「為你推薦」。';

  @override
  String get homeSeeAll => '查看全部';

  @override
  String get homePlayingResume => '繼續播放';
}

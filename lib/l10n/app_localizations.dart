import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// Application display title
  ///
  /// In en, this message translates to:
  /// **'Orbitune'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Free, open-source, zero-tracker music.'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navMenuSemantic.
  ///
  /// In en, this message translates to:
  /// **'Open navigation menu'**
  String get navMenuSemantic;

  /// No description provided for @drawerAudioSources.
  ///
  /// In en, this message translates to:
  /// **'Audio & Library'**
  String get drawerAudioSources;

  /// No description provided for @drawerRadio.
  ///
  /// In en, this message translates to:
  /// **'Internet Radio'**
  String get drawerRadio;

  /// No description provided for @drawerLocalMusic.
  ///
  /// In en, this message translates to:
  /// **'Local Music'**
  String get drawerLocalMusic;

  /// No description provided for @drawerDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get drawerDownloads;

  /// No description provided for @drawerFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get drawerFavorites;

  /// No description provided for @drawerHistory.
  ///
  /// In en, this message translates to:
  /// **'Listening History'**
  String get drawerHistory;

  /// No description provided for @drawerAudioAndApp.
  ///
  /// In en, this message translates to:
  /// **'Audio & App'**
  String get drawerAudioAndApp;

  /// No description provided for @drawerEqualizer.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get drawerEqualizer;

  /// No description provided for @drawerSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get drawerSettings;

  /// No description provided for @drawerAbout.
  ///
  /// In en, this message translates to:
  /// **'About Orbitune'**
  String get drawerAbout;

  /// No description provided for @drawerLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Licenses'**
  String get drawerLicenses;

  /// No description provided for @splashLoading.
  ///
  /// In en, this message translates to:
  /// **'Preparing your listening space…'**
  String get splashLoading;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingAllowPermissions.
  ///
  /// In en, this message translates to:
  /// **'Grant Audio & Notification Access'**
  String get onboardingAllowPermissions;

  /// No description provided for @onboardingPermissionsGranted.
  ///
  /// In en, this message translates to:
  /// **'Permissions enabled'**
  String get onboardingPermissionsGranted;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Stream & Listen Without Limits'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Discover trending tracks, explore charts and moods, or play your local audio files — completely free, open-source, and with zero accounts or API keys.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Engineered for Sound & Background Play'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Gapless transitions, crossfade mixing, synced lyrics, internet radio, and hardware-accelerated EQ built directly into Android media controls.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Private by Design, Yours Forever'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'Your playlists, play counts, and backups stay on your device in SQLite. Export or restore portable JSON backups anytime.'**
  String get onboardingBody3;

  /// No description provided for @phasePendingTitle.
  ///
  /// In en, this message translates to:
  /// **'{screenName}'**
  String phasePendingTitle(String screenName);

  /// No description provided for @phasePendingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ready in {phaseLabel}. Navigation, theme tokens, and adaptive layout are wired.'**
  String phasePendingSubtitle(String phaseLabel);

  /// No description provided for @phasePendingAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get phasePendingAction;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get settingsThemeMode;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark (Obsidian)'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeAmoled.
  ///
  /// In en, this message translates to:
  /// **'AMOLED Black'**
  String get settingsThemeAmoled;

  /// No description provided for @settingsDynamicColor.
  ///
  /// In en, this message translates to:
  /// **'Dynamic color'**
  String get settingsDynamicColor;

  /// No description provided for @settingsDynamicColorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adapt colors to your Android 12+ wallpaper'**
  String get settingsDynamicColorSubtitle;

  /// No description provided for @settingsThumbnailQuality.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail quality'**
  String get settingsThumbnailQuality;

  /// No description provided for @settingsThumbnailLow.
  ///
  /// In en, this message translates to:
  /// **'Low (Data saver)'**
  String get settingsThumbnailLow;

  /// No description provided for @settingsThumbnailMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get settingsThumbnailMedium;

  /// No description provided for @settingsThumbnailHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get settingsThumbnailHigh;

  /// No description provided for @settingsSectionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network & Streaming'**
  String get settingsSectionNetwork;

  /// No description provided for @settingsSectionDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsSectionDownloads;

  /// No description provided for @settingsSectionLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library & History'**
  String get settingsSectionLibrary;

  /// No description provided for @settingsSectionStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage & Cache'**
  String get settingsSectionStorage;

  /// No description provided for @settingsAppearanceSummary.
  ///
  /// In en, this message translates to:
  /// **'Theme, dynamic color, thumbnail quality, language'**
  String get settingsAppearanceSummary;

  /// No description provided for @settingsPlaybackSummary.
  ///
  /// In en, this message translates to:
  /// **'Audio quality, gapless, crossfade, equalizer'**
  String get settingsPlaybackSummary;

  /// No description provided for @settingsNetworkSummary.
  ///
  /// In en, this message translates to:
  /// **'Streaming network mode and buffer profile'**
  String get settingsNetworkSummary;

  /// No description provided for @settingsDownloadsSummary.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi preference and download folder'**
  String get settingsDownloadsSummary;

  /// No description provided for @settingsLibrarySummary.
  ///
  /// In en, this message translates to:
  /// **'Clear playback and search history'**
  String get settingsLibrarySummary;

  /// No description provided for @settingsStorageSummary.
  ///
  /// In en, this message translates to:
  /// **'Cache management, JSON backup, reset'**
  String get settingsStorageSummary;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageEs.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get settingsLanguageEs;

  /// No description provided for @settingsLanguageZh.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageZh;

  /// No description provided for @settingsLanguageZhHant.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get settingsLanguageZhHant;

  /// No description provided for @settingsSectionPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback & Audio'**
  String get settingsSectionPlayback;

  /// No description provided for @settingsAudioQuality.
  ///
  /// In en, this message translates to:
  /// **'Streaming audio quality'**
  String get settingsAudioQuality;

  /// No description provided for @settingsQualityLow.
  ///
  /// In en, this message translates to:
  /// **'Low (Data Saver)'**
  String get settingsQualityLow;

  /// No description provided for @settingsQualityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get settingsQualityMedium;

  /// No description provided for @settingsQualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get settingsQualityHigh;

  /// No description provided for @settingsQualityLossless.
  ///
  /// In en, this message translates to:
  /// **'Best / Lossless'**
  String get settingsQualityLossless;

  /// No description provided for @settingsGapless.
  ///
  /// In en, this message translates to:
  /// **'Gapless playback'**
  String get settingsGapless;

  /// No description provided for @settingsGaplessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play consecutive tracks without silence'**
  String get settingsGaplessSubtitle;

  /// No description provided for @settingsCrossfade.
  ///
  /// In en, this message translates to:
  /// **'Crossfade duration'**
  String get settingsCrossfade;

  /// No description provided for @settingsCrossfadeValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =0{Off (Gapless)} one{1 second} other{{seconds} seconds}}'**
  String settingsCrossfadeValue(int seconds);

  /// No description provided for @settingsVolumeNormalization.
  ///
  /// In en, this message translates to:
  /// **'Volume normalization'**
  String get settingsVolumeNormalization;

  /// No description provided for @settingsVolumeNormalizationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Balance loudness across tracks and ReplayGain tags'**
  String get settingsVolumeNormalizationSubtitle;

  /// No description provided for @settingsEqualizerLink.
  ///
  /// In en, this message translates to:
  /// **'Equalizer & sound effects'**
  String get settingsEqualizerLink;

  /// No description provided for @settingsEqualizerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-band EQ, bass boost, virtualizer, and custom profiles'**
  String get settingsEqualizerSubtitle;

  /// No description provided for @settingsSectionStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming & Downloads'**
  String get settingsSectionStreaming;

  /// No description provided for @settingsNetworkMode.
  ///
  /// In en, this message translates to:
  /// **'Streaming network mode'**
  String get settingsNetworkMode;

  /// No description provided for @settingsNetworkAll.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi & Mobile data'**
  String get settingsNetworkAll;

  /// No description provided for @settingsNetworkWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only'**
  String get settingsNetworkWifiOnly;

  /// No description provided for @settingsNetworkDataSaver.
  ///
  /// In en, this message translates to:
  /// **'Data-saving mode'**
  String get settingsNetworkDataSaver;

  /// No description provided for @settingsBufferProfile.
  ///
  /// In en, this message translates to:
  /// **'Buffer size profile'**
  String get settingsBufferProfile;

  /// No description provided for @settingsBufferLow.
  ///
  /// In en, this message translates to:
  /// **'Low latency'**
  String get settingsBufferLow;

  /// No description provided for @settingsBufferBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get settingsBufferBalanced;

  /// No description provided for @settingsBufferHigh.
  ///
  /// In en, this message translates to:
  /// **'High stability'**
  String get settingsBufferHigh;

  /// No description provided for @settingsDownloadWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Download on Wi-Fi only'**
  String get settingsDownloadWifiOnly;

  /// No description provided for @settingsDownloadWifiOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pause authorized downloads on metered connections'**
  String get settingsDownloadWifiOnlySubtitle;

  /// No description provided for @settingsDownloadLocation.
  ///
  /// In en, this message translates to:
  /// **'Download location'**
  String get settingsDownloadLocation;

  /// No description provided for @settingsDownloadLocationDefault.
  ///
  /// In en, this message translates to:
  /// **'App music folder (default)'**
  String get settingsDownloadLocationDefault;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Playback notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show media controls on lock screen and shade'**
  String get settingsNotificationsSubtitle;

  /// No description provided for @settingsBackgroundPlay.
  ///
  /// In en, this message translates to:
  /// **'Background playback'**
  String get settingsBackgroundPlay;

  /// No description provided for @settingsBackgroundPlaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep playing when the screen turns off or app minimizes'**
  String get settingsBackgroundPlaySubtitle;

  /// No description provided for @settingsSectionData.
  ///
  /// In en, this message translates to:
  /// **'Data, Cache & Backup'**
  String get settingsSectionData;

  /// No description provided for @settingsExportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export JSON backup'**
  String get settingsExportBackup;

  /// No description provided for @settingsExportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save playlists, favorites, history, and settings'**
  String get settingsExportBackupSubtitle;

  /// No description provided for @settingsImportBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore JSON backup'**
  String get settingsImportBackup;

  /// No description provided for @settingsImportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import an Orbitune backup file'**
  String get settingsImportBackupSubtitle;

  /// No description provided for @settingsClearPlaybackHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear playback history'**
  String get settingsClearPlaybackHistory;

  /// No description provided for @settingsClearPlaybackHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove played track logs and reset play counts'**
  String get settingsClearPlaybackHistorySubtitle;

  /// No description provided for @settingsClearSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get settingsClearSearchHistory;

  /// No description provided for @settingsClearSearchHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Delete saved recent search queries'**
  String get settingsClearSearchHistorySubtitle;

  /// No description provided for @settingsClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get settingsClearCache;

  /// No description provided for @settingsClearCacheSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Free cached artwork and temporary stream metadata'**
  String get settingsClearCacheSubtitle;

  /// No description provided for @settingsResetSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset application settings'**
  String get settingsResetSettings;

  /// No description provided for @settingsResetSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore all preferences to factory defaults'**
  String get settingsResetSettingsSubtitle;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About & Legal'**
  String get settingsSectionAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({buildNumber})'**
  String settingsVersion(String version, String buildNumber);

  /// No description provided for @dialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// No description provided for @dialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dialogConfirm;

  /// No description provided for @dialogClearPlaybackTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear playback history?'**
  String get dialogClearPlaybackTitle;

  /// No description provided for @dialogClearPlaybackBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes all listening history entries and resets play counts in your local database.'**
  String get dialogClearPlaybackBody;

  /// No description provided for @dialogClearSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear search history?'**
  String get dialogClearSearchTitle;

  /// No description provided for @dialogClearSearchBody.
  ///
  /// In en, this message translates to:
  /// **'All recent search queries stored locally will be deleted.'**
  String get dialogClearSearchBody;

  /// No description provided for @dialogResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset application settings?'**
  String get dialogResetTitle;

  /// No description provided for @dialogResetBody.
  ///
  /// In en, this message translates to:
  /// **'All theme, audio, streaming, and language preferences will return to defaults.'**
  String get dialogResetBody;

  /// No description provided for @feedbackPlaybackCleared.
  ///
  /// In en, this message translates to:
  /// **'Playback history cleared.'**
  String get feedbackPlaybackCleared;

  /// No description provided for @feedbackSearchCleared.
  ///
  /// In en, this message translates to:
  /// **'Search history cleared.'**
  String get feedbackSearchCleared;

  /// No description provided for @feedbackCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Image and temporary caches cleared.'**
  String get feedbackCacheCleared;

  /// No description provided for @feedbackSettingsReset.
  ///
  /// In en, this message translates to:
  /// **'Application settings restored to defaults.'**
  String get feedbackSettingsReset;

  /// No description provided for @feedbackBackupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup ready ({count} bytes).'**
  String feedbackBackupExported(int count);

  /// No description provided for @feedbackBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored successfully.'**
  String get feedbackBackupRestored;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Orbitune'**
  String get aboutTitle;

  /// No description provided for @aboutOpenSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'100% Free & Open Source (GPL-3.0)'**
  String get aboutOpenSourceTitle;

  /// No description provided for @aboutOpenSourceBody.
  ///
  /// In en, this message translates to:
  /// **'Orbitune contains no ads, no subscriptions, no user accounts, no proprietary backend, no Firebase, and no hidden API keys.'**
  String get aboutOpenSourceBody;

  /// No description provided for @aboutTechStackTitle.
  ///
  /// In en, this message translates to:
  /// **'Architecture & Craft'**
  String get aboutTechStackTitle;

  /// No description provided for @aboutTechStackBody.
  ///
  /// In en, this message translates to:
  /// **'Built with Flutter, Dart, Riverpod, Clean Architecture + MVVM, SQLite local persistence, and Material 3 Expressive design.'**
  String get aboutTechStackBody;

  /// No description provided for @aboutLicensesButton.
  ///
  /// In en, this message translates to:
  /// **'View Open-Source Licenses'**
  String get aboutLicensesButton;

  /// No description provided for @licensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Licenses'**
  String get licensesTitle;

  /// No description provided for @licensesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter packages or licenses…'**
  String get licensesSearchHint;

  /// No description provided for @licensesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching license entries found.'**
  String get licensesEmpty;

  /// No description provided for @licensesHeaderNotice.
  ///
  /// In en, this message translates to:
  /// **'Orbitune is licensed under GPL-3.0. Bundled fonts (Space Grotesk & Inter) are licensed under SIL OFL 1.1.'**
  String get licensesHeaderNotice;

  /// No description provided for @errorRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get errorRetry;

  /// No description provided for @screenNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get screenNowPlaying;

  /// No description provided for @screenQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get screenQueue;

  /// No description provided for @screenSongDetails.
  ///
  /// In en, this message translates to:
  /// **'Song Details'**
  String get screenSongDetails;

  /// No description provided for @screenArtistDetails.
  ///
  /// In en, this message translates to:
  /// **'Artist Details'**
  String get screenArtistDetails;

  /// No description provided for @screenAlbumDetails.
  ///
  /// In en, this message translates to:
  /// **'Album Details'**
  String get screenAlbumDetails;

  /// No description provided for @screenPlaylistDetails.
  ///
  /// In en, this message translates to:
  /// **'Playlist Details'**
  String get screenPlaylistDetails;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @playerNext.
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get playerNext;

  /// No description provided for @playerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous track'**
  String get playerPrevious;

  /// No description provided for @playerSeekForward.
  ///
  /// In en, this message translates to:
  /// **'Seek forward 10 seconds'**
  String get playerSeekForward;

  /// No description provided for @playerSeekBackward.
  ///
  /// In en, this message translates to:
  /// **'Seek backward 10 seconds'**
  String get playerSeekBackward;

  /// No description provided for @playerShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get playerShuffle;

  /// No description provided for @playerRepeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get playerRepeatOff;

  /// No description provided for @playerRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get playerRepeatAll;

  /// No description provided for @playerRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get playerRepeatOne;

  /// No description provided for @playerFavorite.
  ///
  /// In en, this message translates to:
  /// **'Toggle favorite'**
  String get playerFavorite;

  /// No description provided for @playerSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playerSpeed;

  /// No description provided for @playerSpeedValue.
  ///
  /// In en, this message translates to:
  /// **'{speed}x'**
  String playerSpeedValue(String speed);

  /// No description provided for @playerLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get playerLyrics;

  /// No description provided for @playerQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get playerQueue;

  /// No description provided for @playerEqualizer.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get playerEqualizer;

  /// No description provided for @playerBuffering.
  ///
  /// In en, this message translates to:
  /// **'Buffering…'**
  String get playerBuffering;

  /// No description provided for @playerReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting ({attempt}/3)…'**
  String playerReconnecting(int attempt);

  /// No description provided for @playerNothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get playerNothingPlaying;

  /// No description provided for @playerLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get playerLiveBadge;

  /// No description provided for @playerClose.
  ///
  /// In en, this message translates to:
  /// **'Collapse player'**
  String get playerClose;

  /// No description provided for @playerSongDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'View song details'**
  String get playerSongDetailsAction;

  /// No description provided for @queueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your queue is empty'**
  String get queueEmptyTitle;

  /// No description provided for @queueEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play a track, album, or radio station to build your listening queue.'**
  String get queueEmptySubtitle;

  /// No description provided for @queueUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up Next'**
  String get queueUpNext;

  /// No description provided for @queueNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get queueNowPlaying;

  /// No description provided for @queueClear.
  ///
  /// In en, this message translates to:
  /// **'Clear queue'**
  String get queueClear;

  /// No description provided for @queueClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear playback queue?'**
  String get queueClearConfirmTitle;

  /// No description provided for @queueClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Playback will stop and all queued tracks will be removed.'**
  String get queueClearConfirmBody;

  /// No description provided for @queueSaveAsPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Save as playlist'**
  String get queueSaveAsPlaylist;

  /// No description provided for @queuePlaylistNameHint.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get queuePlaylistNameHint;

  /// No description provided for @queueSavedPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Saved queue as \"{name}\".'**
  String queueSavedPlaylist(String name);

  /// No description provided for @queuePlayNextAction.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get queuePlayNextAction;

  /// No description provided for @queueRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get queueRemoveAction;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeCustomizeSections.
  ///
  /// In en, this message translates to:
  /// **'Customize Home'**
  String get homeCustomizeSections;

  /// No description provided for @homeCustomizeHint.
  ///
  /// In en, this message translates to:
  /// **'Show, hide, or drag sections to personalize your Home feed.'**
  String get homeCustomizeHint;

  /// No description provided for @homeResetSections.
  ///
  /// In en, this message translates to:
  /// **'Reset layout'**
  String get homeResetSections;

  /// No description provided for @homeOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode — Showing local & cached music'**
  String get homeOfflineBanner;

  /// No description provided for @homeStaleBadge.
  ///
  /// In en, this message translates to:
  /// **'Updated earlier'**
  String get homeStaleBadge;

  /// No description provided for @homeSectionContinueListening.
  ///
  /// In en, this message translates to:
  /// **'Continue Listening'**
  String get homeSectionContinueListening;

  /// No description provided for @homeSectionRecentlyPlayed.
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get homeSectionRecentlyPlayed;

  /// No description provided for @homeSectionQuickFavorites.
  ///
  /// In en, this message translates to:
  /// **'Quick Favorites'**
  String get homeSectionQuickFavorites;

  /// No description provided for @homeSectionDailyDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Daily Music Discovery'**
  String get homeSectionDailyDiscovery;

  /// No description provided for @homeSectionRecentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently Added'**
  String get homeSectionRecentlyAdded;

  /// No description provided for @homeSectionTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending Music'**
  String get homeSectionTrending;

  /// No description provided for @homeSectionPopularSongs.
  ///
  /// In en, this message translates to:
  /// **'Popular Songs'**
  String get homeSectionPopularSongs;

  /// No description provided for @homeSectionPopularAlbums.
  ///
  /// In en, this message translates to:
  /// **'Popular Albums'**
  String get homeSectionPopularAlbums;

  /// No description provided for @homeSectionPopularArtists.
  ///
  /// In en, this message translates to:
  /// **'Popular Artists'**
  String get homeSectionPopularArtists;

  /// No description provided for @homeSectionNewReleases.
  ///
  /// In en, this message translates to:
  /// **'New Releases'**
  String get homeSectionNewReleases;

  /// No description provided for @homeSectionRecommendedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Recommended Playlists'**
  String get homeSectionRecommendedPlaylists;

  /// No description provided for @homeSectionSuggestedMusic.
  ///
  /// In en, this message translates to:
  /// **'Suggested Music'**
  String get homeSectionSuggestedMusic;

  /// No description provided for @homeSectionChartsPreview.
  ///
  /// In en, this message translates to:
  /// **'Music Charts'**
  String get homeSectionChartsPreview;

  /// No description provided for @homeSectionGenresAndMoods.
  ///
  /// In en, this message translates to:
  /// **'Genres & Moods'**
  String get homeSectionGenresAndMoods;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your listening space is ready'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Search Orbitune or open Explore to start discovering tracks and building your personal feed.'**
  String get homeEmptySubtitle;

  /// No description provided for @homeOpenExplore.
  ///
  /// In en, this message translates to:
  /// **'Open Explore'**
  String get homeOpenExplore;

  /// No description provided for @exploreTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// No description provided for @exploreCharts.
  ///
  /// In en, this message translates to:
  /// **'Music Charts'**
  String get exploreCharts;

  /// No description provided for @exploreTopSongs.
  ///
  /// In en, this message translates to:
  /// **'Popular Songs'**
  String get exploreTopSongs;

  /// No description provided for @exploreTopVideos.
  ///
  /// In en, this message translates to:
  /// **'Trending Videos'**
  String get exploreTopVideos;

  /// No description provided for @exploreTopArtists.
  ///
  /// In en, this message translates to:
  /// **'Popular Artists'**
  String get exploreTopArtists;

  /// No description provided for @exploreNewReleases.
  ///
  /// In en, this message translates to:
  /// **'New Releases'**
  String get exploreNewReleases;

  /// No description provided for @exploreGenres.
  ///
  /// In en, this message translates to:
  /// **'Browse by Genre'**
  String get exploreGenres;

  /// No description provided for @exploreMoods.
  ///
  /// In en, this message translates to:
  /// **'Browse by Mood'**
  String get exploreMoods;

  /// No description provided for @exploreCategoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No playlists available for this category right now.'**
  String get exploreCategoryEmpty;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists, albums…'**
  String get searchHint;

  /// No description provided for @searchRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecentTitle;

  /// No description provided for @searchClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get searchClearHistory;

  /// No description provided for @searchSuggestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get searchSuggestionsTitle;

  /// No description provided for @searchUrlDetectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Orbitune stream link detected'**
  String get searchUrlDetectedTitle;

  /// No description provided for @searchUrlOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get searchUrlOpenAction;

  /// No description provided for @searchOpenUrlAction.
  ///
  /// In en, this message translates to:
  /// **'Open streaming link'**
  String get searchOpenUrlAction;

  /// No description provided for @searchUrlDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Streaming URL'**
  String get searchUrlDialogTitle;

  /// No description provided for @searchUrlDialogHint.
  ///
  /// In en, this message translates to:
  /// **'https://orbitune.app/watch?v=... or track link'**
  String get searchUrlDialogHint;

  /// No description provided for @searchUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Orbitune or supported streaming link.'**
  String get searchUrlInvalid;

  /// No description provided for @searchBrowseGenresTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse by Genre'**
  String get searchBrowseGenresTitle;

  /// No description provided for @searchResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Results for \"{query}\"'**
  String searchResultsTitle(String query);

  /// No description provided for @searchFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchFilterAll;

  /// No description provided for @searchFilterSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get searchFilterSongs;

  /// No description provided for @searchFilterArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get searchFilterArtists;

  /// No description provided for @searchFilterAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get searchFilterAlbums;

  /// No description provided for @searchFilterPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get searchFilterPlaylists;

  /// No description provided for @searchFilterVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get searchFilterVideos;

  /// No description provided for @searchScopeKeyword.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get searchScopeKeyword;

  /// No description provided for @searchScopeGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get searchScopeGenre;

  /// No description provided for @searchScopeArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get searchScopeArtist;

  /// No description provided for @searchScopeAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get searchScopeAlbum;

  /// No description provided for @searchSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get searchSortLabel;

  /// No description provided for @searchSortRelevance.
  ///
  /// In en, this message translates to:
  /// **'Relevance'**
  String get searchSortRelevance;

  /// No description provided for @searchSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get searchSortTitle;

  /// No description provided for @searchSortArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist (A–Z)'**
  String get searchSortArtist;

  /// No description provided for @searchSortDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get searchSortDuration;

  /// No description provided for @searchNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching music found'**
  String get searchNoMatchesTitle;

  /// No description provided for @searchNoMatchesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try broader keywords or clear your active search filters.'**
  String get searchNoMatchesSubtitle;

  /// No description provided for @searchClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get searchClearFilters;

  /// No description provided for @detailsPlayAll.
  ///
  /// In en, this message translates to:
  /// **'Play all'**
  String get detailsPlayAll;

  /// No description provided for @detailsShufflePlay.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get detailsShufflePlay;

  /// No description provided for @detailsQueueAll.
  ///
  /// In en, this message translates to:
  /// **'Queue all'**
  String get detailsQueueAll;

  /// No description provided for @detailsFollowArtist.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get detailsFollowArtist;

  /// No description provided for @detailsFollowingArtist.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get detailsFollowingArtist;

  /// No description provided for @detailsShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get detailsShare;

  /// No description provided for @detailsRelatedSongs.
  ///
  /// In en, this message translates to:
  /// **'Related songs'**
  String get detailsRelatedSongs;

  /// No description provided for @detailsTopSongs.
  ///
  /// In en, this message translates to:
  /// **'Top songs'**
  String get detailsTopSongs;

  /// No description provided for @detailsAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get detailsAlbums;

  /// No description provided for @detailsSingles.
  ///
  /// In en, this message translates to:
  /// **'Singles & EPs'**
  String get detailsSingles;

  /// No description provided for @detailsVideos.
  ///
  /// In en, this message translates to:
  /// **'Music videos'**
  String get detailsVideos;

  /// No description provided for @detailsFeaturedOn.
  ///
  /// In en, this message translates to:
  /// **'Featured on'**
  String get detailsFeaturedOn;

  /// No description provided for @detailsSimilarArtists.
  ///
  /// In en, this message translates to:
  /// **'Similar artists'**
  String get detailsSimilarArtists;

  /// No description provided for @detailsTracksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tracks} one{1 track} other{{count} tracks}}'**
  String detailsTracksCount(int count);

  /// No description provided for @detailsStreamingOnlyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Streaming only — downloads disabled per source policy'**
  String get detailsStreamingOnlyPolicy;

  /// No description provided for @detailsStreamingOnlyDownloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Downloads disabled (Streaming only)'**
  String get detailsStreamingOnlyDownloadLabel;

  /// No description provided for @detailsDescriptionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No description provided for this release.'**
  String get detailsDescriptionEmpty;

  /// No description provided for @detailsAddedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added \"{title}\" to queue.'**
  String detailsAddedToQueue(String title);

  /// No description provided for @detailsPlayingNext.
  ///
  /// In en, this message translates to:
  /// **'Playing \"{title}\" next.'**
  String detailsPlayingNext(String title);

  /// No description provided for @detailsOpenArtist.
  ///
  /// In en, this message translates to:
  /// **'Open artist'**
  String get detailsOpenArtist;

  /// No description provided for @detailsOpenAlbum.
  ///
  /// In en, this message translates to:
  /// **'Open album'**
  String get detailsOpenAlbum;

  /// No description provided for @playlistAddToTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get playlistAddToTitle;

  /// No description provided for @playlistCreateAction.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistCreateAction;

  /// No description provided for @playlistCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create playlist'**
  String get playlistCreateTitle;

  /// No description provided for @playlistCreateSmartAction.
  ///
  /// In en, this message translates to:
  /// **'Create smart playlist'**
  String get playlistCreateSmartAction;

  /// No description provided for @playlistSmartRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Smart playlist rule'**
  String get playlistSmartRuleLabel;

  /// No description provided for @playlistImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import playlist (M3U8 / JSON)'**
  String get playlistImportAction;

  /// No description provided for @playlistBackupAction.
  ///
  /// In en, this message translates to:
  /// **'Backup all playlists'**
  String get playlistBackupAction;

  /// No description provided for @playlistRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore playlists backup'**
  String get playlistRestoreAction;

  /// No description provided for @playlistNoneEditableTitle.
  ///
  /// In en, this message translates to:
  /// **'No custom playlists yet'**
  String get playlistNoneEditableTitle;

  /// No description provided for @playlistNoneEditableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a playlist to organize your favorite tracks and local songs.'**
  String get playlistNoneEditableSubtitle;

  /// No description provided for @playlistAddedTrackFeedback.
  ///
  /// In en, this message translates to:
  /// **'Added to \"{name}\".'**
  String playlistAddedTrackFeedback(String name);

  /// No description provided for @playlistImportedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Imported playlist \"{name}\".'**
  String playlistImportedFeedback(String name);

  /// No description provided for @playlistRestoredFeedback.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} playlists.'**
  String playlistRestoredFeedback(int count);

  /// No description provided for @playlistDuplicatedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Duplicated \"{name}\".'**
  String playlistDuplicatedFeedback(String name);

  /// No description provided for @playlistDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get playlistDescriptionHint;

  /// No description provided for @playlistCollectionHint.
  ///
  /// In en, this message translates to:
  /// **'Collection tag (e.g. Focus, Workout)'**
  String get playlistCollectionHint;

  /// No description provided for @playlistSortPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned first'**
  String get playlistSortPinned;

  /// No description provided for @playlistSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently created'**
  String get playlistSortRecent;

  /// No description provided for @playlistSortName.
  ///
  /// In en, this message translates to:
  /// **'Name (A–Z)'**
  String get playlistSortName;

  /// No description provided for @playlistSortUpdated.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get playlistSortUpdated;

  /// No description provided for @playlistSortTrackCount.
  ///
  /// In en, this message translates to:
  /// **'Most tracks'**
  String get playlistSortTrackCount;

  /// No description provided for @playlistPinAction.
  ///
  /// In en, this message translates to:
  /// **'Pin playlist'**
  String get playlistPinAction;

  /// No description provided for @playlistUnpinAction.
  ///
  /// In en, this message translates to:
  /// **'Unpin playlist'**
  String get playlistUnpinAction;

  /// No description provided for @playlistDuplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate playlist'**
  String get playlistDuplicateAction;

  /// No description provided for @playlistExportM3u8Action.
  ///
  /// In en, this message translates to:
  /// **'Export as M3U8'**
  String get playlistExportM3u8Action;

  /// No description provided for @playlistExportJsonAction.
  ///
  /// In en, this message translates to:
  /// **'Export as JSON'**
  String get playlistExportJsonAction;

  /// No description provided for @playlistDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get playlistDeleteAction;

  /// No description provided for @playlistEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit playlist'**
  String get playlistEditAction;

  /// No description provided for @playlistChangeArtworkAction.
  ///
  /// In en, this message translates to:
  /// **'Custom artwork'**
  String get playlistChangeArtworkAction;

  /// No description provided for @playlistDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Tracks remain in your library.'**
  String playlistDeleteConfirmBody(String name);

  /// No description provided for @playlistRemoveTrackAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get playlistRemoveTrackAction;

  /// No description provided for @playlistOfflineOnlyFilter.
  ///
  /// In en, this message translates to:
  /// **'Offline only'**
  String get playlistOfflineOnlyFilter;

  /// No description provided for @libraryPlaylistsSection.
  ///
  /// In en, this message translates to:
  /// **'Playlists & Smart Mixes'**
  String get libraryPlaylistsSection;

  /// No description provided for @libraryTracksSection.
  ///
  /// In en, this message translates to:
  /// **'Personal Library Tracks'**
  String get libraryTracksSection;

  /// No description provided for @libraryCollectionsAll.
  ///
  /// In en, this message translates to:
  /// **'All collections'**
  String get libraryCollectionsAll;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter your library tracks…'**
  String get librarySearchHint;

  /// No description provided for @librarySortPlayCount.
  ///
  /// In en, this message translates to:
  /// **'Most played'**
  String get librarySortPlayCount;

  /// No description provided for @libraryFilterOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get libraryFilterOnline;

  /// No description provided for @libraryFilterDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get libraryFilterDownloaded;

  /// No description provided for @libraryFilterLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get libraryFilterLocal;

  /// No description provided for @libraryTracksEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get libraryTracksEmptyTitle;

  /// No description provided for @libraryTracksEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play tracks, download authorized audio, or scan local music files to build your library.'**
  String get libraryTracksEmptySubtitle;

  /// No description provided for @favoritesTabLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get favoritesTabLocal;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites here yet'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart icon on any song, local track, artist, album, or playlist to save it here.'**
  String get favoritesEmptySubtitle;

  /// No description provided for @favoritesRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get favoritesRemoveTooltip;

  /// No description provided for @historyTabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get historyTabTimeline;

  /// No description provided for @historyTabMostPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most Played'**
  String get historyTabMostPlayed;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No listening history yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tracks you play across online streams and local storage will appear here.'**
  String get historyEmptySubtitle;

  /// No description provided for @historyMostPlayedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No play counts recorded yet'**
  String get historyMostPlayedEmptyTitle;

  /// No description provided for @historyMostPlayedEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen past 30 seconds or half a track to build your most played ranking.'**
  String get historyMostPlayedEmptySubtitle;

  /// No description provided for @historyRemoveEntryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get historyRemoveEntryTooltip;

  /// No description provided for @historyPlayCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 play} other{{count} plays}}'**
  String historyPlayCountLabel(int count);

  /// No description provided for @localTabFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get localTabFolders;

  /// No description provided for @localTabRecentAndFav.
  ///
  /// In en, this message translates to:
  /// **'Recent & Fav'**
  String get localTabRecentAndFav;

  /// No description provided for @localScanFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Scan folder'**
  String get localScanFolderAction;

  /// No description provided for @localRescanAction.
  ///
  /// In en, this message translates to:
  /// **'Rescan device'**
  String get localRescanAction;

  /// No description provided for @localSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter local songs, artists, albums…'**
  String get localSearchHint;

  /// No description provided for @localSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get localSortTitle;

  /// No description provided for @localSortArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get localSortArtist;

  /// No description provided for @localSortAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get localSortAlbum;

  /// No description provided for @localSortDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get localSortDuration;

  /// No description provided for @localSortDateAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get localSortDateAdded;

  /// No description provided for @localEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No local audio files indexed'**
  String get localEmptyTitle;

  /// No description provided for @localEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grant audio permission and rescan your device or pick a music folder.'**
  String get localEmptySubtitle;

  /// No description provided for @localGrantAndScanAction.
  ///
  /// In en, this message translates to:
  /// **'Grant & scan'**
  String get localGrantAndScanAction;

  /// No description provided for @localOpenSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get localOpenSettingsAction;

  /// No description provided for @localScanFoundCount.
  ///
  /// In en, this message translates to:
  /// **'Indexed {count} local audio files.'**
  String localScanFoundCount(int count);

  /// No description provided for @localUnknownAlbum.
  ///
  /// In en, this message translates to:
  /// **'Unknown Album'**
  String get localUnknownAlbum;

  /// No description provided for @localRecentEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No local recents or favorites yet'**
  String get localRecentEmptyTitle;

  /// No description provided for @localRecentEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play or favorite local tracks to see them here.'**
  String get localRecentEmptySubtitle;

  /// No description provided for @localFavoriteSongsHeading.
  ///
  /// In en, this message translates to:
  /// **'Favorite Local Songs'**
  String get localFavoriteSongsHeading;

  /// No description provided for @downloadsAddUrlAction.
  ///
  /// In en, this message translates to:
  /// **'Add authorized URL'**
  String get downloadsAddUrlAction;

  /// No description provided for @downloadsStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Download Storage'**
  String get downloadsStorageTitle;

  /// No description provided for @downloadsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No offline downloads yet'**
  String get downloadsEmptyTitle;

  /// No description provided for @downloadsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download authorized direct audio files for offline playback. Online catalog tracks remain streaming-only.'**
  String get downloadsEmptySubtitle;

  /// No description provided for @downloadsActiveSection.
  ///
  /// In en, this message translates to:
  /// **'Active Queue'**
  String get downloadsActiveSection;

  /// No description provided for @downloadsHistorySection.
  ///
  /// In en, this message translates to:
  /// **'Downloaded & History'**
  String get downloadsHistorySection;

  /// No description provided for @downloadsAuthorizedPolicyHint.
  ///
  /// In en, this message translates to:
  /// **'Only authorized direct/CC/public-domain audio URLs are permitted. Streaming-only catalog links are blocked.'**
  String get downloadsAuthorizedPolicyHint;

  /// No description provided for @downloadsTrackTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Track title (optional)'**
  String get downloadsTrackTitleHint;

  /// No description provided for @downloadsArtistHint.
  ///
  /// In en, this message translates to:
  /// **'Artist name (optional)'**
  String get downloadsArtistHint;

  /// No description provided for @downloadsStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get downloadsStatusPaused;

  /// No description provided for @downloadsStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get downloadsStatusQueued;

  /// No description provided for @downloadsStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get downloadsStatusFailed;

  /// No description provided for @downloadsStatusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get downloadsStatusCanceled;

  /// No description provided for @downloadsResumeAction.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get downloadsResumeAction;

  /// No description provided for @downloadsDownloadTrackAction.
  ///
  /// In en, this message translates to:
  /// **'Download offline'**
  String get downloadsDownloadTrackAction;

  /// No description provided for @downloadsQueuedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Queued \"{title}\" for download.'**
  String downloadsQueuedFeedback(String title);

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @lyricsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyricsTitle;

  /// No description provided for @lyricsNoTrackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play a song to view synchronized or static lyrics.'**
  String get lyricsNoTrackSubtitle;

  /// No description provided for @lyricsImportedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Custom lyrics imported.'**
  String get lyricsImportedSuccess;

  /// No description provided for @lyricsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No lyrics found'**
  String get lyricsEmptyTitle;

  /// No description provided for @lyricsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import an .lrc / .txt file or search online lyrics.'**
  String get lyricsEmptySubtitle;

  /// No description provided for @lyricsImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import .lrc / .txt'**
  String get lyricsImportAction;

  /// No description provided for @lyricsSearchOnlineAction.
  ///
  /// In en, this message translates to:
  /// **'Search online lyrics'**
  String get lyricsSearchOnlineAction;

  /// No description provided for @lyricsCustomizeAction.
  ///
  /// In en, this message translates to:
  /// **'Customize lyrics'**
  String get lyricsCustomizeAction;

  /// No description provided for @lyricsOffsetLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync {ms} ms'**
  String lyricsOffsetLabel(int ms);

  /// No description provided for @lyricsFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get lyricsFontSizeLabel;

  /// No description provided for @lyricsAlignmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Alignment'**
  String get lyricsAlignmentLabel;

  /// No description provided for @lyricsAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Centered'**
  String get lyricsAlignCenter;

  /// No description provided for @lyricsAlignStart.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get lyricsAlignStart;

  /// No description provided for @lyricsBackgroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get lyricsBackgroundLabel;

  /// No description provided for @lyricsBgArtwork.
  ///
  /// In en, this message translates to:
  /// **'Artwork'**
  String get lyricsBgArtwork;

  /// No description provided for @lyricsBgTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get lyricsBgTheme;

  /// No description provided for @lyricsBgAmoled.
  ///
  /// In en, this message translates to:
  /// **'AMOLED'**
  String get lyricsBgAmoled;

  /// No description provided for @lyricsBgFrosted.
  ///
  /// In en, this message translates to:
  /// **'Frosted'**
  String get lyricsBgFrosted;

  /// No description provided for @equalizerTitle.
  ///
  /// In en, this message translates to:
  /// **'Equalizer & DSP'**
  String get equalizerTitle;

  /// No description provided for @equalizerSaveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save custom profile'**
  String get equalizerSaveProfile;

  /// No description provided for @equalizerResetFlat.
  ///
  /// In en, this message translates to:
  /// **'Reset to Flat'**
  String get equalizerResetFlat;

  /// No description provided for @equalizerEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Audio Equalizer'**
  String get equalizerEnableTitle;

  /// No description provided for @equalizerEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Active profile: {name}'**
  String equalizerEnabledSubtitle(String name);

  /// No description provided for @equalizerDisabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Audio effects bypassed'**
  String get equalizerDisabledSubtitle;

  /// No description provided for @equalizerPresetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Presets & Custom Profiles'**
  String get equalizerPresetsLabel;

  /// No description provided for @equalizerProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved profile \"{name}\".'**
  String equalizerProfileSaved(String name);

  /// No description provided for @equalizerBandsHeader.
  ///
  /// In en, this message translates to:
  /// **'10-Band Frequency Curve'**
  String get equalizerBandsHeader;

  /// No description provided for @equalizerEffectsHeader.
  ///
  /// In en, this message translates to:
  /// **'Soundstage & Tone'**
  String get equalizerEffectsHeader;

  /// No description provided for @equalizerBassBoost.
  ///
  /// In en, this message translates to:
  /// **'Bass Booster'**
  String get equalizerBassBoost;

  /// No description provided for @equalizerVirtualizer.
  ///
  /// In en, this message translates to:
  /// **'Virtualizer'**
  String get equalizerVirtualizer;

  /// No description provided for @equalizerTreble.
  ///
  /// In en, this message translates to:
  /// **'Treble Adjustment'**
  String get equalizerTreble;

  /// No description provided for @equalizerBalance.
  ///
  /// In en, this message translates to:
  /// **'Audio Balance'**
  String get equalizerBalance;

  /// No description provided for @equalizerBalanceCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get equalizerBalanceCenter;

  /// No description provided for @equalizerReplayGain.
  ///
  /// In en, this message translates to:
  /// **'ReplayGain'**
  String get equalizerReplayGain;

  /// No description provided for @equalizerReplayGainTrackValue.
  ///
  /// In en, this message translates to:
  /// **'Active track gain: {db} dB'**
  String equalizerReplayGainTrackValue(String db);

  /// No description provided for @equalizerReplayGainSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Apply embedded track loudness tags automatically'**
  String get equalizerReplayGainSubtitle;

  /// No description provided for @equalizerPreampLabel.
  ///
  /// In en, this message translates to:
  /// **'ReplayGain / Normalization Preamp'**
  String get equalizerPreampLabel;

  /// No description provided for @equalizerAppliedGainLabel.
  ///
  /// In en, this message translates to:
  /// **'Applied loudness adjustment: {db} dB'**
  String equalizerAppliedGainLabel(String db);

  /// No description provided for @equalizerProfileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get equalizerProfileNameHint;

  /// No description provided for @radioTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet Radio'**
  String get radioTitle;

  /// No description provided for @radioAddStation.
  ///
  /// In en, this message translates to:
  /// **'Add Station'**
  String get radioAddStation;

  /// No description provided for @radioEditStation.
  ///
  /// In en, this message translates to:
  /// **'Edit Station'**
  String get radioEditStation;

  /// No description provided for @radioBrowseDirectory.
  ///
  /// In en, this message translates to:
  /// **'Open Radio Directory'**
  String get radioBrowseDirectory;

  /// No description provided for @radioImportPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Import M3U / PLS'**
  String get radioImportPlaylist;

  /// No description provided for @radioExportM3u.
  ///
  /// In en, this message translates to:
  /// **'Export M3U'**
  String get radioExportM3u;

  /// No description provided for @radioLiveNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Live broadcast'**
  String get radioLiveNowLabel;

  /// No description provided for @radioSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter stations by name, category, or country…'**
  String get radioSearchHint;

  /// No description provided for @radioNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching stations'**
  String get radioNoMatchesTitle;

  /// No description provided for @radioNoMatchesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try clearing your search or category filter.'**
  String get radioNoMatchesSubtitle;

  /// No description provided for @radioEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No radio stations yet'**
  String get radioEmptyTitle;

  /// No description provided for @radioEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a direct HTTP/HTTPS/HLS stream, import M3U/PLS, or browse the open directory.'**
  String get radioEmptySubtitle;

  /// No description provided for @radioClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get radioClearFilters;

  /// No description provided for @radioDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove station?'**
  String get radioDeleteConfirmTitle;

  /// No description provided for @radioDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from your saved radio stations?'**
  String radioDeleteConfirmBody(String name);

  /// No description provided for @radioCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get radioCategoryAll;

  /// No description provided for @radioCategoryFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get radioCategoryFavorites;

  /// No description provided for @radioStationNameHint.
  ///
  /// In en, this message translates to:
  /// **'Station name'**
  String get radioStationNameHint;

  /// No description provided for @radioStationUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Stream URL (http/https/hls)'**
  String get radioStationUrlHint;

  /// No description provided for @radioStationCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get radioStationCategoryHint;

  /// No description provided for @radioStationCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Country (optional)'**
  String get radioStationCountryHint;

  /// No description provided for @radioStationArtworkHint.
  ///
  /// In en, this message translates to:
  /// **'Artwork URL (optional)'**
  String get radioStationArtworkHint;

  /// No description provided for @radioInvalidUrlError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTP or HTTPS URL.'**
  String get radioInvalidUrlError;

  /// No description provided for @radioImportedCount.
  ///
  /// In en, this message translates to:
  /// **'Imported {count, plural, =1{1 station} other{{count} stations}}.'**
  String radioImportedCount(int count);

  /// No description provided for @radioImportFromFile.
  ///
  /// In en, this message translates to:
  /// **'Pick .m3u / .m3u8 / .pls file'**
  String get radioImportFromFile;

  /// No description provided for @radioImportUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Playlist URL (.m3u / .m3u8 / .pls)'**
  String get radioImportUrlHint;

  /// No description provided for @radioImportFromUrlAction.
  ///
  /// In en, this message translates to:
  /// **'Import from URL'**
  String get radioImportFromUrlAction;

  /// No description provided for @radioDirectorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search open directory stations…'**
  String get radioDirectorySearchHint;

  /// No description provided for @radioSaveStationAction.
  ///
  /// In en, this message translates to:
  /// **'Save station'**
  String get radioSaveStationAction;

  /// No description provided for @radioStationSavedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" to Internet Radio.'**
  String radioStationSavedFeedback(String name);

  /// No description provided for @playerSleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get playerSleepTimer;

  /// No description provided for @playerSleepTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playerSleepTimerOff;

  /// No description provided for @playerSleepTimerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String playerSleepTimerMinutes(int minutes);

  /// No description provided for @playerSleepEndOfTrack.
  ///
  /// In en, this message translates to:
  /// **'End of current track'**
  String get playerSleepEndOfTrack;

  /// No description provided for @playerSleepActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer active'**
  String get playerSleepActiveLabel;

  /// No description provided for @settingsAutoplay.
  ///
  /// In en, this message translates to:
  /// **'Autoplay similar songs'**
  String get settingsAutoplay;

  /// No description provided for @settingsAutoplaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically add related tracks when the queue is about to end'**
  String get settingsAutoplaySubtitle;

  /// No description provided for @commonLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get commonLoadMore;

  /// No description provided for @settingsAutoSaveSessionLogs.
  ///
  /// In en, this message translates to:
  /// **'Auto-save session logs'**
  String get settingsAutoSaveSessionLogs;

  /// No description provided for @settingsAutoSaveSessionLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save redacted debug logs to Download/Orbitune after each session'**
  String get settingsAutoSaveSessionLogsSubtitle;

  /// No description provided for @settingsExportDebugLogs.
  ///
  /// In en, this message translates to:
  /// **'Save debug logs to Downloads'**
  String get settingsExportDebugLogs;

  /// No description provided for @settingsExportDebugLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export redacted playback and streaming diagnostics'**
  String get settingsExportDebugLogsSubtitle;

  /// No description provided for @settingsShareDebugLogsAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get settingsShareDebugLogsAction;

  /// No description provided for @feedbackDebugLogsSaved.
  ///
  /// In en, this message translates to:
  /// **'Debug logs saved to {path}.'**
  String feedbackDebugLogsSaved(String path);

  /// No description provided for @feedbackDebugLogsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save debug logs.'**
  String get feedbackDebugLogsSaveFailed;

  /// No description provided for @homeTabForYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get homeTabForYou;

  /// No description provided for @homeTabTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get homeTabTrending;

  /// No description provided for @homeTabReleases.
  ///
  /// In en, this message translates to:
  /// **'Releases'**
  String get homeTabReleases;

  /// No description provided for @homeTabMoods.
  ///
  /// In en, this message translates to:
  /// **'Moods'**
  String get homeTabMoods;

  /// No description provided for @homeQuickPicksTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Picks'**
  String get homeQuickPicksTitle;

  /// No description provided for @homeTabEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get homeTabEmptyTitle;

  /// No description provided for @homeTabEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh or switch back to For You.'**
  String get homeTabEmptySubtitle;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homePlayingResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get homePlayingResume;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:orbitune/l10n/app_localizations_en.dart';
import 'package:orbitune/l10n/app_localizations_es.dart';
import 'package:orbitune/l10n/app_localizations_zh.dart';

const List<String> _arbFiles = <String>[
  'app_en.arb',
  'app_es.arb',
  'app_zh.arb',
  'app_zh_Hant.arb',
];

Map<String, Object?> _loadArb(String fileName) {
  final file = File(PathUtils.join('lib', 'l10n', fileName));
  expect(file.existsSync(), isTrue, reason: '$fileName must exist');
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

void main() {
  group('Localization & Orbitune Branding (ISS-03)', () {
    test('all ARB catalogs contain zero visible YouTube strings', () {
      for (final fileName in _arbFiles) {
        final decoded = _loadArb(fileName);
        for (final entry in decoded.entries) {
          if (entry.key.startsWith('@')) continue;
          final value = entry.value?.toString() ?? '';
          expect(
            value.toLowerCase().contains('youtube'),
            isFalse,
            reason:
                '$fileName key "${entry.key}" exposed YouTube branding: $value',
          );
        }
      }
    });

    test('all ARB catalogs maintain 100% key parity (444 message keys)', () {
      final enKeys = _loadArb(
        'app_en.arb',
      ).keys.where((String k) => !k.startsWith('@')).toSet();
      expect(enKeys.length, 444);

      for (final fileName in _arbFiles.skip(1)) {
        final localeKeys = _loadArb(
          fileName,
        ).keys.where((String k) => !k.startsWith('@')).toSet();
        expect(
          localeKeys,
          equals(enKeys),
          reason: '$fileName keys must match app_en.arb exactly',
        );
      }
    });

    test(
      'generated AppLocalizations expose Orbitune strings for EN, ES, ZH, and ZH-Hant',
      () {
        expect(AppLocalizations.supportedLocales.length, 4);

        final en = AppLocalizationsEn();
        final es = AppLocalizationsEs();
        final zh = AppLocalizationsZh();
        final zhHant = AppLocalizationsZhHant();

        for (final l10n in <AppLocalizations>[en, es, zh, zhHant]) {
          expect(l10n.appTitle, 'Orbitune');
          expect(
            l10n.searchUrlDetectedTitle.toLowerCase(),
            isNot(contains('youtube')),
          );
          expect(
            l10n.searchUrlInvalid.toLowerCase(),
            isNot(contains('youtube')),
          );
          expect(l10n.homeEmptySubtitle, contains('Orbitune'));
        }
      },
    );
  });

  group('parseAppLocale & resolveAppLocale', () {
    test(
      'parseAppLocale handles null, empty, language, script, and region',
      () {
        expect(parseAppLocale(null), isNull);
        expect(parseAppLocale(''), isNull);
        expect(parseAppLocale('   '), isNull);

        expect(parseAppLocale('en'), const Locale('en'));
        expect(parseAppLocale('es'), const Locale('es'));
        expect(parseAppLocale('zh'), const Locale('zh'));

        const zhHant = Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
        );
        expect(parseAppLocale('zh_Hant'), zhHant);
        expect(parseAppLocale('zh-Hant'), zhHant);
        expect(parseAppLocale('zh_hant'), zhHant);

        expect(
          parseAppLocale('zh_TW'),
          const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
        );
        expect(
          parseAppLocale('zh_Hant_TW'),
          const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
            countryCode: 'TW',
          ),
        );
      },
    );

    test(
      'resolveAppLocale maps Chinese scripts/regions and falls back safely',
      () {
        const supported = AppLocalizations.supportedLocales;
        const zh = Locale('zh');
        const zhHant = Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
        );

        for (final traditional in const <Locale>[
          Locale('zh', 'TW'),
          Locale('zh', 'HK'),
          Locale('zh', 'MO'),
          Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
          Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
            countryCode: 'TW',
          ),
        ]) {
          expect(
            resolveAppLocale(<Locale>[traditional], supported),
            zhHant,
            reason: '$traditional must resolve to zh_Hant',
          );
        }

        for (final simplified in const <Locale>[
          Locale('zh', 'CN'),
          Locale('zh', 'SG'),
          Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
          Locale('zh'),
        ]) {
          expect(
            resolveAppLocale(<Locale>[simplified], supported),
            zh,
            reason: '$simplified must resolve to zh',
          );
        }

        expect(
          resolveAppLocale(const <Locale>[Locale('es', 'MX')], supported),
          const Locale('es'),
        );
        expect(
          resolveAppLocale(const <Locale>[Locale('fr', 'FR')], supported),
          const Locale('en'),
        );
        expect(
          resolveAppLocale(const <Locale>[], supported),
          const Locale('en'),
        );
        expect(resolveAppLocale(null, supported), const Locale('en'));
      },
    );
  });
}

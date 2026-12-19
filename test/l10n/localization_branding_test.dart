import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:orbitune/l10n/app_localizations_en.dart';
import 'package:orbitune/l10n/app_localizations_es.dart';

void main() {
  group('Localization & Orbitune Branding (ISS-03)', () {
    test('app_en.arb and app_es.arb contain zero visible YouTube strings', () {
      for (final fileName in const <String>['app_en.arb', 'app_es.arb']) {
        final file = File(PathUtils.join('lib', 'l10n', fileName));
        expect(file.existsSync(), isTrue, reason: '$fileName must exist');

        final decoded =
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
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

    test(
      'generated AppLocalizations expose Orbitune strings for EN and ES',
      () {
        expect(AppLocalizations.supportedLocales.length, 2);

        final en = AppLocalizationsEn();
        final es = AppLocalizationsEs();

        expect(en.appTitle, 'Orbitune');
        expect(es.appTitle, 'Orbitune');
        expect(
          en.searchUrlDetectedTitle.toLowerCase(),
          isNot(contains('youtube')),
        );
        expect(es.searchUrlInvalid.toLowerCase(), isNot(contains('youtube')));
        expect(en.homeEmptySubtitle, contains('Orbitune'));
        expect(es.homeEmptySubtitle, contains('Orbitune'));
      },
    );
  });
}

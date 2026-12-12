import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLocalizations parity & fallback', () {
    test('English, Slovak, and German dictionaries have identical key coverage',
        () {
      final enKeys = AppLocalizations.dictionaries['en']!.keys.toSet();
      final skKeys = AppLocalizations.dictionaries['sk']!.keys.toSet();
      final deKeys = AppLocalizations.dictionaries['de']!.keys.toSet();

      expect(skKeys.difference(enKeys), isEmpty);
      expect(enKeys.difference(skKeys), isEmpty);
      expect(deKeys.difference(enKeys), isEmpty);
      expect(enKeys.difference(deKeys), isEmpty);

      for (final entry in AppLocalizations.dictionaries.entries) {
        for (final kv in entry.value.entries) {
          expect(
            kv.value.trim(),
            isNotEmpty,
            reason: 'Empty translation for ${entry.key}.${kv.key}',
          );
        }
      }
    });

    test('default AppLanguage is English and unknown codes fall back to en',
        () {
      expect(const UserPreferences().language, AppLanguage.en);
      expect(AppLanguage.fromCode(null), AppLanguage.en);
      expect(AppLanguage.fromCode('fr'), AppLanguage.en);
      expect(AppLanguage.fromCode('sk'), AppLanguage.sk);
      expect(AppLanguage.fromCode('de'), AppLanguage.de);
    });

    test('translates core navigation labels in EN, SK, and DE', () {
      const en = AppLocalizations(Locale('en'));
      const sk = AppLocalizations(Locale('sk'));
      const de = AppLocalizations(Locale('de'));

      expect(en.t('nav_home'), 'Home');
      expect(sk.t('nav_home'), 'Domov');
      expect(de.t('nav_home'), 'Start');

      expect(en.tf('setup_step_of', {'current': 1, 'total': 4}), 'Step 1 of 4');
      expect(sk.tf('setup_step_of', {'current': 1, 'total': 4}), 'Krok 1 z 4');
      expect(
        de.tf('setup_step_of', {'current': 1, 'total': 4}),
        'Schritt 1 von 4',
      );
    });
  });
}

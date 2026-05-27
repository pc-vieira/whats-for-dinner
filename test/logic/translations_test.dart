import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/l10n/translations.dart';
import 'package:whats_for_dinner/services/recipe_data.dart';

void main() {
  group('Translations Logic Unit Tests', () {
    // English (en) Tests
    test('1. translates appTitle to English correctly', () {
      expect(Translations.tr('en', 'appTitle'), "What's For Dinner");
    });

    test('2. translates navHome to English correctly', () {
      expect(Translations.tr('en', 'navHome'), 'Home');
    });

    test('3. translates navPantry to English correctly', () {
      expect(Translations.tr('en', 'navPantry'), 'Pantry');
    });

    test('4. translates notifications to English correctly', () {
      expect(Translations.tr('en', 'notifications'), 'Notifications');
    });

    test('5. translates itemsExpiringSoonTitle to English correctly', () {
      expect(
        Translations.tr('en', 'itemsExpiringSoonTitle'),
        'ITEMS EXPIRING SOON',
      );
    });

    test('6. translates expirationReminders to English correctly', () {
      expect(
        Translations.tr('en', 'expirationReminders'),
        'Expiration Reminders',
      );
    });

    test('7. translates reminderTiming to English correctly', () {
      expect(Translations.tr('en', 'reminderTiming'), 'REMINDER TIMING');
    });

    // Portuguese (pt) Tests
    test('8. translates profile to Portuguese correctly', () {
      expect(Translations.tr('pt', 'profile'), 'Perfil');
    });

    test('9. translates navHome to Portuguese correctly', () {
      expect(Translations.tr('pt', 'navHome'), 'Início');
    });

    test('10. translates notifications to Portuguese correctly', () {
      expect(Translations.tr('pt', 'notifications'), 'Notificações');
    });

    test('11. translates itemsExpiringSoonTitle to Portuguese correctly', () {
      expect(
        Translations.tr('pt', 'itemsExpiringSoonTitle'),
        'ITENS A EXPIRAR EM BREVE',
      );
    });

    test('12. translates expirationReminders to Portuguese correctly', () {
      expect(
        Translations.tr('pt', 'expirationReminders'),
        'Lembretes de Validade',
      );
    });

    // Ukrainian (uk) Tests
    test('13. translates profile to Ukrainian correctly', () {
      expect(Translations.tr('uk', 'profile'), 'Профіль');
    });

    test('14. translates navHome to Ukrainian correctly', () {
      expect(Translations.tr('uk', 'navHome'), 'Головна');
    });

    test('15. translates notifications to Ukrainian correctly', () {
      expect(Translations.tr('uk', 'notifications'), 'Сповіщення');
    });

    test('16. translates itemsExpiringSoonTitle to Ukrainian correctly', () {
      expect(
        Translations.tr('uk', 'itemsExpiringSoonTitle'),
        'ПРОДУКТИ, ЩО СКОРО ЗАКІНЧУЮТЬСЯ',
      );
    });

    test('17. translates expirationReminders to Ukrainian correctly', () {
      expect(
        Translations.tr('uk', 'expirationReminders'),
        'Нагадування про термін придатності',
      );
    });

    // Fallback/Edge Cases Tests
    test('18. falls back to English when a key is missing in Portuguese', () {
      expect(
        Translations.tr('pt', 'non_existent_key_xyz'),
        'non_existent_key_xyz',
      );
    });

    test(
      '19. falls back to key name when key does not exist in any locale',
      () {
        expect(
          Translations.tr('en', 'completely_fake_key_name'),
          'completely_fake_key_name',
        );
        expect(
          Translations.tr('pt', 'completely_fake_key_name'),
          'completely_fake_key_name',
        );
        expect(
          Translations.tr('uk', 'completely_fake_key_name'),
          'completely_fake_key_name',
        );
      },
    );

    test(
      '20. falls back to English translation when locale is unsupported (e.g. es)',
      () {
        expect(Translations.tr('es', 'appTitle'), "What's For Dinner");
        expect(Translations.tr('fr', 'navHome'), 'Home');
      },
    );

    test('21. translates greeting and common ingredient names', () {
      expect(Translations.tr('pt', 'helloUser'), 'Ola {name},');
      expect(
        Translations.tr('pt', 'whatsForDinnerPrompt'),
        'O que ha para jantar?',
      );
      expect(Translations.tr('pt', 'Onion'), 'Cebola');
    });

    test('22. sample recipes include localized titles', () {
      final Map<String, dynamic> recipe = RecipeData.getRecipes().first;
      final Map<String, dynamic> titleTranslations = Map<String, dynamic>.from(
        recipe['titleTranslations'] as Map<dynamic, dynamic>,
      );

      expect(titleTranslations['pt'], 'Pho de Carne');
      expect(titleTranslations['uk'], isNotEmpty);
    });
  });
}

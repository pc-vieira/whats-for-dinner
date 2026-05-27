import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/screens/language_picker_screen.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';

Widget wrapLanguagePicker(LocaleProvider localeProvider) {
  return MaterialApp(
    home: ChangeNotifierProvider<LocaleProvider>.value(
      value: localeProvider,
      child: const LanguagePickerScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LanguagePickerScreen', () {
    testWidgets('renders all three language options', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider localeProvider = LocaleProvider(prefs);

      await tester.pumpWidget(wrapLanguagePicker(localeProvider));

      expect(find.text('English'), findsAtLeast(1));
      expect(find.text('Português'), findsAtLeast(1));
      expect(find.text('Українська'), findsAtLeast(1));
    });

    testWidgets('shows check icon on selected language', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale': 'pt',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider localeProvider = LocaleProvider(prefs);

      await tester.pumpWidget(wrapLanguagePicker(localeProvider));

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('tapping a language calls setLocale and pops', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider localeProvider = LocaleProvider(prefs);

      await tester.pumpWidget(wrapLanguagePicker(localeProvider));

      // Tap Portuguese
      await tester.tap(find.text('Português').first);
      await tester.pumpAndSettle();

      expect(localeProvider.locale.languageCode, 'pt');
    });

    testWidgets('tapping a language navigates back', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider localeProvider = LocaleProvider(prefs);

      await tester.pumpWidget(wrapLanguagePicker(localeProvider));

      expect(find.byType(LanguagePickerScreen), findsOneWidget);

      await tester.tap(find.text('Português').first);
      await tester.pumpAndSettle();

      expect(find.byType(LanguagePickerScreen), findsNothing);
    });
  });
}

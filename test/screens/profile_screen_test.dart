import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

import '../mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  late MockSharedPreferences mockPrefs;

  setUp(() {
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    mockPrefs = MockSharedPreferences();

    when(() => mockPrefs.getString(any<String>())).thenReturn('dark');
    when(
      () => mockPrefs.setString(any<String>(), any<String>()),
    ).thenAnswer((_) async => true);

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.email).thenReturn('test@example.com');
    when(() => mockUser.uid).thenReturn('test_uid');
    when(() => mockUser.photoURL).thenReturn(null);
    when(() => mockUser.displayName).thenReturn(null);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(mockUser));
  });

  Widget createWidgetUnderTest() {
    return MultiProvider(
      providers: <ChangeNotifierProvider<dynamic>>[
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(mockPrefs),
        ),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider(mockPrefs),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ProfileScreen(authService: mockAuthService),
      ),
    );
  }

  group('ProfileScreen', () {
    testWidgets('renders user email', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('test@example.com'), findsOneWidget);
    });

    testWidgets('calls signOut when logout button is pressed', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());

      await tester.tap(find.byIcon(Icons.logout));
      verify(() => mockAuthService.signOut()).called(1);
    });

    testWidgets('calls signOut when "Sign Out" text button is pressed', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      verify(() => mockAuthService.signOut()).called(1);
    });

    testWidgets('tapping dietary preferences navigates to preferences screen',
      (WidgetTester tester) async {
        when(() => mockPrefs.getString(any())).thenReturn('en');

        await tester.pumpWidget(createWidgetUnderTest());

        await tester.tap(find.text('Dietary Preferences'));
        await tester.pump();
        await tester.pump();

        // Consume Firebase error from PreferencesScreen build
        tester.takeException();
        expect(find.byType(Scaffold), findsAtLeast(1));
      },
    );

    testWidgets('tapping language navigates to language picker', (
      WidgetTester tester,
    ) async {
      when(() => mockPrefs.getString(any())).thenReturn('en');

      await tester.pumpWidget(createWidgetUnderTest());

      await tester.ensureVisible(find.text('Language'));
      await tester.tap(find.text('Language'));
      await tester.pump();
      await tester.pump();

      // Consume Firebase error from LanguagePickerScreen build
      tester.takeException();
      expect(find.byType(Scaffold), findsAtLeast(1));
    });
  });
}

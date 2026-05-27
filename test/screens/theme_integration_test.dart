import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockAuthService extends Mock implements AuthService {}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockUser extends Mock implements User {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');
    when(() => mockUser.photoURL).thenReturn(null);
    when(() => mockUser.displayName).thenReturn(null);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(mockUser));
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
  });

  testWidgets('Profile screen toggles light mode', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': 'dark',
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ThemeProvider themeProvider = ThemeProvider(prefs);

    await tester.pumpWidget(
      MultiProvider(
        providers: <ChangeNotifierProvider<dynamic>>[
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
          ChangeNotifierProvider<LocaleProvider>(
            create: (_) => LocaleProvider(prefs),
          ),
        ],
        child: MaterialApp(
          themeMode: themeProvider.themeMode,
          theme: ThemeData(useMaterial3: false, brightness: Brightness.light),
          darkTheme: ThemeData(
            useMaterial3: false,
            brightness: Brightness.dark,
          ),
          home: ProfileScreen(authService: mockAuthService),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder switchFinder = find.byKey(
      const ValueKey<String>('light_mode_switch'),
    );
    expect(switchFinder, findsOneWidget);

    Switch lightSwitch = tester.widget<Switch>(
      find.descendant(of: switchFinder, matching: find.byType(Switch)),
    );
    expect(lightSwitch.value, false);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(themeProvider.isDarkMode, false);
    expect(prefs.getString('theme_mode'), 'light');

    lightSwitch = tester.widget<Switch>(
      find.descendant(of: switchFinder, matching: find.byType(Switch)),
    );
    expect(lightSwitch.value, true);
  });

  testWidgets('MyApp applies theme from preferences on startup', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': 'light',
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ThemeProvider themeProvider = ThemeProvider(prefs);

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: MaterialApp(
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            useMaterial3: false,
            brightness: Brightness.light,
            primaryColor: const Color(0xFF005bb5),
          ),
          darkTheme: ThemeData(brightness: Brightness.dark),
          home: Builder(
            builder: (BuildContext context) {
              return Scaffold(
                appBar: AppBar(title: const Text('Test')),
                body: Center(
                  child: Text('Theme: ${Theme.of(context).brightness}'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Theme: Brightness.light'), findsOneWidget);
  });

  testWidgets('App-wide theme changes when toggle is called', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': 'dark',
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ThemeProvider themeProvider = ThemeProvider(prefs);

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: Consumer<ThemeProvider>(
          builder:
              (BuildContext context, ThemeProvider provider, Widget? child) {
                return MaterialApp(
                  themeMode: provider.themeMode,
                  theme: ThemeData(brightness: Brightness.light),
                  darkTheme: ThemeData(brightness: Brightness.dark),
                  home: Scaffold(
                    body: Builder(
                      builder: (BuildContext context) =>
                          Text('Brightness: ${Theme.of(context).brightness}'),
                    ),
                  ),
                );
              },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Brightness: Brightness.dark'), findsOneWidget);

    await themeProvider.toggleTheme(false);
    await tester.pumpAndSettle();

    expect(find.text('Brightness: Brightness.light'), findsOneWidget);
  });
}

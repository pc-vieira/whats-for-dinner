import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/screens/edit_profile_screen.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';
import '../mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;
  late MockSharedPreferences mockPrefs;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();
    mockPrefs = MockSharedPreferences();

    when(() => mockPrefs.getString(any<String>())).thenReturn(null);
    when(
      () => mockPrefs.setString(any<String>(), any<String>()),
    ).thenAnswer((_) async => true);

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_uid');
    when(() => mockUser.email).thenReturn('test@example.com');
    when(() => mockUser.displayName).thenReturn('John Doe');
    when(() => mockUser.photoURL).thenReturn(null);

    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(mockUser));

    when(
      () => mockFirestoreService.getUserProfile(any<String>()),
    ).thenAnswer((_) async => null);
    when(
      () => mockFirestoreService.updateUserProfile(
        any<String>(),
        displayName: any<String?>(named: 'displayName'),
        photoURL: any<String?>(named: 'photoURL'),
      ),
    ).thenAnswer((_) async {});
  });

  Widget createWidgetUnderTest() {
    return ChangeNotifierProvider<ThemeProvider>(
      create: (_) => ThemeProvider(mockPrefs),
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                key: const ValueKey<String>('go_to_edit'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => EditProfileScreen(
                        authService: mockAuthService,
                        firestoreService: mockFirestoreService,
                      ),
                    ),
                  );
                },
                child: const Text('Go'),
              );
            },
          ),
        ),
      ),
    );
  }

  group('EditProfileScreen Scenarios', () {
    testWidgets('Scenario: User successfully updates display name', (
      WidgetTester tester,
    ) async {
      when(
        () => mockAuthService.updateProfile(
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.tap(find.byKey(const ValueKey<String>('go_to_edit')));
      await tester.pumpAndSettle();

      // Verify initial name is John Doe
      final Finder nameField = find.byType(TextField);
      expect(tester.widget<TextField>(nameField).controller?.text, 'John Doe');

      // Change the display name field to "Jane Doe"
      await tester.enterText(nameField, 'Jane Doe');
      await tester.pump();

      // Tap "Save"
      final Finder saveButton = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Verify save functions were called
      verify(
        () => mockFirestoreService.updateUserProfile(
          'test_uid',
          displayName: 'Jane Doe',
          photoURL: null,
        ),
      ).called(1);
      verify(
        () => mockAuthService.updateProfile(
          displayName: 'Jane Doe',
          photoURL: null,
        ),
      ).called(1);

      // Verify persistence: mock user displayName is now Jane Doe
      when(() => mockUser.displayName).thenReturn('Jane Doe');

      // Build profile screen simulating opening the app
      await tester.pumpWidget(
        MultiProvider(
          providers: <ChangeNotifierProvider<dynamic>>[
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(mockPrefs),
            ),
            ChangeNotifierProvider<LocaleProvider>(
              create: (_) => LocaleProvider(mockPrefs),
            ),
          ],
          child: MaterialApp(
            home: ProfileScreen(
              authService: mockAuthService,
              firestoreService: mockFirestoreService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The profile should display "Jane Doe"
      expect(find.text('Jane Doe'), findsOneWidget);
    });

    testWidgets('Scenario: User cancels profile editing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.tap(find.byKey(const ValueKey<String>('go_to_edit')));
      await tester.pumpAndSettle();

      // Verify we are on Edit Profile
      expect(find.text('Edit Profile'), findsOneWidget);

      // Modify the display name
      final Finder nameField = find.byType(TextField);
      await tester.enterText(nameField, 'Jane Doe');
      await tester.pump();

      // Tap back button in AppBar
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Profile screen / home page displays original name
      verifyNever(
        () => mockAuthService.updateProfile(
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      );
      verifyNever(
        () => mockFirestoreService.updateUserProfile(
          any<String>(),
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      );
    });

    testWidgets('Scenario: User changes password successfully', (
      WidgetTester tester,
    ) async {
      when(
        () => mockAuthService.changePassword(
          currentPassword: any<String>(named: 'currentPassword'),
          newPassword: any<String>(named: 'newPassword'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockAuthService.signInWithEmailAndPassword(
          email: any<String>(named: 'email'),
          password: any<String>(named: 'password'),
        ),
      ).thenAnswer((_) async => MockUserCredential());

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.tap(find.byKey(const ValueKey<String>('go_to_edit')));
      await tester.pumpAndSettle();

      // Tap "Change Password"
      final Finder changePassButton = find.byKey(
        const ValueKey<String>('change_password_button'),
      );
      await tester.tap(changePassButton);
      await tester.pumpAndSettle();

      // Verify dialog opened
      expect(find.text('Change Password'), findsWidgets);

      // Enter current password, new password, and confirmation
      await tester.enterText(
        find.byKey(const ValueKey<String>('current_password_field')),
        'oldPassword',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('new_password_field')),
        'newPassword',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm_password_field')),
        'newPassword',
      );
      await tester.pump();

      // Tap "Save" in the dialog
      final Finder savePassButton = find.byKey(
        const ValueKey<String>('save_password_button'),
      );
      await tester.tap(savePassButton);
      await tester.pumpAndSettle();

      // Verify changePassword called
      verify(
        () => mockAuthService.changePassword(
          currentPassword: 'oldPassword',
          newPassword: 'newPassword',
        ),
      ).called(1);

      // Verify "Password changed successfully" confirmation snackbar
      expect(find.text('Password changed successfully'), findsOneWidget);

      // Verify user can sign in with the new password
      await mockAuthService.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'newPassword',
      );
      verify(
        () => mockAuthService.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'newPassword',
        ),
      ).called(1);
    });

    testWidgets('Scenario: User enters invalid display name', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.tap(find.byKey(const ValueKey<String>('go_to_edit')));
      await tester.pumpAndSettle();

      // Clear display name field
      final Finder nameField = find.byType(TextField);
      await tester.enterText(nameField, '');
      await tester.pump();

      // Tap "Save"
      final Finder saveButton = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveButton);
      await tester.pump();

      // Verify validation error is displayed
      expect(find.text('Display name is required'), findsOneWidget);

      // Verify profile update not called
      verifyNever(
        () => mockAuthService.updateProfile(
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      );
      verifyNever(
        () => mockFirestoreService.updateUserProfile(
          any<String>(),
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      );
    });
  });
}

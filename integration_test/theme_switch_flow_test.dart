// Acceptance test for PBI #131 — Light/Dark Mode Toggle
// ignore_for_file: subtype_of_sealed_class
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:mocktail/mocktail.dart';
import 'dart:async';

class MockUser extends Mock implements User {}

class MockUserCredential extends Mock implements UserCredential {}

class FakeAuthService implements AuthService {
  User? _user;
  final StreamController<User?> _controller =
      StreamController<User?>.broadcast();

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> get authStateChanges {
    final StreamController<User?> controller = StreamController<User?>();
    controller.add(_user);
    final StreamSubscription<User?> sub = _controller.stream.listen((
      User? user,
    ) {
      if (!controller.isClosed) {
        controller.add(user);
      }
    }, onDone: () => controller.close());
    controller.onCancel = () => sub.cancel();
    return controller.stream;
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final MockUser mockUser = MockUser();
    when(() => mockUser.email).thenReturn(email);
    when(() => mockUser.uid).thenReturn('fake_uid');
    _user = mockUser;
    _controller.add(_user);
    return MockUserCredential();
  }

  @override
  Future<UserCredential> registerWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final MockUser mockUser = MockUser();
    when(() => mockUser.email).thenReturn(email);
    when(() => mockUser.uid).thenReturn('fake_uid');
    _user = mockUser;
    _controller.add(_user);
    return MockUserCredential();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> updateProfile({String? displayName, String? photoURL}) async {
    if (_user != null) {
      if (displayName != null) {
        when(() => _user!.displayName).thenReturn(displayName);
      }
      if (photoURL != null) {
        when(() => _user!.photoURL).thenReturn(photoURL);
      }
      _controller.add(_user);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ThemeProvider themeProvider;
  late FakeAuthService fakeAuthService;
  late FirestoreService fakeFirestoreService;

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    fakeAuthService = FakeAuthService();
    fakeFirestoreService = FirestoreService(db: FakeFirebaseFirestore());
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  tearDownAll(() async {
    // No real Firebase instance to sign out from
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    // Navigate to login form if not already there
    await tester.pumpAndSettle();
    if (find
        .byKey(const ValueKey<String>('login_submit'))
        .evaluate()
        .isNotEmpty) {
      await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextFormField).first, testEmail);
    await tester.enterText(find.byType(TextFormField).last, testPassword);
    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    await tester.pumpAndSettle();
  }

  group('Theme Switch Flow', () {
    testWidgets(
      'switching theme persists and applies app-wide without resetting navigation',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MyApp(
            themeProvider: themeProvider,
            authService: fakeAuthService,
            firestoreService: fakeFirestoreService,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 3));

        // 1. Login
        await loginAsUser(tester);

        // 2. Navigate to Profile
        await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
        await tester.pumpAndSettle();

        // 3. Verify light mode toggle exists
        final Finder switchFinder = find.byKey(
          const ValueKey<String>('light_mode_switch'),
        );
        expect(switchFinder, findsOneWidget);

        // 4. Toggle to light mode (if currently dark)
        final Switch currentSwitch = tester.widget<Switch>(
          find.descendant(of: switchFinder, matching: find.byType(Switch)),
        );
        if (!currentSwitch.value) {
          await tester.tap(switchFinder);
          await tester.pumpAndSettle(const Duration(seconds: 2));
        }

        // 5. Verify preference was persisted
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('theme_mode'), 'light');

        // 6. Verify we are still on the profile page (navigation preserved)
        expect(find.text('Profile'), findsAtLeastNWidgets(1));

        // 7. Navigate to home, then back to profile — theme should persist
        await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
        await tester.pumpAndSettle();

        // 8. Switch should still reflect light mode
        final Finder switchFinder2 = find.byKey(
          const ValueKey<String>('light_mode_switch'),
        );
        final Switch afterNavSwitch = tester.widget<Switch>(
          find.descendant(of: switchFinder2, matching: find.byType(Switch)),
        );
        expect(afterNavSwitch.value, true);

        // 9. Verify navigation did not reset to home
        expect(find.text('Profile'), findsAtLeastNWidgets(1));
      },
    );
  });
}

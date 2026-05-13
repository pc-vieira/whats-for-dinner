import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';

class MockAuthService extends Mock implements AuthServiceInterface {}

class MockUser extends Mock implements User {}

void main() {
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.email).thenReturn('test@example.com');
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(home: ProfileScreen(authService: mockAuthService));
  }

  group('ProfileScreen Widget Tests', () {
    testWidgets('displays user email correctly', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('test@example.com'), findsOneWidget);
    });

    testWidgets('displays premium member tag', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('Premium Member'), findsOneWidget);
    });

    testWidgets('contains dietary preferences option', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('Dietary Preferences'), findsOneWidget);
      expect(
        find.text('Manage allergies and food restrictions'),
        findsOneWidget,
      );
    });

    testWidgets('contains account settings section', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('Account Settings'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('sign out button calls auth service', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());

      // Find and tap the Sign Out button
      final signOutButton = find.text('Sign Out');
      await tester.ensureVisible(signOutButton);
      await tester.tap(signOutButton);
      await tester.pump();
      await tester.pump();

      verify(() => mockAuthService.signOut()).called(1);
    });
  });
}

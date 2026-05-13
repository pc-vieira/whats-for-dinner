import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockAuthService extends Mock implements AuthService {}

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

  group('ProfileScreen', () {
    testWidgets('renders user email', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('test@example.com'), findsOneWidget);
    });

    testWidgets('calls signOut when logout button is pressed', (tester) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());

      await tester.tap(find.byIcon(Icons.logout));
      verify(() => mockAuthService.signOut()).called(1);
    });

    testWidgets('calls signOut when "Sign Out" text button is pressed', (
      tester,
    ) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      verify(() => mockAuthService.signOut()).called(1);
    });
  });
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/screens/login_screen.dart';
import 'package:whats_for_dinner/screens/register_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';

class MockAuthService extends Mock implements AuthServiceInterface {}

class MockUserCredential extends Mock implements UserCredential {}

class MockUser extends Mock implements User {}

void main() {
  late MockAuthService mockAuthService;
  late MockUserCredential mockUserCredential;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockUserCredential = MockUserCredential();
    mockUser = MockUser();

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('email@gmail.com');
    when(() => mockUserCredential.user).thenReturn(mockUser);
    when(() => mockAuthService.currentUser).thenReturn(null);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(null));
  });

  group('LoginScreen', () {
    testWidgets('displays login form', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: LoginScreen(
            onNavigateToRegister: () {},
            authService: mockAuthService,
          ),
        ),
      );

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text("Don't have an account? Sign Up"), findsOneWidget);
    });

    testWidgets('shows validation errors for empty fields', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: LoginScreen(
            onNavigateToRegister: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('navigates to register screen', (WidgetTester tester) async {
      bool navigatedToRegister = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: LoginScreen(
            onNavigateToRegister: () {
              navigatedToRegister = true;
            },
            authService: mockAuthService,
          ),
        ),
      );

      await tester.tap(find.text("Don't have an account? Sign Up"));
      await tester.pumpAndSettle();

      expect(navigatedToRegister, isTrue);
    });

    testWidgets('shows error on failed login', (WidgetTester tester) async {
      when(
        () => mockAuthService.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        FirebaseAuthException(
          code: 'invalid-credential',
          message: 'Wrong password',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: LoginScreen(
            onNavigateToRegister: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'test@test.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpassword');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Wrong password'), findsOneWidget);
    });

    testWidgets('successful login calls auth service', (
      WidgetTester tester,
    ) async {
      when(
        () => mockAuthService.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => mockUserCredential);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: LoginScreen(
            onNavigateToRegister: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'email@gmail.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'asdasdasd');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      verify(
        () => mockAuthService.signInWithEmailAndPassword(
          email: 'email@gmail.com',
          password: 'asdasdasd',
        ),
      ).called(1);
    });
  });

  group('RegisterScreen', () {
    testWidgets('displays registration form', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {},
            authService: mockAuthService,
          ),
        ),
      );

      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
      expect(find.text('Already have an account? Sign In'), findsOneWidget);
    });

    testWidgets('shows validation errors for empty fields', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter a password'), findsOneWidget);
      expect(find.text('Please confirm your password'), findsOneWidget);
    });

    testWidgets('shows error when passwords do not match', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'test@test.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.enterText(find.byType(TextFormField).at(2), 'different');
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('navigates to login screen', (WidgetTester tester) async {
      bool navigatedToLogin = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {
              navigatedToLogin = true;
            },
            authService: mockAuthService,
          ),
        ),
      );

      await tester.tap(find.text('Already have an account? Sign In'));
      await tester.pumpAndSettle();

      expect(navigatedToLogin, isTrue);
    });

    testWidgets('shows error on failed registration', (
      WidgetTester tester,
    ) async {
      when(
        () => mockAuthService.registerWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        FirebaseAuthException(
          code: 'email-already-in-use',
          message: 'Email already in use',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {},
            authService: mockAuthService,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'test@test.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.enterText(find.byType(TextFormField).at(2), 'password123');
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Email already in use'), findsOneWidget);
    });

    testWidgets('successful registration signs out and navigates to login', (
      WidgetTester tester,
    ) async {
      bool navigatedToLogin = false;
      when(
        () => mockAuthService.registerWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => mockUserCredential);
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RegisterScreen(
            onNavigateToLogin: () {
              navigatedToLogin = true;
            },
            authService: mockAuthService,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'new@test.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.enterText(find.byType(TextFormField).at(2), 'password123');
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      verify(() => mockAuthService.signOut()).called(1);
      expect(navigatedToLogin, isTrue);
    });
  });

  group('HomeScreen', () {
    testWidgets('displays home page with all buttons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: const HomeScreen(),
        ),
      );

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(find.byIcon(Icons.restaurant_menu), findsOneWidget);
      expect(find.text('Manage your food and recipes'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('view_recipes_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('my_foods_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('open_camera_button')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.logout), findsOneWidget);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/auth_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockUserCredential extends Mock implements UserCredential {}

class FakeAuthCredential extends Fake implements AuthCredential {}

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late AuthService authService;

  setUpAll(() {
    registerFallbackValue(FakeAuthCredential());
  });

  setUp(() {
    mockFirebaseAuth = MockFirebaseAuth();
    authService = AuthService(auth: mockFirebaseAuth);
  });

  group('AuthService', () {
    const String email = 'test@example.com';
    const String password = 'password123';

    test('currentUser returns the current user from FirebaseAuth', () {
      final MockUser mockUser = MockUser();
      when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);

      final User? user = authService.currentUser;

      expect(user, mockUser);
      verify(() => mockFirebaseAuth.currentUser).called(1);
    });

    test('authStateChanges returns a stream of User?', () {
      final MockUser mockUser = MockUser();
      when(
        () => mockFirebaseAuth.authStateChanges(),
      ).thenAnswer((_) => Stream<User?>.value(mockUser));

      final Stream<User?> stream = authService.authStateChanges;

      expect(stream, emitsInOrder(<dynamic>[mockUser]));
      verify(() => mockFirebaseAuth.authStateChanges()).called(1);
    });

    test(
      'signInWithEmailAndPassword calls FirebaseAuth and returns UserCredential',
      () async {
        final MockUserCredential mockCredential = MockUserCredential();
        when(
          () => mockFirebaseAuth.signInWithEmailAndPassword(
            email: email,
            password: password,
          ),
        ).thenAnswer((_) async => mockCredential);

        final UserCredential credential = await authService
            .signInWithEmailAndPassword(email: email, password: password);

        expect(credential, mockCredential);
        verify(
          () => mockFirebaseAuth.signInWithEmailAndPassword(
            email: email,
            password: password,
          ),
        ).called(1);
      },
    );

    test(
      'registerWithEmailAndPassword calls FirebaseAuth and returns UserCredential',
      () async {
        final MockUserCredential mockCredential = MockUserCredential();
        when(
          () => mockFirebaseAuth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          ),
        ).thenAnswer((_) async => mockCredential);

        final UserCredential credential = await authService
            .registerWithEmailAndPassword(email: email, password: password);

        expect(credential, mockCredential);
        verify(
          () => mockFirebaseAuth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          ),
        ).called(1);
      },
    );

    test('signOut calls FirebaseAuth.signOut', () async {
      when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});

      await authService.signOut();

      verify(() => mockFirebaseAuth.signOut()).called(1);
    });

    test('resetPassword calls FirebaseAuth.sendPasswordResetEmail', () async {
      when(
        () => mockFirebaseAuth.sendPasswordResetEmail(email: email),
      ).thenAnswer((_) async {});

      await authService.resetPassword(email);

      verify(
        () => mockFirebaseAuth.sendPasswordResetEmail(email: email),
      ).called(1);
    });

    test('updateProfile does nothing if currentUser is null', () async {
      when(() => mockFirebaseAuth.currentUser).thenReturn(null);
      await authService.updateProfile(
        displayName: 'Jane',
        photoURL: 'http://photo.com',
      );
    });

    test(
      'updateProfile calls updateDisplayName when displayName is provided',
      () async {
        final MockUser mockUser = MockUser();
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.updateDisplayName(any())).thenAnswer((_) async {});
        when(() => mockUser.reload()).thenAnswer((_) async {});

        await authService.updateProfile(displayName: 'Jane');

        verify(() => mockUser.updateDisplayName('Jane')).called(1);
        verifyNever(() => mockUser.updatePhotoURL(any()));
        verify(() => mockUser.reload()).called(1);
      },
    );

    test(
      'updateProfile calls updatePhotoURL when photoURL is provided',
      () async {
        final MockUser mockUser = MockUser();
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.updatePhotoURL(any())).thenAnswer((_) async {});
        when(() => mockUser.reload()).thenAnswer((_) async {});

        await authService.updateProfile(photoURL: 'http://photo.com');

        verify(() => mockUser.updatePhotoURL('http://photo.com')).called(1);
        verifyNever(() => mockUser.updateDisplayName(any()));
        verify(() => mockUser.reload()).called(1);
      },
    );

    test('updateProfile calls both when both are provided', () async {
      final MockUser mockUser = MockUser();
      when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.updateDisplayName(any())).thenAnswer((_) async {});
      when(() => mockUser.updatePhotoURL(any())).thenAnswer((_) async {});
      when(() => mockUser.reload()).thenAnswer((_) async {});

      await authService.updateProfile(
        displayName: 'Jane',
        photoURL: 'http://photo.com',
      );

      verify(() => mockUser.updateDisplayName('Jane')).called(1);
      verify(() => mockUser.updatePhotoURL('http://photo.com')).called(1);
      verify(() => mockUser.reload()).called(1);
    });

    test('changePassword does nothing if currentUser is null', () async {
      when(() => mockFirebaseAuth.currentUser).thenReturn(null);
      await authService.changePassword(
        currentPassword: 'old',
        newPassword: 'new',
      );
    });

    test('changePassword does nothing if user email is null', () async {
      final MockUser mockUser = MockUser();
      when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.email).thenReturn(null);
      await authService.changePassword(
        currentPassword: 'old',
        newPassword: 'new',
      );
    });

    test(
      'changePassword reauthenticates and updates password when currentUser and email are valid',
      () async {
        final MockUser mockUser = MockUser();
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.email).thenReturn('test@example.com');
        when(
          () => mockUser.reauthenticateWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockUser.updatePassword(any())).thenAnswer((_) async {});

        await authService.changePassword(
          currentPassword: 'oldPassword',
          newPassword: 'newPassword',
        );

        verify(() => mockUser.reauthenticateWithCredential(any())).called(1);
        verify(() => mockUser.updatePassword('newPassword')).called(1);
      },
    );
  });
}

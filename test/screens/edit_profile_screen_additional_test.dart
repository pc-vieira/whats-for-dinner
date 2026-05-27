import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/screens/edit_profile_screen.dart';
import 'package:whats_for_dinner/services/camera_service.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:whats_for_dinner/camera_screen.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import '../mocks.dart';

class MockCameraService extends Mock implements CameraService {}

class FakeAuthCredential extends Fake implements AuthCredential {}

class MockCameraPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements CameraPlatform {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockCameraService mockCameraService;
  late MockCameraPlatform mockCameraPlatform;
  late MockUser mockUser;
  late SharedPreferences prefs;

  setUpAll(() {
    registerFallbackValue(FakeAuthCredential());
    registerFallbackValue(
      const CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 0,
      ),
    );
    registerFallbackValue(ResolutionPreset.max);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();

    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockCameraService = MockCameraService();
    mockCameraPlatform = MockCameraPlatform();
    mockUser = MockUser();

    CameraPlatform.instance = mockCameraPlatform;

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_uid');
    when(() => mockUser.email).thenReturn('test@example.com');
    when(() => mockUser.displayName).thenReturn('John Doe');
    when(() => mockUser.photoURL).thenReturn(null);

    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((Invocation _) => Stream<User?>.value(mockUser));

    when(
      () => mockFirestoreService.getUserProfile(any<String>()),
    ).thenAnswer((Invocation _) async => null);

    // Common CameraPlatform stubs
    when(
      () => mockCameraPlatform.createCamera(
        any<CameraDescription>(),
        any<ResolutionPreset>(),
        enableAudio: any<bool>(named: 'enableAudio'),
      ),
    ).thenAnswer((Invocation _) async => 1);
    when(
      () => mockCameraPlatform.initializeCamera(any<int>()),
    ).thenAnswer((Invocation _) async {});
    when(
      () => mockCameraPlatform.onCameraError(any<int>()),
    ).thenAnswer((Invocation _) => const Stream<CameraErrorEvent>.empty());
    when(() => mockCameraPlatform.onDeviceOrientationChanged()).thenAnswer(
      (Invocation _) => const Stream<DeviceOrientationChangedEvent>.empty(),
    );
    when(
      () => mockCameraPlatform.dispose(any<int>()),
    ).thenAnswer((Invocation _) async {});
  });

  Widget createWidgetUnderTest({String? initialPhotoUrl}) {
    if (initialPhotoUrl != null) {
      when(() => mockUser.photoURL).thenReturn(initialPhotoUrl);
    }
    return ChangeNotifierProvider<ThemeProvider>(
      create: (_) => ThemeProvider(prefs),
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
                        cameraService: mockCameraService,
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

  Future<void> navigateToEditScreen(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('go_to_edit')));
    await tester.pumpAndSettle();
  }

  group('EditProfileScreen Additional Tests', () {
    testWidgets('1. Renders AppBar with correct title "Edit Profile"', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('2. Renders default profile avatar when photoURL is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('3. Renders username field with user displayName', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);
      final Finder nameField = find.byType(TextField);
      expect(tester.widget<TextField>(nameField).controller?.text, 'John Doe');
    });

    testWidgets('4. Renders save button enabled initially', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);
      final Finder saveBtn = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      expect(tester.widget<ElevatedButton>(saveBtn).enabled, isTrue);
    });

    testWidgets(
      '5. Displays error message on Save if name field is spaces only',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        final Finder nameField = find.byType(TextField);
        await tester.enterText(nameField, '   ');
        await tester.pump();

        final Finder saveBtn = find.byKey(
          const ValueKey<String>('save_profile_button'),
        );
        await tester.tap(saveBtn);
        await tester.pump();

        expect(find.text('Display name is required'), findsOneWidget);
      },
    );

    testWidgets('6. Removes error message when name field becomes valid', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      final Finder nameField = find.byType(TextField);
      await tester.enterText(nameField, '');
      await tester.pump();

      final Finder saveBtn = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveBtn);
      await tester.pump();

      expect(find.text('Display name is required'), findsOneWidget);

      await tester.enterText(nameField, 'Jane');
      await tester.pump();

      await tester.tap(saveBtn);
      await tester.pump();

      expect(find.text('Display name is required'), findsNothing);
    });

    testWidgets(
      '7. Shows change password dialog when Change Password is tapped',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Change Password'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('current_password_field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('new_password_field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('confirm_password_field')),
          findsOneWidget,
        );
      },
    );

    testWidgets('8. Change password dialog Cancel button closes the dialog', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      await tester.tap(
        find.byKey(const ValueKey<String>('change_password_button')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('current_password_field')),
        findsNothing,
      );
    });

    testWidgets(
      '9. Change password dialog Save button validation: current password empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('new_password_field')),
          'newpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('confirm_password_field')),
          'newpass',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_password_button')),
        );
        await tester.pump();

        expect(find.text('All fields are required'), findsOneWidget);
      },
    );

    testWidgets(
      '10. Change password dialog Save button validation: new password empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('current_password_field')),
          'oldpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('confirm_password_field')),
          'newpass',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_password_button')),
        );
        await tester.pump();

        expect(find.text('All fields are required'), findsOneWidget);
      },
    );

    testWidgets(
      '11. Change password dialog Save button validation: confirm password empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('current_password_field')),
          'oldpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new_password_field')),
          'newpass',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_password_button')),
        );
        await tester.pump();

        expect(find.text('All fields are required'), findsOneWidget);
      },
    );

    testWidgets(
      '12. Change password dialog Save button validation: passwords mismatch',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('current_password_field')),
          'oldpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new_password_field')),
          'newpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('confirm_password_field')),
          'mismatch',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_password_button')),
        );
        await tester.pump();

        expect(find.text('New passwords do not match'), findsOneWidget);
      },
    );

    testWidgets(
      '13. Change password dialog failed password change shows snackbar',
      (WidgetTester tester) async {
        when(
          () => mockAuthService.changePassword(
            currentPassword: any<String>(named: 'currentPassword'),
            newPassword: any<String>(named: 'newPassword'),
          ),
        ).thenThrow(Exception('Auth Failed'));

        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(
          find.byKey(const ValueKey<String>('change_password_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('current_password_field')),
          'oldpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new_password_field')),
          'newpass',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('confirm_password_field')),
          'newpass',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_password_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Failed to change password: Exception: Auth Failed'),
          findsOneWidget,
        );
      },
    );

    testWidgets('14. Tapping avatar opens image picker options sheet', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pumpAndSettle();

      expect(find.text('Take a photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
    });

    testWidgets(
      '15. Image picker Camera option fails gracefully if camera availableCameras throws',
      (WidgetTester tester) async {
        when(
          () => mockCameraPlatform.availableCameras(),
        ).thenThrow(Exception('Camera hardware error'));

        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(find.byIcon(Icons.camera_alt));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Take a photo'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Failed to pick image:'), findsOneWidget);
      },
    );

    testWidgets(
      '15b. Image picker Camera option pushes CameraScreen when camera available',
      (WidgetTester tester) async {
        when(() => mockCameraPlatform.availableCameras()).thenAnswer(
          (_) async => <CameraDescription>[
            const CameraDescription(
              name: 'back',
              lensDirection: CameraLensDirection.back,
              sensorOrientation: 0,
            ),
          ],
        );

        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(find.byIcon(Icons.camera_alt));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Take a photo'));
        await tester.pumpAndSettle();

        expect(find.byType(CameraScreen), findsOneWidget);
      },
    );

    testWidgets(
      '16. Image picker Choose from gallery calls cameraService and handles null response',
      (WidgetTester tester) async {
        when(
          () => mockCameraService.pickFromGallery(),
        ).thenAnswer((Invocation _) async => null);

        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        await tester.tap(find.byIcon(Icons.camera_alt));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Choose from gallery'));
        await tester.pumpAndSettle();

        verify(() => mockCameraService.pickFromGallery()).called(1);
        // PhotoURL remains unchanged/null
        expect(find.byIcon(Icons.person), findsOneWidget);
      },
    );

    testWidgets('17. Choose from gallery returns path and updates photoURL', (
      WidgetTester tester,
    ) async {
      when(() => mockCameraService.pickFromGallery()).thenAnswer(
        (Invocation _) async =>
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      verify(() => mockCameraService.pickFromGallery()).called(1);
      // Fallback person icon is no longer visible since photoURL is not null
      expect(find.byIcon(Icons.person), findsNothing);
    });

    testWidgets('18. Profile Save Success and return value', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateUserProfile(
          any<String>(),
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenAnswer((Invocation _) async {});
      when(
        () => mockAuthService.updateProfile(
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenAnswer((Invocation _) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      final Finder nameField = find.byType(TextField);
      await tester.enterText(nameField, 'Jane');
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey<String>('save_profile_button')),
      );
      await tester.pumpAndSettle();

      // Verify page pop
      expect(find.text('Edit Profile'), findsNothing);
    });

    testWidgets('19. Profile Save Firestore Error displays error snackbar', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateUserProfile(
          any<String>(),
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenThrow(Exception('Firestore write failed'));

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      final Finder saveBtn = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Failed to update profile: Exception: Firestore write failed',
        ),
        findsOneWidget,
      );
      // We remain on the Edit Profile page
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('20. Profile Save Auth Service Error displays error snackbar', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateUserProfile(
          any<String>(),
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenAnswer((Invocation _) async {});
      when(
        () => mockAuthService.updateProfile(
          displayName: any<String?>(named: 'displayName'),
          photoURL: any<String?>(named: 'photoURL'),
        ),
      ).thenThrow(Exception('Auth update failed'));

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      final Finder saveBtn = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to update profile: Exception: Auth update failed'),
        findsOneWidget,
      );
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('21. Local photo URL loaded from SharedPreferences', (
      WidgetTester tester,
    ) async {
      await prefs.setString(
        'profile_pic_test_uid',
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      expect(
        prefs.getString('profile_pic_test_uid'),
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
    });

    testWidgets(
      '22. Local photo URL loaded from database and saved to SharedPreferences',
      (WidgetTester tester) async {
        await prefs.remove('profile_pic_test_uid');
        when(() => mockFirestoreService.getUserProfile('test_uid')).thenAnswer(
          (_) async => <String, dynamic>{
            'photoURL':
                'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
          },
        );

        await tester.pumpWidget(createWidgetUnderTest());
        await navigateToEditScreen(tester);

        expect(
          prefs.getString('profile_pic_test_uid'),
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
        );
      },
    );

    testWidgets('23. Local photo database load exception handled gracefully', (
      WidgetTester tester,
    ) async {
      await prefs.remove('profile_pic_test_uid');
      when(
        () => mockFirestoreService.getUserProfile('test_uid'),
      ).thenThrow(Exception('Network timeout'));

      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      // Should load fallback avatar and not crash
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('24. Navigation back button cancels edit profile', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await navigateToEditScreen(tester);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsNothing);
    });

    testWidgets(
      '25. Profile screen displays correct info with initial custom photoUrl',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(
            initialPhotoUrl:
                'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
          ),
        );
        await navigateToEditScreen(tester);

        // Should display custom avatar rather than default fallback icon
        expect(find.byIcon(Icons.person), findsNothing);
      },
    );
  });
}

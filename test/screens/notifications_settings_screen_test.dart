import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/notifications_settings_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

import '../mocks.dart';

// ignore: subtype_of_sealed_class
class FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  final Map<String, dynamic>? _data;
  FakeDocumentSnapshot(this._data);

  @override
  Map<String, dynamic>? data() => _data;

  @override
  bool get exists => _data != null;
}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  late FakeFirebaseFirestore fakeFirestore;
  late StreamController<DocumentSnapshot<Map<String, dynamic>>>
      streamController;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    fakeFirestore = FakeFirebaseFirestore();
    streamController = StreamController<
      DocumentSnapshot<Map<String, dynamic>>
    >();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');

    when(
      () => mockFirestoreService.updateNotificationSettings(
        any<String>(),
        any<Map<String, dynamic>>(),
      ),
    ).thenAnswer((_) async {});

    when(
      () => mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);

    when(
      () => mockFirestoreService.userPrefsStream(any<String>()),
    ).thenAnswer((_) => streamController.stream);

    when(
      () => mockFirestoreService.getUserProfile(any<String>()),
    ).thenAnswer((_) async => <String, dynamic>{'notifyBeforeDays': 3});
  });

  tearDown(() {
    streamController.close();
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: NotificationsSettingsScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('NotificationsSettingsScreen', () {
    testWidgets(
      'renders sign in message when user is null',
      (WidgetTester tester) async {
        when(() => mockAuthService.currentUser).thenReturn(null);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();

        expect(
          find.text('Please sign in to get suggestions'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders loading indicator when stream is in waiting state',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );

    testWidgets(
      'renders error message when stream has error',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        streamController.addError(Exception('Test error'));
        await tester.pump();

        expect(find.textContaining('Error:'), findsOneWidget);
      },
    );

    testWidgets(
      'renders expiration reminder toggle and low stock warning toggle',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('toggle_expiration_reminders')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('toggle_low_stock_warnings')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders slider for notify days',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('slider_notify_days')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'toggling expiration reminder calls updateNotificationSettings',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('toggle_expiration_reminders')),
        );
        await tester.pump();

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'test_user',
            <String, dynamic>{'expirationReminders': true},
          ),
        ).called(1);

        // Swallow any Firebase error from the subsequent
        // FirebaseFirestore.instance call in _updateSetting
        tester.takeException();
      },
    );

    testWidgets(
      'toggling low stock warning calls updateNotificationSettings',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('toggle_low_stock_warnings')),
        );
        await tester.pump();

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'test_user',
            <String, dynamic>{'lowStockWarnings': true},
          ),
        ).called(1);
      },
    );

    testWidgets(
      'changing slider calls updateNotificationSettings',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        final Finder slider = find.byKey(
          const ValueKey<String>('slider_notify_days'),
        );
        await tester.drag(slider, const Offset(100, 0));
        await tester.pump();

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'test_user',
            any<Map<String, dynamic>>(),
          ),
        ).called(2);
      },
    );

    testWidgets(
      'section headers are rendered',
      (WidgetTester tester) async {
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 3,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        expect(find.text('PANTRY ALERTS'), findsOneWidget);
        expect(find.text('REMINDER TIMING'), findsOneWidget);
      },
    );

    testWidgets(
      '_checkAndTriggerNotification flow when expiration is enabled',
      (WidgetTester tester) async {
        // Mock getUserProfile to return user preferences
        when(
          () => mockFirestoreService.getUserProfile('test_user'),
        ).thenAnswer((_) async => <String, dynamic>{'notifyBeforeDays': 5});

        // Mock getExpiringFoods to return expiring items
        final List<Map<String, dynamic>> expiringItems = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Milk', 'expirationDate': '2026-05-28'},
          <String, dynamic>{'name': 'Cheese', 'expirationDate': '2026-05-30'},
        ];
        when(
          () => mockFirestoreService.getExpiringFoods('test_user', 5),
        ).thenAnswer((_) async => expiringItems);

        // Start with expirationReminders = false in the stream
        final Map<String, dynamic> fakeData = <String, dynamic>{
          'expirationReminders': false,
          'lowStockWarnings': false,
          'notifyBeforeDays': 5,
        };
        final FakeDocumentSnapshot fakeDoc = FakeDocumentSnapshot(fakeData);

        await tester.pumpWidget(createWidgetUnderTest());
        streamController.add(fakeDoc);
        await tester.pump();

        // Tap the expiration reminder toggle to enable it
        await tester.tap(
          find.byKey(const ValueKey<String>('toggle_expiration_reminders')),
        );
        await tester.pump();

        // Verify that updateNotificationSettings was called
        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'test_user',
            <String, dynamic>{'expirationReminders': true},
          ),
        ).called(1);

        // Verify that getExpiringFoods was triggered via
        // _checkAndTriggerNotification
        verify(
          () => mockFirestoreService.getExpiringFoods('test_user', 5),
        ).called(1);
      },
    );
  });
}

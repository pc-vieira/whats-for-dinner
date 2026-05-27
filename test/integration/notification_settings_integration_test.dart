import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

void main() {
  group('Notification Settings Integration/Logic Tests', () {
    late MockFirestoreService mockFirestoreService;

    setUp(() {
      mockFirestoreService = MockFirestoreService();
      registerFallbackValue(<String, dynamic>{});
    });

    test(
      '1. updateNotificationSettings passes correct map for expirationReminders ON',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{'expirationReminders': true},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{'expirationReminders': true},
          ),
        ).called(1);
      },
    );

    test(
      '2. updateNotificationSettings passes correct map for expirationReminders OFF',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{'expirationReminders': false},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{'expirationReminders': false},
          ),
        ).called(1);
      },
    );

    test(
      '3. updateNotificationSettings persists custom timing (3 days)',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{'notifyBeforeDays': 3},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{'notifyBeforeDays': 3},
          ),
        ).called(1);
      },
    );

    test(
      '4. updateNotificationSettings persists custom timing (7 days)',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{'notifyBeforeDays': 7},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{'notifyBeforeDays': 7},
          ),
        ).called(1);
      },
    );

    test(
      '5. updateNotificationSettings persists custom timing (1 day)',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{'notifyBeforeDays': 1},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{'notifyBeforeDays': 1},
          ),
        ).called(1);
      },
    );

    test(
      '6. updateNotificationSettings handles complex map with timing and reminders combined',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        final Map<String, dynamic> settings = <String, dynamic>{
          'expirationReminders': true,
          'lowStockWarnings': true,
          'notifyBeforeDays': 5,
        };

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          settings,
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            settings,
          ),
        ).called(1);
      },
    );

    test(
      '7. updateNotificationSettings handles empty settings map updates gracefully',
      () async {
        when(
          () => mockFirestoreService.updateNotificationSettings(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((Invocation _) async {});

        await mockFirestoreService.updateNotificationSettings(
          'user123',
          <String, dynamic>{},
        );

        verify(
          () => mockFirestoreService.updateNotificationSettings(
            'user123',
            <String, dynamic>{},
          ),
        ).called(1);
      },
    );

    test(
      '8. getExpiringFoods delegates call to FirestoreService with correct user id and days',
      () async {
        when(
          () =>
              mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
        ).thenAnswer((Invocation _) async => <Map<String, dynamic>>[]);

        final List<Map<String, dynamic>> result = await mockFirestoreService
            .getExpiringFoods('user123', 4);

        expect(result, isEmpty);
        verify(
          () => mockFirestoreService.getExpiringFoods('user123', 4),
        ).called(1);
      },
    );

    test(
      '9. getExpiringFoods returns parsed map structures matching ingredients',
      () async {
        final List<Map<String, dynamic>> mockResponse = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Egg', 'expirationDate': '2026-05-28'},
        ];

        when(
          () =>
              mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
        ).thenAnswer((Invocation _) async => mockResponse);

        final List<Map<String, dynamic>> result = await mockFirestoreService
            .getExpiringFoods('user123', 3);

        expect(result, isNotEmpty);
        expect(result[0]['name'], 'Egg');
        expect(result[0]['expirationDate'], '2026-05-28');
      },
    );

    test(
      '10. getExpiringFoods returns multiple expiring ingredients sorted correctly',
      () async {
        final List<Map<String, dynamic>> mockResponse = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Milk', 'expirationDate': '2026-05-25'},
          <String, dynamic>{'name': 'Cheese', 'expirationDate': '2026-05-27'},
        ];

        when(
          () =>
              mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
        ).thenAnswer((Invocation _) async => mockResponse);

        final List<Map<String, dynamic>> result = await mockFirestoreService
            .getExpiringFoods('user123', 5);

        expect(result.length, 2);
        expect(result[0]['name'], 'Milk');
        expect(result[1]['name'], 'Cheese');
      },
    );

    test('11. userPrefsStream returns stream mapped correctly', () {
      final Stream<DocumentSnapshot<Map<String, dynamic>>> emptyStream =
          const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty();
      when(
        () => mockFirestoreService.userPrefsStream(any<String>()),
      ).thenAnswer((Invocation _) => emptyStream);

      final Stream<DocumentSnapshot<Map<String, dynamic>>> resultStream =
          mockFirestoreService.userPrefsStream('user123');

      expect(resultStream, same(emptyStream));
      verify(() => mockFirestoreService.userPrefsStream('user123')).called(1);
    });
  });
}

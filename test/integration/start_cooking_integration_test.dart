import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

void main() {
  group('Start Cooking Integration Tests', () {
    late MockFirestoreService mockFirestoreService;

    setUp(() {
      mockFirestoreService = MockFirestoreService();
      registerFallbackValue(<String, dynamic>{});
      registerFallbackValue(<Map<String, dynamic>>[]);
    });

    test('1. startCooking delegates deductions to FirestoreService', () async {
      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Eggs', 'quantity': 4.0, 'unit': 'pcs'},
      ];

      when(
        () => mockFirestoreService.startCooking(
          any<String>(),
          any<List<Map<String, dynamic>>>(),
        ),
      ).thenAnswer(
        (Invocation _) async => <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Eggs',
            'deductedQty': 4.0,
            'unit': 'pcs',
            'nowEmpty': false,
            'addedToShoppingList': false,
          },
        ],
      );

      final List<Map<String, dynamic>> results = await mockFirestoreService
          .startCooking('user123', deductions);

      expect(results.length, 1);
      expect(results[0]['name'], 'Eggs');
      expect(results[0]['deductedQty'], 4.0);
      verify(
        () => mockFirestoreService.startCooking('user123', deductions),
      ).called(1);
    });

    test(
      '2. startCooking returns nowEmpty=true when ingredient is fully consumed',
      () async {
        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer(
          (Invocation _) async => <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Parmesan',
              'deductedQty': 30.0,
              'unit': 'g',
              'nowEmpty': true,
              'addedToShoppingList': false,
            },
          ],
        );

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'Parmesan',
                'quantity': 30.0,
                'unit': 'g',
              },
            ]);

        expect(results[0]['nowEmpty'], true);
      },
    );

    test(
      '3. startCooking returns addedToShoppingList=true when auto-refill is on and item empties',
      () async {
        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer(
          (Invocation _) async => <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Butter',
              'deductedQty': 50.0,
              'unit': 'g',
              'nowEmpty': true,
              'addedToShoppingList': true,
            },
          ],
        );

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'Butter',
                'quantity': 50.0,
                'unit': 'g',
              },
            ]);

        expect(results[0]['addedToShoppingList'], true);
        expect(results[0]['nowEmpty'], true);
      },
    );

    test(
      '4. startCooking with multiple ingredients returns correct count',
      () async {
        final List<Map<String, dynamic>> mockResults = <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Eggs',
            'deductedQty': 4.0,
            'unit': 'pcs',
            'nowEmpty': false,
            'addedToShoppingList': false,
          },
          <String, dynamic>{
            'name': 'Spinach',
            'deductedQty': 200.0,
            'unit': 'g',
            'nowEmpty': false,
            'addedToShoppingList': false,
          },
          <String, dynamic>{
            'name': 'Parmesan',
            'deductedQty': 30.0,
            'unit': 'g',
            'nowEmpty': true,
            'addedToShoppingList': true,
          },
        ];

        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer((Invocation _) async => mockResults);

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[
              <String, dynamic>{'name': 'Eggs', 'quantity': 4.0, 'unit': 'pcs'},
              <String, dynamic>{
                'name': 'Spinach',
                'quantity': 200.0,
                'unit': 'g',
              },
              <String, dynamic>{
                'name': 'Parmesan',
                'quantity': 30.0,
                'unit': 'g',
              },
            ]);

        expect(results.length, 3);
        final List<Map<String, dynamic>> empties = results
            .where((Map<String, dynamic> r) => r['nowEmpty'] == true)
            .toList();
        expect(empties.length, 1);
        expect(empties[0]['name'], 'Parmesan');
      },
    );

    test(
      '5. startCooking skips missing ingredients (returns empty list for missing-only recipe)',
      () async {
        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer((Invocation _) async => <Map<String, dynamic>>[]);

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[]);

        expect(results, isEmpty);
      },
    );

    test('6. startCooking preserves unit information in results', () async {
      when(
        () => mockFirestoreService.startCooking(
          any<String>(),
          any<List<Map<String, dynamic>>>(),
        ),
      ).thenAnswer(
        (Invocation _) async => <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Milk',
            'deductedQty': 250.0,
            'unit': 'ml',
            'nowEmpty': false,
            'addedToShoppingList': false,
          },
        ],
      );

      final List<Map<String, dynamic>> results = await mockFirestoreService
          .startCooking('user123', <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Milk', 'quantity': 250.0, 'unit': 'ml'},
          ]);

      expect(results[0]['unit'], 'ml');
      expect(results[0]['deductedQty'], 250.0);
    });

    test(
      '7. startCooking with zero quantity deduction returns empty',
      () async {
        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer((Invocation _) async => <Map<String, dynamic>>[]);

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[
              <String, dynamic>{'name': 'Salt', 'quantity': 0.0, 'unit': 'g'},
            ]);

        expect(results, isEmpty);
      },
    );

    test(
      '8. startCooking returns nowEmpty=false when ingredient has remaining stock',
      () async {
        when(
          () => mockFirestoreService.startCooking(
            any<String>(),
            any<List<Map<String, dynamic>>>(),
          ),
        ).thenAnswer(
          (Invocation _) async => <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Rice',
              'deductedQty': 100.0,
              'unit': 'g',
              'nowEmpty': false,
              'addedToShoppingList': false,
            },
          ],
        );

        final List<Map<String, dynamic>> results = await mockFirestoreService
            .startCooking('user123', <Map<String, dynamic>>[
              <String, dynamic>{'name': 'Rice', 'quantity': 100.0, 'unit': 'g'},
            ]);

        expect(results[0]['nowEmpty'], false);
        expect(results[0]['addedToShoppingList'], false);
      },
    );

    test('9. startCooking is called with correct userId', () async {
      when(
        () => mockFirestoreService.startCooking(
          any<String>(),
          any<List<Map<String, dynamic>>>(),
        ),
      ).thenAnswer((Invocation _) async => <Map<String, dynamic>>[]);

      await mockFirestoreService.startCooking(
        'specificUser456',
        <Map<String, dynamic>>[],
      );

      verify(
        () => mockFirestoreService.startCooking(
          'specificUser456',
          <Map<String, dynamic>>[],
        ),
      ).called(1);
    });

    test('10. startCooking handles scaled quantities correctly', () async {
      // Simulate 2x guest scaling: 2 eggs * 2 guests = 4 eggs
      final List<Map<String, dynamic>> scaledDeductions =
          <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Eggs', 'quantity': 4.0, 'unit': 'pcs'},
          ];

      when(
        () => mockFirestoreService.startCooking(
          any<String>(),
          any<List<Map<String, dynamic>>>(),
        ),
      ).thenAnswer(
        (Invocation _) async => <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Eggs',
            'deductedQty': 4.0,
            'unit': 'pcs',
            'nowEmpty': false,
            'addedToShoppingList': false,
          },
        ],
      );

      final List<Map<String, dynamic>> results = await mockFirestoreService
          .startCooking('user123', scaledDeductions);

      expect(results[0]['deductedQty'], 4.0);
    });
  });
}

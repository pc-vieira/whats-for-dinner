import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/shopping_list_screen.dart';
import '../mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);

    // Default mocks
    when(
      () => mockFirestoreService.autoRefillStream(any()),
    ).thenAnswer((Invocation _) => Stream<bool>.value(true));
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (Invocation _) =>
          const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );
  });

  testWidgets('ShoppingListScreen shows empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Your shopping list is empty'), findsOneWidget);
  });

  testWidgets('ShoppingListScreen shows items and toggle', (
    WidgetTester tester,
  ) async {
    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();

    when(() => mockDoc.data()).thenReturn(<String, dynamic>{
      'name': 'Milk',
      'category': 'Dairy',
      'quantity': 1.0,
      'unit': 'L',
      'status': 'Low Stock',
    });
    when(() => mockDoc.id).thenReturn('doc-id');
    when(
      () => mockSnapshot.docs,
    ).thenReturn(<MockQueryDocumentSnapshot>[mockDoc]);

    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Dairy'), findsOneWidget);
    expect(find.text('Low Stock'), findsOneWidget);
    expect(find.text('Auto-Refill: ON'), findsOneWidget);
  });
}

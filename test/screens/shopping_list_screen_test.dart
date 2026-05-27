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
    when(
      () => mockFirestoreService.addToShoppingList(any(), any()),
    ).thenAnswer((Invocation _) async => MockDocumentReference());
    when(
      () => mockFirestoreService.removeFromShoppingList(any(), any()),
    ).thenAnswer((Invocation _) async {});
    when(
      () => mockFirestoreService.clearShoppingList(any()),
    ).thenAnswer((Invocation _) async {});
    when(
      () => mockFirestoreService.setAutoRefill(any(), any()),
    ).thenAnswer((Invocation _) async {});
  });

  testWidgets('ShoppingListScreen shows empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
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
        theme: ThemeData(useMaterial3: false),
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

  testWidgets('ShoppingListScreen leaves bottom space for navigation chrome', (
    WidgetTester tester,
  ) async {
    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();

    when(() => mockDoc.data()).thenReturn(<String, dynamic>{
      'name': 'Milk',
      'category': 'Dairy',
      'quantity': 1.0,
      'unit': 'L',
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
        theme: ThemeData(useMaterial3: false),
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    final ListView listView = tester.widget<ListView>(find.byType(ListView));
    final EdgeInsets padding = listView.padding! as EdgeInsets;

    expect(padding.bottom, greaterThanOrEqualTo(120));
  });

  testWidgets('Manual add dialog works', (WidgetTester tester) async {
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (Invocation _) =>
          const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    // Click Add Item button (now in AppBar)
    await tester.tap(
      find.byKey(const ValueKey<String>('add_shopping_item_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);

    // Fill details
    await tester.enterText(find.byType(TextField).first, 'Bread');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    verify(
      () => mockFirestoreService.addToShoppingList(any(), any()),
    ).called(1);
  });

  testWidgets('Swipe to delete calls service', (WidgetTester tester) async {
    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();

    when(() => mockDoc.data()).thenReturn(<String, dynamic>{
      'name': 'Milk',
      'category': 'Dairy',
      'quantity': 1.0,
      'unit': 'L',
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
        theme: ThemeData(useMaterial3: false),
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    // Swipe
    await tester.drag(find.text('Milk'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    verify(
      () => mockFirestoreService.removeFromShoppingList(any(), 'doc-id'),
    ).called(1);
  });

  testWidgets('Clear list confirmation works', (WidgetTester tester) async {
    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();
    when(() => mockDoc.id).thenReturn('id');
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{'name': 'X'});
    when(
      () => mockSnapshot.docs,
    ).thenReturn(<MockQueryDocumentSnapshot>[mockDoc]);

    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ShoppingListScreen(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
    await tester.pump();

    // Click Clear icon
    await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Clear List?'), findsOneWidget);

    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();

    verify(() => mockFirestoreService.clearShoppingList(any())).called(1);
  });
}

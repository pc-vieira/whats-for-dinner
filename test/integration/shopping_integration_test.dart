import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/shopping_list_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/models/food.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late FirestoreService firestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  const String userId = 'test-user-id';

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    firestoreService = FirestoreService(db: fakeFirestore);
    mockAuthService = MockAuthService();
    mockUser = MockUser();

    when(() => mockUser.uid).thenReturn(userId);
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
  });

  Widget createWidget() {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false),
      home: ShoppingListScreen(
        firestoreService: firestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('Full Shopping Flow Integration', (WidgetTester tester) async {
    // 1. Setup Pantry and Auto-Refill
    await firestoreService.setAutoRefill(userId, true);

    final Food milk = Food(
      name: 'Milk',
      description: 'Test milk',
      quantity: 5.0,
      minThreshold: 2.0,
      category: 'Dairy',
      unit: 'L',
      userId: userId,
    );
    final DocumentReference<Map<String, dynamic>> docRef =
        await firestoreService.addFood(userId, milk.toMap());

    // 2. Trigger auto-refill by dropping quantity
    await firestoreService.updateFood(
      userId,
      docRef.id,
      milk.copyWith(quantity: 1.0).toMap(),
    );

    // 3. Navigate to Shopping List
    await tester.pumpWidget(createWidget());
    await tester.pumpAndSettle();

    // Verify Milk is there
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Low Stock'), findsOneWidget);

    // 4. Manual Add
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Eggs');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Eggs'), findsOneWidget);

    // 5. Swipe to Delete (Milk)
    await tester.drag(find.text('Milk'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsNothing);

    // 6. Clear All (Eggs)
    await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();

    expect(find.text('Your shopping list is empty'), findsOneWidget);
  });
}

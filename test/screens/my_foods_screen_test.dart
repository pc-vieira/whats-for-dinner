import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/my_foods_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

// ignore: subtype_of_sealed_class
class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false, brightness: Brightness.dark),
      home: MyFoodsScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('MyFoodsScreen', () {
    testWidgets('displays "Please sign in" if userId is null', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.currentUser).thenReturn(null);
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('Please sign in to get suggestions'), findsOneWidget);
    });

    testWidgets('displays loading indicator while waiting for data', (
      WidgetTester tester,
    ) async {
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('displays "No foods saved yet" if list is empty', (
      WidgetTester tester,
    ) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      when(
        () => mockSnapshot.docs,
      ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[]);
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('No foods saved yet'), findsOneWidget);
    });

    testWidgets('categorizes and displays foods correctly', (
      WidgetTester tester,
    ) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final DateTime now = DateTime.now();

      final MockQueryDocumentSnapshot mockDoc1 = MockQueryDocumentSnapshot();
      when(() => mockDoc1.id).thenReturn('id1');
      when(() => mockDoc1.data()).thenReturn(<String, dynamic>{
        'name': 'Expired Milk',
        'expirationDate': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
        'quantity': 1,
        'unit': 'bottle',
      });

      final MockQueryDocumentSnapshot mockDoc2 = MockQueryDocumentSnapshot();
      when(() => mockDoc2.id).thenReturn('id2');
      when(() => mockDoc2.data()).thenReturn(<String, dynamic>{
        'name': 'Expiring Soon Eggs',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 2))),
        'quantity': 6,
        'unit': 'pcs',
      });

      final MockQueryDocumentSnapshot mockDoc3 = MockQueryDocumentSnapshot();
      when(() => mockDoc3.id).thenReturn('id3');
      when(() => mockDoc3.data()).thenReturn(<String, dynamic>{
        'name': 'Fresh Apples',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 10))),
        'quantity': 5,
        'unit': 'kg',
      });

      final MockQueryDocumentSnapshot mockDoc4 = MockQueryDocumentSnapshot();
      when(() => mockDoc4.id).thenReturn('id4');
      when(() => mockDoc4.data()).thenReturn(<String, dynamic>{
        'name': 'No Date Bread',
        'quantity': 1,
        'unit': 'loaf',
      });

      when(() => mockSnapshot.docs).thenReturn(
        <QueryDocumentSnapshot<Map<String, dynamic>>>[
          mockDoc1,
          mockDoc2,
          mockDoc3,
          mockDoc4,
        ],
      );
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Expiring Soon'), findsOneWidget);
      expect(find.text('Fresh Items'), findsOneWidget);
      expect(find.text('Added Recently'), findsOneWidget);

      expect(find.text('Expired Milk'), findsOneWidget);
      expect(find.text('Expiring Soon Eggs'), findsOneWidget);
      expect(find.text('Fresh Apples'), findsOneWidget);
      expect(find.text('No Date Bread'), findsOneWidget);
    });

    testWidgets('deletes a food when swiped left', (
      WidgetTester tester,
    ) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();

      when(() => mockDoc.id).thenReturn('id1');
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{
        'name': 'Rice',
        'quantity': 2,
        'unit': 'kg',
      });
      when(
        () => mockSnapshot.docs,
      ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[mockDoc]);
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );
      when(
        () => mockFirestoreService.deleteFood(any<String>(), any<String>()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      await tester.drag(find.text('Rice'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      verify(() => mockFirestoreService.deleteFood('test_user', 'id1'))
          .called(1);
      expect(find.text('Food deleted'), findsOneWidget);
    });

    testWidgets('navigates to AddFoodScreen when add button is pressed', (
      WidgetTester tester,
    ) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      when(
        () => mockSnapshot.docs,
      ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[]);
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // Verify navigation happened by checking for text in AddFoodScreen
      expect(find.text('Add New Food'), findsOneWidget);
    });
  });
}

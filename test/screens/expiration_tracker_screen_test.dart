import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/expiration_tracker_screen.dart';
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
      home: ExpirationTrackerScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('ExpirationTrackerScreen', () {
    testWidgets('categorizes foods correctly', (WidgetTester tester) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final DateTime now = DateTime.now();

      final MockQueryDocumentSnapshot mockDoc1 = MockQueryDocumentSnapshot();
      when(() => mockDoc1.id).thenReturn('id1');
      when(() => mockDoc1.data()).thenReturn(<String, dynamic>{
        'name': 'Expired Milk',
        'expirationDate': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
      });

      final MockQueryDocumentSnapshot mockDoc2 = MockQueryDocumentSnapshot();
      when(() => mockDoc2.id).thenReturn('id2');
      when(() => mockDoc2.data()).thenReturn(<String, dynamic>{
        'name': 'Expiring Soon Eggs',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 2))),
      });

      when(() => mockSnapshot.docs).thenReturn(
        <QueryDocumentSnapshot<Map<String, dynamic>>>[mockDoc1, mockDoc2],
      );
      when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Expiring Soon'), findsOneWidget);
      expect(find.text('Expired Milk'), findsOneWidget);
      expect(find.text('Expiring Soon Eggs'), findsOneWidget);
    });

    testWidgets('deletes food when delete button is pressed', (
      WidgetTester tester,
    ) async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();
      when(() => mockDoc.id).thenReturn('id1');
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{
        'name': 'Milk',
        'expirationDate': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 10)),
        ),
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

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      verify(
        () => mockFirestoreService.deleteFood('test_user', 'id1'),
      ).called(1);
      expect(find.text('Food deleted'), findsOneWidget);
    });
  });
}

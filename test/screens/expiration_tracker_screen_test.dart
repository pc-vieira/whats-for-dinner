import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_for_dinner/screens/expiration_tracker_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
      theme: ThemeData.dark(),
      home: ExpirationTrackerScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('ExpirationTrackerScreen', () {
    testWidgets('categorizes foods correctly', (tester) async {
      final mockSnapshot = MockQuerySnapshot();
      final now = DateTime.now();

      final mockDoc1 = MockQueryDocumentSnapshot();
      when(() => mockDoc1.id).thenReturn('id1');
      when(() => mockDoc1.data()).thenReturn({
        'name': 'Expired Milk',
        'expirationDate': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
      });

      final mockDoc2 = MockQueryDocumentSnapshot();
      when(() => mockDoc2.id).thenReturn('id2');
      when(() => mockDoc2.data()).thenReturn({
        'name': 'Expiring Soon Eggs',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 2))),
      });

      when(() => mockSnapshot.docs).thenReturn([mockDoc1, mockDoc2]);
      when(
        () => mockFirestoreService.foodsStream(any()),
      ).thenAnswer((_) => Stream.value(mockSnapshot));

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Expiring Soon'), findsOneWidget);
      expect(find.text('Expired Milk'), findsOneWidget);
      expect(find.text('Expiring Soon Eggs'), findsOneWidget);
    });

    testWidgets('deletes food when delete button is pressed', (tester) async {
      final mockSnapshot = MockQuerySnapshot();
      final mockDoc = MockQueryDocumentSnapshot();
      when(() => mockDoc.id).thenReturn('id1');
      when(() => mockDoc.data()).thenReturn({
        'name': 'Milk',
        'expirationDate': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 10)),
        ),
      });

      when(() => mockSnapshot.docs).thenReturn([mockDoc]);
      when(
        () => mockFirestoreService.foodsStream(any()),
      ).thenAnswer((_) => Stream.value(mockSnapshot));
      when(
        () => mockFirestoreService.deleteFood(any(), any()),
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

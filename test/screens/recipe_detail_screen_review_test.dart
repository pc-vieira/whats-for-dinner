import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

// ignore: subtype_of_sealed_class
class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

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
    when(() => mockUser.displayName).thenReturn('Test Chef');
    final MockQuerySnapshot emptySnapshot = MockQuerySnapshot();
    when(() => emptySnapshot.docs).thenReturn(<MockQueryDocumentSnapshot>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(emptySnapshot),
    );
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(emptySnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
  });

  Widget createWidgetUnderTest(Map<String, dynamic> recipe) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false, brightness: Brightness.dark),
      home: RecipeDetailScreen(
        recipe: recipe,
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('RecipeDetailScreen - Reviews', () {
    final Map<String, dynamic> recipe = <String, dynamic>{
      'id': 'r1',
      'title': 'Test Recipe',
      'ingredients': <dynamic>[],
      'reviews': <dynamic>[],
      'averageRating': 0.0,
    };

    testWidgets('should display "No reviews yet" when reviews list is empty', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      when(() => mockFirestoreService.getRecipeStream(any())).thenAnswer(
        (Invocation _) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(
          MockDocumentSnapshot(),
        ),
      );

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      // Scroll down to reach reviews section below the start cooking button
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(
        find.text('No reviews yet. Be the first to review!'),
        findsOneWidget,
      );
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('should display existing reviews', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{
        'reviews': <Map<String, dynamic>>[
          <String, dynamic>{
            'userId': 'other_user',
            'rating': 5.0,
            'comment': 'Amazing!',
            'authorName': 'John Doe',
            'createdAt': Timestamp.now(),
          },
        ],
        'averageRating': 5.0,
      });

      when(() => mockFirestoreService.getRecipeStream(any())).thenAnswer(
        (Invocation _) =>
            Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      // Scroll down to reach reviews section below the start cooking button
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('Amazing!'), findsOneWidget);
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('should allow submitting a review', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{
        'reviews': <dynamic>[],
        'averageRating': 0.0,
      });

      when(() => mockFirestoreService.getRecipeStream(any())).thenAnswer(
        (Invocation _) =>
            Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );
      when(
        () => mockFirestoreService.addReview(any(), any()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      // Enter comment
      await tester.enterText(find.byType(TextField), 'Great recipe!');
      await tester.pump();

      // Scroll down to ensure reviews are reachable
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      final Finder starsFinder = find.byIcon(Icons.star_border).at(3);
      await tester.tap(starsFinder);
      await tester.pump();

      // Ensure submit button is visible
      final Finder submitFinder = find.text('Submit Review');
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      verify(() => mockFirestoreService.addReview('r1', any())).called(1);
    });
  });
}

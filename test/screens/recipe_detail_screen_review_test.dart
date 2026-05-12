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
  });

  Widget createWidgetUnderTest(Map<String, dynamic> recipe) {
    return MaterialApp(
      theme: ThemeData.dark(),
      home: RecipeDetailScreen(
        recipe: recipe,
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('RecipeDetailScreen - Reviews', () {
    final recipe = {
      'id': 'r1',
      'title': 'Test Recipe',
      'ingredients': [],
      'reviews': [],
      'averageRating': 0.0,
    };

    testWidgets('should display "No reviews yet" when reviews list is empty', (
      tester,
    ) async {
      when(
        () => mockFirestoreService.getRecipeStream(any()),
      ).thenAnswer((_) => Stream.value(MockDocumentSnapshot()));

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      expect(
        find.text('No reviews yet. Be the first to review!'),
        findsOneWidget,
      );
    });

    testWidgets('should display existing reviews', (tester) async {
      final mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn({
        'reviews': [
          {
            'userId': 'other_user',
            'rating': 5.0,
            'comment': 'Amazing!',
            'authorName': 'John Doe',
            'createdAt': Timestamp.now(),
          },
        ],
        'averageRating': 5.0,
      });

      when(
        () => mockFirestoreService.getRecipeStream(any()),
      ).thenAnswer((_) => Stream.value(mockDoc));

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('Amazing!'), findsOneWidget);
    });

    testWidgets('should allow submitting a review', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      final mockDoc = MockDocumentSnapshot();
      when(
        () => mockDoc.data(),
      ).thenReturn({'reviews': [], 'averageRating': 0.0});

      when(
        () => mockFirestoreService.getRecipeStream(any()),
      ).thenAnswer((_) => Stream.value(mockDoc));
      when(
        () => mockFirestoreService.addReview(any(), any()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      // Enter comment
      await tester.enterText(find.byType(TextField), 'Great recipe!');
      await tester.pump();

      // Ensure the stars are visible (scroll if necessary)
      final starsFinder = find.byIcon(Icons.star_border).at(3);
      await tester.ensureVisible(starsFinder);
      await tester.tap(starsFinder);
      await tester.pump();

      // Ensure submit button is visible
      final submitFinder = find.text('Submit Review');
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      verify(() => mockFirestoreService.addReview('r1', any())).called(1);
    });
  });
}

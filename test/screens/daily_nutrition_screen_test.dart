import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/daily_nutrition_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/nutrition_service.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';

class MockNutritionService extends Mock implements NutritionService {}
class MockAuthService extends Mock implements AuthService {}
class MockUser extends Mock implements User {}
class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late MockNutritionService mockNutritionService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  late MockDocumentSnapshot mockSnapshot;

  setUpAll(() {
    registerFallbackValue(DateTime.now());
  });

  setUp(() {
    mockNutritionService = MockNutritionService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    mockSnapshot = MockDocumentSnapshot();

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockNutritionService.getCalorieGoal(any())).thenAnswer((_) async => 2000);
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
      ],
      home: DailyNutritionScreen(
        nutritionService: mockNutritionService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('renders daily nutrition dashboard with default goal and no meals',
      (WidgetTester tester) async {
    when(() => mockNutritionService.nutritionLogStream(
          userId: any(named: 'userId'),
          date: any(named: 'date'),
        )).thenAnswer((_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockSnapshot));
    when(() => mockSnapshot.exists).thenReturn(false);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Daily Nutrition'), findsOneWidget);
    expect(find.text('0'), findsAny); // Consumed calories: 0
    expect(find.text('/ 2000 kcal'), findsOneWidget);
    expect(find.text('No meals logged yet today'), findsOneWidget);
  });

  testWidgets('renders list of logged meals and calculated totals',
      (WidgetTester tester) async {
    final List<Map<String, dynamic>> meals = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'Grilled Salmon Bowl',
        'category': 'Fish',
        'calories': 540,
        'protein': 42,
        'carbs': 38,
        'fat': 22,
        'loggedAt': Timestamp.fromDate(DateTime(2026, 5, 25, 12, 30)), // Lunch
      },
      <String, dynamic>{
        'title': 'Beef Pho',
        'category': 'Beef',
        'calories': 420,
        'protein': 30,
        'carbs': 45,
        'fat': 12,
        'loggedAt': Timestamp.fromDate(DateTime(2026, 5, 25, 19, 0)), // Dinner
      }
    ];

    when(() => mockNutritionService.nutritionLogStream(
          userId: any(named: 'userId'),
          date: any(named: 'date'),
        )).thenAnswer((_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockSnapshot));
    when(() => mockSnapshot.exists).thenReturn(true);
    when(() => mockSnapshot.data()).thenReturn(<String, dynamic>{'meals': meals});

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(); // Start animations
    await tester.pumpAndSettle();

    // Verify totals: 540 + 420 = 960 calories
    // Protein: 42 + 30 = 72g
    // Carbs: 38 + 45 = 83g
    // Fat: 22 + 12 = 34g
    expect(find.text('960'), findsOneWidget);
    expect(find.text('/ 2000 kcal'), findsOneWidget);

    expect(find.text('72g'), findsOneWidget); // Protein
    expect(find.text('83g'), findsOneWidget); // Carbs
    expect(find.text('34g'), findsOneWidget); // Fat

    // Verify meals list
    expect(find.text('Grilled Salmon Bowl'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('540 kcal'), findsOneWidget);

    expect(find.text('Beef Pho'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('420 kcal'), findsOneWidget);
  });
}

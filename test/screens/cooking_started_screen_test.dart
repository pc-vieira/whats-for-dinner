import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/cooking_started_screen.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';

class MockNavigatorObserver extends Mock implements NavigatorObserver {}

class _RouteFake extends Fake implements Route<dynamic> {}

void main() {
  late MockNavigatorObserver mockNavigatorObserver;

  setUpAll(() {
    registerFallbackValue(_RouteFake());
  });

  setUp(() {
    mockNavigatorObserver = MockNavigatorObserver();
  });

  Widget createWidget({
    String recipeName = 'Test Recipe',
    List<Map<String, dynamic>> deductionResults =
        const <Map<String, dynamic>>[],
    List<Map<String, dynamic>> missingIngredients =
        const <Map<String, dynamic>>[],
    List<String>? instructions,
  }) {
    return MaterialApp(
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
      ],
      supportedLocales: const <Locale>[Locale('en')],
      home: CookingStartedScreen(
        recipeName: recipeName,
        deductionResults: deductionResults,
        missingIngredients: missingIngredients,
        instructions: instructions,
      ),
      navigatorObservers: <NavigatorObserver>[mockNavigatorObserver],
    );
  }

  group('CookingStartedScreen', () {
    testWidgets('renders cooking started title and checkmark', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      expect(find.text('Cooking Started!'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(
        find.text('Ingredients have been deducted from your digital pantry'),
        findsOneWidget,
      );
    });

    testWidgets('shows deducted items section with correct name and quantity', (
      WidgetTester tester,
    ) async {
      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Flour',
          'deductedQty': 2,
          'unit': 'cups',
          'nowEmpty': false,
          'addedToShoppingList': false,
        },
        <String, dynamic>{
          'name': 'Sugar',
          'deductedQty': 1,
          'unit': 'tbsp',
          'nowEmpty': false,
          'addedToShoppingList': false,
        },
      ];

      await tester.pumpWidget(createWidget(deductionResults: deductions));
      await tester.pumpAndSettle();

      expect(find.text('Deducted from Pantry'), findsOneWidget);
      expect(find.text('Flour'), findsOneWidget);
      expect(find.text('Sugar'), findsOneWidget);
      expect(find.text('-2 cups'), findsOneWidget);
      expect(find.text('-1 tbsp'), findsOneWidget);
    });

    testWidgets('shows "now empty" badge for items with nowEmpty == true', (
      WidgetTester tester,
    ) async {
      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Salt',
          'deductedQty': 1,
          'unit': 'tsp',
          'nowEmpty': true,
          'addedToShoppingList': false,
        },
      ];

      await tester.pumpWidget(createWidget(deductionResults: deductions));
      await tester.pumpAndSettle();

      expect(find.text('NOW EMPTY'), findsOneWidget);
    });

    testWidgets('hides deducted section when list is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        createWidget(deductionResults: <Map<String, dynamic>>[]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Deducted from Pantry'), findsNothing);
    });

    testWidgets('shows missing ingredients section', (
      WidgetTester tester,
    ) async {
      final List<Map<String, dynamic>> missing = <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Eggs', 'quantity': 3, 'unit': 'pcs'},
        <String, dynamic>{'name': 'Butter', 'quantity': 100, 'unit': 'g'},
      ];

      await tester.pumpWidget(createWidget(missingIngredients: missing));
      await tester.pumpAndSettle();

      expect(find.text('Missing'), findsOneWidget);
      expect(find.text('Eggs'), findsOneWidget);
      expect(find.text('3 pcs'), findsOneWidget);
      expect(find.text('Butter'), findsOneWidget);
      expect(find.text('100 g'), findsOneWidget);
    });

    testWidgets('hides missing section when list is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        createWidget(missingIngredients: <Map<String, dynamic>>[]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Missing'), findsNothing);
    });

    testWidgets(
      'shows auto-refill banner when items have addedToShoppingList',
      (WidgetTester tester) async {
        final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Milk',
            'deductedQty': 1,
            'unit': 'L',
            'nowEmpty': true,
            'addedToShoppingList': true,
          },
        ];

        await tester.pumpWidget(createWidget(deductionResults: deductions));
        await tester.pumpAndSettle();

        expect(find.text('Added to Shopping List'), findsOneWidget);
        expect(
          find.textContaining('was added to your shopping list'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hides auto-refill banner when no items have addedToShoppingList',
      (WidgetTester tester) async {
        final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Milk',
            'deductedQty': 1,
            'unit': 'L',
            'nowEmpty': true,
            'addedToShoppingList': false,
          },
        ];

        await tester.pumpWidget(createWidget(deductionResults: deductions));
        await tester.pumpAndSettle();

        expect(find.text('Added to Shopping List'), findsNothing);
      },
    );

    testWidgets(
      'shows cooking instructions in expansion tile when instructions provided',
      (WidgetTester tester) async {
        final List<String> instructions = <String>[
          'Preheat the oven to 180°C',
          'Mix flour and sugar in a bowl',
          'Bake for 30 minutes',
        ];

        await tester.pumpWidget(createWidget(instructions: instructions));
        await tester.pumpAndSettle();

        expect(find.text('Cooking Instructions'), findsOneWidget);
        expect(
          find.text('No instructions available for this recipe.'),
          findsNothing,
        );

        await tester.tap(find.text('Cooking Instructions'));
        await tester.pumpAndSettle();

        expect(find.text('1'), findsOneWidget);
        expect(find.text('Preheat the oven to 180°C'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Mix flour and sugar in a bowl'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Bake for 30 minutes'), findsOneWidget);
      },
    );

    testWidgets('shows "no instructions available" when instructions is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidget(instructions: null));
      await tester.pumpAndSettle();

      expect(
        find.text('No instructions available for this recipe.'),
        findsOneWidget,
      );
      expect(find.text('Cooking Instructions'), findsNothing);
    });

    testWidgets(
      'shows "no instructions available" when instructions is empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(createWidget(instructions: <String>[]));
        await tester.pumpAndSettle();

        expect(
          find.text('No instructions available for this recipe.'),
          findsOneWidget,
        );
        expect(find.text('Cooking Instructions'), findsNothing);
      },
    );

    testWidgets('Done button pops the screen', (WidgetTester tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      final Finder doneButton = find.text('Done \u2014 Back to Recipe');
      expect(doneButton, findsOneWidget);

      await tester.tap(doneButton);
      await tester.pumpAndSettle();

      verify(() => mockNavigatorObserver.didPop(any(), any())).called(1);
    });
  });
}

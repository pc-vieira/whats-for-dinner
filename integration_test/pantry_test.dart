import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:whats_for_dinner/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Acceptance Tests - WhatsForDinner', () {
    // ----------------------------------------------------------------
    // Cenário 1: Adicionar um ingrediente à despensa
    // ----------------------------------------------------------------
    // DADO QUE o utilizador abre a app
    // QUANDO escreve "Tomate" no campo de ingrediente
    //   E prime o botão "Adicionar"
    // ENTÃO o ingrediente "Tomate" deve aparecer na lista da despensa
    // ----------------------------------------------------------------
    testWidgets(
      'Cenário 1: Adicionar ingrediente à despensa',
      (WidgetTester tester) async {
        // DADO QUE o utilizador abre a app
        await tester.pumpWidget(const WhatsForDinnerApp());
        await tester.pumpAndSettle();

        // Verificar que a app arranca com a despensa vazia
        expect(find.byKey(const Key('emptyMessage')), findsOneWidget);
        expect(find.byKey(const Key('ingredientList')), findsNothing);

        // QUANDO escreve "Tomate" no campo de ingrediente
        await tester.enterText(
          find.byKey(const Key('ingredientInput')),
          'Tomate',
        );
        await tester.pumpAndSettle();

        // E prime o botão "Adicionar"
        await tester.tap(find.byKey(const Key('addButton')));
        await tester.pumpAndSettle();

        // ENTÃO "Tomate" deve aparecer na lista da despensa
        expect(find.byKey(const Key('ingredientList')), findsOneWidget);
        expect(find.text('Tomate'), findsOneWidget);

        // E a mensagem de lista vazia já não deve estar visível
        expect(find.byKey(const Key('emptyMessage')), findsNothing);
      },
    );

    // ----------------------------------------------------------------
    // Cenário 2: Adicionar múltiplos ingredientes
    // ----------------------------------------------------------------
    // DADO QUE o utilizador abre a app
    // QUANDO adiciona "Frango", depois "Massa" e depois "Alho"
    // ENTÃO os três ingredientes devem aparecer na lista
    // ----------------------------------------------------------------
    testWidgets(
      'Cenário 2: Adicionar múltiplos ingredientes',
      (WidgetTester tester) async {
        await tester.pumpWidget(const WhatsForDinnerApp());
        await tester.pumpAndSettle();

        final ingredients = ['Frango', 'Massa', 'Alho'];

        for (final ingredient in ingredients) {
          await tester.enterText(
            find.byKey(const Key('ingredientInput')),
            ingredient,
          );
          await tester.tap(find.byKey(const Key('addButton')));
          await tester.pumpAndSettle();
        }

        // Todos os ingredientes devem estar visíveis
        for (final ingredient in ingredients) {
          expect(find.text(ingredient), findsOneWidget);
        }

        // A lista deve ter exatamente 3 itens
        expect(find.byType(Card), findsNWidgets(3));
      },
    );

    // ----------------------------------------------------------------
    // Cenário 3: Campo vazio não adiciona ingrediente
    // ----------------------------------------------------------------
    // DADO QUE o utilizador abre a app
    // QUANDO prime "Adicionar" sem escrever nada
    // ENTÃO a lista continua vazia
    // ----------------------------------------------------------------
    testWidgets(
      'Cenário 3: Não adicionar ingrediente com campo vazio',
      (WidgetTester tester) async {
        await tester.pumpWidget(const WhatsForDinnerApp());
        await tester.pumpAndSettle();

        // Tenta adicionar sem escrever nada
        await tester.tap(find.byKey(const Key('addButton')));
        await tester.pumpAndSettle();

        // A lista deve continuar vazia
        expect(find.byKey(const Key('emptyMessage')), findsOneWidget);
        expect(find.byKey(const Key('ingredientList')), findsNothing);
      },
    );

    // ----------------------------------------------------------------
    // Cenário 4: Remover um ingrediente da despensa
    // ----------------------------------------------------------------
    // DADO QUE o utilizador tem "Tomate" na despensa
    // QUANDO prime o botão de apagar ao lado de "Tomate"
    // ENTÃO "Tomate" deve desaparecer da lista
    // ----------------------------------------------------------------
    testWidgets(
      'Cenário 4: Remover ingrediente da despensa',
      (WidgetTester tester) async {
        await tester.pumpWidget(const WhatsForDinnerApp());
        await tester.pumpAndSettle();

        // Adicionar "Tomate"
        await tester.enterText(
          find.byKey(const Key('ingredientInput')),
          'Tomate',
        );
        await tester.tap(find.byKey(const Key('addButton')));
        await tester.pumpAndSettle();

        expect(find.text('Tomate'), findsOneWidget);

        // Apagar "Tomate"
        await tester.tap(find.byKey(const Key('delete_0')));
        await tester.pumpAndSettle();

        // "Tomate" já não deve estar na lista
        expect(find.text('Tomate'), findsNothing);
        expect(find.byKey(const Key('emptyMessage')), findsOneWidget);
      },
    );
  });
}
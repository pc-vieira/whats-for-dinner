import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/main.dart';

void main() {
  group('Widget Tests - PantryScreen', () {
    testWidgets('Mostra mensagem vazia ao arrancar', (tester) async {
      await tester.pumpWidget(const WhatsForDinnerApp());
      expect(find.byKey(const Key('emptyMessage')), findsOneWidget);
    });

    testWidgets('Campo de texto está presente', (tester) async {
      await tester.pumpWidget(const WhatsForDinnerApp());
      expect(find.byKey(const Key('ingredientInput')), findsOneWidget);
      expect(find.byKey(const Key('addButton')), findsOneWidget);
    });
  });
}
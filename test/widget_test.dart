import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/main.dart';

void main() {
  testWidgets('Home page displays correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text("What's For Dinner"), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_menu), findsOneWidget);
    expect(find.text('Manage your food and recipes'), findsOneWidget);
    expect(find.byKey(const ValueKey('view_recipes_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('my_foods_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('open_camera_button')), findsOneWidget);
  });
}

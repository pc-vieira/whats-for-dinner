import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/notification_service.dart';

class MockCallback extends Mock {
  void call();
}

Widget buildTestApp() {
  return const MaterialApp(home: SizedBox());
}

extension on WidgetTester {
  BuildContext getAnyContext() {
    return element(find.byType(SizedBox));
  }
}

void main() {
  tearDown(() {
    NotificationService.dismiss();
  });

  group('NotificationService', () {
    test('dismiss does nothing when no entry exists', () {
      expect(() => NotificationService.dismiss(), returnsNormally);
    });

    testWidgets('show then dismiss removes the overlay', (
      WidgetTester tester,
    ) async {
      final MockCallback onTap = MockCallback();

      await tester.pumpWidget(buildTestApp());
      final BuildContext context = tester.getAnyContext();

      NotificationService.show(
        context,
        title: 'Test Title',
        body: 'Test Body',
        onTap: onTap.call,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Test Title'), findsOneWidget);
      expect(find.text('Test Body'), findsOneWidget);

      NotificationService.dismiss();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Test Title'), findsNothing);
      expect(find.text('Test Body'), findsNothing);
    });

    testWidgets('show displays title and body text', (
      WidgetTester tester,
    ) async {
      final MockCallback onTap = MockCallback();

      await tester.pumpWidget(buildTestApp());
      final BuildContext context = tester.getAnyContext();

      NotificationService.show(
        context,
        title: 'Notification Title',
        body: 'Notification Body',
        onTap: onTap.call,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Notification Title'), findsOneWidget);
      expect(find.text('Notification Body'), findsOneWidget);
    });

    testWidgets('tapping notification calls onTap', (
      WidgetTester tester,
    ) async {
      final MockCallback onTap = MockCallback();

      await tester.pumpWidget(buildTestApp());
      final BuildContext context = tester.getAnyContext();

      NotificationService.show(
        context,
        title: 'Title',
        body: 'Body',
        onTap: onTap.call,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Title'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verify(() => onTap()).called(1);
    });

    testWidgets('notification auto-dismisses after timeout', (
      WidgetTester tester,
    ) async {
      final MockCallback onTap = MockCallback();

      await tester.pumpWidget(buildTestApp());
      final BuildContext context = tester.getAnyContext();

      NotificationService.show(
        context,
        title: 'Auto Dismiss',
        body: 'Will disappear',
        onTap: onTap.call,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Auto Dismiss'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Auto Dismiss'), findsNothing);
      expect(find.text('Will disappear'), findsNothing);
    });

    testWidgets('notification overlay has expected structure', (
      WidgetTester tester,
    ) async {
      final MockCallback onTap = MockCallback();

      await tester.pumpWidget(buildTestApp());
      final BuildContext context = tester.getAnyContext();

      NotificationService.show(
        context,
        title: 'Structure Title',
        body: 'Structure Body',
        onTap: onTap.call,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(find.text('now'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active), findsOneWidget);
      expect(find.text('Structure Title'), findsOneWidget);
      expect(find.text('Structure Body'), findsOneWidget);
    });
  });
}

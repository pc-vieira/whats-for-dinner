import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/widgets/scan_overlays.dart';

void main() {
  group('ViewfinderPainter', () {
    test('shouldRepaint returns false for same instance type', () {
      const ViewfinderPainter painter = ViewfinderPainter();
      const ViewfinderPainter other = ViewfinderPainter();

      expect(painter.shouldRepaint(other), false);
    });

    testWidgets('paints viewfinder overlay on canvas', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 400,
            child: CustomPaint(
              painter: const ViewfinderPainter(),
            ),
          ),
        ),
      );
      await tester.pump();
      // paint() was called; verify no crash
      expect(find.byType(SizedBox), findsOneWidget);
    });
  });

  group('ReceiptViewfinderPainter', () {
    test('shouldRepaint returns false when all params are the same', () {
      const ReceiptViewfinderPainter painter = ReceiptViewfinderPainter();
      const ReceiptViewfinderPainter other = ReceiptViewfinderPainter();

      expect(painter.shouldRepaint(other), false);
    });

    test('shouldRepaint returns true when wScale changes', () {
      const ReceiptViewfinderPainter painter = ReceiptViewfinderPainter(
        wScale: 1.0,
      );
      const ReceiptViewfinderPainter other = ReceiptViewfinderPainter(
        wScale: 0.8,
      );

      expect(painter.shouldRepaint(other), true);
    });

    test('shouldRepaint returns true when hScale changes', () {
      const ReceiptViewfinderPainter painter = ReceiptViewfinderPainter(
        hScale: 1.0,
      );
      const ReceiptViewfinderPainter other = ReceiptViewfinderPainter(
        hScale: 0.8,
      );

      expect(painter.shouldRepaint(other), true);
    });

    test('shouldRepaint returns false when color changes (not checked)', () {
      const ReceiptViewfinderPainter painter = ReceiptViewfinderPainter(
        color: Colors.blue,
      );
      const ReceiptViewfinderPainter other = ReceiptViewfinderPainter(
        color: Colors.green,
      );

      expect(painter.shouldRepaint(other), false);
    });

    testWidgets('paints receipt viewfinder overlay with default params', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 500,
            child: CustomPaint(
              painter: const ReceiptViewfinderPainter(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('paints receipt viewfinder with custom scale and color', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 600,
            height: 700,
            child: CustomPaint(
              painter: const ReceiptViewfinderPainter(
                wScale: 0.5,
                hScale: 0.8,
                color: Colors.green,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SizedBox), findsOneWidget);
    });
  });
}

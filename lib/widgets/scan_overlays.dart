import 'package:flutter/material.dart';

class ViewfinderPainter extends CustomPainter {
  const ViewfinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const Color primaryColor = Color(0xFF2196F3);

    final Paint overlayPaint = Paint()
      ..color = Colors.black.withAlpha(160)
      ..style = PaintingStyle.fill;

    final double w = size.width * 0.8;
    final double h = w * 0.6;
    final double left = (size.width - w) / 2;
    final double top = (size.height - h) / 2;

    final Rect viewfinderRect = Rect.fromLTWH(left, top, w, h);
    final RRect rrect = RRect.fromRectAndRadius(
      viewfinderRect,
      const Radius.circular(20),
    );

    final Path path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, overlayPaint);

    final Paint borderPaint = Paint()
      ..color = primaryColor.withAlpha(50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    final Paint bracketPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    const double cl = 40.0;
    const double cr = 20.0;

    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cl)
        ..lineTo(left, top + cr)
        ..quadraticBezierTo(left, top, left + cr, top)
        ..lineTo(left + cl, top),
      bracketPaint,
    );

    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top)
        ..lineTo(left + w - cr, top)
        ..quadraticBezierTo(left + w, top, left + w, top + cr)
        ..lineTo(left + w, top + cl),
      bracketPaint,
    );

    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + h - cl)
        ..lineTo(left, top + h - cr)
        ..quadraticBezierTo(left, top + h, left + cr, top + h)
        ..lineTo(left + cl, top + h),
      bracketPaint,
    );

    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top + h)
        ..lineTo(left + w - cr, top + h)
        ..quadraticBezierTo(left + w, top + h, left + w, top + h - cr)
        ..lineTo(left + w, top + h - cl),
      bracketPaint,
    );

    final Paint scanLinePaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          primaryColor.withAlpha(0),
          primaryColor.withAlpha(150),
          primaryColor.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(left, top + h * 0.4, w, 2))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(left, top + h * 0.5),
      Offset(left + w, top + h * 0.5),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ReceiptViewfinderPainter extends CustomPainter {
  const ReceiptViewfinderPainter({
    this.wScale = 1.0,
    this.hScale = 1.0,
    this.color = const Color(0xFF007AFF),
  });
  final double wScale;
  final double hScale;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Color primaryColor = color;

    final Paint overlayPaint = Paint()
      ..color = Colors.black.withAlpha(160)
      ..style = PaintingStyle.fill;

    final double w = size.width * 0.75 * wScale;
    final double h = size.height * 0.65 * hScale;
    final double left = (size.width - w) / 2;
    final double top = (size.height - h) / 2;

    final Rect viewfinderRect = Rect.fromLTWH(left, top, w, h);
    final RRect rrect = RRect.fromRectAndRadius(
      viewfinderRect,
      const Radius.circular(16),
    );

    final Path path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, overlayPaint);

    final Paint borderPaint = Paint()
      ..color = primaryColor.withAlpha(60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    final Paint bracketPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    const double cl = 32.0;
    const double cr = 16.0;

    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cl)
        ..lineTo(left, top + cr)
        ..quadraticBezierTo(left, top, left + cr, top)
        ..lineTo(left + cl, top),
      bracketPaint,
    );

    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top)
        ..lineTo(left + w - cr, top)
        ..quadraticBezierTo(left + w, top, left + w, top + cr)
        ..lineTo(left + w, top + cl),
      bracketPaint,
    );

    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + h - cl)
        ..lineTo(left, top + h - cr)
        ..quadraticBezierTo(left, top + h, left + cr, top + h)
        ..lineTo(left + cl, top + h),
      bracketPaint,
    );

    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top + h)
        ..lineTo(left + w - cr, top + h)
        ..quadraticBezierTo(left + w, top + h, left + w, top + h - cr)
        ..lineTo(left + w, top + h - cl),
      bracketPaint,
    );

    final Paint scanLinePaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          primaryColor.withAlpha(0),
          primaryColor.withAlpha(140),
          primaryColor.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(left, top + h * 0.4, w, 2))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(left, top + h * 0.5),
      Offset(left + w, top + h * 0.5),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant ReceiptViewfinderPainter oldDelegate) =>
      oldDelegate.wScale != wScale || oldDelegate.hScale != hScale;
}

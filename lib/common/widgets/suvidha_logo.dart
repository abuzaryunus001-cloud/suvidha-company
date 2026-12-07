
import 'package:flutter/material.dart';

class SuvidhaLogo extends StatelessWidget {
  final double badgeSize;
  final double textSize;

  const SuvidhaLogo({
    super.key,
    this.badgeSize = 42,
    this.textSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(9),
          ),
          child: CustomPaint(
            painter: SCPainter(),
            size: Size(badgeSize, badgeSize),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'SUVIDHA COMPANY',
          style: TextStyle(
            color: Colors.black,
            fontSize: textSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class SCPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    canvas.scale(size.width / 100, size.height / 100);

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // S letter
    final sPath = Path()
      ..moveTo(43, 20)
      ..lineTo(24, 20)
      ..cubicTo(9, 20, 9, 39, 24, 44)
      ..lineTo(35, 48)
      ..cubicTo(52, 54, 47, 78, 30, 78)
      ..lineTo(12, 78);

    canvas.drawPath(sPath, paint);

    // C letter
    final cPath = Path()
      ..moveTo(89, 27)
      ..cubicTo(82, 17, 74, 14, 65, 14)
      ..cubicTo(47, 14, 47, 78, 65, 78)
      ..cubicTo(75, 78, 83, 74, 89, 65);

    canvas.drawPath(cPath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SCPainter oldDelegate) {
    return false;
  }
}

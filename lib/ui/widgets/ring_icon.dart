import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The four state rings: empty, line, half, filled check (web `ringSVG`).
class RingIcon extends StatelessWidget {
  const RingIcon({
    super.key,
    required this.state,
    required this.color,
    this.size = 22,
    this.checkColor,
  });

  final int state;
  final Color color;
  final double size;

  /// Colour of the check mark (the card colour behind it).
  final Color? checkColor;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(
          state,
          color,
          checkColor ?? const Color(0xFFFFFFFF),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.state, this.color, this.check);
  final int state;
  final Color color, check;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 21;
    canvas.scale(s);
    const c = Offset(10.5, 10.5);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final fill = Paint()..color = color;
    switch (state) {
      case 3:
        canvas.drawCircle(c, 10.3, fill);
        final p = Path()
          ..moveTo(6, 10.8)
          ..lineTo(9, 13.8)
          ..lineTo(15, 7.5);
        canvas.drawPath(
          p,
          Paint()
            ..color = check
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case 2:
        canvas.drawCircle(c, 9.0, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: 9.0),
          math.pi,
          math.pi,
          true,
          fill,
        );
      case 1:
        canvas.drawCircle(c, 9.0, stroke);
        canvas.drawLine(
          const Offset(1.5, 10.5),
          const Offset(19.5, 10.5),
          stroke,
        );
      default:
        canvas.drawCircle(c, 9.0, stroke);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.state != state || old.color != color || old.check != check;
}

/// Red ring with a minus, shown on a card that is being deleted.
class DeleteRing extends StatelessWidget {
  const DeleteRing({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFED1755),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * .43,
        height: 2.4,
        color: const Color(0xFFFFFFFF),
      ),
    );
  }
}

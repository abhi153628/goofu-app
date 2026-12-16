import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// A word bent along the top of a circle (web `roundLabel`: the arc
/// `M8,29 a19,19 0 1,1 38,0` in a 56-unit box, text centred).
class CurvedLabel extends StatelessWidget {
  const CurvedLabel({
    super.key,
    required this.text,
    required this.color,
    required this.size,
  });
  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ArcTextPainter(text, color),
      ),
    );
  }
}

class _ArcTextPainter extends CustomPainter {
  _ArcTextPainter(this.text, this.color);
  final String text;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 56;
    canvas.scale(k);
    const center = Offset(27, 29), r = 19.0, spacing = 1.0;
    final style = TextStyle(
      fontFamily: Fonts.rounded,
      fontWeight: FontWeight.w900,
      fontSize: 7.4,
      color: color,
      height: 1,
    );
    final glyphs = [
      for (final ch in text.characters)
        TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final total =
        glyphs.fold<double>(0, (a, g) => a + g.width) +
        spacing * (glyphs.length - 1);
    var s = math.pi * r / 2 - total / 2;
    for (final g in glyphs) {
      final mid = s + g.width / 2;
      final a = math.pi + mid / r;
      final p = center + Offset(math.cos(a), math.sin(a)) * r;
      final base = g.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(a + math.pi / 2);
      g.paint(canvas, Offset(-g.width / 2, -base));
      canvas.restore();
      s += g.width + spacing;
    }
  }

  @override
  bool shouldRepaint(_ArcTextPainter old) =>
      old.text != text || old.color != color;
}

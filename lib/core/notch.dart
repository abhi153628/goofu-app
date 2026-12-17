import 'dart:math' as math;
import 'dart:ui';

/// The cut-out in the panel's bottom-right corner that holds the dock.
/// From the top, the right edge runs straight, bends inward with an
/// S-curve, then runs straight down to the bottom.
class Notch {
  Notch._();

  static const double r = 30; // corner radius
  static const double d = 80; // full depth
  static const double t = 64; // curve height

  /// Height of the dock column that sits in the cut-out.
  static const double dockH = 276;

  /// Where the curve starts for a panel of height [h].
  static double y0Of(double h) => math.max(r, h - dockH - 8 - t);

  static Path path(Size size, {double depth = d}) {
    final w = size.width, h = size.height;
    final k = depth.clamp(0.0, d);
    final y0 = y0Of(h);
    final p = Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r));
    if (k < .5) {
      p
        ..lineTo(w, h - r)
        ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r));
    } else {
      final x = w - k;
      final cr = math.min(r, k);
      p
        ..lineTo(w, y0)
        ..cubicTo(w, y0 + t * .55, x, y0 + t * .45, x, y0 + t)
        ..lineTo(x, h - cr)
        ..arcToPoint(Offset(x - cr, h), radius: Radius.circular(cr));
    }
    return p
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..close();
  }

  /// How far the panel is cut in at height [y] (smoothstep across the curve).
  static double at(double y, double h, {double depth = d}) {
    final y0 = y0Of(h);
    double s(double x) => x * x * (3 - 2 * x);
    if (y < y0) return 0;
    if (y < y0 + t) return depth * s((y - y0) / t);
    return depth;
  }

  /// Width a card may take so it never slides under the curve
  /// (7 samples between the card's top and bottom).
  static double cardWidth({
    required double panelW,
    required double panelH,
    required double top,
    required double height,
    double depth = d,
  }) {
    var m = 0.0;
    for (var i = 0; i <= 6; i++) {
      m = math.max(m, at(top + height * i / 6, panelH, depth: depth));
    }
    return math
        .min(panelW - 16, panelW - m - (m > .5 ? 20 : 16))
        .roundToDouble();
  }
}

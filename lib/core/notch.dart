import 'dart:math' as math;
import 'dart:ui';

/// The S-curve notch cut into the panel's right edge (port of `panelPath()`
/// and `notchAt()` in the web reference).
class Notch {
  Notch._();

  static const double r = 30; // corner radius
  static const double d = 80; // notch depth
  static const double y0 = 118; // where the curve starts
  static const double t = 64; // curve height

  /// End of the straight part of the notch.
  static double y1Of(double h) => math.min(424, h - r - t);

  /// Vertical centre of the notch for a panel of height [h].
  static double centerOf(double h) => (y0 + y1Of(h) + t) / 2;

  static Path path(Size size) {
    final w = size.width, h = size.height, y1 = y1Of(h);
    return Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, y0)
      ..cubicTo(w, y0 + t * .55, w - d, y0 + t * .45, w - d, y0 + t)
      ..lineTo(w - d, y1)
      ..cubicTo(w - d, y1 + t * .55, w, y1 + t * .45, w, y1 + t)
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..close();
  }

  /// How far the notch cuts in at height [y] (smoothstep across the curves).
  static double at(double y, double h) {
    final y1 = y1Of(h);
    double s(double x) => x * x * (3 - 2 * x);
    if (y < y0 || y > y1 + t) return 0;
    if (y < y0 + t) return d * s((y - y0) / t);
    if (y <= y1) return d;
    return d * s(1 - (y - y1) / t);
  }

  /// Width a card may take so it never slides under the curve
  /// (port of `hug()`: 7 samples between the card's top and bottom).
  static double cardWidth({
    required double panelW,
    required double panelH,
    required double top,
    required double height,
  }) {
    var m = 0.0;
    for (var i = 0; i <= 6; i++) {
      m = math.max(m, at(top + height * i / 6, panelH));
    }
    return math
        .min(panelW - 20, panelW - m - (m > 0 ? 22 : 20))
        .roundToDouble();
  }
}

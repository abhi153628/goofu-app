import 'dart:math' as math;
import 'dart:ui';

/// The cut-out in the panel's lower right that holds the dock. The right
/// edge bends inward with an S-curve, runs straight past the dock, then
/// curves back out, leaving a strip of panel below the dock.
class Notch {
  Notch._();

  static const double r = 30; // corner radius
  static const double d = 80; // full depth
  static const double t = 64; // upper curve height
  static const double tb = 52; // lower curve height
  static const double below =
      110; // panel under the lower curve: lifts the dock ~1.2 cm
  static const double gap = 6; // room above and below the dock

  /// Height of the dock column that sits in the cut-out.
  static const double dockH = 276;

  /// Where the straight part ends (the lower curve starts).
  static double yEndOf(double h) => h - tb - belowOf(h);

  /// The lift, reduced on short panels (small phones, theme picker) so the
  /// dock always fits between the two curves.
  static double belowOf(double h) =>
      (h - r - t - dockH - 2 * gap - tb).clamp(34.0, below);

  /// Where the straight part starts.
  static double yStartOf(double h) => yEndOf(h) - dockH - 2 * gap;

  /// Where the upper curve starts.
  static double y0Of(double h) => math.max(r, yStartOf(h) - t);

  /// Top of the dock for a panel of height [h] (panel coordinates).
  static double dockTopOf(double h) => yStartOf(h) + gap;

  static Path path(Size size, {double depth = d}) {
    final w = size.width, h = size.height;
    final k = depth.clamp(0.0, d);
    final p = Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r));
    if (k >= .5) {
      final x = w - k;
      final y0 = y0Of(h),
          ys = math.max(y0 + t, yStartOf(h)),
          ye = math.max(ys, yEndOf(h));
      p
        ..lineTo(w, y0)
        ..cubicTo(w, y0 + t * .55, x, y0 + t * .45, x, ys)
        ..lineTo(x, ye)
        ..cubicTo(x, ye + tb * .55, w, ye + tb * .45, w, ye + tb);
    }
    return p
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..close();
  }

  /// How far the panel is cut in at height [y] (smoothstep across the curves).
  static double at(double y, double h, {double depth = d}) {
    final y0 = y0Of(h),
        ys = math.max(y0 + t, yStartOf(h)),
        ye = math.max(ys, yEndOf(h));
    double s(double x) => x * x * (3 - 2 * x);
    if (y < y0 || y > ye + tb) return 0;
    if (y < ys) return depth * s((y - y0) / (ys - y0));
    if (y <= ye) return depth;
    return depth * s(1 - (y - ye) / tb);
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

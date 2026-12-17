import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/notch.dart';

/// Home layout in logical points (reference canvas 402 × 874).
@immutable
class Geo {
  const Geo({
    required this.size,
    required this.safeTop,
    required this.safeBottom,
  });

  factory Geo.of(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Geo(
      size: mq.size,
      safeTop: mq.padding.top,
      safeBottom: mq.padding.bottom,
    );
  }

  final Size size;
  final double safeTop;
  final double safeBottom;

  double get width => size.width;
  double get height => size.height;

  /// One margin everywhere: screen sides, and header to panel.
  static const margin = 16.0;

  /// Header row (y 70 on a 402 × 874 screen with a 62 pt status area).
  double get headerTop => math.max(safeTop, 20) + 8;
  double get panelLeft => margin;
  double get panelTop => headerTop + 40 + margin;
  double get panelWidth => width - 2 * margin;
  double get panelRight => panelLeft + panelWidth;

  /// Space under the panel: just clear of the home indicator, no gap.
  double get bottomMargin => math.max(safeBottom, 10) + 4;

  /// Panel height at rest: it reaches down to [bottomMargin].
  double get panelHeight => math.max(420, height - bottomMargin - panelTop);
  double get panelBottom => panelTop + panelHeight;

  /// The dock sits in the cut-out, lifted off the bottom corner.
  static const dockW = 66.0;
  double get dockLeft => panelRight - Notch.d + (Notch.d - dockW) / 2 - 1;
  double dockTopFor(double panelH) => panelTop + Notch.dockTopOf(panelH);

  /// Left part of the panel (beside the dock): toasts and the voice bar live here.
  double get leftCenter => (panelLeft + dockLeft) / 2;

  /// The panel shrinks this much while picking a theme (the swatch panel
  /// takes 234 pt plus a gap, and the bottom margin tightens to 14).
  double get appearanceShrink => swatchPanelHeight + 18 - (bottomMargin - 14);

  static const swatchPanelHeight = 234.0;
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/notch.dart';

/// Home layout in logical points. The web canvas is 402 × 874; the same
/// numbers are used here and only the panel height follows the screen.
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

  /// Header row (y 74 on a 402 × 874 screen with a 62 pt status area).
  double get headerTop => math.max(safeTop, 20) + 12;
  double get panelLeft => 16;
  double get panelTop => headerTop + 54;
  double get panelWidth => width - 42;
  double get panelRight => panelLeft + panelWidth;

  /// Panel height at rest (636 on the reference screen).
  double get panelHeight =>
      math.max(360, height - math.max(safeBottom, 16) - 76 - panelTop);
  double get panelBottom => panelTop + panelHeight;

  /// The dock sits centred in the notch of the resting panel.
  double get dockLeft => panelRight - 70;
  double get dockTop => panelTop + Notch.centerOf(panelHeight) - 132;

  /// Bottom voice bar and toast positions (web: 650 and 684).
  double get voiceTop => panelBottom - 114;
  double get toastTop => panelBottom - 80;

  /// Panel shrink while recording and while picking a theme.
  static const voiceShrink = 120.0;
  static const appearanceShrink = 146.0;
  static const swatchPanelHeight = 234.0;
}

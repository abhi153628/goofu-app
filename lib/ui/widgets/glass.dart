import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../core/motion.dart';

/// Saturation 1.8, like CSS `saturate(180%)`.
const _sat = 1.8;
const _satMatrix = <double>[
  .2126 * (1 - _sat) + _sat,
  .7152 * (1 - _sat),
  .0722 * (1 - _sat),
  0,
  0,
  .2126 * (1 - _sat),
  .7152 * (1 - _sat) + _sat,
  .0722 * (1 - _sat),
  0,
  0,
  .2126 * (1 - _sat),
  .7152 * (1 - _sat),
  .0722 * (1 - _sat) + _sat,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
];

final _glassFilter = ui.ImageFilter.compose(
  outer: const ui.ColorFilter.matrix(_satMatrix),
  inner: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20, tileMode: TileMode.mirror),
);

/// A frosted surface: blur 20 + saturation 1.8, a tint and a light edge.
/// Falls back to a solid fill with a clear border when contrast is raised.
/// Uses [BackdropFilter.grouped], so an ancestor [BackdropGroup] shares one layer.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.radius,
    required this.tint,
    this.tintOpacity = .65,
    this.edgeOpacity = .6,
    this.solid,
    this.child,
    this.padding,
  });

  final BorderRadius radius;
  final Color tint;
  final double tintOpacity;
  final double edgeOpacity;

  /// Fill used when blur is off.
  final Color? solid;
  final Widget? child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final noBlur = solidGlassOf(context);
    final deco = BoxDecoration(
      borderRadius: radius,
      color: noBlur ? (solid ?? tint) : tint.withValues(alpha: tintOpacity),
      border: Border.all(
        color: noBlur
            ? const Color(0x55000000)
            : const Color(0xFFFFFFFF).withValues(alpha: edgeOpacity),
        width: 1,
      ),
    );
    final body = DecoratedBox(
      decoration: deco,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
    if (noBlur) return body;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter.grouped(filter: _glassFilter, child: body),
    );
  }
}

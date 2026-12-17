import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Apple-style springs: damping ratio + response, converted to physics.
/// stiffness = (2π / response)², mass 1.
class Springs {
  Springs._();

  static SpringDescription of({
    required double damping,
    required double response,
  }) {
    final k = math.pow(2 * math.pi / response, 2).toDouble();
    return SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: k,
      ratio: damping,
    );
  }

  /// Move / reposition. No overshoot.
  static final move = of(damping: 1.0, response: 0.4);

  /// Sheets and drawers.
  static final sheet = of(damping: 0.8, response: 0.3);

  /// After a flick or throw (pass the release velocity).
  static final flick = of(damping: 0.8, response: 0.4);
}

/// Rubber band past an edge: (x · d · c) / (d + c · |x|).
double rubberBand(double overshoot, double dimension, [double c = 0.55]) {
  return (overshoot * dimension * c) / (dimension + c * overshoot.abs());
}

/// Distance a gesture would travel if it kept decelerating.
/// [rate] 0.998 for scroll-like motion, 0.99 for snappy motion.
double project(double velocity, [double rate = 0.99]) {
  return (velocity / 1000) * rate / (1 - rate);
}

/// Start a spring from the live value and velocity of [c] toward [target].
TickerFuture springTo(
  AnimationController c,
  double target,
  SpringDescription spring, {
  double? velocity,
}) {
  return c.animateWith(
    SpringSimulation(spring, c.value, target, velocity ?? c.velocity),
  );
}

/// True when the system asks for less motion.
bool reduceMotionOf(BuildContext context) {
  final mq = MediaQuery.maybeOf(context);
  return mq != null && mq.disableAnimations;
}

/// True when glass should become solid (Increase Contrast on iOS, high contrast elsewhere).
bool solidGlassOf(BuildContext context) {
  final mq = MediaQuery.maybeOf(context);
  return mq != null && mq.highContrast;
}

const reducedFade = Duration(milliseconds: 150);

/// GSAP-style `back.out(s)`.
class BackOut extends Curve {
  const BackOut([this.s = 1.70158]);
  final double s;

  @override
  double transformInternal(double t) {
    final u = t - 1;
    return u * u * ((s + 1) * u + s) + 1;
  }
}

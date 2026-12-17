import 'package:flutter/services.dart';

/// Haptic vocabulary (web `HAP` table), tuned a step firmer so every
/// press, snap and success is clearly felt.
enum Hap { tap, select, tick, toggle, lift, success, warn, heavy }

class Haptics {
  Haptics._();

  /// Tests turn this off so no platform calls are made.
  static bool enabled = true;

  static void _later(int ms, Future<void> Function() f) =>
      Future.delayed(Duration(milliseconds: ms), f);

  static void play(Hap kind) {
    if (!enabled) return;
    switch (kind) {
      case Hap.tick:
        HapticFeedback.selectionClick();
      case Hap.select:
      case Hap.tap:
        HapticFeedback.lightImpact();
      case Hap.toggle:
      case Hap.lift:
        HapticFeedback.mediumImpact();
      case Hap.heavy:
        HapticFeedback.heavyImpact();
      case Hap.success:
        // "da-dum": firm, then a lighter echo.
        HapticFeedback.mediumImpact();
        _later(70, HapticFeedback.lightImpact);
      case Hap.warn:
        HapticFeedback.heavyImpact();
        _later(90, HapticFeedback.mediumImpact);
    }
  }
}

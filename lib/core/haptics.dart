import 'package:flutter/services.dart';

/// Haptic vocabulary, mapped from the web `HAP` table.
enum Hap { tap, select, tick, toggle, lift, success, warn, heavy }

class Haptics {
  Haptics._();

  /// Tests turn this off so no platform calls are made.
  static bool enabled = true;

  static void play(Hap kind) {
    if (!enabled) return;
    switch (kind) {
      case Hap.tap:
        HapticFeedback.lightImpact();
      case Hap.select:
      case Hap.tick:
        HapticFeedback.selectionClick();
      case Hap.toggle:
      case Hap.lift:
        HapticFeedback.mediumImpact();
      case Hap.heavy:
      case Hap.warn:
        HapticFeedback.heavyImpact();
      case Hap.success:
        HapticFeedback.lightImpact();
        Future.delayed(
          const Duration(milliseconds: 60),
          HapticFeedback.mediumImpact,
        );
    }
  }
}

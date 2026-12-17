import 'package:haptic_feedback/haptic_feedback.dart' as hf;

/// The real iOS feedback generators (UIImpact / UISelection /
/// UINotification): soft, light, medium, rigid and heavy taps, the
/// selection tick, and the success / warning / error patterns.
enum Hap {
  selection,
  soft,
  light,
  medium,
  rigid,
  heavy,
  success,
  warning,
  error,
}

class Haptics {
  Haptics._();

  /// Off in tests, and when the person turns Haptics off in Settings.
  static bool enabled = true;

  static final _clock = Stopwatch()..start();
  static Duration? _last;

  /// One haptic per action: a tap within 60 ms of the previous one is
  /// dropped (a button press followed by its result would otherwise
  /// buzz twice). Success / warning / error always play.
  static void play(Hap h) {
    if (!enabled) return;
    final now = _clock.elapsed;
    final pattern = h == Hap.success || h == Hap.warning || h == Hap.error;
    if (!pattern &&
        _last != null &&
        now - _last! < const Duration(milliseconds: 60)) {
      return;
    }
    _last = now;
    // Never let feedback break an action (no plugin, no engine).
    hf.Haptics.vibrate(
      hf.HapticsType.values.byName(h.name),
    ).catchError((Object _) {});
  }
}

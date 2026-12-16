import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The short "pop" from the web reference (880 → 240 Hz, 120 ms).
/// Respects the silent switch and mixes with other audio.
class Sound {
  Sound._();

  static bool enabled = true;

  /// Tests switch this off so no audio plugin is touched.
  static bool available = true;
  static AudioPlayer? _player;

  static Future<void> pop() async {
    if (!enabled || !available) return;
    try {
      final p = _player ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.setAudioContext(
        AudioContextConfig(
          respectSilence: true,
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
      await p.stop();
      await p.play(
        AssetSource('sounds/pop.wav'),
        volume: 0.6,
        mode: PlayerMode.lowLatency,
      );
    } catch (e) {
      debugPrint('pop sound failed: $e');
    }
  }
}

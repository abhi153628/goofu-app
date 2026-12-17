import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../core/haptics.dart';

/// Every sound event from the web reference (`SFX`). File = `assets/sounds/<name>.wav`.
enum Sfx {
  tap,
  toggleOn('toggle_on'),
  toggleOff('toggle_off'),
  tick,
  openInput('open_input'),
  taskAdded('task_added'),
  complete,
  uncheck,
  delete,
  undo,
  recStart('rec_start'),
  recStop('rec_stop'),
  voiceFound('voice_found'),
  error,
  flip,
  sheetOpen('sheet_open'),
  sheetClose('sheet_close'),
  dragLift('drag_lift'),
  dragDrop('drag_drop'),
  theme,
  mascotTap('mascot_tap'),
  mascotGrab('mascot_grab'),
  mascotDrop('mascot_drop'),
  stamp,
  getStarted('get_started'),
  allDone('all_done');

  const Sfx([this._file]);
  final String? _file;
  String get file => _file ?? name;
}

/// The web `HMAP`: which haptic goes with which sound.
const _hap = <Sfx, Hap>{
  Sfx.tap: Hap.tap,
  Sfx.toggleOn: Hap.toggle,
  Sfx.toggleOff: Hap.select,
  Sfx.tick: Hap.tick,
  Sfx.openInput: Hap.toggle,
  Sfx.taskAdded: Hap.success,
  Sfx.complete: Hap.success,
  Sfx.uncheck: Hap.select,
  Sfx.delete: Hap.heavy,
  Sfx.undo: Hap.select,
  Sfx.recStart: Hap.toggle,
  Sfx.recStop: Hap.toggle,
  Sfx.voiceFound: Hap.success,
  Sfx.error: Hap.warn,
  Sfx.flip: Hap.toggle,
  Sfx.sheetOpen: Hap.toggle,
  Sfx.sheetClose: Hap.tap,
  Sfx.dragLift: Hap.lift,
  Sfx.dragDrop: Hap.select,
  Sfx.theme: Hap.select,
  Sfx.mascotTap: Hap.toggle,
  Sfx.mascotGrab: Hap.lift,
  Sfx.mascotDrop: Hap.heavy,
  Sfx.stamp: Hap.tick,
  Sfx.getStarted: Hap.success,
  Sfx.allDone: Hap.success,
};

/// Sound + haptic in one call, on the same frame as the visual change.
///
/// All 26 sounds are decoded into memory at launch (SoLoud, low latency).
/// They mix with other audio and follow the iPhone silent switch
/// (ambient session), obey the "Pop Sounds" setting, and the same sound
/// never plays twice within 35 ms.
class Fx {
  Fx._();

  /// Follows Settings → To-Do Settings → Pop Sounds. Haptics stay on.
  static bool sounds = true;

  /// Tests switch this off so no audio plugin is touched.
  static bool available = true;

  static final _loaded = <Sfx, AudioSource>{};
  static final _last = <Sfx, Duration>{};
  static bool _ready = false;

  static Future<void> init() async {
    if (!available || _ready || kIsWeb) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.ambient,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.sonification,
            usage: AndroidAudioUsage.assistanceSonification,
          ),
        ),
      );
      final so = SoLoud.instance;
      if (!so.isInitialized) await so.init(bufferSize: 1024);
      _ready = true;
      await Future.wait(
        Sfx.values.map((s) async {
          try {
            _loaded[s] = await so.loadAsset('assets/sounds/${s.file}.wav');
          } catch (e) {
            debugPrint('sound ${s.file} failed to load: $e');
          }
        }),
      );
    } catch (e) {
      debugPrint('sound engine failed: $e');
    }
  }

  /// Put the ambient session back (speech recognition switches it while recording).
  static Future<void> restoreSession() async {
    if (!available || kIsWeb) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.ambient,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
        ),
      );
    } catch (_) {}
  }

  static void play(Sfx s, {bool haptic = true}) {
    final now = _stopwatch.elapsed;
    final last = _last[s];
    if (last != null && now - last < const Duration(milliseconds: 35)) return;
    _last[s] = now;
    if (haptic) Haptics.play(_hap[s] ?? Hap.tap);
    if (!sounds || !_ready) return;
    final src = _loaded[s];
    if (src == null) return;
    try {
      SoLoud.instance.play(src, volume: .9);
    } catch (_) {}
  }

  static final _stopwatch = Stopwatch()..start();
}

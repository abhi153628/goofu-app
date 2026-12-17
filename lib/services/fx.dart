import '../core/haptics.dart';

/// Every feedback moment in the app. Each plays exactly one haptic
/// (no sounds: feedback is felt, not heard).
enum Sfx {
  tap,
  toggleOn,
  toggleOff,
  tick,
  openInput,
  taskAdded,
  complete,
  uncheck,
  delete,
  undo,
  recStart,
  recStop,
  voiceFound,
  error,
  ask,
  flip,
  sheetOpen,
  sheetClose,
  dragLift,
  dragDrop,
  theme,
  stamp,
  getStarted,
  allDone,
}

const _hap = <Sfx, Hap>{
  Sfx.tap: Hap.light,
  Sfx.toggleOn: Hap.light,
  Sfx.toggleOff: Hap.soft,
  Sfx.tick: Hap.selection,
  Sfx.openInput: Hap.light,
  Sfx.taskAdded: Hap.success,
  Sfx.complete: Hap.success,
  Sfx.uncheck: Hap.soft,
  Sfx.delete: Hap.rigid,
  Sfx.undo: Hap.light,
  Sfx.recStart: Hap.medium,
  Sfx.recStop: Hap.light,
  Sfx.voiceFound: Hap.success,
  Sfx.error: Hap.warning,
  Sfx.ask: Hap.selection,
  Sfx.flip: Hap.soft,
  Sfx.sheetOpen: Hap.soft,
  Sfx.sheetClose: Hap.soft,
  Sfx.dragLift: Hap.medium,
  Sfx.dragDrop: Hap.light,
  Sfx.theme: Hap.selection,
  Sfx.stamp: Hap.light,
  Sfx.getStarted: Hap.medium,
  Sfx.allDone: Hap.success,
};

/// Feedback on the same frame as the visual change.
class Fx {
  Fx._();

  static void play(Sfx s) => Haptics.play(_hap[s] ?? Hap.light);
}

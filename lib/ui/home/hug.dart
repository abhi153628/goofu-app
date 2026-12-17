import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/notch.dart';

/// Anything whose width follows the notch.
abstract class HugClient {
  RenderBox? get hugBox;
  void hugTo(double width);
}

/// Computes every visible card's width in one pass (port of `hug()`),
/// after scrolling, panel resizes and list changes. Each card then springs
/// to its own width, so the list itself never rebuilds.
class HugController {
  final _clients = <HugClient>{};
  final panelKey = GlobalKey();
  double panelHeight = 636;

  /// Current notch depth (0 while the dock is away).
  double depth = Notch.d;
  bool _queued = false;

  void add(HugClient c) {
    _clients.add(c);
    schedule();
  }

  void remove(HugClient c) => _clients.remove(c);

  /// Runs [update] after the current frame's layout.
  void schedule() {
    if (_queued) return;
    _queued = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      update();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// True while the panel flips (its 3D transform would skew positions).
  bool paused = false;

  void update() {
    if (paused) return;
    final panel = panelKey.currentContext?.findRenderObject();
    if (panel is! RenderBox || !panel.hasSize || !panel.attached) return;
    final w = panel.size.width;
    final h = panelHeight;
    for (final c in _clients) {
      final box = c.hugBox;
      if (box == null || !box.hasSize || !box.attached) continue;
      // Panel-local, so the sheet's scale-back and the flip don't skew it.
      final top = panel.globalToLocal(box.localToGlobal(Offset.zero)).dy;
      c.hugTo(
        Notch.cardWidth(
          panelW: w,
          panelH: h,
          top: top,
          height: box.size.height,
          depth: depth,
        ),
      );
    }
  }
}

/// Gives descendants access to the [HugController].
class HugScope extends InheritedWidget {
  const HugScope({super.key, required this.controller, required super.child});
  final HugController controller;

  static HugController? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HugScope>()?.controller;

  @override
  bool updateShouldNotify(HugScope old) => old.controller != controller;
}

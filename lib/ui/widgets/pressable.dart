import 'package:flutter/widgets.dart';

import '../../core/motion.dart';
import '../../services/fx.dart';

/// Press feedback on pointer-down, on the same frame as its sound + haptic.
/// Default: scale 0.97 over 100 ms. [springy] (the dock): 0.9 in 80 ms,
/// then springs back with a small overshoot. Commits on pointer-up.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = .97,
    this.fx = Sfx.tap,
    this.semanticLabel,
    this.enabled = true,
    this.springy = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  /// Sound + haptic on press. Null when the action plays its own.
  final Sfx? fx;
  final String? semanticLabel;
  final bool enabled;
  final bool springy;

  @override
  State<Pressable> createState() => _PressableState();
}

/// The dock's release curve (web `cubic-bezier(.3,1.7,.45,1)` over 400 ms).
const _springBack = Cubic(.3, 1.7, .45, 1);

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    final scale = widget.springy ? .9 : widget.scale;
    final reduce = reduceMotionOf(context);
    return Semantics(
      button: true,
      enabled: active,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: active
            ? (_) {
                _set(true);
                if (widget.fx != null) Fx.play(widget.fx!);
              }
            : null,
        onTapUp: active ? (_) => _set(false) : null,
        onTapCancel: active ? () => _set(false) : null,
        onTap: active ? widget.onTap : null,
        child: AnimatedScale(
          scale: _down && !reduce ? scale : 1,
          duration: Duration(
            milliseconds: _down
                ? (widget.springy ? 80 : 100)
                : (widget.springy ? 400 : 100),
          ),
          curve: _down
              ? Curves.easeOut
              : (widget.springy ? _springBack : Curves.easeOut),
          child: widget.child,
        ),
      ),
    );
  }
}

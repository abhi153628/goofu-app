import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/motion.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../../services/fx.dart';

const sheetText = Color(0xFF2A2A2A);

TextStyle sheetTitle() => TextStyle(
  fontFamily: Fonts.text,
  fontSize: 21.5,
  height: 28 / 21.5,
  fontWeight: FontWeight.w600,
  letterSpacing: -.2,
  color: sheetText,
);

/// A bottom sheet that springs open/closed (damping 0.8, response 0.3)
/// and can be dragged down to dismiss, with velocity projection.
class SpringSheet extends StatefulWidget {
  const SpringSheet({
    super.key,
    required this.open,
    required this.onDismiss,
    required this.child,
    this.travel = 640,
    this.progress,
    this.onClosed,
  });

  final bool open;
  final VoidCallback onDismiss;
  final Widget child;

  /// How far below its resting place the sheet hides.
  final double travel;

  /// 0 closed … 1 open, for the scale-back of the app behind.
  final ValueNotifier<double>? progress;
  final VoidCallback? onClosed;

  @override
  State<SpringSheet> createState() => _SpringSheetState();
}

class _SpringSheetState extends State<SpringSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController.unbounded(vsync: this)..addListener(_report);
    if (widget.open) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.open) _go(true);
      });
    }
  }

  @override
  void didUpdateWidget(SpringSheet old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) _go(widget.open);
  }

  void _report() => widget.progress?.value = _c.value.clamp(0.0, 1.0);

  void _go(bool open, {double? velocity}) {
    if (open && !_shown) setState(() => _shown = true);
    final TickerFuture f;
    if (reduceMotionOf(context)) {
      f = _c.animateTo(open ? 1 : 0, duration: reducedFade);
    } else {
      f = springTo(
        _c,
        open ? 1 : 0,
        open ? Springs.sheet : Springs.move,
        velocity: velocity,
      );
    }
    if (!open) {
      f.whenCompleteOrCancel(() {
        if (mounted && !widget.open) {
          setState(() => _shown = false);
          widget.onClosed?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d) {
    _c.stop();
    final next = _c.value - d.delta.dy / widget.travel;
    // Rubber band when pulled above its resting place.
    _c.value = next > 1 ? 1 + rubberBand(next - 1, 1, .2) : next;
  }

  void _end(DragEndDetails d) {
    final v = -d.velocity.pixelsPerSecond.dy / widget.travel;
    final projected =
        _c.value + project(-d.velocity.pixelsPerSecond.dy) / widget.travel;
    if (projected < .6) {
      Fx.play(Sfx.sheetClose);
      widget.onDismiss();
      springTo(_c, 0, Springs.move, velocity: v);
    } else {
      springTo(_c, 1, Springs.sheet, velocity: v);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();
    final reduce = reduceMotionOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        if (reduce) {
          return Opacity(opacity: _c.value.clamp(0.0, 1.0), child: child);
        }
        return Transform.translate(
          offset: Offset(0, (1 - _c.value) * widget.travel),
          child: child,
        );
      },
      child: GestureDetector(
        onVerticalDragUpdate: _drag,
        onVerticalDragEnd: _end,
        child: widget.child,
      ),
    );
  }
}

class CloseX extends StatelessWidget {
  const CloseX({
    super.key,
    required this.onTap,
    this.bg = const Color(0xFFF5F5F5),
    this.fg = const Color(0xFFA0A0A0),
    this.size = 36,
  });
  final VoidCallback onTap;
  final Color bg, fg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Close',
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(PhosphorIconsBold.x, size: 14, color: fg),
          ),
        ),
      ),
    );
  }
}

class SheetRow extends StatelessWidget {
  const SheetRow({
    super.key,
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
    this.chevron = false,
  });
  final IconData? icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final row = SizedBox(
      height: 42,
      child: Padding(
        padding: const EdgeInsets.only(left: 22, right: 24),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: icon == null
                  ? null
                  : Icon(icon, size: 20, color: const Color(0xFFA6A5AA)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w500,
                  color: sheetText,
                ),
              ),
            ),
            ?trailing,
            if (chevron)
              const Icon(
                PhosphorIconsBold.caretRight,
                size: 14,
                color: Color(0xFFC7C7C7),
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return Semantics(container: true, child: row);
    return Pressable(onTap: onTap, scale: .98, child: row);
  }
}

/// Blue value on the right of a row (opens a menu or picker).
class RowValue extends StatelessWidget {
  const RowValue({super.key, required this.text, required this.onTap});
  final String text;
  final void Function(Rect anchor) onTap;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return Pressable(
          onTap: () {
            final box = context.findRenderObject() as RenderBox;
            onTap(box.localToGlobal(Offset.zero) & box.size);
          },
          fx: Sfx.tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              text,
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 17.5,
                fontWeight: FontWeight.w500,
                color: Tokens.blue,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// iOS-style switch, 62 × 28 (web `.sw`).
class SwitchPill extends StatefulWidget {
  const SwitchPill({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  State<SwitchPill> createState() => _SwitchPillState();
}

class _SwitchPillState extends State<SwitchPill> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.value;
    return Semantics(
      toggled: on,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) {
          setState(() => _down = true);
          Fx.play(on ? Sfx.toggleOff : Sfx.toggleOn);
        },
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () => widget.onChanged(!on),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 62,
          height: 28,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: on ? Tokens.blue : const Color(0xFFE6E6E6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: const Cubic(.3, 1.3, .5, 1),
            alignment: on ? Alignment.centerRight : Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _down ? 44 : 36,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back arrow + big button at the bottom of a sheet page.
class SheetFoot extends StatelessWidget {
  const SheetFoot({super.key, required this.onBack, required this.button});
  final VoidCallback onBack;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Pressable(
            onTap: onBack,
            semanticLabel: 'Back',
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsBold.arrowLeft,
                size: 20,
                color: Color(0xFFBDBDBD),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: button),
        ],
      ),
    );
  }
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = Tokens.pink,
    this.textColor = const Color(0xFFFFFFFF),
    this.icon,
  });
  final String label;
  final VoidCallback onTap;
  final Color color, textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: textColor),
              const SizedBox(width: 8),
            ],

            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows or hides a row that depends on a switch above it: the height
/// collapses and the row fades, on the same 300 ms curve as the sheet.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.visible, required this.child});
  final bool visible;
  final Widget child;

  static const duration = Duration(milliseconds: 300);
  static const curve = Curves.easeInOutCubic;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: visible ? 1 : 0),
      duration: reduceMotionOf(context) ? reducedFade : duration,
      curve: curve,
      child: child,
      builder: (context, v, child) => IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: v,
              // Fades out early when closing and in late when opening.
              child: Opacity(
                opacity: ((v - .35) / .65).clamp(0.0, 1.0),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

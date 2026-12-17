import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/dates.dart';
import '../../core/motion.dart';
import '../../state/app_controller.dart';
import '../mascot/mascot.dart' show BackOut;
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../../services/fx.dart';

final _chipsKey = GlobalKey();

/// Filter chips (or a page title), the undo button and settings.
class Header extends ConsumerWidget {
  const Header({
    super.key,
    required this.width,
    required this.showUndo,
    required this.onUndo,
    required this.onSettings,
    required this.contentRight,
    this.timerText,
  });

  /// Right edge of the title or chips (the mascot sits just after it).
  final ValueNotifier<double> contentRight;

  final double width;
  final bool showUndo;
  final VoidCallback onUndo;
  final VoidCallback onSettings;

  /// One-time-offer countdown (paywall only). Replaces settings when set.
  final String? timerText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTheme.of(context);
    final d = ref.watch(appProvider);
    final show = d.showChips;
    final title = switch (d.page) {
      ListPage.upcoming => 'Upcoming',
      ListPage.completed => 'Completed',
      ListPage.todo => weekdayNames[ref.watch(clockProvider)().weekday - 1],
    };
    final chips = ['All', ...d.activeCats];
    final filter = chips.contains(d.filter) ? d.filter : 'All';
    final dur = reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final titleStyle = TextStyle(
      fontFamily: Fonts.text,
      fontSize: 30,
      height: 40 / 30,
      fontWeight: FontWeight.w800,
      letterSpacing: -.7,
      color: t.text,
    );
    final tp = TextPainter(
      text: TextSpan(text: title, style: titleStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout(maxWidth: math.max(0, width - 26 - 120));
    final titleRight = 26 + tp.width;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!show) {
        contentRight.value = titleRight;
        return;
      }
      final box = _chipsKey.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        contentRight.value = 16 + box.size.width;
      }
    });

    return SizedBox(
      height: 40,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 26,
            top: 0,
            right: 120,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: show ? 0 : 1,
                duration: dur,
                // The title springs in from below whenever the page changes.
                child: AnimatedSwitcher(
                  duration: reduceMotionOf(context)
                      ? reducedFade
                      : const Duration(milliseconds: 420),
                  switchInCurve: Curves.linear,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (cur, prev) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...prev, ?cur],
                  ),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: CurvedAnimation(
                      parent: a,
                      curve: const Interval(0, .6),
                    ),
                    child: SlideTransition(
                      position:
                          Tween(
                            begin: const Offset(0, .35),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: a,
                              curve: const BackOut(1.8),
                            ),
                          ),
                      child: ScaleTransition(
                        scale: Tween(begin: .9, end: 1.0).animate(
                          CurvedAnimation(parent: a, curve: const BackOut(1.8)),
                        ),
                        alignment: Alignment.centerLeft,
                        child: child,
                      ),
                    ),
                  ),
                  child: Semantics(
                    key: ValueKey(title),
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 0,
            child: IgnorePointer(
              ignoring: !show,
              child: AnimatedOpacity(
                opacity: show ? 1 : 0,
                duration: dur,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.max(100, width - 16 - 26 - 40 - 64),
                  ),
                  child: Container(
                    key: _chipsKey,
                    height: 40,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: t.panel,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: _FadeEdges(
                      child: Row(
                        children: [
                          for (var i = 0; i < chips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            _Chip(
                              label: chips[i],
                              selected: chips[i] == filter,
                              onTap: () {
                                Fx.play(Sfx.tap);
                                ref
                                    .read(appProvider.notifier)
                                    .setFilter(chips[i]);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 26,
            top: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _UndoButton(
                  visible: showUndo && timerText == null,
                  onTap: onUndo,
                ),
                if (timerText != null)
                  _TimerPill(text: timerText!, onTap: onSettings),
                if (timerText == null) ...[
                  const SizedBox(width: 8),
                  Pressable(
                    onTap: onSettings,
                    semanticLabel: 'Settings',
                    child: SizedBox.square(
                      dimension: 40,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.setBg,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A000000),
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: CustomPaint(
                            size: const Size.square(24),
                            painter: _Rays(t.setIcon),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Pressable(
      onTap: onTap,
      fx: null,
      scale: .96,
      semanticLabel: '$label filter${selected ? ', selected' : ''}',
      child: TweenAnimationBuilder<double>(
        key: ValueKey(selected),
        tween: Tween(begin: selected ? .86 : 1, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: const BackOut(3),
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? t.chipSel : t.chipBg,
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: Fonts.rounded,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              height: 1,
              letterSpacing: .2,
              color: selected ? t.chipSelText : t.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton({required this.visible, required this.onTap});
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedScale(
        scale: visible ? 1 : 0,
        duration: Duration(milliseconds: visible ? 130 : 150),
        curve: visible ? Curves.easeOutBack : Curves.easeIn,
        child: Pressable(
          onTap: onTap,
          fx: Sfx.undo,
          semanticLabel: 'Undo',
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: t.undoBg, shape: BoxShape.circle),
            child: Icon(
              PhosphorIconsBold.arrowUUpLeft,
              size: 22,
              color: t.undoIcon,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 32,
        constraints: const BoxConstraints(minWidth: 58),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF4FF0D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE4FC09)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: Fonts.rounded,
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Color(0xFF333333),
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// The settings "rays" icon: 8 short lines around a centre.
class _Rays extends CustomPainter {
  _Rays(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final c = math.cos(a), s = math.sin(a);
      canvas.drawLine(
        Offset(12 + c * 5.2, 12 + s * 5.2),
        Offset(12 + c * 10, 12 + s * 10),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Rays old) => old.color != color;
}

/// Horizontal chip strip. When it overflows, the hidden side fades out
/// instead of cutting a chip in half.
class _FadeEdges extends StatefulWidget {
  const _FadeEdges({required this.child});
  final Widget child;

  @override
  State<_FadeEdges> createState() => _FadeEdgesState();
}

class _FadeEdgesState extends State<_FadeEdges> {
  bool _left = false, _right = false;

  bool _onMetrics(ScrollMetrics m) {
    final l = m.extentBefore > 1, r = m.extentAfter > 1;
    if (l != _left || r != _right) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _left = l;
          _right = r;
        });
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    const clear = Color(0x00000000), solid = Color(0xFF000000);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => LinearGradient(
            colors: [
              _left ? clear : solid,
              solid,
              solid,
              _right ? clear : solid,
            ],
            stops: [0, 22 / r.width, 1 - 22 / r.width, 1],
          ).createShader(r),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

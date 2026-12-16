import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/dates.dart';
import '../../core/haptics.dart';
import '../../core/motion.dart';
import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import '../widgets/glass.dart';
import '../widgets/pressable.dart';

/// Filter chips (or a page title), the undo button and settings.
class Header extends ConsumerWidget {
  const Header({
    super.key,
    required this.width,
    required this.showUndo,
    required this.onUndo,
    required this.onSettings,
    this.timerText,
  });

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
        : const Duration(milliseconds: 150);

    return SizedBox(
      height: 40,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 28,
            top: 0,
            right: 120,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: show ? 0 : 1,
                duration: dur,
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 30,
                      height: 40 / 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.6,
                      color: t.text,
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
                    maxWidth: math.max(100, width - 16 - 26 - 104),
                  ),
                  child: Glass(
                    radius: BorderRadius.circular(20),
                    tint: t.panel,
                    tintOpacity: .75,
                    edgeOpacity: .7,
                    solid: t.panel,
                    padding: const EdgeInsets.all(6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (var i = 0; i < chips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            _Chip(
                              label: chips[i],
                              selected: chips[i] == filter,
                              onTap: () {
                                Haptics.play(Hap.select);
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
                      child: Glass(
                        radius: BorderRadius.circular(20),
                        tint: t.setBg,
                        tintOpacity: .8,
                        solid: t.setBg,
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
      haptic: null,
      scale: .96,
      semanticLabel: '$label filter${selected ? ', selected' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? t.chipSel : t.chipBg,
          borderRadius: BorderRadius.circular(14),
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
          haptic: Hap.select,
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

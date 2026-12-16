import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import '../widgets/curved_label.dart';
import '../widgets/glass.dart';
import '../widgets/pressable.dart';

/// The glass pill in the notch: Completed, Add, Record, Upcoming.
class Dock extends ConsumerStatefulWidget {
  const Dock({
    super.key,
    required this.onLeft,
    required this.onRight,
    required this.onAdd,
    required this.onRecord,
    required this.recording,
    required this.thinking,
    required this.hint,
  });

  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onAdd;
  final VoidCallback onRecord;
  final bool recording;

  /// Spinning while the voice result is worked out.
  final bool thinking;

  /// Blink the record button (tip card is open).
  final bool hint;

  @override
  ConsumerState<Dock> createState() => _DockState();
}

class _DockState extends ConsumerState<Dock> with TickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final _badge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  Timer? _blink;
  bool _blinkOn = false;

  @override
  void initState() {
    super.initState();
    _badge.value = ref.read(appProvider).badge > 0 ? 1 : 0;
    _sync();
  }

  @override
  void didUpdateWidget(Dock old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.thinking && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!widget.thinking && _spin.isAnimating) {
      _spin
        ..stop()
        ..value = 0;
    }
    if (widget.hint && _blink == null) {
      _blink = Timer.periodic(
        const Duration(milliseconds: 600),
        (_) => setState(() => _blinkOn = !_blinkOn),
      );
    } else if (!widget.hint && _blink != null) {
      _blink!.cancel();
      _blink = null;
      _blinkOn = false;
    }
  }

  @override
  void dispose() {
    _blink?.cancel();
    _spin.dispose();
    _badge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    ref.listen(appProvider.select((d) => d.badge), (prev, next) {
      if (next > 0 && (prev ?? 0) < next) {
        _badge.forward(from: 0);
      } else if (next == 0) {
        _badge.value = 0;
      }
    });
    final d = ref.watch(appProvider);
    final page = d.page;
    final leftWord = page == ListPage.completed ? 'TO-DO' : 'COMPLETED';
    final rightWord = page == ListPage.upcoming ? 'TO-DO' : 'UPCOMING';

    return SizedBox(
      width: 66,
      height: 264,
      child: Glass(
        radius: BorderRadius.circular(33),
        tint: t.panel,
        tintOpacity: .55,
        edgeOpacity: .8,
        solid: t.panel,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 6,
              top: 6,
              child: _Side(
                word: leftWord,
                icon: page == ListPage.completed
                    ? PhosphorIconsBold.listChecks
                    : PhosphorIconsBold.check,
                iconOpacity: .55,
                label: page == ListPage.completed
                    ? 'Show to-dos'
                    : 'Show completed',
                onTap: widget.onLeft,
              ),
            ),
            Positioned(
              left: 7,
              top: 72,
              child: Pressable(
                onTap: widget.onAdd,
                scale: .92,
                semanticLabel: 'Add a to-do',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-.3, -.4),
                      radius: .75,
                      colors: [t.addInner, t.addOuter],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: t.card.withValues(alpha: .7),
                        spreadRadius: 3,
                      ),
                      BoxShadow(
                        color: t.addOuter.withValues(alpha: .6),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size.square(21),
                      painter: _Plus(t.addPlus),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 7,
              top: 138,
              child: Pressable(
                onTap: widget.onRecord,
                scale: .92,
                haptic: null,
                semanticLabel: widget.recording
                    ? 'Stop recording'
                    : 'Record a voice to-do',
                child: AnimatedBuilder(
                  animation: _spin,
                  builder: (_, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 1 / 300)
                      ..rotateY(_spin.value * 2 * math.pi),
                    child: child,
                  ),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-.3, -.4),
                        radius: .75,
                        colors: [
                          Color.lerp(t.accent, const Color(0xFFFFFFFF), .25)!,
                          t.accent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: t.card.withValues(alpha: .7),
                          spreadRadius: 3,
                        ),
                        if (!_blinkOn)
                          BoxShadow(
                            color: t.accent.withValues(alpha: .4),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                      ],
                    ),
                    foregroundDecoration: _blinkOn
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Color.lerp(
                                t.accent,
                                const Color(0xFF000000),
                                .22,
                              )!,
                              width: 5,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 6,
              top: 204,
              child: _Side(
                word: rightWord,
                icon: page == ListPage.upcoming
                    ? PhosphorIconsBold.listChecks
                    : PhosphorIconsBold.calendarDots,
                iconOpacity: .45,
                label: page == ListPage.upcoming
                    ? 'Show to-dos'
                    : 'Show upcoming${d.badge > 0 ? ', ${d.badge} new' : ''}',
                onTap: widget.onRight,
                badge: d.badge,
                badgeAnim: _badge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.word,
    required this.icon,
    required this.iconOpacity,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.badgeAnim,
  });

  final String word;
  final IconData icon;
  final double iconOpacity;
  final String label;
  final VoidCallback onTap;
  final int badge;
  final Animation<double>? badgeAnim;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Pressable(
      onTap: onTap,
      scale: .94,
      semanticLabel: label,
      child: SizedBox.square(
        dimension: 54,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.card, Color.lerp(t.card, t.panel, .08)!],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                  BoxShadow(
                    color: Color(0x0F141428),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
            ),
            CurvedLabel(
              text: word,
              color: t.text.withValues(alpha: .5),
              size: 54,
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 24,
              child: Icon(
                icon,
                size: 19,
                color: t.text.withValues(alpha: iconOpacity),
              ),
            ),
            if (badgeAnim != null && badge > 0)
              Positioned(
                left: 36,
                top: 34,
                child: ScaleTransition(
                  scale: CurvedAnimation(
                    parent: badgeAnim!,
                    curve: const ElasticOutCurve(.6),
                  ),
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Tokens.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.card, width: 2),
                    ),
                    child: Text(
                      badge > 9 ? '9+' : '$badge',
                      style: const TextStyle(
                        fontFamily: Fonts.rounded,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        height: 1,
                        color: Color(0xFFFFFFFF),
                      ),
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

class _Plus extends CustomPainter {
  _Plus(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 25;
    final p = Paint()
      ..color = color
      ..strokeWidth = 4.5 * k
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(12.5 * k, 2.5 * k), Offset(12.5 * k, 22.5 * k), p);
    canvas.drawLine(Offset(2.5 * k, 12.5 * k), Offset(22.5 * k, 12.5 * k), p);
  }

  @override
  bool shouldRepaint(_Plus old) => old.color != color;
}

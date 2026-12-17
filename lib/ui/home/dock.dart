import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notch.dart';
import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import 'geometry.dart';

/// The dock in the bottom-right cut-out: the Completed circle, a pill with
/// + and record, and the Upcoming circle (reference screenshot style).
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

  static const side = 62.0;
  static const gap = 8.0;
  static const pillH = Notch.dockH - 2 * side - 2 * gap; // 136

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
    duration: const Duration(milliseconds: 420),
  );
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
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
    // A soft breathing ring while recording.
    if (widget.recording && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.recording && _pulse.isAnimating) {
      _pulse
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
    _pulse.dispose();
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
      width: Geo.dockW,
      height: Notch.dockH,
      child: Column(
        children: [
          _Side(
            word: leftWord,
            label: page == ListPage.completed
                ? 'Show to-dos'
                : 'Show completed',
            onTap: widget.onLeft,
          ),
          const SizedBox(height: Dock.gap),
          // Only + and record share a container.
          Container(
            width: Geo.dockW,
            height: Dock.pillH,
            decoration: BoxDecoration(
              color: t.panel,
              borderRadius: BorderRadius.circular(Geo.dockW / 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Pressable(
                  onTap: widget.onAdd,
                  springy: true,
                  fx: null,
                  semanticLabel: 'Add a to-do',
                  child: _AddButton(t: t),
                ),
                Pressable(
                  onTap: widget.onRecord,
                  springy: true,
                  fx: null,
                  semanticLabel: widget.recording
                      ? 'Stop recording'
                      : 'Record a voice to-do',
                  child: _RecordButton(
                    t: t,
                    spin: _spin,
                    pulse: _pulse,
                    recording: widget.recording,
                    blink: _blinkOn,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Dock.gap),
          _Side(
            word: rightWord,
            label: page == ListPage.upcoming
                ? 'Show to-dos'
                : 'Show upcoming${d.badge > 0 ? ', ${d.badge} new' : ''}',
            onTap: widget.onRight,
            badge: d.badge,
            badgeAnim: _badge,
          ),
        ],
      ),
    );
  }
}

/// Two-tone + button: an outer ring, an inner disc and a thick plus.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.t});
  final Tokens t;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: t.addOuter, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: t.addInner, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: CustomPaint(
          size: const Size.square(20),
          painter: _Plus(t.addPlus),
        ),
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({
    required this.t,
    required this.spin,
    required this.pulse,
    required this.recording,
    required this.blink,
  });
  final Tokens t;
  final Animation<double> spin;
  final Animation<double> pulse;
  final bool recording;
  final bool blink;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
      foregroundDecoration: blink
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Color.lerp(t.accent, const Color(0xFF000000), .22)!,
                width: 5,
              ),
            )
          : null,
      // A small rounded square while recording: tap again to stop.
      child: Center(
        // Scaled, not resized: an overshooting curve on a size would dip
        // below zero on the way out and throw.
        child: AnimatedScale(
          scale: recording ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          curve: recording ? Curves.easeOutBack : Curves.easeInCubic,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: t.btnText,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([spin, pulse]),
      child: dot,
      builder: (_, child) {
        final ring = recording ? pulse.value : 0.0;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (recording)
              Container(
                width: 54 + 14 * ring,
                height: 54 + 14 * ring,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.accent.withValues(alpha: .35 * (1 - ring)),
                ),
              ),
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 1 / 300)
                ..rotateY(spin.value * 2 * math.pi),
              child: child,
            ),
          ],
        );
      },
    );
  }
}

/// A plain circle in the panel colour with its word running all the way round.
class _Side extends StatelessWidget {
  const _Side({
    required this.word,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.badgeAnim,
  });

  final String word;
  final String label;
  final VoidCallback onTap;
  final int badge;
  final Animation<double>? badgeAnim;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Pressable(
      onTap: onTap,
      springy: true,
      fx: null,
      semanticLabel: label,
      child: SizedBox.square(
        dimension: Dock.side,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(color: t.panel, shape: BoxShape.circle),
            ),
            // Cross-fade with a small turn when the word changes (TO-DO ↔ COMPLETED).
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: RotationTransition(
                  turns: Tween(begin: -.08, end: 0.0).animate(a),
                  child: child,
                ),
              ),
              child: ExcludeSemantics(
                key: ValueKey(word),
                child: CustomPaint(
                  size: const Size.square(Dock.side),
                  painter: _RingText(word, t.circleLabel),
                ),
              ),
            ),
            if (badgeAnim != null && badge > 0)
              Positioned(
                right: -2,
                bottom: -2,
                child: ScaleTransition(
                  scale: CurvedAnimation(
                    parent: badgeAnim!,
                    curve: const ElasticOutCurve(.5),
                  ),
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Tokens.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.bg, width: 2),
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

/// "WORD • WORD •" spaced evenly round the full circle, the first word
/// centred at the top and reading clockwise.
class _RingText extends CustomPainter {
  _RingText(this.word, this.color);
  final String word;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 10.5;
    final style = TextStyle(
      fontFamily: Fonts.rounded,
      fontWeight: FontWeight.w900,
      fontSize: 8.6,
      color: color,
      height: 1,
    );
    final chars = '$word • $word • '.characters.toList();
    final glyphs = [
      for (final ch in chars)
        TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final total = glyphs.fold<double>(0, (a, g) => a + g.width);
    final extra = (2 * math.pi * r - total) / glyphs.length;
    // Centre the first word at the top.
    final firstWord =
        glyphs.take(word.length).fold<double>(0, (a, g) => a + g.width) +
        extra * (word.length - 1);
    var s = -firstWord / 2;
    for (final g in glyphs) {
      final mid = s + g.width / 2;
      final a = -math.pi / 2 + mid / r;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      final base = g.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(a + math.pi / 2);
      g.paint(canvas, Offset(-g.width / 2, -base / 2));
      canvas.restore();
      s += g.width + extra;
    }
  }

  @override
  bool shouldRepaint(_RingText old) => old.word != word || old.color != color;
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

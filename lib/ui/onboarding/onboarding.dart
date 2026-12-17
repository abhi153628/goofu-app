import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../config/app_config.dart';
import '../../core/motion.dart';
import '../../services/fx.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../widgets/ring_icon.dart';

/// First launch: two stickers stamp in, a doodle draws itself, a
/// handwritten line appears, and three spoken to-dos rise into place as
/// real cards (the first one gets ticked). Get Started fades into home.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onReveal, required this.onDone});

  /// Start fading the home screen in.
  final VoidCallback onReveal;

  /// The exit has finished; hide this screen.
  final VoidCallback onDone;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with TickerProviderStateMixin {
  // 0…1 over 3.0 s: the intro timeline.
  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );
  // 0…1 over 0.8 s: the exit.
  late final _out = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  final _fired = <String>{};
  bool _leaving = false;

  static const _w = 402.0, _h = 874.0, _total = 3.0;

  @override
  void initState() {
    super.initState();
    _in.addListener(_cues);
    _out.addListener(() {
      if (_out.value >= .35 && _fired.add('reveal')) widget.onReveal();
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _in.forward();
    });
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  void _cue(String id, double at, VoidCallback f) {
    if (_in.value * _total >= at && _fired.add(id)) f();
  }

  void _cues() {
    _cue('s1', .66, () => Fx.play(Sfx.stamp));
    _cue('s2', .91, () => Fx.play(Sfx.stamp));
    for (var i = 0; i < 3; i++) {
      _cue('c$i', 1.45 + i * .22, () => Fx.play(Sfx.tick));
    }
    _cue('done', 2.35, () => Fx.play(Sfx.complete));
  }

  double _seg(double start, double dur, [Curve c = Curves.linear]) =>
      c.transform(((_in.value * _total - start) / dur).clamp(0.0, 1.0));

  double _oseg(double start, double dur, [Curve c = Curves.linear]) =>
      c.transform(((_out.value - start) / dur).clamp(0.0, 1.0));

  Future<void> _start() async {
    if (_leaving) return;
    _in.value = 1;
    setState(() => _leaving = true);
    await _out.forward();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: const Color(0x00000000),
      ),
      child: AnimatedBuilder(
        animation: Listenable.merge([_in, _out]),
        builder: (context, _) {
          final bg = 1 - _oseg(.25, .6, Curves.easeInOut);
          return Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: bg,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, 1.1),
                        radius: 1.15,
                        colors: [Color(0xFF241608), Color(0xFF0B0B0C)],
                        stops: [0, .62],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 1 - _oseg(0, .45, Curves.easeOut),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: _w,
                      height: _h,
                      child: _stage(reduce),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stage(bool reduce) {
    final t1 = _seg(.6, .42, const BackOut(1.6));
    final t2 = _seg(.85, .42, const BackOut(1.6));
    final out = _oseg(0, .45, Curves.easeInCubic);
    final hand = _seg(1.1, 1.0, Curves.easeInOut);
    final doodle = _seg(1.0, .8, Curves.easeInOut);
    final btn = _seg(2.2, .45, Curves.easeOutCubic);
    const cards = [
      ('Go to the gym', 'Today'),
      ('Dinner party', 'Tomorrow · 8:00 PM'),
      ('Wedding', 'Wed, Dec 23'),
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 26,
          top: 66,
          child: Opacity(
            opacity: _seg(.4, .3),
            child: Text(
              'En',
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .3,
                color: const Color(0xFF6E6E74),
              ),
            ),
          ),
        ),
        Positioned(
          left: 318,
          top: 92,
          width: 54,
          height: 54,
          child: CustomPaint(painter: _Doodle(doodle)),
        ),
        Positioned(
          left: 330,
          top: 250,
          width: 36,
          height: 18,
          child: Opacity(
            opacity: _seg(1.15, .2),
            child: CustomPaint(painter: _DashedBox()),
          ),
        ),
        Positioned(
          left: 28,
          top: 128,
          child: Transform.translate(
            offset: Offset(-460 * out, 0),
            child: Transform.rotate(
              angle: (-12 + 7 * t1) * math.pi / 180,
              child: Transform.scale(
                scale: 1.5 - .5 * t1,
                child: Opacity(
                  opacity: _seg(.6, .15),
                  child: const _Sticker('Your to-dos', [
                    Color(0xFFFFC63A),
                    Color(0xFFF4A417),
                  ]),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 112,
          top: 198,
          child: Transform.translate(
            offset: Offset(460 * out, 0),
            child: Transform.rotate(
              angle: (5 - 8 * t2) * math.pi / 180,
              child: Transform.scale(
                scale: 1.5 - .5 * t2,
                child: Opacity(
                  opacity: _seg(.85, .15),
                  child: const _Sticker('right here', [
                    Color(0xFFFF6A2B),
                    Color(0xFFF2541A),
                  ]),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 38,
          top: 286,
          child: Transform.rotate(
            angle: -2 * math.pi / 180,
            child: ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: hand,
                child: const Text(
                  'Say it once,\n      $appName jots it down.',
                  style: TextStyle(
                    fontFamily: 'Caveat',
                    fontWeight: FontWeight.w700,
                    fontSize: 25,
                    height: 1.15,
                    color: Color(0xFF8F8F96),
                  ),
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < cards.length; i++)
          Positioned(
            left: 24,
            right: 24,
            top: 420 + i * 76.0,
            child: Builder(
              builder: (_) {
                final v = _seg(1.4 + i * .22, .5, const Cubic(.2, 1.1, .35, 1));
                final down = _oseg(.04 * i, .5, Curves.easeInCubic);
                return Opacity(
                  opacity: (v.clamp(0.0, 1.0) * (1 - down)).toDouble(),
                  child: Transform.translate(
                    offset: Offset(0, (reduce ? 0 : 36 * (1 - v)) + 60 * down),
                    child: _DemoCard(
                      title: cards[i].$1,
                      when: cards[i].$2,
                      done: i == 0 && _in.value * _total >= 2.35,
                    ),
                  ),
                );
              },
            ),
          ),
        Positioned(
          left: 24,
          top: 764,
          width: 354,
          height: 56,
          child: IgnorePointer(
            ignoring: btn < .5 || _leaving,
            child: Opacity(
              opacity: btn,
              child: Transform.translate(
                offset: Offset(0, 18 * (1 - btn)),
                child: Pressable(
                  onTap: _start,
                  fx: Sfx.getStarted,
                  semanticLabel: 'Get Started',
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x47000000),
                          blurRadius: 30,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Text(
                      'Get Started',
                      style: TextStyle(
                        fontFamily: Fonts.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111111),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A sample to-do in the app's own card style.
class _DemoCard extends StatelessWidget {
  const _DemoCard({
    required this.title,
    required this.when,
    required this.done,
  });
  final String title;
  final String when;
  final bool done;

  @override
  Widget build(BuildContext context) {
    const ring = Color(0xFFFFF700);
    return Container(
      height: 64,
      padding: const EdgeInsets.only(left: 18, right: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D20),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: RingIcon(
              key: ValueKey(done),
              state: done ? 3 : 0,
              color: ring,
              checkColor: const Color(0xFF1D1D20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 19,
                fontWeight: FontWeight.w600,
                letterSpacing: -.3,
                color: done ? const Color(0xFF8A8A8E) : const Color(0xFFFFFFFF),
                decoration: done ? TextDecoration.lineThrough : null,
                decorationColor: const Color(0xFF8A8A8E),
                decorationThickness: 2,
              ),
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2E),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              when,
              style: const TextStyle(
                fontFamily: Fonts.rounded,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: Color(0xFFC7C7CC),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker(this.text, this.colors);
  final String text;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 9, 18, 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x47000000), offset: Offset(0, 8)),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        style: const TextStyle(
          fontFamily: Fonts.rounded,
          fontWeight: FontWeight.w900,
          fontSize: 46,
          height: 1,
          letterSpacing: -.5,
          color: Color(0xFFFFFFFF),
          shadows: [Shadow(color: Color(0x1F000000), offset: Offset(0, 2))],
        ),
      ),
    );
  }
}

/// The pencil doodle, drawn progressively ([p] 0…1).
class _Doodle extends CustomPainter {
  _Doodle(this.p);
  final double p;

  @override
  void paint(Canvas canvas, Size size) {
    if (p <= 0) return;
    canvas.scale(size.width / 60);
    final path = Path()
      ..moveTo(12, 46)
      ..lineTo(40, 18)
      ..lineTo(47, 25)
      ..lineTo(19, 53)
      ..close()
      ..moveTo(40, 18)
      ..relativeLineTo(5, -5)
      ..relativeLineTo(7, 7)
      ..relativeLineTo(-5, 5)
      ..moveTo(12, 46)
      ..relativeLineTo(-3, 10)
      ..relativeLineTo(10, -3);
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    var left = total * p;
    final out = Path();
    for (final m in metrics) {
      if (left <= 0) break;
      out.addPath(m.extractPath(0, math.min(left, m.length)), Offset.zero);
      left -= m.length;
    }
    canvas.drawPath(
      out,
      Paint()
        ..color = const Color(0xFF3A3A3E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Doodle old) => old.p != p;
}

class _DashedBox extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF5E5E64)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3)),
      );
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, math.min(d + 3, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => false;
}

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../config/app_config.dart';
import '../../core/motion.dart';
import '../../services/fx.dart';
import '../mascot/mascot.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';

/// First launch (port of `showOnb()`): stickers stamp in, a doodle draws
/// itself, a handwritten line appears and the big mascot rises. On Get
/// Started the mascot flies into its small spot above the home panel.
class Onboarding extends StatefulWidget {
  const Onboarding({
    super.key,
    required this.target,
    required this.onReveal,
    required this.onDone,
  });

  /// Global rect of the small home mascot the big one flies into.
  final Rect target;

  /// Start fading the home screen in.
  final VoidCallback onReveal;

  /// The flight has landed; hide this screen.
  final VoidCallback onDone;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with TickerProviderStateMixin {
  // 0…1 over 2.4 s: the whole intro timeline.
  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  // 0…1 over 1.0 s: the exit.
  late final _out = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final _big = GlobalKey<MascotState>();
  final _bigBox = GlobalKey();
  final _fired = <String>{};
  Rect? _from;
  bool _leaving = false;

  static const _w = 402.0, _h = 874.0;

  @override
  void initState() {
    super.initState();
    _in.addListener(_cues);
    _out.addListener(_exitCues);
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

  double _t(double secs) => secs / 2.4;

  /// One-shot events on the intro timeline.
  void _cue(String id, double at, VoidCallback f) {
    if (_in.value >= _t(at) && _fired.add(id)) f();
  }

  void _cues() {
    final m = _big.currentState;
    _cue('eyes', .75, () {
      m?.mood(Mood.open);
      m?.look(0, -.8);
    });
    _cue('s1', .66, () => Fx.play(Sfx.stamp));
    _cue('s2', .91, () => Fx.play(Sfx.stamp));
    _cue('l1', 1.25, () => m?.look(-.9, -.6));
    _cue('l2', 1.9, () => m?.look(.6, -.5, hold: 900));
  }

  void _exitCues() {
    if (_out.value >= .45 && _fired.add('reveal')) widget.onReveal();
  }

  /// Progress of a segment of the intro, eased.
  double _seg(double start, double dur, [Curve c = Curves.linear]) {
    final v = ((_in.value * 2.4 - start) / dur).clamp(0.0, 1.0);
    return c.transform(v);
  }

  double _oseg(double start, double dur, [Curve c = Curves.linear]) {
    final v = ((_out.value - start) / dur).clamp(0.0, 1.0);
    return c.transform(v);
  }

  Future<void> _start() async {
    if (_leaving) return;
    final box = _bigBox.currentContext?.findRenderObject() as RenderBox?;
    final root = context.findRenderObject() as RenderBox?;
    if (box != null && root != null) {
      final tl = root.globalToLocal(box.localToGlobal(Offset.zero));
      final br = root.globalToLocal(
        box.localToGlobal(box.size.bottomRight(Offset.zero)),
      );
      _from = Rect.fromPoints(tl, br);
    }
    _in.value = 1;
    setState(() => _leaving = true);
    _big.currentState?.mood(Mood.open);
    _big.currentState?.look(0, .3);
    _big.currentState?.paused = true;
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
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _big.currentState?.lookAt(e.position),
        onPointerMove: (e) => _big.currentState?.lookAt(e.position),
        child: AnimatedBuilder(
          animation: Listenable.merge([_in, _out]),
          builder: (context, _) {
            final bgOpacity = 1 - _oseg(.3, .55, Curves.easeInOut);
            final fade = 1 - _oseg(0, .22, Curves.easeOut);
            return Stack(
              children: [
                // warm glow at the bottom
                Positioned.fill(
                  child: Opacity(
                    opacity: bgOpacity,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, 1),
                          radius: 1.1,
                          colors: [Color(0xFF1C120D), Color(0xFF0B0B0C)],
                          stops: [0, .6],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: _w,
                      height: _h,
                      child: _stage(reduce, fade),
                    ),
                  ),
                ),
                if (_leaving && _from != null) _flyer(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _stage(bool reduce, double fade) {
    final t1 = _seg(.6, .42, const BackOut(2.4));
    final t2 = _seg(.85, .42, const BackOut(2.4));
    final rise = _seg(0, reduce ? .3 : .95, const BackOut(1.05));
    final out1 = _oseg(0, .45, Curves.easeInCubic);
    final out2 = _oseg(.04, .45, Curves.easeInCubic);
    final hand = _seg(1.25, 1.15, Curves.easeInOut);
    final doodle = _seg(1.1, .8, Curves.easeInOut);
    final btn = _seg(1.75, .45, Curves.easeOutCubic);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 26,
          top: 66,
          child: Opacity(
            opacity: _seg(.4, .3) * fade,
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
          child: Opacity(
            opacity: fade,
            child: CustomPaint(painter: _Doodle(doodle)),
          ),
        ),
        Positioned(
          left: 330,
          top: 250,
          width: 36,
          height: 18,
          child: Opacity(
            opacity: _seg(1.15, .2) * fade,
            child: CustomPaint(painter: _DashedBox()),
          ),
        ),
        // stickers
        Positioned(
          left: 28,
          top: 128,
          child: Transform.translate(
            offset: Offset(-460 * out1, 0),
            child: Transform.rotate(
              angle: (-16 + 11 * t1 - 9 * out1) * math.pi / 180,
              child: Transform.scale(
                scale: 1.7 - .7 * t1,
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
            offset: Offset(460 * out2, 0),
            child: Transform.rotate(
              angle: (8 - 11 * t2 + 11 * out2) * math.pi / 180,
              child: Transform.scale(
                scale: 1.7 - .7 * t2,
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
        // handwriting, revealed left to right
        Positioned(
          left: 38,
          top: 280,
          child: Opacity(
            opacity: fade,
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
        ),
        // big mascot
        Positioned(
          left: -79,
          top: 337,
          width: 560,
          height: 560,
          child: Opacity(
            opacity: _leaving ? 0 : 1,
            child: Transform.translate(
              offset: Offset(0, 560 * (1 - rise)),
              child: GestureDetector(
                onTap: () {
                  _big.currentState?.squish();
                  Fx.play(Sfx.mascotTap);
                },
                child: SizedBox(
                  key: _bigBox,
                  child: Mascot(
                    key: _big,
                    size: 560,
                    startClosed: true,
                    skirt: 1,
                  ),
                ),
              ),
            ),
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
              opacity: btn * fade,
              child: Transform.translate(
                offset: Offset(0, 18 * (1 - btn)),
                child: Pressable(
                  onTap: _start,
                  fx: Sfx.getStarted,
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

  /// The big mascot shrinking into its home spot (power3.inOut, from .12 s).
  Widget _flyer() {
    final reduce = reduceMotionOf(context);
    final p = _oseg(.12, reduce ? .25 : .75, Curves.easeInOutCubic);
    final root = context.findRenderObject() as RenderBox?;
    var target = widget.target;
    if (root != null && root.attached) {
      final tl = root.globalToLocal(target.topLeft);
      target = tl & target.size;
    }
    final r = Rect.lerp(_from, target, p)!;
    return Positioned.fromRect(
      rect: r,
      child: FittedBox(
        child: Mascot(
          size: 560,
          idle: false,
          skirt: 1 - p,
          key: const ValueKey('flyer'),
        ),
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

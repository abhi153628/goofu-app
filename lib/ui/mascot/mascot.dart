import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/motion.dart';
import '../theme/tokens.dart';

/// GSAP-style `back.out(s)`.
class BackOut extends Curve {
  const BackOut([this.s = 1.70158]);
  final double s;

  @override
  double transformInternal(double t) {
    final u = t - 1;
    return u * u * ((s + 1) * u + s) + 1;
  }
}

/// Eyelid offsets (SVG units). Closed covers the eye; rest leaves it open.
const lidClosed = 58.0;

enum Mood { open, wide, sleepy, closed }

/// The Fukdo mascot: a sunny round body with a ✓ hair tuft and googly eyes
/// (port of `mascotSVG()` + `makeMascot()`). Reach it through a
/// `GlobalKey<MascotState>` to make it blink, look, hop, squish or duck.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    required this.size,
    this.idle = true,
    this.startClosed = false,
    this.color,
    this.skirt = 0,
  });
  final double size;

  /// Body colour; defaults to the theme's mascot colour.
  final Color? color;

  /// 0…1: how far the body continues straight down past its circle
  /// (1 on the onboarding, so the bottom is fully covered, no round cut).
  final double skirt;

  /// Random blinks and glances every 2–4.6 s.
  final bool idle;
  final bool startClosed;

  @override
  State<Mascot> createState() => MascotState();
}

class MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final _lid = AnimationController.unbounded(
    vsync: this,
    value: widget.startClosed ? lidClosed : -3,
  );
  late final _px = AnimationController.unbounded(vsync: this);
  late final _py = AnimationController.unbounded(vsync: this);
  late final _bodyY = AnimationController.unbounded(vsync: this);
  late final _hair = AnimationController.unbounded(vsync: this);
  late final _sx = AnimationController.unbounded(vsync: this, value: 1);
  late final _sy = AnimationController.unbounded(vsync: this, value: 1);
  late final _mouth = AnimationController.unbounded(vsync: this, value: 1);
  late final Listenable _all = Listenable.merge([
    _lid,
    _px,
    _py,
    _bodyY,
    _hair,
    _sx,
    _sy,
    _mouth,
  ]);

  double _rest = -3;
  bool busy = false;
  bool _paused = false;
  Timer? _idle, _lookBack;
  final _rnd = math.Random();

  @override
  void initState() {
    super.initState();
    if (widget.startClosed) _rest = lidClosed;
    _scheduleIdle();
  }

  @override
  void dispose() {
    _idle?.cancel();
    _lookBack?.cancel();
    for (final c in [_lid, _px, _py, _bodyY, _hair, _sx, _sy, _mouth]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _reduce => reduceMotionOf(context);

  /// Stops the idle life (app in background, off screen).
  set paused(bool v) {
    _paused = v;
    if (v) {
      _idle?.cancel();
    } else {
      _scheduleIdle();
    }
  }

  void _scheduleIdle() {
    _idle?.cancel();
    if (!widget.idle || _paused) return;
    _idle = Timer(Duration(milliseconds: 2000 + _rnd.nextInt(2600)), () {
      if (!mounted) return;
      if (!busy) {
        if (_rnd.nextDouble() < .55) {
          blink();
        } else {
          look(
            _rnd.nextDouble() * 2 - 1,
            _rnd.nextDouble() * 1.2 - .5,
            hold: 1100,
          );
        }
      }
      _scheduleIdle();
    });
  }

  Future<void> _to(
    AnimationController c,
    double v,
    int ms, [
    Curve curve = Curves.linear,
  ]) => c
      .animateTo(
        v,
        duration: Duration(milliseconds: ms),
        curve: curve,
      )
      .orCancel
      .catchError((_) {});

  void blink() {
    if (busy || !mounted) return;
    _to(_lid, lidClosed, 70, Curves.easeIn).then((_) {
      if (mounted) _to(_lid, _rest, 140, Curves.easeOut);
    });
  }

  /// Pupils toward (dx, dy) in −1…1.
  void look(double dx, double dy, {int? hold}) {
    if (!mounted) return;
    _to(_px, dx.clamp(-1.0, 1.0), 280, Curves.easeOutCubic);
    _to(_py, dy.clamp(-1.0, 1.0), 280, Curves.easeOutCubic);
    _lookBack?.cancel();
    if (hold != null) {
      _lookBack = Timer(Duration(milliseconds: hold), () => look(0, 0));
    }
  }

  /// Looks toward a point on screen.
  void lookAt(Offset global) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final c = box.localToGlobal(
      Offset(box.size.width / 2, box.size.height * .55),
    );
    final d = global - c;
    final len = d.distance == 0 ? 1.0 : d.distance;
    look(d.dx / len, (d.dy / len).clamp(-.7, 1.0), hold: 900);
  }

  void mood(Mood m) {
    _rest = switch (m) {
      Mood.wide => -6.0,
      Mood.closed => lidClosed,
      Mood.sleepy => 16.0,
      Mood.open => -3.0,
    };
    _to(_lid, _rest, 220, Curves.easeOut);
  }

  void hop() {
    if (!mounted) return;
    if (_reduce) return blink();
    _to(_bodyY, -18, 170, Curves.easeOut).then((_) {
      if (mounted) _to(_bodyY, 0, 600, const ElasticOutCurve(.45));
    });
    _hair.value = -18;
    _to(_hair, 0, 900, const ElasticOutCurve(.3));
    _to(_lid, 34, 100).then(
      (_) => Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _to(_lid, _rest, 300);
      }),
    );
    _to(_mouth, 1.5, 160, Curves.easeOut).then((_) {
      if (mounted) _to(_mouth, 1, 160, Curves.easeIn);
    });
  }

  void squish() {
    if (!mounted) return;
    _to(_sx, 1.12, 100, Curves.easeOut);
    _to(_sy, .84, 100, Curves.easeOut).then((_) {
      if (!mounted) return;
      _to(_sx, 1, 600, const ElasticOutCurve(.4));
      _to(_sy, 1, 600, const ElasticOutCurve(.4));
    });
    _hair.value = 12;
    _to(_hair, 0, 800, const ElasticOutCurve(.3));
    blink();
  }

  void stretch(bool on) {
    final ms = on ? 180 : 500;
    final c = on ? Curves.easeOut : const ElasticOutCurve(.45);
    _to(_sx, on ? .94 : 1, ms, c);
    _to(_sy, on ? 1.08 : 1, ms, c);
  }

  void duck() {
    if (!mounted || _reduce) return;
    _to(_bodyY, 22, 120, Curves.easeIn).then((_) {
      if (mounted) _to(_bodyY, 0, 500, const BackOut(2.2));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _MascotPainter(
            this,
            _Palette.of(widget.color ?? AppTheme.of(context).mascot),
            widget.skirt,
          ),
        ),
      ),
    );
  }
}

/// Body, shade, rays and cheeks derived from one body colour.
class _Palette {
  const _Palette(this.body, this.shade, this.rays, this.cheek);
  final Color body, shade, rays, cheek;

  static _Palette of(Color body) {
    final h = HSLColor.fromColor(body);
    Color tone(double dl, double ds) => h
        .withLightness((h.lightness + dl).clamp(0.0, 1.0))
        .withSaturation((h.saturation + ds).clamp(0.0, 1.0))
        .toColor();
    return _Palette(
      body,
      tone(-.07, 0),
      // Rays: a warmer, deeper, fully saturated tone of the body
      // (golden orange on a yellow sun).
      HSLColor.fromColor(body)
          .withHue((h.hue - 22) % 360)
          .withSaturation(math.min(1, h.saturation + .2))
          .withLightness((h.lightness - .06).clamp(.3, .7))
          .toColor(),
      Color.lerp(body, const Color(0xFFFF5A5A), .55)!.withValues(alpha: .38),
    );
  }

  @override
  bool operator ==(Object o) => o is _Palette && o.body == body;

  @override
  int get hashCode => body.hashCode;
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.m, this.c, this.skirt) : super(repaint: m._all);
  final MascotState m;
  final _Palette c;
  final double skirt;

  static const _ink = Color(0xFF141414);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200);
    // Whole body: hop/duck, then squish around the feet (100, 200).
    canvas.translate(0, m._bodyY.value);
    canvas
      ..translate(100, 200)
      ..scale(m._sx.value, m._sy.value)
      ..translate(-100, -200);

    // Sun rays round the top of the head; they spring when it hops.
    final spring = m._hair.value;
    canvas
      ..save()
      ..translate(100, 120)
      ..rotate(spring * .6 * math.pi / 180)
      ..translate(-100, -120);
    final ray = Paint()
      ..color = c.rays
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    final reach = 1 + spring.abs() / 70;
    for (var i = 0; i < 7; i++) {
      final a = (-150 + i * 20) * math.pi / 180;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        const Offset(100, 120) + dir * 92,
        const Offset(100, 120) + dir * (92 + 15 * reach),
        ray,
      );
    }
    canvas.restore();

    final bodyPaint = Paint()..color = c.body;
    canvas.drawCircle(const Offset(100, 120), 80, bodyPaint);
    if (skirt > 0) {
      // Straight sides down past the bottom of the screen.
      canvas.drawRect(
        Rect.fromLTRB(20, 120, 180, 120 + 300 * skirt),
        bodyPaint,
      );
    }
    // darker belly crescent
    final belly = Path()
      ..moveTo(30, 150)
      ..arcToPoint(
        const Offset(170, 150),
        radius: const Radius.circular(80),
        clockwise: false,
      )
      ..arcToPoint(
        const Offset(30, 150),
        radius: const Radius.elliptical(92, 70),
      )
      ..close();
    if (skirt < .5) {
      canvas.drawPath(belly, Paint()..color = c.shade.withValues(alpha: .55));
    }

    const e1 = Rect.fromLTWH(71 - 24, 104 - 28, 48, 56);
    const e2 = Rect.fromLTWH(129 - 24, 104 - 28, 48, 56);
    final white = Paint()..color = _white;
    canvas
      ..drawOval(e1, white)
      ..drawOval(e2, white);

    // pupils + shine
    canvas
      ..save()
      ..translate(m._px.value * 9, m._py.value * 8);
    final ink = Paint()..color = _ink;
    canvas
      ..drawCircle(const Offset(73, 108), 11.5, ink)
      ..drawCircle(const Offset(127, 108), 11.5, ink)
      ..drawCircle(const Offset(77, 103), 3.4, white)
      ..drawCircle(const Offset(131, 103), 3.4, white)
      ..restore();

    // eyelids, clipped to each eye
    final lid = m._lid.value;
    for (final (eye, x) in [(e1, 44.0), (e2, 102.0)]) {
      canvas
        ..save()
        ..clipPath(Path()..addOval(eye))
        ..drawRect(Rect.fromLTWH(x, 18 + lid, 54, 58), Paint()..color = c.shade)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 73 + lid, 54, 3.6),
            const Radius.circular(1.8),
          ),
          ink,
        )
        ..restore();
    }

    final cheek = Paint()..color = c.cheek;
    canvas
      ..drawCircle(const Offset(48, 140), 10, cheek)
      ..drawCircle(const Offset(152, 140), 10, cheek);

    canvas
      ..save()
      ..translate(101, 146)
      ..scale(1, m._mouth.value)
      ..translate(-101, -146);
    canvas.drawPath(
      Path()
        ..moveTo(80, 146)
        ..quadraticBezierTo(101, 164, 124, 143),
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.m != m || old.c != c || old.skirt != skirt;
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../config/app_config.dart';
import '../../core/dates.dart';
import '../../core/motion.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../widgets/ring_icon.dart';

// ------------------------------------------------------------------ toast

class ToastController extends ChangeNotifier {
  String text = '';
  String? underline;
  VoidCallback? onTap;
  int _n = 0;
  int get n => _n;

  /// Hides any toast at once (recording starts).
  final hidden = ValueNotifier<int>(0);
  void hide() => hidden.value++;

  /// [underline] is a word in [text] to underline (like the web `<u>`).
  void show(String text, {String? underline, VoidCallback? onTap}) {
    this.text = text;
    this.underline = underline;
    this.onTap = onTap;
    _n++;
    notifyListeners();
  }
}

/// Dark pill that pops in (back-out), holds 2 s, then shrinks away.
class Toast extends StatefulWidget {
  const Toast({super.key, required this.controller});
  final ToastController controller;

  @override
  State<Toast> createState() => _ToastState();
}

class _ToastState extends State<Toast> with SingleTickerProviderStateMixin {
  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  Timer? _hold;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_show);
    widget.controller.hidden.addListener(_hide);
  }

  void _hide() {
    _hold?.cancel();
    if (_in.value == 0) return;
    setState(() => _leaving = true);
    _in.animateTo(0, duration: const Duration(milliseconds: 100));
  }

  void _show() {
    _hold?.cancel();
    setState(() => _leaving = false);
    _in.forward(from: 0);
    _hold = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      setState(() => _leaving = true);
      _in.animateTo(
        0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeIn,
      );
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    widget.controller.removeListener(_show);
    widget.controller.hidden.removeListener(_hide);
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: _in,
      builder: (context, _) {
        final v = _in.value;
        if (v == 0) return const SizedBox.shrink();
        final scale = _leaving
            ? .8 + .2 * v
            : .6 + .4 * Curves.easeOutBack.transform(v);
        final bg = Color.lerp(
          const Color(0xFFBDBDBD),
          const Color(0xFF2A2A2A),
          _leaving ? 1 : v,
        )!;
        final textA = _leaving ? 1.0 : ((v - .4) / .6).clamp(0.0, 1.0);
        final style = TextStyle(
          fontFamily: Fonts.text,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: Color.fromRGBO(255, 255, 255, textA),
        );
        final parts = c.underline == null
            ? [c.text]
            : c.text.split(c.underline!);
        return Opacity(
          opacity: _leaving ? v : 1,
          child: Transform.scale(
            scale: scale,
            child: Semantics(
              liveRegion: true,
              child: GestureDetector(
                onTap: c.onTap,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: style,
                      children: [
                        TextSpan(text: parts.first),
                        if (c.underline != null) ...[
                          TextSpan(
                            text: c.underline,
                            style: style.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: style.color,
                            ),
                          ),
                          TextSpan(text: parts.skip(1).join(c.underline!)),
                        ],
                      ],
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ voice bar

/// Black bar with 35 live level bars in the accent colour.
class VoiceBar extends StatefulWidget {
  const VoiceBar({super.key, required this.level, required this.color});
  final ValueNotifier<double> level;
  final Color color;

  @override
  State<VoiceBar> createState() => _VoiceBarState();
}

class _VoiceBarState extends State<VoiceBar> {
  final _levels = ValueNotifier<List<double>>(List.filled(35, .15));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final l = [..._levels.value.skip(1), widget.level.value];
      _levels.value = l;
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _levels.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Recording. Tap the record button again to stop.',
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(30),
        ),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _Wave(_levels, widget.color),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Wave extends CustomPainter {
  _Wave(this.levels, this.color) : super(repaint: levels);
  final ValueNotifier<List<double>> levels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 374;
    final p = Paint()..color = color;
    final l = levels.value;
    for (var i = 0; i < l.length; i++) {
      final h = (10 + l[i] * 54);
      final x = (12 + i * 10) * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height / 2 - h / 2, 4, h),
          const Radius.circular(2),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Wave old) => old.color != color;
}

// ------------------------------------------------------------------ tip card

class TipCard extends StatelessWidget {
  const TipCard({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    const states = [
      ('To do', 0),
      ('Started', 1),
      ('In progress', 2),
      ('Done', 3),
    ];
    return Container(
      constraints: const BoxConstraints(minHeight: 136),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 21),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Four simple states',
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1C1C1C),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Padding(
                padding: const EdgeInsets.only(right: 40),
                child: Text(
                  'Tap a to-do to set where it stands, or swipe left on it to move it to the next state.',
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 11.3,
                    height: 14.5 / 11.3,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF8E8E8E),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: EdgeInsets.zero,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      for (var i = 0; i < states.length; i++) ...[
                        if (i > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              PhosphorIconsBold.caretRight,
                              size: 9,
                              color: Color(0xFF999999),
                            ),
                          ),
                        Container(
                          height: 24,
                          padding: const EdgeInsets.fromLTRB(7, 0, 9, 0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFEBEBEB)),
                          ),
                          child: Row(
                            children: [
                              RingIcon(
                                state: states[i].$2,
                                color: const Color(0xFF333333),
                                size: 11,
                                checkColor: const Color(0xFFF5F5F5),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                states[i].$1,
                                style: TextStyle(
                                  fontFamily: Fonts.text,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF333333),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 2,
            top: 0,
            child: Pressable(
              onTap: onClose,
              semanticLabel: 'Close tip',
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  PhosphorIconsBold.x,
                  size: 13,
                  color: Color(0xFFA0A0A0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ nudge card

/// Shown once after the first completed to-do. Leads into the system
/// notification prompt (one clear button, as App Review prefers).
class NudgeCard extends StatefulWidget {
  const NudgeCard({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<NudgeCard> createState() => _NudgeCardState();
}

class _NudgeCardState extends State<NudgeCard>
    with SingleTickerProviderStateMixin {
  late final _bell = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _bell.forward();
    });
  }

  @override
  void dispose() {
    _bell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 334,
      height: 493,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Column(
        children: [
          const SizedBox(height: 42),
          AnimatedBuilder(
            animation: _bell,
            builder: (_, child) {
              final v = reduceMotionOf(context)
                  ? 1.0
                  : const ElasticOutCurve(.35).transform(_bell.value);
              return Transform.rotate(
                angle: (-14 + 14 * v) * math.pi / 180,
                alignment: const Alignment(0, -.7),
                child: child,
              );
            },
            child: const SizedBox(
              height: 200,
              child: Center(
                child: Text('🔔', style: TextStyle(fontSize: 150, height: 1)),
              ),
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Loving $appName\nso far?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 27,
                height: 33 / 27,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111111),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Turn on nudges to stay on track\nand keep your to-do list moving',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Fonts.text,
              fontSize: 15.5,
              height: 20 / 15.5,
              color: const Color(0xFF8A8A8A),
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Pressable(
              onTap: widget.onContinue,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Continue',
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks which day a bare weekday meant ("Wednesday" → this one or the
/// next), one to-do at a time. Shows the to-do so the question has context.
class AskDayCard extends StatelessWidget {
  const AskDayCard({
    super.key,
    required this.title,
    required this.choices,
    required this.now,
    required this.onPick,
    required this.onSkip,
    this.left = 0,
  });

  final String title;
  final (DateTime, DateTime) choices;
  final DateTime now;
  final ValueChanged<DateTime> onPick;
  final VoidCallback onSkip;

  /// Questions still waiting after this one.
  final int left;

  static const _wd = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final (a, b) = choices;
    final day = _wd[a.weekday - 1];
    Widget pill(DateTime d, String top, bool primary) => Expanded(
      child: Pressable(
        fx: null,
        semanticLabel: '$top, ${dueLabel(d, now)}',
        onTap: () => onPick(d),
        child: Container(
          height: 64,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: primary ? const Color(0xFF111111) : const Color(0xFFF1F1F1),
            borderRadius: BorderRadius.circular(22),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  top,
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: primary
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF111111),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  shortDate(d),
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primary
                        ? const Color(0xB3FFFFFF)
                        : const Color(0xFF8A8A8A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Container(
      width: 334,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Which $day?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 24,
                height: 30 / 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
                color: const Color(0xFF111111),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '“$title”',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: Fonts.text,
              fontSize: 15.5,
              height: 20 / 15.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF8A8A8A),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              pill(a, dayDiff(now, a) == 0 ? 'Today' : 'This $day', true),
              const SizedBox(width: 10),
              pill(b, 'Next $day', false),
            ],
          ),
          const SizedBox(height: 6),
          Pressable(
            fx: null,
            onTap: onSkip,
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  left > 0 ? 'No date  ·  $left more' : 'No date',
                  style: TextStyle(
                    fontFamily: Fonts.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF8A8A8A),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

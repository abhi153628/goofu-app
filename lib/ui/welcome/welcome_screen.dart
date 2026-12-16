import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/app_config.dart';
import '../../core/motion.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';

/// First launch: the name in big wobbly letters, a line, and Get Started.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _in.forward();
    });
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Animation<double> _seg(double a, double b) => CurvedAnimation(
    parent: _in,
    curve: Interval(a, b, curve: Curves.easeOut),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final reduce = reduceMotionOf(context);
    final logo = _seg(0, .5),
        art = _seg(.08, .5),
        tag = _seg(.25, .6),
        btn = _seg(.4, .9);
    final k = size.width / 402;
    final logoTop = math.max(
      MediaQuery.paddingOf(context).top + 20,
      size.height * .12,
    );
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 234 * k,
            child: FadeTransition(
              opacity: art,
              child: AnimatedBuilder(
                animation: art,
                builder: (_, c) => Transform.translate(
                  offset: Offset(0, reduce ? 0 : 20 * (1 - art.value)),
                  child: c,
                ),
                child: ExcludeSemantics(
                  child: SvgPicture.asset(
                    'assets/art/welcome_scene.svg',
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: logoTop,
            height: 290 * k,
            child: FadeTransition(
              opacity: logo,
              child: AnimatedBuilder(
                animation: logo,
                builder: (_, c) => Transform.scale(
                  scale: reduce ? 1 : .92 + .08 * logo.value,
                  child: c,
                ),
                child: Semantics(
                  header: true,
                  label: appName,
                  child: const ExcludeSemantics(child: _Wordmark()),
                ),
              ),
            ),
          ),
          Positioned(
            left: 30,
            right: 30,
            top: logoTop + 306 * k,
            child: FadeTransition(
              opacity: tag,
              child: Text(
                'Say it or type it. Tap the ring when it’s done. A to-do list that stays out of your way.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 22,
                  height: 29 / 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.2,
                  color: const Color(0xFF111111),
                ),
              ),
            ),
          ),
          Positioned(
            left: 34,
            right: 34,
            bottom: 234 * k + 24,
            child: FadeTransition(
              opacity: btn,
              child: AnimatedBuilder(
                animation: btn,
                builder: (_, c) => Transform.translate(
                  offset: Offset(0, reduce ? 0 : 12 * (1 - btn.value)),
                  child: c,
                ),
                child: Pressable(
                  onTap: widget.onStart,
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Text(
                      'Get Started',
                      style: TextStyle(
                        fontFamily: Fonts.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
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

/// The app name, split over two lines with small tilts (web `ART.logo`).
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final name = appName.toLowerCase();
    final cut = (name.length / 2).ceil();
    final lines = [name.substring(0, cut), name.substring(cut)];
    const tilts = [-6.0, 4.0, -3.0, 5.0, -5.0, 3.0];
    var n = 0;
    Widget line(String s) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in s.characters)
          Transform.rotate(
            angle: tilts[n++ % tilts.length] * math.pi / 180,
            child: Text(
              ch,
              style: const TextStyle(
                fontFamily: Fonts.rounded,
                fontWeight: FontWeight.w900,
                fontSize: 150,
                height: 1,
                letterSpacing: -8,
                color: Color(0xFFE8245A),
              ),
            ),
          ),
      ],
    );
    return FittedBox(
      fit: BoxFit.contain,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(lines[0]),
            if (lines[1].isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 160),
                child: line(lines[1]),
              ),
          ],
        ),
      ),
    );
  }
}

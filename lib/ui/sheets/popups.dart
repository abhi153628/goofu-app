import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../core/motion.dart';
import '../theme/tokens.dart';
import '../widgets/glass.dart';

/// Data for the dark glass popup menu.
class MenuSpec {
  const MenuSpec(this.items, this.anchor, this.onPick, {this.tall = false});
  final List<String> items;
  final Rect anchor;
  final ValueChanged<String> onPick;
  final bool tall;
}

/// Scales in from its anchor (back-out), like the web `.menu`.
class GlassMenu extends StatefulWidget {
  const GlassMenu({
    super.key,
    required this.spec,
    required this.screen,
    required this.onClose,
  });
  final MenuSpec spec;
  final Size screen;
  final VoidCallback onClose;

  @override
  State<GlassMenu> createState() => _GlassMenuState();
}

class _GlassMenuState extends State<GlassMenu>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _close([String? pick]) async {
    if (pick != null) {
      Haptics.play(Hap.select);
      widget.spec.onPick(pick);
    }
    await _c.animateBack(0, duration: const Duration(milliseconds: 120));
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    final w = s.tall ? 210.0 : 252.0;
    final h = math.min(s.tall ? 370.0 : 400.0, s.items.length * 42.0 + 16);
    final a = s.anchor;
    double left, top;
    Alignment origin;
    if (s.tall) {
      left = a.center.dx - w / 2;
      top = a.top - h - 8;
      origin = Alignment.bottomCenter;
    } else {
      left = math.min(widget.screen.width - 16 - w, a.right - w + 12);
      top = a.center.dy - h / 2;
      origin = const Alignment(.8, .6);
    }
    left = left.clamp(12.0, widget.screen.width - w - 12);
    top = top.clamp(
      MediaQuery.paddingOf(context).top + 8,
      widget.screen.height - h - 12,
    );
    final reduce = reduceMotionOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: w,
          height: h,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, child) {
              final v = _c.value;
              return Opacity(
                opacity: v,
                child: Transform.scale(
                  scale: reduce ? 1 : .5 + .5 * Curves.easeOutBack.transform(v),
                  alignment: origin,
                  child: child,
                ),
              );
            },
            child: Glass(
              radius: BorderRadius.circular(24),
              tint: const Color(0xFF626264),
              tintOpacity: .88,
              edgeOpacity: .15,
              solid: const Color(0xFF3A3A3C),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                physics: const BouncingScrollPhysics(),
                children: [
                  for (final item in s.items)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _close(item),
                      child: SizedBox(
                        height: 42,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: Fonts.text,
                                fontSize: 17,
                                color: const Color(0xFFFFFFFF),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Data for the time wheel.
class TimeSpec {
  const TimeSpec(this.title, this.minutes, this.onDone);
  final String title;
  final int minutes;
  final ValueChanged<int> onDone;
}

/// Glass popup with an iOS time wheel and a Done button.
class TimePickerPop extends StatefulWidget {
  const TimePickerPop({super.key, required this.spec, required this.onClose});
  final TimeSpec spec;
  final VoidCallback onClose;

  @override
  State<TimePickerPop> createState() => _TimePickerPopState();
}

class _TimePickerPopState extends State<TimePickerPop>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..forward();
  late int _m = widget.spec.minutes;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    Haptics.play(Hap.select);
    widget.spec.onDone(_m);
    await _c.animateBack(0, duration: const Duration(milliseconds: 150));
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _done,
          ),
        ),
        Positioned(
          left: 10,
          right: 10,
          bottom: math.max(bottom, 10),
          height: 335,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, child) => Opacity(
              opacity: _c.value,
              child: Transform.scale(
                scale: reduceMotionOf(context)
                    ? 1
                    : .6 + .4 * Curves.easeOutBack.transform(_c.value),
                alignment: const Alignment(.6, -.4),
                child: child,
              ),
            ),
            child: Glass(
              radius: BorderRadius.circular(44),
              tint: const Color(0xFF6E6E70),
              tintOpacity: .86,
              edgeOpacity: .15,
              solid: const Color(0xFF3A3A3C),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 46,
                    child: Text(
                      widget.spec.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: Fonts.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 32,
                    child: CupertinoButton(
                      onPressed: _done,
                      child: Text(
                        'Done',
                        style: TextStyle(
                          fontFamily: Fonts.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0A84FF),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 30,
                    right: 30,
                    top: 90,
                    bottom: 24,
                    child: CupertinoTheme(
                      data: const CupertinoThemeData(
                        brightness: Brightness.dark,
                      ),
                      child: CupertinoDatePicker(
                        mode: CupertinoDatePickerMode.time,
                        initialDateTime: DateTime(
                          now.year,
                          now.month,
                          now.day,
                          _m ~/ 60,
                          _m % 60,
                        ),
                        onDateTimeChanged: (d) {
                          Haptics.play(Hap.tick);
                          _m = d.hour * 60 + d.minute;
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

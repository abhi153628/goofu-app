import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/motion.dart';
import 'package:goofu/core/notch.dart';
import 'package:goofu/core/task_parser.dart';

void main() {
  group('notch path', () {
    const w = 360.0;
    for (final h in [706.0, 567.0, 480.0]) {
      test('height $h', () {
        final ys = Notch.yStartOf(h), ye = Notch.yEndOf(h);
        expect(ye - ys, Notch.dockH + 2 * Notch.gap);
        final p = Notch.path(Size(w, h));
        final b = p.getBounds();
        expect(b.left, closeTo(0, .01));
        expect(b.top, closeTo(0, .01));
        expect(b.right, closeTo(w, .01));
        expect(b.bottom, closeTo(h, .01));
        final mid = (ys + ye) / 2;
        // Cut away beside the dock…
        expect(p.contains(Offset(w - 10, mid)), isFalse);
        expect(p.contains(Offset(w - Notch.d - 10, mid)), isTrue);
        // …full width above it and in the strip below it.
        expect(p.contains(Offset(w - 10, Notch.y0Of(h) - 2)), isTrue);
        expect(p.contains(Offset(w - 40, h - 15)), isTrue);
        expect(Notch.y0Of(h), greaterThanOrEqualTo(Notch.r));
        expect(Notch.at(mid, h), Notch.d);
        expect(Notch.at(Notch.y0Of(h) - 1, h), 0);
        expect(Notch.at(h - 10, h), 0);
        // The dock fits inside the straight part with room to spare.
        expect(Notch.dockTopOf(h), ys + Notch.gap);
        expect(Notch.dockTopOf(h) + Notch.dockH, ye - Notch.gap);
      });
    }

    test('closed notch (dock away) is a plain rounded box', () {
      final p = Notch.path(const Size(w, 600), depth: 0);
      expect(p.contains(const Offset(w - 10, 400)), isTrue);
      expect(Notch.at(400, 600, depth: 0), 0);
    });

    test('cards hug the notch', () {
      expect(
        Notch.cardWidth(panelW: w, panelH: 706, top: 28, height: 52),
        w - 16,
      );
      final mid = (Notch.yStartOf(706) + Notch.yEndOf(706)) / 2;
      expect(
        Notch.cardWidth(panelW: w, panelH: 706, top: mid - 26, height: 52),
        w - Notch.d - 20,
      );
    });
  });

  group('motion maths', () {
    test('rubber band shrinks the overshoot', () {
      expect(rubberBand(0, 300), 0);
      expect(rubberBand(100, 300), lessThan(100 * .55));
      expect(rubberBand(-100, 300), -rubberBand(100, 300));
    });

    test('projection', () {
      expect(project(1000, .99), closeTo(99, .01));
      expect(project(-500, .998), closeTo(-249.5, .01));
    });
  });

  group('parser', () {
    final now = DateTime(2026, 12, 16, 10); // a Wednesday

    test('voice: several tasks, dates and categories', () {
      final r = parseVoice(
        'um remind me to buy milk tomorrow and then call mom on friday',
        now,
      );
      expect(r.length, 2);
      expect(r[0].title, 'Buy milk');
      expect(r[0].cat, 'Home');
      expect(r[0].due, DateTime(2026, 12, 17));
      expect(r[1].title, 'Call mom');
      expect(r[1].cat, 'Family');
      expect(r[1].due, DateTime(2026, 12, 18));
    });

    test('voice: nothing useful', () {
      expect(parseVoice('um ok', now), isEmpty);
    });

    test('typed: same weekday means next week', () {
      final r = parseTyped('team meeting wednesday', now);
      expect(r.title, 'Team meeting');
      expect(r.due, DateTime(2026, 12, 23));
      expect(r.cat, 'Work');
    });

    test('typed: no date', () {
      final r = parseTyped('practice guitar', now);
      expect(r.due, isNull);
      expect(r.cat, 'Hobbies');
    });
  });
}

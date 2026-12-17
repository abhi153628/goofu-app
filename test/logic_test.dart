import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/motion.dart';
import 'package:goofu/core/notch.dart';
import 'package:goofu/core/task_parser.dart';

void main() {
  group('notch path', () {
    const w = 360.0;
    for (final h in [706.0, 612.0, 441.0]) {
      test('height $h', () {
        final y0 = Notch.y0Of(h);
        expect(y0, h - Notch.dockH - 8 - Notch.t);
        final p = Notch.path(Size(w, h));
        final b = p.getBounds();
        expect(b.left, closeTo(0, .01));
        expect(b.top, closeTo(0, .01));
        expect(b.right, closeTo(w, .01));
        expect(b.bottom, closeTo(h, .01));
        // The bottom-right corner is cut away for the dock…
        expect(p.contains(Offset(w - 10, h - 40)), isFalse);
        expect(p.contains(Offset(w - Notch.d - 10, h - 40)), isTrue);
        // …but the top is full width.
        expect(p.contains(Offset(w - 10, 60)), isTrue);
        expect(Notch.at(h - 40, h), Notch.d);
        expect(Notch.at(50, h), 0);
        expect(Notch.at(y0 + Notch.t / 2, h), closeTo(Notch.d / 2, .01));
      });
    }

    test('closed notch (dock away) is a plain rounded box', () {
      final p = Notch.path(const Size(w, 600), depth: 0);
      expect(p.contains(const Offset(w - 10, 560)), isTrue);
      expect(Notch.at(560, 600, depth: 0), 0);
    });

    test('cards hug the notch', () {
      expect(
        Notch.cardWidth(panelW: w, panelH: 706, top: 28, height: 52),
        w - 16,
      );
      expect(
        Notch.cardWidth(panelW: w, panelH: 706, top: 600, height: 52),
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

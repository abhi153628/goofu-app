import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/haptics.dart';
import 'package:goofu/data/models.dart';
import 'package:goofu/data/store.dart';
import 'package:goofu/services/sound.dart';
import 'package:goofu/state/app_controller.dart';
import 'package:goofu/ui/app.dart';
import 'package:goofu/ui/home/home_screen.dart';

import 'helpers.dart';

/// Phone sizes: iPhone SE, 16 Pro, 16 Pro Max, a small Android.
const sizes = [Size(375, 667), Size(402, 874), Size(440, 956), Size(360, 740)];

Future<ProviderContainer> pumpAt(
  WidgetTester tester,
  Size size, {
  double text = 1,
  int theme = 0,
  MemoryStore? store,
  double top = 47,
  double bottom = 34,
}) async {
  Haptics.enabled = false;
  Sound.available = false;
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: top * 3, bottom: bottom * 3);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final s = store ?? seenStore();
  s.write('settings', Settings(theme: theme).toJson());
  final c = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(s),
      clockProvider.overrideWithValue(() => fixedNow),
      voiceProvider.overrideWithValue(FakeVoice()),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const TodoApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

void noError(WidgetTester tester, {String? reason}) {
  final e = tester.takeException();
  if (e != null) {
    for (final r in tester.allRenderObjects.whereType<RenderFlex>()) {
      if (!r.hasSize) continue;
      var total = 0.0;
      r.visitChildren((c) {
        if (c is RenderBox && c.hasSize) {
          total += r.direction == Axis.horizontal
              ? c.size.width
              : c.size.height;
        }
      });
      final avail = r.direction == Axis.horizontal
          ? r.size.width
          : r.size.height;
      if (total > avail + .5) {
        final cr = r.debugCreator.toString();
        debugPrint(
          'OVER ${total - avail} ${cr.substring(0, cr.length.clamp(0, 600))}',
        );
      }
    }
  }
  if (e != null) {
    fail('${reason ?? ''} ${e is FlutterError ? e.toStringDeep() : e}');
  }
}

void main() {
  for (final size in sizes) {
    testWidgets(
      'home + every page lays out at ${size.width.toInt()}×${size.height.toInt()}, large text, dark theme',
      (tester) async {
        final c = await pumpAt(tester, size, text: 1.3, theme: 11);
        noError(tester);

        for (final p in [
          ListPage.upcoming,
          ListPage.completed,
          ListPage.todo,
        ]) {
          c.read(appProvider.notifier).setPage(p);
          await settle(tester, 700);
          noError(tester);
        }

        await tester.tap(find.bySemanticsLabel('Settings'));
        await settle(tester, 700);
        for (final row in [
          'To-Do Settings',
          'Nudges',
          'About & Support',
          'To-Do Language',
        ]) {
          await tester.tap(find.text(row));
          await settle(tester, 600);
          noError(tester, reason: row);
          await tester.tap(find.bySemanticsLabel('Back').last);
          await settle(tester, 600);
        }
        await tester.tap(find.text('Accomplishments'));
        await settle(tester, 900);
        noError(tester);
      },
    );
  }

  testWidgets('first launch shows the welcome screen, then the tip', (
    tester,
  ) async {
    final c = await pumpAt(tester, const Size(402, 874), store: MemoryStore());
    expect(find.text('Get Started'), findsOneWidget);
    expect(c.read(appProvider).todo, isNotEmpty);

    await tester.tap(find.text('Get Started'));
    await settle(tester, 2500);
    expect(c.read(appProvider).flags.seenWelcome, isTrue);
    expect(find.text('Get Started'), findsNothing);
    expect(find.text('Four simple states'), findsOneWidget);
  });

  testWidgets('erase all data starts fresh', (tester) async {
    final store = seenStore();
    writeTodo(store, [task('a', 'Something private')]);
    final c = await pumpAt(tester, const Size(402, 874), store: store);
    expect(find.text('Something private'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Settings'));
    await settle(tester, 700);
    await tester.tap(find.text('About & Support'));
    await settle(tester, 600);
    await tester.tap(find.text('Erase All Data'));
    await settle(tester, 600);
    await tester.tap(find.text('Erase Everything'));
    await settle(tester, 1500);

    expect(
      c.read(appProvider).todo.any((t) => t.title == 'Something private'),
      isFalse,
    );
    expect(c.read(appProvider).flags.seenWelcome, isFalse);
  });
}

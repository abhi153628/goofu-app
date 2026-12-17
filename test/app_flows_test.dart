import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/data/models.dart';
import 'package:goofu/state/app_controller.dart';
import 'package:goofu/ui/theme/tokens.dart';

import 'helpers.dart';

void main() {
  testWidgets('add a task with the yellow button', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Add a to-do'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Call the plumber');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    final d = c.read(appProvider);
    expect(d.todo.first.title, 'Call the plumber');
    expect(d.todo.first.cat, 'Work');
    expect(find.text('Call the plumber'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a typed date sends the task to Upcoming', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Add a to-do'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'buy milk tomorrow');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    final d = c.read(appProvider);
    expect(
      d.upcoming.any((t) => t.title == 'Buy milk' && t.cat == 'Home'),
      isTrue,
    );
    expect(d.badge, 1);
  });

  testWidgets('tap the ring to complete a task', (tester) async {
    final store = seenStore();
    writeTodo(store, [
      task('a', 'Water the plants'),
      task('b', 'Send the invoice'),
    ]);
    final c = await pumpApp(tester, store: store);

    final title = find.text('Water the plants');
    await tester.tapAt(tester.getRect(title).centerLeft - const Offset(25, 0));
    await tester.pump();
    expect(c.read(appProvider).todo.first.st, St.done);

    await settle(tester);
    final d = c.read(appProvider);
    expect(d.todo.map((t) => t.id), ['b']);
    expect(d.done.single.title, 'Water the plants');
  });

  testWidgets('undo brings a completed task back', (tester) async {
    final store = seenStore();
    writeTodo(store, [
      task('a', 'Water the plants'),
      task('b', 'Send the invoice'),
    ]);
    final c = await pumpApp(tester, store: store);

    await tester.tapAt(
      tester.getRect(find.text('Water the plants')).centerLeft -
          const Offset(25, 0),
    );
    await settle(tester, 1600);
    expect(c.read(appProvider).done, isNotEmpty);

    await tester.tap(find.bySemanticsLabel('Undo'));
    await settle(tester);
    final d = c.read(appProvider);
    expect(d.done, isEmpty);
    expect(d.todo.first.id, 'a');
    expect(d.todo.first.st, St.todo);
  });

  testWidgets('swipe left moves a task to the next state, right resets it', (
    tester,
  ) async {
    final store = seenStore();
    writeTodo(store, [
      task('a', 'Write the report'),
      task('b', 'Pay rent', cat: 'Home'),
    ]);
    final c = await pumpApp(tester, store: store);

    await tester.drag(find.text('Write the report'), const Offset(-130, 0));
    await settle(tester, 600);
    expect(c.read(appProvider).todo.first.st, St.started);

    await tester.drag(find.text('Write the report'), const Offset(-130, 0));
    await settle(tester, 600);
    expect(c.read(appProvider).todo.first.st, St.inProgress);

    await tester.drag(find.text('Write the report'), const Offset(110, 0));
    await settle(tester, 600);
    expect(c.read(appProvider).todo.first.st, St.todo);
  });

  testWidgets('a short swipe snaps back without changing state', (
    tester,
  ) async {
    final store = seenStore();
    writeTodo(store, [task('a', 'Write the report')]);
    final c = await pumpApp(tester, store: store);
    final g = await tester.startGesture(
      tester.getCenter(find.text('Write the report')),
    );
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-6, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await settle(tester, 600);
    expect(c.read(appProvider).todo.first.st, St.todo);
  });

  testWidgets('long press and drag reorders tasks', (tester) async {
    final store = seenStore();
    writeTodo(store, [
      task('a', 'First task'),
      task('b', 'Second task'),
      task('c', 'Third task'),
    ]);
    final c = await pumpApp(tester, store: store);

    final g = await tester.startGesture(
      tester.getCenter(find.text('First task')),
    );
    await tester.pump(const Duration(milliseconds: 500));
    for (var i = 0; i < 14; i++) {
      await g.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(tester, 800);

    final ids = c.read(appProvider).todo.map((t) => t.id).toList();
    expect(ids.indexOf('a'), greaterThan(0));
    expect(ids.toSet(), {'a', 'b', 'c'});
  });

  testWidgets('tap a task to edit its title', (tester) async {
    final store = seenStore();
    writeTodo(store, [task('a', 'Old title')]);
    final c = await pumpApp(tester, store: store);

    await tester.tap(find.text('Old title'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'New title');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester, 800);
    expect(c.read(appProvider).todo.single.title, 'New title');
  });

  testWidgets('pick a theme in Appearance', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await settle(tester, 800);
    await tester.tap(find.text('Appearance'));
    await settle(tester, 800);
    await tester.tap(find.bySemanticsLabel('Theme 4'));
    await settle(tester, 500);
    await tester.tap(find.text('Done'));
    await settle(tester, 800);

    expect(c.read(appProvider).settings.theme, 3);
    final ctx = tester.element(find.text('Wednesday'));
    expect(AppTheme.of(ctx).dark, isFalse);
    expect(AppTheme.of(ctx).bg, themes[3].tokens.bg);
  });

  testWidgets('flip to Upcoming and Completed', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Show upcoming')));
    await settle(tester, 800);
    expect(c.read(appProvider).page, ListPage.upcoming);
    expect(find.text('Upcoming'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Show completed'));
    await settle(tester, 800);
    expect(c.read(appProvider).page, ListPage.completed);
    expect(find.text('Wow, so productive!'), findsOneWidget);
  });

  testWidgets('first launch uses the black and yellow theme', (tester) async {
    final c = await pumpApp(tester);
    expect(c.read(appProvider).settings.theme, 5);
    final ctx = tester.element(find.text('Wednesday'));
    expect(AppTheme.of(ctx).bg, const Color(0xFF000000));
    expect(AppTheme.of(ctx).accent, const Color(0xFFFFF700));
  });

  testWidgets('a nudge time row collapses when its switch is off', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await settle(tester, 800);
    await tester.tap(find.text('Nudges'));
    await settle(tester, 800);
    expect(find.text('9:00 AM').hitTestable(), findsOneWidget);
    final before = tester
        .getSize(find.byKey(const ValueKey('settings-sheet')))
        .height;

    c
        .read(appProvider.notifier)
        .updateSettings((s) => s.copyWith(morning: false));
    await settle(tester, 600);
    expect(find.text('9:00 AM').hitTestable(), findsNothing);
    expect(find.text('9:00 PM').hitTestable(), findsOneWidget);

    c
        .read(appProvider.notifier)
        .updateSettings((s) => s.copyWith(night: false));
    await settle(tester, 600);
    expect(find.text('9:00 PM').hitTestable(), findsNothing);
    final after = tester
        .getSize(find.byKey(const ValueKey('settings-sheet')))
        .height;
    expect(before - after, closeTo(84, 1));
  });

  testWidgets('drag the mascot from the dock back to the panel edge', (
    tester,
  ) async {
    final store = seenStore();
    store.write('settings', const Settings(mascotOnDock: true).toJson());
    final c = await pumpApp(tester, store: store);
    final m = find.bySemanticsLabel('Fukdo mascot');
    expect(m, findsOneWidget);
    final g = await tester.startGesture(tester.getCenter(m));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(-6, -8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(tester, 1500);
    expect(c.read(appProvider).settings.mascotOnDock, isFalse);
    expect(c.read(appProvider).settings.mascotLeft, isNotNull);
  });
}

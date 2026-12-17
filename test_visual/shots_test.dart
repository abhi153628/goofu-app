// Renders real-looking screenshots of every theme for a visual check.
// Run: flutter test test_visual --update-goldens   (PNGs land in test_visual/shots/)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/haptics.dart';
import 'package:goofu/data/models.dart';
import 'package:goofu/data/store.dart';
import 'package:goofu/services/fx.dart';
import 'package:goofu/state/app_controller.dart';
import 'package:goofu/ui/app.dart';
import 'package:goofu/ui/home/home_screen.dart';

import '../test/helpers.dart';

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

void main() {
  setUpAll(() async {
    final pc = '${Platform.environment['LOCALAPPDATA']}/Pub/Cache/hosted/pub.dev/phosphor_flutter-2.1.0/lib/fonts';
    await _font('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'].map((w) => 'assets/fonts/Inter-$w.ttf').toList());
    await _font('Nunito', ['Bold', 'ExtraBold', 'Black'].map((w) => 'assets/fonts/Nunito-$w.ttf').toList());
    await _font('Caveat', ['assets/fonts/Caveat-Bold.ttf']);
    await _font('Roboto', ['assets/fonts/Inter-Regular.ttf']);
    await _font('packages/phosphor_flutter/PhosphorBold', ['$pc/Phosphor-Bold.ttf']);
    await _font('packages/phosphor_flutter/PhosphorFill', ['$pc/Phosphor-Fill.ttf']);
    await _font('packages/phosphor_flutter/PhosphorRegular', ['$pc/Phosphor.ttf']);
  });

  Future<ProviderContainer> pump(WidgetTester tester, MemoryStore store) async {
    Haptics.enabled = false;
    Fx.available = false;
    tester.view.physicalSize = const Size(402 * 2, 874 * 2);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 62 * 2, bottom: 34 * 2);
    addTearDown(tester.view.reset);
    final c = ProviderContainer(overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      voiceProvider.overrideWithValue(FakeVoice()),
    ]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const RepaintBoundary(child: TodoApp())));
    await settle(tester, 1500);
    return c;
  }

  MemoryStore themed(int theme) {
    final s = seenStore();
    s.write('settings', Settings(theme: theme, mascotLeft: 230).toJson());
    writeTodo(s, [
      task('a', 'Hey', cat: 'Work'),
      task('b', 'Call the plumber about the sink', cat: 'Home'),
      task('c', 'Started thing', st: 1),
      task('d', 'Halfway there', cat: 'Home', st: 2),
      Task(id: 'e', title: 'Tap the ring to finish', cat: 'Work', due: DateTime(2026, 12, 16), bell: true),
      task('f', 'Gym', cat: 'Health'),
      task('g', 'Unsorted idea', sorted: false),
    ]);
    return s;
  }

  for (var i = 0; i < 12; i++) {
    testWidgets('theme $i', (tester) async {
      await pump(tester, themed(i));
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('shots/theme_$i.png'));
    });
  }

  testWidgets('edit mode', (tester) async {
    await pump(tester, themed(5));
    await tester.tap(find.text('Hey'));
    await settle(tester, 900);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('shots/edit.png'));
  });

  testWidgets('onboarding', (tester) async {
    await pump(tester, MemoryStore());
    await settle(tester, 2500);
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('shots/onboarding.png'));
  });

  testWidgets('appearance', (tester) async {
    await pump(tester, themed(1));
    await tester.tap(find.bySemanticsLabel('Settings'));
    await settle(tester, 800);
    await tester.tap(find.text('Appearance'));
    await settle(tester, 900);
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('shots/appearance.png'));
  });
}

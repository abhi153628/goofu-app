import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/haptics.dart';
import 'package:goofu/data/models.dart';
import 'package:goofu/data/store.dart';
import 'package:goofu/services/speech.dart';
import 'package:goofu/state/app_controller.dart';
import 'package:goofu/ui/app.dart';
import 'package:goofu/ui/home/home_screen.dart';

final fixedNow = DateTime(2026, 12, 16, 10);

/// A store that already went through the welcome, tip and nudge.
MemoryStore seenStore() {
  final s = MemoryStore();
  s.write(
    'flags',
    const Flags(seenWelcome: true, seenTip: true, seenNudge: true).toJson(),
  );
  return s;
}

Task task(
  String id,
  String title, {
  String cat = 'Work',
  int st = 0,
  bool sorted = true,
}) => Task(id: id, title: title, cat: cat, st: st, sorted: sorted);

void writeTodo(MemoryStore s, List<Task> todo) {
  s.write('todo', [for (final t in todo) t.toJson()]);
  s.write('upcoming', const []);
  s.write('done', const []);
}

/// Voice input stand-in: unavailable, or "hears" [said] when given.
class FakeVoice extends Voice {
  FakeVoice([this.said]);
  final String? said;

  @override
  Future<VoiceStart> start(String localeId) async =>
      said == null ? VoiceStart.unavailable : VoiceStart.listening;

  @override
  Future<String> stop() async => said ?? '';
}

/// Pumps the whole app on an iPhone 16 Pro sized screen (402 × 874).
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  MemoryStore? store,
  String? said,
}) async {
  Haptics.enabled = false;
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(store ?? seenStore()),
      clockProvider.overrideWithValue(() => fixedNow),
      voiceProvider.overrideWithValue(FakeVoice(said)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const TodoApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Lets every pending timer and animation finish.
Future<void> settle(WidgetTester tester, [int ms = 3000]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

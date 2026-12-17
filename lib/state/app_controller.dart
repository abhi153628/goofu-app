import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dates.dart';
import '../core/task_parser.dart';
import '../data/models.dart';
import '../data/store.dart';

enum ListPage { todo, upcoming, completed }

/// Where a collapsing card goes when its animation ends.
enum LeaveTo { done, todo, upcoming, delete }

@immutable
class AppData {
  const AppData({
    this.todo = const [],
    this.upcoming = const [],
    this.done = const [],
    this.history = const {},
    this.settings = const Settings(),
    this.flags = const Flags(),
    this.badge = 0,
    this.page = ListPage.todo,
    this.filter = 'All',
    this.processing = const {},
    this.revealing = const {},
    this.leaving = const {},
    this.deleting = const {},
    this.undoToken = 0,
    this.canUndo = false,
  });

  final List<Task> todo;
  final List<Task> upcoming;

  /// Completed today. Older ones are archived into [history].
  final List<Task> done;

  /// Day key → number of to-dos completed that day (archived days only).
  final Map<String, int> history;
  final Settings settings;
  final Flags flags;

  /// New items in Upcoming since it was last opened.
  final int badge;

  // Not saved:
  final ListPage page;
  final String filter;
  final Set<String> processing;
  final Set<String> revealing;
  final Map<String, LeaveTo> leaving;
  final Set<String> deleting;
  final int undoToken;
  final bool canUndo;

  AppData copyWith({
    List<Task>? todo,
    List<Task>? upcoming,
    List<Task>? done,
    Map<String, int>? history,
    Settings? settings,
    Flags? flags,
    int? badge,
    ListPage? page,
    String? filter,
    Set<String>? processing,
    Set<String>? revealing,
    Map<String, LeaveTo>? leaving,
    Set<String>? deleting,
    int? undoToken,
    bool? canUndo,
  }) {
    return AppData(
      todo: todo ?? this.todo,
      upcoming: upcoming ?? this.upcoming,
      done: done ?? this.done,
      history: history ?? this.history,
      settings: settings ?? this.settings,
      flags: flags ?? this.flags,
      badge: badge ?? this.badge,
      page: page ?? this.page,
      filter: filter ?? this.filter,
      processing: processing ?? this.processing,
      revealing: revealing ?? this.revealing,
      leaving: leaving ?? this.leaving,
      deleting: deleting ?? this.deleting,
      undoToken: undoToken ?? this.undoToken,
      canUndo: canUndo ?? this.canUndo,
    );
  }

  /// Categories of open, sorted to-dos (drives the filter chips).
  List<String> get activeCats {
    final set = <String>{
      for (final t in todo)
        if (t.sorted && !t.isDone && !processing.contains(t.id)) t.cat,
    };
    return [
      ...categories.where(set.contains),
      ...set.where((c) => !categories.contains(c)),
    ];
  }

  bool get showChips => page == ListPage.todo && activeCats.length >= 2;

  int get totalDone => history.values.fold(0, (a, b) => a + b) + done.length;

  int streak(DateTime now) {
    bool hit(DateTime d) =>
        (history[dayKey(d)] ?? 0) > 0 ||
        (dayDiff(d, now) == 0 && done.isNotEmpty);
    var d = dayOf(now);
    if (!hit(d)) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (hit(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  Task? find(String id) {
    for (final l in [todo, upcoming, done]) {
      for (final t in l) {
        if (t.id == id) return t;
      }
    }
    return null;
  }
}

/// The result of adding a typed task, for the toast.
class AddResult {
  const AddResult(this.task, this.toUpcoming);
  final Task task;
  final bool toUpcoming;
}

typedef Clock = DateTime Function();

final storeProvider = Provider<AppStore>((ref) => MemoryStore());
final clockProvider = Provider<Clock>((ref) => DateTime.now);

final appProvider = NotifierProvider<AppController, AppData>(AppController.new);

class AppController extends Notifier<AppData> {
  late AppStore _store;
  late Clock _now;
  final _timers = <Timer>{};
  _Snapshot? _undo;
  var _seq = 0;

  @override
  AppData build() {
    _store = ref.watch(storeProvider);
    _now = ref.watch(clockProvider);
    ref.onDispose(() {
      for (final t in _timers) {
        t.cancel();
      }
    });
    return _rolled(_load(), _now());
  }

  // ---------------------------------------------------------------- storage

  AppData _load() {
    List<Task> tasks(String k) => [
      for (final j in (_store.read(k) as List? ?? const []))
        if (j is Map) Task.fromJson(j.cast<String, Object?>()),
    ];
    final s = _store.read('settings');
    final f = _store.read('flags');
    final h = _store.read('history');
    final hasData = _store.read('todo') != null;
    final seed = hasData ? null : _seed();
    return AppData(
      todo: seed?.todo ?? tasks('todo'),
      upcoming: seed?.upcoming ?? tasks('upcoming'),
      done: seed?.done ?? tasks('done'),
      history: h is Map
          ? h.map((k, v) => MapEntry(k as String, (v as num).toInt()))
          : const {},
      settings: s is Map
          ? Settings.fromJson(s.cast<String, Object?>())
          : const Settings(),
      flags: f is Map
          ? Flags.fromJson(f.cast<String, Object?>())
          : const Flags(),
      badge: (_store.read('badge') as num?)?.toInt() ?? 0,
    );
  }

  AppData _seed() {
    final today = dayOf(_now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final seeded = AppData(
      todo: [
        Task(
          id: _id(),
          title: 'Tap the ring to finish me',
          cat: 'Home',
          due: today,
          bell: true,
        ),
        Task(id: _id(), title: 'Swipe me left to start me', cat: 'Work'),
        Task(id: _id(), title: 'Hold me, then drag to move me', cat: 'Work'),
        Task(id: _id(), title: 'Tap me to edit or delete', cat: 'Hobbies'),
      ],
      upcoming: [
        Task(
          id: _id(),
          title: 'Tap the record button and say “call mom tomorrow”',
          cat: 'Family',
          due: tomorrow,
          bell: true,
        ),
      ],
    );
    _store.write('todo', [for (final t in seeded.todo) t.toJson()]);
    _store.write('upcoming', [for (final t in seeded.upcoming) t.toJson()]);
    _store.write('done', const []);
    return seeded;
  }

  void _persist(AppData d, {bool all = false, AppData? before}) {
    bool changed(Object? a, Object? b) =>
        all || before == null || !identical(a, b);
    if (changed(d.todo, before?.todo)) {
      _store.write('todo', [for (final t in d.todo) t.toJson()]);
    }
    if (changed(d.upcoming, before?.upcoming)) {
      _store.write('upcoming', [for (final t in d.upcoming) t.toJson()]);
    }
    if (changed(d.done, before?.done)) {
      _store.write('done', [for (final t in d.done) t.toJson()]);
    }
    if (changed(d.history, before?.history)) _store.write('history', d.history);
    if (changed(d.settings, before?.settings)) {
      _store.write('settings', d.settings.toJson());
    }
    if (changed(d.flags, before?.flags)) {
      _store.write('flags', d.flags.toJson());
    }
    if (all || before?.badge != d.badge) _store.write('badge', d.badge);
  }

  void _set(AppData next) {
    final before = state;
    state = next;
    _persist(next, before: before);
  }

  String _id() =>
      '${_now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}';

  void _later(Duration d, void Function() f) {
    late final Timer t;
    t = Timer(d, () {
      _timers.remove(t);
      f();
    });
    _timers.add(t);
  }

  // ---------------------------------------------------------------- day change

  AppData _rolled(AppData d, DateTime now) {
    final today = dayOf(now);
    final history = Map<String, int>.of(d.history);
    final done = <Task>[];
    for (final t in d.done) {
      final at = t.completedAt ?? now;
      if (dayDiff(at, today) > 0) {
        history.update(dayKey(at), (v) => v + 1, ifAbsent: () => 1);
      } else {
        done.add(t);
      }
    }
    final todo = <Task>[];
    for (final t in d.todo) {
      if (t.isDone) {
        // Left over from an interrupted completion.
        final c = t.copyWith(completedAt: t.completedAt ?? now);
        if (dayDiff(c.completedAt!, today) > 0) {
          history.update(
            dayKey(c.completedAt!),
            (v) => v + 1,
            ifAbsent: () => 1,
          );
        } else {
          done.insert(0, c);
        }
      } else {
        todo.add(t);
      }
    }
    final upcoming = <Task>[];
    final arrived = <Task>[];
    for (final t in d.upcoming) {
      if (t.due == null || dayDiff(today, t.due!) <= 0) {
        arrived.add(t.copyWith(sorted: true));
      } else {
        upcoming.add(t);
      }
    }
    final next = d.copyWith(
      todo: [...arrived, ...todo],
      upcoming: upcoming,
      done: done,
      history: history,
    );
    _persist(next, all: true);
    return next;
  }

  /// Call when the app comes back to the foreground.
  void rollover() => state = _rolled(state, _now());

  // ---------------------------------------------------------------- undo

  void _snap() {
    _undo = _Snapshot(state.todo, state.upcoming, state.done, state.badge);
  }

  AppData _withUndo(AppData d) =>
      d.copyWith(canUndo: true, undoToken: d.undoToken + 1);

  void undo() {
    final u = _undo;
    if (u == null) return;
    _undo = null;
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _set(
      state.copyWith(
        todo: u.todo,
        upcoming: u.upcoming,
        done: u.done,
        badge: u.badge,
        canUndo: false,
        processing: const {},
        revealing: const {},
        leaving: const {},
        deleting: const {},
      ),
    );
  }

  void clearUndo() {
    _undo = null;
    if (state.canUndo) state = state.copyWith(canUndo: false);
  }

  // ---------------------------------------------------------------- navigation

  void setPage(ListPage p) {
    if (p == state.page) return;
    _set(
      state.copyWith(
        page: p,
        badge: p == ListPage.upcoming ? 0 : state.badge,
        filter: 'All',
      ),
    );
  }

  void setFilter(String c) => state = state.copyWith(filter: c);

  // ---------------------------------------------------------------- add

  /// Adds a typed task. Date words ("tomorrow", "friday") send it to Upcoming.
  AddResult? addTyped(String text) {
    final raw = text.trim();
    if (raw.isEmpty) return null;
    final now = _now();
    final p = parseTyped(raw, now);
    _snap();
    final today = dayOf(now);
    final future = p.due != null && dayDiff(today, p.due!) > 0;
    final top = state.settings.addNew == AddPosition.top;
    final t = Task(
      id: _id(),
      title: p.title,
      cat: p.cat,
      due: p.due,
      minutes: p.minutes,
      bell: p.due != null,
      sorted: top || future,
    );
    if (future) {
      _set(
        _withUndo(
          state.copyWith(
            upcoming: _sortedUpcoming([...state.upcoming, t]),
            badge: state.badge + 1,
            filter: 'All',
          ),
        ),
      );
    } else {
      _set(
        _withUndo(
          state.copyWith(
            todo: top ? [t, ...state.todo] : [...state.todo, t],
            filter: 'All',
          ),
        ),
      );
    }
    return AddResult(t, future);
  }

  List<Task> _sortedUpcoming(List<Task> l) {
    final out = [...l];
    // Stable sort by due day, then time of day (untimed first).
    final idx = {for (var i = 0; i < out.length; i++) out[i].id: i};
    out.sort((a, b) {
      var c = (a.due ?? DateTime(9999)).compareTo(b.due ?? DateTime(9999));
      if (c == 0) c = (a.minutes ?? -1).compareTo(b.minutes ?? -1);
      return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
    });
    return out;
  }

  /// Adds voice tasks. They appear grey ("processing"), then settle:
  /// undated ones join the list, dated ones slide to show their date and
  /// move to Upcoming. Returns the number of tasks created.
  int addVoice(
    List<ParsedTask> items, {
    void Function()? onSettled,
    void Function()? onMovedToUpcoming,
  }) {
    if (items.isEmpty) return 0;
    _snap();
    final now = _now();
    final today = dayOf(now);
    final created = [
      for (final p in items)
        Task(
          id: _id(),
          title: p.title,
          cat: p.cat,
          due: p.due,
          minutes: p.minutes,
          bell: p.due != null,
          sorted: false,
        ),
    ];
    _set(
      _withUndo(
        state.copyWith(
          page: ListPage.todo,
          filter: 'All',
          todo: [...state.todo, ...created],
          processing: {...state.processing, ...created.map((t) => t.id)},
        ),
      ),
    );
    _later(const Duration(milliseconds: 700), () {
      final top = state.settings.addNew == AddPosition.top;
      var todo = [...state.todo];
      final revealing = {...state.revealing};
      final processing = {...state.processing};
      for (final c in created) {
        processing.remove(c.id);
        final i = todo.indexWhere((t) => t.id == c.id);
        if (i < 0) continue;
        if (c.due != null && dayDiff(today, c.due!) > 0) {
          revealing.add(c.id);
        } else {
          final t = todo.removeAt(i).copyWith(sorted: true);
          if (top) {
            todo.insert(0, t);
          } else {
            todo.insert(todo.where((x) => x.sorted).length, t);
          }
        }
      }
      _set(
        state.copyWith(
          todo: todo,
          processing: processing,
          revealing: revealing,
        ),
      );
      onSettled?.call();
      final dated = created.where((c) => revealing.contains(c.id)).toList();
      if (dated.isEmpty) return;
      _later(const Duration(milliseconds: 2200), () {
        final leaving = {...state.leaving};
        for (final c in dated) {
          if (state.todo.any((t) => t.id == c.id)) {
            leaving[c.id] = LeaveTo.upcoming;
          }
        }
        state = state.copyWith(leaving: leaving);
        onMovedToUpcoming?.call();
      });
    });
    return created.length;
  }

  // ---------------------------------------------------------------- states

  /// Ring tap on an open task: mark done, then collapse into Completed.
  void complete(String id) {
    final i = state.todo.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _snap();
    final todo = [...state.todo]
      ..[i] = state.todo[i].copyWith(st: St.done, completedAt: _now());
    _set(_withUndo(state.copyWith(todo: todo)));
    _later(const Duration(milliseconds: 1100), () {
      final t = state.todo.where((x) => x.id == id).firstOrNull;
      if (t == null || !t.isDone) return;
      state = state.copyWith(leaving: {...state.leaving, id: LeaveTo.done});
    });
  }

  /// Sets a state directly (edit bar, swipe). Done goes through [complete].
  void setTaskState(String id, int st) {
    if (st == St.done) return complete(id);
    final i = state.todo.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _snap();
    final todo = [...state.todo]
      ..[i] = state.todo[i].copyWith(st: st, clearCompleted: true);
    _set(_withUndo(state.copyWith(todo: todo)));
  }

  /// Swipe left: next state. Swipe right: back to "to do".
  void swipe(String id, {required bool forward}) {
    final t = state.todo.where((x) => x.id == id).firstOrNull;
    if (t == null) return;
    setTaskState(id, forward ? math.min(St.done, t.st + 1) : St.todo);
  }

  /// Ring tap on a completed task (Completed page): back to the list.
  void uncomplete(String id) {
    if (!state.done.any((t) => t.id == id)) return;
    _snap();
    state = _withUndo(
      state.copyWith(leaving: {...state.leaving, id: LeaveTo.todo}),
    );
  }

  /// Ring tap on a done task still in the list.
  void reopen(String id) => setTaskState(id, St.todo);

  /// Called by a card when its collapse animation has finished.
  void finishLeave(String id) {
    final to = state.leaving[id];
    if (to == null) return;
    final leaving = Map.of(state.leaving)..remove(id);
    final deleting = {...state.deleting}..remove(id);
    final revealing = {...state.revealing}..remove(id);
    var todo = [...state.todo],
        upcoming = [...state.upcoming],
        done = [...state.done];
    var badge = state.badge;
    Task? take(List<Task> l) {
      final i = l.indexWhere((t) => t.id == id);
      return i < 0 ? null : l.removeAt(i);
    }

    final t = take(todo) ?? take(done) ?? take(upcoming);
    if (t != null) {
      switch (to) {
        case LeaveTo.done:
          done.insert(
            0,
            t.copyWith(
              st: St.done,
              completedAt: t.completedAt ?? _now(),
              sorted: true,
            ),
          );
        case LeaveTo.todo:
          todo.insert(
            0,
            t.copyWith(st: St.todo, sorted: true, clearCompleted: true),
          );
        case LeaveTo.upcoming:
          upcoming = _sortedUpcoming([...upcoming, t.copyWith(sorted: true)]);
          badge++;
        case LeaveTo.delete:
          break;
      }
    }
    _set(
      state.copyWith(
        todo: todo,
        upcoming: upcoming,
        done: done,
        badge: badge,
        leaving: leaving,
        deleting: deleting,
        revealing: revealing,
      ),
    );
  }

  // ---------------------------------------------------------------- edit

  void editTask(String id, {String? title, String? cat}) {
    Task upd(Task t) => t.copyWith(
      title: (title == null || title.trim().isEmpty) ? null : title.trim(),
      cat: (cat == null || cat == 'Unsorted') ? null : cat,
    );
    final t = state.find(id);
    if (t == null) return;
    final nt = upd(t);
    if (nt.title == t.title && nt.cat == t.cat) return;
    _set(
      state.copyWith(
        todo: [for (final x in state.todo) x.id == id ? upd(x) : x],
        upcoming: [for (final x in state.upcoming) x.id == id ? upd(x) : x],
        done: [for (final x in state.done) x.id == id ? upd(x) : x],
      ),
    );
  }

  /// Turns the card red for a moment, then collapses it away.
  void delete(String id) {
    if (state.find(id) == null) return;
    _snap();
    state = _withUndo(state.copyWith(deleting: {...state.deleting, id}));
    _later(const Duration(milliseconds: 550), () {
      state = state.copyWith(leaving: {...state.leaving, id: LeaveTo.delete});
    });
  }

  // ---------------------------------------------------------------- reorder

  /// Reorders the visible To-Do rows. [rows] is the visible order: task ids
  /// and the divider id [divider] between sorted and unsorted tasks.
  void reorderTodo(List<String> rows, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    final order = [...rows];
    final moved = order.removeAt(oldIndex);
    order.insert(newIndex, moved);
    final line = order.indexOf(divider);
    final byId = {for (final t in state.todo) t.id: t};
    final visible = <Task>[];
    for (var i = 0; i < order.length; i++) {
      final t = byId[order[i]];
      if (t != null) visible.add(t.copyWith(sorted: line < 0 || i < line));
    }
    final hidden = state.todo.where((t) => !order.contains(t.id));
    _snap();
    _set(_withUndo(state.copyWith(todo: [...visible, ...hidden])));
  }

  void reorderDone(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    final done = [...state.done];
    done.insert(newIndex, done.removeAt(oldIndex));
    _set(state.copyWith(done: done));
  }

  static const divider = '__divider__';

  // ---------------------------------------------------------------- settings

  void updateSettings(Settings Function(Settings s) f) =>
      _set(state.copyWith(settings: f(state.settings)));

  void updateFlags(Flags Function(Flags f) f) =>
      _set(state.copyWith(flags: f(state.flags)));

  /// Erases every task, setting and flag on this device.
  Future<void> eraseAll() async {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _undo = null;
    await _store.clear();
    state = _rolled(_load(), _now());
  }
}

class _Snapshot {
  const _Snapshot(this.todo, this.upcoming, this.done, this.badge);
  final List<Task> todo, upcoming, done;
  final int badge;
}

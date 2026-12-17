import 'package:flutter/foundation.dart';

/// Task states: to do → started → in progress → done.
abstract final class St {
  static const todo = 0, started = 1, inProgress = 2, done = 3;
  static const names = ['To do', 'Started', 'In progress', 'Completed'];
}

const categories = [
  'Work',
  'Hobbies',
  'Family',
  'Home',
  'Health',
  'Learning',
  'Travel',
  'Spiritual',
  'Self-care',
];

/// Order shown in the edit bar's category wheel.
const categoryPicker = [
  'Unsorted',
  'Work',
  'Home',
  'Health',
  'Hobbies',
  'Learning',
  'Travel',
  'Spiritual',
  'Family',
  'Self-care',
];

@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.cat,
    this.due,
    this.bell = false,
    this.st = St.todo,
    this.sorted = true,
    this.completedAt,
  });

  final String id;
  final String title;
  final String cat;

  /// Calendar day the task is due (time is always midnight), or null.
  final DateTime? due;
  final bool bell;
  final int st;

  /// Above the line (true) or in the "unsorted" area below it (false).
  final bool sorted;
  final DateTime? completedAt;

  bool get isDone => st == St.done;

  Task copyWith({
    String? title,
    String? cat,
    DateTime? due,
    bool clearDue = false,
    bool? bell,
    int? st,
    bool? sorted,
    DateTime? completedAt,
    bool clearCompleted = false,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      cat: cat ?? this.cat,
      due: clearDue ? null : (due ?? this.due),
      bell: bell ?? this.bell,
      st: st ?? this.st,
      sorted: sorted ?? this.sorted,
      completedAt: clearCompleted ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'cat': cat,
    'due': due?.toIso8601String(),
    'bell': bell,
    'st': st,
    'sorted': sorted,
    'completedAt': completedAt?.toIso8601String(),
  };

  static Task fromJson(Map<String, Object?> j) => Task(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    cat: j['cat'] as String? ?? 'Work',
    due: j['due'] == null ? null : DateTime.tryParse(j['due'] as String),
    bell: j['bell'] as bool? ?? false,
    st: (j['st'] as num?)?.toInt().clamp(0, 3) ?? 0,
    sorted: j['sorted'] as bool? ?? true,
    completedAt: j['completedAt'] == null
        ? null
        : DateTime.tryParse(j['completedAt'] as String),
  );
}

enum AddPosition { top, bottom }

@immutable
class Settings {
  const Settings({
    this.addNew = AddPosition.top,
    this.pop = true,
    this.morning = true,
    this.night = true,
    this.morningMinutes = 9 * 60,
    this.nightMinutes = 21 * 60,
    this.speechLocale = 'en_US',
    this.theme = 5,
    this.mascotOnDock = false,
    this.mascotLeft,
  });

  final AddPosition addNew;
  final bool pop;
  final bool morning;
  final bool night;
  final int morningMinutes;
  final int nightMinutes;

  /// Locale used for voice recognition.
  final String speechLocale;
  final int theme;

  /// Where the mascot sits: on top of the dock, or on the panel's top edge at [mascotLeft].
  final bool mascotOnDock;
  final double? mascotLeft;

  Settings copyWith({
    AddPosition? addNew,
    bool? pop,
    bool? morning,
    bool? night,
    int? morningMinutes,
    int? nightMinutes,
    String? speechLocale,
    int? theme,
    bool? mascotOnDock,
    double? mascotLeft,
  }) {
    return Settings(
      addNew: addNew ?? this.addNew,
      pop: pop ?? this.pop,
      morning: morning ?? this.morning,
      night: night ?? this.night,
      morningMinutes: morningMinutes ?? this.morningMinutes,
      nightMinutes: nightMinutes ?? this.nightMinutes,
      speechLocale: speechLocale ?? this.speechLocale,
      theme: theme ?? this.theme,
      mascotOnDock: mascotOnDock ?? this.mascotOnDock,
      mascotLeft: mascotLeft ?? this.mascotLeft,
    );
  }

  Map<String, Object?> toJson() => {
    'addNew': addNew.name,
    'pop': pop,
    'morning': morning,
    'night': night,
    'morningMinutes': morningMinutes,
    'nightMinutes': nightMinutes,
    'speechLocale': speechLocale,
    'theme': theme,
    'mascotOnDock': mascotOnDock,
    'mascotLeft': mascotLeft,
  };

  static Settings fromJson(Map<String, Object?> j) => Settings(
    addNew: j['addNew'] == 'bottom' ? AddPosition.bottom : AddPosition.top,
    pop: j['pop'] as bool? ?? true,
    morning: j['morning'] as bool? ?? true,
    night: j['night'] as bool? ?? true,
    morningMinutes: (j['morningMinutes'] as num?)?.toInt() ?? 9 * 60,
    nightMinutes: (j['nightMinutes'] as num?)?.toInt() ?? 21 * 60,
    speechLocale: j['speechLocale'] as String? ?? 'en_US',
    theme: (j['theme'] as num?)?.toInt() ?? 5,
    mascotOnDock: j['mascotOnDock'] as bool? ?? false,
    mascotLeft: (j['mascotLeft'] as num?)?.toDouble(),
  );
}

/// One-time flags.
@immutable
class Flags {
  const Flags({
    this.seenWelcome = false,
    this.seenTip = false,
    this.seenNudge = false,
  });
  final bool seenWelcome, seenTip, seenNudge;

  Flags copyWith({bool? seenWelcome, bool? seenTip, bool? seenNudge}) => Flags(
    seenWelcome: seenWelcome ?? this.seenWelcome,
    seenTip: seenTip ?? this.seenTip,
    seenNudge: seenNudge ?? this.seenNudge,
  );

  Map<String, Object?> toJson() => {
    'seenWelcome': seenWelcome,
    'seenTip': seenTip,
    'seenNudge': seenNudge,
  };

  static Flags fromJson(Map<String, Object?> j) => Flags(
    seenWelcome: j['seenWelcome'] as bool? ?? false,
    seenTip: j['seenTip'] as bool? ?? false,
    seenNudge: j['seenNudge'] as bool? ?? false,
  );
}

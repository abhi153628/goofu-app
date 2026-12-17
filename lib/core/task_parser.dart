import 'dates.dart';

/// One to-do understood from speech or typing.
class ParsedTask {
  const ParsedTask(
    this.title,
    this.cat,
    this.due, {
    this.minutes,
    this.choices,
  });

  final String title;
  final String cat;

  /// Calendar day, or null for "no date".
  final DateTime? due;

  /// Time of day in minutes after midnight, or null.
  final int? minutes;

  /// Set when a bare weekday ("Wednesday") could mean this week or next:
  /// the app asks which one before adding.
  final (DateTime, DateTime)? choices;

  bool get needsAnswer => choices != null;

  ParsedTask resolve(DateTime day) =>
      ParsedTask(title, cat, day, minutes: minutes);

  @override
  String toString() =>
      'ParsedTask($title, $cat, $due, $minutes${choices == null ? '' : ', ask'})';
}

// ------------------------------------------------------------------ categories

final _cats = <String, RegExp>{
  'Social': RegExp(
    r'\b(party|parties|celebrate|celebration|wedding|birthday|picnic|dinner|lunch with|drinks|friends?|hang ?out|meet(?:ing)? up|date night|reunion|concert|festival|new year)\b',
  ),
  'Spiritual': RegExp(
    r'\b(pray|prayer|meditate|meditation|church|temple|mosque|mass|gratitude|bible|quran)\b',
  ),
  'Family': RegExp(
    r'\b(wife|husband|mom|mum|mother|dad|father|family|kids?|son|daughter|sister|brother|grandma|grandpa|parents|girlfriend|boyfriend)\b',
  ),
  'Health': RegExp(
    r'\b(gym|workout|work out|exercise|run|running|jog|yoga|doctor|dentist|medicine|pills|vitamins|therapy|checkup|walk|swim|sleep early)\b',
  ),
  'Work': RegExp(
    r'\b(work|meeting|email|mail|resume|client|report|call|project|office|deadline|invoice|boss|slides|presentation|interview|submit)\b',
  ),
  'Home': RegExp(
    r'\b(clean|laundry|dishes|groceries|grocery|buy|rent|bills?|fix|vacuum|trash|shopping|milk|cook|repair|pay)\b',
  ),
  'Travel': RegExp(
    r'\b(flight|trip|travel|hotel|pack|passport|visa|ticket|airport|train|journey)\b',
  ),
  'Hobbies': RegExp(
    r'\b(guitar|book|game|paint|draw|music|movie|journal|hike|garden|bake|photo)\b',
  ),
  'Learning': RegExp(
    r'\b(learn|study|course|class|homework|exam|practice|lesson|research|read)\b',
  ),
  'Self-care': RegExp(
    r'\b(relax|bath|nap|skincare|haircut|massage|rest|spa)\b',
  ),
};

/// Category guess by keywords, or null when nothing matches.
String? guessCategory(String s) {
  final l = s.toLowerCase();
  for (final e in _cats.entries) {
    if (e.value.hasMatch(l)) return e.key;
  }
  return null;
}

// ------------------------------------------------------------------ dates

const _weekdays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];
const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};
const _small = {
  'a': 1,
  'an': 1,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'ten': 10,
};

const _month =
    r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)';
const _pre = r'(?:(?:on|in|by|for|at)\s+)?';

class _Anchor {
  _Anchor(this.start, this.end, this.due, {this.choices, this.pm = false});
  final int start, end;
  final DateTime due;
  final (DateTime, DateTime)? choices;

  /// Evening words ("tonight", "tomorrow evening") make bare hours PM.
  final bool pm;
}

DateTime _d(DateTime t, int add) => DateTime(t.year, t.month, t.day + add);

/// Every date phrase in [s] (non-overlapping, in order).
List<_Anchor> _anchors(String s, DateTime now) {
  final today = dayOf(now);
  final found = <_Anchor>[];
  void add(RegExp re, _Anchor? Function(RegExpMatch m) f) {
    for (final m in re.allMatches(s)) {
      final a = f(m);
      if (a != null) found.add(a);
    }
  }

  RegExp r(String p) => RegExp(p, caseSensitive: false);
  bool evening(String? w) =>
      w != null && RegExp('evening|night', caseSensitive: false).hasMatch(w);

  add(
    r(
      '\\b$_pre(?:the\\s+|a\\s+)?day\\s+after\\s+tomorrow(?:\\s+(morning|afternoon|evening|night))?\\b',
    ),
    (m) => _Anchor(m.start, m.end, _d(today, 2), pm: evening(m[1])),
  );
  add(
    r(
      '\\b$_pre(?:tomorrow|tmrw|tmr)(?:\\s+(morning|afternoon|evening|night))?\\b',
    ),
    (m) => _Anchor(m.start, m.end, _d(today, 1), pm: evening(m[1])),
  );
  add(
    r(
      '\\b(?:for\\s+)?(today|tonight|this\\s+(?:morning|afternoon|evening))\\b',
    ),
    (m) => _Anchor(
      m.start,
      m.end,
      today,
      pm: RegExp('tonight|evening', caseSensitive: false).hasMatch(m[1]!),
    ),
  );
  add(
    r(
      '\\b(?:(?:on|for|by)\\s+)?(?:(this|coming|next)\\s+)?(monday|tuesday|wednesday|thursday|friday|saturday|sunday)s?(?:\\s+(morning|afternoon|evening|night))?\\b',
    ),
    (m) {
      final which = m[1]?.toLowerCase();
      final wd = _weekdays.indexOf(m[2]!.toLowerCase()) + 1;
      final ahead = (wd - today.weekday) % 7; // 0 = today
      final coming = _d(today, ahead);
      final sameWeek = today.weekday + ahead <= 7;
      if (which == 'this' || which == 'coming') {
        return _Anchor(m.start, m.end, coming, pm: evening(m[3]));
      }
      if (which == 'next') {
        return _Anchor(
          m.start,
          m.end,
          sameWeek ? _d(coming, 7) : coming,
          pm: evening(m[3]),
        );
      }
      // A bare weekday: ask which one.
      return _Anchor(
        m.start,
        m.end,
        coming,
        choices: (coming, _d(coming, 7)),
        pm: evening(m[3]),
      );
    },
  );
  DateTime? md(int month, int day) {
    if (day < 1 || day > 31) return null;
    var d = DateTime(today.year, month, day);
    if (d.month != month) return null; // e.g. Feb 30
    if (d.isBefore(today)) d = DateTime(today.year + 1, month, day);
    return d;
  }

  add(
    r(
      '\\b$_pre(?:the\\s+)?$_month\\.?\\s+(?:the\\s+)?(\\d{1,2})(?:st|nd|rd|th)?\\b',
    ),
    (m) {
      final d = md(
        _months[m[1]!.toLowerCase().substring(0, 3)]!,
        int.parse(m[2]!),
      );
      return d == null ? null : _Anchor(m.start, m.end, d);
    },
  );
  add(
    r(
      '\\b$_pre(?:the\\s+)?(\\d{1,2})(?:st|nd|rd|th)?\\s+(?:of\\s+)?$_month\\b',
    ),
    (m) {
      final d = md(
        _months[m[2]!.toLowerCase().substring(0, 3)]!,
        int.parse(m[1]!),
      );
      return d == null ? null : _Anchor(m.start, m.end, d);
    },
  );
  add(r('\\b(?:on|by)\\s+the\\s+(\\d{1,2})(?:st|nd|rd|th)\\b'), (m) {
    final day = int.parse(m[1]!);
    var d = md(today.month, day);
    if (d != null && d.year != today.year) {
      d = md(today.month == 12 ? 1 : today.month + 1, day);
    }
    return d == null ? null : _Anchor(m.start, m.end, d);
  });
  add(r('\\b$_pre(\\d{1,2})/(\\d{1,2})\\b'), (m) {
    final d = md(int.parse(m[2]!), int.parse(m[1]!)); // day/month
    return d == null ? null : _Anchor(m.start, m.end, d);
  });
  add(
    r(
      '\\bin\\s+(\\d+|a|an|one|two|three|four|five|six|seven|ten)\\s+(days?|weeks?)\\b',
    ),
    (m) {
      final n = int.tryParse(m[1]!) ?? _small[m[1]!.toLowerCase()] ?? 1;
      return _Anchor(
        m.start,
        m.end,
        _d(today, m[2]!.toLowerCase().startsWith('week') ? n * 7 : n),
      );
    },
  );
  add(
    r('\\b(?:by\\s+|for\\s+)?next\\s+week\\b'),
    (m) => _Anchor(m.start, m.end, _d(today, 7)),
  );
  add(r('\\b(?:on\\s+|for\\s+)?(?:this|the)\\s+weekend\\b'), (m) {
    final sat = (6 - today.weekday) % 7;
    return _Anchor(m.start, m.end, _d(today, sat));
  });

  // Keep the longest match where they overlap.
  found.sort(
    (a, b) => a.start != b.start
        ? a.start.compareTo(b.start)
        : (b.end - b.start).compareTo(a.end - a.start),
  );
  final out = <_Anchor>[];
  for (final a in found) {
    if (out.isEmpty || a.start >= out.last.end) {
      out.add(a);
    } else if (a.end - a.start > out.last.end - out.last.start &&
        a.start == out.last.start) {
      out[out.length - 1] = a;
    }
  }
  return out;
}

// ------------------------------------------------------------------ times

final _timeAmPm = RegExp(
  r'\b(?:(?:at|by|around|from)\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
  caseSensitive: false,
);
final _timeAt = RegExp(
  r'\b(?:at|by|around)\s+(\d{1,2})(?::(\d{2}))?\b(?!\s*(?:st|nd|rd|th|/|%|minutes?|hours?|people|times?))',
  caseSensitive: false,
);
final _timeWord = RegExp(
  r'\b(?:at\s+)?(noon|midday|midnight)\b',
  caseSensitive: false,
);
final _partOfDay = RegExp(
  r'\b(?:in\s+the\s+)?(morning|afternoon|evening|night)\b',
  caseSensitive: false,
);

/// Finds a time of day; returns minutes and the matched span.
(int, int, int)? _time(String s, {required bool pm}) {
  final a = _timeAmPm.firstMatch(s);
  if (a != null) {
    var h = int.parse(a[1]!) % 12;
    final min = int.tryParse(a[2] ?? '') ?? 0;
    if (a[3]!.toLowerCase() == 'pm') h += 12;
    if (h < 24 && min < 60) return (h * 60 + min, a.start, a.end);
  }
  final w = _timeWord.firstMatch(s);
  if (w != null) {
    return (w[1]!.toLowerCase() == 'midnight' ? 0 : 12 * 60, w.start, w.end);
  }
  final b = _timeAt.firstMatch(s);
  if (b != null) {
    var h = int.parse(b[1]!);
    final min = int.tryParse(b[2] ?? '') ?? 0;
    if (h > 23 || min > 59) return null;
    final part = _partOfDay.firstMatch(s)?[1]?.toLowerCase();
    if (h < 12) {
      // "at 4" → 4 PM, "at 9" → 9 AM, unless the evening/morning is named.
      final evening =
          pm || part == 'afternoon' || part == 'evening' || part == 'night';
      if (evening || (part != 'morning' && h >= 1 && h <= 6)) h += 12;
    }
    return (h * 60 + min, b.start, b.end);
  }
  return null;
}

// ------------------------------------------------------------------ cleaning

final _lead = RegExp(
  r"^(?:\s*(?:and then|and also|after that|and|then|also|so|okay|ok|um+|uh+|well|hey|please|plus|next|first|second|third|finally)\b[\s,]*)+",
  caseSensitive: false,
);
final _intent = RegExp(
  r"\b(?:remind me to|remind me|don'?t forget to|do not forget to|make sure (?:to|i)|let'?s|let me|"
  r"(?:i\s+|i'm\s+|i am\s+|we\s+)?(?:really\s+|also\s+|just\s+)?(?:want|wanna|need|have got|have|got|gotta|would like|'d like|should|must|will|'ll|am going|'m going|are going|going|gonna|plan|planning|have plans?)\s+(?:to\s+)?)",
  caseSensitive: false,
);
final _trail = RegExp(
  r'[\s,]*(?:\b(?:and|then|also|so|for|on|at|in|by|to|the|a|with|please|okay|ok)\b[\s,]*)*$',
  caseSensitive: false,
);
final _iPhrase = RegExp(
  r"^[\s,]*(?:i|i'm|i'll|i've|we|we'll|remind me|don'?t forget|let'?s|please)\b",
  caseSensitive: false,
);
final _boundary = RegExp(
  r'\s+and then\s+|\s+and also\s+|\s+and\s+|\s+then\s+|\s+also\s+|,\s*',
  caseSensitive: false,
);

const _noise = {
  'hello',
  'hi',
  'hey',
  'hai',
  'helo',
  'test',
  'testing',
  'okay',
  'ok',
  'yeah',
  'yes',
  'no',
  'um',
  'umm',
  'uh',
  'hmm',
  'mic',
  'check',
  'one',
  'two',
  'three',
  'so',
  'the',
  'a',
  'an',
  'and',
  'is',
  'this',
  'it',
  'that',
  'what',
  'oh',
  'hello?',
  'thanks',
  'thank',
  'you',
  'bye',
  'good',
  'morning',
  'night',
  'evening',
  'something',
  'stuff',
  'things',
  'thing',
  'nothing',
  'anything',
  'like',
  'just',
  'well',
  'are',
  'how',
  'doing',
  'there',
  'here',
  'me',
  'my',
  'i',
  'do',
  'to',
  'some',
  'work',
};

/// True when [s] has at least one real word (not a greeting or filler).
bool _meaningful(String s) {
  final words = RegExp(
    r"[a-zA-ZÀ-ɏऀ-ൿ']+",
  ).allMatches(s).map((m) => m[0]!.toLowerCase()).toList();
  final real = words.where((w) => w.length >= 2 && !_noise.contains(w)).toSet();
  if (real.isEmpty) return false;
  // "work work work" alone is not a to-do, but "work on slides" is.
  return true;
}

String _clean(String s) {
  var t = s;
  for (var i = 0; i < 3; i++) {
    t = t.replaceFirst(_lead, '');
    t = t.replaceAll(_intent, ' ');
  }
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  t = t.replaceFirst(RegExp(r'^(?:to|that|i)\s+', caseSensitive: false), '');
  t = t.replaceFirst(_trail, '').trim();
  t = t
      .replaceAll(RegExp(r'\s+([,.!?])'), r'$1')
      .replaceAll(RegExp(r'^[,.\s]+|[,.\s]+$'), '');
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}

String _normalize(String s) {
  var t = s;
  t = t.replaceAllMapped(
    RegExp(r'\b([ap])\.?\s?m\.?(?=\s|$|[,;!?])', caseSensitive: false),
    (m) => ' ${m[1]!.toLowerCase()}m',
  );
  t = t.replaceAll(RegExp(r"\s*o'?\s?clock\b", caseSensitive: false), '');
  t = t.replaceAllMapped(
    RegExp(r'\b(\d{1,2})\.(\d{2})\b'),
    (m) => '${m[1]}:${m[2]}',
  );
  t = t.replaceAll(RegExp(r'[ \t]+'), ' ');
  return t.trim();
}

// ------------------------------------------------------------------ splitting

/// Splits one sentence so each piece holds at most one date phrase.
List<String> _splitByDates(String s, DateTime now) {
  final anchors = _anchors(s, now);
  if (anchors.length < 2) return [s];
  final cuts = <int>[];
  for (var i = 1; i < anchors.length; i++) {
    final prev = anchors[i - 1], a = anchors[i];
    final before = s.substring(cuts.isEmpty ? 0 : cuts.last, a.start);
    final after = s.substring(a.end);
    final atStart = before.replaceAll(_lead, '').trim().isEmpty;
    final nextAnchorStart = i + 1 < anchors.length
        ? anchors[i + 1].start
        : s.length;
    final leading =
        atStart ||
        _iPhrase.hasMatch(after) ||
        RegExp(r'^\s*,').hasMatch(after) ||
        s.substring(a.end, nextAnchorStart).trim().isEmpty == false &&
            _startsClause(after);
    if (leading) {
      cuts.add(a.start);
    } else {
      // A trailing date ("…call mom today"): cut at the last "and"/comma
      // between the two dates, or right after the previous date.
      final gap = s.substring(prev.end, a.start);
      final b = _boundary.allMatches(gap).toList();
      cuts.add(b.isEmpty ? prev.end : prev.end + b.last.start);
    }
  }
  final out = <String>[];
  var from = 0;
  for (final c in cuts) {
    if (c > from) out.add(s.substring(from, c));
    from = c;
  }
  out.add(s.substring(from));
  return out;
}

/// True when [after] (text right after a date) reads like the start of a
/// clause: "I want…", "go to…", "call…".
bool _startsClause(String after) {
  final t = after.trimLeft().toLowerCase();
  return RegExp(
    r"^(?:i\b|i'|we\b|remind|don'?t|let'?s|please|go\b|call\b|buy\b|meet\b|visit\b|pay\b|finish\b|send\b|book\b|pick\b|clean\b|do\b|have\b|attend\b|celebrate\b|watch\b|take\b|get\b)",
  ).hasMatch(t);
}

/// Splits a whole utterance into clauses.
List<String> _clauses(String text, DateTime now) {
  final sentences = text.split(RegExp(r'(?<=[.!?;])\s+|\n+'));
  final out = <String>[];
  final split = RegExp(
    r"\s*,?\s+and then\s+|\s*,?\s+and also\s+|\s*,\s*(?:then|also)\s+|(?:,\s*|\s+and\s+)(?=(?:i|i'll|i'm|we|remind me|don'?t forget|also)\b)",
    caseSensitive: false,
  );
  for (final sentence in sentences) {
    // First one date per piece, then "…, and then …", "… and I need to …".
    for (final piece in _splitByDates(sentence, now)) {
      out.addAll(piece.split(split));
    }
  }
  return out.map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
}

// ------------------------------------------------------------------ public

ParsedTask? _piece(String raw, DateTime now, {required bool askWeekday}) {
  var s = raw;
  final anchors = _anchors(s, now);
  final a = anchors.isEmpty ? null : anchors.first;
  if (a != null) s = s.replaceRange(a.start, a.end, ' ');
  final t = _time(s, pm: a?.pm ?? false);
  if (t != null) s = s.replaceRange(t.$2, t.$3, ' ');
  // "in the evening" etc. only shaped the time; drop it from the title.
  if (t != null) s = s.replaceAll(_partOfDay, ' ');
  final title = _clean(s);
  final hasTitle = title.length > 1 && _meaningful(title);
  // A time with no date ("at 5 pm call mom") means today; callers decide,
  // so a date said just before ("Tomorrow, at 5 call mom") can still apply.
  var due = a?.due;
  // Typed "wednesday" on a Wednesday means next week (today is "today").
  if (!askWeekday && a?.choices != null && dayDiff(now, due!) == 0) {
    due = a!.choices!.$2;
  }
  if (!hasTitle) {
    if (due == null && t == null) return null;
    return ParsedTask(
      '',
      'Work',
      due,
      minutes: t?.$1,
      choices: askWeekday ? a?.choices : null,
    );
  }
  return ParsedTask(
    title,
    guessCategory(title) ?? 'Work',
    due,
    minutes: t?.$1,
    choices: askWeekday ? a?.choices : null,
  );
}

/// Spoken text → to-dos. Empty when nothing usable was said
/// ("hello hello hello", "testing", silence).
List<ParsedTask> parseVoice(String text, DateTime now) {
  final clean = _normalize(text);
  if (clean.isEmpty) return const [];
  final out = <ParsedTask>[];
  ParsedTask? pendingDate; // a date said on its own ("Tomorrow, …")
  for (final c in _clauses(clean, now)) {
    final p = _piece(c, now, askWeekday: true);
    if (p == null) continue;
    if (p.title.isEmpty) {
      pendingDate = p;
      continue;
    }
    if (pendingDate != null && p.due == null) {
      out.add(
        _todayIfTimed(
          ParsedTask(
            p.title,
            p.cat,
            pendingDate.due,
            minutes: p.minutes ?? pendingDate.minutes,
            choices: pendingDate.choices,
          ),
          now,
        ),
      );
    } else {
      out.add(_todayIfTimed(p, now));
    }
    pendingDate = null;
  }
  return out;
}

/// One typed to-do: dates and times are pulled out of the title. A bare
/// weekday means the coming one (typing is deliberate, so no question).
ParsedTask parseTyped(String text, DateTime now) {
  final clean = _normalize(text);
  final p = _piece(clean, now, askWeekday: false);
  if (p == null || p.title.isEmpty) {
    final t = text.trim();
    final title = t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
    return ParsedTask(
      title,
      guessCategory(title) ?? 'Work',
      p?.due ?? (p?.minutes == null ? null : dayOf(now)),
      minutes: p?.minutes,
    );
  }
  return _todayIfTimed(p, now);
}

ParsedTask _todayIfTimed(ParsedTask p, DateTime now) =>
    p.due != null || p.minutes == null
    ? p
    : ParsedTask(p.title, p.cat, dayOf(now), minutes: p.minutes);

/// "Tomorrow · 4:00 AM", "Thu Dec 17", "Today".
String whenLabel(DateTime due, int? minutes, DateTime now) => minutes == null
    ? dueLabel(due, now)
    : '${dueLabel(due, now)} · ${timeLabel(minutes)}';

import 'dates.dart';

/// One task found in spoken or typed text.
class ParsedTask {
  const ParsedTask(this.title, this.cat, this.due);
  final String title;
  final String cat;
  final DateTime? due;
}

final _cats = <String, RegExp>{
  'Family': RegExp(
    r'\b(girl|wife|husband|mom|mum|dad|family|kid|kids|son|daughter|marry|girlfriend|boyfriend|sister|brother|wedding|grandma|grandpa|parents)\b',
  ),
  'Health': RegExp(
    r'\b(doctor|dentist|medicine|pills|workout|yoga|walk|sleep|therapy|vitamins|checkup|water)\b',
  ),
  'Hobbies': RegExp(
    r'\b(guitar|read|book|game|paint|draw|cook|food|gym|run|music|movie|journal|hike|garden|bake|cookies|photo)\b',
  ),
  'Work': RegExp(
    r'\b(work|meeting|email|mail|resume|client|report|call|project|office|deadline|invoice|boss|build|slides|presentation)\b',
  ),
  'Home': RegExp(
    r'\b(clean|laundry|dishes|groceries|grocery|buy|rent|bills|fix|vacuum|trash|shopping|milk)\b',
  ),
  'Learning': RegExp(
    r'\b(learn|study|course|class|homework|exam|practice|lesson|research)\b',
  ),
  'Travel': RegExp(
    r'\b(flight|trip|travel|hotel|pack|passport|visa|ticket|airport)\b',
  ),
  'Spiritual': RegExp(
    r'\b(pray|prayer|meditate|meditation|church|temple|mosque|gratitude)\b',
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

const _weekdays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];
final _dateWords = RegExp(
  r'\b(on\s+|this\s+|next\s+)?(today|tonight|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
  caseSensitive: false,
);

/// Finds a date word in [text]. Returns the day and the text without it.
(DateTime?, String) extractDate(String text, DateTime now) {
  final m = _dateWords.firstMatch(text);
  if (m == null) return (null, text);
  final word = m.group(2)!.toLowerCase();
  final today = dayOf(now);
  DateTime due;
  if (word == 'today' || word == 'tonight') {
    due = today;
  } else if (word == 'tomorrow') {
    due = DateTime(today.year, today.month, today.day + 1);
  } else {
    final target = _weekdays.indexOf(word) + 1;
    var add = (target - today.weekday) % 7;
    if (add == 0) add = 7;
    due = DateTime(today.year, today.month, today.day + add);
  }
  final rest = text
      .replaceRange(m.start, m.end, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return (due, rest);
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// One typed task: pulls a date word out of the title.
ParsedTask parseTyped(String text, DateTime now) {
  final (due, rest) = extractDate(text.trim(), now);
  final title = _capitalize(rest.isEmpty ? text.trim() : rest);
  return ParsedTask(title, guessCategory(title) ?? 'Work', due);
}

/// Spoken text → tasks (port of the web `parseVoice`, plus weekday names).
/// Returns an empty list when nothing usable was said.
List<ParsedTask> parseVoice(String text, DateTime now) {
  var s = ' ${text.toLowerCase()} ';
  s = s.replaceAll(RegExp(r'\b(um+|uh+|okay|ok|hey|please|so)\b'), ' ');
  final parts = s
      .split(RegExp(r'\band then\b|\band also\b|\balso\b|,|;|\.'))
      .map((x) => x.trim())
      .where((x) => x.split(RegExp(r'\s+')).length >= 2 || x.length > 3)
      .toList();
  final out = <ParsedTask>[];
  for (final p in parts) {
    final (due, rest) = extractDate(p, now);
    var title = rest
        .replaceAll(
          RegExp(
            r'\b(remind me to|i need to|i have to|i want to|i should|add|a task to|task)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    title = _capitalize(title);
    if (title.length > 1) {
      out.add(ParsedTask(title, guessCategory(title) ?? 'Work', due));
    }
  }
  return out;
}

import 'package:flutter_test/flutter_test.dart';
import 'package:goofu/core/task_parser.dart';

void main() {
  final now = DateTime(2026, 12, 17, 10); // a Thursday
  DateTime d(int m, int day, [int y = 2026]) => DateTime(y, m, day);

  void expectTasks(String said, List<(String, DateTime?, int?)> want) {
    final got = parseVoice(said, now);
    expect(
      got.map((t) => (t.title, t.due, t.minutes)).toList(),
      want,
      reason: said,
    );
  }

  const fiveTasks = [('Go to gym', null, null)];

  test('the five-task sentence, with punctuation', () {
    expectTasks(
      'Today I want to go to gym, tomorrow I want to celebrate a party at 4 a.m. A day after tomorrow, '
      'I want to go to church at 3 a.m. In December 20, I want to go to Talasheri for a picnic. '
      'And December 23, I want to go to wedding.',
      [
        ('Go to gym', d(12, 17), null),
        ('Celebrate a party', d(12, 18), 4 * 60),
        ('Go to church', d(12, 19), 3 * 60),
        ('Go to Talasheri for a picnic', d(12, 20), null),
        ('Go to wedding', d(12, 23), null),
      ],
    );
    expect(fiveTasks.length, 1);
  });

  test('the five-task sentence, as one run-on with no punctuation', () {
    expectTasks(
      'today i want to go to gym tomorrow i want to celebrate a party at 4 am a day after tomorrow '
      'i want to go to church at 3 am in december 20 i want to go to Talasheri for a picnic '
      'and december 23 i want to go to wedding',
      [
        ('Go to gym', d(12, 17), null),
        ('Celebrate a party', d(12, 18), 4 * 60),
        ('Go to church', d(12, 19), 3 * 60),
        ('Go to Talasheri for a picnic', d(12, 20), null),
        ('Go to wedding', d(12, 23), null),
      ],
    );
  });

  test('categories follow the words', () {
    final r = parseVoice(
      'today I want to go to gym, tomorrow celebrate a party, Sunday go to church',
      now,
    );
    expect(r.map((t) => t.cat).toList(), ['Health', 'Social', 'Spiritual']);
  });

  test('greetings and noise are not to-dos', () {
    for (final s in [
      'hello hello hello hello hello',
      'testing testing one two three',
      'um okay',
      'hi',
      '',
      '   ',
    ]) {
      expect(parseVoice(s, now), isEmpty, reason: s);
    }
  });

  test('a bare weekday asks which one; this/next do not', () {
    final r = parseVoice('Wednesday I want to do the laundry', now);
    expect(r.single.title, 'Do the laundry');
    expect(r.single.needsAnswer, isTrue);
    expect(r.single.choices, (d(12, 23), d(12, 30)));

    expect(
      parseVoice('this Wednesday do the laundry', now).single.due,
      d(12, 23),
    );
    expect(
      parseVoice('next Wednesday do the laundry', now).single.due,
      d(12, 23),
    );
    expect(
      parseVoice('next Saturday visit grandma', now).single.due,
      d(12, 26),
    );
    expect(
      parseVoice('this Saturday visit grandma', now).single.due,
      d(12, 19),
    );
  });

  test('trailing dates belong to their own task', () {
    expectTasks('buy milk tomorrow and call mom today', [
      ('Buy milk', d(12, 18), null),
      ('Call mom', d(12, 17), null),
    ]);
  });

  test('times in many shapes', () {
    expect(parseVoice('call mom at 5 pm', now).single.minutes, 17 * 60);
    expect(
      parseVoice('call mom at 5:30pm tomorrow', now).single.minutes,
      17 * 60 + 30,
    );
    expect(parseVoice('dentist tomorrow at 9', now).single.minutes, 9 * 60);
    expect(parseVoice('dinner tonight at 8', now).single.minutes, 20 * 60);
    expect(parseVoice('team call at noon', now).single.minutes, 12 * 60);
    expect(parseVoice('call mom at 5 pm', now).single.due, d(12, 17));
  });

  test('date shapes', () {
    expect(
      parseVoice('pay rent on the 1st of January', now).single.due,
      d(1, 1, 2027),
    );
    expect(parseVoice('pay rent on 25/12', now).single.due, d(12, 25));
    expect(parseVoice('renew passport in 3 days', now).single.due, d(12, 20));
    expect(parseVoice('book flights next week', now).single.due, d(12, 24));
    expect(
      parseVoice('clean the garage this weekend', now).single.due,
      d(12, 19),
    );
    expect(parseVoice('submit report on the 20th', now).single.due, d(12, 20));
  });

  test('a date on its own carries to the next to-do', () {
    expectTasks('Tomorrow. Call the plumber. ', [
      ('Call the plumber', d(12, 18), null),
    ]);
  });

  test('two plain to-dos joined by "and then"', () {
    expectTasks('buy milk and then call mom', [
      ('Buy milk', null, null),
      ('Call mom', null, null),
    ]);
  });

  test('typed: one task, bare weekday means the coming one', () {
    final r = parseTyped('team meeting wednesday at 3pm', now);
    expect(r.title, 'Team meeting');
    expect(r.due, d(12, 23));
    expect(r.minutes, 15 * 60);
    expect(r.needsAnswer, isFalse);
    expect(parseTyped('practice guitar', now).due, isNull);
  });

  test('"and it" does not split a to-do', () {
    expect(
      parseVoice('pick up the bread and iron the shirt tomorrow', now).length,
      1,
    );
  });

  test('"and I need to" starts a new to-do', () {
    expectTasks('buy milk and I need to call mom', [
      ('Buy milk', null, null),
      ('Call mom', null, null),
    ]);
  });
}

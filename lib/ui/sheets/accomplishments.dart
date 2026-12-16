import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/dates.dart';
import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import 'sheet_kit.dart';

/// Tall sheet: day streak, to-dos done, and this month's calendar.
class AccomplishmentsContent extends ConsumerWidget {
  const AccomplishmentsContent({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final now = DateTime.now();
    final streak = d.streak(now);
    final total = d.totalDone;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 21,
            child: Semantics(
              header: true,
              child: Text(
                'Accomplishments',
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 22,
                  height: 28 / 22,
                  fontWeight: FontWeight.w700,
                  color: sheetText,
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: CloseX(
              onTap: onClose,
              bg: const Color(0xFFF0F0F0),
              fg: const Color(0xFF8E8E8E),
            ),
          ),
          Positioned(
            left: 24,
            right: 20,
            top: 86,
            child: Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: PhosphorIconsFill.fire,
                    n: streak,
                    label: 'Day\nStreak',
                  ),
                ),
                Expanded(
                  child: _Stat(
                    icon: PhosphorIconsFill.checkCircle,
                    n: total,
                    label: 'To-Dos\nDone',
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 171,
            child: Row(
              children: [
                Text(monthNames[now.month - 1], style: _small),
                const Spacer(),
                Text('${now.year}', style: _small),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 196,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF0F0F0),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: _Month(
                now: now,
                counts: {
                  ...d.history,
                  if (d.done.isNotEmpty) dayKey(now): d.done.length,
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final _small = TextStyle(
  fontFamily: Fonts.text,
  fontSize: 12,
  fontWeight: FontWeight.w700,
  color: sheetText,
);

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.n, required this.label});
  final IconData icon;
  final int n;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$n ${label.replaceAll('\n', ' ')}',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: const Color(0xFFA0A0A0)),
            const SizedBox(width: 4),
            Text(
              '$n',
              style: const TextStyle(
                fontFamily: Fonts.rounded,
                fontWeight: FontWeight.w900,
                fontSize: 50,
                height: 1,
                color: sheetText,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: Fonts.text,
                fontSize: 16,
                height: 19 / 16,
                fontWeight: FontWeight.w700,
                color: sheetText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Month extends StatelessWidget {
  const _Month({required this.now, required this.counts});
  final DateTime now;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(now.year, now.month, 1);
    final days = DateTime(now.year, now.month + 1, 0).day;
    final lead = first.weekday - 1;
    const heads = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Column(
      children: [
        Row(
          children: [
            for (final h in heads)
              Expanded(
                child: Center(
                  child: Text(
                    h,
                    style: TextStyle(
                      fontFamily: Fonts.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFA0A0A0),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.count(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < lead; i++) const SizedBox.shrink(),
              for (var day = 1; day <= days; day++)
                _Day(
                  day: day,
                  n: counts[dayKey(DateTime(now.year, now.month, day))] ?? 0,
                  today: day == now.day,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.n, required this.today});
  final int day;
  final int n;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final hit = n > 0;
    return Semantics(
      label: 'Day $day${hit ? ', $n done' : ''}',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: hit ? Tokens.pink : const Color(0xFFFFFFFF),
          shape: BoxShape.circle,
          border: today ? Border.all(color: Tokens.pink, width: 2) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '$day',
          style: TextStyle(
            fontFamily: Fonts.rounded,
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: hit ? const Color(0xFFFFFFFF) : sheetText,
          ),
        ),
      ),
    );
  }
}

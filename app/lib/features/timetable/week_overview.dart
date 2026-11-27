import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/money.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// The whole week at once (the parent's view): Monday to Saturday, each day with its courses, or the reason there is no class. One list on a
/// phone; side by side columns when there is room. `now` is injectable for tests.
class WeekOverview extends StatefulWidget {
  const WeekOverview({super.key, required this.week, this.now});
  final Week week;
  final DateTime? now;

  /// From this width each day gets its own column.
  static const gridWidth = 600.0;

  @override
  State<WeekOverview> createState() => _WeekOverviewState();
}

class _WeekOverviewState extends State<WeekOverview> {
  int _week = 0; // 0 = this week, 1 = next week

  DateTime get _now => widget.now ?? DateTime.now();

  /// Monday of the week being shown. On a Sunday "this week" is the one starting tomorrow.
  DateTime get _monday {
    final today = DateTime(_now.year, _now.month, _now.day);
    final base = _now.weekday == 7 ? today.add(const Duration(days: 1)) : today.subtract(Duration(days: _now.weekday - 1));
    return base.add(Duration(days: 7 * _week));
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.week;
    if (w.slots.isEmpty) return const EmptyState(icon: Icons.event_available_outlined, message: S.noWeek);
    final today = DateTime(_now.year, _now.month, _now.day);
    final days = [
      for (var d = 1; d <= 6; d++)
        // a weekly day off with nothing planned is not worth a place in the week
        if (!(w.calendar.daysOff.contains(d) && !w.slots.any((s) => s.weekday == d))) _monday.add(Duration(days: d - 1))
    ];
    return LayoutBuilder(builder: (context, box) {
      final grid = box.maxWidth >= WeekOverview.gridWidth;
      final blocks = [for (final date in days) _Day(date: date, week: w, today: date == today, compact: grid)];
      return ListView(padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.xl), children: [
        Center(
          child: SegmentedButton<int>(
            segments: const [ButtonSegment(value: 0, label: Text(S.thisWeek)), ButtonSegment(value: 1, label: Text(S.nextWeek))],
            selected: {_week},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _week = s.first),
          ),
        ),
        const SizedBox(height: Space.md),
        if (grid)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final b in blocks) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Space.xs / 2), child: b)),
          ])
        else
          ...blocks,
      ]);
    });
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.date, required this.week, required this.today, required this.compact});
  final DateTime date;
  final Week week;
  final bool today, compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final closed = week.calendar.closedReason(date);
    final slots = week.slots.where((s) => s.weekday == date.weekday).toList()..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final name = compact ? S.daysShort[date.weekday - 1] : S.days[date.weekday - 1];
    final when = formatDate(date).substring(0, 5); // day and month: the year adds nothing here
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
          decoration: BoxDecoration(color: today ? scheme.primary : scheme.primaryContainer, borderRadius: BorderRadius.circular(Radii.sm)),
          child: Text(compact ? '$name\n$when' : '$name $when', textAlign: compact ? TextAlign.center : TextAlign.start, style: t.titleSmall?.copyWith(color: today ? scheme.onPrimary : scheme.onPrimaryContainer)),
        ),
        const SizedBox(height: Space.xs),
        if (closed != null)
          _Note(icon: Icons.beach_access_outlined, text: compact ? closed : 'Pas de classe · $closed')
        else if (slots.isEmpty)
          const _Note(icon: Icons.event_available_outlined, text: S.noCourse)
        else
          for (final s in slots) _Course(slot: s, cancellation: week.cancellations.where((c) => c.matches(s.id, date)).firstOrNull, compact: compact),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Column(children: [Icon(icon, size: 20, color: Palette.body), const SizedBox(height: Space.xs), Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)]),
      );
}

class _Course extends StatelessWidget {
  const _Course({required this.slot, required this.cancellation, required this.compact});
  final Slot slot;
  final Cancellation? cancellation;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = cancellation;
    final title = t.titleSmall?.copyWith(fontSize: compact ? 13 : null, decoration: c != null ? TextDecoration.lineThrough : null, color: c != null ? Palette.body : null);
    final who = [slot.teacher ?? S.noTeacher, if (slot.room != null) '${S.room} ${slot.room}'].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(compact ? Space.sm : Space.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${slot.start} - ${slot.end}', style: t.bodySmall),
            Text(slot.subject, style: title),
            Text(who, style: t.bodySmall),
            if (c != null) const Padding(padding: EdgeInsets.only(top: Space.xs), child: StatusBadge(S.courseCancelled, tone: Tone.danger, icon: Icons.event_busy_outlined)),
            if (c?.substitute != null) Padding(padding: const EdgeInsets.only(top: Space.xs), child: StatusBadge(S.replacedBy(c!.substitute!), tone: Tone.info, icon: Icons.swap_horiz_outlined)),
          ]),
        ),
      ),
    );
  }
}

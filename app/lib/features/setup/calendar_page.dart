import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar.dart';
import '../../core/errors.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/repo.dart';
import '../../core/sensitive.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// The director's calendar: the weekdays without class, and the dated free days (holidays, breaks).
class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(calendarProvider);
    Future<void> change(Future<void> Function() action) async {
      try {
        await action();
        ref.invalidate(calendarProvider);
      } catch (e) {
        if (context.mounted) reportError(context, e);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text(S.noClassDays)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => const _FreeDaySheet()) == true) ref.invalidate(calendarProvider);
        },
        icon: const Icon(Icons.add),
        label: const Text(S.addFreeDays),
      ),
      body: AsyncView<SchoolCalendar>(
        value: calendar,
        onRetry: () => ref.invalidate(calendarProvider),
        data: (c) => ListView(padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, 96), children: [
          const SectionHeader(S.everyWeek),
          Text(S.everyWeekHelp, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: Space.sm),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (var d = 1; d <= 6; d++)
              FilterChip(
                label: Text(S.days[d - 1]),
                selected: c.daysOff.contains(d),
                onSelected: (off) => change(() => ref.read(repoProvider).setDaysOff({...c.daysOff, if (off) d}..removeWhere((x) => !off && x == d))),
              ),
          ]),
          const SectionHeader(S.freeDays),
          if (c.freeDays.isEmpty) const Text(S.noFreeDays),
          for (final f in c.freeDays)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: RowCard(
                leading: Icon(Icons.beach_access_outlined, color: Theme.of(context).colorScheme.primary),
                title: f.label,
                subtitle: f.startsOn == f.endsOn ? formatDate(f.startsOn) : 'Du ${formatDate(f.startsOn)} au ${formatDate(f.endsOn)}',
                trailing: IconButton(
                  tooltip: S.remove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await confirmDialog(context, title: S.remove, message: '${S.removeFreeDayAsk} « ${f.label} » ?', confirm: S.remove, danger: true)) {
                      await change(() => ref.read(repoProvider).removeFreeDay(f.id));
                    }
                  },
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _FreeDaySheet extends ConsumerStatefulWidget {
  const _FreeDaySheet();

  @override
  ConsumerState<_FreeDaySheet> createState() => _FreeDaySheetState();
}

class _FreeDaySheetState extends ConsumerState<_FreeDaySheet> {
  final _label = TextEditingController();
  DateTime? _from, _to;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pick(bool first) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(context: context, initialDate: (first ? _from : _to ?? _from) ?? today, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 2));
    if (picked != null) setState(() => first ? _from = picked : _to = picked);
  }

  Future<void> _save() async {
    if (_label.text.trim().length < 2 || _from == null) {
      setState(() => _error = S.freeDayIncomplete);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(repoProvider).addFreeDay(_label.text.trim(), _from!, _to);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _date(String label, DateTime? value, bool first) => InkWell(
        onTap: () => _pick(first),
        child: InputDecorator(decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)), child: Text(value == null ? S.choose : formatDate(value))),
      );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Space.md, 0, Space.md, MediaQuery.viewInsetsOf(context).bottom + Space.md),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(S.addFreeDays, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Space.md),
          TextField(controller: _label, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: S.freeDayName, hintText: 'Congés de Noël')),
          const SizedBox(height: Space.md),
          _date(S.fromDate, _from, true),
          const SizedBox(height: Space.md),
          _date(S.toDate, _to, false),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Semantics(liveRegion: true, child: Text(_error!, style: const TextStyle(color: Palette.danger)))),
          const SizedBox(height: Space.lg),
          BusyButton(label: S.save, onPressed: _save, busy: _busy),
        ]),
      );
}

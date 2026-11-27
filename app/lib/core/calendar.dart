import 'package:flutter/foundation.dart';

/// Dates without class entered by the director: a public holiday, a break.
@immutable
class FreeDay {
  const FreeDay({required this.id, required this.startsOn, required this.endsOn, required this.label});
  final int id;
  final DateTime startsOn, endsOn;
  final String label;
  bool covers(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(startsOn) && !day.isAfter(endsOn);
  }

  factory FreeDay.fromJson(Map<String, dynamic> j) =>
      FreeDay(id: j['id'] as int, startsOn: DateTime.parse(j['starts_on'] as String), endsOn: DateTime.parse(j['ends_on'] as String), label: j['label'] as String);
}

/// When the school does not work: weekly days off (1 = Monday ... 6 = Saturday; Sunday never has class) and the dated free days.
@immutable
class SchoolCalendar {
  const SchoolCalendar({this.daysOff = const {}, this.freeDays = const []});
  final Set<int> daysOff;
  final List<FreeDay> freeDays;

  /// Why there is no class on [date], or null when the school works. A named free day says its name.
  String? closedReason(DateTime date) {
    for (final f in freeDays) {
      if (f.covers(date)) return f.label;
    }
    return daysOff.contains(date.weekday) ? 'Jour sans classe' : null;
  }

  factory SchoolCalendar.fromJson(Map<String, dynamic> j) => SchoolCalendar(
        daysOff: {for (final d in (j['days_off'] as List?) ?? const []) d as int},
        freeDays: [for (final f in (j['free_days'] as List?) ?? const []) FreeDay.fromJson(f as Map<String, dynamic>)],
      );
}

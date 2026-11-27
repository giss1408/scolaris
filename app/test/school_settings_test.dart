// Smoke tests: the school's colour, its days without class, the parent's week and the school's pupil numbers.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/models.dart';
import 'package:scolaris/core/repo.dart';
import 'package:scolaris/core/school_color.dart';
import 'package:scolaris/core/theme.dart';
import 'package:scolaris/features/setup/calendar_page.dart';
import 'package:scolaris/features/setup/color_sheet.dart';
import 'package:scolaris/features/timetable/week_overview.dart';
import 'package:scolaris/features/timetable/week_view.dart';

import 'helpers.dart';

const _slots = [
  Slot(id: 1, classroomId: 1, classroom: '6e 1', weekday: 1, start: '08:00', end: '09:00', subjectId: 1, subject: 'Mathématiques', teacherId: 3, teacher: 'Prof Math'),
  Slot(id: 2, classroomId: 1, classroom: '6e 1', weekday: 3, start: '10:00', end: '11:00', subjectId: 2, subject: 'Français', teacherId: 4, teacher: 'Prof Francais'),
];

final _monday = DateTime(2026, 10, 5, 7);

Week _week() => Week(slots: _slots, calendar: SchoolCalendar(daysOff: const {6}, freeDays: [FreeDay(id: 1, startsOn: DateTime(2026, 10, 7), endsOn: DateTime(2026, 10, 7), label: 'Fête des enseignants')]));

void size(WidgetTester t, double w) {
  t.view
    ..physicalSize = Size(w, 2400)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  test('a chosen colour becomes the app colour; anything else is ignored', () {
    expect(parseColor('#1D4ED8'), const Color(0xFF1D4ED8));
    expect(parseColor('bleu'), isNull);
    expect(parseColor(null), isNull);
    expect(buildTheme(accent: const Color(0xFF1D4ED8)).colorScheme.primary, const Color(0xFF1D4ED8));
    expect(buildTheme().colorScheme.primary, Palette.accent);
    for (final (code, _) in schoolColors) {
      expect(1.05 / (parseColor(code)!.computeLuminance() + 0.05), greaterThanOrEqualTo(4.5), reason: code);
    }
  });

  for (final width in [360.0, 900.0]) {
    testWidgets('the parent sees the whole week at ${width.toInt()} px: every day, its courses and the free day', (t) async {
      size(t, width);
      await t.pumpWidget(harness(Scaffold(body: WeekOverview(week: _week(), now: _monday)), me: null));
      await t.pumpAndSettle();
      expect(find.text('Mathématiques'), findsOneWidget);
      expect(find.textContaining('Fête des enseignants'), findsOneWidget);
      expect(find.text('Français'), findsNothing); // Wednesday is free
      expect(find.textContaining('Lun'), findsWidgets);
      expect(find.textContaining('Ven'), findsOneWidget);
      expect(find.textContaining('Sam'), findsNothing); // a weekly day off with nothing planned
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a free day replaces the courses in the teacher and class week', (t) async {
    size(t, 390);
    final w = _week();
    await t.pumpWidget(harness(Scaffold(body: WeekView(slots: w.slots, calendar: w.calendar, now: DateTime(2026, 10, 7, 11), onRoll: (_, __) {})), me: meWith('teacher')));
    await t.pumpAndSettle();
    expect(find.text('Pas de classe · Fête des enseignants'), findsOneWidget);
    expect(find.text('Faire l\'appel'), findsNothing);
  });

  testWidgets('the director chooses a colour', (t) async {
    size(t, 390);
    final repo = FakeRepo();
    await t.pumpWidget(harness(const Scaffold(body: ColorSheet()), me: meWith('director'), repo: repo));
    await t.tap(find.text('Bleu'));
    await t.pumpAndSettle();
    expect(repo.settings, ['color #1D4ED8']);
  });

  testWidgets('the director sets a weekly day off and sees the free days', (t) async {
    size(t, 390);
    final repo = FakeRepo()..calendarData = _week().calendar;
    await t.pumpWidget(harness(const CalendarPage(), me: meWith('director'), repo: repo));
    await t.pumpAndSettle();
    expect(find.text('Fête des enseignants'), findsOneWidget);
    await t.tap(find.text('Mercredi'));
    await t.pumpAndSettle();
    expect(repo.settings, ['daysOff [3, 6]']);
  });

  test("a new pupil keeps the school's own number", () {
    final j = NewStudent(lastName: 'Koné', firstNames: 'Awa', sex: 'F', classroomId: 1, internalNumber: ' GSP-12 ').toJson();
    expect(j['internal_number'], 'GSP-12');
    expect(NewStudent(lastName: 'Koné', firstNames: 'Awa', sex: 'F', classroomId: 1).toJson().containsKey('internal_number'), isFalse);
  });
}

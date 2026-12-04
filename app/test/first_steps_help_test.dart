import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/models.dart';
import 'package:scolaris/core/theme.dart';
import 'package:scolaris/router.dart';
import 'package:scolaris/features/help/help_content.dart';
import 'package:scolaris/features/help/help_page.dart';
import 'package:scolaris/features/home/dashboard_page.dart';
import 'package:scolaris/features/home/first_steps_card.dart';
import 'package:scolaris/features/home/shell_page.dart';
import 'package:scolaris/features/parent/parent_pages.dart';

import 'helpers.dart';

const nothing = SetupStatus(classes: false, fees: false, students: false, team: false, subjects: false, whatsapp: false);

void main() {
  void phone(WidgetTester t, {double h = 2400, double w = 390}) => t.view
    ..physicalSize = Size(w, h)
    ..devicePixelRatio = 1.0;

  testWidgets('a new director sees one next step, and no money screen that leads nowhere', (t) async {
    phone(t);
    await t.pumpWidget(harness(DashboardPage(goTo: (_) {}), me: meWith('director'), repo: FakeRepo()..setup = nothing));
    await t.pumpAndSettle();
    expect(find.text('Premiers pas'), findsOneWidget);
    expect(find.text('0 sur 4'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget); // one thing to do
    expect(find.widgetWithText(FilledButton, 'Créer vos classes'), findsOneWidget);
    expect(find.text('Encaisser'), findsNothing);
    expect(find.text('Nouvel élève'), findsNothing);
  });

  testWidgets('the next step follows what is done, and the money screen returns with the first pupil', (t) async {
    phone(t);
    final repo = FakeRepo()..setup = const SetupStatus(classes: true, fees: true, students: true, team: false, subjects: false, whatsapp: false);
    await t.pumpWidget(harness(DashboardPage(goTo: (_) {}), me: meWith('director'), repo: repo));
    await t.pumpAndSettle();
    expect(find.text('3 sur 4'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ajouter votre équipe'), findsOneWidget);
    expect(find.text('Encaisser'), findsOneWidget);
  });

  testWidgets('the card is gone once the four needed steps are done, and other roles never see it', (t) async {
    phone(t);
    final done = FakeRepo()..setup = const SetupStatus(classes: true, fees: true, students: true, team: true, subjects: false, whatsapp: false);
    await t.pumpWidget(harness(DashboardPage(goTo: (_) {}), me: meWith('director'), repo: done));
    await t.pumpAndSettle();
    expect(find.byType(FirstStepsCard), findsNothing);
    final fresh = FakeRepo()..setup = nothing;
    await t.pumpWidget(harness(DashboardPage(goTo: (_) {}), me: meWith('accountant'), repo: fresh));
    await t.pumpAndSettle();
    expect(find.byType(FirstStepsCard), findsNothing);
    expect(find.text('Encaisser'), findsOneWidget);
  });

  testWidgets('every role finds Aide, written out, on its first screen', (t) async {
    phone(t);
    for (final role in ['director', 'accountant', 'secretary', 'teacher']) {
      await t.pumpWidget(harness(const ShellPage(), me: meWith(role)));
      await t.pumpAndSettle();
      expect(find.descendant(of: find.byType(HelpButton), matching: find.text('Aide')), findsOneWidget, reason: role);
    }
    await t.pumpWidget(harness(const ChildrenPage(), me: null));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(HelpButton), matching: find.text('Aide')), findsOneWidget);
  });

  test('every answer is short, and its button leads somewhere that role may go', () {
    const directorOnly = {'/classes', '/fees', '/team', '/subjects'};
    for (final role in ['director', 'secretary', 'accountant', 'teacher', 'parent']) {
      final items = helpFor(role);
      expect(items.length, greaterThanOrEqualTo(5), reason: role);
      for (final i in items) {
        expect(i.steps.length, inInclusiveRange(1, 4), reason: '$role: ${i.question}');
        if (i.tab != null) expect(shellTabLabels(meWith(role)), contains(i.tab), reason: '$role: ${i.question}');
        if (directorOnly.contains(i.route)) expect(role, 'director', reason: i.question);
        if (i.route == '/students/new') expect(['director', 'secretary'], contains(role), reason: i.question);
        if (role == 'parent') expect((i.route, i.tab), (null, null), reason: i.question);
      }
    }
    expect(helpFor('regional_manager'), isEmpty); // a role added on the server later
  });

  testWidgets('a question opens its steps, and the button takes the person there', (t) async {
    phone(t);
    final went = <HelpItem>[];
    await t.pumpWidget(harness(HelpPage(role: 'director', onGo: went.add), me: meWith('director')));
    await t.pumpAndSettle();
    expect(find.text("M'y emmener"), findsNothing);
    await t.tap(find.text('Créer une classe'));
    await t.pumpAndSettle();
    expect(find.textContaining('Ajouter une classe'), findsOneWidget);
    await t.tap(find.text("M'y emmener"));
    expect(went.single.route, '/classes');
    expect(find.textContaining('équipe Scolaris sur WhatsApp'), findsNothing); // no number configured: no button that fails
  });

  testWidgets('the team can be written to once its number is configured; a parent is sent to the school', (t) async {
    phone(t);
    await t.pumpWidget(harness(HelpPage(role: 'secretary', support: '+2250701020304', onGo: (_) {}), me: meWith('secretary')));
    await t.pumpAndSettle();
    expect(find.text("Écrire à l'équipe Scolaris sur WhatsApp"), findsOneWidget);
    await t.pumpWidget(harness(HelpPage(role: 'parent', support: '+2250701020304', onGo: (_) {}), me: null));
    await t.pumpAndSettle();
    expect(find.text("Écrire à l'équipe Scolaris sur WhatsApp"), findsNothing);
    expect(find.textContaining("demandez à l'école"), findsOneWidget);
  });

  testWidgets('the real router lets a parent open the help and come back', (t) async {
    phone(t);
    final container = ProviderContainer(overrides: [sessionProvider2(FakeSession(null, parent: true)), repoOverride(FakeRepo())]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await t.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: router, theme: buildTheme())));
    await t.pumpAndSettle();
    await t.tap(find.text('Aide'));
    await t.pumpAndSettle();
    expect(find.byType(HelpPage), findsOneWidget);
    expect(find.text('Que voulez-vous faire ?'), findsOneWidget);
  });

  testWidgets('"M\'y emmener" shows the tab it promises', (t) async {
    phone(t);
    final container = ProviderContainer(overrides: [sessionProvider2(FakeSession(meWith('accountant'))), repoOverride(FakeRepo())]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await t.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: router, theme: buildTheme())));
    await t.pumpAndSettle();
    await t.tap(find.text('Aide'));
    await t.pumpAndSettle();
    await t.tap(find.text('Voir qui n’a pas payé'));
    await t.pumpAndSettle();
    await t.tap(find.text("M'y emmener"));
    await t.pumpAndSettle();
    expect(find.byType(HelpPage), findsNothing);
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2); // Impayés
  });

  testWidgets('the card is up to date however the person comes back (the browser\'s back button included)', (t) async {
    phone(t);
    final repo = FakeRepo()..setup = nothing;
    final container = ProviderContainer(overrides: [sessionProvider2(FakeSession(meWith('director'))), repoOverride(repo)]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await t.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: router, theme: buildTheme())));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Créer vos classes'));
    await t.pumpAndSettle();
    repo.setup = const SetupStatus(classes: true, fees: false, students: false, team: false, subjects: false, whatsapp: false);
    router.go('/'); // what the browser's back button does: the pushed screen's future never completes
    await t.pumpAndSettle();
    expect(find.text('1 sur 4'), findsOneWidget);
  });

  testWidgets('help and card hold with very large text on a small phone', (t) async {
    phone(t, h: 640, w: 320);
    await t.pumpWidget(harness(HelpPage(role: 'director', onGo: (_) {}), me: meWith('director'), textScale: 2.0));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final role in ['director', 'accountant', 'secretary', 'teacher']) {
      await t.pumpWidget(harness(const ShellPage(), me: meWith(role), repo: FakeRepo()..setup = nothing, textScale: 2.0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: role);
    }
  });
}

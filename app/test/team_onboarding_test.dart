import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/errors.dart';
import 'package:scolaris/core/relay.dart';
import 'package:scolaris/core/theme.dart';
import 'package:scolaris/features/admin/admin_pages.dart';
import 'package:scolaris/features/admin/onboarding_pages.dart';

import 'helpers.dart';

class FakeRelay implements RelayRepo {
  FakeRelay([List<RelayRequest>? rows]) : rows = rows ?? [];
  List<RelayRequest> rows;
  final calls = <String>[];
  AppError? sendError;

  @override
  Future<List<RelayRequest>> pending() async => rows;

  @override
  Future<String> send(int id) async {
    if (sendError != null) throw sendError!;
    calls.add('send $id');
    return 'https://wa.me/2250701020304?text=code';
  }

  @override
  Future<void> reject(int id) async => calls.add('reject $id');
}

RelayRequest request(int id, {String purpose = 'activation', String status = 'open', String name = 'Awa Koné'}) =>
    RelayRequest(id: id, purpose: purpose, status: status, name: name, phone: '+225•••••••04', createdAt: DateTime(2026, 12, 4, 9, 30));

void main() {
  void phone(WidgetTester t, {double h = 2400, double w = 390}) => t.view
    ..physicalSize = Size(w, h)
    ..devicePixelRatio = 1.0;

  final opened = <Uri>[];
  setUp(opened.clear);

  Widget page(Widget child, {FakeRepo? repo, FakeRelay? relay, double textScale = 1.0}) => ProviderScope(
        key: UniqueKey(),
        overrides: [
          sessionProvider2(FakeSession(null, admin: true)),
          repoOverride(repo ?? FakeRepo()),
          relayRepoProvider.overrideWithValue(relay ?? FakeRelay()),
          openLinkProvider.overrideWithValue((u) async {
            opened.add(u);
            return true;
          }),
        ],
        child: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(textScale)), child: MaterialApp(theme: buildTheme(), home: child)),
      );

  Future<void> type(WidgetTester t, String label, String text) => t.enterText(find.widgetWithText(TextFormField, label), text);

  test('the proposed school year is the coming one from June, the running one before', () {
    expect(schoolYearFor(DateTime(2026, 6, 1)), 2026);
    expect(schoolYearFor(DateTime(2026, 12, 4)), 2026);
    expect(schoolYearFor(DateTime(2027, 5, 31)), 2026);
  });

  testWidgets('the team home leads to a new school and to the codes to send', (t) async {
    phone(t);
    await t.pumpWidget(page(const AdminHome()));
    await t.pumpAndSettle();
    expect(find.widgetWithText(FloatingActionButton, 'Nouvelle école'), findsOneWidget);
    expect(find.byTooltip('Codes à envoyer'), findsOneWidget);
  });

  testWidgets('creating a school asks for what is missing, then sends the school and says what comes next', (t) async {
    phone(t);
    final repo = FakeRepo();
    await t.pumpWidget(page(const NewSchoolPage(), repo: repo));
    await t.pumpAndSettle();
    await t.tap(find.text("Créer l'école"));
    await t.pumpAndSettle();
    expect(repo.adminCalls, isEmpty);
    expect(find.text('Champ obligatoire'), findsWidgets);

    await type(t, "Nom de l'école", 'Les Palmiers');
    await type(t, 'Nom du directeur ou de la directrice', 'Awa Koné');
    await type(t, 'Téléphone du directeur ou de la directrice', '07 01 02 03 04');
    await t.tap(find.text("Créer l'école"));
    await t.pumpAndSettle();
    final y = schoolYearFor(DateTime.now());
    expect(repo.adminCalls, ['school Les Palmiers/07 01 02 03 04/$y-${y + 1}/prive_laic']);
    expect(find.textContaining('École créée'), findsOneWidget);
    expect(find.text('Codes à envoyer'), findsOneWidget);
    expect(find.text("Créer l'école"), findsNothing); // no second tap, no second school
  });

  testWidgets('a number already used keeps the form and says so', (t) async {
    phone(t);
    final repo = FakeRepo()..adminError = AppError('phone_taken', status: 409);
    await t.pumpWidget(page(const NewSchoolPage(), repo: repo));
    await t.pumpAndSettle();
    await type(t, "Nom de l'école", 'Les Palmiers');
    await type(t, 'Nom du directeur ou de la directrice', 'Awa Koné');
    await type(t, 'Téléphone du directeur ou de la directrice', '0701020304');
    await t.tap(find.text("Créer l'école"));
    await t.pumpAndSettle();
    expect(find.text('Ce numéro est déjà utilisé.'), findsOneWidget);
    expect(find.text("Créer l'école"), findsOneWidget);
  });

  testWidgets('preparing a code shows a button that opens WhatsApp with the ready message', (t) async {
    phone(t);
    final relay = FakeRelay([request(7), request(8, status: 'sent', name: 'Yao Koffi')]);
    await t.pumpWidget(page(const RelayQueuePage(), relay: relay));
    await t.pumpAndSettle();
    expect(find.text('Awa Koné'), findsOneWidget);
    expect(find.textContaining('+225•••••••04'), findsNWidgets(2));
    expect(find.text('Déjà envoyé'), findsOneWidget);
    expect(find.text('Nouveau code'), findsOneWidget);

    await t.tap(find.text('Préparer le message'));
    await t.pumpAndSettle();
    expect(relay.calls, ['send 7']);
    expect(opened, isEmpty); // the browser only lets a tap open a new page
    await t.tap(find.text('Ouvrir WhatsApp'));
    await t.pumpAndSettle();
    expect(opened.single.toString(), 'https://wa.me/2250701020304?text=code');
  });

  testWidgets('the newest request is on top: it is the person waiting now', (t) async {
    phone(t);
    final older = RelayRequest(id: 1, purpose: 'activation', status: 'sent', name: 'Ancienne demande', createdAt: DateTime(2026, 11, 1));
    await t.pumpWidget(page(const RelayQueuePage(), relay: FakeRelay([older, request(7)]))); // the server answers oldest first
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('Awa Koné')).dy, lessThan(t.getTopLeft(find.text('Ancienne demande')).dy));
  });

  testWidgets('only an activation can be refused, after a confirmation', (t) async {
    phone(t);
    final relay = FakeRelay([request(7), request(9, purpose: 'password_reset', name: 'Yao Koffi')]);
    await t.pumpWidget(page(const RelayQueuePage(), relay: relay));
    await t.pumpAndSettle();
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.textContaining('Mot de passe oublié'), findsOneWidget);
    await t.tap(find.text('Refuser'));
    await t.pumpAndSettle();
    expect(relay.calls, isEmpty);
    await t.tap(find.widgetWithText(TextButton, 'Refuser le numéro'));
    await t.pumpAndSettle();
    expect(relay.calls, ['reject 7']);
  });

  testWidgets('a refused sending is said in words, and an empty queue too', (t) async {
    phone(t);
    final relay = FakeRelay([request(7)])..sendError = AppError('already_active', status: 409);
    await t.pumpWidget(page(const RelayQueuePage(), relay: relay));
    await t.pumpAndSettle();
    await t.tap(find.text('Préparer le message'));
    await t.pumpAndSettle();
    expect(find.text('Ce compte est déjà activé.'), findsOneWidget);
    expect(find.text('Ouvrir WhatsApp'), findsNothing);

    await t.pumpWidget(page(const RelayQueuePage()));
    await t.pumpAndSettle();
    expect(find.text('Aucun code à envoyer.'), findsOneWidget);
  });

  testWidgets('both pages hold with very large text on a small phone', (t) async {
    phone(t, h: 640, w: 320);
    for (final child in <Widget>[const NewSchoolPage(), const RelayQueuePage()]) {
      await t.pumpWidget(page(child, relay: FakeRelay([request(7, name: 'Marie-Ange Kouassi-Brou N’Guessan')]), textScale: 2.0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
}

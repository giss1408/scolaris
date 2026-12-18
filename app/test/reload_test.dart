import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:scolaris/app.dart';
import 'package:scolaris/core/pending_location.dart';
import 'package:scolaris/core/repo.dart';
import 'package:scolaris/core/session.dart';
import 'package:scolaris/features/home/shell_page.dart';
import 'package:scolaris/features/setup/classes_page.dart';

import 'helpers.dart';

/// A session that is still reopening when the app appears, as after a reload.
class BootSession extends SessionController {
  @override
  SessionState build() => const SessionState(SessionStatus.loading);
  void finish() => state = SessionState(SessionStatus.signedIn, me: meWith('director'));
  void leave() => state = const SessionState(SessionStatus.signedOut);
}

/// A Dio whose requests fail as they do without a network.
Dio offline() => Dio()..interceptors.add(InterceptorsWrapper(onRequest: (o, h) => h.reject(DioException(requestOptions: o, type: DioExceptionType.connectionError))));

/// A Dio that answers every request with [body].
Dio answering(Map<String, dynamic> body) =>
    Dio()..interceptors.add(InterceptorsWrapper(onRequest: (o, h) => h.resolve(Response<Map<String, dynamic>>(requestOptions: o, statusCode: 200, data: body))));

Future<void> bootAt(WidgetTester tester, String address) async {
  tester.binding.platformDispatcher.defaultRouteNameTestValue = address;
  addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
  final session = BootSession();
  await tester.pumpWidget(ProviderScope(overrides: [sessionProvider.overrideWith(() => session), repoProvider.overrideWithValue(FakeRepo())], child: const ScolarisApp()));
  await tester.pump();
  session.finish();
  await tester.pumpAndSettle();
}

void main() {
  test('each role may only return to its own pages', () {
    const parent = SessionState(SessionStatus.signedIn, parent: true);
    const team = SessionState(SessionStatus.signedIn, admin: true);
    final staff = SessionState(SessionStatus.signedIn, me: meWith('director'));
    expect(allowedFor(parent, '/parent/child/5'), isTrue);
    expect(allowedFor(parent, '/students/5'), isFalse);
    expect(allowedFor(staff, '/students/5?enrollment=10'), isTrue);
    expect(allowedFor(staff, '/admin'), isFalse);
    expect(allowedFor(team, '/admin/schools/3'), isTrue);
    for (final s in [parent, team, staff]) {
      expect(allowedFor(s, '/login'), isFalse);
      expect(allowedFor(s, '/register'), isFalse);
    }
    expect(allowedFor(const SessionState(SessionStatus.signedOut), '/students/5'), isFalse);
  });

  testWidgets('a reload returns to the page, with a way back', (tester) async {
    await bootAt(tester, '/classes');
    expect(find.byType(ClassesPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ShellPage), findsOneWidget);
    expect(find.byType(ClassesPage), findsNothing);
  });

  testWidgets('a page opened from another shows its own address, so a reload can return to it', (tester) async {
    await bootAt(tester, '/');
    final router = GoRouter.of(tester.element(find.byType(ShellPage)));
    router.push('/classes');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/classes');
  });

  testWidgets('a typed address with a wrong id goes home', (tester) async {
    await bootAt(tester, '/students/abc');
    expect(tester.takeException(), isNull);
    expect(find.byType(ShellPage), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('the sign-up address shows the sign-up form at once and keeps it for a signed-out visitor', (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/register';
    addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = BootSession();
    await tester.pumpWidget(ProviderScope(overrides: [sessionProvider.overrideWith(() => session), repoProvider.overrideWithValue(FakeRepo())], child: const ScolarisApp()));
    await tester.pump();
    expect(find.text('Votre nom'), findsOneWidget); // while the saved sign-in is still being checked
    session.leave();
    await tester.pumpAndSettle();
    expect(find.text('Votre nom'), findsOneWidget);
  });

  testWidgets('someone already signed in who opens the sign-up address goes home', (tester) async {
    await bootAt(tester, '/register');
    expect(find.byType(ShellPage), findsOneWidget);
    expect(find.text('Votre nom'), findsNothing);
  });

  testWidgets('an unknown address goes home', (tester) async {
    await bootAt(tester, '/nimporte/quoi');
    expect(tester.takeException(), isNull);
    expect(find.byType(ShellPage), findsOneWidget);
  });

  test('opening without a network keeps the saved sign-in', () async {
    final store = MemoryTokenStore()..value = 'r1';
    final c = ProviderContainer(overrides: [tokenStoreProvider.overrideWithValue(store), authDioProvider.overrideWithValue(offline())]);
    addTearDown(c.dispose);
    await c.read(sessionProvider.notifier).restore();
    expect(store.value, 'r1');
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(c.read(sessionProvider).notice, contains('connexion'));
  });

  test('losing the network while the profile loads keeps the saved sign-in', () async {
    final store = MemoryTokenStore()..value = 'r1';
    final c = ProviderContainer(overrides: [
      tokenStoreProvider.overrideWithValue(store),
      authDioProvider.overrideWithValue(answering({'access_token': 'a2', 'refresh_token': 'r2', 'role': 'director'})),
      apiDioProvider.overrideWithValue(offline()),
    ]);
    addTearDown(c.dispose);
    await c.read(sessionProvider.notifier).restore();
    expect(store.value, 'r2');
    expect(c.read(sessionProvider).notice, contains('connexion'));
  });
}

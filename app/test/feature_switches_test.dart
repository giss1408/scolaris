import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/remote_config.dart';
import 'package:scolaris/core/strings.dart';
import 'package:scolaris/features/home/profile_page.dart';
import 'package:scolaris/features/money/arrears_page.dart';

import 'helpers.dart';

/// [screen] for a director, with the features in [off] switched off by the server.
Future<void> _pump(WidgetTester tester, Widget screen, {Set<String> off = const {}}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RemoteConfigScope(
    config: RemoteConfig(features: {for (final name in off) name: false}),
    child: harness(screen, me: meWith('director')),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('reminders: offered unless the server switches them off', (tester) async {
    await _pump(tester, const ArrearsPage());
    expect(find.text(S.reminders), findsOneWidget);
    await _pump(tester, const ArrearsPage(), off: {'reminders'});
    expect(find.text(S.reminders), findsNothing);
  });

  testWidgets('messages: offered unless the server switches them off', (tester) async {
    await _pump(tester, const ProfilePage());
    expect(find.text(S.messagesLog), findsOneWidget);
    await _pump(tester, const ProfilePage(), off: {'messages'});
    expect(find.text(S.messagesLog), findsNothing);
    expect(find.text(S.subscription), findsOneWidget);
  });
}

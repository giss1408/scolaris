import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/web_frame.dart';

Future<({double query, double drawn})> measure(WidgetTester tester, {required double screen, required bool enabled}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(screen, 800);
  addTearDown(tester.view.reset);
  late double query;
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => WebFrame(enabled: enabled, child: child!),
    home: Builder(builder: (context) {
      query = MediaQuery.sizeOf(context).width;
      return const SizedBox.expand(key: Key('page'));
    }),
  ));
  return (query: query, drawn: tester.getSize(find.byKey(const Key('page'))).width);
}

void main() {
  testWidgets('on a computer the app is a centred column that believes it is that narrow', (tester) async {
    final m = await measure(tester, screen: 1200, enabled: true);
    expect(m, (query: 720.0, drawn: 720.0));
    expect(tester.getTopLeft(find.byKey(const Key('page'))).dx, 240);
  });

  testWidgets('phones and tablets are untouched', (tester) async {
    expect(await measure(tester, screen: 1200, enabled: false), (query: 1200.0, drawn: 1200.0));
  });

  testWidgets('a narrow browser window uses its full width', (tester) async {
    expect(await measure(tester, screen: 360, enabled: true), (query: 360.0, drawn: 360.0));
  });
}

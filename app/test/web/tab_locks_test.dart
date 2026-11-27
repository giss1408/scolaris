// Runs in a real browser only: flutter test --platform chrome test/web
@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/token_store_web.dart';

void main() {
  test('a tab lock has one holder at a time', () async {
    final locks = WebTabLocks();
    expect(await locks.tryHold('test.tab.t'), isTrue);
    expect(await locks.tryHold('test.tab.t'), isFalse);
    expect(await locks.tryHold('test.tab.other'), isTrue);
  });
}

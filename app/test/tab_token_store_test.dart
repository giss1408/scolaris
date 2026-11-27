import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/tab_token_store.dart';

/// Stands for the browser's sessionStorage; [copy] is what duplicating a tab does to it.
class MapStorage implements TabStorage {
  MapStorage([Map<String, String>? values, this.refuses = false]) : values = values ?? {};
  final Map<String, String> values;
  final bool refuses;

  MapStorage copy() => MapStorage({...values});
  void _check() {
    if (refuses) throw StateError('storage refused');
  }

  @override
  String? get(String key) {
    _check();
    return values[key];
  }

  @override
  void set(String key, String value) {
    _check();
    values[key] = value;
  }

  @override
  void remove(String key) {
    _check();
    values.remove(key);
  }
}

/// The browser's locks, shared by every tab; [releaseAll] stands for the pages going away.
class FakeLocks implements TabLocks {
  final held = <String>{};
  void releaseAll() => held.clear();
  @override
  Future<bool> tryHold(String name) async => held.add(name);
}

void main() {
  var ids = 0;
  TabTokenStore tab(TabStorage s, TabLocks l) => TabTokenStore(s, l, newId: () => 'tab${++ids}');

  test('a reload keeps the session', () async {
    final storage = MapStorage(), locks = FakeLocks();
    await tab(storage, locks).write('r1');
    locks.releaseAll();
    expect(await tab(storage, locks).read(), 'r1');
  });

  test('a duplicated tab gets no token and the original keeps it', () async {
    final storage = MapStorage(), locks = FakeLocks();
    final a = tab(storage, locks);
    await a.write('r1');
    final copied = storage.copy();
    final b = tab(copied, locks);
    expect(await b.read(), isNull);
    expect(copied.values.containsKey(TabTokenStore.refreshKey), isFalse);
    expect(copied.values[TabTokenStore.tabKey], isNot(storage.values[TabTokenStore.tabKey]));
    expect(await a.read(), 'r1');
  });

  test("clear removes only this tab's token", () async {
    final locks = FakeLocks();
    final one = MapStorage(), two = MapStorage();
    final a = tab(one, locks), b = tab(two, locks);
    await a.write('r1');
    await b.write('r2');
    await a.clear();
    expect(await a.read(), isNull);
    expect(await b.read(), 'r2');
  });

  test('a browser that refuses storage still opens', () async {
    final s = tab(MapStorage(null, true), FakeLocks());
    expect(await s.read(), isNull);
    await s.write('r');
    expect(await s.read(), 'r');
    await s.clear();
    expect(await s.read(), isNull);
  });
}

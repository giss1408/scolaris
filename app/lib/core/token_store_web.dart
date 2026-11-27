import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'tab_token_store.dart';
import 'token_store.dart';

TokenStore createTokenStore() => TabTokenStore(SessionTabStorage(), WebTabLocks());

class SessionTabStorage implements TabStorage {
  @override
  String? get(String key) => web.window.sessionStorage.getItem(key);
  @override
  void set(String key, String value) => web.window.sessionStorage.setItem(key, value);
  @override
  void remove(String key) => web.window.sessionStorage.removeItem(key);
}

/// The Web Locks API. Browsers only offer it on secure pages (https, localhost); without it a tab is treated as the only one.
class WebTabLocks implements TabLocks {
  @override
  Future<bool> tryHold(String name) async {
    // A reload can run before the previous page's lock is released: try for a second before calling it taken.
    for (var attempt = 0; attempt < 10; attempt++) {
      if (await _once(name)) return true;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return false;
  }

  Future<bool> _once(String name) {
    final granted = Completer<bool>();
    void answer(bool value) {
      if (!granted.isCompleted) granted.complete(value);
    }

    try {
      final request = web.window.navigator.locks.request(
        name,
        web.LockOptions(ifAvailable: true),
        ((web.Lock? lock) {
          answer(lock != null);
          // A promise that never settles keeps the lock until the page goes away.
          return lock == null ? null : JSPromise<JSAny?>(((JSFunction resolve, JSFunction reject) {}).toJS);
        }).toJS,
      );
      request.toDart.then((_) {}, onError: (Object _) => answer(true));
    } catch (_) {
      answer(true);
    }
    return granted.future;
  }
}

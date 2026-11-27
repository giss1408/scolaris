import 'dart:math';

import 'token_store.dart';

/// The browser's per-tab storage (sessionStorage), which survives a reload and is copied when a tab is duplicated.
abstract class TabStorage {
  String? get(String key);
  void set(String key, String value);
  void remove(String key);
}

/// Locks shared by every tab of the site.
abstract class TabLocks {
  /// True: the lock is now held until this page goes away. False: another page holds it.
  Future<bool> tryHold(String name);
}

/// Browser sign-in that lasts as long as the tab.
///
/// A duplicated tab starts with a copy of the token. The auth service ends a session when one refresh token is used twice, so the copy must
/// not use it: each tab holds a lock named after its id, and a page that finds that lock taken knows it is a copy.
class TabTokenStore implements TokenStore {
  TabTokenStore(this._storage, this._locks, {String Function()? newId}) : _newId = newId ?? _randomId;

  static const refreshKey = 'scolaris.refresh_token', tabKey = 'scolaris.tab_id';

  final TabStorage _storage;
  final TabLocks _locks;
  final String Function() _newId;
  Future<void>? _owned;

  /// Used when the browser refuses storage (private mode, blocked site data): the sign-in then lasts as long as the page.
  String? _memory;
  bool _memoryOnly = false;

  static String _randomId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> _own() => _owned ??= _claim();

  Future<void> _claim() async {
    try {
      final id = _storage.get(tabKey);
      if (id != null && await _locks.tryHold('scolaris.tab.$id')) return; // first load or reload
      if (id != null) _storage.remove(refreshKey); // the original tab is still open: this page is a copy
      final fresh = _newId();
      _storage.set(tabKey, fresh);
      await _locks.tryHold('scolaris.tab.$fresh');
    } catch (_) {
      _memoryOnly = true; // nothing from storage is trusted: a copy that could not drop its token must not read it
    }
  }

  @override
  Future<String?> read() async {
    await _own();
    if (_memoryOnly) return _memory;
    try {
      return _storage.get(refreshKey);
    } catch (_) {
      return _memory;
    }
  }

  @override
  Future<void> write(String refresh) async {
    await _own();
    _memory = refresh;
    if (_memoryOnly) return;
    try {
      _storage.set(refreshKey, refresh);
    } catch (_) {
      _memoryOnly = true;
    }
  }

  @override
  Future<void> clear() async {
    await _own();
    _memory = null;
    try {
      _storage.remove(refreshKey);
    } catch (_) {
      _memoryOnly = true;
    }
  }
}

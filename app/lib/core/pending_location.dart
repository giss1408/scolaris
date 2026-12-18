import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

/// Where each kind of user starts.
String homeOf(SessionState s) => s.admin ? '/admin' : (s.parent ? '/parent' : '/');

/// Whether [location] is a page this signed-in user can be brought back to.
bool allowedFor(SessionState s, String location) {
  if (s.status != SessionStatus.signedIn) return false;
  final path = Uri.parse(location).path;
  if (path == '/' || path == '/splash' || path == '/login' || path == '/register') return false;
  bool under(String p) => path == p || path.startsWith('$p/');
  if (s.admin) return under('/admin');
  if (s.parent) return under('/parent');
  return !under('/admin') && !under('/parent');
}

/// The page someone was on (a reload in the browser, a typed address) while the saved sign-in is being reopened.
class PendingLocation {
  String? _location;

  void remember(String location) => _location = location;

  /// Forgets the address and returns it if [s] may go back there and it is not already where [s] starts.
  String? take(SessionState s) {
    final location = _location;
    _location = null;
    if (location == null || !allowedFor(s, location) || Uri.parse(location).path == homeOf(s)) return null;
    return location;
  }
}

final pendingLocationProvider = Provider<PendingLocation>((_) => PendingLocation());

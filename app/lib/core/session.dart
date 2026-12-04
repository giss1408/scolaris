import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'errors.dart';
import 'models.dart';
import 'token_store.dart';
import 'token_store_factory.dart';

export 'token_store.dart';

/// The platform auth service: the one place people sign in (phone + password). Throws raw DioExceptions, callers map them.
class AuthService {
  AuthService(this._dio);
  final Dio _dio;

  static String digits(String phone) => phone.replaceAll(RegExp(r'[\s.\-]'), '');

  Future<Map<String, dynamic>> login(String phone, String password, {String app = Config.authApp, String? totp}) async {
    final r = await _dio.post<Map<String, dynamic>>('/v1/login', data: {'phone': digits(phone), 'password': password, 'product': Config.product, 'app': app, if (totp != null && totp.isNotEmpty) 'totp': totp});
    return r.data!;
  }

  Future<Map<String, dynamic>> refresh(String refreshToken) async {
    final r = await _dio.post<Map<String, dynamic>>('/v1/refresh', data: {'refresh_token': refreshToken});
    return r.data!;
  }

  Future<void> activate(String phone, String code, String? password) async {
    await _dio.post<Object?>('/v1/activate', data: {'phone': digits(phone), 'code': code.trim(), if (password != null) 'password': password});
  }

  /// A parent creates her own pending account (the team then sends the WhatsApp code).
  Future<void> register(String phone, String password, String name) async {
    await _dio.post<Object?>('/v1/register', data: {'phone': digits(phone), 'password': password, 'display_name': name.trim(), 'product': Config.product, 'consent': true});
  }

  Future<void> logout(String refreshToken, String access) async {
    await _dio.post<Object?>('/v1/logout', data: {'refresh_token': refreshToken}, options: Options(headers: {'Authorization': 'Bearer $access'}));
  }

  /// Password re-proved: a fresh token (`amr` says so) for sensitive money actions.
  Future<String> stepUp(String access, String password, {String? totp}) async {
    final r = await _dio.post<Map<String, dynamic>>('/v1/step-up', data: {'password': password, if (totp != null && totp.isNotEmpty) 'totp': totp}, options: Options(headers: {'Authorization': 'Bearer $access'}));
    return r.data!['access_token'] as String;
  }

  Future<void> changePassword(String access, String current, String next) async {
    await _dio.post<Object?>('/v1/password/change', data: {'current_password': current, 'new_password': next}, options: Options(headers: {'Authorization': 'Bearer $access'}));
  }
}

enum SessionStatus { loading, signedOut, signedIn }

class SessionState {
  const SessionState(this.status, {this.me, this.notice, this.parent = false, this.admin = false});
  final SessionStatus status;
  final Me? me;

  /// Signed in as a parent (no staff profile): she gets the parent space.
  final bool parent;

  /// Signed in as a member of the Scolaris team: the school administration space.
  final bool admin;

  /// Shown once on the sign-in page (e.g. "session expired").
  final String? notice;
}

final tokenStoreProvider = Provider<TokenStore>((_) => createTokenStore());
final authDioProvider = Provider<Dio>((_) => Dio(BaseOptions(baseUrl: Config.authBase, connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 15))));
final authServiceProvider = Provider<AuthService>((ref) => AuthService(ref.watch(authDioProvider)));
final apiDioProvider = Provider<Dio>((ref) => _signed(ref, Config.apiBase));

/// The auth service's routes that need a signed-in person (the team's activation queue). Sign-in itself uses [authDioProvider].
final signedAuthDioProvider = Provider<Dio>((ref) => _signed(ref, Config.authBase));

Dio _signed(Ref ref, String baseUrl) {
  final dio = Dio(BaseOptions(baseUrl: baseUrl, connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 20)));
  final session = ref.read(sessionProvider.notifier);
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (o, h) {
      final t = session.access;
      if (t != null) o.headers['Authorization'] = 'Bearer $t';
      h.next(o);
    },
    onError: (e, h) async {
      // An expired access token: renew once at auth (single flight) and replay the request once.
      if (e.response?.statusCode == 401 && e.requestOptions.extra['retried'] != true && session.access != null) {
        if (await session.renew()) {
          final o = e.requestOptions..extra['retried'] = true;
          o.headers['Authorization'] = 'Bearer ${session.access}';
          try {
            return h.resolve(await dio.fetch<Object?>(o));
          } on DioException catch (e2) {
            return h.next(e2);
          }
        }
      }
      h.next(e);
    },
  ));
  return dio;
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  String? _access;
  String? _refresh;
  String? _role;
  Future<bool>? _renewing;

  /// Why the last renewal failed without ending the session (network, server).
  AppError? _renewTrouble;

  /// Failures that say nothing about the sign-in itself: it is kept for the next try.
  static const _passing = {'offline', 'timeout', 'server'};

  String? get access => _access;

  @override
  SessionState build() => const SessionState(SessionStatus.loading);

  AuthService get _auth => ref.read(authServiceProvider);
  TokenStore get _store => ref.read(tokenStoreProvider);

  /// Called once at start-up: reopen the session from the stored refresh token, if any.
  Future<void> restore() async {
    final stored = await _store.read();
    if (stored == null) return _signedOut();
    _refresh = stored;
    if (!await renew()) {
      // Still loading: the sign-in was not refused, the server could not be asked. Keep it for the next start or reload.
      if (state.status == SessionStatus.loading) state = SessionState(SessionStatus.signedOut, notice: userMessage(_renewTrouble ?? AppError('unknown')));
      return;
    }
    await _openProfile();
  }

  Future<void> signIn(String phone, String password, {bool parent = false, bool admin = false, String? totp}) async {
    final Map<String, dynamic> t;
    try {
      t = await _auth.login(phone, password, app: admin ? 'admin' : (parent ? 'parent' : Config.authApp), totp: totp);
    } catch (e) {
      throw mapError(e);
    }
    if (t['must_change_password'] == true) throw AppError('password_change_required');
    await _adopt(t);
    await _openProfile();
  }

  Future<void> activate(String phone, String code, String password, {bool parent = false}) async {
    try {
      await _auth.activate(phone, code, parent ? null : password);
    } catch (e) {
      throw mapError(e);
    }
    await signIn(phone, password, parent: parent);
  }

  Future<void> registerParent(String phone, String password, String name) async {
    try {
      await _auth.register(phone, password, name);
    } catch (e) {
      throw mapError(e);
    }
  }

  /// Renews the access token at auth. One renewal at a time: the refresh token rotates, so two in parallel would end the session.
  Future<bool> renew() => _renewing ??= _doRenew().whenComplete(() => _renewing = null);

  Future<bool> _doRenew() async {
    final r = _refresh;
    if (r == null) return false;
    try {
      await _adopt(await _auth.refresh(r));
      return true;
    } catch (e) {
      final err = mapError(e);
      if (_passing.contains(err.code)) {
        _renewTrouble = err; // keep the session: the network is down, not the login
        return false;
      }
      _signedOut(notice: 'Votre session a expiré. Connectez-vous à nouveau.');
      return false;
    }
  }

  Future<void> _adopt(Map<String, dynamic> t) async {
    _access = t['access_token'] as String;
    _refresh = t['refresh_token'] as String;
    _role = t['role'] as String?;
    await _store.write(_refresh!);
  }

  Future<void> _openProfile() async {
    if (_role == 'parent') {
      state = const SessionState(SessionStatus.signedIn, parent: true);
      return;
    }
    if (_role == 'platform_admin') {
      state = const SessionState(SessionStatus.signedIn, admin: true);
      return;
    }
    try {
      final r = await ref.read(apiDioProvider).get<Map<String, dynamic>>('/v1/me');
      state = SessionState(SessionStatus.signedIn, me: Me.fromJson(r.data!));
    } catch (e) {
      final err = mapError(e);
      if (_passing.contains(err.code)) {
        _access = null;
      } else {
        await _clear();
      }
      state = SessionState(SessionStatus.signedOut, notice: err.code == 'school_blocked' ? (err.message ?? userMessage(err)) : userMessage(err));
      if (state.notice != null && err.code == 'offline') return;
      throw err;
    }
  }

  /// Reloads the staff profile (logo version, WhatsApp setting, subscription banner) after a change.
  Future<void> refreshProfile() async {
    if (state.status != SessionStatus.signedIn || state.parent || state.admin) return;
    try {
      final r = await ref.read(apiDioProvider).get<Map<String, dynamic>>('/v1/me');
      state = SessionState(SessionStatus.signedIn, me: Me.fromJson(r.data!));
    } catch (_) {/* keep the profile we have */}
  }

  Future<void> stepUp(String password, {String? totp}) async {
    try {
      _access = await _auth.stepUp(_access!, password, totp: totp);
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> changePassword(String current, String next) async {
    try {
      await _auth.changePassword(_access!, current, next);
      await renew();
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> signOut() async {
    final (r, a) = (_refresh, _access);
    if (r != null && a != null) {
      try {
        await _auth.logout(r, a);
      } catch (_) {/* signing out locally is what matters */}
    }
    _signedOut();
  }

  void _signedOut({String? notice}) {
    _clear();
    state = SessionState(SessionStatus.signedOut, notice: notice);
  }

  Future<void> _clear() async {
    _access = null;
    _refresh = null;
    _role = null;
    await _store.clear();
  }
}

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'errors.dart';
import 'session.dart';

/// One person waiting for a WhatsApp message from the Scolaris team (an activation code, a temporary password, a number change).
/// The phone number arrives masked: the team never reads it, it only opens the prepared message.
class RelayRequest {
  const RelayRequest({required this.id, required this.purpose, required this.status, required this.createdAt, this.name, this.phone});
  final int id;

  /// activation | password_reset | phone_change | phone_change_alert | phone_changed_notice
  final String purpose;

  /// open (not sent yet) | sent (sent, the person has not typed the code yet)
  final String status;
  final String? name, phone;
  final DateTime createdAt;

  factory RelayRequest.fromJson(Map<String, dynamic> j) => RelayRequest(
        id: j['id'] as int,
        purpose: j['purpose'] as String,
        status: j['status'] as String,
        name: j['display_name'] as String?,
        phone: j['phone_masked'] as String?,
        // auth writes UTC without saying so: the team reads local time
        createdAt: DateTime.parse('${(j['created_at'] as String).replaceFirst(RegExp(r'(Z|\+00:00)$'), '')}Z').toLocal(),
      );
}

/// The activation queue lives at the auth service (it shows a Scolaris platform admin Scolaris requests only).
abstract class RelayRepo {
  Future<List<RelayRequest>> pending();

  /// Issues a new code and returns the wa.me link that carries it. The link is a secret: it is never stored or logged.
  Future<String> send(int id);

  /// The number could not be verified: the waiting account is released.
  Future<void> reject(int id);
}

class HttpRelayRepo implements RelayRepo {
  HttpRelayRepo(this._d);
  final Dio _d;

  Future<T> _call<T>(String method, String path, {Map<String, Object?>? q}) async {
    try {
      return (await _d.request<T>(path, queryParameters: q, options: Options(method: method))).data as T;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<List<RelayRequest>> pending() async =>
      [for (final j in await _call<List<dynamic>>('GET', '/v1/admin/relay-queue', q: {'status': 'pending'})) RelayRequest.fromJson(j as Map<String, dynamic>)];

  @override
  Future<String> send(int id) async => (await _call<Map<String, dynamic>>('POST', '/v1/admin/relay/$id/send'))['url'] as String;

  @override
  Future<void> reject(int id) => _call<Object?>('POST', '/v1/admin/relay/$id/reject');
}

final relayRepoProvider = Provider<RelayRepo>((ref) => HttpRelayRepo(ref.watch(signedAuthDioProvider)));
/// Newest first: the person who has just been added is the one waiting.
final relayQueueProvider = FutureProvider.autoDispose<List<RelayRequest>>(
    (ref) async => [...await ref.watch(relayRepoProvider).pending()]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

/// Opens a link outside the app (WhatsApp).
final openLinkProvider = Provider<Future<bool> Function(Uri)>((_) => (u) => launchUrl(u, mode: LaunchMode.externalApplication));

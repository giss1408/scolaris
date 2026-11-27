import 'base_url.dart';

/// Build-time settings: `--dart-define=API_BASE_URL=... --dart-define=AUTH_BASE_URL=...` (see env/*.json).
/// The web build passes paths (`/api`, `/auth`): see [resolveBase].
abstract final class Config {
  static String get apiBase => resolveBase(const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://scolaris-api.regisse.com'));
  static String get authBase => resolveBase(const String.fromEnvironment('AUTH_BASE_URL', defaultValue: 'https://auth-api.regisse.com'));
  static const product = 'scolaris';
  static const authApp = 'staff';
  static const version = '0.1.0';
}

import 'base_url.dart';

/// Build-time settings: `--dart-define=API_BASE_URL=... --dart-define=AUTH_BASE_URL=...` (see env/*.json).
/// The web build passes paths (`/api`, `/auth`): see [resolveBase].
abstract final class Config {
  static String get apiBase => resolveBase(const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://scolaris-api.regisse.com'));
  static String get authBase => resolveBase(const String.fromEnvironment('AUTH_BASE_URL', defaultValue: 'https://auth-api.regisse.com'));
  static const product = 'scolaris';
  static const authApp = 'staff';
  static const version = '0.1.0';

  /// The Scolaris team's WhatsApp number (`--dart-define=SUPPORT_WHATSAPP=+225...`): empty, the help shows no button to write to the team.
  static const supportWhatsapp = String.fromEnvironment('SUPPORT_WHATSAPP');

  /// Keep the default equal to the build number of `version:` in pubspec.yaml. A release built with `--build-number=N` also passes
  /// `--dart-define=APP_BUILD=N`.
  static const buildNumber = int.fromEnvironment('APP_BUILD', defaultValue: 1);
}

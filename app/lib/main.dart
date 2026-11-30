import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/remote_config.dart';
import 'core/remote_config_source.dart';
import 'core/session.dart';
import 'core/strings.dart';
import 'core/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProviderScope(
    child: UpdateGate(
      load: fetchRemoteConfig,
      buildNumber: Config.buildNumber,
      title: S.updateTitle,
      message: kIsWeb ? S.updateReload : S.updateMessage,
      button: S.updateButton,
      theme: buildTheme(),
      openUrl: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
      child: const _Boot(),
    ),
  ));
}

/// Reopens the stored session once, then shows the app.
class _Boot extends ConsumerStatefulWidget {
  const _Boot();

  @override
  ConsumerState<_Boot> createState() => _BootState();
}

class _BootState extends ConsumerState<_Boot> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(sessionProvider.notifier).restore().catchError((_) {}));
  }

  @override
  Widget build(BuildContext context) => const ScolarisApp();
}

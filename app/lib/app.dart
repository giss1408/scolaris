import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/pending_location.dart';
import 'core/school_color.dart';
import 'core/session.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'core/web_frame.dart';
import 'router.dart';

class ScolarisApp extends ConsumerWidget {
  const ScolarisApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The saved sign-in has just reopened: go back to the page that was asked for, on top of the home page so there is a way back.
    ref.listen(sessionProvider, (previous, next) {
      if (previous?.status != SessionStatus.loading || next.status == SessionStatus.loading) return;
      final location = ref.read(pendingLocationProvider).take(next);
      if (location == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(routerProvider).push(location));
    });
    return MaterialApp.router(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(accent: ref.watch(schoolAccentProvider)),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => WebFrame(child: child!),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
    );
  }
}

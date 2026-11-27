import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'providers.dart';
import 'session.dart';
import 'theme.dart';

/// "#1D4ED8" as a colour; null when there is none or it is not written that way.
Color? parseColor(String? text) {
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(text ?? '');
  return m == null ? null : Color(0xFF000000 | int.parse(m[1]!, radix: 16));
}

/// The app's colour for the person signed in: the one their school chose. A parent whose children's schools chose different colours keeps
/// Scolaris's own on the shared pages (each child's pages take their school's colour, see [SchoolTheme]).
final schoolAccentProvider = Provider<Color>((ref) {
  final s = ref.watch(sessionProvider);
  if (s.status != SessionStatus.signedIn || s.admin) return Palette.accent;
  if (s.parent) {
    final colors = {for (final c in ref.watch(childrenProvider).valueOrNull ?? const <ChildRow>[]) c.color};
    return parseColor(colors.length == 1 ? colors.first : null) ?? Palette.accent;
  }
  return parseColor(s.me?.color) ?? Palette.accent;
});

/// A child's pages in the colour of that child's school.
class SchoolTheme extends ConsumerWidget {
  const SchoolTheme({super.key, required this.enrollmentId, required this.child});
  final int enrollmentId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kids = ref.watch(childrenProvider).valueOrNull ?? const <ChildRow>[];
    final color = parseColor(kids.where((c) => c.enrollmentId == enrollmentId).firstOrNull?.color);
    return color == null ? child : Theme(data: buildTheme(accent: color), child: child);
  }
}

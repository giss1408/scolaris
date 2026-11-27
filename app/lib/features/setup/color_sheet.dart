import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/providers.dart';
import '../../core/repo.dart';
import '../../core/school_color.dart';
import '../../core/session.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// Ready-made colours, all dark enough for white text (the server checks any other one).
const schoolColors = [
  ('#0F766E', 'Sarcelle'),
  ('#1D4ED8', 'Bleu'),
  ('#4338CA', 'Indigo'),
  ('#6D28D9', 'Violet'),
  ('#BE185D', 'Rose'),
  ('#C2410C', 'Orange'),
  ('#15803D', 'Vert'),
  ('#92400E', 'Brun'),
  ('#334155', 'Ardoise'),
];

/// The director chooses the app's colour for the school's staff and parents.
class ColorSheet extends ConsumerStatefulWidget {
  const ColorSheet({super.key});

  @override
  ConsumerState<ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends ConsumerState<ColorSheet> {
  final _own = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  Future<void> _save(String? color) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(repoProvider).setSchoolColor(color);
      await ref.read(sessionProvider.notifier).refreshProfile();
      if (mounted) {
        showMessage(context, S.colorSaved);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(meProvider).color;
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(Space.md, 0, Space.md, MediaQuery.viewInsetsOf(context).bottom + Space.md),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(S.appColor, style: t.titleLarge),
        const SizedBox(height: Space.xs),
        Text(S.appColorHelp, style: t.bodySmall),
        const SizedBox(height: Space.md),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final (code, name) in schoolColors)
            ChoiceChip(
              avatar: CircleAvatar(backgroundColor: parseColor(code)),
              label: Text(name),
              showCheckmark: false,
              selected: (current ?? '#0F766E') == code,
              onSelected: _busy ? null : (_) => _save(code),
            ),
        ]),
        const SizedBox(height: Space.md),
        TextField(controller: _own, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: S.ownColor, hintText: '#1D4ED8')),
        const SizedBox(height: Space.sm),
        BusyButton(label: S.applyColor, outlined: true, busy: _busy, onPressed: () => _own.text.trim().isEmpty ? null : _save(_own.text.trim())),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Semantics(liveRegion: true, child: Text(_error!, style: const TextStyle(color: Palette.danger)))),
        if (current != null) TextButton(onPressed: _busy ? null : () => _save(null), child: const Text(S.defaultColor)),
      ]),
    );
  }
}

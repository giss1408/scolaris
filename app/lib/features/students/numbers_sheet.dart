import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/repo.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// The director or the secretary changes a pupil's numbers: the school's own, and the national matricule.
class NumbersSheet extends ConsumerStatefulWidget {
  const NumbersSheet({super.key, required this.studentId, required this.internalNumber, this.matricule});
  final int studentId;
  final String internalNumber;
  final String? matricule;

  @override
  ConsumerState<NumbersSheet> createState() => _NumbersSheetState();
}

class _NumbersSheetState extends ConsumerState<NumbersSheet> {
  late final _number = TextEditingController(text: widget.internalNumber);
  late final _matricule = TextEditingController(text: widget.matricule ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _matricule.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_number.text.trim().isEmpty) {
      setState(() => _error = S.required);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(repoProvider).updateStudentNumbers(widget.studentId, internalNumber: _number.text.trim(), matricule: _matricule.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Space.md, 0, Space.md, MediaQuery.viewInsetsOf(context).bottom + Space.md),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(S.editNumbers, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Space.md),
          TextField(controller: _number, maxLength: 20, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: S.schoolNumber, counterText: '')),
          const SizedBox(height: Space.md),
          TextField(controller: _matricule, maxLength: 20, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: S.matricule, counterText: '')),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Semantics(liveRegion: true, child: Text(_error!, style: const TextStyle(color: Palette.danger)))),
          const SizedBox(height: Space.lg),
          BusyButton(label: S.save, onPressed: _save, busy: _busy),
        ]),
      );
}

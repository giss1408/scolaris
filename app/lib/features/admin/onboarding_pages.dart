import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/relay.dart';
import '../../core/repo.dart';
import '../../core/sensitive.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// First calendar year of the school year to propose: from June on, schools are signed up for the coming one.
int schoolYearFor(DateTime now) => now.month >= 6 ? now.year : now.year - 1;

/// A new school and its first director. Her account waits for the code the team sends from [RelayQueuePage].
class NewSchoolPage extends ConsumerStatefulWidget {
  const NewSchoolPage({super.key, this.onCodes});

  /// Opens the codes to send, once the school exists.
  final VoidCallback? onCodes;

  @override
  ConsumerState<NewSchoolPage> createState() => _NewSchoolPageState();
}

class _NewSchoolPageState extends ConsumerState<NewSchoolPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _mena = TextEditingController();
  final _office = TextEditingController();
  final _director = TextEditingController();
  final _directorPhone = TextEditingController();
  final int _year = schoolYearFor(DateTime.now());
  late DateTime _starts = DateTime(_year, 9, 14);
  late DateTime _ends = DateTime(_year + 1, 6, 30);
  String _kind = 'prive_laic';
  bool _busy = false;
  String? _error;
  String? _created;

  @override
  void dispose() {
    for (final c in [_name, _city, _mena, _office, _director, _directorPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (!_ends.isAfter(_starts)) {
      setState(() => _error = S.yearDatesWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final school = NewSchool(
        name: _name.text.trim(), kind: _kind, city: _city.text.trim(), codeMena: _mena.text.trim(), officePhone: _office.text.trim(),
        directorName: _director.text.trim(), directorPhone: _directorPhone.text.trim(), year: '$_year-${_year + 1}', startsOn: _starts, endsOn: _ends);
    try {
      final ok = await withStepUp<bool>(context, ref, () async {
        await ref.read(repoProvider).adminCreateSchool(school);
        return true;
      });
      if (ok == true) {
        ref.invalidate(adminSchoolsProvider);
        if (mounted) setState(() => _created = school.name);
      }
    } catch (e) {
      if (mounted) setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {bool needed = false, int max = 80, TextInputType? keyboard, String? helper}) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: TextFormField(
          controller: c,
          keyboardType: keyboard,
          textInputAction: TextInputAction.next,
          textCapitalization: keyboard == null ? TextCapitalization.words : TextCapitalization.none,
          inputFormatters: [LengthLimitingTextInputFormatter(max), if (keyboard == TextInputType.phone) FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
          decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 3),
          validator: needed ? (v) => (v ?? '').trim().length < 2 ? S.required : null : null,
        ),
      );

  Widget _date(String label, DateTime value, ValueChanged<DateTime> onPicked) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: InkWell(
          onTap: () async {
            final d = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(_year - 1), lastDate: DateTime(_year + 2, 12, 31), locale: const Locale('fr'));
            if (d != null) setState(() => onPicked(d));
          },
          child: InputDecorator(decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)), child: Text(formatDate(value))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(S.newSchool)),
      body: _created != null
          ? ListView(padding: const EdgeInsets.all(Space.md), children: [
              InfoBanner(S.schoolCreated(_created!), icon: Icons.check_circle_outline),
              const SizedBox(height: Space.md),
              FilledButton.icon(onPressed: widget.onCodes, icon: const Icon(Icons.mark_chat_unread_outlined), label: const Text(S.codesToSend)),
            ])
          : Form(
              key: _form,
              // a Column, not a lazy list: every field must exist for the form to check it
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.md),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(S.theSchool, style: t.titleMedium),
                  const SizedBox(height: Space.sm),
                  _field(_name, S.schoolName, needed: true, max: 160),
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                      for (final e in S.schoolKinds.entries) ChoiceChip(label: Text(e.value), selected: _kind == e.key, onSelected: (_) => setState(() => _kind = e.key)),
                    ]),
                  ),
                  _field(_city, S.city),
                  _field(_mena, S.codeMena, max: 40),
                  _field(_office, S.officePhone, max: 20, keyboard: TextInputType.phone, helper: S.officePhoneHelp),
                  Text(S.theDirector, style: t.titleMedium),
                  const SizedBox(height: Space.sm),
                  _field(_director, S.directorName, needed: true),
                  _field(_directorPhone, S.directorPhone, needed: true, max: 20, keyboard: TextInputType.phone, helper: S.directorPhoneHelp),
                  Text(S.schoolYear(_year), style: t.titleMedium),
                  const SizedBox(height: Space.sm),
                  _date(S.yearStarts, _starts, (d) => _starts = d),
                  _date(S.yearEnds, _ends, (d) => _ends = d),
                  if (_error != null) Padding(padding: const EdgeInsets.only(bottom: Space.md), child: Semantics(liveRegion: true, child: Text(_error!, style: t.bodyMedium?.copyWith(color: Palette.danger)))),
                  BusyButton(label: S.createSchool, onPressed: _save, busy: _busy),
                ]),
              ),
            ),
    );
  }
}

/// Everyone waiting for a WhatsApp message from the team. The team sends it from its own WhatsApp.
class RelayQueuePage extends ConsumerStatefulWidget {
  const RelayQueuePage({super.key});

  @override
  ConsumerState<RelayQueuePage> createState() => _RelayQueuePageState();
}

class _RelayQueuePageState extends ConsumerState<RelayQueuePage> {
  int? _busy;

  Future<void> _run(int id, Future<void> Function() action) async {
    if (_busy != null) return;
    setState(() => _busy = id);
    try {
      await action();
    } catch (e) {
      if (mounted) reportError(context, e);
    } finally {
      ref.invalidate(relayQueueProvider);
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _prepare(RelayRequest r) => _run(r.id, () async {
        final url = await withStepUp<String>(context, ref, () => ref.read(relayRepoProvider).send(r.id));
        if (url == null || !mounted) return;
        // Opened from a tap of its own: a browser blocks a new page that opens after waiting for the server.
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text(S.messageReady),
            content: const Text(S.messageReadyHelp),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text(S.close)),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await ref.read(openLinkProvider)(Uri.parse(url));
                  if (!c.mounted) return;
                  Navigator.pop(c);
                  if (!ok && mounted) showMessage(context, S.cannotOpenWhatsapp);
                },
                icon: const Icon(Icons.chat_outlined),
                label: const Text(S.openWhatsapp),
              ),
            ],
          ),
        );
      });

  Future<void> _reject(RelayRequest r) async {
    if (!await confirmDialog(context, title: S.rejectTitle, message: S.rejectHelp, confirm: S.rejectConfirm, danger: true) || !mounted) return;
    await _run(r.id, () => ref.read(relayRepoProvider).reject(r.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final queue = ref.watch(relayQueueProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(S.codesToSend), actions: [IconButton(tooltip: S.retry, icon: const Icon(Icons.refresh), onPressed: () => ref.invalidate(relayQueueProvider))]),
      body: AsyncView<List<RelayRequest>>(
        value: queue,
        onRetry: () => ref.invalidate(relayQueueProvider),
        isEmpty: (l) => l.isEmpty,
        empty: const EmptyState(icon: Icons.mark_chat_read_outlined, message: S.noCodes),
        data: (rows) => ListView.separated(
          padding: const EdgeInsets.all(Space.md),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
          itemBuilder: (context, i) {
            final r = rows[i];
            final sent = r.status == 'sent';
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.name ?? S.noName, style: t.titleSmall),
                  const SizedBox(height: Space.xs),
                  Text('${S.relayPurpose(r.purpose)} · ${r.phone ?? ''} · ${formatDate(r.createdAt)}', style: t.bodySmall),
                  if (sent) const Padding(padding: EdgeInsets.only(top: Space.sm), child: StatusBadge(S.alreadySent, tone: Tone.success, icon: Icons.check_circle_outline)),
                  const SizedBox(height: Space.sm),
                  Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                    FilledButton.icon(
                      onPressed: _busy == null ? () => _prepare(r) : null,
                      icon: const Icon(Icons.chat_outlined),
                      label: Text(sent ? S.newCode : S.prepareMessage),
                    ),
                    if (r.purpose == 'activation') TextButton(onPressed: _busy == null ? () => _reject(r) : null, child: const Text(S.reject)),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

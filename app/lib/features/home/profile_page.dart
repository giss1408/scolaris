import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/errors.dart';
import '../../core/providers.dart';
import '../../core/remote_config.dart';
import '../../core/repo.dart';
import '../../core/school_logo.dart';
import '../setup/color_sheet.dart';
import '../setup/logo_sheet.dart';
import '../setup/whatsapp_number_sheet.dart';
import '../../core/session.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// "Profil": who is signed in, the school, account settings, sign-out.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(S.tabProfile)),
      body: ListView(padding: const EdgeInsets.all(Space.md), children: [
        const SizedBox(height: Space.sm),
        Center(child: SchoolLogo(name: me.schoolName, version: me.logoVersion, size: 64)),
        const SizedBox(height: Space.md),
        ProfileHeader(
          name: me.name,
          subtitle: me.schoolName,
          badge: StatusBadge(S.role(me.role), tone: Tone.info, icon: me.isDirector ? Icons.verified_user_outlined : Icons.badge_outlined),
          detail: me.city,
        ),
        SettingsGroup(title: S.account_, children: [
          SettingsRow(icon: Icons.lock_reset_outlined, label: S.changePassword, onTap: () => _changePassword(context, ref)),
        ]),
        if (me.isDirector)
          SettingsGroup(title: S.school, children: [
            SettingsRow(icon: Icons.event_outlined, label: 'Année scolaire', value: me.yearLabel ?? 'Aucune année en cours'),
            SettingsRow(icon: Icons.meeting_room_outlined, label: S.classes, onTap: () => context.push('/classes')),
            SettingsRow(icon: Icons.request_quote_outlined, label: S.fees, onTap: () => context.push('/fees')),
            SettingsRow(icon: Icons.menu_book_outlined, label: S.subjectsTitle, onTap: () => context.push('/subjects')),
            SettingsRow(icon: Icons.group_outlined, label: S.team, onTap: () => context.push('/team')),
            SettingsRow(icon: Icons.chat_outlined, label: S.schoolWhatsapp, value: me.whatsappPhone ?? S.noWhatsappNumber, onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const WhatsappNumberSheet())),
            SettingsRow(icon: Icons.image_outlined, label: S.schoolLogo, value: me.hasLogo ? 'Défini' : 'Aucun', onTap: () => showModalBottomSheet<void>(context: context, builder: (_) => const LogoSheet())),
            SettingsRow(icon: Icons.palette_outlined, label: S.appColor, value: me.color ?? S.colorDefault, onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const ColorSheet())),
            SettingsRow(icon: Icons.beach_access_outlined, label: S.noClassDays, onTap: () => context.push('/calendar')),
          ]),
        if (me.isDirector)
          Padding(
            padding: const EdgeInsets.only(top: Space.lg),
            child: Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.chat_outlined),
                title: const Text(S.autoWhatsapp),
                subtitle: const Text(S.autoWhatsappHelp),
                value: me.autoWhatsapp,
                onChanged: (v) async {
                  try {
                    await ref.read(repoProvider).setAutoWhatsapp(v);
                    await ref.read(sessionProvider.notifier).refreshProfile();
                  } catch (e) {
                    if (context.mounted) showMessage(context, userMessage(e));
                  }
                },
              ),
            ),
          ),
        if (me.role != 'teacher' && (RemoteConfigScope.of(context).isEnabled('messages') || me.isDirector || me.role == 'secretary'))
          SettingsGroup(title: 'Communication', children: [
            if (RemoteConfigScope.of(context).isEnabled('messages')) SettingsRow(icon: Icons.mark_chat_read_outlined, label: S.messagesLog, value: me.messagesToSend > 0 ? S.toSendCount(me.messagesToSend) : null, onTap: () => context.push('/messages')),
            if (me.isDirector || me.role == 'secretary') SettingsRow(icon: Icons.workspace_premium_outlined, label: S.subscription, value: me.banner == null || me.banner!.level == 'info' ? null : me.banner!.title, onTap: () => context.push('/billing')),
          ]),
        if (me.isDirector)
          SettingsGroup(title: S.exports, children: [
            SettingsRow(icon: Icons.table_chart_outlined, label: S.headcount, onTap: () => _export(context, ref, exam: false)),
            SettingsRow(icon: Icons.school_outlined, label: S.examCandidates, onTap: () => _export(context, ref, exam: true)),
          ]),
        SettingsGroup(title: S.application, children: [
          const SettingsRow(icon: Icons.info_outline, label: 'Version', value: Config.version),
          SettingsRow(
            icon: Icons.logout,
            label: S.signOut,
            danger: true,
            onTap: () async {
              if (await confirmDialog(context, title: S.signOut, message: S.signOutAsk, confirm: S.signOut, danger: true)) {
                await ref.read(sessionProvider.notifier).signOut();
              }
            },
          ),
        ]),
        const SizedBox(height: Space.lg),
        Center(child: Text('${S.appName} · ${Config.version}', style: t.bodySmall)),
      ]),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref, {required bool exam}) async {
    try {
      final year = ref.read(meProvider).yearId!;
      final repo = ref.read(repoProvider);
      final text = exam ? await repo.examCandidatesCsv(year) : await repo.headcountCsv(year);
      await Clipboard.setData(ClipboardData(text: text.replaceFirst('\ufeff', '')));
      if (context.mounted) showMessage(context, S.exportCopied);
    } catch (e) {
      if (context.mounted) showMessage(context, userMessage(e));
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final done = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => const _ChangePasswordSheet());
    if (done == true && context.mounted) showMessage(context, S.passwordChanged);
  }
}

class _ChangePasswordSheet extends ConsumerStatefulWidget {
  const _ChangePasswordSheet();

  @override
  ConsumerState<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<_ChangePasswordSheet> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).changePassword(_current.text, _next.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(Space.md, 0, Space.md, MediaQuery.viewInsetsOf(context).bottom + Space.md),
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(S.changePassword, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.md),
            TextFormField(controller: _current, obscureText: true, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: S.currentPassword), validator: (v) => (v ?? '').isEmpty ? S.required : null),
            const SizedBox(height: Space.md),
            TextFormField(
              controller: _next,
              obscureText: true,
              decoration: const InputDecoration(labelText: S.newPassword, helperText: '10 caractères minimum, avec lettres et chiffres'),
              validator: (v) => (v ?? '').length < 10 ? 'Au moins 10 caractères' : null,
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: Space.md), child: Text(_error!, style: const TextStyle(color: Palette.danger))),
            const SizedBox(height: Space.lg),
            BusyButton(label: S.save, onPressed: _save, busy: _busy),
          ]),
        ),
      );
}

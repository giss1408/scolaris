import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/relay.dart';
import '../../core/remote_config.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'help_content.dart';

/// "Aide", written out and in the same place on every first screen.
class HelpButton extends StatelessWidget {
  const HelpButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(onPressed: () => context.push('/help'), icon: const Icon(Icons.help_outline), label: const Text(S.help));
}

/// Questions to pick from: nothing to type. The answers are in the app, so they need no network.
class HelpPage extends ConsumerWidget {
  const HelpPage({super.key, required this.role, required this.onGo, this.support = Config.supportWhatsapp});
  final String role;
  final void Function(HelpItem item) onGo;

  /// The Scolaris team's WhatsApp number; empty: no button.
  final String support;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final items = [for (final i in helpFor(role)) if (i.feature == null || RemoteConfigScope.of(context).isEnabled(i.feature!)) i];
    final parent = role == 'parent';
    return Scaffold(
      appBar: AppBar(title: const Text(S.help)),
      body: ListView(padding: const EdgeInsets.all(Space.md), children: [
        Text(S.whatDoYouWant, style: t.titleMedium),
        const SizedBox(height: Space.md),
        for (final i in items)
          Card(
            margin: const EdgeInsets.only(bottom: Space.sm),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text(i.question, style: t.titleSmall),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              childrenPadding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
              children: [
                for (var k = 0; k < i.steps.length; k++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${k + 1}. ', style: t.bodyLarge),
                      Expanded(child: Text(i.steps[k], style: t.bodyLarge)),
                    ]),
                  ),
                if (i.route != null || i.tab != null) FilledButton.icon(onPressed: () => onGo(i), icon: const Icon(Icons.arrow_forward), label: const Text(S.takeMeThere)),
              ],
            ),
          ),
        const SizedBox(height: Space.md),
        if (parent)
          const InfoBanner(S.askTheSchool, icon: Icons.school_outlined)
        else if (support.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await ref.read(openLinkProvider)(Uri.parse('https://wa.me/${support.replaceAll(RegExp(r'\D'), '')}'));
              if (!ok && context.mounted) showMessage(context, S.cannotOpenWhatsapp);
            },
            icon: const Icon(Icons.chat_outlined),
            label: const Text(S.writeToTeam),
          ),
      ]),
    );
  }
}

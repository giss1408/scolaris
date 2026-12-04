import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../setup/whatsapp_number_sheet.dart';

/// A step of a new school. [route] null: the WhatsApp number, entered in a sheet.
typedef _Step = ({String label, bool done, bool needed, String? route});

List<_Step> _steps(SetupStatus s) => [
      (label: S.stepClasses, done: s.classes, needed: true, route: '/classes'),
      (label: S.stepFees, done: s.fees, needed: true, route: '/fees'),
      (label: S.stepStudents, done: s.students, needed: true, route: '/students/new'),
      (label: S.stepTeam, done: s.team, needed: true, route: '/team'),
      (label: S.stepSubjects, done: s.subjects, needed: false, route: '/subjects'),
      (label: S.stepWhatsapp, done: s.whatsapp, needed: false, route: null),
    ];

/// The card stays until the four needed steps are done; there is nothing to dismiss.
bool firstStepsOpen(SetupStatus s) => _steps(s).any((x) => x.needed && !x.done);

/// "Premiers pas": the list of what a new school has to do, with ONE button: the next thing.
class FirstStepsCard extends ConsumerWidget {
  const FirstStepsCard(this.status, {super.key});
  final SetupStatus status;

  Future<void> _open(BuildContext context, WidgetRef ref, _Step step) async {
    if (step.route == null) {
      await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const WhatsappNumberSheet());
    } else {
      await context.push(step.route!);
    }
    ref.invalidate(setupStatusProvider);
    ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final steps = _steps(status);
    final needed = steps.where((x) => x.needed);
    final next = needed.firstWhere((x) => !x.done);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(S.firstSteps, style: t.titleMedium),
          Text(S.stepCount(needed.where((x) => x.done).length, needed.length), style: t.bodySmall),
          const SizedBox(height: Space.sm),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(children: [
                Icon(s.done ? Icons.check_circle : (identical(s.label, next.label) ? Icons.arrow_circle_right : Icons.radio_button_unchecked),
                    size: 20, color: s.done ? Palette.success : (s.label == next.label ? Theme.of(context).colorScheme.primary : Palette.body), semanticLabel: s.done ? S.doneWord : S.toDoWord),
                const SizedBox(width: Space.sm),
                Expanded(child: Text(s.needed ? s.label : '${s.label} ${S.optionalWord}', style: s.label == next.label ? t.titleSmall : t.bodyMedium)),
              ]),
            ),
          const SizedBox(height: Space.sm),
          Text(S.doThisNow, style: t.labelMedium),
          const SizedBox(height: Space.xs),
          FilledButton(onPressed: () => _open(context, ref, next), child: Text(next.label, textAlign: TextAlign.center)),
        ]),
      ),
    );
  }
}

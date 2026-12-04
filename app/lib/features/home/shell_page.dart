import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/strings.dart';
import 'package:go_router/go_router.dart';

import '../billing/billing_page.dart';
import '../grades/grades_page.dart';
import '../money/arrears_page.dart';
import '../timetable/timetable_pages.dart';
import '../students/students_page.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.builder);
  final String label;
  final IconData icon, selectedIcon;
  final Widget Function(void Function(int) goTo) builder;
}

/// Tabs by role: the accountant works with money, the teacher with grades, the secretary with both students and grades.
List<_Tab> _tabs(Me me) => [
      if (me.canCollect) _Tab(S.tabHome, Icons.dashboard_outlined, Icons.dashboard, (go) => DashboardPage(goTo: go)),
      if (me.isOffice) _Tab(S.tabStudents, Icons.groups_outlined, Icons.groups, (_) => const StudentsPage()),
      if (me.canCollect) _Tab(S.tabArrears, Icons.warning_amber_outlined, Icons.warning_amber, (_) => const ArrearsPage()),
      if (me.canGrade) _Tab(S.tabGrades, Icons.menu_book_outlined, Icons.menu_book, (_) => const GradesPage()),
      if (me.role == 'teacher') _Tab(S.tabSchedule, Icons.calendar_view_week_outlined, Icons.calendar_view_week, (_) => const MyWeekPage()),
      _Tab(S.tabProfile, Icons.person_outline, Icons.person, (_) => const ProfilePage()),
    ];

/// The names of a role's tabs, in order (the help's buttons point at them).
List<String> shellTabLabels(Me me) => [for (final t in _tabs(me)) t.label];

/// Bottom navigation (rail on wide screens). The tabs depend on the role: what a role can never do is not shown.
class ShellPage extends ConsumerStatefulWidget {
  const ShellPage({super.key});

  @override
  ConsumerState<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends ConsumerState<ShellPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    if (me.blocked) return const BlockedPage(); // suspended for an unpaid subscription: the direction sees why, nothing else is open
    final tabs = _tabs(me);
    final index = _index.clamp(0, tabs.length - 1);
    void goTo(int i) {
      setState(() => _index = i);
      if (tabs[i].label == S.tabHome) ref.invalidate(setupStatusProvider); // a step may have been done from another tab
    }

    ref.listen(shellTabRequestProvider, (_, wanted) {
      final i = tabs.indexWhere((t) => t.label == wanted);
      if (i >= 0) goTo(i);
      if (wanted != null) ref.read(shellTabRequestProvider.notifier).state = null;
    });
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final content = IndexedStack(index: index, children: [for (final t in tabs) t.builder(goTo)]);
    final b = me.banner;
    final body = b == null || b.level == 'info' ? content : Column(children: [SafeArea(bottom: false, child: BillingBannerBar(banner: b, onTap: () => context.push('/billing'))), Expanded(child: content)]);
    // A navigation bar needs two entries; a role this build does not know has only its profile.
    if (tabs.length < 2) return Scaffold(body: body);
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: goTo,
            labelType: NavigationRailLabelType.all,
            destinations: [for (final t in tabs) NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: Text(t.label))],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: body))),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: goTo,
        destinations: [for (final t in tabs) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label)],
      ),
    );
  }
}

/// Index of a tab by its label (used by the dashboard shortcuts; only roles that see the dashboard call it, so the tab list is the money one).
int tabIndexOf(bool money, String label) {
  final labels = [if (money) S.tabHome, S.tabStudents, if (money) S.tabArrears];
  return labels.indexOf(label);
}

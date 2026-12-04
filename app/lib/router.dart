import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/logo.dart';
import 'core/pending_location.dart';
import 'core/school_color.dart';
import 'core/session.dart';
import 'features/admin/admin_pages.dart';
import 'features/admin/onboarding_pages.dart';
import 'features/auth/login_page.dart';
import 'features/billing/billing_page.dart';
import 'features/messages/messages_page.dart';
import 'features/grades/class_page.dart';
import 'features/grades/grade_entry_page.dart';
import 'features/grades/report_card_page.dart';
import 'features/home/shell_page.dart';
import 'features/money/reminders_page.dart';
import 'features/timetable/timetable_pages.dart';
import 'features/parent/parent_pages.dart';
import 'features/setup/calendar_page.dart';
import 'features/setup/class_teachers_page.dart';
import 'features/setup/subjects_page.dart';
import 'features/money/receipt_page.dart';
import 'features/setup/classes_page.dart';
import 'features/setup/fees_page.dart';
import 'features/setup/team_page.dart';
import 'features/students/student_detail_page.dart';
import 'features/students/student_form_page.dart';

/// Re-runs the redirect when the session changes (signed in / out).
class _SessionListenable extends ChangeNotifier {
  _SessionListenable(Ref ref) {
    ref.listen(sessionProvider, (_, __) => notifyListeners());
  }
}

/// Every address with a record number in it: a number typed wrong would crash the page that reads it.
final _numbered = RegExp(r'^/(?:students|receipt|classes|grades/class|grades/evaluation|grades/report|admin/schools|parent/child|parent/report)/([^/]+)');

bool _hasBadId(String path) {
  final id = _numbered.firstMatch(path)?.group(1);
  return id != null && id != 'new' && int.tryParse(id) == null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _SessionListenable(ref);
  // In a browser a page opened on top of another must show its own address: a reload returns to it, and the browser's back button
  // closes it instead of leaving the site. (Phones have no address bar.)
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    refreshListenable: listenable,
    initialLocation: '/',
    onException: (context, state, router) => router.go('/'),
    redirect: (context, state) {
      if (_hasBadId(state.uri.path)) return '/';
      final status = ref.read(sessionProvider).status;
      final atLogin = state.matchedLocation == '/login';
      if (status == SessionStatus.loading) {
        if (state.matchedLocation == '/splash') return null;
        ref.read(pendingLocationProvider).remember(state.uri.toString());
        return '/splash';
      }
      if (status == SessionStatus.signedOut) return atLogin ? null : '/login';
      // signed in: parents have their own space, staff theirs
      final s = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      bool under(String p) => loc == p || loc.startsWith('$p/');
      if (s.admin) return under('/admin') ? null : '/admin';
      if (s.parent) return under('/parent') ? null : '/parent';
      if (under('/parent') || under('/admin')) return '/';
      return (atLogin || loc == '/splash') ? '/' : null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const Scaffold(body: Center(child: ScolarisLogo(size: 96)))),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/', builder: (_, __) => const ShellPage()),
      GoRoute(path: '/students/new', builder: (_, __) => const StudentFormPage()),
      GoRoute(
        path: '/students/:id',
        builder: (_, s) => StudentDetailPage(
          studentId: int.parse(s.pathParameters['id']!),
          enrollmentId: int.tryParse(s.uri.queryParameters['enrollment'] ?? '') ?? 0,
          classroom: s.uri.queryParameters['classroom'] ?? '',
        ),
      ),
      GoRoute(path: '/receipt/:id', builder: (_, s) => ReceiptPage(paymentId: int.parse(s.pathParameters['id']!), justPaid: s.uri.queryParameters['new'] == '1')),
      GoRoute(path: '/classes', builder: (_, __) => const ClassesPage()),
      GoRoute(path: '/classes/:id/teachers', builder: (_, s) => ClassTeachersPage(classroomId: int.parse(s.pathParameters['id']!), name: s.uri.queryParameters['name'] ?? '')),
      GoRoute(path: '/fees', builder: (_, __) => const FeesPage()),
      GoRoute(
        path: '/grades/class/:id',
        builder: (_, s) => ClassPage(classroomId: int.parse(s.pathParameters['id']!), name: s.uri.queryParameters['name'] ?? '', level: s.uri.queryParameters['level'] ?? ''),
      ),
      GoRoute(path: '/grades/evaluation/:id', builder: (_, s) => GradeEntryPage(evaluationId: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/grades/report/:id', builder: (_, s) => ReportCardPage(enrollmentId: int.parse(s.pathParameters['id']!), period: int.tryParse(s.uri.queryParameters['period'] ?? '') ?? 1)),
      GoRoute(path: '/admin', builder: (_, __) => const AdminHome()),
      GoRoute(path: '/admin/payment', builder: (_, __) => const PaymentInfoPage()),
      GoRoute(path: '/admin/new-school', builder: (context, __) => NewSchoolPage(onCodes: () => context.pushReplacement('/admin/codes'))),
      GoRoute(path: '/admin/codes', builder: (_, __) => const RelayQueuePage()),
      GoRoute(path: '/admin/schools/:id', builder: (_, s) => AdminSchoolPage(schoolId: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/messages', builder: (_, __) => const MessagesPage()),
      GoRoute(path: '/billing', builder: (_, __) => const BillingPage()),
      GoRoute(path: '/parent', builder: (_, __) => const ParentShell()),
      GoRoute(path: '/parent/child/:id', builder: (_, s) => SchoolTheme(enrollmentId: int.parse(s.pathParameters['id']!), child: ChildPage(enrollmentId: int.parse(s.pathParameters['id']!), name: s.uri.queryParameters['name'] ?? ''))),
      GoRoute(path: '/parent/child/:id/timetable', builder: (_, s) => SchoolTheme(enrollmentId: int.parse(s.pathParameters['id']!), child: ChildTimetablePage(enrollmentId: int.parse(s.pathParameters['id']!), name: s.uri.queryParameters['name'] ?? ''))),
      GoRoute(path: '/parent/report/:id', builder: (_, s) => SchoolTheme(enrollmentId: int.parse(s.pathParameters['id']!), child: ReportCardPage(enrollmentId: int.parse(s.pathParameters['id']!), period: int.tryParse(s.uri.queryParameters['period'] ?? '') ?? 1, parent: true))),
      GoRoute(path: '/cancellations', builder: (_, __) => const CancelledCoursesPage()),
      GoRoute(path: '/reminders', builder: (_, __) => const RemindersPage()),
      GoRoute(path: '/subjects', builder: (_, __) => const SubjectsPage()),
      GoRoute(path: '/calendar', builder: (_, __) => const CalendarPage()),
      GoRoute(path: '/team', builder: (_, __) => const TeamPage()),
    ],
  );
});

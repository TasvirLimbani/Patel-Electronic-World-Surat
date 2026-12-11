import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/job.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/customers/screens/customer_details_screen.dart';
import '../../features/customers/screens/customer_form_screen.dart';
import '../../features/customers/screens/customers_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/jobs/screens/job_details_screen.dart';
import '../../features/jobs/screens/job_form_screen.dart';
import '../../features/jobs/screens/jobs_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../shared/animations/page_transitions.dart';
import '../../shared/navigation/home_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

int? _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '');

final routerProvider = Provider<GoRouter>((ref) {
  final authChanges = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => authChanges.value++);
  ref.onDispose(authChanges.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    debugLogDiagnostics: kDebugMode,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final signedIn = ref.read(authProvider) != null;
      final loc = state.matchedLocation;
      if (loc == '/') return null; // splash decides
      if (!signedIn && loc != '/login') return '/login';
      if (signedIn && loc == '/login') return '/dashboard';
      return null;
    },
    errorBuilder: (context, state) => const _NotFound(),
    routes: [
      GoRoute(path: '/', pageBuilder: (c, s) => fadePage(s, const SplashScreen())),
      GoRoute(path: '/login', pageBuilder: (c, s) => fadePage(s, const LoginScreen())),

      // Jobs sub-pages (full screen on mobile, beside the sidebar on desktop).
      GoRoute(
        path: '/jobs/new',
        pageBuilder: (c, s) => fadeSlidePage(s, const JobFormScreen()),
      ),
      GoRoute(
        path: '/jobs/:id',
        redirect: (c, s) => _id(s) == null ? '/jobs' : null,
        pageBuilder: (c, s) => fadeSlidePage(
          s,
          JobDetailsScreen(jobId: _id(s)!, initial: s.extra is Job ? s.extra as Job : null),
        ),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (c, s) => fadeSlidePage(s, JobFormScreen(jobId: _id(s))),
          ),
        ],
      ),

      // Customer sub-pages.
      GoRoute(
        path: '/customers/new',
        pageBuilder: (c, s) => fadeSlidePage(s, const CustomerFormScreen()),
      ),
      GoRoute(
        path: '/customers/:id',
        redirect: (c, s) => _id(s) == null ? '/customers' : null,
        pageBuilder: (c, s) => fadeSlidePage(s, CustomerDetailsScreen(customerId: _id(s)!)),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (c, s) => fadeSlidePage(s, CustomerFormScreen(customerId: _id(s))),
          ),
        ],
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/dashboard', builder: (c, s) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/jobs', builder: (c, s) => const JobsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/customers', builder: (c, s) => const CustomersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (c, s) => const SettingsScreen()),
          ]),
        ],
      ),
    ],
  );
});

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off_rounded, size: 48),
            const SizedBox(height: 12),
            const Text('Page not found'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/dashboard'),
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}

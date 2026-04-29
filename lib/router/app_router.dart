import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../ui/scope/app_state_scope.dart';
import '../ui/shell/app_scaffold.dart';
import '../ui/screens/finance/finance_root_screen.dart';
import '../ui/screens/calendar/calendar_screen.dart';
import '../ui/screens/home/home_screen.dart';
import '../ui/screens/quotes_home_screen.dart';
import '../ui/screens/settings/settings_screen.dart';
import '../ui/screens/settings/first_steps_screen.dart';
import '../ui/screens/settings/privacy_screen.dart';
import '../ui/screens/settings/notification_diagnostics_screen.dart';
import '../ui/screens/tasks/task_edit_screen.dart';
import '../ui/screens/tasks/task_list_screen.dart';

class AppRouter {
  AppRouter(this.appState);

  final AppState appState;
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  late final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(
        path: '/finance/salary',
        redirect: (context, state) => '/finance',
      ),
      GoRoute(
        path: '/finance/deposit',
        redirect: (context, state) => '/finance',
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppStateScope(
            notifier: appState,
            child: AppScaffold(
              appState: appState,
              navigationShell: navigationShell,
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'motivation',
                    builder: (context, state) => const QuotesHomeScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tasks',
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) {
                  final extra = state.extra;
                  DateTime? initial;
                  if (extra is DateTime) {
                    initial = DateTime(extra.year, extra.month);
                  }
                  return CalendarScreen(
                    key: initial != null
                        ? ValueKey('cal-open-${initial.year}-${initial.month}')
                        : null,
                    initialMonth: initial,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/finance',
                builder: (context, state) => const FinanceRootScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings/privacy',
        builder: (context, state) =>
            AppStateScope(notifier: appState, child: const PrivacyScreen()),
      ),
      GoRoute(
        path: '/settings/privacy/documents',
        builder: (context, state) => AppStateScope(
          notifier: appState,
          child: const PrivacyDocumentsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/notifications',
        builder: (context, state) => AppStateScope(
          notifier: appState,
          child: const NotificationDiagnosticsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/first-steps',
        builder: (context, state) =>
            AppStateScope(notifier: appState, child: const FirstStepsScreen()),
      ),
      GoRoute(
        path: '/tasks/edit',
        builder: (context, state) {
          final kindParam = state.uri.queryParameters['kind'];
          final kind = TaskKindX.tryParse(kindParam) ?? TaskKind.daily;
          final taskId = state.uri.queryParameters['id'];
          return AppStateScope(
            notifier: appState,
            child: TaskEditScreen(kind: kind, taskId: taskId),
          );
        },
      ),
      // Backward-compatible route (old deep links).
      GoRoute(
        path: '/tasks/:kind/edit',
        redirect: (context, state) {
          final kind = state.pathParameters['kind'];
          final id = state.uri.queryParameters['id'];
          final qp = <String, String>{
            'kind': kind ?? 'daily',
            ...?id == null ? null : {'id': id},
          };
          return Uri(path: '/tasks/edit', queryParameters: qp).toString();
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('todoLife')),
      body: Center(child: Text(state.error?.toString() ?? 'Unknown error')),
    ),
  );
}

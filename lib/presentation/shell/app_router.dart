import 'package:go_router/go_router.dart';

import '../screens/ai_add/ai_add_screen.dart';
import '../screens/ai_add/ai_receipt_screen.dart';
import '../screens/ai_add/ai_text_screen.dart';
import '../screens/ai_add/ai_voice_screen.dart';
import '../screens/ai_add/camera_capture_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/expense_form/expense_form_screen.dart';
import '../screens/expenses/expenses_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/stats/stats_screen.dart';
import 'home_shell.dart';

/// The single navigation source of truth.
///
/// The four main tabs live inside a [StatefulShellRoute] so their scroll
/// positions and states survive tab switches. Everything else (AI flows, the
/// expense form, camera) is pushed on top of the shell.
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          HomeShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const DashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/expenses',
              builder: (context, state) => const ExpensesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/stats',
              builder: (context, state) => const StatsScreen(),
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
      path: '/ai',
      builder: (context, state) => const AiAddScreen(),
    ),
    GoRoute(
      path: '/ai/text',
      builder: (context, state) => const AiTextScreen(),
    ),
    GoRoute(
      path: '/ai/voice',
      builder: (context, state) => const AiVoiceScreen(),
    ),
    GoRoute(
      path: '/ai/receipt',
      builder: (context, state) => const AiReceiptScreen(),
    ),
    GoRoute(
      path: '/ai/receipt/camera',
      builder: (context, state) => const CameraCaptureScreen(),
    ),
    GoRoute(
      path: '/expense/form',
      builder: (context, state) {
        final args = state.extra;
        if (args is ExpenseFormArgs) {
          return ExpenseFormScreen(args: args);
        }
        return const ExpenseFormScreen(args: ExpenseFormArgs());
      },
    ),
  ],
);

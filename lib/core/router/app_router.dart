import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/journal/presentation/journal_screen.dart';
import '../../features/onboarding/presentation/setup_guide_screen.dart';
import '../../features/settings/data/preferences_repository.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/privacy_info_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/suggestions/presentation/suggestions_screen.dart';
import 'app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final hasCompletedSetup = ref.read(userPreferencesProvider).hasCompletedSetup;
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: hasCompletedSetup ? '/home' : '/setup',
    routes: [
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/setup',
        builder: (context, state) {
          final isReplay = state.uri.queryParameters['replay'] == 'true';
          return SetupGuideScreen(isReplay: isReplay);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journal',
                builder: (context, state) => const JournalScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ideas',
                builder: (context, state) => const SuggestionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const AnalyticsScreen(),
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
        parentNavigatorKey: _rootNavigatorKey,
        path: '/entry/:dateKey',
        builder: (context, state) {
          final dateKey = state.pathParameters['dateKey'];
          return JournalScreen(
            initialDateKey: dateKey,
            isStandalonePage: true,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/settings/privacy',
        builder: (context, state) => const PrivacyInfoScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/settings/about',
        builder: (context, state) => const AboutScreen(),
      ),
    ],
  );
});

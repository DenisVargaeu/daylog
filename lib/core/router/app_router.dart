import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/breathing/presentation/breathing_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/journal/presentation/journal_screen.dart';
import '../../features/medications/presentation/medications_screen.dart';
import '../../features/modules/presentation/modules_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/onboarding/presentation/setup_guide_screen.dart';
import '../../features/pulse/presentation/pulse_screen.dart';
import '../../features/settings/data/preferences_repository.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/privacy_info_screen.dart';
import '../../features/screen_time/presentation/screen_time_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/steps/presentation/steps_screen.dart';
import '../../features/suggestions/presentation/suggestions_screen.dart';
import '../../shared/widgets/expressive_transitions.dart';
import '../motion/daylog_motion.dart';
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
        pageBuilder: (context, state) {
          final isReplay = state.uri.queryParameters['replay'] == 'true';
          return buildExpressiveSlidePage(
            key: state.pageKey,
            style: DaylogPageTransitionStyle.modalVertical,
            child: SetupGuideScreen(isReplay: isReplay),
          );
        },
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          // 0: Home (left 1)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          // 1: History (left 2)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          // 2: Add to journal (center prominent + circle)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journal',
                builder: (context, state) => const JournalScreen(),
              ),
            ],
          ),
          // 3: Analytics (right 1)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
          // 4: More (right 2)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'ideas',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const SuggestionsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'medications',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const MedicationsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'steps',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const StepsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'screen-time',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const ScreenTimeScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'pulse',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const PulseScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'breathing',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const BreathingScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'modules',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const ModulesScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'settings',
                    pageBuilder: (context, state) => buildExpressiveSlidePage(
                      key: state.pageKey,
                      child: const SettingsScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Legacy / deep-link redirects (e.g. Android Home Widgets & Notifications)
      GoRoute(
        path: '/more/history',
        redirect: (context, state) => '/history',
      ),
      GoRoute(
        path: '/ideas',
        redirect: (context, state) => '/more/ideas',
      ),
      GoRoute(
        path: '/medications',
        redirect: (context, state) => '/more/medications',
      ),
      GoRoute(
        path: '/steps',
        redirect: (context, state) => '/more/steps',
      ),
      GoRoute(
        path: '/screen-time',
        redirect: (context, state) => '/more/screen-time',
      ),
      GoRoute(
        path: '/pulse',
        redirect: (context, state) => '/more/pulse',
      ),
      GoRoute(
        path: '/breathing',
        redirect: (context, state) => '/more/breathing',
      ),
      GoRoute(
        path: '/modules',
        redirect: (context, state) => '/more/modules',
      ),
      GoRoute(
        path: '/settings',
        redirect: (context, state) => '/more/settings',
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/entry/:dateKey',
        pageBuilder: (context, state) {
          final dateKey = state.pathParameters['dateKey'];
          return buildExpressiveSlidePage(
            key: state.pageKey,
            style: DaylogPageTransitionStyle.modalVertical,
            child: JournalScreen(
              initialDateKey: dateKey,
              isStandalonePage: true,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/settings/privacy',
        pageBuilder: (context, state) => buildExpressiveSlidePage(
          key: state.pageKey,
          style: DaylogPageTransitionStyle.fadeScale,
          child: const PrivacyInfoScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/settings/about',
        pageBuilder: (context, state) => buildExpressiveSlidePage(
          key: state.pageKey,
          style: DaylogPageTransitionStyle.fadeScale,
          child: const AboutScreen(),
        ),
      ),
    ],
  );
});

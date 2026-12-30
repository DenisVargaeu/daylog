import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/l10n/app_localizations.dart';
import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/analytics/presentation/weight_goal_sync_gate.dart';
import '../features/medications/presentation/medication_reminder_sync_gate.dart';
import '../features/modules/presentation/module_import_gate.dart';
import '../features/screen_time/presentation/screen_time_sync_gate.dart';
import '../features/security/presentation/app_lock_screen.dart';
import '../features/settings/data/preferences_repository.dart';
import '../features/steps/presentation/step_counter_sync_gate.dart';
import '../features/widget/presentation/home_widget_sync_gate.dart';
import '../shared/models/user_preferences.dart';
import '../shared/widgets/expressive_loading_screen.dart';

/// Root widget wiring Material 3 Expressive themes, Android Monet dynamic color,
/// localization (EN / SK / DE), GoRouter navigation, and the launch screen.
class DaylogApp extends ConsumerWidget {
  const DaylogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final router = ref.watch(appRouterProvider);

    Intl.defaultLocale = prefs.language.code;

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightTheme = AppTheme.build(
          brightness: Brightness.light,
          dynamicScheme: prefs.useDynamicColor ? lightDynamic : null,
          colorTheme: prefs.colorTheme,
          cornerStyle: prefs.cornerStyle,
          layoutDensity: prefs.layoutDensity,
          highContrastBorders: prefs.highContrastBorders,
        );
        final darkTheme = AppTheme.build(
          brightness: Brightness.dark,
          dynamicScheme: prefs.useDynamicColor ? darkDynamic : null,
          colorTheme: prefs.colorTheme,
          amoledDark: prefs.amoledDark,
          cornerStyle: prefs.cornerStyle,
          layoutDensity: prefs.layoutDensity,
          highContrastBorders: prefs.highContrastBorders,
        );

        return MaterialApp.router(
          title: 'Daylog',
          debugShowCheckedModeBanner: false,
          locale: prefs.language.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: prefs.themeMode,
          routerConfig: router,
          builder: (context, child) {
            final wrapped = DaylogLaunchOverlay(
              child: AppLockGate(
                child: HomeWidgetSyncGate(
                  child: MedicationReminderSyncGate(
                    child: WeightGoalSyncGate(
                      child: StepCounterSyncGate(
                        child: ScreenTimeSyncGate(
                          child: ModuleImportGate(
                            child: child ?? const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            if (prefs.textScale == AppTextScale.normal) return wrapped;
            final mq = MediaQuery.of(context);
            final combinedScale =
                (mq.textScaler.scale(1.0) * prefs.textScale.factor)
                    .clamp(0.85, 1.6);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(combinedScale)),
              child: wrapped,
            );
          },
        );
      },
    );
  }
}

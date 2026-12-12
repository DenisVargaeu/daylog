import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/data/preferences_repository.dart';
import '../shared/widgets/expressive_loading_screen.dart';

/// Root widget wiring Material 3 Expressive themes, Android Monet dynamic color,
/// GoRouter navigation, and the expressive startup loading screen.
class DaylogApp extends ConsumerWidget {
  const DaylogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final router = ref.watch(appRouterProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightTheme = AppTheme.build(
          brightness: Brightness.light,
          dynamicScheme: prefs.useDynamicColor ? lightDynamic : null,
        );
        final darkTheme = AppTheme.build(
          brightness: Brightness.dark,
          dynamicScheme: prefs.useDynamicColor ? darkDynamic : null,
        );

        return MaterialApp.router(
          title: 'Daylog',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: prefs.themeMode,
          routerConfig: router,
          builder: (context, child) => DaylogLaunchOverlay(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

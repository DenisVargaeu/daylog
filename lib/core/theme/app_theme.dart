import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/models/user_preferences.dart';
import 'app_shapes.dart';
import 'app_typography.dart';

/// Theme extension carrying user-configurable Material 3 visual style tokens
/// (corner roundness, outline contrast, and density) across every screen.
@immutable
class DaylogVisualStyle extends ThemeExtension<DaylogVisualStyle> {
  const DaylogVisualStyle({
    this.containerRadius = 18.0,
    this.inputRadius = 16.0,
    this.highContrastBorders = false,
    this.compactDensity = false,
  });

  final double containerRadius;
  final double inputRadius;
  final bool highContrastBorders;
  final bool compactDensity;

  BorderRadius get containerBorderRadius =>
      BorderRadius.circular(containerRadius);

  BorderRadius get inputBorderRadius => BorderRadius.circular(inputRadius);

  static DaylogVisualStyle of(BuildContext context) {
    return Theme.of(context).extension<DaylogVisualStyle>() ??
        const DaylogVisualStyle();
  }

  @override
  DaylogVisualStyle copyWith({
    double? containerRadius,
    double? inputRadius,
    bool? highContrastBorders,
    bool? compactDensity,
  }) {
    return DaylogVisualStyle(
      containerRadius: containerRadius ?? this.containerRadius,
      inputRadius: inputRadius ?? this.inputRadius,
      highContrastBorders: highContrastBorders ?? this.highContrastBorders,
      compactDensity: compactDensity ?? this.compactDensity,
    );
  }

  @override
  DaylogVisualStyle lerp(covariant DaylogVisualStyle? other, double t) {
    if (other == null) return this;
    return DaylogVisualStyle(
      containerRadius:
          lerpDouble(containerRadius, other.containerRadius, t) ?? 18.0,
      inputRadius: lerpDouble(inputRadius, other.inputRadius, t) ?? 16.0,
      highContrastBorders:
          t < 0.5 ? highContrastBorders : other.highContrastBorders,
      compactDensity: t < 0.5 ? compactDensity : other.compactDensity,
    );
  }
}

/// Builds the Material 3 Expressive light and dark themes for Daylog.
///
/// Supports Android Monet dynamic color palettes, 8 curated custom palettes,
/// AMOLED pure-black dark mode surfaces, corner styles, layout density, and
/// crisp high-contrast outlines.
abstract final class AppTheme {
  /// Default calm botanical forest seed color.
  static const Color fallbackSeedColor = Color(0xFF2B6A58);

  static ThemeData build({
    required Brightness brightness,
    ColorScheme? dynamicScheme,
    AppColorTheme colorTheme = AppColorTheme.forest,
    bool amoledDark = false,
    AppCornerStyle cornerStyle = AppCornerStyle.rounded,
    AppLayoutDensity layoutDensity = AppLayoutDensity.comfortable,
    bool highContrastBorders = false,
  }) {
    final baseScheme = dynamicScheme != null
        ? _refineDynamicScheme(dynamicScheme, brightness)
        : ColorScheme.fromSeed(
            seedColor: colorTheme.seedColor,
            brightness: brightness,
            dynamicSchemeVariant: colorTheme == AppColorTheme.slate
                ? DynamicSchemeVariant.neutral
                : DynamicSchemeVariant.tonalSpot,
          );

    final isDark = brightness == Brightness.dark;
    final colorScheme = (isDark && amoledDark)
        ? baseScheme.copyWith(
            surface: const Color(0xFF000000),
            surfaceContainerLowest: const Color(0xFF000000),
            surfaceContainerLow: const Color(0xFF0C0F0E),
            surfaceContainer: const Color(0xFF121614),
            surfaceContainerHigh: const Color(0xFF191F1C),
            surfaceContainerHighest: const Color(0xFF222926),
          )
        : baseScheme;

    final isCompact = layoutDensity == AppLayoutDensity.compact;
    final visualStyle = DaylogVisualStyle(
      containerRadius: cornerStyle.containerRadius,
      inputRadius: cornerStyle.inputRadius,
      highContrastBorders: highContrastBorders,
      compactDensity: isCompact,
    );
    final outlineAlpha = highContrastBorders ? 0.68 : 0.30;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      visualDensity: isCompact ? VisualDensity.compact : VisualDensity.standard,
    );

    final textTheme = AppTypography.buildTextTheme(base.textTheme, colorScheme);
    final inputBorderRadius = BorderRadius.circular(cornerStyle.inputRadius);
    final containerBorderRadius =
        BorderRadius.circular(cornerStyle.containerRadius);

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[visualStyle],
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: colorScheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
              color: colorScheme.onSecondaryContainer,
              size: 24,
            );
          }
          return IconThemeData(
            color: colorScheme.onSurfaceVariant,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color:
                selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(
          color: colorScheme.onSecondaryContainer,
        ),
        unselectedIconTheme: IconThemeData(
          color: colorScheme.onSurfaceVariant,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          shape: const StadiumBorder(),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(
              alpha: highContrastBorders ? 0.85 : 0.5,
            ),
            width: highContrastBorders ? 1.4 : 1.0,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 40),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.fabRadius),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStatePropertyAll(
            BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.secondaryContainer;
            }
            return colorScheme.surfaceContainerLow;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onSecondaryContainer;
            }
            return colorScheme.onSurfaceVariant;
          }),
        ),
      ),
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: colorScheme.surfaceContainerLow,
        selectedColor: colorScheme.secondaryContainer,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 10,
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.14),
        valueIndicatorColor: colorScheme.primary,
        valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(
          alpha: isDark ? 0.45 : 0.55,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: isCompact ? 12 : 16,
        ),
        border: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: highContrastBorders
              ? BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                )
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: highContrastBorders
              ? BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                )
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerStyle.inputRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            (cornerStyle.containerRadius + 6).clamp(16.0, 30.0),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(
              (cornerStyle.containerRadius + 8).clamp(18.0, 32.0),
            ),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: outlineAlpha),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: isCompact ? 0 : 4,
        ),
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: containerBorderRadius,
          side: highContrastBorders
              ? BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.72),
                  width: 1,
                )
              : BorderSide.none,
        ),
      ),
    );
  }

  /// Ensures dynamic schemes generated by Android Monet include complete
  /// Material 3 tonal surface container tokens cleanly.
  static ColorScheme _refineDynamicScheme(
    ColorScheme dynamicScheme,
    Brightness brightness,
  ) {
    final fallback = ColorScheme.fromSeed(
      seedColor: dynamicScheme.primary,
      brightness: brightness,
    );
    return fallback.copyWith(
      primary: dynamicScheme.primary,
      onPrimary: dynamicScheme.onPrimary,
      primaryContainer: dynamicScheme.primaryContainer,
      onPrimaryContainer: dynamicScheme.onPrimaryContainer,
      secondary: dynamicScheme.secondary,
      onSecondary: dynamicScheme.onSecondary,
      secondaryContainer: dynamicScheme.secondaryContainer,
      onSecondaryContainer: dynamicScheme.onSecondaryContainer,
      tertiary: dynamicScheme.tertiary,
      onTertiary: dynamicScheme.onTertiary,
      tertiaryContainer: dynamicScheme.tertiaryContainer,
      onTertiaryContainer: dynamicScheme.onTertiaryContainer,
      error: dynamicScheme.error,
      onError: dynamicScheme.onError,
      errorContainer: dynamicScheme.errorContainer,
      onErrorContainer: dynamicScheme.onErrorContainer,
    );
  }
}

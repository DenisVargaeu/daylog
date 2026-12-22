import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../shared/models/user_preferences.dart';
import '../data/preferences_repository.dart';

/// Tactile Material 3 Expressive 4×2 grid of 8 handcrafted two-tone color swatches.
///
/// Tapping any swatch immediately switches to that custom palette (and turns
/// off Monet dynamic color automatically so the chosen color applies right away).
class ThemePalettePicker extends StatelessWidget {
  const ThemePalettePicker({
    super.key,
    required this.selectedTheme,
    required this.isDynamicColorActive,
    required this.onSelectTheme,
  });

  final AppColorTheme selectedTheme;
  final bool isDynamicColorActive;
  final ValueChanged<AppColorTheme> onSelectTheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    const palettes = AppColorTheme.values;
    const perRow = 4;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var start = 0; start < palettes.length; start += perRow) ...[
          if (start > 0) const SizedBox(height: 6),
          Row(
            children: [
              for (var i = start; i < start + perRow; i++)
                Expanded(
                  child: i < palettes.length
                      ? _PaletteSwatchItem(
                          palette: palettes[i],
                          label: l10n.colorThemeLabel(palettes[i]),
                          selected: !isDynamicColorActive &&
                              selectedTheme == palettes[i],
                          ringColor: scheme.primary,
                          labelStyle: theme.textTheme.labelSmall,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelectTheme(palettes[i]);
                          },
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PaletteSwatchItem extends StatelessWidget {
  const _PaletteSwatchItem({
    required this.palette,
    required this.label,
    required this.selected,
    required this.ringColor,
    required this.labelStyle,
    required this.onTap,
  });

  final AppColorTheme palette;
  final String label;
  final bool selected;
  final Color ringColor;
  final TextStyle? labelStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? palette.seedColor.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? ringColor
                        : scheme.outlineVariant.withValues(alpha: 0.55),
                    width: selected ? 2.5 : 1.2,
                  ),
                ),
                child: CustomPaint(
                  size: const Size(38, 38),
                  painter: _TwoToneSwatchPainter(
                    primaryColor: palette.seedColor,
                    accentColor: palette.accentPreviewColor,
                  ),
                  child: selected
                      ? Center(
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: palette.seedColor,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: labelStyle?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints a crisp circular two-tone Material 3 color swatch with guaranteed
/// full-area fill (never collapsing to zero width inside flex layouts).
class _TwoToneSwatchPainter extends CustomPainter {
  const _TwoToneSwatchPainter({
    required this.primaryColor,
    required this.accentColor,
  });

  final Color primaryColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final primaryPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final accentPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Upper-left half: seed primary color
    canvas.drawCircle(center, radius, primaryPaint);

    // Lower-right diagonal half: bright accent tone
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final diagonalHalf = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(diagonalHalf, accentPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TwoToneSwatchPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Compact modal bottom sheet allowing users to switch Light/Dark/System mode,
/// custom color themes, Monet dynamic color, or AMOLED pure black right from Home.
class ThemeQuickPickerSheet extends ConsumerWidget {
  const ThemeQuickPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ThemeQuickPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final prefsNotifier = ref.read(userPreferencesProvider.notifier);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.palette_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('theme_quick_title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.t('theme_quick_sub'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto_rounded, size: 18),
                  label: Text(l10n.t('theme_system')),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined, size: 18),
                  label: Text(l10n.t('theme_light')),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined, size: 18),
                  label: Text(l10n.t('theme_dark')),
                ),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                prefsNotifier.setThemeMode(s.first);
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.t('settings_color_palette'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ThemePalettePicker(
            selectedTheme: prefs.colorTheme,
            isDynamicColorActive: prefs.useDynamicColor,
            onSelectTheme: prefsNotifier.selectColorTheme,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            secondary: Icon(Icons.auto_awesome_rounded, color: scheme.primary),
            title: Text(l10n.t('settings_dynamic_color')),
            subtitle: Text(l10n.t('settings_dynamic_color_sub')),
            value: prefs.useDynamicColor,
            onChanged: prefsNotifier.setUseDynamicColor,
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            secondary: Icon(Icons.contrast_rounded, color: scheme.primary),
            title: Text(l10n.t('settings_amoled_dark')),
            subtitle: Text(l10n.t('settings_amoled_dark_sub')),
            value: prefs.amoledDark,
            onChanged: prefsNotifier.setAmoledDark,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.t('appearance_corner_style'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppCornerStyle>(
              showSelectedIcon: false,
              segments: [
                for (final style in AppCornerStyle.values)
                  ButtonSegment(
                    value: style,
                    label: Text(l10n.cornerStyleLabel(style)),
                  ),
              ],
              selected: {prefs.cornerStyle},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                prefsNotifier.setCornerStyle(s.first);
              },
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.t('appearance_text_size'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppTextScale>(
              showSelectedIcon: false,
              segments: [
                for (final scale in AppTextScale.values)
                  ButtonSegment(
                    value: scale,
                    label: Text(l10n.textScaleLabel(scale)),
                  ),
              ],
              selected: {prefs.textScale},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                prefsNotifier.setTextScale(s.first);
              },
            ),
          ),
        ],
      ),
    );
  }
}

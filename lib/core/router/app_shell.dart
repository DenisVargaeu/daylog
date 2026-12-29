import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/daylog_logo.dart';
import '../../shared/widgets/daylog_motion_widgets.dart';
import '../l10n/app_localizations.dart';
import '../motion/daylog_motion.dart';
import '../theme/app_theme.dart';

typedef _NavDestination = ({
  int branchIndex,
  String labelKey,
  IconData icon,
  IconData selectedIcon,
  bool isCenterAction,
});

/// Responsive Material 3 Expressive navigation shell featuring a balanced
/// 5-slot bottom bar with a prominent circular center `+` button
/// ("Add to journal") flanked by Home & History on the left and Analytics &
/// More on the right.
///
/// Switches to a [NavigationRail] with centered content on tablets & foldables.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<_NavDestination> _destinations = [
    (
      branchIndex: 0,
      labelKey: 'nav_home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      isCenterAction: false,
    ),
    (
      branchIndex: 1,
      labelKey: 'nav_history',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      isCenterAction: false,
    ),
    (
      branchIndex: 2,
      labelKey: 'nav_add_journal',
      icon: Icons.add_rounded,
      selectedIcon: Icons.add_rounded,
      isCenterAction: true,
    ),
    (
      branchIndex: 3,
      labelKey: 'nav_analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      isCenterAction: false,
    ),
    (
      branchIndex: 4,
      labelKey: 'nav_more',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
      isCenterAction: false,
    ),
  ];

  void _onSelectBranch(int branchIndex, {bool isCenter = false}) {
    if (isCenter) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _destinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final safeSelectedIndex = activeIndex >= 0 ? activeIndex : 0;

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;

    if (useRail) {
      final scheme = Theme.of(context).colorScheme;
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: safeSelectedIndex,
                onDestinationSelected: (idx) => _onSelectBranch(
                  _destinations[idx].branchIndex,
                  isCenter: _destinations[idx].isCenterAction,
                ),
                labelType: NavigationRailLabelType.all,
                groupAlignment: -0.85,
                leading: const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 8),
                  child: DaylogLogo(size: 36, useThemeColors: true),
                ),
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: d.isCenterAction
                          ? Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.add_rounded,
                                color: scheme.onPrimary,
                                size: 24,
                              ),
                            )
                          : Icon(d.icon),
                      selectedIcon: d.isCenterAction
                          ? Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.add_rounded,
                                color: scheme.onPrimary,
                                size: 24,
                              ),
                            )
                          : Icon(d.selectedIcon),
                      label: Text(context.l10n.t(d.labelKey)),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: navigationShell,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _FloatingBottomDock(
        selectedIndex: safeSelectedIndex,
        onSelect: (idx) => _onSelectBranch(
          _destinations[idx].branchIndex,
          isCenter: _destinations[idx].isCenterAction,
        ),
        destinations: _destinations,
      ),
    );
  }
}

class _FloatingBottomDock extends StatelessWidget {
  const _FloatingBottomDock({
    required this.selectedIndex,
    required this.onSelect,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<_NavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visualStyle = DaylogVisualStyle.of(context);
    final dockRadius = BorderRadius.circular(
      (visualStyle.containerRadius + 6).clamp(16.0, 28.0),
    );
    final borderColor = scheme.outlineVariant.withValues(
      alpha: visualStyle.highContrastBorders ? 0.68 : 0.35,
    );
    final verticalPad = visualStyle.compactDensity ? 4.0 : 6.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Material(
              color: scheme.surfaceContainer,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: dockRadius,
                side: BorderSide(
                  color: borderColor,
                  width: visualStyle.highContrastBorders ? 1.3 : 1.0,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: verticalPad,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < destinations.length; i++)
                      Expanded(
                        flex: destinations[i].isCenterAction ? 13 : 10,
                        child: destinations[i].isCenterAction
                            ? _CenterAddJournalDockItem(
                                label: context.l10n.t(destinations[i].labelKey),
                                selected: i == selectedIndex,
                                onTap: () => onSelect(i),
                              )
                            : _NavDockItem(
                                label: context.l10n.t(destinations[i].labelKey),
                                icon: destinations[i].icon,
                                selectedIcon: destinations[i].selectedIcon,
                                selected: i == selectedIndex,
                                onTap: () => onSelect(i),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterAddJournalDockItem extends StatelessWidget {
  const _CenterAddJournalDockItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.standard,
    );

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: DaylogSpringPress(
        onTap: onTap,
        pressedScale: DaylogMotion.pressScaleOrb,
        enableHaptics: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: DaylogMotion.springFluid,
                width: selected ? 44 : 42,
                height: selected ? 44 : 42,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  border: selected
                      ? Border.all(
                          color: scheme.primaryContainer,
                          width: 3,
                        )
                      : null,
                ),
                child: AnimatedRotation(
                  turns: selected ? 0.125 : 0.0,
                  duration: duration,
                  curve: DaylogMotion.springFluid,
                  child: Icon(
                    Icons.add_rounded,
                    size: 25,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    color: selected ? scheme.primary : scheme.onSurface,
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

class _NavDockItem extends StatelessWidget {
  const _NavDockItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = DaylogMotion.resolveDuration(
      context,
      DaylogMotion.standard,
    );

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: DaylogSpringPress(
        onTap: onTap,
        pressedScale: 0.92,
        enableHaptics: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: DaylogMotion.springFluid,
                width: selected ? 52 : 34,
                height: 30,
                decoration: BoxDecoration(
                  color:
                      selected ? scheme.secondaryContainer : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: AnimatedScale(
                  scale: selected ? 1.05 : 1.0,
                  duration: duration,
                  curve: DaylogMotion.springPop,
                  child: Icon(
                    selected ? selectedIcon : icon,
                    size: 22,
                    color: selected
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: DaylogMotion.emphasizedDecelerate,
                  style: (theme.textTheme.labelSmall ?? const TextStyle())
                      .copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color:
                        selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                  child: Text(label, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

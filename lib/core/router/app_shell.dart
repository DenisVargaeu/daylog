import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/data/preferences_repository.dart';
import '../../shared/models/user_preferences.dart';
import '../../shared/widgets/daylog_logo.dart';
import '../l10n/app_localizations.dart';

typedef _NavDestination = ({
  int branchIndex,
  String labelKey,
  IconData icon,
  IconData selectedIcon,
});

/// Responsive Material 3 Expressive navigation shell.
///
/// Uses a floating Material 3 Expressive pill navigation dock on compact
/// Android screens and switches to a [NavigationRail] with centered content on
/// tablets and foldables. Dynamically hides the `Ideas` destination when
/// activity suggestions are turned off in Settings.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const int _ideasBranchIndex = 2;

  static const List<_NavDestination> _allDestinations = [
    (
      branchIndex: 0,
      labelKey: 'nav_home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      branchIndex: 1,
      labelKey: 'nav_journal',
      icon: Icons.edit_note_outlined,
      selectedIcon: Icons.edit_note_rounded,
    ),
    (
      branchIndex: _ideasBranchIndex,
      labelKey: 'nav_ideas',
      icon: Icons.bolt_outlined,
      selectedIcon: Icons.bolt_rounded,
    ),
    (
      branchIndex: 3,
      labelKey: 'nav_history',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    (
      branchIndex: 4,
      labelKey: 'nav_analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    (
      branchIndex: 5,
      labelKey: 'nav_settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  void _onSelectBranch(int branchIndex) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider);
    final showIdeas = prefs.suggestionMode != ActivitySuggestionMode.off;

    // If the user disables Ideas while currently on the Ideas tab, return Home cleanly.
    if (!showIdeas && navigationShell.currentIndex == _ideasBranchIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigationShell.goBranch(0);
      });
    }

    final visibleDestinations = [
      for (final d in _allDestinations)
        if (showIdeas || d.branchIndex != _ideasBranchIndex) d,
    ];

    final activeVisibleIndex = visibleDestinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final safeSelectedIndex = activeVisibleIndex >= 0 ? activeVisibleIndex : 0;

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;

    if (useRail) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: safeSelectedIndex,
                onDestinationSelected: (idx) =>
                    _onSelectBranch(visibleDestinations[idx].branchIndex),
                labelType: NavigationRailLabelType.all,
                groupAlignment: -0.85,
                leading: const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 8),
                  child: DaylogLogo(size: 36, useThemeColors: true),
                ),
                destinations: [
                  for (final d in visibleDestinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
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
      bottomNavigationBar: _ExpressiveFloatingNavBar(
        selectedIndex: safeSelectedIndex,
        onSelect: (idx) =>
            _onSelectBranch(visibleDestinations[idx].branchIndex),
        destinations: visibleDestinations,
      ),
    );
  }
}

class _ExpressiveFloatingNavBar extends StatelessWidget {
  const _ExpressiveFloatingNavBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<_NavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: Material(
          color: scheme.surfaceContainerHigh,
          elevation: 3,
          shadowColor: scheme.shadow.withValues(alpha: 0.16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Expanded(
                    child: _NavDockItem(
                      label: context.l10n.t(destinations[i].labelKey),
                      icon: destinations[i].icon,
                      selectedIcon: destinations[i].selectedIcon,
                      selected: i == selectedIndex,
                      compact: destinations.length > 5,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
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
    required this.compact,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: selected ? (compact ? 44 : 54) : 34,
                height: 30,
                decoration: BoxDecoration(
                  color:
                      selected ? scheme.secondaryContainer : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  size: compact ? 21 : 22,
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color:
                        selected ? scheme.onSurface : scheme.onSurfaceVariant,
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

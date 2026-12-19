import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/daylog_logo.dart';
import '../l10n/app_localizations.dart';

typedef _NavDestination = ({
  int branchIndex,
  String labelKey,
  IconData icon,
  IconData selectedIcon,
});

/// Responsive Material 3 Expressive navigation shell with 4 spacious top-level
/// destinations: Home, Journal, Analytics, and More.
///
/// Uses a clean flat bottom navigation bar on phones and switches to a
/// [NavigationRail] with centered content on tablets and foldables.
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
    ),
    (
      branchIndex: 1,
      labelKey: 'nav_journal',
      icon: Icons.edit_note_outlined,
      selectedIcon: Icons.edit_note_rounded,
    ),
    (
      branchIndex: 2,
      labelKey: 'nav_analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    (
      branchIndex: 3,
      labelKey: 'nav_more',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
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
  Widget build(BuildContext context) {
    final activeIndex = _destinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final safeSelectedIndex = activeIndex >= 0 ? activeIndex : 0;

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
                    _onSelectBranch(_destinations[idx].branchIndex),
                labelType: NavigationRailLabelType.all,
                groupAlignment: -0.85,
                leading: const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 8),
                  child: DaylogLogo(size: 36, useThemeColors: true),
                ),
                destinations: [
                  for (final d in _destinations)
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
      bottomNavigationBar: _ExpressiveBottomNavBar(
        selectedIndex: safeSelectedIndex,
        onSelect: (idx) => _onSelectBranch(_destinations[idx].branchIndex),
        destinations: _destinations,
      ),
    );
  }
}

class _ExpressiveBottomNavBar extends StatelessWidget {
  const _ExpressiveBottomNavBar({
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _NavDockItem(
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

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: selected ? 60 : 36,
                height: 32,
                decoration: BoxDecoration(
                  color:
                      selected ? scheme.secondaryContainer : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  size: 22,
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

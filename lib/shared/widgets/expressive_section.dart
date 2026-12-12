import 'package:flutter/material.dart';

import '../../core/theme/app_shapes.dart';

/// Section header styled with clean Material 3 Expressive hierarchy.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 22, 4, 10),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Consistent tinted icon badge used across section headers and list rows.
class ExpressiveIconBadge extends StatelessWidget {
  const ExpressiveIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 38,
    this.iconSize = 20,
    this.radius = 12,
  });

  final IconData icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color:
            backgroundColor ?? scheme.primaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: foregroundColor ?? scheme.onPrimaryContainer,
      ),
    );
  }
}

/// Android 16 expressive grouped surface list: outer rows have rounded 22dp
/// outer corners, while adjacent inner rows use tight 6dp corners with a 3dp gap.
class ExpressiveGroup extends StatelessWidget {
  const ExpressiveGroup({
    super.key,
    required this.children,
    this.surfaceColor,
  });

  final List<Widget> children;
  final Color? surfaceColor;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final fill = surfaceColor ?? scheme.surfaceContainerLow;
    final borderColor = scheme.outlineVariant.withValues(alpha: 0.28);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: AppShapes.groupedItemRadius(i, children.length),
              side: BorderSide(color: borderColor, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: children[i],
          ),
          if (i < children.length - 1) const SizedBox(height: 4),
        ],
      ],
    );
  }
}

/// Single clean surface container with expressive rounded corners and subtle
/// hairline definition for effortless visual separation in light & dark themes.
class ExpressiveSurface extends StatelessWidget {
  const ExpressiveSurface({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppShapes.containerRadius,
    this.onTap,
    this.showBorder = true,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(radius);

    return Material(
      color: color ?? scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: showBorder
            ? BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.28),
                width: 1,
              )
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: borderRadius,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );
  }
}

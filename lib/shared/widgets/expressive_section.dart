import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Clean flat hairline divider used to separate canvas-level sections instead
/// of wrapping every block inside a boxed card.
class FlatSectionDivider extends StatelessWidget {
  const FlatSectionDivider({
    super.key,
    this.height = 24,
    this.indent = 0,
    this.endIndent = 0,
  });

  final double height;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    final style = DaylogVisualStyle.of(context);
    return Divider(
      height: height,
      thickness: 1,
      indent: indent,
      endIndent: endIndent,
      color: Theme.of(context).colorScheme.outlineVariant.withValues(
            alpha: style.highContrastBorders ? 0.55 : 0.28,
          ),
    );
  }
}

/// Editorial flat section header with crisp uppercase-feel typography and
/// zero boxed clutter.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(0, 22, 0, 8),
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
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.35,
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

/// Minimal flat icon accent (light tonal circle or crisp icon without heavy
/// square box chrome).
class ExpressiveIconBadge extends StatelessWidget {
  const ExpressiveIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 32,
    this.iconSize = 18,
    this.radius = 999,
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
            backgroundColor ?? scheme.primaryContainer.withValues(alpha: 0.55),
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

/// True flat list group rendered directly on the canvas with crisp hairline
/// separators between rows — zero outer box, zero shadows, zero card clutter.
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
    final style = DaylogVisualStyle.of(context);
    final dividerColor = scheme.outlineVariant.withValues(
      alpha: style.highContrastBorders ? 0.52 : 0.25,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Divider(
              height: 1,
              thickness: 1,
              indent: surfaceColor != null ? 16 : 0,
              endIndent: surfaceColor != null ? 16 : 0,
              color: dividerColor,
            ),
        ],
      ],
    );

    if (surfaceColor == null) {
      return content;
    }

    return Material(
      color: surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: style.containerBorderRadius,
        side: BorderSide(
          color: scheme.outlineVariant.withValues(
            alpha: style.highContrastBorders ? 0.68 : 0.24,
          ),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

/// Flat canvas section block. When [color] is omitted, renders transparently on
/// the scaffold surface with clean vertical rhythm and zero card boxing.
/// Pass an explicit [color] only for intentional tonal accent bands.
class ExpressiveSurface extends StatelessWidget {
  const ExpressiveSurface({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
    this.radius,
    this.onTap,
    this.showBorder = false,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final VoidCallback? onTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = DaylogVisualStyle.of(context);
    final borderRadius = BorderRadius.circular(radius ?? style.containerRadius);
    final effectiveShowBorder =
        showBorder || (color != null && style.highContrastBorders);

    if (color == null && !effectiveShowBorder) {
      return onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: borderRadius,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child);
    }

    return Material(
      color: color ?? Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: effectiveShowBorder
            ? BorderSide(
                color: scheme.outlineVariant.withValues(
                  alpha: style.highContrastBorders ? 0.68 : 0.26,
                ),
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

/// Clean flat 2×2 metric grid divided by subtle 1px hairlines directly on the
/// canvas (no 4 floating boxes).
class FlatCrossGrid extends StatelessWidget {
  const FlatCrossGrid({
    super.key,
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    required this.bottomRight,
  });

  final Widget topLeft;
  final Widget topRight;
  final Widget bottomLeft;
  final Widget bottomRight;

  @override
  Widget build(BuildContext context) {
    final lineColor =
        Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.26);

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: topLeft),
              VerticalDivider(width: 1, thickness: 1, color: lineColor),
              Expanded(child: topRight),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: lineColor),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: bottomLeft),
              VerticalDivider(width: 1, thickness: 1, color: lineColor),
              Expanded(child: bottomRight),
            ],
          ),
        ),
      ],
    );
  }
}

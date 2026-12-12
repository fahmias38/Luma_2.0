import 'package:material_ui/material_ui.dart';

/// Flat Material 3 container card with a subtle 1px border matching Luma v1.
class LumaCard extends StatelessWidget {
  const LumaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.backgroundColor,
    this.borderRadius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: BorderSide(color: colorScheme.onSurface.withValues(alpha: 0.08)),
    );

    final content = Padding(padding: padding, child: child);

    return Material(
      color: backgroundColor ?? colorScheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(onTap: onTap, child: content)
          : content,
    );
  }
}

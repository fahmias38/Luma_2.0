import 'package:material_ui/material_ui.dart';

import '../utils/formatters.dart';

/// Displays an IDR currency value with semantic color and `+/-` sign.
///
/// - `isIncome == true`: emerald (`colorScheme.secondary`) with `+` prefix
/// - `isIncome == false`: rose (`colorScheme.tertiary`) with `-` prefix
/// - `isIncome == null`: neutral (`colorScheme.onSurface`) with no sign prefix
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.isIncome,
    this.style,
    this.maxLines = 1,
  });

  final num amount;
  final bool? isIncome;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = switch (isIncome) {
      true => colorScheme.secondary,
      false => colorScheme.tertiary,
      null => colorScheme.onSurface,
    };

    final baseStyle = style ?? Theme.of(context).textTheme.bodyLarge;

    return Text(
      LumaFormatters.formatIdr(amount, isIncome: isIncome),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: (baseStyle ?? const TextStyle()).copyWith(
        color: color,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

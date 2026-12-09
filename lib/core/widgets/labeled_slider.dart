import 'package:material_ui/material_ui.dart';

/// A slider with a label and a live, formatted value. Used instead of typed
/// number fields for income, budget and wage (lower friction, and fewer
/// "exact number" anxieties).
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
    super.key,
    this.divisions,
    this.helper,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double value) format;
  final ValueChanged<double> onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = value.clamp(min, max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
            Text(
              format(clamped),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: clamped,
          min: min,
          max: max,
          divisions: divisions,
          label: format(clamped),
          semanticFormatterCallback: format,
          onChanged: onChanged,
        ),
        if (helper != null) Text(helper!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

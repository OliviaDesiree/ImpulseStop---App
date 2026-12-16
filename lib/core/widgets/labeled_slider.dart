import 'package:impulse_stop/core/format/money.dart';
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
    this.snapToWholeUnits = true,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double value) format;
  final ValueChanged<double> onChanged;
  final String? helper;

  /// Report (and display) whole currency units only.
  ///
  /// A `Slider` without [divisions] is continuous, so dragging it produces
  /// values like 2843.287. Those get stored verbatim and then show up as
  /// "2843.29 kr" wherever the amount is displayed. Every slider in the app
  /// edits money, so snapping is the default; pass `false` for a slider that
  /// edits something genuinely fractional.
  final bool snapToWholeUnits;

  double _snap(double value) => snapToWholeUnits
      ? roundToWholeUnit(value).clamp(min, max)
      : value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = _snap(value.clamp(min, max));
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
          semanticFormatterCallback: (v) => format(_snap(v)),
          onChanged: (v) => onChanged(_snap(v)),
        ),
        if (helper != null) Text(helper!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

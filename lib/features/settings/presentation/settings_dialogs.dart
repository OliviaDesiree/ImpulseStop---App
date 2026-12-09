import 'package:impulse_stop/core/util/ids.dart';
import 'package:impulse_stop/core/widgets/category_ranking_list.dart';
import 'package:impulse_stop/core/widgets/labeled_slider.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:material_ui/material_ui.dart';

/// Small, reusable edit dialogs for Settings. Each returns the new value,
/// or `null` if the user cancelled.

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            key: const Key('confirm-dialog-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

Future<String?> editText(
  BuildContext context, {
  required String title,
  required String initial,
}) => showDialog<String>(
  context: context,
  builder: (context) {
    var value = initial;
    return AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        onChanged: (v) => value = v,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, value.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  },
);

Future<double?> editAmount(
  BuildContext context, {
  required String title,
  required double initial,
  required double max,
  required String Function(double) format,
  double min = 0,
  int? divisions,
}) => showDialog<double>(
  context: context,
  builder: (context) {
    var value = initial.clamp(min, max);
    return StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: LabeledSlider(
          label: '',
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          format: format,
          onChanged: (v) => setState(() => value = v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, value),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  },
);

Future<List<SpendingCategory>?> editRanking(
  BuildContext context,
  List<SpendingCategory> initial,
) => showDialog<List<SpendingCategory>>(
  context: context,
  builder: (context) {
    var ranking = completeRanking(initial);
    return StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Spending categories'),
        content: SizedBox(
          width: double.maxFinite,
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: CategoryRankingList(
            ranking: ranking,
            onReorder: (r) => setState(() => ranking = r),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ranking),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  },
);

Future<Goal?> editGoal(
  BuildContext context, {
  required String Function(double) format,
  Goal? initial,
}) => showDialog<Goal>(
  context: context,
  builder: (context) {
    var title = initial?.title ?? '';
    var target = initial?.targetAmount ?? 500;
    var saved = initial?.savedAmount ?? 0;
    return StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(initial == null ? 'New goal' : 'Edit goal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              TextFormField(
                initialValue: title,
                decoration: const InputDecoration(labelText: 'Goal'),
                onChanged: (v) => setState(() => title = v),
              ),
              LabeledSlider(
                label: 'Target',
                value: target,
                min: 50,
                max: 20000,
                divisions: 399,
                format: format,
                onChanged: (v) => setState(() {
                  target = v;
                  if (saved > target) saved = target;
                }),
              ),
              LabeledSlider(
                label: 'Saved so far',
                value: saved,
                min: 0,
                max: target,
                format: format,
                onChanged: (v) => setState(() => saved = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: title.trim().isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    Goal(
                      id: initial?.id ?? newId(),
                      title: title.trim(),
                      targetAmount: target,
                      savedAmount: saved,
                      why: initial?.why,
                    ),
                  ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  },
);

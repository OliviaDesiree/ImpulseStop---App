import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/models/spending_category.dart';
import 'package:material_ui/material_ui.dart';

/// Drag-to-rank list of spending categories. Shared by onboarding and
/// settings. Owns no state: the parent passes the order and gets callbacks.
class CategoryRankingList extends StatelessWidget {
  const CategoryRankingList({
    required this.ranking,
    required this.onReorder,
    super.key,
  });

  final List<SpendingCategory> ranking;
  final void Function(List<SpendingCategory> newRanking) onReorder;

  @override
  Widget build(BuildContext context) {
    // TODO(design): let users hide categories that don't apply to them.
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: ranking.length,
      onReorderItem: (oldIndex, newIndex) {
        final next = [...ranking];
        next.insert(newIndex, next.removeAt(oldIndex));
        onReorder(next);
      },
      itemBuilder: (context, index) {
        final category = ranking[index];
        return ListTile(
          key: ValueKey(category),
          leading: CircleAvatar(child: Text('${index + 1}')),
          title: Text(category.label),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(category.icon),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Returns [ranking] followed by any categories it doesn't mention yet, so
/// the full list can be ranked.
List<SpendingCategory> completeRanking(List<SpendingCategory> ranking) => [
  ...ranking,
  for (final c in SpendingCategory.values)
    if (!ranking.contains(c)) c,
];

import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:material_ui/material_ui.dart';

/// One past reflection in a list. Shared by Home (recent) and History.
///
/// Outcomes are shown with neutral styling on purpose: buying is not
/// "failure" and letting go is not "success".
class ConsiderationTile extends StatelessWidget {
  const ConsiderationTile({
    required this.consideration,
    super.key,
    this.currencyCode = kDefaultCurrencyCode,
    this.trailing,
    this.onTap,
  });

  final PurchaseConsideration consideration;
  final String currencyCode;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = consideration;
    final title = c.hasItemName ? c.itemName!.trim() : 'Something to buy';
    final details = [
      if (c.hasPrice) formatMoney(c.price!, currencyCode: currencyCode),
      ?c.merchant,
      _relativeDate(c.createdAt),
    ].join(' · ');
    final outcome = c.outcome;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        child: Icon(c.category?.icon ?? Icons.help_outline),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (outcome != null)
            Chip(
              avatar: Icon(outcome.icon, size: 18),
              label: Text(outcome.historyLabel),
              visualDensity: VisualDensity.compact,
            ),
          ?trailing,
        ],
      ),
    );
  }

  static String _relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    return switch (diff) {
      0 => 'today',
      1 => 'yesterday',
      < 7 && > 1 => '$diff days ago',
      _ => '${date.day}/${date.month}/${date.year}',
    };
  }
}

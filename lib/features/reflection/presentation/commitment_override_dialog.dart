import 'package:flutter/material.dart';
import 'package:impulse_stop/services/commitments/commitment_evaluator.dart';

Future<bool> confirmCommitmentOverride(
  BuildContext context,
  CommitmentViolation violation,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final currency = violation.currencyCode;

      return AlertDialog(
        title: const Text('Your monthly budget would be exceeded'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You previously set a budget for this month. '
              'Buying this item would take you over that budget.',
            ),
            const SizedBox(height: 20),
            _BudgetAmountRow(
              label: 'Monthly budget',
              amount: violation.monthlyBudget,
              currency: currency,
            ),
            _BudgetAmountRow(
              label: 'Already spent',
              amount: violation.currentSpend,
              currency: currency,
            ),
            _BudgetAmountRow(
              label: 'This purchase',
              amount: violation.purchasePrice,
              currency: currency,
            ),
            const Divider(height: 24),
            _BudgetAmountRow(
              label: 'Projected spending',
              amount: violation.projectedSpend,
              currency: currency,
              isEmphasized: true,
            ),
            const SizedBox(height: 12),
            Text(
              'You would exceed your budget by '
              '${violation.amountOverBudget.toStringAsFixed(2)} $currency.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buy anyway'),
          ),
        ],
      );
    },
  );

  return confirmed ?? false;
}

class _BudgetAmountRow extends StatelessWidget {
  const _BudgetAmountRow({
    required this.label,
    required this.amount,
    required this.currency,
    this.isEmphasized = false,
  });

  final String label;
  final double amount;
  final String currency;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    final style = isEmphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(
            '${amount.toStringAsFixed(2)} $currency',
            style: style,
          ),
        ],
      ),
    );
  }
}

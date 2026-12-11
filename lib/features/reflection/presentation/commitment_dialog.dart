import 'package:impulse_stop/services/commitments/commitment_policy.dart';
import 'package:material_ui/material_ui.dart';

/// Returns true only after the user confirms twice.
/// Returning false means the purchase should not proceed as bought.
Future<bool> confirmCommitmentOverride(
  BuildContext context,
  CommitmentViolation violation,
) async {
  if (violation == CommitmentViolation.none) return true;

  final firstConfirmation = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('A moment for your commitment'),
      content: Text(commitmentMessage(violation)),
      actions: [
        TextButton(
          key: const Key('commitment-go-back'),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Go back'),
        ),
        FilledButton(
          key: const Key('commitment-continue'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('I still want to continue'),
        ),
      ],
    ),
  );

  if (firstConfirmation != true || !context.mounted) {
    return false;
  }

  final secondConfirmation = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Confirm your decision'),
      content: const Text(
        'You previously chose this commitment. '
        'Are you sure you want to make an exception this time?',
      ),
      actions: [
        TextButton(
          key: const Key('commitment-keep'),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep my commitment'),
        ),
        FilledButton(
          key: const Key('commitment-confirm'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Yes, continue'),
        ),
      ],
    ),
  );

  return secondConfirmation == true;
}

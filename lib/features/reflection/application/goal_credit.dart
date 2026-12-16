import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';

/// Moves money the user chose not to spend onto their top savings goal.
///
/// Deliberately never called automatically. ImpulseStop cannot move real
/// money, so a goal's [Goal.savedAmount] may only grow when the user says
/// so: letting a purchase go is not the same as having saved. Crediting it
/// silently would make the goal bar claim money that never left the user's
/// account, which is exactly the kind of false feedback the app exists to
/// avoid.
class GoalCredit {
  GoalCredit(this._ref);

  final Ref _ref;

  /// Adds [amount] to the top goal. No-op when there is no profile, no
  /// goal, or nothing to add.
  Future<void> addToTopGoal(double amount) async {
    if (amount <= 0) return;
    final repo = _ref.read(profileRepositoryProvider);
    final profile = repo.current;
    final goal = profile?.topGoal;
    if (profile == null || goal == null) return;
    // Goals are kept in whole kronor: a price with öre in it would
    // otherwise leave a fractional balance on the goal bar.
    final credited = goal.copyWith(
      savedAmount: roundToWholeUnit(goal.savedAmount + amount),
    );
    await repo.save(
      profile.copyWith(
        goals: [
          for (final g in profile.goals)
            if (g.id == goal.id) credited else g,
        ],
      ),
    );
  }
}

final goalCreditProvider = Provider<GoalCredit>(GoalCredit.new);

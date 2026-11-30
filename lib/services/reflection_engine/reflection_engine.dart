import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

/// Produces the reflective steps shown when a purchase is about to happen.
///
/// This is the swappable "AI feedback" seam:
///  * [RuleBasedReflectionEngine] — default, deterministic, fully offline.
///  * [LocalModelReflectionEngine] — future on-device model (stub for now).
///
/// Contract for every implementation:
///  * Runs entirely on-device. No network calls.
///  * Returns steps in display order. Do **not** include an [OutcomeStep];
///    the flow appends it so the three-way ending is guaranteed.
///  * Wording follows `ReflectionCopyGuidelines`: non-judgemental, no guilt
///    framing, no yes/no questions.
///  * Copes with missing item name, price, merchant or category.
abstract interface class ReflectionEngine {
  Future<List<ReflectionStep>> buildSteps({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required PurchaseConsideration item,
  });
}

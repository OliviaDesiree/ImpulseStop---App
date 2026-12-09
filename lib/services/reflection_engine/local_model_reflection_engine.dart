import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

/// SEAM: future on-device language-model engine. Not wired up yet.
///
/// To enable it, change `reflectionEngineProvider` to return this class.
/// Nothing else in the app needs to change.
///
/// Requirements for the real implementation:
///  * Inference must run fully on-device (e.g. a small quantised model via
///    a platform plugin). **No network calls**, including for downloads at
///    reflection time.
///  * Respect [timeout]; on timeout, error or rejected output, return the
///    [fallback] engine's steps so the user is never left waiting.
///  * Validate every generated string with `ReflectionCopyGuidelines`
///    (no judgemental wording, no yes/no questions) before showing it.
///  * Prefer keeping the numeric facts (hours of work, month-to-date
///    spend) from the rule-based engine and only generate the open
///    questions, so the model can't hallucinate numbers.
class LocalModelReflectionEngine implements ReflectionEngine {
  LocalModelReflectionEngine({
    required this.fallback,
    this.timeout = const Duration(seconds: 2),
  });

  final ReflectionEngine fallback;
  final Duration timeout;

  @override
  Future<List<ReflectionStep>> buildSteps({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required PurchaseConsideration item,
  }) {
    // TODO(ai): load the local model, build a prompt from profile/history/
    // item, parse the response into ReflectionSteps, validate with
    // ReflectionCopyGuidelines, and fall back on any failure.
    return fallback.buildSteps(profile: profile, history: history, item: item);
  }
}

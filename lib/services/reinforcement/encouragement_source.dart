import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';

/// Produces the reinforcing message shown after a decision and on app open.
///
/// The swappable seam for the AI half of the feature, mirroring
/// `ReflectionEngine`:
///  * `TemplateEncouragementSource` — default, deterministic, fully offline.
///  * `AiEncouragementSource` — asks the backend, falls back to templates.
///
/// Contract for every implementation:
///  * Quotes only figures taken from [ReinforcementStats]. No implementation
///    may compute, round or invent a number of its own.
///  * Wording satisfies `EncouragementCopyGuidelines`: no guilt, no
///    deprivation framing, no streak-loss threat.
///  * Copes with an empty history. A user with nothing to celebrate yet is
///    invited, never shown a zero.
///  * Never leaves the caller without a message: resolve to a usable
///    [Encouragement] rather than throwing or hanging.
abstract interface class EncouragementSource {
  Future<Encouragement> encourage({
    required ReinforcementStats stats,
    required EncouragementSurface surface,
  });
}

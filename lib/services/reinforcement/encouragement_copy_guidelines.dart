import 'package:impulse_stop/services/reflection_engine/copy_guidelines.dart';

/// Machine-checkable copy rules for reinforcement messages.
///
/// Extends [ReflectionCopyGuidelines] with the two failure modes specific to
/// celebrating restraint:
///
///  * **Deprivation framing** — wording that presents a decision not to buy
///    as going without. The finding depends on restraint reading as strength;
///    "you resisted" and "you gave up" invert exactly that.
///  * **Loss framing** — wording that turns a streak into something the user
///    can lose. A streak presented as a liability produces anxiety and, when
///    it inevitably breaks, abandonment.
///
/// Applied to the template copy by its unit tests, and at runtime to anything
/// a language model returns before it is shown to a user.
abstract final class EncouragementCopyGuidelines {
  /// The longest message the home card and the celebration view can show
  /// without truncating on a 400px-wide phone layout.
  static const maxLength = 180;

  static const deprivationTerms = [
    'deprive',
    'deprivation',
    'sacrifice',
    'sacrificed',
    'sacrificing',
    'gave up',
    'give up',
    'giving up',
    'missed out',
    'miss out',
    'missing out',
    'resist',
    'resisted',
    'resisting',
    'denied',
    'deny yourself',
    'went without',
    'go without',
    'do without',
    'restrict',
    'restricted',
    'restriction',
    'cut back',
    'held back',
    'holding back',
    'temptation',
    'willpower',
  ];

  static const lossFramingTerms = [
    'lose your',
    'losing your',
    'break your',
    'breaking your',
    "don't lose",
    'dont lose',
    "don't break",
    'at risk',
    'ruin',
    'streak is over',
    'back to zero',
    'start over',
    'failed',
    'failure',
    'relapse',
    'slipped up',
  ];

  static bool framesAsDeprivation(String text) =>
      _containsAny(text, deprivationTerms);

  static bool framesStreakAsLoss(String text) =>
      _containsAny(text, lossFramingTerms);

  static bool isTooLong(String text) => text.trim().length > maxLength;

  /// The single gate every reinforcement message passes before display.
  static bool isAcceptable(String text) {
    final trimmed = text.trim();
    return trimmed.isNotEmpty &&
        !isTooLong(trimmed) &&
        ReflectionCopyGuidelines.isAcceptable(trimmed) &&
        !framesAsDeprivation(trimmed) &&
        !framesStreakAsLoss(trimmed);
  }

  static bool _containsAny(String text, List<String> terms) {
    final lower = text.toLowerCase();
    return terms.any(
      (term) => RegExp('\\b${RegExp.escape(term)}').hasMatch(lower),
    );
  }
}

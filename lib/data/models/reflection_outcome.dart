/// The three ways every reflection can end.
///
/// There is deliberately no "cancel" or "failed" outcome: leaving the flow
/// without choosing is recorded as [decideLater], so the user is never
/// forced into a decision.
enum ReflectionOutcome {
  bought('I bought it'),
  skipped('I let it go'),
  decideLater("I'll decide later");

  const ReflectionOutcome(this.label);

  /// First-person, neutral wording. All three are equally valid outcomes.
  final String label;

  static ReflectionOutcome? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// Machine-checkable copy rules for reflection prompts.
///
/// Used by the unit tests today, and intended to validate output from a
/// future [LocalModelReflectionEngine] before it is shown to a user.
abstract final class ReflectionCopyGuidelines {
  /// Words that imply blame, guilt or a "right" answer.
  static const judgementalTerms = [
    'should',
    'shouldn',
    'must',
    'waste',
    'guilt',
    'guilty',
    'shame',
    'bad',
    'irresponsible',
    'mistake',
    'wrong',
    'impulsive',
    'really need',
    'again?',
  ];

  /// Openers that make a question answerable with a plain yes or no.
  static final _yesNoOpener = RegExp(
    r'^(do|does|did|are|is|was|were|will|would|can|could|should|have|has|'
    r'had|shall|may|might)\b',
    caseSensitive: false,
  );

  static bool isJudgemental(String text) {
    final lower = text.toLowerCase();
    return judgementalTerms.any(
      (term) => RegExp('\\b${RegExp.escape(term)}').hasMatch(lower),
    );
  }

  /// True if any sentence ending in "?" starts like a yes/no question.
  static bool containsYesNoQuestion(String text) {
    final questions = RegExp(r'[^.!?]*\?').allMatches(text);
    return questions.any((m) => _yesNoOpener.hasMatch(m.group(0)!.trim()));
  }

  static bool isAcceptable(String text) =>
      !isJudgemental(text) && !containsYesNoQuestion(text);
}

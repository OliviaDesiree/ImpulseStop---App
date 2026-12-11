import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_copy_guidelines.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_source.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';

/// Deterministic, offline reinforcement copy. The default implementation.
///
/// This is not a stopgap for the AI source: it is the floor the feature
/// stands on. The home screen paints it on the first frame, and it is what
/// the user sees whenever the backend is unreachable, slow, unconfigured, or
/// returns wording that fails the copy guidelines. A celebration that
/// sometimes shows a spinner is worse than one that is merely predictable.
class TemplateEncouragementSource implements EncouragementSource {
  const TemplateEncouragementSource();

  @override
  Future<Encouragement> encourage({
    required ReinforcementStats stats,
    required EncouragementSurface surface,
  }) async => build(stats: stats, surface: surface);

  /// Synchronous twin of [encourage], so the UI can show reinforcing copy
  /// immediately and swap in model wording later with no spinner between.
  Encouragement build({
    required ReinforcementStats stats,
    required EncouragementSurface surface,
  }) => switch (surface) {
    EncouragementSurface.afterLettingGo => _afterLettingGo(stats),
    EncouragementSurface.afterPostponing => _afterPostponing(stats),
    EncouragementSurface.appOpen => _appOpen(stats),
  };

  // --- Surfaces ----------------------------------------------------------

  Encouragement _appOpen(ReinforcementStats stats) {
    if (!stats.hasLetGoThisMonth) {
      return Encouragement(
        message: stats.hasPostponedThisMonth
            ? _firstAcceptable(_rotated(_parkedOpeners(stats), stats))
            : _firstAcceptable(_rotated(_invitations(stats), stats)),
      );
    }
    return Encouragement(
      message: _firstAcceptable(_progressLines(stats)),
      highlight: _highlight(stats),
    );
  }

  Encouragement _afterLettingGo(ReinforcementStats stats) {
    final candidates = <String>[
      if (stats.isFirstThisMonth) ..._rotated(_firstWinLines(), stats),
      ..._progressLines(stats),
    ];
    return Encouragement(
      message: _firstAcceptable(candidates),
      highlight: _highlight(stats),
    );
  }

  /// Never claims a postponement as an avoided purchase: the user has not
  /// decided anything yet, and saying otherwise would be a small lie the
  /// user can catch.
  Encouragement _afterPostponing(ReinforcementStats stats) => Encouragement(
    message: _firstAcceptable(_rotated(_postponedLines(stats), stats)),
  );

  // --- Copy --------------------------------------------------------------

  /// Identity-framing sentences. MINDSPACE (Ego): the user acts in line with
  /// the person these sentences describe, so they describe a capable one.
  static const masteryFrames = [
    "You're building serious financial self-mastery.",
    "That's a skill, and it is clearly getting stronger.",
    "You're the one deciding what gets through here.",
    'This is what being in charge of your own money looks like.',
  ];

  List<String> _invitations(ReinforcementStats stats) {
    final greeted =
        'Good to see you, ${stats.name}. Whatever comes up today, you get to '
        'decide it on your own terms.';
    const plain =
        'Nothing logged this month yet. Whatever comes up today, you get to '
        'decide it on your own terms.';
    final greetedSkill =
        'Welcome back, ${stats.name}. Every pause you take in here is a skill '
        "you're practising.";
    const plainSkill =
        "Every pause you take in here is a skill you're practising.";

    return [
      if (stats.hasName) greeted,
      plain,
      if (stats.hasName) greetedSkill,
      plainSkill,
    ];
  }

  List<String> _parkedOpeners(ReinforcementStats stats) {
    final count = stats.postponedThisMonth;
    final decisions = _plural(count, 'decision', 'decisions');
    final sitting =
        '$count $decisions parked this month. Sitting with a choice instead '
        'of rushing it is the hard part.';
    final waiting =
        'You have $count $decisions waiting. Taking your time over them '
        'counts for something.';

    return [sitting, waiting];
  }

  List<String> _firstWinLines() {
    const showedYourself =
        'That is one. You showed yourself you can sit with the pull of it '
        'and still choose.';
    const yoursToMake =
        'First one this month. The decision was yours, and you made it.';

    return [showedYourself, yoursToMake];
  }

  /// Ordered richest-to-safest, and deliberately **not** rotated: the
  /// preliminary design review asked for feedback tied to what the user is
  /// saving for, so goal-linked copy must win whenever it is available.
  /// Rotating this list would hand that place to whichever variant happened
  /// to come up. Variety here comes from the figures moving as the month
  /// goes on, and from the identity frame, which is rotated.
  List<String> _progressLines(ReinforcementStats stats) {
    final goal = stats.goal;
    final share = stats.shareOfGoalRemaining;
    final count = stats.letGoThisMonth;
    final buys = _plural(count, 'impulse buy', 'impulse buys');
    final money = _money(stats, stats.amountLetGoThisMonth);
    final hours = stats.hoursLetGo;
    final frame = _frame(stats);

    final goalLinked = (goal == null || share == null)
        ? null
        : '$count $buys let go this month — $money that stayed with you, '
              'which is ${_percent(share)} of what is left for ${goal.title}.';
    final goalShare = (goal == null || share == null)
        ? null
        : '$money let go this month, which is ${_percent(share)} of what is '
              'still to go on ${goal.title}.';
    final streakLine =
        '${stats.letGoStreak} decisions in a row where you let it go. $frame';
    final hoursLine = hours == null
        ? null
        : '$count $buys let go this month — about ${formatHours(hours)} of '
              'your working time that stayed yours.';
    final amountLine =
        '$count $buys let go this month, and $money that stayed with you. '
        '$frame';
    final countLine = '$count $buys let go this month. $frame';

    return [
      ?goalLinked,
      ?goalShare,
      if (stats.hasStreak) streakLine,
      ?hoursLine,
      if (stats.hasAmount) amountLine,
      countLine,
    ];
  }

  List<String> _postponedLines(ReinforcementStats stats) {
    final count = stats.postponedThisMonth;
    const parked =
        'Parked, not decided. Giving yourself a night on it is a decision in '
        'its own right.';
    const unsettled =
        'Nothing settled, and that is fine. The choice stayed in your hands.';
    final sleptOn =
        '$count parked this month. Sleeping on things is how the solid '
        'decisions get made.';

    return [parked, unsettled, if (count > 1) sleptOn];
  }

  // --- Helpers -----------------------------------------------------------

  /// The short figure shown prominently. Prefers the streak, then the money,
  /// then the count, and shows nothing rather than a zero.
  String? _highlight(ReinforcementStats stats) {
    if (stats.hasStreak) return '${stats.letGoStreak} in a row';
    if (stats.hasAmount) return _money(stats, stats.amountLetGoThisMonth);
    if (stats.hasLetGoThisMonth) return '${stats.letGoThisMonth} this month';
    return null;
  }

  String _frame(ReinforcementStats stats) =>
      _rotated(masteryFrames, stats).first;

  /// Returns the first candidate that satisfies the guidelines.
  ///
  /// Composed copy can run long when a goal title or a name is long, so the
  /// candidates are ordered richest-first and the list degrades to a shorter
  /// variant rather than letting the UI truncate mid-sentence.
  static String _firstAcceptable(List<String> candidates) {
    for (final candidate in candidates) {
      if (EncouragementCopyGuidelines.isAcceptable(candidate)) return candidate;
    }
    return masteryFrames.first;
  }

  /// Deterministic variety: identical facts always produce identical copy,
  /// so tests and the demo are reproducible, but the wording moves on as the
  /// month progresses instead of repeating on every open.
  static List<String> _rotated(List<String> options, ReinforcementStats stats) {
    if (options.length < 2) return options;
    final offset =
        (stats.letGoThisMonth + stats.postponedThisMonth + stats.letGoStreak) %
        options.length;
    return [...options.sublist(offset), ...options.sublist(0, offset)];
  }

  String _money(ReinforcementStats stats, double amount) =>
      formatMoney(amount, currencyCode: stats.currencyCode);

  static String _plural(int count, String singular, String plural) =>
      count == 1 ? singular : plural;

  static String _percent(double ratio) {
    final pct = (ratio * 100).round();
    if (ratio > 0 && pct < 1) return 'less than 1%';
    return '$pct%';
  }
}

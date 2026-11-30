import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

/// Deterministic, offline reflection engine. The default implementation.
///
/// Each rule below either contributes one step or nothing (when it lacks
/// the data it needs), so the flow shrinks gracefully when the purchase
/// trigger couldn't extract an item name, price or category.
///
/// Order: pause → cost in work time (or budget share) → month-to-date
/// spend in the category → top goal → open questions.
class RuleBasedReflectionEngine implements ReflectionEngine {
  RuleBasedReflectionEngine({Clock? clock}) : _clock = clock ?? DateTime.now;

  final Clock _clock;

  @override
  Future<List<ReflectionStep>> buildSteps({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required PurchaseConsideration item,
  }) async => [
    pauseStep(profile, item),
    ?costStep(profile, item),
    ?categorySpendStep(profile, history, item),
    ?goalStep(profile, item),
    motivationStep(item),
    futureSelfStep(),
  ];

  // --- Rules -------------------------------------------------------------
  // Public so each rule can be unit-tested and reused by other engines
  // (e.g. a local-model engine that keeps the numeric facts rule-based).

  /// Always present. Names the item if we know it, without assuming.
  InsightStep pauseStep(UserProfile profile, PurchaseConsideration item) {
    final money = _money(profile);
    final name = item.hasItemName ? '“${item.itemName!.trim()}”' : null;
    final price = item.hasPrice ? money(item.price!) : null;
    final merchant = _nonEmpty(item.merchant);

    final String message;
    if (name != null && price != null) {
      message =
          "You're looking at $name for $price"
          '${merchant != null ? ' from $merchant' : ''}.';
    } else if (name != null) {
      message =
          "You're looking at $name"
          '${merchant != null ? ' from $merchant' : ''}.';
    } else if (price != null) {
      message =
          "You're about to spend $price"
          '${merchant != null ? ' at $merchant' : ''}.';
    } else {
      message =
          "Looks like you're about to buy something. We couldn't "
          "read the details, and that's okay.";
    }

    return InsightStep(
      id: 'pause',
      title: 'A short pause, just for you',
      topic: ReflectionTopic.pause,
      message: '$message Take a breath. Whatever you decide is okay.',
    );
  }

  /// "This costs N hours of work". Falls back to a share of the monthly
  /// budget when the user has no hourly wage (e.g. retired). Skipped when
  /// the price is unknown.
  InsightStep? costStep(UserProfile profile, PurchaseConsideration item) {
    if (!item.hasPrice) return null;
    final price = item.price!;

    if (profile.hasHourlyWage) {
      final hours = price / profile.hourlyWage;
      final duration = formatHours(hours);
      return InsightStep(
        id: 'work-time',
        title: 'In hours of your time',
        topic: ReflectionTopic.workTime,
        highlight: '≈ $duration',
        message:
            'At ${_money(profile)(profile.hourlyWage)} an hour, this is '
            'roughly $duration of work.',
      );
    }

    if (profile.monthlyBudget > 0) {
      final share = _percent(price / profile.monthlyBudget);
      return InsightStep(
        id: 'budget-share',
        title: 'In terms of your monthly budget',
        topic: ReflectionTopic.budget,
        highlight: share,
        message:
            'This is about $share of the '
            '${_money(profile)(profile.monthlyBudget)} you set aside for '
            'yourself each month.',
      );
    }
    return null;
  }

  /// Month-to-date spend in the item's category (bought outcomes only).
  /// Skipped when the category is unknown.
  InsightStep? categorySpendStep(
    UserProfile profile,
    List<PurchaseConsideration> history,
    PurchaseConsideration item,
  ) {
    final category = item.category;
    if (category == null) return null;

    final money = _money(profile);
    final spent = monthToDateSpend(history, category);
    final label = category.label.toLowerCase();

    final base = spent == 0
        ? 'Nothing spent on $label yet this month.'
        : "So far this month you've spent ${money(spent)} on $label.";
    final withItem = item.hasPrice
        ? ' Including this, it would be ${money(spent + item.price!)}.'
        : '';

    return InsightStep(
      id: 'category-spend',
      title: 'Your month so far',
      topic: ReflectionTopic.categorySpend,
      highlight: money(spent),
      message: '$base$withItem',
    );
  }

  /// Connects the purchase to the user's own top goal, in their words.
  /// Skipped when the user has no goal.
  InsightStep? goalStep(UserProfile profile, PurchaseConsideration item) {
    final goal = profile.topGoal;
    if (goal == null) return null;

    final money = _money(profile);
    final progress = _percent(goal.progress);
    final buffer = StringBuffer(
      "You're saving for ${goal.title}, and you're $progress of the way "
      'there.',
    );
    if (item.hasPrice && goal.remaining > 0) {
      if (item.price! >= goal.remaining) {
        buffer.write(' This amount would cover the rest of it.');
      } else {
        buffer.write(
          ' This amount is about ${_percent(item.price! / goal.remaining)} '
          'of the ${money(goal.remaining)} still to go.',
        );
      }
    }
    final why = _nonEmpty(goal.why);
    if (why != null) buffer.write(' In your words: “$why”');

    return InsightStep(
      id: 'top-goal',
      title: 'Your goal',
      topic: ReflectionTopic.goal,
      highlight: progress,
      message: buffer.toString(),
    );
  }

  /// Open question about what's drawing the user in. Every suggestion is
  /// a legitimate reason; none is framed as the "bad" one.
  PromptStep motivationStep(PurchaseConsideration item) => PromptStep(
    id: 'motivation',
    title: 'What brings you here',
    topic: ReflectionTopic.feelings,
    question: item.hasItemName
        ? 'What is drawing you to ${item.itemName!.trim()} right now?'
        : 'What is drawing you to this right now?',
    suggestions: const [
      'I have a specific use for it',
      "I've wanted it for a while",
      'It caught my eye',
      "It's on sale",
      'It would cheer me up',
    ],
  );

  /// Invites the user to picture their future self, without implying an
  /// expected answer.
  PromptStep futureSelfStep() => const PromptStep(
    id: 'future-self',
    title: 'A week from now',
    topic: ReflectionTopic.feelings,
    question:
        'Picture yourself a week from now. How do you imagine '
        'feeling about this?',
    suggestions: [
      'Happy to be using it',
      'Not sure yet',
      "I'd probably have forgotten about it",
      'Glad I waited',
    ],
  );

  // --- Helpers -----------------------------------------------------------

  /// Total of bought considerations in [category] in the current calendar
  /// month (according to the engine's clock).
  double monthToDateSpend(
    List<PurchaseConsideration> history,
    SpendingCategory category,
  ) {
    final now = _clock();
    var total = 0.0;
    for (final c in history) {
      if (c.isBought &&
          c.category == category &&
          c.price != null &&
          c.createdAt.year == now.year &&
          c.createdAt.month == now.month) {
        total += c.price!;
      }
    }
    return total;
  }

  String Function(double) _money(UserProfile profile) =>
      (amount) => formatMoney(amount, currencyCode: profile.currencyCode);

  static String _percent(double ratio) {
    final pct = (ratio * 100).round();
    if (ratio > 0 && pct < 1) return 'less than 1%';
    return '$pct%';
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

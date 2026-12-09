import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';
import 'package:material_ui/material_ui.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/features/home/checkout/commitment_dialog.dart';
import 'package:impulse_stop/services/commitments/commitment_policy.dart';

/// Presentation-only mappings from domain enums to icons, kept out of the
/// models so the data layer stays UI-free.

extension SpendingCategoryVisuals on SpendingCategory {
  IconData get icon => switch (this) {
    SpendingCategory.fashion => Icons.checkroom_outlined,
    SpendingCategory.electronics => Icons.devices_other_outlined,
    SpendingCategory.foodAndDrink => Icons.restaurant_outlined,
    SpendingCategory.entertainment => Icons.theater_comedy_outlined,
    SpendingCategory.beauty => Icons.spa_outlined,
    SpendingCategory.home => Icons.yard_outlined,
    SpendingCategory.hobbies => Icons.sports_tennis_outlined,
    SpendingCategory.travel => Icons.luggage_outlined,
    SpendingCategory.other => Icons.category_outlined,
  };
}

extension ReflectionOutcomeVisuals on ReflectionOutcome {
  IconData get icon => switch (this) {
    ReflectionOutcome.bought => Icons.shopping_bag_outlined,
    ReflectionOutcome.skipped => Icons.spa_outlined,
    ReflectionOutcome.decideLater => Icons.schedule_outlined,
  };

  /// Neutral, past-tense label for lists (no "good"/"bad" colouring).
  String get historyLabel => switch (this) {
    ReflectionOutcome.bought => 'Bought',
    ReflectionOutcome.skipped => 'Let go',
    ReflectionOutcome.decideLater => 'Deciding later',
  };
}

extension ReflectionTopicVisuals on ReflectionTopic {
  IconData get icon => switch (this) {
    ReflectionTopic.pause => Icons.self_improvement_outlined,
    ReflectionTopic.workTime => Icons.hourglass_bottom_outlined,
    ReflectionTopic.budget => Icons.account_balance_wallet_outlined,
    ReflectionTopic.categorySpend => Icons.calendar_month_outlined,
    ReflectionTopic.goal => Icons.flag_outlined,
    ReflectionTopic.feelings => Icons.favorite_border,
  };
}

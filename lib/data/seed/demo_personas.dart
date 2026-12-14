import 'dart:math';

import 'package:impulse_stop/data/models/models.dart';

/// Demo personas so the app can be shown without onboarding every time.
///
/// Merchant names are fictional (`*.example`) on purpose. History entries
/// are generated relative to "now" so month-to-date numbers always look
/// realistic, whatever day the demo happens on.
enum DemoPersona {
  /// 20, student, spends mostly on fast fashion, saving for a trip.
  lisa('Lisa', '20 · student · saving for a trip'),

  /// 65, retired, likes electronics, saving for an environmental goal.
  bert('Bert', '65 · retired · saving for solar panels');

  const DemoPersona(this.displayName, this.tagline);

  final String displayName;
  final String tagline;

  UserProfile get profile => switch (this) {
    lisa => const UserProfile(
      name: 'Lisa',
      age: 20,
      currencyCode: 'SEK',
      monthlyIncome: 11000,
      monthlyBudget: 2500,
      hourlyWage: 155,
      categoryRanking: [
        SpendingCategory.fashion,
        SpendingCategory.foodAndDrink,
        SpendingCategory.beauty,
        SpendingCategory.entertainment,
        SpendingCategory.travel,
      ],
      goals: [
        Goal(
          id: 'lisa-goal-interrail',
          title: 'Interrail trip through Europe',
          targetAmount: 14000,
          savedAmount: 3900,
          why: 'A summer of trains, hostels and friends.',
        ),
        Goal(
          id: 'lisa-goal-buffer',
          title: 'Emergency buffer',
          targetAmount: 6000,
          savedAmount: 1400,
        ),
      ],
    ),
    bert => const UserProfile(
      name: 'Bert',
      age: 65,
      currencyCode: 'SEK',
      monthlyIncome: 24000,
      monthlyBudget: 4500,
      // Retired: no hourly wage, so reflections use budget framing instead.
      hourlyWage: 0,
      categoryRanking: [
        SpendingCategory.electronics,
        SpendingCategory.home,
        SpendingCategory.hobbies,
        SpendingCategory.foodAndDrink,
      ],
      goals: [
        Goal(
          id: 'bert-goal-solar',
          title: 'Solar panels for the roof',
          targetAmount: 68000,
          savedAmount: 30000,
          why: 'Leave a smaller footprint for the grandkids.',
        ),
        Goal(
          id: 'bert-goal-trees',
          title: 'Sponsor a local tree-planting day',
          targetAmount: 3500,
          savedAmount: 950,
        ),
      ],
    ),
  };

  List<PurchaseConsideration> historyAsOf(DateTime now) {
    DateTime daysAgo(int days, {int hour = 19}) {
      // Keep seeded entries inside the current month where possible.
      final day = max(1, now.day - days);
      return DateTime(now.year, now.month, day, hour);
    }

    PurchaseConsideration entry(
      String id,
      int days, {
      required ReflectionOutcome outcome,
      String? item,
      double? price,
      String? merchant,
      SpendingCategory? category,
    }) {
      final at = daysAgo(days);
      return PurchaseConsideration(
        id: '${name}_$id',
        createdAt: at,
        decidedAt: at.add(const Duration(minutes: 3)),
        itemName: item,
        price: price,
        merchant: merchant,
        category: category,
        outcome: outcome,
      );
    }

    return switch (this) {
      lisa => [
        entry(
          'h1',
          1,
          item: 'Oversized denim jacket',
          price: 649,
          merchant: 'quickthreads.example',
          category: SpendingCategory.fashion,
          outcome: ReflectionOutcome.skipped,
        ),
        entry(
          'h2',
          3,
          item: 'Set of 3 basic tops',
          price: 269,
          merchant: 'quickthreads.example',
          category: SpendingCategory.fashion,
          outcome: ReflectionOutcome.bought,
        ),
        entry(
          'h3',
          5,
          item: 'Platform sneakers',
          price: 899,
          merchant: 'trendcart.example',
          category: SpendingCategory.fashion,
          outcome: ReflectionOutcome.decideLater,
        ),
        entry(
          'h4',
          8,
          item: 'Concert ticket',
          price: 499,
          merchant: 'tickets.example',
          category: SpendingCategory.entertainment,
          outcome: ReflectionOutcome.bought,
        ),
        entry(
          'h5',
          10,
          item: 'Summer dress',
          price: 389,
          merchant: 'trendcart.example',
          category: SpendingCategory.fashion,
          outcome: ReflectionOutcome.bought,
        ),
      ],
      bert => [
        entry(
          'h1',
          2,
          item: 'Noise-cancelling headphones',
          price: 2699,
          merchant: 'gadgethub.example',
          category: SpendingCategory.electronics,
          outcome: ReflectionOutcome.skipped,
        ),
        entry(
          'h2',
          4,
          item: 'Smart plug 4-pack',
          price: 449,
          merchant: 'gadgethub.example',
          category: SpendingCategory.electronics,
          outcome: ReflectionOutcome.bought,
        ),
        entry(
          'h3',
          9,
          item: 'Cordless hedge trimmer',
          price: 1399,
          merchant: 'gardenworld.example',
          category: SpendingCategory.home,
          outcome: ReflectionOutcome.bought,
        ),
        entry(
          'h4',
          12,
          // Simulates a failed extraction: no name, no price.
          merchant: 'gadgethub.example',
          outcome: ReflectionOutcome.decideLater,
        ),
      ],
    };
  }

  List<SiteRule> get siteRules => switch (this) {
    lisa => const [
      SiteRule(
        id: 'lisa-rule-1',
        domain: 'quickthreads.example',
        type: SiteRuleType.blacklist,
      ),
      SiteRule(
        id: 'lisa-rule-2',
        domain: 'campusbooks.example',
        type: SiteRuleType.whitelist,
      ),
    ],
    bert => const [
      SiteRule(
        id: 'bert-rule-1',
        domain: 'gadgethub.example',
        type: SiteRuleType.blacklist,
      ),
      SiteRule(
        id: 'bert-rule-2',
        domain: 'pharmacy.example',
        type: SiteRuleType.whitelist,
      ),
    ],
  };
}

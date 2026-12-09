
import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/purchase_consideration.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/data/models/spending_category.dart';
import 'package:impulse_stop/data/models/user_profile.dart';
import 'package:impulse_stop/services/commitments/commitment_policy.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';

class FakeTrigger implements PurchaseTrigger {
  FakeTrigger({required this.occurredAt, this.price});

  @override
  final DateTime occurredAt;

  @override
  final double? price;

  @override
  String get id => 'test';

  @override
  String? get itemName => 'Test product';

  @override
  String? get merchant => 'shop.example';

  @override
  SpendingCategory? get categoryHint => null;
}

UserProfile makeProfile({
  double cap = 0,
  bool weekends = false,
}) => UserProfile(
  name: 'Test',
  monthlyIncome: 3000,
  monthlyBudget: 1000,
  hourlyWage: 0,
  categoryRanking: const [],
  goals: const [],
  commitmentMonthlyCap: cap,
  commitmentNoBuyWeekends: weekends,
);

void main() {
  test('monthly cap is triggered when purchase exceeds limit', () {
    final trigger = FakeTrigger(
      occurredAt: DateTime(2026, 12, 9),
      price: 200,
    );

    final history = [
      PurchaseConsideration(
        id: '1',
        createdAt: DateTime(2026, 12, 2),
        price: 900,
        outcome: ReflectionOutcome.bought,
      ),
    ];

    expect(
      evaluateCommitment(
        trigger: trigger,
        profile: makeProfile(cap: 1000),
        history: history,
      ),
      CommitmentViolation.monthlyCap,
    );
  });

  test('no-buy weekend is triggered on Saturday', () {
    final trigger = FakeTrigger(
      occurredAt: DateTime(2026, 12, 12),
      price: 20,
    );

    expect(
      evaluateCommitment(
        trigger: trigger,
        profile: makeProfile(weekends: true),
        history: const [],
      ),
      CommitmentViolation.noBuyWeekend,
    );
  });

  test('old month purchases do not count toward current cap', () {
    final trigger = FakeTrigger(
      occurredAt: DateTime(2026, 12, 9),
      price: 100,
    );

    final history = [
      PurchaseConsideration(
        id: '1',
        createdAt: DateTime(2026, 11, 30),
        price: 900,
        outcome: ReflectionOutcome.bought,
      ),
    ];

    expect(
      evaluateCommitment(
        trigger: trigger,
        profile: makeProfile(cap: 1000),
        history: history,
      ),
      CommitmentViolation.none,
    );
  });
}

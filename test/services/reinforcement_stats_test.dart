import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';

final _december = DateTime(2026, 12, 11);

PurchaseConsideration _c({
  required String id,
  required DateTime on,
  ReflectionOutcome? outcome,
  double? price,
  DateTime? decidedAt,
}) => PurchaseConsideration(
  id: id,
  createdAt: on,
  decidedAt: outcome == null ? null : (decidedAt ?? on),
  outcome: outcome,
  price: price,
);

UserProfile _profile({List<Goal> goals = const [], double hourlyWage = 0}) =>
    UserProfile(
      name: 'Lisa',
      monthlyIncome: 12000,
      monthlyBudget: 2000,
      hourlyWage: hourlyWage,
      categoryRanking: const [],
      goals: goals,
      currencyCode: 'SEK',
    );

ReinforcementStats _statsFrom(
  List<PurchaseConsideration> history, {
  UserProfile? profile,
}) => ReinforcementStats.from(
  profile: profile ?? _profile(),
  history: history,
  now: _december,
);

void main() {
  group('counting this month', () {
    test('counts only let-go reflections decided this month', () {
      final stats = _statsFrom([
        _c(
          id: 'a',
          on: DateTime(2026, 12, 2),
          outcome: ReflectionOutcome.skipped,
          price: 300,
        ),
        _c(
          id: 'b',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
          price: 150,
        ),
        _c(
          id: 'old',
          on: DateTime(2026, 11, 20),
          outcome: ReflectionOutcome.skipped,
          price: 900,
        ),
        _c(
          id: 'bought',
          on: DateTime(2026, 12, 5),
          outcome: ReflectionOutcome.bought,
          price: 500,
        ),
      ]);

      expect(stats.letGoThisMonth, 2);
      expect(stats.amountLetGoThisMonth, 450);
    });

    test('postponements are counted apart and never added to let-go', () {
      final stats = _statsFrom([
        _c(
          id: 'parked',
          on: DateTime(2026, 12, 4),
          outcome: ReflectionOutcome.decideLater,
          price: 800,
        ),
        _c(
          id: 'letgo',
          on: DateTime(2026, 12, 6),
          outcome: ReflectionOutcome.skipped,
          price: 200,
        ),
      ]);

      // A postponed item may still be bought later, so it is never reported
      // as an avoided purchase.
      expect(stats.letGoThisMonth, 1);
      expect(stats.postponedThisMonth, 1);
      expect(stats.amountLetGoThisMonth, 200);
    });

    test('buckets by the decision date, not the date first considered', () {
      final stats = _statsFrom([
        _c(
          id: 'slept-on-it',
          on: DateTime(2026, 11, 29),
          outcome: ReflectionOutcome.skipped,
          decidedAt: DateTime(2026, 12, 2),
          price: 700,
        ),
      ]);

      expect(stats.letGoThisMonth, 1);
      expect(stats.amountLetGoThisMonth, 700);
    });

    test('an unreadable price counts as zero, not as a crash', () {
      final stats = _statsFrom([
        _c(
          id: 'no-price',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      expect(stats.letGoThisMonth, 1);
      expect(stats.hasLetGoThisMonth, isTrue);
      expect(stats.amountLetGoThisMonth, 0);
      expect(stats.hasAmount, isFalse);
    });

    test('an empty history celebrates nothing', () {
      final stats = _statsFrom(const []);

      expect(stats.letGoThisMonth, 0);
      expect(stats.hasLetGoThisMonth, isFalse);
      expect(stats.letGoStreak, 0);
      expect(stats.hasStreak, isFalse);
    });
  });

  group('letGoStreakOf', () {
    test('counts back to the most recent purchase and stops there', () {
      final streak = letGoStreakOf([
        _c(
          id: '1',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
        _c(
          id: '2',
          on: DateTime(2026, 12, 8),
          outcome: ReflectionOutcome.skipped,
        ),
        _c(
          id: '3',
          on: DateTime(2026, 12, 7),
          outcome: ReflectionOutcome.bought,
        ),
        _c(
          id: '4',
          on: DateTime(2026, 12, 6),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      expect(streak, 2);
    });

    test('a postponement is neutral: it neither extends nor breaks a run', () {
      final streak = letGoStreakOf([
        _c(
          id: '1',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
        _c(
          id: '2',
          on: DateTime(2026, 12, 8),
          outcome: ReflectionOutcome.decideLater,
        ),
        _c(
          id: '3',
          on: DateTime(2026, 12, 7),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      // Postponing is one of the three outcomes the app offers, so it is
      // never penalised.
      expect(streak, 2);
    });

    test('a purchase as the latest decision means no current run', () {
      final streak = letGoStreakOf([
        _c(
          id: 'latest',
          on: DateTime(2026, 12, 10),
          outcome: ReflectionOutcome.bought,
        ),
        _c(
          id: 'earlier',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      expect(streak, 0);
    });

    test('reflections still in progress are ignored', () {
      final streak = letGoStreakOf([
        _c(id: 'open', on: DateTime(2026, 12, 11)),
        _c(
          id: 'done',
          on: DateTime(2026, 12, 10),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      expect(streak, 1);
    });

    test('order of the input list does not matter', () {
      final unordered = [
        _c(
          id: 'old',
          on: DateTime(2026, 12),
          outcome: ReflectionOutcome.bought,
        ),
        _c(
          id: 'new',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
        _c(
          id: 'mid',
          on: DateTime(2026, 12, 5),
          outcome: ReflectionOutcome.skipped,
        ),
      ];

      expect(letGoStreakOf(unordered), 2);
      expect(letGoStreakOf(unordered.reversed), 2);
    });

    test('one let-go is an event; two is a pattern worth naming', () {
      final one = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);
      final two = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 9),
          outcome: ReflectionOutcome.skipped,
        ),
        _c(
          id: '2',
          on: DateTime(2026, 12, 8),
          outcome: ReflectionOutcome.skipped,
        ),
      ]);

      expect(one.hasStreak, isFalse);
      expect(one.isFirstThisMonth, isTrue);
      expect(two.hasStreak, isTrue);
    });
  });

  group('goal progress', () {
    Goal goal({double target = 8000, double saved = 2000}) => Goal(
      id: 'g',
      title: 'Trip to Lisbon',
      targetAmount: target,
      savedAmount: saved,
    );

    test('reports this month against what is left on the goal', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 600,
        ),
      ], profile: _profile(goals: [goal()]));

      // 600 let go against the 6000 still to go.
      expect(stats.shareOfGoalRemaining, closeTo(0.1, 1e-9));
    });

    test('is null without a goal', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 600,
        ),
      ]);

      expect(stats.shareOfGoalRemaining, isNull);
    });

    test('is null once the goal is already funded', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 600,
        ),
      ], profile: _profile(goals: [goal(saved: 8000)]));

      expect(stats.shareOfGoalRemaining, isNull);
    });

    test('is null when no prices could be read', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
        ),
      ], profile: _profile(goals: [goal()]));

      expect(stats.shareOfGoalRemaining, isNull);
    });

    test('never exceeds the whole of what is left', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 99000,
        ),
      ], profile: _profile(goals: [goal()]));

      expect(stats.shareOfGoalRemaining, 1.0);
    });
  });

  group('hours of work', () {
    test('converts the amount let go at the hourly wage', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 300,
        ),
      ], profile: _profile(hourlyWage: 150));

      expect(stats.hoursLetGo, 2);
    });

    test('is null for a user with no hourly wage', () {
      final stats = _statsFrom([
        _c(
          id: '1',
          on: DateTime(2026, 12, 3),
          outcome: ReflectionOutcome.skipped,
          price: 300,
        ),
      ]);

      expect(stats.hoursLetGo, isNull);
    });
  });
}

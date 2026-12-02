import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/models.dart';

PurchaseConsideration _consideration({
  required String id,
  required DateTime createdAt,
  DateTime? decidedAt,
  ReflectionOutcome? outcome,
  double? price,
  SpendingCategory? category,
}) => PurchaseConsideration(
  id: id,
  createdAt: createdAt,
  decidedAt: decidedAt,
  outcome: outcome,
  price: price,
  category: category,
);

void main() {
  group('inMonthOf buckets by the decision date', () {
    test('a decide-later resolved next month counts in the decision month', () {
      // Considered 28 Nov, bought 3 Dec: the money left in December.
      final history = [
        _consideration(
          id: 'jacket',
          createdAt: DateTime(2026, 11, 28, 20),
          decidedAt: DateTime(2026, 12, 3, 9),
          outcome: ReflectionOutcome.bought,
          price: 900,
          category: SpendingCategory.fashion,
        ),
      ];

      expect(history.totalInMonth(DateTime(2026, 11)), 0);
      expect(history.totalInMonth(DateTime(2026, 12)), 900);
    });

    test('a reflection crossing midnight into a new month counts once', () {
      final history = [
        _consideration(
          id: 'tablet',
          createdAt: DateTime(2026, 11, 30, 23, 59),
          decidedAt: DateTime(2026, 12, 1, 0, 2),
          outcome: ReflectionOutcome.bought,
          price: 4000,
        ),
      ];

      expect(history.inMonthOf(DateTime(2026, 11)), isEmpty);
      expect(history.inMonthOf(DateTime(2026, 12)).map((c) => c.id), ['tablet']);
    });

    test('falls back to createdAt when there is no decision yet', () {
      final history = [
        _consideration(id: 'open', createdAt: DateTime(2026, 12, 2, 14)),
      ];

      expect(history.inMonthOf(DateTime(2026, 12)).map((c) => c.id), ['open']);
      expect(history.inMonthOf(DateTime(2026, 11)), isEmpty);
    });

    test('skipped purchases do not count towards spending', () {
      final history = [
        _consideration(
          id: 'skipped',
          createdAt: DateTime(2026, 12),
          decidedAt: DateTime(2026, 12),
          outcome: ReflectionOutcome.skipped,
          price: 500,
        ),
      ];

      expect(history.totalInMonth(DateTime(2026, 12)), 0);
      expect(
        history.totalInMonth(
          DateTime(2026, 12),
          outcome: ReflectionOutcome.skipped,
        ),
        500,
      );
    });

    test('a missing price counts as zero, not as a crash', () {
      final history = [
        _consideration(
          id: 'unreadable',
          createdAt: DateTime(2026, 12),
          decidedAt: DateTime(2026, 12),
          outcome: ReflectionOutcome.bought,
        ),
      ];

      expect(history.totalInMonth(DateTime(2026, 12)), 0);
    });

    test('category filter only totals that category', () {
      final history = [
        _consideration(
          id: 'shirt',
          createdAt: DateTime(2026, 12),
          decidedAt: DateTime(2026, 12),
          outcome: ReflectionOutcome.bought,
          price: 300,
          category: SpendingCategory.fashion,
        ),
        _consideration(
          id: 'headphones',
          createdAt: DateTime(2026, 12, 2),
          decidedAt: DateTime(2026, 12, 2),
          outcome: ReflectionOutcome.bought,
          price: 1200,
          category: SpendingCategory.electronics,
        ),
      ];

      expect(
        history.totalInMonth(
          DateTime(2026, 12),
          category: SpendingCategory.fashion,
        ),
        300,
      );
      expect(history.totalInMonth(DateTime(2026, 12)), 1500);
    });
  });
}

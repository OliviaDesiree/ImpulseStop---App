import 'package:flutter/foundation.dart';
import 'package:impulse_stop/data/models/models.dart';

/// A fake product on the simulated shop page. Any field may be `null` to
/// reproduce a failed extraction from a real shop page.
@immutable
class DemoProduct {
  const DemoProduct({
    required this.id,
    required this.description,
    this.name,
    this.price,
    this.merchant,
    this.category,
  });

  final String id;
  final String? name;
  final double? price;
  final String? merchant;
  final SpendingCategory? category;
  final String description;
}

/// Catalogue for the simulated checkout. Merchants are fictional.
abstract final class DemoProducts {
  static const all = <DemoProduct>[
    DemoProduct(
      id: 'denim-jacket',
      name: 'Oversized denim jacket',
      price: 649,
      merchant: 'quickthreads.example',
      category: SpendingCategory.fashion,
      description: 'Limited drop. Only 3 left in your size!',
    ),
    DemoProduct(
      id: 'sneakers',
      name: 'Platform sneakers',
      price: 899,
      merchant: 'trendcart.example',
      category: SpendingCategory.fashion,
      description: 'Trending this week.',
    ),
    DemoProduct(
      id: 'headphones',
      name: 'Noise-cancelling headphones',
      price: 2699,
      merchant: 'gadgethub.example',
      category: SpendingCategory.electronics,
      description: 'New model, 40-hour battery.',
    ),
    DemoProduct(
      id: 'smartwatch',
      name: 'Fitness smartwatch',
      price: 1999,
      merchant: 'gadgethub.example',
      category: SpendingCategory.electronics,
      description: 'Flash sale ends in 2 hours.',
    ),
    DemoProduct(
      id: 'textbook',
      name: 'Statistics textbook',
      price: 459,
      merchant: 'campusbooks.example',
      category: SpendingCategory.other,
      description: 'Whitelisted for Lisa: no pause expected.',
    ),
    DemoProduct(
      id: 'vitamins',
      name: 'Vitamin D, 90 tablets',
      price: 139,
      merchant: 'pharmacy.example',
      category: SpendingCategory.other,
      description: 'Whitelisted for Bert: no pause expected.',
    ),
    DemoProduct(
      id: 'broken-listing',
      merchant: 'somewhere.example',
      description:
          "Simulates a page where the extension couldn't read the name or "
          'price.',
    ),
  ];

  static DemoProduct? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// A product in the user's top-ranked category, so demos feel relevant.
  static DemoProduct suggestedFor(UserProfile? profile) {
    final top = profile?.categoryRanking.firstOrNull;
    return all.firstWhere((p) => p.category == top, orElse: () => all.first);
  }
}

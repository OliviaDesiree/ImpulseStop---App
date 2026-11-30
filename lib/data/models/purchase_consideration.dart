import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/data/models/spending_category.dart';

/// One moment where the user considered a purchase, and how it ended.
///
/// This is both the reflection history *and* (for entries with
/// [ReflectionOutcome.bought]) the spending history the reflection engine
/// uses for month-to-date totals.
///
/// [itemName], [price], [merchant] and [category] are all optional because
/// extraction from a shop page can fail. Every consumer must degrade
/// gracefully when they're missing.
@immutable
class PurchaseConsideration {
  const PurchaseConsideration({
    required this.id,
    required this.createdAt,
    this.itemName,
    this.price,
    this.merchant,
    this.category,
    this.outcome,
    this.decidedAt,
    this.note,
  });

  factory PurchaseConsideration.fromJson(Map<String, Object?> json) =>
      PurchaseConsideration(
        id: json['id']! as String,
        createdAt: DateTime.parse(json['createdAt']! as String),
        itemName: json['itemName'] as String?,
        price: (json['price'] as num?)?.toDouble(),
        merchant: json['merchant'] as String?,
        category: SpendingCategory.tryParse(json['category']),
        outcome: ReflectionOutcome.tryParse(json['outcome']),
        decidedAt: switch (json['decidedAt']) {
          final String s => DateTime.parse(s),
          _ => null,
        },
        note: json['note'] as String?,
      );

  final String id;
  final DateTime createdAt;
  final String? itemName;
  final double? price;
  final String? merchant;
  final SpendingCategory? category;

  /// `null` while the reflection is still in progress.
  final ReflectionOutcome? outcome;
  final DateTime? decidedAt;

  /// Optional free-text the user wrote during reflection.
  final String? note;

  bool get isBought => outcome == ReflectionOutcome.bought;

  bool get hasItemName => itemName != null && itemName!.trim().isNotEmpty;

  bool get hasPrice => price != null && price! > 0;

  PurchaseConsideration copyWith({
    String? itemName,
    double? price,
    String? merchant,
    SpendingCategory? category,
    ReflectionOutcome? outcome,
    DateTime? decidedAt,
    String? note,
  }) => PurchaseConsideration(
    id: id,
    createdAt: createdAt,
    itemName: itemName ?? this.itemName,
    price: price ?? this.price,
    merchant: merchant ?? this.merchant,
    category: category ?? this.category,
    outcome: outcome ?? this.outcome,
    decidedAt: decidedAt ?? this.decidedAt,
    note: note ?? this.note,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'itemName': itemName,
    'price': price,
    'merchant': merchant,
    'category': category?.name,
    'outcome': outcome?.name,
    'decidedAt': decidedAt?.toIso8601String(),
    'note': note,
  };

  @override
  bool operator ==(Object other) =>
      other is PurchaseConsideration &&
      other.id == id &&
      other.createdAt == createdAt &&
      other.itemName == itemName &&
      other.price == price &&
      other.merchant == merchant &&
      other.category == category &&
      other.outcome == outcome &&
      other.decidedAt == decidedAt &&
      other.note == note;

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    itemName,
    price,
    merchant,
    category,
    outcome,
    decidedAt,
    note,
  );
}

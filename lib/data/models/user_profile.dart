import 'package:flutter/foundation.dart';

import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/data/models/goal.dart';
import 'package:impulse_stop/data/models/spending_category.dart';

/// Everything the user told us during onboarding. Stored on-device only.
@immutable
class UserProfile {
  const UserProfile({
    required this.name,
    required this.monthlyIncome,
    required this.monthlyBudget,
    required this.hourlyWage,
    required this.categoryRanking,
    required this.goals,
    this.age,
    this.currencyCode = kDefaultCurrencyCode,
    this.coachTone = 'calm',
  });

  factory UserProfile.fromJson(Map<String, Object?> json) => UserProfile(
    name: json['name']! as String,
    age: json['age'] as int?,
    // roundToWholeUnit also repairs profiles saved before the sliders
    // snapped, so an old 2843.287 budget stops showing decimals.
    monthlyIncome: roundToWholeUnit((json['monthlyIncome']! as num).toDouble()),
    monthlyBudget: roundToWholeUnit((json['monthlyBudget']! as num).toDouble()),
    hourlyWage: roundToWholeUnit((json['hourlyWage']! as num).toDouble()),
    categoryRanking: [
      for (final name in json['categoryRanking']! as List<Object?>)
        ?SpendingCategory.tryParse(name),
    ],
    goals: [
      for (final goal in json['goals']! as List<Object?>)
        Goal.fromJson(goal! as Map<String, Object?>),
    ],
    currencyCode: json['currencyCode'] as String? ?? kDefaultCurrencyCode,
    coachTone: json['coachTone'] as String? ?? 'calm',
  );

  final String name;
  final int? age;

  /// Net monthly income. Entered with a slider, never a typed number.
  final double monthlyIncome;

  /// What the user wants to allow themselves for discretionary spending.
  final double monthlyBudget;

  /// Used for "this costs N hours of work". `0` means "not applicable"
  /// (e.g. retired, or prefers not to say); the reflection engine then
  /// falls back to framing cost as a share of the monthly budget.
  final double hourlyWage;

  /// Categories ordered from "where most of my money goes" downwards.
  final List<SpendingCategory> categoryRanking;

  /// Savings goals, most important first.
  final List<Goal> goals;

  final String currencyCode;

  /// How the AI coach words its reflections: `calm`, `direct` or
  /// `sciencebased`. Kept on the profile rather than in memory alone, so
  /// the choice made during onboarding survives a restart.
  final String coachTone;

  Goal? get topGoal => goals.isEmpty ? null : goals.first;

  bool get hasHourlyWage => hourlyWage > 0;

  UserProfile copyWith({
    String? name,
    int? age,
    double? monthlyIncome,
    double? monthlyBudget,
    double? hourlyWage,
    List<SpendingCategory>? categoryRanking,
    List<Goal>? goals,
    String? currencyCode,
    String? coachTone,
  }) => UserProfile(
    name: name ?? this.name,
    age: age ?? this.age,
    monthlyIncome: monthlyIncome ?? this.monthlyIncome,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    hourlyWage: hourlyWage ?? this.hourlyWage,
    categoryRanking: categoryRanking ?? this.categoryRanking,
    goals: goals ?? this.goals,
    currencyCode: currencyCode ?? this.currencyCode,
    coachTone: coachTone ?? this.coachTone,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'age': age,
    'monthlyIncome': monthlyIncome,
    'monthlyBudget': monthlyBudget,
    'hourlyWage': hourlyWage,
    'categoryRanking': [for (final c in categoryRanking) c.name],
    'goals': [for (final g in goals) g.toJson()],
    'currencyCode': currencyCode,
    'coachTone': coachTone,
  };

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.name == name &&
      other.age == age &&
      other.monthlyIncome == monthlyIncome &&
      other.monthlyBudget == monthlyBudget &&
      other.hourlyWage == hourlyWage &&
      listEquals(other.categoryRanking, categoryRanking) &&
      listEquals(other.goals, goals) &&
      other.currencyCode == currencyCode &&
      other.coachTone == coachTone;

  @override
  int get hashCode => Object.hash(
    name,
    age,
    monthlyIncome,
    monthlyBudget,
    hourlyWage,
    Object.hashAll(categoryRanking),
    Object.hashAll(goals),
    currencyCode,
    coachTone,
  );
}

import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/goal.dart';
import 'package:impulse_stop/data/models/spending_category.dart';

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
    this.currencyCode = 'EUR',
    this.commitmentMonthlyCap = 0,
    this.commitmentNoBuyWeekends = false,
  });

  factory UserProfile.fromJson(Map<String, Object?> json) => UserProfile(
    name: json['name']! as String,
    age: json['age'] as int?,
    monthlyIncome: (json['monthlyIncome']! as num).toDouble(),
    monthlyBudget: (json['monthlyBudget']! as num).toDouble(),
    hourlyWage: (json['hourlyWage']! as num).toDouble(),
    categoryRanking: [
      for (final name in json['categoryRanking']! as List<Object?>)
        ?SpendingCategory.tryParse(name),
    ],
    goals: [
      for (final goal in json['goals']! as List<Object?>)
        Goal.fromJson(goal! as Map<String, Object?>),
    ],
    currencyCode: json['currencyCode'] as String? ?? 'EUR',
    commitmentMonthlyCap:
        (json['commitmentMonthlyCap'] as num?)?.toDouble() ?? 0,
    commitmentNoBuyWeekends:
        json['commitmentNoBuyWeekends'] as bool? ?? false,
  );

  final String name;
  final int? age;
  final double monthlyIncome;
  final double monthlyBudget;
  final double hourlyWage;
  final List<SpendingCategory> categoryRanking;
  final List<Goal> goals;
  final String currencyCode;

  /// 0 means that the commitment is disabled.
  final double commitmentMonthlyCap;

  /// Pause discretionary purchases during weekends.
  final bool commitmentNoBuyWeekends;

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
    double? commitmentMonthlyCap,
    bool? commitmentNoBuyWeekends,
  }) => UserProfile(
    name: name ?? this.name,
    age: age ?? this.age,
    monthlyIncome: monthlyIncome ?? this.monthlyIncome,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    hourlyWage: hourlyWage ?? this.hourlyWage,
    categoryRanking: categoryRanking ?? this.categoryRanking,
    goals: goals ?? this.goals,
    currencyCode: currencyCode ?? this.currencyCode,
    commitmentMonthlyCap:
        commitmentMonthlyCap ?? this.commitmentMonthlyCap,
    commitmentNoBuyWeekends:
        commitmentNoBuyWeekends ?? this.commitmentNoBuyWeekends,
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
    'commitmentMonthlyCap': commitmentMonthlyCap,
    'commitmentNoBuyWeekends': commitmentNoBuyWeekends,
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
      other.commitmentMonthlyCap == commitmentMonthlyCap &&
      other.commitmentNoBuyWeekends == commitmentNoBuyWeekends;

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
    commitmentMonthlyCap,
    commitmentNoBuyWeekends,
  );
}

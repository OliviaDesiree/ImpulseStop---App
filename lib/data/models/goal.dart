import 'package:flutter/foundation.dart';

import 'package:impulse_stop/core/format/money.dart';

/// A savings goal. The first goal in [UserProfile.goals] is the user's
/// "top goal" and is what the reflection engine refers to.
@immutable
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    this.savedAmount = 0,
    this.why,
  });

  factory Goal.fromJson(Map<String, Object?> json) => Goal(
    id: json['id']! as String,
    title: json['title']! as String,
    targetAmount: roundToWholeUnit(
      (json['targetAmount']! as num).toDouble(),
    ),
    savedAmount: roundToWholeUnit(
      (json['savedAmount'] as num?)?.toDouble() ?? 0,
    ),
    why: json['why'] as String?,
  );

  final String id;
  final String title;
  final double targetAmount;
  final double savedAmount;

  /// Optional, in the user's own words: why this goal matters to them.
  final String? why;

  /// Progress in the range 0..1.
  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0, 1);

  double get remaining =>
      (targetAmount - savedAmount).clamp(0, double.infinity);

  Goal copyWith({
    String? title,
    double? targetAmount,
    double? savedAmount,
    String? why,
  }) => Goal(
    id: id,
    title: title ?? this.title,
    targetAmount: targetAmount ?? this.targetAmount,
    savedAmount: savedAmount ?? this.savedAmount,
    why: why ?? this.why,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'why': why,
  };

  @override
  bool operator ==(Object other) =>
      other is Goal &&
      other.id == id &&
      other.title == title &&
      other.targetAmount == targetAmount &&
      other.savedAmount == savedAmount &&
      other.why == why;

  @override
  int get hashCode => Object.hash(id, title, targetAmount, savedAmount, why);
}

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/core/util/ids.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';

/// Onboarding steps, in order. Reorder or add steps here; the screen
/// renders whatever the current step is.
enum OnboardingStep { welcome, income, budget, categories, goal, wage }

/// The in-progress answers. Nothing is persisted until [finish].
@immutable
class OnboardingDraft {
  const OnboardingDraft({
    this.stepIndex = 0,
    this.name = '',
    this.monthlyIncome = 1200,
    this.monthlyBudget = 250,
    this.ranking = SpendingCategory.values,
    this.goalTitle = '',
    this.goalTarget = 500,
    this.hourlyWage = 0,
  });

  final int stepIndex;
  final String name;
  final double monthlyIncome;
  final double monthlyBudget;
  final List<SpendingCategory> ranking;
  final String goalTitle;
  final double goalTarget;
  final double hourlyWage;

  OnboardingStep get step => OnboardingStep.values[stepIndex];

  bool get isFirst => stepIndex == 0;

  bool get isLast => stepIndex == OnboardingStep.values.length - 1;

  /// 0..1, for the progress indicator.
  double get progress => (stepIndex + 1) / OnboardingStep.values.length;

  UserProfile toProfile() => UserProfile(
    name: name.trim().isEmpty ? 'Friend' : name.trim(),
    monthlyIncome: monthlyIncome,
    monthlyBudget: min(monthlyBudget, monthlyIncome),
    hourlyWage: hourlyWage,
    categoryRanking: ranking,
    goals: [
      if (goalTitle.trim().isNotEmpty)
        Goal(id: newId(), title: goalTitle.trim(), targetAmount: goalTarget),
    ],
  );

  OnboardingDraft copyWith({
    int? stepIndex,
    String? name,
    double? monthlyIncome,
    double? monthlyBudget,
    List<SpendingCategory>? ranking,
    String? goalTitle,
    double? goalTarget,
    double? hourlyWage,
  }) => OnboardingDraft(
    stepIndex: stepIndex ?? this.stepIndex,
    name: name ?? this.name,
    monthlyIncome: monthlyIncome ?? this.monthlyIncome,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    ranking: ranking ?? this.ranking,
    goalTitle: goalTitle ?? this.goalTitle,
    goalTarget: goalTarget ?? this.goalTarget,
    hourlyWage: hourlyWage ?? this.hourlyWage,
  );
}

class OnboardingController extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  void next() {
    if (!state.isLast) state = state.copyWith(stepIndex: state.stepIndex + 1);
  }

  void back() {
    if (!state.isFirst) state = state.copyWith(stepIndex: state.stepIndex - 1);
  }

  void setName(String value) => state = state.copyWith(name: value);

  /// Keeps the budget within the income.
  void setIncome(double value) => state = state.copyWith(
    monthlyIncome: value,
    monthlyBudget: min(state.monthlyBudget, value),
  );

  void setBudget(double value) =>
      state = state.copyWith(monthlyBudget: min(value, state.monthlyIncome));

  void setRanking(List<SpendingCategory> value) =>
      state = state.copyWith(ranking: value);

  void setGoalTitle(String value) => state = state.copyWith(goalTitle: value);

  void setGoalTarget(double value) => state = state.copyWith(goalTarget: value);

  void setHourlyWage(double value) => state = state.copyWith(hourlyWage: value);

  /// Saves the profile. The router notices the new profile and leaves
  /// onboarding on its own; the screen doesn't navigate.
  Future<void> finish() =>
      ref.read(profileRepositoryProvider).save(state.toProfile());

  /// Skips onboarding with a ready-made persona (for demos and testing).
  Future<void> usePersona(DemoPersona persona) => ref
      .read(localDataServiceProvider)
      .loadPersona(persona, ref.read(clockProvider)());
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/core/util/ids.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';

/// Every edit or deletion the Settings feature can make. Widgets call these
/// and never touch repositories directly.
class SettingsActions {
  SettingsActions(this._ref);

  final Ref _ref;

  Future<void> updateProfile(UserProfile Function(UserProfile) edit) async {
    final repo = _ref.read(profileRepositoryProvider);
    final current = repo.current;
    if (current == null) return;
    await repo.save(edit(current));
  }

  /// Inserts or replaces a goal by id. New goals go to the end.
  Future<void> saveGoal(Goal goal) => updateProfile((p) {
    final exists = p.goals.any((g) => g.id == goal.id);
    return p.copyWith(
      goals: exists
          ? [for (final g in p.goals) g.id == goal.id ? goal : g]
          : [...p.goals, goal],
    );
  });

  Future<void> deleteGoal(String id) => updateProfile(
    (p) => p.copyWith(
      goals: [
        for (final g in p.goals)
          if (g.id != id) g,
      ],
    ),
  );

  /// The top goal is the one reflections refer to.
  Future<void> makeTopGoal(String id) => updateProfile((p) {
    final goal = p.goals.where((g) => g.id == id).firstOrNull;
    if (goal == null) return p;
    return p.copyWith(
      goals: [
        goal,
        for (final g in p.goals)
          if (g.id != id) g,
      ],
    );
  });

  /// Returns `false` if [input] doesn't contain a usable domain.
  Future<bool> addSiteRule(String input, SiteRuleType type) async {
    final domain = SiteRule.normalizeDomain(input);
    if (domain.isEmpty || !domain.contains('.')) return false;
    final repo = _ref.read(siteRuleRepositoryProvider);
    // One rule per domain: adding again moves it to the other list.
    final existing = repo.all.where((r) => r.domain == domain).firstOrNull;
    await repo.upsert(
      SiteRule(id: existing?.id ?? newId(), domain: domain, type: type),
    );
    return true;
  }

  Future<void> removeSiteRule(String id) =>
      _ref.read(siteRuleRepositoryProvider).delete(id);

  Future<void> clearHistory() =>
      _ref.read(reflectionHistoryRepositoryProvider).clear();

  /// Replaces all stored data with a demo persona.
  Future<void> loadPersona(DemoPersona persona) => _ref
      .read(localDataServiceProvider)
      .loadPersona(persona, _ref.read(clockProvider)());

  /// Wipes everything; the router then shows onboarding.
  Future<void> deleteEverything() =>
      _ref.read(localDataServiceProvider).deleteEverything();
}

final settingsActionsProvider = Provider<SettingsActions>(SettingsActions.new);

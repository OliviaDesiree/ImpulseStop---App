import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/services/reflection_engine/openai_reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';

/// The AI coach's tone, backed by the stored profile.
///
/// The profile is the source of truth: reading from it means the choice made
/// during onboarding is still in effect after a restart, and writing back
/// means changing it in Settings is remembered.
class CoachToneNotifier extends Notifier<String> {
  @override
  String build() => ref.watch(profileProvider)?.coachTone ?? 'calm';

  void setTone(String tone) {
    state = tone;
    unawaited(_persist(tone));
  }

  /// Saves the choice. Does nothing before onboarding has saved a profile:
  /// the draft carries the tone onto it at the end of the flow.
  Future<void> _persist(String tone) async {
    final profiles = ref.read(profileRepositoryProvider);
    final profile = profiles.current;
    if (profile == null || profile.coachTone == tone) return;
    await profiles.save(profile.copyWith(coachTone: tone));
  }
}

final coachToneProvider = NotifierProvider<CoachToneNotifier, String>(
  CoachToneNotifier.new,
);

final reflectionEngineProvider = Provider<ReflectionEngine>((ref) {
  final clock = ref.watch(clockProvider);
  final fallback = RuleBasedReflectionEngine(clock: clock);
  final tone = ref.watch(coachToneProvider);

  // The same clock as the fallback, so the month-to-date figure the model
  // is told about is the one the user is shown.
  return OpenAIReflectionEngine(fallback: fallback, tone: tone, clock: clock);
});

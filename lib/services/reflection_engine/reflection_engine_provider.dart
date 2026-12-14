import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/services/reflection_engine/openai_reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';

class CoachToneNotifier extends Notifier<String> {
  @override
  String build() => 'calm';

  void setTone(String tone) {
    state = tone;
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
  return OpenAIReflectionEngine(
    fallback: fallback,
    tone: tone,
    clock: clock,
  );
});

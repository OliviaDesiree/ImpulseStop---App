
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/services/reflection_engine/openai_reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';


final reflectionEngineProvider = Provider<ReflectionEngine>((ref) {
  final fallback = RuleBasedReflectionEngine(
    clock: ref.watch(clockProvider),
  );

  return OpenAIReflectionEngine(
    fallback: fallback,
  );
});

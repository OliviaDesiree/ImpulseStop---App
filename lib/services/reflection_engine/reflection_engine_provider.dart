import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';

/// The single place that decides which [ReflectionEngine] the app uses.
///
/// Swap to `LocalModelReflectionEngine(fallback: RuleBasedReflectionEngine())`
/// once the on-device model exists. Tests override this provider directly.
final reflectionEngineProvider = Provider<ReflectionEngine>(
  (ref) => RuleBasedReflectionEngine(clock: ref.watch(clockProvider)),
);

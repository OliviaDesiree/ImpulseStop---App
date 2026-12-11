import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/services/reinforcement/ai_encouragement_source.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_source.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';
import 'package:impulse_stop/services/reinforcement/template_encouragement_source.dart';

/// The offline source, exposed separately so the UI can build reinforcing
/// copy synchronously and never show a spinner where a greeting belongs.
final templateEncouragementSourceProvider =
    Provider<TemplateEncouragementSource>(
      (ref) => const TemplateEncouragementSource(),
    );

/// The source the app asks first. Overridden in tests.
final encouragementSourceProvider = Provider<EncouragementSource>(
  (ref) => AiEncouragementSource(
    fallback: ref.watch(templateEncouragementSourceProvider),
  ),
);

/// `null` only before onboarding, when there is no profile yet.
final reinforcementStatsProvider = Provider<ReinforcementStats?>((ref) {
  final profile = ref.watch(profileProvider);
  if (profile == null) return null;
  return ReinforcementStats.from(
    profile: profile,
    history: ref.watch(historyProvider),
    now: ref.watch(clockProvider)(),
  );
});

/// Instant, offline copy for [surface].
final templateEncouragementProvider =
    Provider.family<Encouragement?, EncouragementSurface>((ref, surface) {
      final stats = ref.watch(reinforcementStatsProvider);
      if (stats == null) return null;
      return ref
          .watch(templateEncouragementSourceProvider)
          .build(stats: stats, surface: surface);
    });

/// Model-written copy for [surface].
///
/// Deliberately not `autoDispose`: the result is cached for the session and
/// recomputed only when the facts behind it change, which keeps the backend
/// (and the OpenAI bill) at roughly one call per decision rather than one
/// per rebuild.
final encouragementProvider =
    FutureProvider.family<Encouragement, EncouragementSurface>((
      ref,
      surface,
    ) async {
      final stats = ref.watch(reinforcementStatsProvider);
      // Unreachable from the UI, which only renders past onboarding. The
      // error state is harmless: callers fall back to the template.
      if (stats == null) {
        throw StateError('No profile yet, so nothing to reinforce.');
      }
      return ref
          .watch(encouragementSourceProvider)
          .encourage(stats: stats, surface: surface);
    });

/// What the UI shows: the model's wording once it has arrived and passed its
/// guards, and the template until then. `null` only before onboarding.
///
/// Both reinforcement surfaces read this one provider, so the swap-in
/// behaviour is defined in a single place rather than in each widget.
final resolvedEncouragementProvider =
    Provider.family<Encouragement?, EncouragementSurface>((ref, surface) {
      final template = ref.watch(templateEncouragementProvider(surface));
      if (template == null) return null;
      // Pattern-matched rather than read through a convenience getter: the
      // name of that getter has moved between Riverpod versions.
      return switch (ref.watch(encouragementProvider(surface))) {
        AsyncData(:final value) => value,
        _ => template,
      };
    });

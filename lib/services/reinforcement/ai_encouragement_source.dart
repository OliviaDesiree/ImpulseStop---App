import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_copy_guidelines.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_source.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';

/// Asks the ImpulseStop backend to word the reinforcement message, and falls
/// back to [fallback] whenever the answer cannot be reached or cannot be
/// trusted.
///
/// The model is a **writer, not a calculator**. It receives the figures
/// already computed in [ReinforcementStats] and may only arrange words
/// around them. Three guards run before anything reaches the user:
///
///  * [EncouragementCopyGuidelines.isAcceptable] rejects guilt, deprivation
///    framing, streak-loss threats and over-long copy.
///  * [quotesOnlySuppliedNumbers] rejects a message containing any number we
///    did not send. "You're 80% of the way to Lisbon" when the real figure is
///    23% does more damage than a clumsy sentence ever could, because this
///    feature trades entirely on being believable.
///  * [timeout] is short. A greeting the user has to wait for is not a
///    greeting.
///
/// Privacy: the payload carries aggregates only — counts, amounts, the goal
/// title, the surface. No item names, no merchants, no URLs, no history and
/// not the user's name. The preliminary design review asked for sensitive
/// data to stay on the device; what is left here says nothing about *what*
/// the user nearly bought.
class AiEncouragementSource implements EncouragementSource {
  AiEncouragementSource({
    required this.fallback,
    http.Client? client,
    this.endpoint = defaultEndpoint,
    this.timeout = const Duration(seconds: 4),
  }) : _client = client ?? http.Client();

  /// The local backend that holds the OpenAI key. The key is never in the
  /// Flutter app.
  static const defaultEndpoint = 'http://localhost:3000/encouragement';

  /// Used whenever the backend cannot be trusted. Never null: this source
  /// must always resolve to a usable message.
  final EncouragementSource fallback;

  final String endpoint;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<Encouragement> encourage({
    required ReinforcementStats stats,
    required EncouragementSurface surface,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(factsFor(stats, surface)),
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw Exception('Backend returned ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw Exception('Expected a JSON object');

      final message = (decoded['message'] as String? ?? '').trim();
      final rawHighlight = (decoded['highlight'] as String?)?.trim();
      final highlight = (rawHighlight == null || rawHighlight.isEmpty)
          ? null
          : rawHighlight;

      if (!EncouragementCopyGuidelines.isAcceptable(message)) {
        throw Exception('Message failed the copy guidelines');
      }

      final allowed = allowedNumbers(stats);
      if (!quotesOnlySuppliedNumbers(message, allowed) ||
          (highlight != null &&
              !quotesOnlySuppliedNumbers(highlight, allowed))) {
        throw Exception('Message quoted a figure we did not supply');
      }

      return Encouragement(
        message: message,
        highlight: highlight,
        fromModel: true,
      );
    } on Object catch (error) {
      // Never leave the caller without a message: this copy sits on the
      // first frame of the home screen.
      debugPrint('AiEncouragementSource fell back: $error');
      return fallback.encourage(stats: stats, surface: surface);
    }
  }

  /// The complete set of facts that leaves the device.
  @visibleForTesting
  Map<String, Object?> factsFor(
    ReinforcementStats stats,
    EncouragementSurface surface,
  ) {
    final goal = stats.goal;
    final share = stats.shareOfGoalRemaining;
    final hours = stats.hoursLetGo;
    return {
      'surface': surface.name,
      'letGoThisMonth': stats.letGoThisMonth,
      'postponedThisMonth': stats.postponedThisMonth,
      'letGoStreak': stats.letGoStreak,
      'amountLetGoThisMonth': stats.amountLetGoThisMonth.round(),
      'currencyCode': stats.currencyCode,
      if (hours != null) 'hoursLetGo': double.parse(hours.toStringAsFixed(1)),
      if (goal != null) 'goalTitle': goal.title,
      if (goal != null) 'goalRemaining': goal.remaining.round(),
      if (share != null) 'goalSharePercent': (share * 100).round(),
    };
  }

  /// Every number the model is allowed to repeat back to us.
  @visibleForTesting
  Set<String> allowedNumbers(ReinforcementStats stats) {
    final goal = stats.goal;
    final share = stats.shareOfGoalRemaining;
    final hours = stats.hoursLetGo;
    return {
      ..._forms(stats.letGoThisMonth.toDouble()),
      ..._forms(stats.postponedThisMonth.toDouble()),
      ..._forms(stats.letGoStreak.toDouble()),
      ..._forms(stats.amountLetGoThisMonth),
      if (hours != null) ..._forms(hours),
      if (goal != null) ..._forms(goal.remaining),
      if (goal != null) ..._forms(goal.targetAmount),
      if (goal != null) ..._forms(goal.savedAmount),
      if (share != null) ..._forms((share * 100).roundToDouble()),
    };
  }

  /// True when every number in [text] is one we supplied.
  @visibleForTesting
  static bool quotesOnlySuppliedNumbers(String text, Set<String> allowed) =>
      _number
          .allMatches(text)
          .every((match) => allowed.contains(_normalise(match.group(0)!)));

  static final _number = RegExp(r'\d+(?:[.,]\d+)?');

  /// The written forms one figure may legitimately take, so rounding in the
  /// copy is not mistaken for invention.
  static Set<String> _forms(double value) => {
    _normalise('${value.round()}'),
    _normalise(value.toStringAsFixed(1)),
    _normalise('$value'),
  };

  static String _normalise(String raw) {
    final value = double.tryParse(raw.replaceAll(',', '.'));
    if (value == null) return raw;
    return value == value.roundToDouble()
        ? '${value.round()}'
        : value.toStringAsFixed(1);
  }
}

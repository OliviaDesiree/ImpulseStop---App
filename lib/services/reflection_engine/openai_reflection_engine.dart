import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/copy_guidelines.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_facts.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

/// Asks the ImpulseStop backend to word the reflection questions, over
/// context that was computed here on the device.
///
/// Two rules shape this engine:
///
///  * **The model is a writer, not a calculator.** It receives the figures
///    in [ReflectionFacts] already worked out and may only arrange words
///    around them. [ReflectionFacts.allowedNumbers] then rejects any answer
///    quoting a figure we did not supply.
///  * **The model adds to the local reflection, it does not replace it.**
///    The deterministic [InsightStep]s from [fallback] — hours of work,
///    month-to-date category spend, the user's own goal — are shown either
///    way. Before, a successful AI call discarded all of them, which made
///    switching the AI on *less* personal than leaving it off.
///
/// Anything unexpected (a timeout, a malformed answer, a guard trip) falls
/// back to the full local reflection, so the user always gets a flow.
class OpenAIReflectionEngine implements ReflectionEngine {
  OpenAIReflectionEngine({
    required this.fallback,
    this.tone = 'calm',
    this.endpoint = defaultEndpoint,
    this.timeout = const Duration(seconds: 15),
    Clock? clock,
    http.Client? client,
  }) : _clock = clock ?? DateTime.now,
       _client = client ?? http.Client();

  /// The local backend that holds the OpenAI key. The key is never in the
  /// Flutter app.
  static const defaultEndpoint = 'http://localhost:3000/reflection';

  /// Used whenever the backend cannot be reached or cannot be trusted.
  final ReflectionEngine fallback;

  final String tone;
  final String endpoint;
  final Duration timeout;
  final Clock _clock;
  final http.Client _client;

  static const _stepMeta = [
    (
      id: 'ai-immediate-need',
      title: 'Immediate need',
      topic: ReflectionTopic.pause,
    ),
    (
      id: 'ai-long-term-value',
      title: 'Long-term value',
      topic: ReflectionTopic.goal,
    ),
    (
      id: 'ai-trade-offs',
      title: 'Priorities & trade-offs',
      topic: ReflectionTopic.budget,
    ),
  ];

  @override
  Future<List<ReflectionStep>> buildSteps({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required PurchaseConsideration item,
  }) async {
    // Computed first and unconditionally: this is both the context we send
    // and, if anything goes wrong below, the reflection the user gets.
    final facts = ReflectionFacts.from(
      profile: profile,
      history: history,
      item: item,
      now: _clock(),
    );
    final localSteps = await fallback.buildSteps(
      profile: profile,
      history: history,
      item: item,
    );

    try {
      final response = await _client
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({...facts.toJson(), 'tone': tone}),
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw Exception('Backend returned ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Expected a JSON object');
      }

      final rawSteps = decoded['steps'];
      if (rawSteps is! List || rawSteps.length != _stepMeta.length) {
        throw Exception('Expected ${_stepMeta.length} reflection steps');
      }

      final summary = (decoded['summary'] as String?)?.trim() ?? '';
      final source = decoded['source'] as Map<String, dynamic>?;
      final citation = source?['citation'] as String?;
      final url = source?['url'] as String?;

      final allowed = facts.allowedNumbers;
      final promptSteps = <ReflectionStep>[];

      for (var i = 0; i < rawSteps.length; i++) {
        final stepMap = rawSteps[i];
        if (stepMap is! Map<String, dynamic>) {
          throw Exception('Invalid step at index $i');
        }

        final question = (stepMap['question'] as String? ?? '').trim();
        final suggestions = (stepMap['suggestions'] as List? ?? [])
            .whereType<String>()
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toList();

        if (question.isEmpty || suggestions.length < 2) {
          throw Exception('Invalid step at index $i');
        }

        _check(question, allowed, 'step $i question');
        for (final suggestion in suggestions) {
          _check(suggestion, allowed, 'step $i suggestion');
        }

        final meta = _stepMeta[i];
        promptSteps.add(
          PromptStep(
            id: meta.id,
            title: meta.title,
            topic: meta.topic,
            question: question,
            suggestions: suggestions,
            sourceCitation: citation,
            sourceUrl: url,
          ),
        );
      }

      if (summary.isNotEmpty) {
        _check(summary, allowed, 'summary');
      }

      return [
        // The facts the user can rely on, worked out on device.
        ...localSteps.whereType<InsightStep>(),
        // The questions, worded by the model around those same facts.
        ...promptSteps,
        if (summary.isNotEmpty)
          InsightStep(
            id: 'ai-summary',
            title: 'Your reflection',
            topic: ReflectionTopic.feelings,
            message: summary,
            sourceCitation: citation,
            sourceUrl: url,
          ),
      ];
    } on Object catch (error) {
      // Never leave the user without a reflection: this flow is the whole
      // product. The reason is logged so a fallback during a demo is
      // explainable rather than mysterious.
      debugPrint('OpenAIReflectionEngine fell back: $error');
      return localSteps;
    }
  }

  /// Rejects copy that invents a figure or breaks the project's own copy
  /// rules (guilt framing, yes/no questions).
  void _check(String text, Set<String> allowed, String where) {
    if (!quotesOnlySuppliedNumbers(text, allowed)) {
      throw Exception('$where quoted a figure we did not supply');
    }
    if (!ReflectionCopyGuidelines.isAcceptable(text)) {
      throw Exception('$where failed the copy guidelines');
    }
  }

  /// True when every number in [text] is one we supplied.
  @visibleForTesting
  static bool quotesOnlySuppliedNumbers(String text, Set<String> allowed) =>
      _number
          .allMatches(text)
          .every(
            (match) => allowed.contains(
              ReflectionFacts.normaliseNumber(match.group(0)!),
            ),
          );

  static final _number = RegExp(r'\d+(?:[.,]\d+)?');
}

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

class OpenAIReflectionEngine implements ReflectionEngine {
  OpenAIReflectionEngine({
    required this.fallback,
    this.tone = 'calm',
    this.timeout = const Duration(seconds: 15),
  });

  final ReflectionEngine fallback;
  final String tone;
  final Duration timeout;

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
    try {
      final response = await http
          .post(
            Uri.parse('http://localhost:3000/reflection'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'itemName': item.itemName,
              'amount': item.price,
              'merchant': item.merchant,
              'category': item.category?.label,
              'tone': tone,
            }),
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw Exception('Backend returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawSteps = data['steps'] as List<dynamic>;
      final summary = (data['summary'] as String?)?.trim() ?? '';
      final source = data['source'] as Map<String, dynamic>?;
      final citation = source?['citation'] as String?;
      final url = source?['url'] as String?;

      if (rawSteps.length != 3) {
        throw Exception('Expected 3 reflection steps');
      }

      final steps = <ReflectionStep>[];

      for (var i = 0; i < rawSteps.length; i++) {
        final stepMap = rawSteps[i] as Map<String, dynamic>;
        final question = (stepMap['question'] as String).trim();
        final suggestions = (stepMap['suggestions'] as List<dynamic>)
            .map((value) => value as String)
            .toList();

        if (question.isEmpty || suggestions.length < 2) {
          throw Exception('Invalid step at index $i');
        }

        final meta = _stepMeta[i];
        steps.add(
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
        steps.add(
          InsightStep(
            id: 'ai-summary',
            title: 'Your reflection',
            topic: ReflectionTopic.feelings,
            message: summary,
            sourceCitation: citation,
            sourceUrl: url,
          ),
        );
      }

      return steps;
    } catch (_) {
      return fallback.buildSteps(
        profile: profile,
        history: history,
        item: item,
      );
    }
  }
}

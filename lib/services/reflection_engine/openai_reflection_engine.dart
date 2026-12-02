
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

class OpenAIReflectionEngine implements ReflectionEngine {
  OpenAIReflectionEngine({
    required this.fallback,
    this.timeout = const Duration(seconds: 15),
  });

  final ReflectionEngine fallback;
  final Duration timeout;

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
              'category': item.category?.label,
            }),
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw Exception('Backend returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      final question = data['question'] as String;
      final suggestions = (data['suggestions'] as List)
          .map((value) => value as String)
          .toList();

      if (question.trim().isEmpty || suggestions.length < 2) {
        throw Exception('Invalid reflection response');
      }

      return [
        PromptStep(
          id: 'ai-reflection',
          title: 'Take a moment',
          topic: ReflectionTopic.pause,
          question: question,
          suggestions: suggestions,
        ),
      ];
    } catch (_) {
      return fallback.buildSteps(
        profile: profile,
        history: history,
        item: item,
      );
    }
  }
}

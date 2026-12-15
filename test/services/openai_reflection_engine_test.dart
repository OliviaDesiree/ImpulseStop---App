import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reflection_engine/openai_reflection_engine.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_facts.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';

void main() {
  final now = DateTime(2026, 11, 20, 15);

  const lisa = UserProfile(
    name: 'Lisa',
    age: 20,
    currencyCode: 'SEK',
    monthlyIncome: 950,
    monthlyBudget: 220,
    hourlyWage: 12,
    categoryRanking: [SpendingCategory.fashion],
    goals: [
      Goal(
        id: 'g1',
        title: 'Interrail trip',
        targetAmount: 1000,
        savedAmount: 250,
        why: 'I want to see Lisbon with my sister',
      ),
    ],
  );

  final item = PurchaseConsideration(
    id: 'current',
    createdAt: now,
    itemName: 'Denim jacket',
    price: 48,
    merchant: 'shop.example',
    category: SpendingCategory.fashion,
  );

  /// A well-formed answer whose only numbers are ones we supplied.
  String goodBody() => jsonEncode({
    'steps': [
      {
        'question': 'What draws you to this jacket today?',
        'suggestions': ['A gap in my wardrobe', 'It caught my eye'],
      },
      {
        'question': 'How often do you picture wearing it next spring?',
        'suggestions': ['Most weeks', 'Now and then'],
      },
      {
        'question': 'What else could those 4 hours of work go towards?',
        'suggestions': ['The Interrail trip', 'Nothing in particular'],
      },
    ],
    'summary': 'This is about 4 hours of work, set against Interrail trip.',
    'source': {'citation': 'Moser et al. (2019)', 'url': 'https://example.org'},
  });

  OpenAIReflectionEngine engineWith(MockClient client) =>
      OpenAIReflectionEngine(
        fallback: RuleBasedReflectionEngine(clock: () => now),
        clock: () => now,
        client: client,
      );

  group('payload', () {
    test('sends the derived facts, not the raw personal figures', () async {
      late Map<String, Object?> sent;
      final engine = engineWith(
        MockClient((request) async {
          sent = jsonDecode(request.body) as Map<String, Object?>;
          return http.Response(goodBody(), 200);
        }),
      );

      await engine.buildSteps(profile: lisa, history: [], item: item);

      // 48 / 12 = 4 hours, worked out here rather than by the model.
      expect(sent['hoursOfWork'], 4.0);
      expect(sent['budgetSharePercent'], 22);
      expect(sent['goalProgressPercent'], 25);
      expect(sent['goalRemaining'], 750);
      expect(sent['goalTitle'], 'Interrail trip');
      expect(sent['goalWhy'], 'I want to see Lisbon with my sister');

      // The privacy contract: these never leave the device.
      for (final key in [
        'name',
        'age',
        'monthlyIncome',
        'hourlyWage',
        'monthlyBudget',
        'history',
      ]) {
        expect(sent.containsKey(key), isFalse, reason: '$key must not be sent');
      }
    });

    test('omits figures it cannot derive', () async {
      late Map<String, Object?> sent;
      final engine = engineWith(
        MockClient((request) async {
          sent = jsonDecode(request.body) as Map<String, Object?>;
          return http.Response(goodBody(), 200);
        }),
      );

      const noWage = UserProfile(
        name: 'Bert',
        monthlyIncome: 0,
        monthlyBudget: 0,
        hourlyWage: 0,
        categoryRanking: [],
        goals: [],
      );

      await engine.buildSteps(
        profile: noWage,
        history: [],
        item: PurchaseConsideration(id: 'c', createdAt: now, price: 48),
      );

      expect(sent.containsKey('hoursOfWork'), isFalse);
      expect(sent.containsKey('budgetSharePercent'), isFalse);
      expect(sent.containsKey('goalTitle'), isFalse);
      expect(sent['amount'], 48);
    });
  });

  group('steps', () {
    test('keeps the locally computed insight steps', () async {
      final engine = engineWith(
        MockClient((_) async => http.Response(goodBody(), 200)),
      );

      final steps = await engine.buildSteps(
        profile: lisa,
        history: [],
        item: item,
      );
      final ids = steps.map((step) => step.id).toList();

      // The on-device facts survive the AI call ...
      expect(ids, containsAll(['pause', 'work-time', 'top-goal']));
      // ... and the model's questions are added, not substituted.
      expect(
        ids,
        containsAll([
          'ai-immediate-need',
          'ai-long-term-value',
          'ai-trade-offs',
          'ai-summary',
        ]),
      );
      expect(ids.indexOf('work-time'), lessThan(ids.indexOf('ai-trade-offs')));
    });
  });

  group('guards', () {
    Future<List<String>> idsFor(String body) async {
      final engine = engineWith(
        MockClient((_) async => http.Response(body, 200)),
      );
      final steps = await engine.buildSteps(
        profile: lisa,
        history: [],
        item: item,
      );
      return steps.map((step) => step.id).toList();
    }

    test('falls back when the model invents a figure', () async {
      final body = jsonDecode(goodBody()) as Map<String, Object?>;
      body['summary'] = "You're 80% of the way to Interrail trip.";

      final ids = await idsFor(jsonEncode(body));

      expect(ids.any((id) => id.startsWith('ai-')), isFalse);
      expect(ids, contains('work-time'));
    });

    test('falls back on a yes/no question', () async {
      final body = jsonDecode(goodBody()) as Map<String, Object?>;
      (body['steps']! as List)[0] = {
        'question': 'Do you need this jacket?',
        'suggestions': ['Yes', 'No'],
      };

      expect(await idsFor(jsonEncode(body)), isNot(contains('ai-summary')));
    });

    test('falls back when the backend is unreachable', () async {
      final engine = engineWith(
        MockClient((_) async => http.Response('nope', 502)),
      );

      final steps = await engine.buildSteps(
        profile: lisa,
        history: [],
        item: item,
      );

      expect(steps.map((step) => step.id), contains('motivation'));
    });
  });

  group('ReflectionFacts', () {
    test('accepts the rounded forms of a supplied figure', () {
      final facts = ReflectionFacts.from(
        profile: lisa,
        history: const [],
        item: item,
        now: now,
      );

      expect(
        OpenAIReflectionEngine.quotesOnlySuppliedNumbers(
          'about 4 hours, 22% of the month',
          facts.allowedNumbers,
        ),
        isTrue,
      );
      expect(
        OpenAIReflectionEngine.quotesOnlySuppliedNumbers(
          '91% of the way there',
          facts.allowedNumbers,
        ),
        isFalse,
      );
    });
  });
}

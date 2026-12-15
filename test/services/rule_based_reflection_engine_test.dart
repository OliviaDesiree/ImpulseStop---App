import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:impulse_stop/services/reflection_engine/copy_guidelines.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';
import 'package:impulse_stop/services/reflection_engine/rule_based_reflection_engine.dart';

void main() {
  final now = DateTime(2026, 11, 20, 15);
  late RuleBasedReflectionEngine engine;

  setUp(() => engine = RuleBasedReflectionEngine(clock: () => now));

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
      ),
    ],
  );

  PurchaseConsideration item({
    String? name = 'Denim jacket',
    double? price = 48,
    String? merchant = 'shop.example',
    SpendingCategory? category = SpendingCategory.fashion,
  }) => PurchaseConsideration(
    id: 'current',
    createdAt: now,
    itemName: name,
    price: price,
    merchant: merchant,
    category: category,
  );

  PurchaseConsideration past(
    double price,
    DateTime at, {
    SpendingCategory category = SpendingCategory.fashion,
    ReflectionOutcome outcome = ReflectionOutcome.bought,
  }) => PurchaseConsideration(
    id: '${at.toIso8601String()}-$price',
    createdAt: at,
    price: price,
    category: category,
    outcome: outcome,
  );

  Future<List<ReflectionStep>> build({
    UserProfile profile = lisa,
    List<PurchaseConsideration> history = const [],
    PurchaseConsideration? considering,
  }) => engine.buildSteps(
    profile: profile,
    history: history,
    item: considering ?? item(),
  );

  T stepOf<T extends ReflectionStep>(List<ReflectionStep> steps, String id) =>
      steps.firstWhere((s) => s.id == id) as T;

  group('hours of work', () {
    test('converts price into hours using the hourly wage', () async {
      final steps = await build(considering: item(price: 60)); // 60 / 12 = 5
      final step = stepOf<InsightStep>(steps, 'work-time');
      expect(step.highlight, '≈ 5 hours');
      expect(step.message, contains('5 hours of work'));
    });

    test('rounds to the nearest half hour and handles < 1 hour', () async {
      final longer = await build(considering: item(price: 40)); // 3.33h
      expect(stepOf<InsightStep>(longer, 'work-time').highlight, '≈ 3.5 hours');

      final short = await build(considering: item(price: 6)); // 0.5h
      expect(stepOf<InsightStep>(short, 'work-time').highlight, '≈ 30 minutes');
    });

    test('falls back to budget share when there is no hourly wage', () async {
      final retired = lisa.copyWith(hourlyWage: 0, monthlyBudget: 400);
      final steps = await build(
        profile: retired,
        considering: item(price: 100),
      );

      expect(steps.map((s) => s.id), isNot(contains('work-time')));
      final step = stepOf<InsightStep>(steps, 'budget-share');
      expect(step.highlight, '25%');
    });

    test('is skipped when the price is unknown or zero', () async {
      for (final price in [null, 0.0]) {
        final steps = await build(considering: item(price: price));
        expect(steps.map((s) => s.id), isNot(contains('work-time')));
        expect(steps.map((s) => s.id), isNot(contains('budget-share')));
      }
    });
  });

  group('month-to-date category spend', () {
    test('sums only bought items in the same category and month', () async {
      final history = [
        past(20, DateTime(2026, 11, 2)),
        past(30.5, DateTime(2026, 11, 19)),
        // Excluded: different month, other category, not bought.
        past(99, DateTime(2026, 10, 31)),
        past(50, DateTime(2026, 11, 5), category: SpendingCategory.travel),
        past(70, DateTime(2026, 11, 6), outcome: ReflectionOutcome.skipped),
        past(80, DateTime(2026, 11, 7), outcome: ReflectionOutcome.decideLater),
      ];

      expect(engine.monthToDateSpend(history, SpendingCategory.fashion), 50.5);

      final steps = await build(history: history, considering: item(price: 60));
      final step = stepOf<InsightStep>(steps, 'category-spend');
      expect(step.highlight, '50.50 kr');
      expect(step.message, contains('50.50 kr'));
      expect(step.message, contains('Including this, it would be 110.50 kr'));
    });

    test('phrases an empty month neutrally', () async {
      final steps = await build();
      final step = stepOf<InsightStep>(steps, 'category-spend');
      expect(step.message, startsWith('Nothing spent on fashion'));
    });

    test('is skipped when the category is unknown', () async {
      final steps = await build(considering: item(category: null));
      expect(steps.map((s) => s.id), isNot(contains('category-spend')));
    });
  });

  group('top goal', () {
    test('mentions the top goal, progress and share of what remains', () async {
      final steps = await build(considering: item(price: 75)); // 75 / 750
      final step = stepOf<InsightStep>(steps, 'top-goal');
      expect(step.message, contains('Interrail trip'));
      expect(step.highlight, '25%');
      expect(step.message, contains('10% of the 750 kr still to go'));
    });

    test('uses only the first goal', () async {
      final profile = lisa.copyWith(
        goals: [
          ...lisa.goals,
          const Goal(id: 'g2', title: 'Second goal', targetAmount: 10),
        ],
      );
      final steps = await build(profile: profile);
      final step = stepOf<InsightStep>(steps, 'top-goal');
      expect(step.message, isNot(contains('Second goal')));
    });

    test('is skipped when the user has no goal', () async {
      final steps = await build(profile: lisa.copyWith(goals: const []));
      expect(steps.map((s) => s.id), isNot(contains('top-goal')));
    });
  });

  group('graceful degradation', () {
    test('runs with no item name, price, merchant or category', () async {
      final steps = await build(
        considering: item(
          name: null,
          price: null,
          merchant: null,
          category: null,
        ),
      );

      expect(steps.map((s) => s.id), [
        'pause',
        'top-goal',
        'motivation',
        'future-self',
      ]);
      final pause = stepOf<InsightStep>(steps, 'pause');
      expect(pause.message, contains("couldn't read the details"));
      expect(pause.message, isNot(contains('null')));
    });

    test('treats a blank item name as missing', () async {
      final steps = await build(considering: item(name: '   ', price: null));
      final prompt = stepOf<PromptStep>(steps, 'motivation');
      expect(prompt.question, 'What is drawing you to this right now?');
    });
  });

  group('structure and tone', () {
    test('returns a deterministic, ordered list', () async {
      final a = await build();
      final b = await build();
      expect(a.map((s) => s.id), [
        'pause',
        'work-time',
        'category-spend',
        'top-goal',
        'motivation',
        'future-self',
      ]);
      expect(b.map((s) => s.id), a.map((s) => s.id));
    });

    test('never includes the outcome step itself', () async {
      final steps = await build();
      expect(steps.whereType<OutcomeStep>(), isEmpty);
    });

    test('ReflectionPlan always ends with exactly one outcome step', () async {
      final plan = ReflectionPlan.fromEngineSteps([
        ...await build(),
        const OutcomeStep(), // even if an engine adds one by mistake
      ]);
      expect(plan.steps.last, isA<OutcomeStep>());
      expect(plan.steps.whereType<OutcomeStep>(), hasLength(1));
      expect(
        (plan.steps.last as OutcomeStep).options,
        ReflectionOutcome.values,
      );
    });

    test('no prompt is judgemental or a yes/no question', () async {
      final profiles = [
        lisa,
        for (final persona in DemoPersona.values) persona.profile,
      ];
      final items = [
        item(),
        item(name: null, price: null, merchant: null, category: null),
        item(price: 5000),
      ];

      for (final profile in profiles) {
        for (final considering in items) {
          final steps = await build(profile: profile, considering: considering);
          for (final step in steps) {
            final texts = switch (step) {
              InsightStep(:final title, :final message) => [title, message],
              PromptStep(:final title, :final question, :final suggestions) => [
                title,
                question,
                ...suggestions,
              ],
              OutcomeStep() => <String>[],
            };
            for (final text in texts) {
              expect(
                ReflectionCopyGuidelines.isAcceptable(text),
                isTrue,
                reason: 'Step "${step.id}" for ${profile.name}: "$text"',
              );
            }
          }
        }
      }
    });

    test(
      'prompt steps offer several suggestions, not a binary choice',
      () async {
        final prompts = (await build()).whereType<PromptStep>();
        expect(prompts, isNotEmpty);
        for (final p in prompts) {
          expect(p.suggestions.length, greaterThan(2));
        }
      },
    );
  });

  group('ReflectionCopyGuidelines', () {
    test('flags yes/no questions and guilt framing', () {
      expect(
        ReflectionCopyGuidelines.containsYesNoQuestion('Do you need it?'),
        isTrue,
      );
      expect(
        ReflectionCopyGuidelines.containsYesNoQuestion('Okay. Are you sure?'),
        isTrue,
      );
      expect(
        ReflectionCopyGuidelines.containsYesNoQuestion('How do you feel?'),
        isFalse,
      );
      expect(ReflectionCopyGuidelines.isJudgemental('You should save'), isTrue);
      expect(ReflectionCopyGuidelines.isJudgemental('What a waste.'), isTrue);
      expect(ReflectionCopyGuidelines.isJudgemental('Take a breath.'), isFalse);
    });
  });
}

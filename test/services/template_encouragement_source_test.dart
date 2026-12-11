import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_copy_guidelines.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';
import 'package:impulse_stop/services/reinforcement/template_encouragement_source.dart';

Goal _goal({
  String title = 'Trip to Lisbon',
  double target = 8000,
  double saved = 2000,
}) => Goal(id: 'g', title: title, targetAmount: target, savedAmount: saved);

ReinforcementStats _stats({
  String name = 'Lisa',
  int letGo = 0,
  int postponed = 0,
  double amount = 0,
  int streak = 0,
  double hourlyWage = 0,
  Goal? goal,
}) => ReinforcementStats(
  name: name,
  letGoThisMonth: letGo,
  postponedThisMonth: postponed,
  amountLetGoThisMonth: amount,
  letGoStreak: streak,
  currencyCode: 'SEK',
  hourlyWage: hourlyWage,
  goal: goal,
);

void main() {
  const source = TemplateEncouragementSource();

  // The copy is the feature. If a banned word reaches this list, the whole
  // mechanism inverts: restraint stops reading as strength.
  group('every surface of every situation satisfies the guidelines', () {
    final situations = <String, ReinforcementStats>{
      'nothing logged yet': _stats(),
      'no name on the profile': _stats(name: ''),
      'postponements only': _stats(postponed: 2),
      'a single let-go': _stats(letGo: 1, amount: 299, streak: 1),
      'no readable prices': _stats(letGo: 3, streak: 3),
      'a run of four': _stats(letGo: 4, amount: 1200, streak: 4),
      'with a goal': _stats(letGo: 3, amount: 450, streak: 3, goal: _goal()),
      'with a funded goal': _stats(
        letGo: 3,
        amount: 450,
        goal: _goal(saved: 8000),
      ),
      'more let go than the goal needs': _stats(
        letGo: 5,
        amount: 99000,
        streak: 5,
        goal: _goal(),
      ),
      'with an hourly wage': _stats(letGo: 2, amount: 600, hourlyWage: 150),
      'a very long goal title': _stats(
        letGo: 3,
        amount: 450,
        goal: _goal(title: 'A' * 150),
      ),
      'a very long name': _stats(name: 'B' * 150),
    };

    for (final situation in situations.entries) {
      for (final surface in EncouragementSurface.values) {
        test('${situation.key} on ${surface.name}', () {
          final result = source.build(stats: situation.value, surface: surface);

          expect(
            EncouragementCopyGuidelines.isAcceptable(result.message),
            isTrue,
            reason: 'rejected copy: "${result.message}"',
          );
          expect(
            result.message.length,
            lessThanOrEqualTo(EncouragementCopyGuidelines.maxLength),
          );
        });
      }
    }
  });

  test('all identity frames satisfy the guidelines', () {
    for (final frame in TemplateEncouragementSource.masteryFrames) {
      expect(
        EncouragementCopyGuidelines.isAcceptable(frame),
        isTrue,
        reason: 'rejected frame: "$frame"',
      );
    }
  });

  group('zero state', () {
    test('invites rather than showing a score', () {
      final result = source.build(
        stats: _stats(),
        surface: EncouragementSurface.appOpen,
      );

      // A user with nothing to celebrate is never shown a 0.
      expect(result.message, isNot(contains('0')));
      expect(result.highlight, isNull);
      expect(result.message, contains('Lisa'));
    });

    test('drops the name when the profile has none', () {
      final result = source.build(
        stats: _stats(name: ''),
        surface: EncouragementSurface.appOpen,
      );

      expect(result.message.trim(), isNotEmpty);
      expect(result.message, isNot(contains('  ')));
    });
  });

  group('postponing', () {
    test('is never reported as an avoided purchase', () {
      for (final postponed in [1, 2, 5]) {
        final result = source.build(
          stats: _stats(postponed: postponed),
          surface: EncouragementSurface.afterPostponing,
        );

        expect(result.message.toLowerCase(), isNot(contains('let go')));
        expect(result.message.toLowerCase(), isNot(contains('avoided')));
        // Nothing to boast about yet, so no figure is shown.
        expect(result.highlight, isNull);
      }
    });
  });

  group('goal-linked copy', () {
    test('quotes the share of what is left, not of the whole goal', () {
      final result = source.build(
        stats: _stats(letGo: 3, amount: 600, goal: _goal()),
        surface: EncouragementSurface.appOpen,
      );

      // 600 of the 6000 remaining is 10%, not 7.5% of 8000.
      expect(result.message, contains('10%'));
      expect(result.message, contains('Trip to Lisbon'));
    });

    test('falls back to shorter copy when the goal title is too long', () {
      final result = source.build(
        stats: _stats(letGo: 3, amount: 450, goal: _goal(title: 'A' * 150)),
        surface: EncouragementSurface.appOpen,
      );

      expect(result.message, isNot(contains('A' * 150)));
      expect(EncouragementCopyGuidelines.isAcceptable(result.message), isTrue);
    });
  });

  test('identical facts always produce identical copy', () {
    final first = source.build(
      stats: _stats(letGo: 3, amount: 450, streak: 3, goal: _goal()),
      surface: EncouragementSurface.appOpen,
    );
    final second = source.build(
      stats: _stats(letGo: 3, amount: 450, streak: 3, goal: _goal()),
      surface: EncouragementSurface.appOpen,
    );

    expect(first, second);
  });

  test('the highlight prefers a run, then money, then the count', () {
    expect(
      source
          .build(
            stats: _stats(letGo: 4, amount: 1200, streak: 4),
            surface: EncouragementSurface.appOpen,
          )
          .highlight,
      '4 in a row',
    );
    expect(
      source
          .build(
            stats: _stats(letGo: 1, amount: 299),
            surface: EncouragementSurface.appOpen,
          )
          .highlight,
      contains('299'),
    );
    expect(
      source
          .build(stats: _stats(letGo: 1), surface: EncouragementSurface.appOpen)
          .highlight,
      '1 this month',
    );
  });

  test('template copy is never attributed to the model', () async {
    final result = await source.encourage(
      stats: _stats(letGo: 2, amount: 400),
      surface: EncouragementSurface.appOpen,
    );

    expect(result.fromModel, isFalse);
  });
}

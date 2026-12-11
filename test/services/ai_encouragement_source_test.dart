import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/reinforcement/ai_encouragement_source.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/reinforcement_stats.dart';
import 'package:impulse_stop/services/reinforcement/template_encouragement_source.dart';

ReinforcementStats _stats({String name = 'Zelda', double hourlyWage = 0}) =>
    ReinforcementStats(
      name: name,
      letGoThisMonth: 3,
      postponedThisMonth: 0,
      amountLetGoThisMonth: 600,
      letGoStreak: 3,
      currencyCode: 'SEK',
      hourlyWage: hourlyWage,
      goal: const Goal(
        id: 'g',
        title: 'Trip to Lisbon',
        targetAmount: 8000,
        savedAmount: 2000,
      ),
    );

AiEncouragementSource _source(MockClient client) => AiEncouragementSource(
  fallback: const TemplateEncouragementSource(),
  client: client,
  timeout: const Duration(milliseconds: 50),
);

MockClient _replying(Object? body, {int status = 200}) => MockClient(
  (_) async => http.Response(
    body is String ? body : jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  ),
);

Future<Encouragement> _ask(MockClient client) =>
    _source(client)
        .encourage(stats: _stats(), surface: EncouragementSurface.appOpen);

void main() {
  test('uses the model wording when it passes every guard', () async {
    final result = await _ask(
      _replying({
        'message': 'Three in a row now, and it is starting to look like you.',
        'highlight': '3 in a row',
      }),
    );

    expect(result.fromModel, isTrue);
    expect(result.message, contains('Three in a row'));
    expect(result.highlight, '3 in a row');
  });

  test('treats an empty highlight as no highlight', () async {
    final result = await _ask(
      _replying({'message': 'Three in a row now.', 'highlight': '   '}),
    );

    expect(result.highlight, isNull);
  });

  group('falls back to the template', () {
    Future<void> expectFallback(MockClient client) async {
      final result = await _ask(client);

      expect(result.fromModel, isFalse);
      expect(result.message, isNotEmpty);
      // The template still quotes the real figures.
      expect(result.message, contains('Trip to Lisbon'));
    }

    test('when the backend is unreachable', () async {
      await expectFallback(
        MockClient((_) async => throw http.ClientException('no route')),
      );
    });

    test('when the backend returns an error status', () async {
      await expectFallback(_replying({'message': 'Fine work.'}, status: 502));
    });

    test('when the body is not JSON', () async {
      await expectFallback(_replying('<html>sorry</html>'));
    });

    test('when the body is JSON but not an object', () async {
      await expectFallback(_replying(['nope']));
    });

    test('when the message is missing or blank', () async {
      await expectFallback(_replying({'highlight': '3'}));
      await expectFallback(_replying({'message': '   '}));
    });

    test('when the model takes too long', () async {
      await expectFallback(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          return http.Response(jsonEncode({'message': 'Too late.'}), 200);
        }),
      );
    });

    test('when the copy frames restraint as going without', () async {
      await expectFallback(
        _replying({'message': 'You resisted temptation three times.'}),
      );
    });

    test('when the copy threatens the run', () async {
      await expectFallback(
        _replying({'message': 'Three in a row. Do not break your streak.'}),
      );
    });

    test('when the copy induces guilt', () async {
      await expectFallback(
        _replying({'message': 'You should feel bad about last month.'}),
      );
    });

    test('when the copy runs too long for the card', () async {
      await expectFallback(_replying({'message': 'Well done. ' * 40}));
    });
  });

  group('invented figures', () {
    // The failure mode that matters most: plausible wording wrapped around a
    // number nobody computed.
    test('a percentage we never sent is rejected', () async {
      final result = await _ask(
        _replying({'message': 'You are 80% of the way to Trip to Lisbon.'}),
      );

      expect(result.fromModel, isFalse);
    });

    test('an invented total is rejected', () async {
      final result = await _ask(
        _replying({'message': 'That is 4500 kept this month.'}),
      );

      expect(result.fromModel, isFalse);
    });

    test('an invented figure in the highlight is rejected', () async {
      final result = await _ask(
        _replying({'message': 'Nicely done this month.', 'highlight': '99%'}),
      );

      expect(result.fromModel, isFalse);
    });

    test('the figures we did send are allowed through', () async {
      final result = await _ask(
        _replying({
          'message':
              '3 let go this month, 600 kept, and 10% of what is left for '
              'Trip to Lisbon.',
        }),
      );

      expect(result.fromModel, isTrue);
    });

    test('rounding a figure we sent is not treated as invention', () {
      final allowed = _source(_replying({}))
          .allowedNumbers(_stats(hourlyWage: 160));

      // 600 at 160/hour is 3.75 hours, which may be written as 3.8 or 4.
      expect(
        AiEncouragementSource.quotesOnlySuppliedNumbers(
          'about 4 hours',
          allowed,
        ),
        isTrue,
      );
      expect(
        AiEncouragementSource.quotesOnlySuppliedNumbers(
          'about 3.8 hours',
          allowed,
        ),
        isTrue,
      );
      expect(
        AiEncouragementSource.quotesOnlySuppliedNumbers(
          'about 9 hours',
          allowed,
        ),
        isFalse,
      );
    });

    test('copy with no figures at all is always allowed', () {
      expect(
        AiEncouragementSource.quotesOnlySuppliedNumbers(
          'Nicely done.',
          const {},
        ),
        isTrue,
      );
    });
  });

  test(
    'sends aggregates only: no name, no item, no merchant, no history',
    () async {
      Map<String, Object?>? sent;
      final client = MockClient((request) async {
        sent = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(jsonEncode({'message': 'Nicely done.'}), 200);
      });

      await _source(client)
          .encourage(stats: _stats(), surface: EncouragementSurface.appOpen);

      // Pinned deliberately: anything added here leaves the device, and the
      // preliminary design review asked for sensitive data to stay on it.
      expect(sent!.keys.toSet(), {
        'surface',
        'letGoThisMonth',
        'postponedThisMonth',
        'letGoStreak',
        'amountLetGoThisMonth',
        'currencyCode',
        'goalTitle',
        'goalRemaining',
        'goalSharePercent',
      });
      expect(jsonEncode(sent), isNot(contains('Zelda')));
    },
  );

  test('includes hours worked only when the user has an hourly wage', () {
    final source = _source(_replying({}));

    expect(
      source.factsFor(_stats(), EncouragementSurface.appOpen),
      isNot(contains('hoursLetGo')),
    );
    expect(
      source.factsFor(_stats(hourlyWage: 150), EncouragementSurface.appOpen),
      contains('hoursLetGo'),
    );
  });
}

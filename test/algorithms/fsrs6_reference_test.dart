import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

/// Always draws the lowest or the highest value.
class _EdgeRandom implements Random {
  _EdgeRandom({required this.highest});

  final bool highest;

  @override
  int nextInt(int max) => highest ? max - 1 : 0;

  @override
  double nextDouble() => highest ? 1 - 1e-12 : 0;

  @override
  bool nextBool() => highest;
}

/// Checks the scheduler against output from the official py-fsrs.
/// See `tool/generate_fsrs6_reference.py`.
void main() {
  final fixture =
      jsonDecode(File('test/fixtures/fsrs6_reference.json').readAsStringSync())
          as Map<String, dynamic>;

  group('matches ${fixture['source']}', () {
    for (final rawCase in fixture['cases'] as List) {
      final testCase = rawCase as Map<String, dynamic>;
      final config = testCase['config'] as Map<String, dynamic>;

      test('${testCase['name']}', () {
        var now = DateTime.utc(2026);
        final algorithm = FSRS6Algorithm(
          clock: () => now,
          config: FSRS6Config(
            weights: (config['weights'] as List?)
                ?.map((w) => (w as num).toDouble())
                .toList(),
            desiredRetention: (config['retention'] as num?)?.toDouble() ?? 0.9,
            maximumInterval: config['max'] as int? ?? 36500,
            learningSteps:
                (config['learning'] as List?)?.cast<int>() ?? const [60, 600],
            relearningSteps:
                (config['relearning'] as List?)?.cast<int>() ?? const [600],
            enableFuzzing: false,
          ),
        );

        for (final (h, history) in (testCase['histories'] as List).indexed) {
          now = DateTime.utc(2026);
          var card = algorithm.getInitialCardState('card');
          for (final (r, rawRow) in (history as List).indexed) {
            final row = rawRow as List;
            final reason = 'history $h, review $r';
            now = now.add(Duration(seconds: row[0] as int));
            card = algorithm.calculateNextReview(
              currentState: card,
              rating: SRSRating.values.singleWhere((v) => v.value == row[1]),
            );
            final stability = (row[2] as num).toDouble();
            expect(
              card.stability,
              closeTo(stability, stability * 1e-9),
              reason: reason,
            );
            expect(
              card.difficulty,
              closeTo(row[3] as num, 1e-9),
              reason: reason,
            );
            expect(card.cardPhase.name, row[4], reason: reason);
            expect(card.learningStepIndex, row[5], reason: reason);
            expect(
              card.dueDate.difference(now).inSeconds,
              row[6],
              reason: reason,
            );
          }
        }
      });
    }

    test('fuzz range', () {
      final bounds = fixture['fuzzBounds'] as Map<String, dynamic>;
      final now = DateTime.utc(2026);
      int interval(int days, Random random) =>
          FSRS6Algorithm(
                clock: () => now,
                random: random,
                config: FSRS6Config(
                  maximumInterval: bounds['maximumInterval'] as int,
                ),
              )
              // At 90% retention the interval equals the stability, and a same-day
              // Hard leaves a stability of 1 or more unchanged.
              .calculateNextReview(
                currentState: SRSCardState(
                  cardId: 'card',
                  cardPhase: CardPhase.review,
                  stability: days.toDouble(),
                  difficulty: 5,
                  dueDate: now,
                  lastReview: now,
                ),
                rating: SRSRating.hard,
              )
              .scheduledDays;

      for (final row in bounds['rows'] as List) {
        final [days, min, max] = (row as List).cast<int>();
        expect(
          interval(days, _EdgeRandom(highest: false)),
          min,
          reason: '$days days, lowest',
        );
        expect(
          interval(days, _EdgeRandom(highest: true)),
          max,
          reason: '$days days, highest',
        );
      }
    });
  });
}

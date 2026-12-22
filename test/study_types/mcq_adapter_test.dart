import 'package:test/test.dart';
import 'package:dart_srs/src/study_types/mcq_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('MCQAdapter', () {
    final adapter = MCQAdapter();
    test('incorrect → again', () {
      expect(
        adapter.mapOutcome(
          MCQOutcome(isCorrect: false, responseTimeMs: 5000, optionsCount: 4),
        ),
        SRSRating.again,
      );
    });
    test('correct + slow → hard', () {
      expect(
        adapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 30000, optionsCount: 4),
        ),
        SRSRating.hard,
      );
    });
    test('correct + normal → good', () {
      expect(
        adapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 8000, optionsCount: 4),
        ),
        SRSRating.good,
      );
    });
    test('correct is never better than good by default', () {
      for (final options in [2, 4, 6]) {
        for (final time in [0, 1000, 3000, 6999]) {
          expect(
            adapter.mapOutcome(
              MCQOutcome(
                isCorrect: true,
                responseTimeMs: time,
                optionsCount: options,
              ),
            ),
            SRSRating.good,
            reason: '$options options, $time ms',
          );
        }
      }
    });
    test('allowEasy: correct + fast → easy', () {
      SRSRating rate(int time) => const MCQAdapter(allowEasy: true).mapOutcome(
        MCQOutcome(isCorrect: true, responseTimeMs: time, optionsCount: 4),
      );
      expect(rate(6999), SRSRating.easy);
      expect(rate(7000), SRSRating.good);
    });
    test('the hard limit grows with the number of options', () {
      for (final (options, limit) in [(2, 24000), (4, 28000), (6, 32000)]) {
        SRSRating rate(int time) => adapter.mapOutcome(
          MCQOutcome(
            isCorrect: true,
            responseTimeMs: time,
            optionsCount: options,
          ),
        );
        expect(rate(limit), SRSRating.good, reason: '$options options');
        expect(rate(limit + 1), SRSRating.hard, reason: '$options options');
      }
    });
    test('custom averageResponseTimeMs changes thresholds', () {
      final customAdapter = MCQAdapter(
        averageResponseTimeMs: 5000,
        allowEasy: true,
      );
      expect(
        customAdapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 15000, optionsCount: 4),
        ),
        SRSRating.hard,
      );
      expect(
        customAdapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 2000, optionsCount: 4),
        ),
        SRSRating.easy,
      );
    });
    test('more options makes timing more generous', () {
      final adapter2 = MCQAdapter(
        averageResponseTimeMs: 10000,
        optionsWeight: 0.1,
        allowEasy: true,
      );
      expect(
        adapter2.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 6000, optionsCount: 4),
        ),
        SRSRating.easy,
      );
    });
  });
}

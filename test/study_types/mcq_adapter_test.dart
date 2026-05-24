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
          MCQOutcome(isCorrect: true, responseTimeMs: 25000, optionsCount: 4),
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
    test('correct + fast → easy', () {
      expect(
        adapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 3000, optionsCount: 4),
        ),
        SRSRating.easy,
      );
    });
    test('custom averageResponseTimeMs changes thresholds', () {
      final customAdapter = MCQAdapter(averageResponseTimeMs: 5000);
      expect(
        customAdapter.mapOutcome(
          MCQOutcome(isCorrect: true, responseTimeMs: 12000, optionsCount: 4),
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

import 'package:test/test.dart';
import 'package:dart_srs/src/study_types/true_false_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('TrueFalseAdapter', () {
    final adapter = TrueFalseAdapter();
    test('incorrect → again', () {
      expect(
        adapter.mapOutcome(
          TrueFalseOutcome(isCorrect: false, responseTimeMs: 3000),
        ),
        SRSRating.again,
      );
    });
    test('correct + slow → hard', () {
      expect(
        adapter.mapOutcome(
          TrueFalseOutcome(isCorrect: true, responseTimeMs: 12000),
        ),
        SRSRating.hard,
      );
    });
    test('correct + normal → good', () {
      expect(
        adapter.mapOutcome(
          TrueFalseOutcome(isCorrect: true, responseTimeMs: 4000),
        ),
        SRSRating.good,
      );
    });
    test('correct + fast → easy', () {
      expect(
        adapter.mapOutcome(
          TrueFalseOutcome(isCorrect: true, responseTimeMs: 2000),
        ),
        SRSRating.easy,
      );
    });
    test('custom averageResponseTimeMs', () {
      final customAdapter = TrueFalseAdapter(averageResponseTimeMs: 3000);
      expect(
        customAdapter.mapOutcome(
          TrueFalseOutcome(isCorrect: true, responseTimeMs: 1000),
        ),
        SRSRating.easy,
      );
    });
  });
}

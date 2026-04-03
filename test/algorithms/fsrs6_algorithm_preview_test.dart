import 'package:test/test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  group('FSRS6Algorithm — Scheduling Preview', () {
    test('preview for new card returns four intervals', () {
      final card = algorithm.getInitialCardState('card_1');
      final preview = algorithm.getSchedulingPreview(card);
      expect(preview.againInterval, isNotEmpty);
      expect(preview.hardInterval, isNotEmpty);
      expect(preview.goodInterval, isNotEmpty);
      expect(preview.easyInterval, isNotEmpty);
    });

    test('preview days are monotonically increasing', () {
      final card = algorithm.getInitialCardState('card_1');
      final preview = algorithm.getSchedulingPreview(card);
      expect(preview.easyDays, greaterThanOrEqualTo(preview.goodDays));
      expect(preview.goodDays, greaterThanOrEqualTo(preview.hardDays));
      expect(preview.hardDays, greaterThanOrEqualTo(preview.againDays));
    });

    test('preview for review card has all positive days', () {
      var card = algorithm.getInitialCardState('card_1');
      card = algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.easy,
      );
      card = card.copyWith(
        lastReview: DateTime.now().subtract(const Duration(days: 5)),
        elapsedDays: 5,
      );
      final preview = algorithm.getSchedulingPreview(card);
      expect(preview.againDays, greaterThan(0));
      expect(preview.hardDays, greaterThan(0));
      expect(preview.goodDays, greaterThan(0));
      expect(preview.easyDays, greaterThan(0));
    });
  });
}

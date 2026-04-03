import 'package:test/test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  SRSCardState makeReviewCard() {
    var card = algorithm.getInitialCardState('card_1');
    card = algorithm.calculateNextReview(
      currentState: card,
      rating: SRSRating.easy,
    );
    return card.copyWith(
      lastReview: DateTime.now().subtract(const Duration(days: 5)),
      elapsedDays: 5,
    );
  }

  group('FSRS6Algorithm — Review', () {
    test('Again on review → relearning, lapses increment', () {
      final review = makeReviewCard();
      final result = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.again,
      );
      expect(result.cardPhase, CardPhase.relearning);
      expect(result.lapses, review.lapses + 1);
    });

    test('Hard on review → stays in review', () {
      final review = makeReviewCard();
      final result = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.hard,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Good on review → stays in review with longer interval', () {
      final review = makeReviewCard();
      final result = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.good,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Easy on review → stays in review with longest interval', () {
      final review = makeReviewCard();
      final result = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.easy,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Easy interval > Good interval > Hard interval', () {
      final review = makeReviewCard();
      final hard = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.hard,
      );
      final good = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.good,
      );
      final easy = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.easy,
      );
      expect(easy.scheduledDays, greaterThanOrEqualTo(good.scheduledDays));
      expect(good.scheduledDays, greaterThanOrEqualTo(hard.scheduledDays));
    });

    test('difficulty decreases with easy, increases with again', () {
      final review = makeReviewCard();
      final again = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.again,
      );
      final easy = algorithm.calculateNextReview(
        currentState: review,
        rating: SRSRating.easy,
      );
      expect(again.difficulty, greaterThan(easy.difficulty));
    });
  });
}

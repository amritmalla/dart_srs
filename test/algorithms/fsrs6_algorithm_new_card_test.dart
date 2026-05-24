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

  group('FSRS6Algorithm — New Card', () {
    late SRSCardState newCard;

    setUp(() {
      newCard = algorithm.getInitialCardState('card_1');
    });

    test('getInitialCardState returns a new card with correct defaults', () {
      expect(newCard.cardId, 'card_1');
      expect(newCard.cardPhase, CardPhase.newCard);
      expect(newCard.stability, 0.0);
      expect(newCard.difficulty, 0.0);
      expect(newCard.reps, 0);
      expect(newCard.lapses, 0);
      expect(newCard.totalReviews, 0);
      expect(newCard.learningStepIndex, 0);
    });

    test('Again on new card → learning, step 0, short interval', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.again,
      );
      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
      expect(result.totalReviews, 1);
      expect(result.lapses, 0);
      expect(result.stability, greaterThan(0));
      expect(result.difficulty, greaterThan(0));
      final secondsUntilDue = result.dueDate
          .difference(DateTime.now())
          .inSeconds;
      expect(secondsUntilDue, closeTo(60, 5));
    });

    test('Hard on new card → learning, step 0', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.hard,
      );
      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
      expect(result.totalReviews, 1);
      expect(result.stability, greaterThan(0));
      expect(result.difficulty, greaterThan(0));
    });

    test('Good on new card → learning, step 1', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.good,
      );
      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 1);
      expect(result.totalReviews, 1);
      expect(result.stability, greaterThan(0));
    });

    test('Easy on new card → review, with easy interval', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.easy,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.totalReviews, 1);
      expect(result.reps, 1);
      expect(result.stability, greaterThan(0));
      final daysUntilDue =
          result.dueDate.difference(DateTime.now()).inHours / 24.0;
      expect(daysUntilDue, closeTo(4.0, 0.1));
    });

    test('difficulty is set based on rating for first review', () {
      final again = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.again,
      );
      final easy = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.easy,
      );
      expect(again.difficulty, greaterThan(easy.difficulty));
      expect(again.difficulty, inInclusiveRange(1.0, 10.0));
      expect(easy.difficulty, inInclusiveRange(1.0, 10.0));
    });

    test('stability is initialized based on rating', () {
      final again = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.again,
      );
      final good = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.good,
      );
      final easy = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.easy,
      );
      expect(easy.stability, greaterThan(good.stability));
      expect(good.stability, greaterThan(again.stability));
    });
  });
}

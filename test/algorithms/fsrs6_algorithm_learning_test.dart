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

  SRSCardState makeLearningCard() {
    final newCard = algorithm.getInitialCardState('card_1');
    return algorithm.calculateNextReview(
      currentState: newCard,
      rating: SRSRating.good,
    );
  }

  group('FSRS6Algorithm — Learning', () {
    test('Again on learning → reset to step 0', () {
      final learning = makeLearningCard();
      expect(learning.cardPhase, CardPhase.learning);
      final result = algorithm.calculateNextReview(
        currentState: learning,
        rating: SRSRating.again,
      );
      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
    });

    test('Hard on learning → stays at current step', () {
      final learning = makeLearningCard();
      final result = algorithm.calculateNextReview(
        currentState: learning,
        rating: SRSRating.hard,
      );
      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, learning.learningStepIndex);
    });

    test('Good on learning at final step → graduates to review', () {
      final learning = makeLearningCard();
      expect(learning.learningStepIndex, 1);
      final result = algorithm.calculateNextReview(
        currentState: learning,
        rating: SRSRating.good,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, greaterThan(learning.reps));
    });

    test('Easy on learning → graduates to review', () {
      final learning = makeLearningCard();
      final result = algorithm.calculateNextReview(
        currentState: learning,
        rating: SRSRating.easy,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, greaterThan(learning.reps));
    });

    test('totalReviews increments on each review', () {
      final learning = makeLearningCard();
      final result = algorithm.calculateNextReview(
        currentState: learning,
        rating: SRSRating.good,
      );
      expect(result.totalReviews, learning.totalReviews + 1);
    });
  });
}

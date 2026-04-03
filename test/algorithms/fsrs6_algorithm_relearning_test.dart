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

  SRSCardState makeRelearningCard() {
    var card = algorithm.getInitialCardState('card_1');
    card = algorithm.calculateNextReview(
      currentState: card,
      rating: SRSRating.easy,
    );
    card = card.copyWith(
      lastReview: DateTime.now().subtract(const Duration(days: 5)),
      elapsedDays: 5,
    );
    card = algorithm.calculateNextReview(
      currentState: card,
      rating: SRSRating.again,
    );
    return card;
  }

  group('FSRS6Algorithm — Relearning', () {
    test('card enters relearning after lapse', () {
      final card = makeRelearningCard();
      expect(card.cardPhase, CardPhase.relearning);
    });

    test('Again on relearning → stays in relearning', () {
      final card = makeRelearningCard();
      final result = algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.again,
      );
      expect(result.cardPhase, CardPhase.relearning);
      expect(result.learningStepIndex, 0);
    });

    test('Hard on relearning → stays in relearning', () {
      final card = makeRelearningCard();
      final result = algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.hard,
      );
      expect(result.cardPhase, CardPhase.relearning);
    });

    test('Good on relearning → graduates back to review', () {
      final card = makeRelearningCard();
      final result = algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.good,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, card.reps + 1);
    });

    test('Easy on relearning → graduates back to review', () {
      final card = makeRelearningCard();
      final result = algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.easy,
      );
      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, card.reps + 1);
    });
  });
}

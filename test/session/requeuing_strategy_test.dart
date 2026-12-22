import 'package:test/test.dart';
import 'package:dart_srs/src/session/requeuing_strategy.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  final strategy = DefaultRequeuingStrategy();

  group('DefaultRequeuingStrategy', () {
    test('again always requeues regardless of phase', () {
      for (final phase in CardPhase.values) {
        final card = SRSCardState(cardId: 'c', cardPhase: phase);
        expect(
          strategy.shouldRequeue(card, SRSRating.again),
          true,
          reason: 'again + $phase should requeue',
        );
      }
    });

    test('hard requeues learning and relearning', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.learning),
          SRSRating.hard,
        ),
        true,
      );
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.relearning),
          SRSRating.hard,
        ),
        true,
      );
    });

    test('hard does not requeue review', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.review),
          SRSRating.hard,
        ),
        false,
      );
    });

    test('good requeues learning (not at final step)', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(
            cardId: 'c',
            cardPhase: CardPhase.learning,
            learningStepIndex: 0,
          ),
          SRSRating.good,
          totalLearningSteps: 2,
        ),
        true,
      );
    });

    test('good does not requeue learning at final step', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(
            cardId: 'c',
            cardPhase: CardPhase.learning,
            learningStepIndex: 1,
          ),
          SRSRating.good,
          totalLearningSteps: 2,
        ),
        false,
      );
    });

    test('good requeues relearning at any step', () {
      for (final step in [0, 1, 2]) {
        expect(
          strategy.shouldRequeue(
            SRSCardState(
              cardId: 'c',
              cardPhase: CardPhase.relearning,
              learningStepIndex: step,
            ),
            SRSRating.good,
          ),
          true,
          reason: 'step $step',
        );
      }
    });

    test('good does not requeue review', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.review),
          SRSRating.good,
        ),
        false,
      );
    });

    test('easy never requeues', () {
      for (final phase in CardPhase.values) {
        final card = SRSCardState(cardId: 'c', cardPhase: phase);
        expect(
          strategy.shouldRequeue(card, SRSRating.easy),
          false,
          reason: 'easy + $phase should not requeue',
        );
      }
    });
  });
}

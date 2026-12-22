import '../core/srs_rating.dart';
import '../models/srs_card_state.dart';

/// Interface for determining whether a card should be requeued in the current study session queue after a review.
abstract class RequeuingStrategy {
  /// Returns `true` if the card with the given [updatedState] and review [rating] should be requeued.
  ///
  /// `StudySession` passes the configured number of learning steps as
  /// [totalLearningSteps] when it uses an `FSRS6Algorithm`.
  bool shouldRequeue(
    SRSCardState updatedState,
    SRSRating rating, {
    int totalLearningSteps,
  });
}

/// The default requeuing strategy.
///
/// Requeues cards graded as Again, learning/relearning cards graded as Hard,
/// Good learning cards that have not yet reached the final learning step, and
/// Good cards that are still in relearning.
class DefaultRequeuingStrategy implements RequeuingStrategy {
  /// Creates a constant [DefaultRequeuingStrategy].
  const DefaultRequeuingStrategy();

  @override
  bool shouldRequeue(
    SRSCardState updatedState,
    SRSRating rating, {
    int totalLearningSteps = 2,
  }) {
    switch (rating) {
      case SRSRating.again:
        return true;
      case SRSRating.hard:
        return updatedState.cardPhase == CardPhase.learning ||
            updatedState.cardPhase == CardPhase.relearning;
      case SRSRating.good:
        if (updatedState.cardPhase == CardPhase.learning) {
          return updatedState.learningStepIndex < totalLearningSteps - 1;
        }
        return updatedState.cardPhase == CardPhase.relearning;
      case SRSRating.easy:
        return false;
    }
  }
}

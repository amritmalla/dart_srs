import '../core/srs_rating.dart';
import '../models/srs_card_state.dart';

abstract class RequeuingStrategy {
  bool shouldRequeue(
    SRSCardState updatedState,
    SRSRating rating, {
    int totalLearningSteps,
  });
}

class DefaultRequeuingStrategy implements RequeuingStrategy {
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
        return false;
      case SRSRating.easy:
        return false;
    }
  }
}

import 'srs_rating.dart';
import '../models/srs_card_state.dart';
import '../models/scheduling_preview.dart';

/// The interface defining a spaced repetition scheduling algorithm.
///
/// Implementations calculate next card states, initial states, and scheduling previews
/// based on their specific scheduling logic (e.g., FSRS-6 or SM-2).
abstract class SRSAlgorithm {
  /// Calculates the next [SRSCardState] given the card's [currentState] and review [rating].
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  });

  /// Generates the default initial [SRSCardState] for a brand new card with [cardId].
  SRSCardState getInitialCardState(String cardId);

  /// Generates a [SchedulingPreview] containing predicted intervals for all possible ratings.
  SchedulingPreview getSchedulingPreview(SRSCardState cardState);
}

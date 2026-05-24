import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// A [StudyTypeAdapter] for a standard flashcard study flow where the user directly selects the rating.
class FlashcardAdapter implements StudyTypeAdapter<FlashcardOutcome> {
  /// Creates a constant [FlashcardAdapter].
  const FlashcardAdapter();

  @override
  SRSRating mapOutcome(FlashcardOutcome outcome) => outcome.rating;
}

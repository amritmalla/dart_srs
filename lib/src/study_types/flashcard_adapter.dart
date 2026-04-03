import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

class FlashcardAdapter implements StudyTypeAdapter<FlashcardOutcome> {
  const FlashcardAdapter();

  @override
  SRSRating mapOutcome(FlashcardOutcome outcome) => outcome.rating;
}

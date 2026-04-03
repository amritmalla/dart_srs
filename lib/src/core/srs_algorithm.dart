import 'srs_rating.dart';
import '../models/srs_card_state.dart';
import '../models/scheduling_preview.dart';

abstract class SRSAlgorithm {
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  });

  SRSCardState getInitialCardState(String cardId);

  SchedulingPreview getSchedulingPreview(SRSCardState cardState);
}

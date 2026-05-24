import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

class TypingAdapter implements StudyTypeAdapter<TypingOutcome> {
  final int fastThresholdMs;
  const TypingAdapter({this.fastThresholdMs = 3000});

  @override
  SRSRating mapOutcome(TypingOutcome outcome) {
    switch (outcome.accuracy) {
      case TypingAccuracy.wrong:
        return SRSRating.again;
      case TypingAccuracy.close:
        return SRSRating.hard;
      case TypingAccuracy.exact:
        if (outcome.responseTimeMs != null &&
            outcome.responseTimeMs! < fastThresholdMs) {
          return SRSRating.easy;
        }
        return SRSRating.good;
    }
  }
}

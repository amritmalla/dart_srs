import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

class TrueFalseAdapter implements StudyTypeAdapter<TrueFalseOutcome> {
  final int averageResponseTimeMs;
  const TrueFalseAdapter({this.averageResponseTimeMs = 5000});

  @override
  SRSRating mapOutcome(TrueFalseOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;
    final time = outcome.responseTimeMs;
    if (time > averageResponseTimeMs * 2) return SRSRating.hard;
    if (time < averageResponseTimeMs * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}

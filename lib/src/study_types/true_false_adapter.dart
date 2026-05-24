import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// A [StudyTypeAdapter] for True/False study flows.
///
/// Maps correctness and response time to an [SRSRating] grade.
class TrueFalseAdapter implements StudyTypeAdapter<TrueFalseOutcome> {
  /// The average response time in milliseconds used to threshold ratings.
  final int averageResponseTimeMs;

  /// Creates a constant [TrueFalseAdapter] with a custom response threshold.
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

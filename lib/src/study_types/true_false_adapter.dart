import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// A [StudyTypeAdapter] for True/False study flows.
///
/// Maps correctness and response time to an [SRSRating] grade.
class TrueFalseAdapter implements StudyTypeAdapter<TrueFalseOutcome> {
  /// The average response time in milliseconds used to threshold ratings.
  final int averageResponseTimeMs;

  /// Whether a fast correct answer may be graded Easy. Defaults to `false`.
  ///
  /// Recognizing an answer is easier than recalling it, so by default a correct
  /// answer is Good at most.
  final bool allowEasy;

  /// Creates a constant [TrueFalseAdapter] with a custom response threshold.
  const TrueFalseAdapter({
    this.averageResponseTimeMs = 5000,
    this.allowEasy = false,
  });

  @override
  SRSRating mapOutcome(TrueFalseOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;
    final time = outcome.responseTimeMs;
    if (time > averageResponseTimeMs * 2) return SRSRating.hard;
    if (allowEasy && time < averageResponseTimeMs * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}

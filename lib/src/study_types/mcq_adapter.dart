import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// A [StudyTypeAdapter] for Multiple Choice Question (MCQ) study flows.
///
/// Maps correctness, response time, and the number of options to an [SRSRating] grade.
class MCQAdapter implements StudyTypeAdapter<MCQOutcome> {
  /// The base average response time in milliseconds used to threshold ratings.
  final int averageResponseTimeMs;

  /// The factor weight applied based on options count to adjust response time thresholds.
  final double optionsWeight;

  /// Whether a fast correct answer may be graded Easy. Defaults to `false`.
  ///
  /// Recognizing an answer is easier than recalling it, so by default a correct
  /// answer is Good at most.
  final bool allowEasy;

  /// Creates a constant [MCQAdapter] with adjustable response thresholds.
  const MCQAdapter({
    this.averageResponseTimeMs = 10000,
    this.optionsWeight = 0.1,
    this.allowEasy = false,
  });

  @override
  SRSRating mapOutcome(MCQOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;
    final effectiveAverage =
        averageResponseTimeMs * (1 + optionsWeight * outcome.optionsCount);
    final time = outcome.responseTimeMs;
    if (time > effectiveAverage * 2) return SRSRating.hard;
    if (allowEasy && time < effectiveAverage * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}

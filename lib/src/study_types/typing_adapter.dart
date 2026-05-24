import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// A [StudyTypeAdapter] for typing study flows.
///
/// Maps typing accuracy (exact, close, wrong) and optional response time to an [SRSRating] grade.
class TypingAdapter implements StudyTypeAdapter<TypingOutcome> {
  /// The response threshold in milliseconds below which exact matches are graded as Easy.
  final int fastThresholdMs;

  /// Creates a constant [TypingAdapter] with a custom fast response threshold.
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

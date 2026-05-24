import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

class MCQAdapter implements StudyTypeAdapter<MCQOutcome> {
  final int averageResponseTimeMs;
  final double optionsWeight;

  const MCQAdapter({
    this.averageResponseTimeMs = 10000,
    this.optionsWeight = 0.1,
  });

  @override
  SRSRating mapOutcome(MCQOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;
    final effectiveAverage =
        averageResponseTimeMs * (1 + optionsWeight * outcome.optionsCount);
    final time = outcome.responseTimeMs;
    if (time > averageResponseTimeMs * 2) return SRSRating.hard;
    if (time < effectiveAverage * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}

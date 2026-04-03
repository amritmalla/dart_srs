import '../core/srs_rating.dart';

class ReviewLog {
  final String cardId;
  final SRSRating rating;
  final DateTime reviewedAt;
  final double previousStability;
  final double previousDifficulty;
  final CardPhase previousPhase;
  final double newStability;
  final double newDifficulty;
  final CardPhase newPhase;
  final int newScheduledDays;
  final int? responseTimeMs;

  const ReviewLog({
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    required this.previousStability,
    required this.previousDifficulty,
    required this.previousPhase,
    required this.newStability,
    required this.newDifficulty,
    required this.newPhase,
    required this.newScheduledDays,
    this.responseTimeMs,
  });
}

import '../core/srs_rating.dart';
import '../utils/json_reader.dart';
import 'outcomes.dart';

/// An audit trail log entry capturing the changes made by a single card review.
///
/// Two logs with the same data are equal.
class ReviewLog {
  /// The unique identifier of the reviewed card.
  final String cardId;

  /// The rating assigned by the user.
  final SRSRating rating;

  /// The date and time when the review occurred.
  final DateTime reviewedAt;

  /// The card's memory stability before this review.
  final double previousStability;

  /// The card's difficulty before this review.
  final double previousDifficulty;

  /// The card's lifecycle phase before this review.
  final CardPhase previousPhase;

  /// The card's updated memory stability after this review.
  final double newStability;

  /// The card's updated difficulty after this review.
  final double newDifficulty;

  /// The card's updated lifecycle phase after this review.
  final CardPhase newPhase;

  /// The card's new scheduled interval in days.
  final int newScheduledDays;

  /// The response time in milliseconds for the review, if recorded.
  final int? responseTimeMs;

  /// The study mode, such as `mcq`, or `null` if the review did not say.
  ///
  /// See [StudyOutcome.studyType].
  final String? studyType;

  /// Creates a [ReviewLog] capturing the snapshot of a review operation.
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
    this.studyType,
  });

  /// Restores a log saved with [toJson].
  ///
  /// Dates are returned in UTC and unknown fields are ignored. Throws a
  /// [FormatException] if a value is invalid, or if any field is missing except
  /// `responseTimeMs` and `studyType`.
  factory ReviewLog.fromJson(Map<String, dynamic> json) {
    final reader = JsonReader(json);
    return ReviewLog(
      cardId: reader.string('cardId'),
      rating: reader.enumValue('rating', SRSRating.values),
      reviewedAt: reader.date('reviewedAt'),
      previousStability: reader.number('previousStability'),
      previousDifficulty: reader.number('previousDifficulty'),
      previousPhase: reader.enumValue('previousPhase', CardPhase.values),
      newStability: reader.number('newStability'),
      newDifficulty: reader.number('newDifficulty'),
      newPhase: reader.enumValue('newPhase', CardPhase.values),
      newScheduledDays: reader.integer('newScheduledDays'),
      responseTimeMs: reader.optionalInteger('responseTimeMs'),
      studyType: reader.optionalString('studyType'),
    );
  }

  /// Converts the log to a map for `jsonEncode`.
  ///
  /// Dates are written in UTC, and ratings and phases by name.
  Map<String, dynamic> toJson() => {
    'cardId': cardId,
    'rating': rating.name,
    'reviewedAt': reviewedAt.toUtc().toIso8601String(),
    'previousStability': previousStability,
    'previousDifficulty': previousDifficulty,
    'previousPhase': previousPhase.name,
    'newStability': newStability,
    'newDifficulty': newDifficulty,
    'newPhase': newPhase.name,
    'newScheduledDays': newScheduledDays,
    'responseTimeMs': responseTimeMs,
    'studyType': studyType,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewLog &&
          runtimeType == other.runtimeType &&
          _fields == other._fields;

  @override
  int get hashCode => _fields.hashCode;

  Object get _fields => (
    cardId,
    rating,
    reviewedAt.microsecondsSinceEpoch,
    previousStability,
    previousDifficulty,
    previousPhase,
    newStability,
    newDifficulty,
    newPhase,
    newScheduledDays,
    responseTimeMs,
    studyType,
  );
}

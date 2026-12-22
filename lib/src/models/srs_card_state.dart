import '../core/srs_rating.dart';
import '../utils/deep_equals.dart';

/// Represents the scheduling state of a single card in the spaced repetition system.
///
/// Two states with the same data are equal, including nested [metadata]. Dates
/// are equal when they are the same moment, whatever their time zone.
class SRSCardState {
  /// The unique identifier of the card.
  final String cardId;

  /// The memory stability, indicating estimated days before recall probability drops below target retention.
  final double stability;

  /// The difficulty of the card, in the range `[1.0, 10.0]`.
  final double difficulty;

  /// The current phase of the card (e.g. new, learning, review, relearning).
  final CardPhase cardPhase;

  /// The next scheduled review date and time.
  final DateTime dueDate;

  /// The date and time of the last completed review, if any.
  final DateTime? lastReview;

  /// The number of days elapsed between the last review and the current review.
  final int elapsedDays;

  /// The number of days scheduled for the current interval.
  final int scheduledDays;

  /// The total number of successful recall reviews (repetition count).
  final int reps;

  /// The total number of times the card was forgotten (forgetting count).
  final int lapses;

  /// The total number of reviews of any rating completed for this card.
  final int totalReviews;

  /// The current index in the learning/relearning steps sequence.
  final int learningStepIndex;

  /// Optional custom metadata attached to the card state.
  final Map<String, dynamic>? metadata;

  /// Creates an [SRSCardState] representing the scheduling state of a card.
  SRSCardState({
    required this.cardId,
    this.stability = 0.0,
    this.difficulty = 0.0,
    this.cardPhase = CardPhase.newCard,
    DateTime? dueDate,
    this.lastReview,
    this.elapsedDays = 0,
    this.scheduledDays = 0,
    this.reps = 0,
    this.lapses = 0,
    this.totalReviews = 0,
    this.learningStepIndex = 0,
    this.metadata,
  }) : dueDate = dueDate ?? DateTime.now();

  /// Whether the card is due now, by the device's clock.
  bool get isDue => isDueAt(DateTime.now());

  /// Whether the card is due at [time]. Use this with a custom clock.
  bool isDueAt(DateTime time) => !time.isBefore(dueDate);

  /// Whether the card has never been reviewed.
  bool get isNew => cardPhase == CardPhase.newCard;

  /// Whether the card is in the learning phase.
  bool get isLearning => cardPhase == CardPhase.learning;

  /// Whether the card is in the graduated review phase.
  bool get isReview => cardPhase == CardPhase.review;

  /// Whether the card is in the relearning phase after being forgotten.
  bool get isRelearning => cardPhase == CardPhase.relearning;

  /// Returns a copy of this card state with the given fields replaced.
  SRSCardState copyWith({
    String? cardId,
    double? stability,
    double? difficulty,
    CardPhase? cardPhase,
    DateTime? dueDate,
    DateTime? lastReview,
    int? elapsedDays,
    int? scheduledDays,
    int? reps,
    int? lapses,
    int? totalReviews,
    int? learningStepIndex,
    Map<String, dynamic>? metadata,
  }) {
    return SRSCardState(
      cardId: cardId ?? this.cardId,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      cardPhase: cardPhase ?? this.cardPhase,
      dueDate: dueDate ?? this.dueDate,
      lastReview: lastReview ?? this.lastReview,
      elapsedDays: elapsedDays ?? this.elapsedDays,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      totalReviews: totalReviews ?? this.totalReviews,
      learningStepIndex: learningStepIndex ?? this.learningStepIndex,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SRSCardState &&
          runtimeType == other.runtimeType &&
          _fields == other._fields &&
          deepEquals(metadata, other.metadata);

  // Leaves out metadata, which is a map and could change.
  @override
  int get hashCode => _fields.hashCode;

  Object get _fields => (
    cardId,
    stability,
    difficulty,
    cardPhase,
    dueDate.microsecondsSinceEpoch,
    lastReview?.microsecondsSinceEpoch,
    elapsedDays,
    scheduledDays,
    reps,
    lapses,
    totalReviews,
    learningStepIndex,
  );
}

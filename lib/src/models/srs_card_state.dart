import '../core/srs_rating.dart';
import '../utils/deep_equals.dart';
import '../utils/json_reader.dart';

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

  /// Restores a card saved with [toJson].
  ///
  /// Dates are returned in UTC. Unknown fields are ignored, and other missing
  /// fields get their defaults, but `cardId`, `cardPhase` and `dueDate` are
  /// required. Throws a [FormatException] if one is missing or a value is invalid.
  factory SRSCardState.fromJson(Map<String, dynamic> json) {
    final reader = JsonReader(json);
    return SRSCardState(
      cardId: reader.string('cardId'),
      stability: reader.number('stability', 0),
      difficulty: reader.number('difficulty', 0),
      cardPhase: reader.enumValue('cardPhase', CardPhase.values),
      dueDate: reader.date('dueDate'),
      lastReview: reader.optionalDate('lastReview'),
      elapsedDays: reader.integer('elapsedDays', 0),
      scheduledDays: reader.integer('scheduledDays', 0),
      reps: reader.integer('reps', 0),
      lapses: reader.integer('lapses', 0),
      totalReviews: reader.integer('totalReviews', 0),
      learningStepIndex: reader.integer('learningStepIndex', 0),
      metadata: reader.optionalMap('metadata'),
    );
  }

  /// Converts the card to a map for `jsonEncode`.
  ///
  /// Dates are written in UTC and the phase by name. [metadata] is included as it
  /// is, so its values must be JSON-compatible.
  Map<String, dynamic> toJson() => {
    'cardId': cardId,
    'stability': stability,
    'difficulty': difficulty,
    'cardPhase': cardPhase.name,
    'dueDate': dueDate.toUtc().toIso8601String(),
    'lastReview': lastReview?.toUtc().toIso8601String(),
    'elapsedDays': elapsedDays,
    'scheduledDays': scheduledDays,
    'reps': reps,
    'lapses': lapses,
    'totalReviews': totalReviews,
    'learningStepIndex': learningStepIndex,
    'metadata': metadata,
  };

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

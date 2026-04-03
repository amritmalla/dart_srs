import '../core/srs_rating.dart';

class SRSCardState {
  final String cardId;
  final double stability;
  final double difficulty;
  final CardPhase cardPhase;
  final DateTime dueDate;
  final DateTime? lastReview;
  final int elapsedDays;
  final int scheduledDays;
  final int reps;
  final int lapses;
  final int totalReviews;
  final int learningStepIndex;
  final Map<String, dynamic>? metadata;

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

  bool get isDue => DateTime.now().isAfter(dueDate);
  bool get isNew => cardPhase == CardPhase.newCard;
  bool get isLearning => cardPhase == CardPhase.learning;
  bool get isReview => cardPhase == CardPhase.review;
  bool get isRelearning => cardPhase == CardPhase.relearning;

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
}

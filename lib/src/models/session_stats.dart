/// Statistics tracked during a study session.
class SessionStats {
  /// The count of reviews graded as Again.
  final int againCount;

  /// The count of reviews graded as Hard.
  final int hardCount;

  /// The count of reviews graded as Good.
  final int goodCount;

  /// The count of reviews graded as Easy.
  final int easyCount;

  /// The total number of unique cards loaded in the session.
  final int totalCards;

  /// The count of brand new cards presented in the session.
  final int newCards;

  /// The count of review-phase cards presented in the session.
  final int reviewCards;

  /// The total accumulated duration of the study session in seconds.
  final int totalTimeSeconds;

  /// The timestamp when the study session started.
  final DateTime? startedAt;

  /// The timestamp when the study session was completed or ended.
  final DateTime? endedAt;

  /// Creates a snapshot of [SessionStats] representing study metrics.
  const SessionStats({
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
    this.totalCards = 0,
    this.newCards = 0,
    this.reviewCards = 0,
    this.totalTimeSeconds = 0,
    this.startedAt,
    this.endedAt,
  });

  /// The total number of ratings submitted in the session (including duplicate cards due to requeues).
  int get totalRatings => againCount + hardCount + goodCount + easyCount;

  /// Returns a copy of these stats with the given fields replaced.
  SessionStats copyWith({
    int? againCount,
    int? hardCount,
    int? goodCount,
    int? easyCount,
    int? totalCards,
    int? newCards,
    int? reviewCards,
    int? totalTimeSeconds,
    DateTime? startedAt,
    DateTime? endedAt,
  }) {
    return SessionStats(
      againCount: againCount ?? this.againCount,
      hardCount: hardCount ?? this.hardCount,
      goodCount: goodCount ?? this.goodCount,
      easyCount: easyCount ?? this.easyCount,
      totalCards: totalCards ?? this.totalCards,
      newCards: newCards ?? this.newCards,
      reviewCards: reviewCards ?? this.reviewCards,
      totalTimeSeconds: totalTimeSeconds ?? this.totalTimeSeconds,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }
}

class SessionStats {
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final int totalCards;
  final int newCards;
  final int reviewCards;
  final int totalTimeSeconds;
  final DateTime? startedAt;
  final DateTime? endedAt;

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

  int get totalRatings => againCount + hardCount + goodCount + easyCount;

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

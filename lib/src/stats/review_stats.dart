import '../core/srs_rating.dart';
import '../models/review_log.dart';

/// Statistics worked out from review logs.
///
/// ```dart
/// final stats = ReviewStats(logs);
/// stats.retention; // 0.87
/// stats.missedCards(limit: 20);
/// ```
///
/// Pass only the logs you want to cover, such as the last 30 days. They can be in
/// any order. Days are calendar days in the device's time zone.
class ReviewStats {
  /// Creates statistics over [logs].
  factory ReviewStats(Iterable<ReviewLog> logs) {
    final indexed = logs.indexed.toList()
      ..sort((a, b) {
        final byTime = a.$2.reviewedAt.compareTo(b.$2.reviewedAt);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    final sorted = [for (final (_, log) in indexed) log];
    final seen = <(String, DateTime)>{};
    return ReviewStats._(sorted, [
      for (final log in sorted)
        // Always record the day, even when the review does not count.
        if (seen.add((log.cardId, _dayOf(log))) &&
            log.previousPhase == CardPhase.review)
          log,
    ]);
  }

  ReviewStats._(this._logs, this._recalls);

  /// All logs, oldest first.
  final List<ReviewLog> _logs;

  /// The logs that count towards [retention].
  final List<ReviewLog> _recalls;

  /// The number of reviews of any kind.
  int get reviewCount => _logs.length;

  /// The number of reviews that count towards [retention].
  ///
  /// These are reviews of cards in [CardPhase.review]. Only a card's first review
  /// of the day counts, because repeating it minutes later proves little.
  int get recallCount => _recalls.length;

  /// How many of the [recallCount] reviews were remembered, so not rated Again.
  int get rememberedCount =>
      _recalls.where((log) => log.rating != SRSRating.again).length;

  /// The share of reviews that were remembered, from 0 to 1.
  ///
  /// Compare it with the scheduler's desired retention. It is `null` when
  /// [recallCount] is 0, and unreliable when it is small.
  double? get retention =>
      _recalls.isEmpty ? null : rememberedCount / recallCount;

  /// The same statistics for each [ReviewLog.studyType].
  ///
  /// Logs without a study type are under `null`.
  late final Map<String?, ReviewStats> byStudyType = Map.unmodifiable({
    for (final type in {for (final log in _logs) log.studyType})
      type: ReviewStats._(
        [..._logs.where((log) => log.studyType == type)],
        [..._recalls.where((log) => log.studyType == type)],
      ),
  });

  /// The cards that keep being missed, worst first.
  ///
  /// A card is included when it was rated Again on at least [minimumMisses]
  /// different days, and dropped once its last [recoveredAfter] study days had no
  /// Again. The day a card is first studied is ignored, because forgetting a new
  /// card is normal.
  ///
  /// Practising these cards does not change their schedule unless you submit the
  /// answers as reviews.
  List<MissedCard> missedCards({
    int? limit,
    int minimumMisses = 2,
    int recoveredAfter = 2,
  }) {
    final cards = <String, Map<DateTime, _Day>>{};
    for (final log in _logs) {
      final day = cards
          .putIfAbsent(log.cardId, () => {})
          .putIfAbsent(_dayOf(log), _Day.new);
      if (log.previousPhase == CardPhase.newCard) day.isFirst = true;
      if (log.rating == SRSRating.again) day.lastMiss = log.reviewedAt;
    }

    final missed = <MissedCard>[];
    cards.forEach((cardId, daysByDate) {
      final days = [...daysByDate.values.where((day) => !day.isFirst)];
      final misses = [for (final day in days) ?day.lastMiss];
      final sinceMiss = days.reversed
          .takeWhile((day) => day.lastMiss == null)
          .length;
      if (misses.isEmpty ||
          misses.length < minimumMisses ||
          sinceMiss >= recoveredAfter) {
        return;
      }
      missed.add(
        MissedCard(
          cardId: cardId,
          missedDays: misses.length,
          studiedDays: days.length,
          lastMissedAt: misses.last,
        ),
      );
    });

    missed.sort((a, b) {
      final byMisses = b.missedDays.compareTo(a.missedDays);
      if (byMisses != 0) return byMisses;
      final byTime = b.lastMissedAt.compareTo(a.lastMissedAt);
      return byTime != 0 ? byTime : a.cardId.compareTo(b.cardId);
    });
    return limit == null ? missed : missed.take(limit).toList();
  }

  static DateTime _dayOf(ReviewLog log) {
    final local = log.reviewedAt.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }
}

class _Day {
  /// Whether the card was first studied on this day.
  bool isFirst = false;

  DateTime? lastMiss;
}

/// A card that keeps being missed. See [ReviewStats.missedCards].
class MissedCard {
  /// The card's identifier.
  final String cardId;

  /// The number of days the card was rated Again at least once.
  final int missedDays;

  /// The number of days the card was studied, without the day it was first studied.
  final int studiedDays;

  /// When the card was last rated Again.
  final DateTime lastMissedAt;

  /// Creates a [MissedCard].
  const MissedCard({
    required this.cardId,
    required this.missedDays,
    required this.studiedDays,
    required this.lastMissedAt,
  });
}

import 'dart:math';

import '../../core/srs_algorithm.dart';
import '../../core/srs_rating.dart';
import '../../exceptions/srs_exceptions.dart';
import '../../models/scheduling_preview.dart';
import '../../models/srs_card_state.dart';
import '../../utils/interval_formatter.dart';

/// The classic SM-2 scheduler, as published by SuperMemo.
///
/// The first two successful reviews give intervals of 1 and 6 days. After that
/// each interval is the previous one times the card's ease, rounded up. Again
/// restarts the sequence. Ratings map to SM-2 grades as Again 2, Hard 3, Good 4
/// and Easy 5.
///
/// Ease is kept in [SRSCardState.metadata] under [easeKey], so **your store must
/// save `metadata`**; without it every card stays at [initialEase]. Stability and
/// difficulty are left unchanged. SM-2 does not consider early or late reviews.
///
/// See https://super-memory.org/english/ol/sm2.htm.
class SM2Algorithm implements SRSAlgorithm {
  /// The [SRSCardState.metadata] key that holds the card's ease.
  static const String easeKey = 'sm2Ease';

  /// The ease of a card that has none stored.
  static const double initialEase = 2.5;

  /// The lowest ease a card can reach.
  static const double minimumEase = 1.3;

  /// The longest interval in days. Defaults to `36500` (about 100 years).
  final int maximumInterval;

  final DateTime Function() _clock;

  /// Creates an [SM2Algorithm] scheduler.
  ///
  /// [clock] sets the review time and defaults to [DateTime.now]. Throws
  /// [InvalidConfigurationException] if [maximumInterval] is not positive.
  SM2Algorithm({this.maximumInterval = 36500, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    if (maximumInterval <= 0) {
      throw InvalidConfigurationException(
        'maximumInterval must be > 0, got $maximumInterval.',
      );
    }
  }

  @override
  SRSCardState getInitialCardState(String cardId) =>
      SRSCardState(cardId: cardId, dueDate: _clock());

  @override
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  }) {
    final card = currentState;
    final now = _clock();
    final wasInReview = card.cardPhase == CardPhase.review;
    final failed = rating == SRSRating.again;
    final ease = _nextEase(_easeOf(card), rating);
    final days = _nextInterval(card, rating, ease);

    return card.copyWith(
      cardPhase: !failed
          ? CardPhase.review
          : wasInReview || card.cardPhase == CardPhase.relearning
          ? CardPhase.relearning
          : CardPhase.learning,
      dueDate: now.add(Duration(days: days)),
      lastReview: now,
      elapsedDays: card.lastReview != null
          ? max(0, now.difference(card.lastReview!).inDays)
          : card.elapsedDays,
      scheduledDays: days,
      reps: card.reps + (failed ? 0 : 1),
      lapses: card.lapses + (failed && wasInReview ? 1 : 0),
      totalReviews: card.totalReviews + 1,
      learningStepIndex: 0,
      metadata: {...?card.metadata, easeKey: ease},
    );
  }

  /// Predicts the interval for each rating.
  ///
  /// Hard, Good and Easy match for a card's first two successful reviews, because
  /// SM-2 fixes those intervals. The rating still changes the ease.
  @override
  SchedulingPreview getSchedulingPreview(SRSCardState cardState) {
    double days(SRSRating rating) => _nextInterval(
      cardState,
      rating,
      _nextEase(_easeOf(cardState), rating),
    ).toDouble();

    final againDays = days(SRSRating.again);
    final hardDays = days(SRSRating.hard);
    final goodDays = days(SRSRating.good);
    final easyDays = days(SRSRating.easy);

    return SchedulingPreview(
      againInterval: IntervalFormatter.format(againDays),
      hardInterval: IntervalFormatter.format(hardDays),
      goodInterval: IntervalFormatter.format(goodDays),
      easyInterval: IntervalFormatter.format(easyDays),
      againDays: againDays,
      hardDays: hardDays,
      goodDays: goodDays,
      easyDays: easyDays,
    );
  }

  double _easeOf(SRSCardState card) {
    final stored = card.metadata?[easeKey];
    return stored is num && stored.isFinite
        ? max(stored.toDouble(), minimumEase)
        : initialEase;
  }

  /// EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)), at least
  /// [minimumEase]. A failed review leaves the ease alone.
  double _nextEase(double ease, SRSRating rating) {
    final change = switch (rating) {
      SRSRating.again || SRSRating.good => 0.0,
      SRSRating.hard => -0.14,
      SRSRating.easy => 0.1,
    };
    return max(ease + change, minimumEase);
  }

  int _nextInterval(SRSCardState card, SRSRating rating, double ease) {
    final int days;
    if (rating == SRSRating.again || card.cardPhase != CardPhase.review) {
      days = 1;
    } else if (card.scheduledDays <= 1) {
      days = 6;
    } else {
      // Rounded up. The small allowance stops a floating-point error, such as
      // 27.000000000000004, from adding a day.
      days = (card.scheduledDays * ease - 1e-6).ceil();
    }
    return min(days, maximumInterval);
  }
}

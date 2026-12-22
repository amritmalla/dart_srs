import 'dart:math';

import '../../core/srs_algorithm.dart';
import '../../core/srs_rating.dart';
import '../../models/scheduling_preview.dart';
import '../../models/srs_card_state.dart';
import '../../utils/interval_formatter.dart';
import 'fsrs6_config.dart';

/// A spaced repetition scheduling algorithm implementing the FSRS-6 scheduler logic.
///
/// It manages card stability, difficulty, and recall probability calculation according
/// to the FSRS-6 mathematical formula. With the default configuration its output
/// matches the official py-fsrs scheduler; see `test/algorithms/fsrs6_reference_test.dart`.
class FSRS6Algorithm implements SRSAlgorithm {
  static const double _minStability = 0.001;

  /// The configuration settings for this algorithm instance.
  final FSRS6Config config;
  final Random _random;
  final DateTime Function() _clock;

  /// Precomputed constants derived from weights.
  late final double _decay; // -w20
  late final double _factor; // 0.9^(1/decay) - 1

  /// Creates an [FSRS6Algorithm] scheduler.
  ///
  /// Pass [random] to control interval fuzzing, and [clock] to control the
  /// review time, for example in tests. [clock] defaults to [DateTime.now].
  FSRS6Algorithm({
    required this.config,
    Random? random,
    DateTime Function()? clock,
  }) : _random = random ?? Random(),
       _clock = clock ?? DateTime.now {
    _decay = -config.weights[20];
    _factor = pow(0.9, 1.0 / _decay) - 1;
  }

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  @override
  SRSCardState getInitialCardState(String cardId) {
    return SRSCardState(
      cardId: cardId,
      cardPhase: CardPhase.newCard,
      stability: 0.0,
      difficulty: 0.0,
      dueDate: _clock(),
      reps: 0,
      lapses: 0,
      totalReviews: 0,
      learningStepIndex: 0,
    );
  }

  @override
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  }) => _review(currentState, rating, _clock(), fuzz: config.enableFuzzing);

  /// Predicts the interval for each rating.
  ///
  /// Intervals are shown without fuzzing, so repeated calls agree with each
  /// other. A fuzzed review can land slightly either side of the preview.
  @override
  SchedulingPreview getSchedulingPreview(SRSCardState cardState) {
    final now = _clock();
    double days(SRSRating rating) =>
        _review(
          cardState,
          rating,
          now,
          fuzz: false,
        ).dueDate.difference(now).inSeconds /
        Duration.secondsPerDay;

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

  // ---------------------------------------------------------------------------
  // Review
  // ---------------------------------------------------------------------------

  SRSCardState _review(
    SRSCardState card,
    SRSRating rating,
    DateTime now, {
    required bool fuzz,
  }) {
    // A clock that moved backwards must not produce a negative interval.
    final elapsedDays = card.lastReview != null
        ? max(0, now.difference(card.lastReview!).inDays)
        : card.elapsedDays;
    final reviewed = _updateMemory(card, rating, elapsedDays).copyWith(
      elapsedDays: elapsedDays,
      lastReview: now,
      totalReviews: card.totalReviews + 1,
    );

    if (card.cardPhase == CardPhase.review) {
      return rating == SRSRating.again
          ? _toStep(
              reviewed.copyWith(lapses: card.lapses + 1),
              CardPhase.relearning,
              0,
              config.relearningSteps[0],
              now,
            )
          : _toReview(reviewed, now, fuzz: fuzz);
    }
    return _reviewInSteps(reviewed, rating, now, fuzz: fuzz);
  }

  /// Updates stability and difficulty. Every phase does this on every review.
  SRSCardState _updateMemory(
    SRSCardState card,
    SRSRating rating,
    int elapsedDays,
  ) {
    final s = card.stability;
    final d = card.difficulty;
    // Stored cards can lack memory state whatever their phase says.
    if (card.cardPhase == CardPhase.newCard || s <= 0 || d <= 0) {
      return card.copyWith(
        stability: max(config.weights[rating.value - 1], _minStability),
        difficulty: _initialDifficulty(rating.value).clamp(1.0, 10.0),
      );
    }

    final double stability;
    if (elapsedDays < 1) {
      stability = _sameDayStability(s, rating);
    } else {
      final r = _retrievability(elapsedDays.toDouble(), s);
      stability = rating == SRSRating.again
          ? _stabilityAfterForgetting(d, s, r)
          : _stabilityAfterRecall(d, s, r, rating);
    }
    return card.copyWith(
      stability: max(stability, _minStability),
      difficulty: _nextDifficulty(d, rating.value),
    );
  }

  /// Moves a new, learning or relearning card through its steps.
  SRSCardState _reviewInSteps(
    SRSCardState card,
    SRSRating rating,
    DateTime now, {
    required bool fuzz,
  }) {
    final relearning = card.cardPhase == CardPhase.relearning;
    final phase = relearning ? CardPhase.relearning : CardPhase.learning;
    final steps = relearning ? config.relearningSteps : config.learningSteps;
    final step = card.cardPhase == CardPhase.newCard
        ? 0
        : card.learningStepIndex;
    final graduatingMinimum = relearning ? 1 : config.graduatingInterval;

    if (rating == SRSRating.again) {
      return _toStep(card, phase, 0, steps[0], now);
    }
    if (rating == SRSRating.easy) {
      return _toReview(card, now, fuzz: fuzz, minimum: config.easyInterval);
    }
    // The configuration may now have fewer steps than when the card was stored.
    if (step >= steps.length) {
      return _toReview(card, now, fuzz: fuzz, minimum: graduatingMinimum);
    }
    if (rating == SRSRating.hard) {
      final int seconds;
      if (step > 0) {
        seconds = steps[step];
      } else if (steps.length == 1) {
        seconds = (steps[0] * 1.5).round();
      } else {
        seconds = ((steps[0] + steps[1]) / 2).round();
      }
      return _toStep(card, phase, step, seconds, now);
    }
    if (step + 1 == steps.length) {
      return _toReview(card, now, fuzz: fuzz, minimum: graduatingMinimum);
    }
    return _toStep(card, phase, step + 1, steps[step + 1], now);
  }

  SRSCardState _toStep(
    SRSCardState card,
    CardPhase phase,
    int step,
    int seconds,
    DateTime now,
  ) => card.copyWith(
    cardPhase: phase,
    learningStepIndex: step,
    dueDate: now.add(Duration(seconds: seconds)),
    scheduledDays: 0,
  );

  SRSCardState _toReview(
    SRSCardState card,
    DateTime now, {
    required bool fuzz,
    int minimum = 1,
  }) {
    var days = min(
      max(_nextInterval(card.stability), minimum),
      config.maximumInterval,
    );
    if (fuzz) days = _fuzz(days, minimum);
    return card.copyWith(
      cardPhase: CardPhase.review,
      learningStepIndex: 0,
      dueDate: now.add(Duration(days: days)),
      scheduledDays: days,
      reps: card.reps + 1,
    );
  }

  // ---------------------------------------------------------------------------
  // FSRS-6 Core Math
  // ---------------------------------------------------------------------------

  /// Initial difficulty D0(G) = w4 - e^(w5*(G-1)) + 1, before clamping
  double _initialDifficulty(int grade) {
    final w = config.weights;
    return w[4] - exp(w[5] * (grade - 1)) + 1;
  }

  /// Next difficulty, clamped [1, 10]:
  /// dD  = -w6 * (G - 3)
  /// D'  = D + dD * (10 - D) / 9       (linear damping)
  /// D'' = w7 * D0(4) + (1 - w7) * D'  (mean reversion; D0(4) is not clamped)
  double _nextDifficulty(double d, int grade) {
    final w = config.weights;
    final damped = d - w[6] * (grade - 3) * (10 - d) / 9;
    final reverted = w[7] * _initialDifficulty(4) + (1 - w[7]) * damped;
    return reverted.clamp(1.0, 10.0);
  }

  /// Retrievability R(t, S) = (1 + factor * t/S)^decay
  double _retrievability(double elapsedDays, double stability) =>
      pow(1 + _factor * elapsedDays / stability, _decay).toDouble();

  /// Next interval in whole days: I(r, S) = (S / factor) * (r^(1/decay) - 1)
  int _nextInterval(double stability) =>
      ((stability / _factor) * (pow(config.desiredRetention, 1.0 / _decay) - 1))
          .round();

  /// Stability after successful recall:
  /// S'r = S * (e^w8 * (11-D) * S^(-w9) * (e^(w10*(1-R)) - 1) * modifier + 1)
  /// modifier: w15 for Hard, w16 for Easy, 1.0 for Good
  double _stabilityAfterRecall(double d, double s, double r, SRSRating rating) {
    final w = config.weights;
    final modifier = switch (rating) {
      SRSRating.hard => w[15],
      SRSRating.easy => w[16],
      _ => 1.0,
    };
    return s *
        (exp(w[8]) *
                (11 - d) *
                pow(s, -w[9]) *
                (exp(w[10] * (1 - r)) - 1) *
                modifier +
            1);
  }

  /// Same-day stability (reviews < 1 day apart):
  /// S' = S * e^(w17 * (G - 3 + w18)) * S^(-w19)
  /// Only Again may lower it.
  double _sameDayStability(double s, SRSRating rating) {
    final w = config.weights;
    final multiplier = exp(w[17] * (rating.value - 3 + w[18])) * pow(s, -w[19]);
    return s * (rating == SRSRating.again ? multiplier : max(multiplier, 1.0));
  }

  /// Stability after forgetting:
  /// S'f = min(long_term, short_term)
  /// long_term = w11 * D^(-w12) * ((S+1)^w13 - 1) * e^(w14*(1-R))
  /// short_term = S / e^(w17*w18)
  double _stabilityAfterForgetting(double d, double s, double r) {
    final w = config.weights;
    final longTerm =
        w[11] * pow(d, -w[12]) * (pow(s + 1, w[13]) - 1) * exp(w[14] * (1 - r));
    final shortTerm = s / exp(w[17] * w[18]);
    return min(longTerm, shortTerm);
  }

  // ---------------------------------------------------------------------------
  // Fuzzing
  // ---------------------------------------------------------------------------

  /// Picks a whole day around [days], each with an equal chance. The spread is
  /// one day, plus 15% of the part between 2.5 and 7 days, 10% of the part
  /// between 7 and 20, and 5% of anything beyond. The result never drops below
  /// [minimum], unless `maximumInterval` is lower still.
  int _fuzz(int days, int minimum) {
    if (days < 2.5) return days;

    var delta = 1.0;
    for (final (start, end, factor) in const [
      (2.5, 7.0, 0.15),
      (7.0, 20.0, 0.1),
      (20.0, double.infinity, 0.05),
    ]) {
      delta += factor * max(min(days.toDouble(), end) - start, 0.0);
    }

    final upper = min((days + delta).round(), config.maximumInterval);
    final lower = min(max(max(2, minimum), (days - delta).round()), upper);
    return lower + _random.nextInt(upper - lower + 1);
  }
}

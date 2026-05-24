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
/// to the FSRS-6 mathematical formula.
class FSRS6Algorithm implements SRSAlgorithm {
  /// The configuration settings for this algorithm instance.
  final FSRS6Config config;
  final Random _random;

  /// Precomputed constants derived from weights.
  late final double _decay; // -w20
  late final double _factor; // 0.9^(1/decay) - 1

  /// Creates an [FSRS6Algorithm] scheduler with a configuration and optional custom random seed.
  FSRS6Algorithm({required this.config, Random? random})
    : _random = random ?? Random() {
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
      dueDate: DateTime.now(),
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
  }) {
    final now = DateTime.now();

    switch (currentState.cardPhase) {
      case CardPhase.newCard:
        return _handleNewCard(currentState, rating, now);
      case CardPhase.learning:
        return _handleLearning(currentState, rating, now);
      case CardPhase.review:
        return _handleReview(currentState, rating, now);
      case CardPhase.relearning:
        return _handleRelearning(currentState, rating, now);
    }
  }

  @override
  SchedulingPreview getSchedulingPreview(SRSCardState cardState) {
    final again = calculateNextReview(
      currentState: cardState,
      rating: SRSRating.again,
    );
    final hard = calculateNextReview(
      currentState: cardState,
      rating: SRSRating.hard,
    );
    final good = calculateNextReview(
      currentState: cardState,
      rating: SRSRating.good,
    );
    final easy = calculateNextReview(
      currentState: cardState,
      rating: SRSRating.easy,
    );

    final now = DateTime.now();
    double daysDiff(SRSCardState s) =>
        s.dueDate.difference(now).inSeconds / 86400.0;

    final againDays = max(0.0, daysDiff(again));
    final hardDays = max(0.0, daysDiff(hard));
    final goodDays = max(0.0, daysDiff(good));
    final easyDays = max(0.0, daysDiff(easy));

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
  // State handlers
  // ---------------------------------------------------------------------------

  SRSCardState _handleNewCard(
    SRSCardState card,
    SRSRating rating,
    DateTime now,
  ) {
    final g = rating.value; // 1-4
    final s0 = _initialStability(g);
    final d0 = _initialDifficulty(g);
    final steps = config.learningSteps;

    switch (rating) {
      case SRSRating.again:
        // Learning, step 0, interval = first learning step
        return card.copyWith(
          cardPhase: CardPhase.learning,
          stability: s0,
          difficulty: d0,
          learningStepIndex: 0,
          dueDate: now.add(Duration(seconds: steps[0])),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.hard:
        // Learning, step 0, interval = avg of first two steps (or first if only one)
        final interval = steps.length >= 2
            ? ((steps[0] + steps[1]) / 2).round()
            : steps[0];
        return card.copyWith(
          cardPhase: CardPhase.learning,
          stability: s0,
          difficulty: d0,
          learningStepIndex: 0,
          dueDate: now.add(Duration(seconds: interval)),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.good:
        // Learning step 1 (or graduate if only one step)
        if (steps.length <= 1) {
          // Graduate immediately
          final days = config.graduatingInterval;
          return card.copyWith(
            cardPhase: CardPhase.review,
            stability: s0,
            difficulty: d0,
            learningStepIndex: 0,
            dueDate: now.add(Duration(days: days)),
            scheduledDays: days,
            reps: card.reps + 1,
            lastReview: now,
            totalReviews: card.totalReviews + 1,
          );
        }
        return card.copyWith(
          cardPhase: CardPhase.learning,
          stability: s0,
          difficulty: d0,
          learningStepIndex: 1,
          dueDate: now.add(Duration(seconds: steps[1])),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.easy:
        // Graduate to review with easy interval
        final days = config.easyInterval;
        return card.copyWith(
          cardPhase: CardPhase.review,
          stability: s0,
          difficulty: d0,
          learningStepIndex: 0,
          dueDate: now.add(Duration(days: days)),
          scheduledDays: days,
          reps: card.reps + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );
    }
  }

  SRSCardState _handleLearning(
    SRSCardState card,
    SRSRating rating,
    DateTime now,
  ) {
    final steps = config.learningSteps;
    final currentStep = card.learningStepIndex;

    switch (rating) {
      case SRSRating.again:
        // Reset to step 0
        return card.copyWith(
          cardPhase: CardPhase.learning,
          learningStepIndex: 0,
          dueDate: now.add(Duration(seconds: steps[0])),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.hard:
        // Stay at current step, interval = avg of adjacent steps or 1.5x current
        int interval;
        if (currentStep < steps.length - 1) {
          interval = ((steps[currentStep] + steps[currentStep + 1]) / 2)
              .round();
        } else {
          interval = (steps[currentStep] * 1.5).round();
        }
        return card.copyWith(
          cardPhase: CardPhase.learning,
          learningStepIndex: currentStep,
          dueDate: now.add(Duration(seconds: interval)),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.good:
        // Advance to next step or graduate
        final nextStep = currentStep + 1;
        if (nextStep >= steps.length) {
          // Graduate to review
          final days = _graduateInterval(card);
          return card.copyWith(
            cardPhase: CardPhase.review,
            learningStepIndex: 0,
            dueDate: now.add(Duration(days: days)),
            scheduledDays: days,
            reps: card.reps + 1,
            lastReview: now,
            totalReviews: card.totalReviews + 1,
          );
        }
        return card.copyWith(
          cardPhase: CardPhase.learning,
          learningStepIndex: nextStep,
          dueDate: now.add(Duration(seconds: steps[nextStep])),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.easy:
        // Graduate to review with FSRS-calculated or easy interval
        final fsrsDays = _nextInterval(card.stability, config.desiredRetention);
        final days = max(config.easyInterval, fsrsDays.round());
        final clampedDays = min(days, config.maximumInterval);
        final fuzzedDays = _maybeFuzz(clampedDays);
        return card.copyWith(
          cardPhase: CardPhase.review,
          learningStepIndex: 0,
          dueDate: now.add(Duration(days: fuzzedDays)),
          scheduledDays: fuzzedDays,
          reps: card.reps + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );
    }
  }

  SRSCardState _handleReview(
    SRSCardState card,
    SRSRating rating,
    DateTime now,
  ) {
    final elapsedDays = card.lastReview != null
        ? max(0, now.difference(card.lastReview!).inDays)
        : card.elapsedDays;
    final isSameDay = elapsedDays < 1;
    final retrievability = _retrievability(
      elapsedDays.toDouble(),
      card.stability,
    );
    final newDifficulty = _nextDifficulty(card.difficulty, rating.value);

    switch (rating) {
      case SRSRating.again:
        // Lapse → relearning
        final newStability = _stabilityAfterForgetting(
          card.difficulty,
          card.stability,
          retrievability,
        );
        final relearningSteps = config.relearningSteps;
        return card.copyWith(
          cardPhase: CardPhase.relearning,
          stability: newStability,
          difficulty: newDifficulty,
          learningStepIndex: 0,
          dueDate: now.add(Duration(seconds: relearningSteps[0])),
          scheduledDays: 0,
          elapsedDays: elapsedDays,
          lapses: card.lapses + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.hard:
      case SRSRating.good:
      case SRSRating.easy:
        final double newStability;
        if (isSameDay) {
          newStability = _sameDayStability(card.stability, rating.value);
        } else {
          newStability = _stabilityAfterRecall(
            card.difficulty,
            card.stability,
            retrievability,
            rating,
          );
        }
        final days = _nextInterval(
          newStability,
          config.desiredRetention,
        ).round();
        final clampedDays = max(1, min(days, config.maximumInterval));
        final fuzzedDays = _maybeFuzz(clampedDays);
        return card.copyWith(
          cardPhase: CardPhase.review,
          stability: newStability,
          difficulty: newDifficulty,
          dueDate: now.add(Duration(days: fuzzedDays)),
          scheduledDays: fuzzedDays,
          elapsedDays: elapsedDays,
          reps: card.reps + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );
    }
  }

  SRSCardState _handleRelearning(
    SRSCardState card,
    SRSRating rating,
    DateTime now,
  ) {
    final steps = config.relearningSteps;
    final currentStep = card.learningStepIndex;

    switch (rating) {
      case SRSRating.again:
        // Reset to first relearning step
        return card.copyWith(
          cardPhase: CardPhase.relearning,
          learningStepIndex: 0,
          dueDate: now.add(Duration(seconds: steps[0])),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.hard:
        // Stay at current step
        int interval;
        if (currentStep < steps.length - 1) {
          interval = ((steps[currentStep] + steps[currentStep + 1]) / 2)
              .round();
        } else {
          interval = (steps[currentStep] * 1.5).round();
        }
        return card.copyWith(
          cardPhase: CardPhase.relearning,
          learningStepIndex: currentStep,
          dueDate: now.add(Duration(seconds: interval)),
          scheduledDays: 0,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.good:
        // Graduate back to review
        final days = _regraduateInterval(card);
        return card.copyWith(
          cardPhase: CardPhase.review,
          learningStepIndex: 0,
          dueDate: now.add(Duration(days: days)),
          scheduledDays: days,
          reps: card.reps + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );

      case SRSRating.easy:
        // Graduate back to review with longer interval
        final fsrsDays = _nextInterval(card.stability, config.desiredRetention);
        final days = max(config.easyInterval, fsrsDays.round());
        final clampedDays = min(days, config.maximumInterval);
        final fuzzedDays = _maybeFuzz(clampedDays);
        return card.copyWith(
          cardPhase: CardPhase.review,
          learningStepIndex: 0,
          dueDate: now.add(Duration(days: fuzzedDays)),
          scheduledDays: fuzzedDays,
          reps: card.reps + 1,
          lastReview: now,
          totalReviews: card.totalReviews + 1,
        );
    }
  }

  // ---------------------------------------------------------------------------
  // FSRS-6 Core Math
  // ---------------------------------------------------------------------------

  /// Initial stability S0(G) = max(w[G-1], 0.01)
  double _initialStability(int grade) {
    return max(config.weights[grade - 1], 0.01);
  }

  /// Initial difficulty D0(G) = w4 - e^(w5*(G-1)) + 1, clamped [1, 10]
  double _initialDifficulty(int grade) {
    final w = config.weights;
    final d = w[4] - exp(w[5] * (grade - 1)) + 1;
    return d.clamp(1.0, 10.0);
  }

  /// Next difficulty D' = w7*D0(4) + (1-w7)*(D - w6*(G-3)), clamped [1, 10]
  double _nextDifficulty(double d, int grade) {
    final w = config.weights;
    final d0Rating4 = _initialDifficulty(4);
    final newD = w[7] * d0Rating4 + (1 - w[7]) * (d - w[6] * (grade - 3));
    return newD.clamp(1.0, 10.0);
  }

  /// Retrievability R(t, S) = (1 + factor * t/S)^decay
  double _retrievability(double elapsedDays, double stability) {
    if (stability <= 0) return 0.0;
    return pow(1 + _factor * elapsedDays / stability, _decay).toDouble();
  }

  /// Next interval I(r, S) = (S / factor) * (r^(1/decay) - 1)
  double _nextInterval(double stability, double desiredRetention) {
    if (stability <= 0) return 1.0;
    final interval =
        (stability / _factor) * (pow(desiredRetention, 1.0 / _decay) - 1);
    return max(1.0, interval);
  }

  /// Stability after successful recall:
  /// S'r = S * (e^w8 * (11-D) * S^(-w9) * (e^(w10*(1-R)) - 1) * modifier + 1)
  /// modifier: w15 for Hard, w16 for Easy, 1.0 for Good
  double _stabilityAfterRecall(double d, double s, double r, SRSRating rating) {
    final w = config.weights;
    double modifier;
    switch (rating) {
      case SRSRating.hard:
        modifier = w[15];
      case SRSRating.easy:
        modifier = w[16];
      case SRSRating.good:
        modifier = 1.0;
      case SRSRating.again:
        modifier = 1.0; // Should not be called for again
    }
    final newS =
        s *
        (exp(w[8]) *
                (11 - d) *
                pow(s, -w[9]) *
                (exp(w[10] * (1 - r)) - 1) *
                modifier +
            1);
    return max(0.01, newS);
  }

  /// Same-day stability (reviews < 1 day apart):
  /// S' = S * e^(w17 * (G - 3 + w18)) * S^(-w19)
  double _sameDayStability(double s, int grade) {
    final w = config.weights;
    final multiplier = exp(w[17] * (grade - 3 + w[18])) * pow(s, -w[19]);
    // Ensure at least 1.0x multiplier for Good/Easy
    return max(s, s * multiplier);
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
    return max(0.01, min(longTerm, shortTerm));
  }

  // ---------------------------------------------------------------------------
  // Graduation helpers
  // ---------------------------------------------------------------------------

  int _graduateInterval(SRSCardState card) {
    // Use FSRS-calculated interval or graduating interval, whichever is larger
    final fsrsDays = _nextInterval(card.stability, config.desiredRetention);
    return max(config.graduatingInterval, fsrsDays.round());
  }

  int _regraduateInterval(SRSCardState card) {
    // After relearning, use FSRS stability to compute interval
    final fsrsDays = _nextInterval(card.stability, config.desiredRetention);
    return max(1, fsrsDays.round());
  }

  // ---------------------------------------------------------------------------
  // Fuzzing
  // ---------------------------------------------------------------------------

  /// Reference fuzzing formula:
  /// delta = 1.0
  /// if days >= 2.5:  delta += 0.15 * min(days, 7) - 2.5
  /// if days >= 7:    delta += 0.1 * min(days, 20) - 7
  /// if days >= 20:   delta += 0.05 * (days - 20)
  int _maybeFuzz(int days) {
    if (!config.enableFuzzing) return days;
    final d = days.toDouble();
    if (d < 2.5) return days;

    var delta = 1.0;
    if (d >= 2.5) delta += 0.15 * min(d, 7.0) - 2.5;
    if (d >= 7.0) delta += 0.1 * min(d, 20.0) - 7.0;
    if (d >= 20.0) delta += 0.05 * (d - 20.0);

    final lower = (d - delta).round();
    final upper = (d + delta).round();
    if (upper <= lower) return days;
    return lower + _random.nextInt(upper - lower + 1);
  }
}

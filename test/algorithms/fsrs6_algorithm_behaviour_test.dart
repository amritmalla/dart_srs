import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 3, 1, 12);

  FSRS6Algorithm algorithm(FSRS6Config config) =>
      FSRS6Algorithm(config: config, clock: () => now);

  SRSCardState card(
    CardPhase phase, {
    double stability = 10,
    double difficulty = 5,
    int step = 0,
    int daysAgo = 0,
  }) => SRSCardState(
    cardId: 'card',
    cardPhase: phase,
    stability: stability,
    difficulty: difficulty,
    learningStepIndex: step,
    dueDate: now,
    lastReview: now.subtract(Duration(days: daysAgo)),
  );

  test('the clock sets lastReview, dueDate and the initial due date', () {
    final fsrs = algorithm(FSRS6Config(enableFuzzing: false));
    final initial = fsrs.getInitialCardState('card');
    expect(initial.dueDate, now);
    final next = fsrs.calculateNextReview(
      currentState: initial,
      rating: SRSRating.again,
    );
    expect(next.lastReview, now);
    expect(next.dueDate, now.add(const Duration(minutes: 1)));
  });

  test('graduating and easy intervals are minimums', () {
    final fsrs = algorithm(
      FSRS6Config(
        graduatingInterval: 6,
        easyInterval: 20,
        enableFuzzing: false,
      ),
    );
    int days(SRSCardState state, SRSRating rating) => fsrs
        .calculateNextReview(currentState: state, rating: rating)
        .scheduledDays;

    final learning = card(CardPhase.learning, stability: 2, step: 1);
    expect(days(learning, SRSRating.good), 6);
    expect(days(learning, SRSRating.easy), 20);
    expect(days(fsrs.getInitialCardState('new'), SRSRating.easy), 20);
    // A card FSRS already spaces further out keeps its longer interval.
    final strong = card(CardPhase.learning, stability: 50, step: 1);
    expect(days(strong, SRSRating.good), 50);
  });

  test('fuzzing never goes below the graduating and easy minimums', () {
    final fsrs = algorithm(
      FSRS6Config(graduatingInterval: 6, easyInterval: 20),
    );
    Set<int> days(SRSCardState state, SRSRating rating) => {
      for (var i = 0; i < 500; i++)
        fsrs
            .calculateNextReview(currentState: state, rating: rating)
            .scheduledDays,
    };

    final learning = card(CardPhase.learning, stability: 2, step: 1);
    for (final (seen, minimum) in [
      (days(learning, SRSRating.good), 6),
      (days(learning, SRSRating.easy), 20),
      (days(fsrs.getInitialCardState('new'), SRSRating.easy), 20),
      (days(card(CardPhase.relearning, stability: 2), SRSRating.easy), 20),
    ]) {
      expect(seen, everyElement(greaterThanOrEqualTo(minimum)));
      // Intervals still vary above the minimum.
      expect(seen.length, greaterThan(1));
    }
  });

  test('no phase schedules past maximumInterval, even with a minimum', () {
    final fsrs = algorithm(
      FSRS6Config(
        maximumInterval: 30,
        graduatingInterval: 90,
        easyInterval: 90,
      ),
    );
    for (final phase in CardPhase.values) {
      for (final rating in SRSRating.values) {
        final next = fsrs.calculateNextReview(
          currentState: card(phase, stability: 500, step: 1, daysAgo: 400),
          rating: rating,
        );
        expect(next.scheduledDays, lessThanOrEqualTo(30));
      }
    }
  });

  test('a step beyond the configured steps graduates instead of throwing', () {
    final fsrs = algorithm(FSRS6Config(enableFuzzing: false));
    for (final phase in [CardPhase.learning, CardPhase.relearning]) {
      final next = fsrs.calculateNextReview(
        currentState: card(phase, step: 5),
        rating: SRSRating.hard,
      );
      expect(next.cardPhase, CardPhase.review);
      expect(next.learningStepIndex, 0);
    }
  });

  test('a review card without memory state gets a finite schedule', () {
    final next = algorithm(FSRS6Config(enableFuzzing: false))
        .calculateNextReview(
          currentState: SRSCardState(
            cardId: 'card',
            cardPhase: CardPhase.review,
            dueDate: now,
          ),
          rating: SRSRating.good,
        );
    expect(next.stability, FSRS6Constants.defaultWeights[2]);
    expect(next.difficulty, inInclusiveRange(1, 10));
  });

  test('a device clock moved backwards counts as a same-day review', () {
    final next = algorithm(FSRS6Config(enableFuzzing: false))
        .calculateNextReview(
          currentState: card(CardPhase.review, daysAgo: -3),
          rating: SRSRating.good,
        );
    expect(next.elapsedDays, 0);
    expect(next.stability, greaterThanOrEqualTo(10));
  });

  test('the preview is stable and unfuzzed while fuzzing is on', () {
    final fuzzed = algorithm(FSRS6Config());
    final exact = algorithm(FSRS6Config(enableFuzzing: false));
    final state = card(CardPhase.review, stability: 100, daysAgo: 100);
    final expected = exact
        .calculateNextReview(currentState: state, rating: SRSRating.good)
        .scheduledDays;
    for (var i = 0; i < 20; i++) {
      expect(fuzzed.getSchedulingPreview(state).goodDays, expected);
    }
  });

  test('default fuzzing actually varies the interval', () {
    final fsrs = algorithm(FSRS6Config());
    final seen = {
      for (var i = 0; i < 200; i++)
        fsrs
            .calculateNextReview(
              currentState: card(CardPhase.review, stability: 30),
              rating: SRSRating.hard,
            )
            .scheduledDays,
    };
    expect(seen.length, greaterThan(1));
  });

  test('engine and session share the injected clock', () async {
    final store = InMemoryCardStateStore();
    final logs = _Logs();
    final fsrs = algorithm(FSRS6Config(enableFuzzing: false));
    final engine = SRSEngine<FlashcardOutcome>(
      algorithm: fsrs,
      adapter: const FlashcardAdapter(),
      store: store,
      reviewLogger: logs,
      clock: () => now,
    );
    await store.saveCardState(fsrs.getInitialCardState('card'));
    await engine.reviewCard(
      'card',
      const FlashcardOutcome(rating: SRSRating.good),
    );
    final session = engine.createSession(['card']);
    await session.start();
    await session.submitReview(SRSRating.easy);
    expect(logs.all.map((log) => log.reviewedAt), [now, now]);
    expect(session.result!.duration, Duration.zero);
    expect(session.stats.startedAt, now);
  });
}

class _Logs implements ReviewLogger {
  final all = <ReviewLog>[];

  @override
  Future<void> logReview(ReviewLog log) async => all.add(log);
}

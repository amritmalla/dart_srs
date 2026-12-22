import 'dart:convert';

import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';
import 'package:test/test.dart';

/// Expected values are worked out by hand from the published SM-2 description,
/// https://super-memory.org/english/ol/sm2.htm.
void main() {
  const again = SRSRating.again;
  const hard = SRSRating.hard;
  const good = SRSRating.good;
  const easy = SRSRating.easy;

  late DateTime now;
  late SM2Algorithm sm2;

  setUp(() {
    now = DateTime.utc(2026, 3, 1, 12);
    sm2 = SM2Algorithm(clock: () => now);
  });

  double ease(SRSCardState card) =>
      card.metadata![SM2Algorithm.easeKey] as double;

  /// Reviews a new card on each due date and returns every resulting state.
  List<SRSCardState> run(List<SRSRating> ratings) {
    var card = sm2.getInitialCardState('card');
    return [
      for (final rating in ratings)
        () {
          card = sm2.calculateNextReview(currentState: card, rating: rating);
          now = card.dueDate;
          return card;
        }(),
    ];
  }

  List<int> days(List<SRSRating> ratings) => [
    for (final card in run(ratings)) card.scheduledDays,
  ];

  SRSCardState inReview(int scheduledDays, {Map<String, dynamic>? metadata}) =>
      SRSCardState(
        cardId: 'card',
        cardPhase: CardPhase.review,
        scheduledDays: scheduledDays,
        dueDate: now,
        metadata: metadata,
      );

  test('a new card is due now and has no reviews', () {
    final card = sm2.getInitialCardState('card');
    expect(card.cardPhase, CardPhase.newCard);
    expect(card.dueDate, now);
    expect(card.totalReviews, 0);
  });

  test('Good: 1, 6, then x2.5 rounded up', () {
    // 6*2.5=15, 15*2.5=37.5, 38*2.5=95, 95*2.5=237.5
    expect(days([good, good, good, good, good, good]), [1, 6, 15, 38, 95, 238]);
  });

  test('Hard: ease falls 0.14 a time', () {
    // Ease 2.36, 2.22, 2.08, 1.94: 6*2.08=12.48, 13*1.94=25.22
    final cards = run([hard, hard, hard, hard]);
    expect(cards.map((c) => c.scheduledDays), [1, 6, 13, 26]);
    expect(ease(cards.last), closeTo(1.94, 1e-9));
  });

  test('Easy: ease rises 0.1 a time', () {
    // Ease 2.6, 2.7, 2.8, 2.9: 6*2.8=16.8, 17*2.9=49.3
    final cards = run([easy, easy, easy, easy]);
    expect(cards.map((c) => c.scheduledDays), [1, 6, 17, 50]);
    expect(ease(cards.last), closeTo(2.9, 1e-9));
  });

  test('Again restarts the intervals but keeps the ease', () {
    // Ease 2.6, 2.7, 2.8, kept at 2.8: 6*2.8=16.8
    final cards = run([easy, easy, easy, again, good, good, good]);
    expect(cards.map((c) => c.scheduledDays), [1, 6, 17, 1, 1, 6, 17]);
    expect(ease(cards.last), closeTo(2.8, 1e-9));
  });

  test('ease never drops below 1.3', () {
    final cards = run(List.filled(12, hard));
    expect(ease(cards.last), 1.3);
    expect(ease(cards[7]), closeTo(1.38, 1e-9));
  });

  test('exact products are not rounded up by floating-point error', () {
    for (var hundredths = 130; hundredths <= 400; hundredths++) {
      final next = sm2.calculateNextReview(
        currentState: inReview(
          100,
          metadata: {SM2Algorithm.easeKey: hundredths / 100},
        ),
        rating: good,
      );
      expect(next.scheduledDays, hundredths);
    }
  });

  test('phases and counters', () {
    final cards = run([again, good, again, again, good]);
    expect(cards.map((c) => c.cardPhase), [
      CardPhase.learning,
      CardPhase.review,
      CardPhase.relearning,
      CardPhase.relearning,
      CardPhase.review,
    ]);
    // Only forgetting a card in review is a lapse.
    expect(cards.map((c) => c.lapses), [0, 0, 1, 1, 1]);
    expect(cards.map((c) => c.reps), [0, 1, 1, 1, 2]);
    expect(cards.last.totalReviews, 5);
  });

  test('sets the review and due dates from the clock', () {
    final card = inReview(
      6,
    ).copyWith(lastReview: now.subtract(const Duration(days: 8)));
    final next = sm2.calculateNextReview(currentState: card, rating: good);
    expect(next.lastReview, now);
    expect(next.elapsedDays, 8);
    expect(next.dueDate, now.add(const Duration(days: 15)));
  });

  test('keeps app metadata and does not modify the original', () {
    final metadata = <String, dynamic>{'deck': 'gre'};
    final next = sm2.calculateNextReview(
      currentState: inReview(6, metadata: metadata),
      rating: easy,
    );
    expect(next.metadata, {'deck': 'gre', SM2Algorithm.easeKey: 2.6});
    expect(metadata, {'deck': 'gre'});
  });

  test('ease survives JSON, and unusable values are replaced', () {
    int next(Object? stored) => sm2
        .calculateNextReview(
          currentState: inReview(
            10,
            metadata: jsonDecode(jsonEncode({SM2Algorithm.easeKey: stored})),
          ),
          rating: good,
        )
        .scheduledDays;
    expect(next(2), 20);
    expect(next(2.0), 20);
    expect(next(0.5), 13);
    expect(next('bad'), 25);
    expect(next(null), 25);
  });

  test('maximumInterval caps every interval and must be positive', () {
    sm2 = SM2Algorithm(maximumInterval: 30, clock: () => now);
    expect(days([good, good, good, good, good]), [1, 6, 15, 30, 30]);
    expect(
      () => SM2Algorithm(maximumInterval: 0),
      throwsA(isA<InvalidConfigurationException>()),
    );
  });

  test('the preview matches the review for every rating', () {
    for (final card in [
      sm2.getInitialCardState('new'),
      inReview(1),
      inReview(20),
    ]) {
      final preview = sm2.getSchedulingPreview(card);
      final expected = [
        for (final rating in SRSRating.values)
          sm2
              .calculateNextReview(currentState: card, rating: rating)
              .scheduledDays,
      ];
      expect([
        preview.againDays,
        preview.hardDays,
        preview.goodDays,
        preview.easyDays,
      ], expected);
    }
  });

  group('switching algorithm', () {
    late FSRS6Algorithm fsrs;
    setUp(() {
      fsrs = FSRS6Algorithm(
        config: FSRS6Config(enableFuzzing: false),
        clock: () => now,
      );
    });

    test('FSRS starts an SM-2 card with fresh memory values', () {
      final card = run([good, good, good]).last;
      final next = fsrs.calculateNextReview(currentState: card, rating: good);
      expect(next.stability, FSRS6Constants.defaultWeights[2]);
      expect(next.difficulty, inInclusiveRange(1, 10));
    });

    test('SM-2 continues from the interval FSRS set', () {
      final card = inReview(20).copyWith(stability: 20, difficulty: 5);
      final next = sm2.calculateNextReview(currentState: card, rating: good);
      expect(next.scheduledDays, 50);
      expect(next.stability, 20);
      expect(next.difficulty, 5);
    });
  });

  test('works with SRSEngine and StudySession', () async {
    final store = InMemoryCardStateStore();
    final engine = SRSEngine<FlashcardOutcome>(
      algorithm: sm2,
      adapter: const FlashcardAdapter(),
      store: store,
      clock: () => now,
    );
    await store.saveCardState(sm2.getInitialCardState('card'));
    final session = engine.createSession(['card']);
    await session.start();
    await session.submitReview(again);
    expect(session.state, SessionState.active);
    await session.submitReview(good);
    expect(session.state, SessionState.completed);

    final next = await engine.reviewCard(
      'card',
      const FlashcardOutcome(rating: easy),
    );
    expect(next.scheduledDays, 6);
    expect(ease(next), closeTo(2.6, 1e-9));
  });
}

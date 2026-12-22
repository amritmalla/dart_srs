import 'package:test/test.dart';
import 'package:dart_srs/src/session/study_session.dart';
import 'package:dart_srs/src/session/requeuing_strategy.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/models/review_log.dart';
import 'package:dart_srs/src/storage/review_logger.dart';
import 'package:dart_srs/testing/in_memory_store.dart';
import 'package:dart_srs/src/exceptions/srs_exceptions.dart';

void main() {
  late FSRS6Algorithm algorithm;
  late InMemoryCardStateStore store;
  late List<SRSCardState> cards;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
    store = InMemoryCardStateStore();
    cards = List.generate(3, (i) => algorithm.getInitialCardState('card_$i'));
    store.seed(cards);
  });

  group('StudySession', () {
    test('starts in notStarted state', () {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      expect(session.state, SessionState.notStarted);
    });

    test('start transitions to active and loads cards', () async {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      expect(session.state, SessionState.active);
      expect(session.currentCard, isNotNull);
      expect(session.stats.totalCards, 3);
    });

    test('submitReview advances to next card', () async {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      final firstCard = session.currentCard;
      await session.submitReview(SRSRating.easy);
      expect(session.currentCard?.cardId, isNot(firstCard?.cardId));
    });

    test('session auto-completes when queue is empty (all easy)', () async {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      for (var i = 0; i < 3; i++) {
        await session.submitReview(SRSRating.easy);
      }
      expect(session.state, SessionState.completed);
      expect(session.result, isNotNull);
      expect(session.result!.cardsReviewed, 3);
    });

    test('again requeues card to end of queue', () async {
      final session = StudySession(
        cardIds: ['card_0'],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      await session.submitReview(SRSRating.again);
      expect(session.state, SessionState.active);
      expect(session.currentCard, isNotNull);
    });

    test('stats track rating counts', () async {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      await session.submitReview(SRSRating.again);
      await session.submitReview(SRSRating.easy);
      expect(session.stats.againCount, 1);
      expect(session.stats.easyCount, 1);
    });

    test('pause and resume work correctly', () async {
      final session = StudySession(
        cardIds: cards.map((c) => c.cardId).toList(),
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      session.pause();
      expect(session.state, SessionState.paused);
      session.resume();
      expect(session.state, SessionState.active);
    });

    test('submitReview on completed session throws', () async {
      final session = StudySession(
        cardIds: ['card_0'],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      await session.submitReview(SRSRating.easy);
      expect(session.state, SessionState.completed);
      expect(
        () => session.submitReview(SRSRating.good),
        throwsA(isA<SessionStateException>()),
      );
    });

    test('empty card list → immediately completed', () async {
      final session = StudySession(
        cardIds: [],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      expect(session.state, SessionState.completed);
    });

    test('card states are saved to store after review', () async {
      final session = StudySession(
        cardIds: ['card_0'],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      await session.submitReview(SRSRating.easy);
      final saved = await store.getCardState('card_0');
      expect(saved, isNotNull);
      expect(saved!.cardPhase, isNot(CardPhase.newCard));
    });

    /// Answers Good until the session ends and returns the number of reviews.
    Future<int> goodsUntilDone(FSRS6Config config, SRSCardState card) async {
      store.seed([card]);
      final session = StudySession(
        cardIds: [card.cardId],
        algorithm: FSRS6Algorithm(config: config),
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await session.start();
      var reviews = 0;
      while (session.state == SessionState.active && reviews < 10) {
        await session.submitReview(SRSRating.good);
        reviews++;
      }
      return reviews;
    }

    test('requeues Good using the configured learning steps', () async {
      final card = SRSCardState(cardId: 'steps');
      expect(await goodsUntilDone(FSRS6Config(), card), 1);
      // Steps 1 and 2 come back; the last step, 3, waits for its due time.
      expect(
        await goodsUntilDone(
          FSRS6Config(learningSteps: [60, 300, 600, 900]),
          card,
        ),
        3,
      );
    });

    test('requeues Good in relearning until the card graduates', () async {
      final card = SRSCardState(
        cardId: 'lapsed',
        cardPhase: CardPhase.relearning,
        stability: 5,
        difficulty: 5,
        lastReview: DateTime.now(),
      );
      expect(await goodsUntilDone(FSRS6Config(), card), 1);
      expect(
        await goodsUntilDone(FSRS6Config(relearningSteps: [600, 1200]), card),
        2,
      );
      final saved = await store.getCardState('lapsed');
      expect(saved!.cardPhase, CardPhase.review);
    });

    test('logs response time in milliseconds', () async {
      var now = DateTime.utc(2026);
      final logger = _Logs();
      final session = StudySession(
        cardIds: ['card_0'],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
        reviewLogger: logger,
        clock: () => now,
      );
      await session.start();
      now = now.add(const Duration(milliseconds: 1950));
      await session.submitReview(SRSRating.easy);
      expect(logger.all.single.responseTimeMs, 1950);
      expect(session.stats.totalTimeSeconds, 1);
    });
  });
}

class _Logs implements ReviewLogger {
  final all = <ReviewLog>[];

  @override
  Future<void> logReview(ReviewLog log) async => all.add(log);
}

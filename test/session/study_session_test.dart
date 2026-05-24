import 'package:test/test.dart';
import 'package:dart_srs/src/session/study_session.dart';
import 'package:dart_srs/src/session/requeuing_strategy.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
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
  });
}

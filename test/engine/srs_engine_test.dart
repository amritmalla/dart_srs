import 'package:test/test.dart';
import 'package:dart_srs/src/core/srs_engine.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/study_types/flashcard_adapter.dart';
import 'package:dart_srs/src/study_types/mcq_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';
import 'package:dart_srs/src/models/review_log.dart';
import 'package:dart_srs/src/storage/review_logger.dart';
import 'package:dart_srs/src/exceptions/srs_exceptions.dart';
import 'package:dart_srs/testing/in_memory_store.dart';

class _MockReviewLogger implements ReviewLogger {
  final List<ReviewLog> logs = [];
  @override
  Future<void> logReview(ReviewLog log) async {
    logs.add(log);
  }
}

void main() {
  late InMemoryCardStateStore store;
  late FSRS6Algorithm algorithm;

  setUp(() {
    store = InMemoryCardStateStore();
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  group('SRSEngine — Flashcard', () {
    late SRSEngine<FlashcardOutcome> engine;
    setUp(() {
      engine = SRSEngine(
        algorithm: algorithm,
        adapter: const FlashcardAdapter(),
        store: store,
      );
    });

    test('reviewCard updates card state in store', () async {
      store.seed([algorithm.getInitialCardState('card_1')]);
      await engine.reviewCard(
        'card_1',
        FlashcardOutcome(rating: SRSRating.good),
      );
      final updated = await store.getCardState('card_1');
      expect(updated, isNotNull);
      expect(updated!.cardPhase, isNot(CardPhase.newCard));
      expect(updated.totalReviews, 1);
    });

    test('reviewCard throws CardNotFoundException for missing card', () async {
      expect(
        () => engine.reviewCard(
          'nonexistent',
          FlashcardOutcome(rating: SRSRating.good),
        ),
        throwsA(isA<CardNotFoundException>()),
      );
    });

    test('getDueCards returns due cards', () async {
      store.seed([
        SRSCardState(
          cardId: 'due_1',
          cardPhase: CardPhase.review,
          dueDate: DateTime.now().subtract(const Duration(hours: 1)),
        ),
        SRSCardState(
          cardId: 'future_1',
          cardPhase: CardPhase.review,
          dueDate: DateTime.now().add(const Duration(days: 5)),
        ),
      ]);
      final dueCards = await engine.getDueCards();
      expect(dueCards.length, 1);
      expect(dueCards.first.cardId, 'due_1');
    });

    test('getSchedulingPreview returns preview for card', () async {
      store.seed([algorithm.getInitialCardState('card_1')]);
      final preview = await engine.getSchedulingPreview('card_1');
      expect(preview.againInterval, isNotEmpty);
      expect(preview.easyDays, greaterThan(preview.againDays));
    });

    test('createSession returns a StudySession', () {
      store.seed([algorithm.getInitialCardState('card_1')]);
      final session = engine.createSession(['card_1']);
      expect(session, isNotNull);
    });
  });

  group('SRSEngine — MCQ', () {
    test('reviewCard with MCQ outcome works', () async {
      final engine = SRSEngine(
        algorithm: algorithm,
        adapter: const MCQAdapter(),
        store: store,
      );
      store.seed([algorithm.getInitialCardState('card_1')]);
      await engine.reviewCard(
        'card_1',
        MCQOutcome(isCorrect: true, responseTimeMs: 5000, optionsCount: 4),
      );
      final updated = await store.getCardState('card_1');
      expect(updated!.totalReviews, 1);
    });
  });

  group('SRSEngine — ReviewLogger', () {
    test('logs reviews when ReviewLogger is provided', () async {
      final logger = _MockReviewLogger();
      final engine = SRSEngine(
        algorithm: algorithm,
        adapter: const FlashcardAdapter(),
        store: store,
        reviewLogger: logger,
      );
      store.seed([algorithm.getInitialCardState('card_1')]);
      await engine.reviewCard(
        'card_1',
        FlashcardOutcome(rating: SRSRating.good),
      );
      expect(logger.logs.length, 1);
      expect(logger.logs.first.cardId, 'card_1');
      expect(logger.logs.first.rating, SRSRating.good);
    });

    test('does not log when ReviewLogger is null', () async {
      final engine = SRSEngine(
        algorithm: algorithm,
        adapter: const FlashcardAdapter(),
        store: store,
      );
      store.seed([algorithm.getInitialCardState('card_1')]);
      await engine.reviewCard(
        'card_1',
        FlashcardOutcome(rating: SRSRating.good),
      );
    });
  });
}

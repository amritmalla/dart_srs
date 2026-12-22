// ignore_for_file: unused_local_variable, avoid_print
import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';

Future<void> main() async {
  // 1. Set up the engine
  final algorithm = FSRS6Algorithm(
    config: FSRS6Config(),
  ); // Uses reference defaults
  final adapter = FlashcardAdapter();
  final store = InMemoryCardStateStore(); // Use your own store in production

  final engine = SRSEngine(
    algorithm: algorithm,
    adapter: adapter,
    store: store,
  );

  // 2. Create some cards
  for (var i = 0; i < 5; i++) {
    final card = algorithm.getInitialCardState('card_$i');
    await store.saveCardState(card);
  }

  // 3. Review a single card
  final updated = await engine.reviewCard(
    'card_0',
    FlashcardOutcome(rating: SRSRating.good),
  );
  print('Card 0 next review: ${updated.dueDate}');

  // 4. Get scheduling preview
  final preview = await engine.getSchedulingPreview('card_1');
  print(
    'Card 1 preview — Again: ${preview.againInterval}, '
    'Hard: ${preview.hardInterval}, '
    'Good: ${preview.goodInterval}, '
    'Easy: ${preview.easyInterval}',
  );

  // 5. Run a study session
  final session = engine.createSession([
    'card_1',
    'card_2',
    'card_3',
    'card_4',
  ]);
  await session.start();

  while (session.state == SessionState.active) {
    final card = session.currentCard!;
    print('Reviewing: ${card.cardId}');
    await session.submitReview(SRSRating.good);
  }

  print(
    'Session complete! '
    'Cards reviewed: ${session.result!.cardsReviewed}, '
    'Duration: ${session.result!.duration}',
  );

  // 6. MCQ example
  final mcqEngine = SRSEngine(
    algorithm: FSRS6Algorithm(config: FSRS6Config()),
    adapter: MCQAdapter(averageResponseTimeMs: 8000),
    store: store,
  );

  // Reset card_0 for MCQ demo
  await store.saveCardState(algorithm.getInitialCardState('card_0'));
  final mcqResult = await mcqEngine.reviewCard(
    'card_0',
    MCQOutcome(isCorrect: true, responseTimeMs: 3000, optionsCount: 4),
  );
  print(
    'MCQ result — phase: ${mcqResult.cardPhase}, '
    'next due: ${mcqResult.dueDate}',
  );

  // 7. Mix study modes in one session
  final mixedEngine = SRSEngine(
    algorithm: algorithm,
    adapter: MixedAdapter()
      ..add(const MCQAdapter())
      ..add(const TypingAdapter()),
    store: store,
  );
  await store.saveCardState(algorithm.getInitialCardState('word_1'));
  await store.saveCardState(algorithm.getInitialCardState('word_2'));
  final mixed = mixedEngine.createSession(['word_1', 'word_2']);
  await mixed.start();
  await mixed.submitOutcome(
    const MCQOutcome(isCorrect: true, responseTimeMs: 4200, optionsCount: 4),
  );
  final accuracy = const TypedAnswerChecker().check(
    'recieve',
    accepted: ['receive'],
  ); // One typo, so TypingAccuracy.close
  await mixed.submitOutcome(TypingOutcome(accuracy: accuracy));
  print(
    'Mixed session — Good: ${mixed.stats.goodCount}, '
    'Hard: ${mixed.stats.hardCount}',
  );
}

import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';
import 'package:test/test.dart';

class _BrokenLogger implements ReviewLogger {
  @override
  Future<void> logReview(ReviewLog log) async => throw StateError('no space');
}

void main() {
  late InMemoryCardStateStore store;
  late FSRS6Algorithm algorithm;
  late List<(Object, StackTrace)> errors;

  SRSEngine<FlashcardOutcome> engine({bool report = true}) => SRSEngine(
    algorithm: algorithm,
    adapter: const FlashcardAdapter(),
    store: store,
    reviewLogger: _BrokenLogger(),
    onLogError: report ? (error, stack) => errors.add((error, stack)) : null,
  );
  const easy = FlashcardOutcome(rating: SRSRating.easy);

  setUp(() {
    errors = [];
    store = InMemoryCardStateStore();
    algorithm = FSRS6Algorithm(config: FSRS6Config());
    store.seed([algorithm.getInitialCardState('a')]);
  });

  test('reviewCard reports a failed log and still saves', () async {
    await engine().reviewCard('a', easy);
    expect(errors.single.$1, isStateError);
    expect((await store.getCardState('a'))!.isNew, isFalse);
  });

  test('a session reports a failed log and still finishes', () async {
    final session = engine().createSession(['a']);
    await session.start();
    await session.submitReview(SRSRating.easy);
    expect(errors.single.$1, isStateError);
    expect(session.state, SessionState.completed);
  });

  test('without onLogError a failed log does not stop the review', () async {
    await engine(report: false).reviewCard('a', easy);
    expect((await store.getCardState('a'))!.isNew, isFalse);
  });

  test('the in-memory store returns a card due exactly now', () async {
    final due = DateTime.utc(2026);
    final card = SRSCardState(
      cardId: 'b',
      cardPhase: CardPhase.review,
      dueDate: due,
    );
    store.seed([card]);
    expect(await store.getDueCards(due), [card]);
    expect(
      await store.getDueCards(due.subtract(const Duration(seconds: 1))),
      isEmpty,
    );
  });
}

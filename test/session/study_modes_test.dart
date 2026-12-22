import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';
import 'package:test/test.dart';

class _Logs implements ReviewLogger {
  final all = <ReviewLog>[];

  @override
  Future<void> logReview(ReviewLog log) async => all.add(log);
}

class _Store extends InMemoryCardStateStore {
  bool failing = false;

  @override
  Future<void> saveCardState(SRSCardState state) async {
    if (failing) throw StateError('disk full');
    return super.saveCardState(state);
  }
}

/// A custom outcome that names its own study mode.
class _ListeningOutcome implements StudyOutcome {
  const _ListeningOutcome();

  @override
  String get studyType => 'listening';

  @override
  int? get responseTimeMs => 800;
}

class _ListeningAdapter implements StudyTypeAdapter<_ListeningOutcome> {
  const _ListeningAdapter();

  @override
  SRSRating mapOutcome(_ListeningOutcome outcome) => SRSRating.easy;
}

/// A custom outcome that knows nothing about [StudyOutcome].
class _PlainOutcome {
  const _PlainOutcome();
}

class _PlainAdapter implements StudyTypeAdapter<_PlainOutcome> {
  const _PlainAdapter();

  @override
  SRSRating mapOutcome(_PlainOutcome outcome) => SRSRating.easy;
}

void main() {
  const mcq = MCQOutcome(
    isCorrect: true,
    responseTimeMs: 4200,
    optionsCount: 4,
  );
  const typing = TypingOutcome(accuracy: TypingAccuracy.exact);

  late DateTime now;
  late _Store store;
  late _Logs logs;
  late FSRS6Algorithm algorithm;
  late SRSEngine<Object> engine;

  setUp(() {
    now = DateTime.utc(2026);
    store = _Store();
    logs = _Logs();
    algorithm = FSRS6Algorithm(config: FSRS6Config(), clock: () => now);
    engine = SRSEngine(
      algorithm: algorithm,
      store: store,
      reviewLogger: logs,
      clock: () => now,
      adapter: MixedAdapter()
        ..add(const FlashcardAdapter())
        ..add(const MCQAdapter())
        ..add(const TypingAdapter())
        ..add(const _ListeningAdapter())
        ..add(const _PlainAdapter()),
    );
    store.seed([
      for (final id in ['a', 'b', 'c']) algorithm.getInitialCardState(id),
    ]);
  });

  void wait(int milliseconds) =>
      now = now.add(Duration(milliseconds: milliseconds));

  List<(String?, int?)> logged() => [
    for (final log in logs.all) (log.studyType, log.responseTimeMs),
  ];

  test('the built-in outcomes name their study mode', () {
    const outcomes = <StudyOutcome>[
      FlashcardOutcome(rating: SRSRating.good, responseTimeMs: 5),
      mcq,
      typing,
      TrueFalseOutcome(isCorrect: true, responseTimeMs: 7),
    ];
    // These are stored in apps' review logs, so they must not change.
    expect(outcomes.map((o) => o.studyType), [
      'flashcard',
      'mcq',
      'typing',
      'trueFalse',
    ]);
    expect(outcomes.map((o) => o.responseTimeMs), [5, 4200, null, 7]);
  });

  group('SRSEngine.reviewCard', () {
    test('logs the study mode and response time', () async {
      await engine.reviewCard('a', mcq);
      await engine.reviewCard('a', typing);
      await engine.reviewCard('a', const _ListeningOutcome());
      await engine.reviewCard('a', const _PlainOutcome());
      expect(logged(), [
        ('mcq', 4200),
        ('typing', null),
        ('listening', 800),
        (null, null),
      ]);
    });

    test('an unknown outcome type changes nothing', () async {
      const unknown = TrueFalseOutcome(isCorrect: true, responseTimeMs: 1);
      await expectLater(engine.reviewCard('a', unknown), throwsArgumentError);
      expect((await store.getCardState('a'))!.isNew, isTrue);
      expect(logs.all, isEmpty);
    });
  });

  group('StudySession.submitOutcome', () {
    test('mixes study modes in one session', () async {
      final session = engine.createSession(['a', 'b', 'c']);
      await session.start();
      wait(9000);
      await session.submitOutcome(mcq);
      wait(1500);
      await session.submitOutcome(typing);
      wait(700);
      await session.submitOutcome(const _PlainOutcome());

      expect(session.state, SessionState.completed);
      expect(logs.all.map((log) => log.rating), [
        SRSRating.good,
        SRSRating.good,
        SRSRating.easy,
      ]);
      // The outcome's own time is used first, then the session's timer.
      expect(logged(), [('mcq', 4200), ('typing', 1500), (null, 700)]);
      expect(session.stats.goodCount, 2);
      expect(session.stats.easyCount, 1);
    });

    test('schedules and requeues exactly like submitReview', () async {
      final session = engine.createSession(['a']);
      await session.start();
      await session.submitOutcome(
        const MCQOutcome(isCorrect: false, responseTimeMs: 1, optionsCount: 4),
      );
      expect(session.stats.againCount, 1);
      expect(session.currentCard!.cardId, 'a');

      final expected = algorithm.calculateNextReview(
        currentState: algorithm.getInitialCardState('a'),
        rating: SRSRating.again,
      );
      final saved = (await store.getCardState('a'))!;
      expect(saved.stability, expected.stability);
      expect(saved.dueDate, expected.dueDate);
    });

    test('an unknown outcome type leaves the card in the queue', () async {
      final session = engine.createSession(['a']);
      await session.start();
      const unknown = TrueFalseOutcome(isCorrect: true, responseTimeMs: 1);
      await expectLater(session.submitOutcome(unknown), throwsArgumentError);
      expect(session.currentCard!.cardId, 'a');
      expect((await store.getCardState('a'))!.isNew, isTrue);
      await session.submitOutcome(mcq);
      expect(session.state, SessionState.completed);
    });

    test('needs an active session and an adapter', () async {
      final notStarted = engine.createSession(['a']);
      await expectLater(
        notStarted.submitOutcome(mcq),
        throwsA(isA<SessionStateException>()),
      );

      final noAdapter = StudySession<Object>(
        cardIds: ['a'],
        algorithm: algorithm,
        store: store,
        requeueingStrategy: const DefaultRequeuingStrategy(),
      );
      await noAdapter.start();
      await expectLater(
        noAdapter.submitOutcome(mcq),
        throwsA(isA<SessionStateException>()),
      );
    });

    test('submitReview still works and logs no study mode', () async {
      final session = engine.createSession(['a']);
      await session.start();
      wait(1200);
      await session.submitReview(SRSRating.easy);
      expect(logged(), [(null, 1200)]);
    });
  });

  test('a card whose save failed can be retried', () async {
    final session = engine.createSession(['a', 'b']);
    await session.start();
    store.failing = true;
    await expectLater(session.submitReview(SRSRating.easy), throwsStateError);
    expect(session.currentCard!.cardId, 'a');
    expect(session.remainingCards, 2);
    expect(session.stats.easyCount, 0);
    expect(logs.all, isEmpty);

    store.failing = false;
    await session.submitReview(SRSRating.easy);
    await session.submitReview(SRSRating.easy);
    expect(session.state, SessionState.completed);
    expect(logs.all.map((log) => log.cardId), ['a', 'b']);
  });
}

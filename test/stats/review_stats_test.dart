import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';
import 'package:test/test.dart';

const _again = SRSRating.again;
const _hard = SRSRating.hard;
const _good = SRSRating.good;

class _Logs implements ReviewLogger {
  final all = <ReviewLog>[];

  @override
  Future<void> logReview(ReviewLog log) async => all.add(log);
}

/// A log on local calendar day [day] at [hour].
ReviewLog _log(
  int day,
  SRSRating rating, {
  String card = 'a',
  CardPhase phase = CardPhase.review,
  int hour = 10,
  int minute = 0,
  String? type,
}) => ReviewLog(
  cardId: card,
  rating: rating,
  reviewedAt: DateTime(2026, 3, day, hour, minute),
  previousStability: 1,
  previousDifficulty: 5,
  previousPhase: phase,
  newStability: 1,
  newDifficulty: 5,
  newPhase: CardPhase.review,
  newScheduledDays: 1,
  studyType: type,
);

void main() {
  group('retention', () {
    test('is null without reviews that count', () {
      expect(ReviewStats([]).retention, isNull);
      final learning = ReviewStats([_log(1, _good, phase: CardPhase.learning)]);
      expect(learning.retention, isNull);
      expect(learning.reviewCount, 1);
      expect(learning.recallCount, 0);
    });

    test('is the share of review cards not rated Again', () {
      final stats = ReviewStats([
        _log(1, _good),
        _log(2, _hard),
        _log(3, SRSRating.easy),
        _log(4, _again),
      ]);
      expect(stats.rememberedCount, 3);
      expect(stats.recallCount, 4);
      expect(stats.retention, 0.75);
    });

    test('ignores new, learning and relearning cards', () {
      final stats = ReviewStats([
        _log(1, _good),
        for (final phase in CardPhase.values)
          if (phase != CardPhase.review)
            _log(2, _again, card: phase.name, phase: phase),
      ]);
      expect(stats.retention, 1);
      expect(stats.reviewCount, 4);
    });

    test("counts only a card's first review of the day", () {
      final stats = ReviewStats([
        _log(1, _again),
        _log(1, _good, hour: 11),
        _log(1, _good, card: 'b'),
        _log(2, _good),
      ]);
      expect(stats.recallCount, 3);
      expect(stats.rememberedCount, 2);
    });

    test(
      'a card that graduates and is reviewed the same day is not counted',
      () {
        final stats = ReviewStats([
          _log(1, _good, phase: CardPhase.learning),
          _log(1, _good, hour: 11),
        ]);
        expect(stats.recallCount, 0);
      },
    );

    test('days follow the local calendar', () {
      final stats = ReviewStats([
        _log(1, _again, hour: 23, minute: 59),
        _log(2, _good, hour: 0, minute: 1),
      ]);
      expect(stats.recallCount, 2);
      final utc = ReviewStats([
        for (final log in [_log(1, _again, hour: 0), _log(1, _good, hour: 23)])
          ReviewLog.fromJson(log.toJson()),
      ]);
      expect(utc.recallCount, 1);
    });

    test('logs can be in any order', () {
      final logs = [_log(1, _again), _log(1, _good, hour: 11), _log(2, _good)];
      expect(ReviewStats(logs.reversed).retention, 0.5);
      expect(ReviewStats(logs).retention, 0.5);
    });
  });

  test('byStudyType splits the same reviews', () {
    final stats = ReviewStats([
      _log(1, _good, type: 'mcq'),
      _log(2, _good, type: 'mcq'),
      _log(3, _again, type: 'typing'),
      _log(3, _good, type: 'mcq', hour: 11), // second that day: not counted
      _log(4, _good),
    ]);
    expect(stats.byStudyType.keys, {'mcq', 'typing', null});
    expect(stats.byStudyType['mcq']!.reviewCount, 3);
    expect(stats.byStudyType['mcq']!.recallCount, 2);
    expect(stats.byStudyType['mcq']!.retention, 1);
    expect(stats.byStudyType['typing']!.retention, 0);
    expect(stats.byStudyType[null]!.recallCount, 1);
    expect(stats.byStudyType['flashcard'], isNull);
    final total = stats.byStudyType.values.fold(0, (n, s) => n + s.recallCount);
    expect(total, stats.recallCount);
  });

  group('missedCards', () {
    List<String> ids(List<MissedCard> cards) => [
      for (final card in cards) card.cardId,
    ];

    test('needs misses on two different days', () {
      expect(ReviewStats([_log(1, _again)]).missedCards(), isEmpty);
      expect(
        ReviewStats([
          _log(1, _again),
          _log(1, _again, hour: 11, phase: CardPhase.relearning),
        ]).missedCards(),
        isEmpty,
      );

      final card = ReviewStats([
        _log(1, _again),
        _log(2, _good),
        _log(3, _again),
      ]).missedCards().single;
      expect(card.cardId, 'a');
      expect(card.missedDays, 2);
      expect(card.studiedDays, 3);
      expect(card.lastMissedAt, DateTime(2026, 3, 3, 10));
    });

    test('ignores the day a card is first studied', () {
      final logs = [
        _log(1, _again, phase: CardPhase.newCard),
        _log(1, _again, hour: 11, phase: CardPhase.learning),
        _log(2, _again),
      ];
      expect(ReviewStats(logs).missedCards(), isEmpty);
      final card = ReviewStats([...logs, _log(3, _again)]).missedCards().single;
      expect(card.missedDays, 2);
      expect(card.studiedDays, 2);
    });

    test('a card leaves after two study days without a miss', () {
      final logs = [_log(1, _again), _log(2, _again), _log(5, _good)];
      expect(ReviewStats(logs).missedCards(), hasLength(1));
      expect(ReviewStats([...logs, _log(9, _hard)]).missedCards(), isEmpty);
      expect(
        ReviewStats([
          ...logs,
          _log(9, _good),
          _log(9, _again, hour: 11),
        ]).missedCards(),
        hasLength(1),
      );
      expect(
        ReviewStats([...logs, _log(9, _good), _log(20, _again)]).missedCards(),
        hasLength(1),
      );
    });

    test('is sorted worst first, then by latest miss, and can be limited', () {
      final stats = ReviewStats([
        for (final day in [1, 2, 3]) _log(day, _again, card: 'worst'),
        for (final day in [1, 2]) _log(day, _again, card: 'older'),
        for (final day in [2, 3]) _log(day, _again, card: 'newer'),
      ]);
      expect(ids(stats.missedCards()), ['worst', 'newer', 'older']);
      expect(ids(stats.missedCards(limit: 2)), ['worst', 'newer']);
      expect(ids(stats.missedCards(minimumMisses: 3)), ['worst']);
    });

    test('recoveredAfter can be changed', () {
      final stats = ReviewStats([
        _log(1, _again),
        _log(2, _again),
        _log(5, _good),
      ]);
      expect(stats.missedCards(recoveredAfter: 1), isEmpty);
      expect(stats.missedCards(recoveredAfter: 3), hasLength(1));
    });
  });

  test('works on logs from real sessions', () async {
    var now = DateTime(2026, 3, 1, 9);
    final store = InMemoryCardStateStore();
    final logs = _Logs();
    final algorithm = FSRS6Algorithm(
      config: FSRS6Config(enableFuzzing: false),
      clock: () => now,
    );
    final engine = SRSEngine(
      algorithm: algorithm,
      adapter: const MCQAdapter(),
      store: store,
      reviewLogger: logs,
      clock: () => now,
    );
    store.seed([
      algorithm.getInitialCardState('known'),
      algorithm.getInitialCardState('hard'),
    ]);

    Future<void> answer(String id, bool isCorrect) => engine.reviewCard(
      id,
      MCQOutcome(isCorrect: isCorrect, responseTimeMs: 3000, optionsCount: 4),
    );
    Future<void> graduate(String id) async {
      while (!(await store.getCardState(id))!.isReview) {
        await answer(id, true);
        now = now.add(const Duration(minutes: 10));
      }
    }

    await graduate('known');
    await graduate('hard');
    for (var round = 0; round < 3; round++) {
      now = now.add(const Duration(days: 3));
      await answer('known', true);
      await answer('hard', false);
      now = now.add(const Duration(minutes: 10));
      await graduate('hard');
    }

    final stats = ReviewStats(logs.all);
    expect(stats.recallCount, 6);
    expect(stats.retention, 0.5);
    expect(stats.missedCards().single.cardId, 'hard');
    expect(stats.missedCards().single.missedDays, 3);
  });
}

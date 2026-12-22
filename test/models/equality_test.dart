import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

void main() {
  final due = DateTime.utc(2026, 3, 1, 12);

  SRSCardState card([Map<String, dynamic>? metadata]) => SRSCardState(
    cardId: 'a',
    stability: 2,
    difficulty: 5,
    cardPhase: CardPhase.review,
    dueDate: due,
    lastReview: due.subtract(const Duration(days: 2)),
    elapsedDays: 1,
    scheduledDays: 2,
    reps: 3,
    lapses: 1,
    totalReviews: 4,
    metadata: metadata,
  );

  ReviewLog log({int? time = 900, String? type = 'mcq', DateTime? at}) =>
      ReviewLog(
        cardId: 'a',
        rating: SRSRating.good,
        reviewedAt: at ?? due,
        previousStability: 1,
        previousDifficulty: 5,
        previousPhase: CardPhase.learning,
        newStability: 2,
        newDifficulty: 5,
        newPhase: CardPhase.review,
        newScheduledDays: 2,
        responseTimeMs: time,
        studyType: type,
      );

  test('cards with the same data are equal', () {
    expect(card(), card());
    expect(card().hashCode, card().hashCode);
    expect({card(), card()}, hasLength(1));
  });

  test('a difference in any field makes cards unequal', () {
    final other = due.add(const Duration(seconds: 1));
    final changed = [
      card().copyWith(cardId: 'b'),
      card().copyWith(stability: 3),
      card().copyWith(difficulty: 6),
      card().copyWith(cardPhase: CardPhase.relearning),
      card().copyWith(dueDate: other),
      card().copyWith(lastReview: other),
      card().copyWith(elapsedDays: 9),
      card().copyWith(scheduledDays: 9),
      card().copyWith(reps: 9),
      card().copyWith(lapses: 9),
      card().copyWith(totalReviews: 9),
      card().copyWith(learningStepIndex: 9),
      card().copyWith(metadata: {'x': 1}),
    ];
    for (final state in changed) {
      expect(state, isNot(card()));
    }
    expect(changed.toSet(), hasLength(changed.length));
  });

  test('metadata is compared by content', () {
    Map<String, dynamic> metadata(int last) => {
      'deck': 'gre',
      'tags': [
        'verb',
        {'level': last},
      ],
    };
    expect(card(metadata(1)), card(metadata(1)));
    expect(card(metadata(1)).hashCode, card(metadata(1)).hashCode);
    expect(card(metadata(1)), isNot(card(metadata(2))));
    expect(card({'a': null}), isNot(card({'b': null})));
    expect(
      card({'a': []}),
      isNot(
        card({
          'a': [1],
        }),
      ),
    );
    expect(card({}), isNot(card()));
  });

  test('the same moment in another time zone is equal', () {
    expect(card().copyWith(dueDate: due.toLocal()), card());
    expect(log(at: due.toLocal()), log());
  });

  test('review logs are compared by data', () {
    expect(log(), log());
    expect(log().hashCode, log().hashCode);
    expect(log(time: 901), isNot(log()));
    expect(log(type: null), isNot(log()));
    expect(log(at: due.add(const Duration(days: 1))), isNot(log()));
  });

  test('isDueAt includes the due moment', () {
    const second = Duration(seconds: 1);
    expect(card().isDueAt(due.subtract(second)), isFalse);
    expect(card().isDueAt(due), isTrue);
    expect(card().isDueAt(due.add(second)), isTrue);
  });
}

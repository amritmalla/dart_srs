import 'package:test/test.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  group('SRSRating', () {
    test('has correct integer values', () {
      expect(SRSRating.again.value, 1);
      expect(SRSRating.hard.value, 2);
      expect(SRSRating.good.value, 3);
      expect(SRSRating.easy.value, 4);
    });

    test('values list contains all ratings in order', () {
      expect(SRSRating.values.length, 4);
    });
  });

  group('CardPhase', () {
    test('has correct integer values', () {
      expect(CardPhase.newCard.value, 0);
      expect(CardPhase.learning.value, 1);
      expect(CardPhase.review.value, 2);
      expect(CardPhase.relearning.value, 3);
    });
  });

  group('SRSCardState', () {
    test('creates with required fields and correct defaults', () {
      final state = SRSCardState(cardId: 'card_1');
      expect(state.cardId, 'card_1');
      expect(state.stability, 0.0);
      expect(state.difficulty, 0.0);
      expect(state.cardPhase, CardPhase.newCard);
      expect(state.dueDate, isNotNull);
      expect(state.lastReview, isNull);
      expect(state.elapsedDays, 0);
      expect(state.scheduledDays, 0);
      expect(state.reps, 0);
      expect(state.lapses, 0);
      expect(state.totalReviews, 0);
      expect(state.learningStepIndex, 0);
      expect(state.metadata, isNull);
    });

    test('copyWith returns new instance with updated fields', () {
      final original = SRSCardState(cardId: 'card_1');
      final updated = original.copyWith(
        stability: 5.0,
        difficulty: 3.5,
        cardPhase: CardPhase.review,
      );
      expect(updated.cardId, 'card_1');
      expect(updated.stability, 5.0);
      expect(updated.difficulty, 3.5);
      expect(updated.cardPhase, CardPhase.review);
      expect(original.stability, 0.0);
      expect(original.difficulty, 0.0);
      expect(original.cardPhase, CardPhase.newCard);
    });

    test('copyWith preserves all fields when none specified', () {
      final now = DateTime.now();
      final original = SRSCardState(
        cardId: 'card_1',
        stability: 10.0,
        difficulty: 5.0,
        cardPhase: CardPhase.learning,
        dueDate: now,
        lastReview: now,
        elapsedDays: 3,
        scheduledDays: 5,
        reps: 10,
        lapses: 2,
        totalReviews: 12,
        learningStepIndex: 1,
        metadata: {'key': 'value'},
      );
      final copy = original.copyWith();
      expect(copy.cardId, original.cardId);
      expect(copy.stability, original.stability);
      expect(copy.difficulty, original.difficulty);
      expect(copy.cardPhase, original.cardPhase);
      expect(copy.dueDate, original.dueDate);
      expect(copy.lastReview, original.lastReview);
      expect(copy.elapsedDays, original.elapsedDays);
      expect(copy.scheduledDays, original.scheduledDays);
      expect(copy.reps, original.reps);
      expect(copy.lapses, original.lapses);
      expect(copy.totalReviews, original.totalReviews);
      expect(copy.learningStepIndex, original.learningStepIndex);
      expect(copy.metadata, original.metadata);
    });

    test('isDue returns true when dueDate is in the past', () {
      final state = SRSCardState(
        cardId: 'card_1',
        dueDate: DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(state.isDue, true);
    });

    test('isDue returns false when dueDate is in the future', () {
      final state = SRSCardState(
        cardId: 'card_1',
        dueDate: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(state.isDue, false);
    });

    test('isNew returns true only for newCard phase', () {
      expect(SRSCardState(cardId: 'c').isNew, true);
      expect(
        SRSCardState(cardId: 'c', cardPhase: CardPhase.learning).isNew,
        false,
      );
    });
  });
}

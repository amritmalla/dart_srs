import 'dart:convert';

import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

/// These field names and values are stored in apps' databases. They must never
/// change, so they are written out here instead of being taken from the code.
const _cardJson = {
  'cardId': 'a',
  'stability': 2.5,
  'difficulty': 5.25,
  'cardPhase': 'relearning',
  'dueDate': '2026-03-01T12:00:00.000Z',
  'lastReview': '2026-02-27T08:30:15.250Z',
  'elapsedDays': 1,
  'scheduledDays': 2,
  'reps': 3,
  'lapses': 4,
  'totalReviews': 5,
  'learningStepIndex': 6,
  'metadata': {
    'sm2Ease': 2.36,
    'tags': ['verb'],
  },
};

const _logJson = {
  'cardId': 'a',
  'rating': 'hard',
  'reviewedAt': '2026-03-01T12:00:00.000Z',
  'previousStability': 1.5,
  'previousDifficulty': 5.5,
  'previousPhase': 'learning',
  'newStability': 2.5,
  'newDifficulty': 6.5,
  'newPhase': 'review',
  'newScheduledDays': 3,
  'responseTimeMs': 4200,
  'studyType': 'mcq',
};

final _card = SRSCardState(
  cardId: 'a',
  stability: 2.5,
  difficulty: 5.25,
  cardPhase: CardPhase.relearning,
  dueDate: DateTime.utc(2026, 3, 1, 12),
  lastReview: DateTime.utc(2026, 2, 27, 8, 30, 15, 250),
  elapsedDays: 1,
  scheduledDays: 2,
  reps: 3,
  lapses: 4,
  totalReviews: 5,
  learningStepIndex: 6,
  metadata: {
    'sm2Ease': 2.36,
    'tags': ['verb'],
  },
);

final _log = ReviewLog(
  cardId: 'a',
  rating: SRSRating.hard,
  reviewedAt: DateTime.utc(2026, 3, 1, 12),
  previousStability: 1.5,
  previousDifficulty: 5.5,
  previousPhase: CardPhase.learning,
  newStability: 2.5,
  newDifficulty: 6.5,
  newPhase: CardPhase.review,
  newScheduledDays: 3,
  responseTimeMs: 4200,
  studyType: 'mcq',
);

Map<String, dynamic> _throughText(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

Matcher _throwsFormat(String field) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(field)),
);

void main() {
  test('the saved format does not change', () {
    expect(_card.toJson(), _cardJson);
    expect(_log.toJson(), _logJson);
    expect(CardPhase.values.map((p) => p.name), [
      'newCard',
      'learning',
      'review',
      'relearning',
    ]);
    expect(SRSRating.values.map((r) => r.name), [
      'again',
      'hard',
      'good',
      'easy',
    ]);
  });

  test('cards and logs survive a round trip through text', () {
    expect(SRSCardState.fromJson(_throughText(_card.toJson())), _card);
    expect(ReviewLog.fromJson(_throughText(_log.toJson())), _log);

    final newCard = SRSCardState(cardId: 'n', dueDate: DateTime.utc(2026));
    expect(SRSCardState.fromJson(_throughText(newCard.toJson())), newCard);
  });

  test('local dates are saved in UTC as the same moment', () {
    final local = DateTime(2026, 3, 1, 23, 45);
    final restored = SRSCardState.fromJson(
      _throughText(_card.copyWith(dueDate: local).toJson()),
    );
    expect(restored.dueDate.isUtc, isTrue);
    expect(restored.dueDate.isAtSameMomentAs(local), isTrue);
  });

  test('scheduling continues identically after a round trip', () {
    final now = DateTime.utc(2026, 3, 2);
    for (final SRSAlgorithm algorithm in [
      FSRS6Algorithm(
        config: FSRS6Config(enableFuzzing: false),
        clock: () => now,
      ),
      SM2Algorithm(clock: () => now),
    ]) {
      SRSCardState next(SRSCardState card) => algorithm.calculateNextReview(
        currentState: card,
        rating: SRSRating.good,
      );
      final card = next(next(algorithm.getInitialCardState('a')));
      final restored = SRSCardState.fromJson(_throughText(card.toJson()));
      expect(next(restored), next(card));
    }
  });

  test('a card needs only its id, phase and due date', () {
    final card = SRSCardState.fromJson({
      'cardId': 'a',
      'cardPhase': 'newCard',
      'dueDate': '2026-03-01T12:00:00.000Z',
      'addedLater': true,
      'metadata': null,
    });
    expect(
      card,
      SRSCardState(cardId: 'a', dueDate: DateTime.utc(2026, 3, 1, 12)),
    );
  });

  test('a log can lack a response time and study type', () {
    final log = ReviewLog.fromJson(
      {..._logJson}
        ..remove('responseTimeMs')
        ..remove('studyType'),
    );
    expect(log.responseTimeMs, isNull);
    expect(log.studyType, isNull);
  });

  test('missing required fields are named in the error', () {
    for (final field in ['cardId', 'cardPhase', 'dueDate']) {
      expect(
        () => SRSCardState.fromJson({..._cardJson}..remove(field)),
        _throwsFormat(field),
      );
    }
    for (final field in _logJson.keys) {
      if (field == 'responseTimeMs' || field == 'studyType') continue;
      expect(
        () => ReviewLog.fromJson({..._logJson}..remove(field)),
        _throwsFormat(field),
      );
    }
  });

  test('invalid values are named in the error', () {
    const invalid = {
      'cardId': 7,
      'stability': 'high',
      'cardPhase': 'retired',
      'dueDate': 'tomorrow',
      'lastReview': 5,
      'reps': 1.5,
      'metadata': [1],
    };
    invalid.forEach((field, value) {
      expect(
        () => SRSCardState.fromJson({..._cardJson, field: value}),
        _throwsFormat(field),
      );
    });
  });

  test('whole numbers may arrive as doubles and the reverse', () {
    final card = SRSCardState.fromJson({
      ..._cardJson,
      'reps': 3.0,
      'stability': 2,
    });
    expect(card.reps, 3);
    expect(card.stability, 2.0);
  });
}

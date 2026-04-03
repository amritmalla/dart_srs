# dart_srs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the `dart_srs` Flutter package — a pluggable spaced repetition engine shipping with FSRS-6 and four study type adapters.

**Architecture:** Strategy pattern with two independent extension axes: algorithms (`SRSAlgorithm` interface) and study types (`StudyTypeAdapter` interface). An `SRSEngine` orchestrator ties them together with an abstract `CardStateStore` for persistence and optional `ReviewLogger` for audit trails. A `StudySession` class manages card queuing, requeuing, and stats.

**Tech Stack:** Flutter/Dart, flutter_test for testing. No external dependencies beyond Flutter SDK.

**Spec / user docs:** split guides in [docs/README.md](../README.md) (overview, architecture, storage, engine/session, adapters, FSRS-6, etc.).

---

## File Structure

```
lib/
├── dart_srs.dart                         # Public barrel export
├── testing.dart                          # Testing utilities export
├── src/
│   ├── core/
│   │   ├── srs_engine.dart               # Main orchestrator
│   │   ├── srs_algorithm.dart            # Abstract algorithm interface
│   │   └── srs_rating.dart               # SRSRating enum + CardPhase enum
│   ├── algorithms/
│   │   └── fsrs6/
│   │       ├── fsrs6_algorithm.dart      # FSRS-6 implementation
│   │       ├── fsrs6_config.dart         # FSRS6Config class
│   │       └── fsrs6_constants.dart      # Default weights & parameters
│   ├── study_types/
│   │   ├── study_type_adapter.dart       # Abstract adapter interface
│   │   ├── flashcard_adapter.dart        # Flashcard adapter
│   │   ├── mcq_adapter.dart              # MCQ adapter
│   │   ├── typing_adapter.dart           # Typing adapter
│   │   └── true_false_adapter.dart       # True/False adapter
│   ├── models/
│   │   ├── srs_card_state.dart           # Card state model
│   │   ├── scheduling_preview.dart       # Scheduling preview model
│   │   ├── review_log.dart               # Review log model
│   │   ├── session_stats.dart            # Session statistics model
│   │   ├── session_result.dart           # Session completion result
│   │   └── outcomes.dart                 # All outcome classes + TypingAccuracy enum
│   ├── session/
│   │   ├── study_session.dart            # Session lifecycle manager
│   │   └── requeuing_strategy.dart       # RequeuingStrategy interface + DefaultRequeuingStrategy
│   ├── storage/
│   │   ├── card_state_store.dart         # Abstract storage interface
│   │   └── review_logger.dart            # Optional logging interface
│   ├── utils/
│   │   └── interval_formatter.dart       # Human-readable interval formatting
│   └── exceptions/
│       └── srs_exceptions.dart           # All package exceptions
├── testing/
│   └── in_memory_store.dart              # InMemoryCardStateStore for tests

test/
├── models/
│   └── srs_card_state_test.dart
├── algorithms/
│   ├── fsrs6_config_test.dart
│   ├── fsrs6_algorithm_new_card_test.dart
│   ├── fsrs6_algorithm_learning_test.dart
│   ├── fsrs6_algorithm_review_test.dart
│   ├── fsrs6_algorithm_relearning_test.dart
│   └── fsrs6_algorithm_preview_test.dart
├── study_types/
│   ├── flashcard_adapter_test.dart
│   ├── mcq_adapter_test.dart
│   ├── typing_adapter_test.dart
│   └── true_false_adapter_test.dart
├── session/
│   ├── study_session_test.dart
│   └── requeuing_strategy_test.dart
├── engine/
│   └── srs_engine_test.dart
└── utils/
    └── interval_formatter_test.dart
```

---

## Task 1: Project Setup & Boilerplate Cleanup

**Files:**
- Modify: `pubspec.yaml`
- Modify: `analysis_options.yaml`
- Delete: `lib/dart_srs.dart` (will recreate later)
- Delete: `test/dart_srs_test.dart` (will recreate later)

- [ ] **Step 1: Clean up pubspec.yaml**

Replace the contents of `pubspec.yaml`:

```yaml
name: dart_srs
description: A pluggable spaced repetition engine for Flutter. Ships with FSRS-6 algorithm and multiple study type adapters.
version: 0.1.0
homepage: https://github.com/yourusername/dart_srs

environment:
  sdk: ^3.10.7
  flutter: ">=1.17.0"

dependencies:
  flutter:
    sdk: flutter

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
```

- [ ] **Step 2: Delete template files**

```bash
rm lib/dart_srs.dart test/dart_srs_test.dart
```

- [ ] **Step 3: Create directory structure**

```bash
mkdir -p lib/src/core lib/src/algorithms/fsrs6 lib/src/study_types lib/src/models lib/src/session lib/src/storage lib/src/utils lib/src/exceptions lib/testing test/models test/algorithms test/study_types test/session test/engine test/utils
```

- [ ] **Step 4: Initialize git and commit**

```bash
cd D:/projects/flutter/dart_srs
git init
git add -A
git commit -m "chore: initialize dart_srs Flutter package project"
```

---

## Task 2: Enums, Exceptions & Core Models

**Files:**
- Create: `lib/src/core/srs_rating.dart`
- Create: `lib/src/exceptions/srs_exceptions.dart`
- Create: `lib/src/models/outcomes.dart`
- Test: `test/models/srs_card_state_test.dart` (partial — enum tests)

- [ ] **Step 1: Write tests for SRSRating and CardPhase enums**

Create `test/models/srs_card_state_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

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
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/models/srs_card_state_test.dart
```

Expected: FAIL — file `srs_rating.dart` doesn't exist.

- [ ] **Step 3: Implement SRSRating and CardPhase enums**

Create `lib/src/core/srs_rating.dart`:

```dart
/// Universal rating for spaced repetition review outcomes.
///
/// All study types ultimately map their outcomes to one of these four ratings,
/// which the algorithm uses to calculate the next review interval.
enum SRSRating {
  /// Didn't remember — lapse. Card will be relearned.
  again(1),

  /// Significant difficulty recalling.
  hard(2),

  /// Correct recall with some effort.
  good(3),

  /// Instant, effortless recall.
  easy(4);

  const SRSRating(this.value);

  /// The integer value of this rating (1-4).
  final int value;
}

/// The learning phase a card is currently in.
enum CardPhase {
  /// Never reviewed.
  newCard(0),

  /// In initial learning phase (short intervals).
  learning(1),

  /// Graduated to review phase (longer, FSRS-calculated intervals).
  review(2),

  /// Forgot and re-entered learning phase.
  relearning(3);

  const CardPhase(this.value);

  /// The integer value of this phase (0-3).
  final int value;
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/models/srs_card_state_test.dart
```

Expected: PASS.

- [ ] **Step 5: Implement exceptions**

Create `lib/src/exceptions/srs_exceptions.dart`:

```dart
/// Thrown when the SRSEngine is used before required dependencies are provided.
class SRSEngineNotInitializedException implements Exception {
  final String message;
  const SRSEngineNotInitializedException(
      [this.message = 'SRSEngine is not properly initialized.']);
  @override
  String toString() => 'SRSEngineNotInitializedException: $message';
}

/// Thrown when a card is not found in the CardStateStore.
class CardNotFoundException implements Exception {
  final String cardId;
  final String message;
  CardNotFoundException(this.cardId, [String? message])
      : message = message ?? 'Card not found: $cardId';
  @override
  String toString() => 'CardNotFoundException: $message';
}

/// Thrown for invalid session state transitions.
class SessionStateException implements Exception {
  final String message;
  const SessionStateException(this.message);
  @override
  String toString() => 'SessionStateException: $message';
}

/// Thrown when algorithm configuration is invalid.
class InvalidConfigurationException implements Exception {
  final String message;
  const InvalidConfigurationException(this.message);
  @override
  String toString() => 'InvalidConfigurationException: $message';
}
```

- [ ] **Step 6: Implement outcome classes**

Create `lib/src/models/outcomes.dart`:

```dart
import '../core/srs_rating.dart';

/// Accuracy classification for typing study outcomes.
enum TypingAccuracy {
  /// Exact match — correctly typed.
  exact,

  /// Close match — minor typo.
  close,

  /// Wrong — incorrect answer.
  wrong,
}

/// Outcome from a flashcard review — direct rating selection.
class FlashcardOutcome {
  /// The rating the user explicitly selected.
  final SRSRating rating;

  const FlashcardOutcome({required this.rating});
}

/// Outcome from an MCQ (multiple choice question) review.
class MCQOutcome {
  /// Whether the selected answer was correct.
  final bool isCorrect;

  /// Time taken to answer in milliseconds.
  final int responseTimeMs;

  /// Number of options presented in the question.
  final int optionsCount;

  const MCQOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
    required this.optionsCount,
  });
}

/// Outcome from a typing/spelling review.
class TypingOutcome {
  /// Pre-classified accuracy of the typed answer.
  final TypingAccuracy accuracy;

  /// Optional response time in milliseconds. Used for exact -> easy promotion.
  final int? responseTimeMs;

  const TypingOutcome({required this.accuracy, this.responseTimeMs});
}

/// Outcome from a true/false review.
class TrueFalseOutcome {
  /// Whether the answer was correct.
  final bool isCorrect;

  /// Time taken to answer in milliseconds.
  final int responseTimeMs;

  const TrueFalseOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
  });
}
```

- [ ] **Step 7: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/core/srs_rating.dart lib/src/exceptions/srs_exceptions.dart lib/src/models/outcomes.dart test/models/srs_card_state_test.dart
git commit -m "feat: add core enums (SRSRating, CardPhase), exceptions, and outcome models"
```

---

## Task 3: SRSCardState Model

**Files:**
- Create: `lib/src/models/srs_card_state.dart`
- Modify: `test/models/srs_card_state_test.dart`

- [ ] **Step 1: Write tests for SRSCardState**

Append to `test/models/srs_card_state_test.dart`:

```dart
import 'package:dart_srs/src/models/srs_card_state.dart';

// Add these groups inside the existing main():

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
      // Original unchanged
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
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/models/srs_card_state_test.dart
```

Expected: FAIL — `srs_card_state.dart` doesn't exist.

- [ ] **Step 3: Implement SRSCardState**

Create `lib/src/models/srs_card_state.dart`:

```dart
import '../core/srs_rating.dart';

/// Universal card state tracked by any spaced repetition algorithm.
///
/// This is the core data structure that flows between the algorithm,
/// storage, and session layers.
class SRSCardState {
  /// Unique card identifier.
  final String cardId;

  /// Memory strength in days. Higher = longer intervals.
  final double stability;

  /// Card difficulty (1.0 easiest - 10.0 hardest).
  final double difficulty;

  /// Current learning phase.
  final CardPhase cardPhase;

  /// When the next review is due.
  final DateTime dueDate;

  /// Timestamp of last review, null if never reviewed.
  final DateTime? lastReview;

  /// Days since last review.
  final int elapsedDays;

  /// Interval in days scheduled for the current/last review.
  final int scheduledDays;

  /// Count of successful reviews (Good + Easy).
  final int reps;

  /// Times forgotten (Again count).
  final int lapses;

  /// Total review count.
  final int totalReviews;

  /// Position in learning/relearning steps sequence.
  final int learningStepIndex;

  /// Algorithm-specific extra data for future algorithms.
  final Map<String, dynamic>? metadata;

  SRSCardState({
    required this.cardId,
    this.stability = 0.0,
    this.difficulty = 0.0,
    this.cardPhase = CardPhase.newCard,
    DateTime? dueDate,
    this.lastReview,
    this.elapsedDays = 0,
    this.scheduledDays = 0,
    this.reps = 0,
    this.lapses = 0,
    this.totalReviews = 0,
    this.learningStepIndex = 0,
    this.metadata,
  }) : dueDate = dueDate ?? DateTime.now();

  /// Whether this card is currently due for review.
  bool get isDue => DateTime.now().isAfter(dueDate);

  /// Whether this card has never been reviewed.
  bool get isNew => cardPhase == CardPhase.newCard;

  /// Whether this card is in the learning phase.
  bool get isLearning => cardPhase == CardPhase.learning;

  /// Whether this card is in the review phase.
  bool get isReview => cardPhase == CardPhase.review;

  /// Whether this card is in the relearning phase.
  bool get isRelearning => cardPhase == CardPhase.relearning;

  /// Creates a copy with the given fields replaced.
  SRSCardState copyWith({
    String? cardId,
    double? stability,
    double? difficulty,
    CardPhase? cardPhase,
    DateTime? dueDate,
    DateTime? lastReview,
    int? elapsedDays,
    int? scheduledDays,
    int? reps,
    int? lapses,
    int? totalReviews,
    int? learningStepIndex,
    Map<String, dynamic>? metadata,
  }) {
    return SRSCardState(
      cardId: cardId ?? this.cardId,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      cardPhase: cardPhase ?? this.cardPhase,
      dueDate: dueDate ?? this.dueDate,
      lastReview: lastReview ?? this.lastReview,
      elapsedDays: elapsedDays ?? this.elapsedDays,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      totalReviews: totalReviews ?? this.totalReviews,
      learningStepIndex: learningStepIndex ?? this.learningStepIndex,
      metadata: metadata ?? this.metadata,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/models/srs_card_state_test.dart
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/models/srs_card_state.dart test/models/srs_card_state_test.dart
git commit -m "feat: add SRSCardState model with copyWith and convenience getters"
```

---

## Task 4: SchedulingPreview, ReviewLog, SessionStats, SessionResult Models

**Files:**
- Create: `lib/src/models/scheduling_preview.dart`
- Create: `lib/src/models/review_log.dart`
- Create: `lib/src/models/session_stats.dart`
- Create: `lib/src/models/session_result.dart`

- [ ] **Step 1: Implement SchedulingPreview**

Create `lib/src/models/scheduling_preview.dart`:

```dart
/// Preview of what interval each rating would produce for a card.
class SchedulingPreview {
  /// Human-readable interval for Again rating (e.g., "10m").
  final String againInterval;

  /// Human-readable interval for Hard rating (e.g., "1d").
  final String hardInterval;

  /// Human-readable interval for Good rating (e.g., "3d").
  final String goodInterval;

  /// Human-readable interval for Easy rating (e.g., "7d").
  final String easyInterval;

  /// Raw interval in days for Again rating.
  final double againDays;

  /// Raw interval in days for Hard rating.
  final double hardDays;

  /// Raw interval in days for Good rating.
  final double goodDays;

  /// Raw interval in days for Easy rating.
  final double easyDays;

  const SchedulingPreview({
    required this.againInterval,
    required this.hardInterval,
    required this.goodInterval,
    required this.easyInterval,
    required this.againDays,
    required this.hardDays,
    required this.goodDays,
    required this.easyDays,
  });
}
```

- [ ] **Step 2: Implement ReviewLog**

Create `lib/src/models/review_log.dart`:

```dart
import '../core/srs_rating.dart';

/// Immutable audit record of a single review.
class ReviewLog {
  final String cardId;
  final SRSRating rating;
  final DateTime reviewedAt;
  final double previousStability;
  final double previousDifficulty;
  final CardPhase previousPhase;
  final double newStability;
  final double newDifficulty;
  final CardPhase newPhase;
  final int newScheduledDays;
  final int? responseTimeMs;

  const ReviewLog({
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    required this.previousStability,
    required this.previousDifficulty,
    required this.previousPhase,
    required this.newStability,
    required this.newDifficulty,
    required this.newPhase,
    required this.newScheduledDays,
    this.responseTimeMs,
  });
}
```

- [ ] **Step 3: Implement SessionStats**

Create `lib/src/models/session_stats.dart`:

```dart
/// Aggregated statistics for a study session.
class SessionStats {
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final int totalCards;
  final int newCards;
  final int reviewCards;
  final int totalTimeSeconds;
  final DateTime? startedAt;
  final DateTime? endedAt;

  const SessionStats({
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
    this.totalCards = 0,
    this.newCards = 0,
    this.reviewCards = 0,
    this.totalTimeSeconds = 0,
    this.startedAt,
    this.endedAt,
  });

  /// Total number of ratings given (including requeued cards).
  int get totalRatings => againCount + hardCount + goodCount + easyCount;

  SessionStats copyWith({
    int? againCount,
    int? hardCount,
    int? goodCount,
    int? easyCount,
    int? totalCards,
    int? newCards,
    int? reviewCards,
    int? totalTimeSeconds,
    DateTime? startedAt,
    DateTime? endedAt,
  }) {
    return SessionStats(
      againCount: againCount ?? this.againCount,
      hardCount: hardCount ?? this.hardCount,
      goodCount: goodCount ?? this.goodCount,
      easyCount: easyCount ?? this.easyCount,
      totalCards: totalCards ?? this.totalCards,
      newCards: newCards ?? this.newCards,
      reviewCards: reviewCards ?? this.reviewCards,
      totalTimeSeconds: totalTimeSeconds ?? this.totalTimeSeconds,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }
}
```

- [ ] **Step 4: Implement SessionResult**

Create `lib/src/models/session_result.dart`:

```dart
import 'session_stats.dart';

/// Result returned when a study session completes.
class SessionResult {
  /// Final session statistics.
  final SessionStats stats;

  /// Total session duration.
  final Duration duration;

  /// Number of unique cards reviewed (excluding requeues).
  final int cardsReviewed;

  const SessionResult({
    required this.stats,
    required this.duration,
    required this.cardsReviewed,
  });
}
```

- [ ] **Step 5: Run all tests to verify nothing is broken**

```bash
cd D:/projects/flutter/dart_srs && flutter test
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/models/scheduling_preview.dart lib/src/models/review_log.dart lib/src/models/session_stats.dart lib/src/models/session_result.dart
git commit -m "feat: add SchedulingPreview, ReviewLog, SessionStats, SessionResult models"
```

---

## Task 5: Interval Formatter

**Files:**
- Create: `lib/src/utils/interval_formatter.dart`
- Create: `test/utils/interval_formatter_test.dart`

- [ ] **Step 1: Write tests for IntervalFormatter**

Create `test/utils/interval_formatter_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/utils/interval_formatter.dart';

void main() {
  group('IntervalFormatter.format', () {
    test('formats seconds for intervals < 1 minute', () {
      expect(IntervalFormatter.format(0.0005), '1s');
      expect(IntervalFormatter.format(0.0007), '1m'); // 60.48s rounds to 1m
    });

    test('formats minutes for intervals < 1 hour', () {
      expect(IntervalFormatter.format(1.0 / 1440), '1m'); // 1 minute
      expect(IntervalFormatter.format(10.0 / 1440), '10m'); // 10 minutes
      expect(IntervalFormatter.format(30.0 / 1440), '30m'); // 30 minutes
    });

    test('formats hours for intervals < 1 day', () {
      expect(IntervalFormatter.format(1.0 / 24), '1h'); // 1 hour
      expect(IntervalFormatter.format(3.0 / 24), '3h'); // 3 hours
      expect(IntervalFormatter.format(0.5), '12h'); // 12 hours
    });

    test('formats days for intervals < 30 days', () {
      expect(IntervalFormatter.format(1.0), '1d');
      expect(IntervalFormatter.format(5.0), '5d');
      expect(IntervalFormatter.format(29.0), '29d');
    });

    test('formats months for intervals < 365 days', () {
      expect(IntervalFormatter.format(30.0), '1mo');
      expect(IntervalFormatter.format(60.0), '2mo');
      expect(IntervalFormatter.format(180.0), '6mo');
    });

    test('formats years for intervals >= 365 days', () {
      expect(IntervalFormatter.format(365.0), '1y');
      expect(IntervalFormatter.format(547.5), '1.5y');
      expect(IntervalFormatter.format(730.0), '2y');
    });

    test('handles zero', () {
      expect(IntervalFormatter.format(0.0), '0s');
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/utils/interval_formatter_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement IntervalFormatter**

Create `lib/src/utils/interval_formatter.dart`:

```dart
/// Formats interval durations (in days) to human-readable strings.
class IntervalFormatter {
  IntervalFormatter._();

  /// Formats an interval in days to a human-readable string.
  ///
  /// Examples: "0s", "1m", "10m", "3h", "5d", "2mo", "1.5y"
  static String format(double days) {
    if (days <= 0) return '0s';

    final totalSeconds = days * 86400;
    final totalMinutes = days * 1440;
    final totalHours = days * 24;

    // < 1 minute: show seconds
    if (totalMinutes < 1) {
      return '${totalSeconds.round()}s';
    }

    // < 1 hour: show minutes
    if (totalHours < 1) {
      return '${totalMinutes.round()}m';
    }

    // < 1 day: show hours
    if (days < 1) {
      return '${totalHours.round()}h';
    }

    // < 30 days: show days
    if (days < 30) {
      return '${days.round()}d';
    }

    // < 365 days: show months
    if (days < 365) {
      final months = days / 30;
      return '${months.round()}mo';
    }

    // >= 365 days: show years
    final years = days / 365;
    if ((years * 10).round() % 10 == 0) {
      return '${years.round()}y';
    }
    return '${(years * 10).round() / 10}y';
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/utils/interval_formatter_test.dart
```

Expected: PASS. Adjust formatting edge cases if any test fails.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/utils/interval_formatter.dart test/utils/interval_formatter_test.dart
git commit -m "feat: add IntervalFormatter for human-readable interval strings"
```

---

## Task 6: Abstract Interfaces (SRSAlgorithm, StudyTypeAdapter, CardStateStore, ReviewLogger)

**Files:**
- Create: `lib/src/core/srs_algorithm.dart`
- Create: `lib/src/study_types/study_type_adapter.dart`
- Create: `lib/src/storage/card_state_store.dart`
- Create: `lib/src/storage/review_logger.dart`

- [ ] **Step 1: Implement SRSAlgorithm interface**

Create `lib/src/core/srs_algorithm.dart`:

```dart
import 'srs_rating.dart';
import '../models/srs_card_state.dart';
import '../models/scheduling_preview.dart';

/// Abstract interface for spaced repetition algorithms.
///
/// Implement this interface to add new algorithms (SM-2, Leitner, etc.).
/// The engine delegates all scheduling calculations to this interface.
abstract class SRSAlgorithm {
  /// Calculates the next review state for a card given the current state and rating.
  ///
  /// Returns a new [SRSCardState] with updated stability, difficulty,
  /// due date, and phase. Does not mutate [currentState].
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  });

  /// Returns the default initial state for a brand-new card.
  SRSCardState getInitialCardState(String cardId);

  /// Returns a preview of what interval each rating would produce.
  SchedulingPreview getSchedulingPreview(SRSCardState cardState);
}
```

- [ ] **Step 2: Implement StudyTypeAdapter interface**

Create `lib/src/study_types/study_type_adapter.dart`:

```dart
import '../core/srs_rating.dart';

/// Abstract interface for mapping study-type-specific outcomes to [SRSRating].
///
/// Each study type (flashcard, MCQ, typing, etc.) implements this interface
/// to translate its domain-specific outcomes into the universal 4-point rating
/// that the algorithm understands.
///
/// Type parameter [T] is the study-type-specific outcome class.
abstract class StudyTypeAdapter<T> {
  /// Maps a study-type-specific outcome to a universal [SRSRating].
  SRSRating mapOutcome(T outcome);
}
```

- [ ] **Step 3: Implement CardStateStore interface**

Create `lib/src/storage/card_state_store.dart`:

```dart
import '../models/srs_card_state.dart';

/// Abstract storage interface for card states.
///
/// The consuming app implements this interface for their chosen storage
/// backend (Hive, SQLite, Drift, REST API, etc.). All methods are async
/// to accommodate both local and remote storage.
abstract class CardStateStore {
  /// Fetches a single card state by ID. Returns null if not found.
  Future<SRSCardState?> getCardState(String cardId);

  /// Saves or updates a single card state.
  Future<void> saveCardState(SRSCardState state);

  /// Batch saves multiple card states.
  Future<void> saveCardStates(List<SRSCardState> states);

  /// Returns all cards due for review as of [now].
  Future<List<SRSCardState>> getDueCards(DateTime now);

  /// Returns new (never reviewed) cards, up to [limit].
  Future<List<SRSCardState>> getNewCards(int limit);

  /// Fetches multiple cards by their IDs.
  Future<List<SRSCardState>> getCardsByIds(List<String> cardIds);

  /// Deletes a card state by ID.
  Future<void> deleteCardState(String cardId);
}
```

- [ ] **Step 4: Implement ReviewLogger interface**

Create `lib/src/storage/review_logger.dart`:

```dart
import '../models/review_log.dart';

/// Optional plugin interface for capturing review audit logs.
///
/// Implement this interface and pass it to [SRSEngine] to automatically
/// log every review. If not provided, no logging occurs.
abstract class ReviewLogger {
  /// Persists a single review log entry.
  Future<void> logReview(ReviewLog log);
}
```

- [ ] **Step 5: Run all tests**

```bash
cd D:/projects/flutter/dart_srs && flutter test
```

Expected: PASS (no new tests, just ensuring imports don't break anything).

- [ ] **Step 6: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/core/srs_algorithm.dart lib/src/study_types/study_type_adapter.dart lib/src/storage/card_state_store.dart lib/src/storage/review_logger.dart
git commit -m "feat: add abstract interfaces for SRSAlgorithm, StudyTypeAdapter, CardStateStore, ReviewLogger"
```

---

## Task 7: InMemoryCardStateStore (Testing Helper)

**Files:**
- Create: `lib/testing/in_memory_store.dart`

- [ ] **Step 1: Implement InMemoryCardStateStore**

Create `lib/testing/in_memory_store.dart`:

```dart
import '../src/models/srs_card_state.dart';
import '../src/storage/card_state_store.dart';

/// In-memory implementation of [CardStateStore] for testing.
///
/// Backed by a simple [Map]. Not intended for production use.
///
/// Import via: `import 'package:dart_srs/testing.dart';`
class InMemoryCardStateStore implements CardStateStore {
  final Map<String, SRSCardState> _store = {};

  /// Returns all card states currently in the store (for test assertions).
  Map<String, SRSCardState> get store => Map.unmodifiable(_store);

  /// Clears all data from the store.
  void clear() => _store.clear();

  /// Seeds the store with a list of card states.
  void seed(List<SRSCardState> states) {
    for (final state in states) {
      _store[state.cardId] = state;
    }
  }

  @override
  Future<SRSCardState?> getCardState(String cardId) async {
    return _store[cardId];
  }

  @override
  Future<void> saveCardState(SRSCardState state) async {
    _store[state.cardId] = state;
  }

  @override
  Future<void> saveCardStates(List<SRSCardState> states) async {
    for (final state in states) {
      _store[state.cardId] = state;
    }
  }

  @override
  Future<List<SRSCardState>> getDueCards(DateTime now) async {
    return _store.values
        .where((s) => s.cardPhase != CardPhase.newCard && s.dueDate.isBefore(now))
        .toList();
  }

  @override
  Future<List<SRSCardState>> getNewCards(int limit) async {
    return _store.values
        .where((s) => s.cardPhase == CardPhase.newCard)
        .take(limit)
        .toList();
  }

  @override
  Future<List<SRSCardState>> getCardsByIds(List<String> cardIds) async {
    return cardIds
        .map((id) => _store[id])
        .where((s) => s != null)
        .cast<SRSCardState>()
        .toList();
  }

  @override
  Future<void> deleteCardState(String cardId) async {
    _store.remove(cardId);
  }
}
```

- [ ] **Step 2: Run all tests**

```bash
cd D:/projects/flutter/dart_srs && flutter test
```

Expected: PASS.

- [ ] **Step 3: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/testing/in_memory_store.dart
git commit -m "feat: add InMemoryCardStateStore testing helper"
```

---

## Task 8: FSRS-6 Constants & Configuration

**Files:**
- Create: `lib/src/algorithms/fsrs6/fsrs6_constants.dart`
- Create: `lib/src/algorithms/fsrs6/fsrs6_config.dart`
- Create: `test/algorithms/fsrs6_config_test.dart`

- [ ] **Step 1: Write tests for FSRS6Config validation**

Create `test/algorithms/fsrs6_config_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_constants.dart';
import 'package:dart_srs/src/exceptions/srs_exceptions.dart';

void main() {
  group('FSRS6Config', () {
    test('creates with defaults successfully', () {
      final config = FSRS6Config();
      expect(config.desiredRetention, 0.9);
      expect(config.maximumInterval, 36500);
      expect(config.weights.length, 21);
      expect(config.learningSteps, [60, 600]);
      expect(config.relearningSteps, [600]);
      expect(config.graduatingInterval, 1);
      expect(config.easyInterval, 4);
      expect(config.enableFuzzing, true);
    });

    test('default weights match FSRS6Constants', () {
      final config = FSRS6Config();
      expect(config.weights, FSRS6Constants.defaultWeights);
    });

    test('accepts custom weights of length 21', () {
      final customWeights = List<double>.generate(21, (i) => i * 0.1);
      final config = FSRS6Config(weights: customWeights);
      expect(config.weights, customWeights);
    });

    test('throws on weights with wrong length', () {
      expect(
        () => FSRS6Config(weights: [1.0, 2.0]),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on desiredRetention <= 0', () {
      expect(
        () => FSRS6Config(desiredRetention: 0.0),
        throwsA(isA<InvalidConfigurationException>()),
      );
      expect(
        () => FSRS6Config(desiredRetention: -0.1),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on desiredRetention >= 1', () {
      expect(
        () => FSRS6Config(desiredRetention: 1.0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on maximumInterval <= 0', () {
      expect(
        () => FSRS6Config(maximumInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on empty learningSteps', () {
      expect(
        () => FSRS6Config(learningSteps: []),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on empty relearningSteps', () {
      expect(
        () => FSRS6Config(relearningSteps: []),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on negative learning step value', () {
      expect(
        () => FSRS6Config(learningSteps: [60, -10]),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on graduatingInterval <= 0', () {
      expect(
        () => FSRS6Config(graduatingInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on easyInterval <= 0', () {
      expect(
        () => FSRS6Config(easyInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/algorithms/fsrs6_config_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement FSRS6Constants**

Create `lib/src/algorithms/fsrs6/fsrs6_constants.dart`:

```dart
/// Default constants for the FSRS-6 algorithm.
///
/// All values sourced from the reference implementation:
/// https://github.com/open-spaced-repetition/fsrs4anki
class FSRS6Constants {
  FSRS6Constants._();

  /// Default 21 trainable weights (w0-w20) from the FSRS-6 reference.
  static const List<double> defaultWeights = [
    0.212,   // w0:  S0(Again) — initial stability for Again
    1.2931,  // w1:  S0(Hard) — initial stability for Hard
    2.3065,  // w2:  S0(Good) — initial stability for Good
    8.2956,  // w3:  S0(Easy) — initial stability for Easy
    6.4133,  // w4:  D0(1) — initial difficulty base
    0.8334,  // w5:  difficulty decay factor
    3.0194,  // w6:  difficulty delta
    0.001,   // w7:  mean reversion toward average difficulty
    1.8722,  // w8:  recall stability exponent
    0.1666,  // w9:  recall stability power
    0.796,   // w10: retrievability impact on recall stability
    1.4835,  // w11: forget stability base
    0.0614,  // w12: forget stability difficulty exponent
    0.2629,  // w13: forget stability power
    1.6483,  // w14: forget stability retrievability factor
    0.6014,  // w15: hard penalty (< 1.0 reduces stability growth)
    1.8729,  // w16: easy bonus (> 1.0 increases stability growth)
    0.5425,  // w17: same-day stability factor
    0.0912,  // w18: same-day offset
    0.0658,  // w19: same-day decay
    0.1542,  // w20: forgetting curve decay (trainable)
  ];

  /// Default desired retention rate.
  static const double defaultDesiredRetention = 0.9;

  /// Default maximum interval in days (100 years).
  static const int defaultMaximumInterval = 36500;

  /// Default learning steps in seconds [1m, 10m].
  static const List<int> defaultLearningSteps = [60, 600];

  /// Default relearning steps in seconds [10m].
  static const List<int> defaultRelearningSteps = [600];

  /// Default graduating interval in days.
  static const int defaultGraduatingInterval = 1;

  /// Default easy interval in days.
  static const int defaultEasyInterval = 4;

  /// Whether fuzzing is enabled by default.
  static const bool defaultEnableFuzzing = true;
}
```

- [ ] **Step 4: Implement FSRS6Config**

Create `lib/src/algorithms/fsrs6/fsrs6_config.dart`:

```dart
import '../../exceptions/srs_exceptions.dart';
import 'fsrs6_constants.dart';

/// Configuration for the FSRS-6 algorithm.
///
/// All parameters have sensible defaults from the FSRS-6 reference implementation.
/// Configuration is validated at construction time.
class FSRS6Config {
  /// 21 trainable parameters (w0-w20).
  final List<double> weights;

  /// Target retention rate (0.0-1.0, exclusive).
  final double desiredRetention;

  /// Maximum interval in days.
  final int maximumInterval;

  /// Learning steps in seconds (e.g., [60, 600] for 1m, 10m).
  final List<int> learningSteps;

  /// Relearning steps in seconds (e.g., [600] for 10m).
  final List<int> relearningSteps;

  /// Days when graduating from learning to review.
  final int graduatingInterval;

  /// Days for easy rating on new card.
  final int easyInterval;

  /// Whether to randomize intervals to prevent review bunching.
  final bool enableFuzzing;

  FSRS6Config({
    List<double>? weights,
    this.desiredRetention = FSRS6Constants.defaultDesiredRetention,
    this.maximumInterval = FSRS6Constants.defaultMaximumInterval,
    this.learningSteps = FSRS6Constants.defaultLearningSteps,
    this.relearningSteps = FSRS6Constants.defaultRelearningSteps,
    this.graduatingInterval = FSRS6Constants.defaultGraduatingInterval,
    this.easyInterval = FSRS6Constants.defaultEasyInterval,
    this.enableFuzzing = FSRS6Constants.defaultEnableFuzzing,
  }) : weights = weights ?? FSRS6Constants.defaultWeights {
    _validate();
  }

  void _validate() {
    if (weights.length != 21) {
      throw InvalidConfigurationException(
        'weights must have exactly 21 elements, got ${weights.length}.',
      );
    }
    if (desiredRetention <= 0.0 || desiredRetention >= 1.0) {
      throw InvalidConfigurationException(
        'desiredRetention must be in range (0.0, 1.0), got $desiredRetention.',
      );
    }
    if (maximumInterval <= 0) {
      throw InvalidConfigurationException(
        'maximumInterval must be > 0, got $maximumInterval.',
      );
    }
    if (learningSteps.isEmpty) {
      throw const InvalidConfigurationException(
        'learningSteps must not be empty.',
      );
    }
    if (learningSteps.any((s) => s <= 0)) {
      throw const InvalidConfigurationException(
        'All learningSteps values must be > 0.',
      );
    }
    if (relearningSteps.isEmpty) {
      throw const InvalidConfigurationException(
        'relearningSteps must not be empty.',
      );
    }
    if (relearningSteps.any((s) => s <= 0)) {
      throw const InvalidConfigurationException(
        'All relearningSteps values must be > 0.',
      );
    }
    if (graduatingInterval <= 0) {
      throw InvalidConfigurationException(
        'graduatingInterval must be > 0, got $graduatingInterval.',
      );
    }
    if (easyInterval <= 0) {
      throw InvalidConfigurationException(
        'easyInterval must be > 0, got $easyInterval.',
      );
    }
  }
}
```

- [ ] **Step 5: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/algorithms/fsrs6_config_test.dart
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/algorithms/fsrs6/fsrs6_constants.dart lib/src/algorithms/fsrs6/fsrs6_config.dart test/algorithms/fsrs6_config_test.dart
git commit -m "feat: add FSRS-6 constants and validated config"
```

---

## Task 9: FSRS-6 Algorithm — Core Math & New Card Transitions

**Files:**
- Create: `lib/src/algorithms/fsrs6/fsrs6_algorithm.dart`
- Create: `test/algorithms/fsrs6_algorithm_new_card_test.dart`

- [ ] **Step 1: Write tests for new card transitions**

Create `test/algorithms/fsrs6_algorithm_new_card_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  group('FSRS6Algorithm — New Card', () {
    late SRSCardState newCard;

    setUp(() {
      newCard = algorithm.getInitialCardState('card_1');
    });

    test('getInitialCardState returns a new card with correct defaults', () {
      expect(newCard.cardId, 'card_1');
      expect(newCard.cardPhase, CardPhase.newCard);
      expect(newCard.stability, 0.0);
      expect(newCard.difficulty, 0.0);
      expect(newCard.reps, 0);
      expect(newCard.lapses, 0);
      expect(newCard.totalReviews, 0);
      expect(newCard.learningStepIndex, 0);
    });

    test('Again on new card → learning, step 0, short interval', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.again,
      );

      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
      expect(result.totalReviews, 1);
      expect(result.lapses, 0); // First review is not a lapse
      expect(result.stability, greaterThan(0));
      expect(result.difficulty, greaterThan(0));
      // Due date should be ~60 seconds from now
      final secondsUntilDue = result.dueDate.difference(DateTime.now()).inSeconds;
      expect(secondsUntilDue, closeTo(60, 5));
    });

    test('Hard on new card → learning, step 0', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.hard,
      );

      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
      expect(result.totalReviews, 1);
      expect(result.stability, greaterThan(0));
      expect(result.difficulty, greaterThan(0));
    });

    test('Good on new card → learning, step 1', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.good,
      );

      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 1);
      expect(result.totalReviews, 1);
      expect(result.stability, greaterThan(0));
    });

    test('Easy on new card → review, with easy interval', () {
      final result = algorithm.calculateNextReview(
        currentState: newCard,
        rating: SRSRating.easy,
      );

      expect(result.cardPhase, CardPhase.review);
      expect(result.totalReviews, 1);
      expect(result.reps, 1);
      expect(result.stability, greaterThan(0));
      // Due date should be ~4 days from now (easyInterval)
      final daysUntilDue =
          result.dueDate.difference(DateTime.now()).inHours / 24.0;
      expect(daysUntilDue, closeTo(4.0, 0.1));
    });

    test('difficulty is set based on rating for first review', () {
      final again = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.again);
      final hard = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.hard);
      final good = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.good);
      final easy = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.easy);

      // Again should produce highest difficulty, easy lowest
      expect(again.difficulty, greaterThan(easy.difficulty));
      // All difficulties should be in valid range
      expect(again.difficulty, inInclusiveRange(1.0, 10.0));
      expect(easy.difficulty, inInclusiveRange(1.0, 10.0));
    });

    test('stability is initialized based on rating', () {
      final again = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.again);
      final good = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.good);
      final easy = algorithm.calculateNextReview(
          currentState: newCard, rating: SRSRating.easy);

      // Higher rating = higher initial stability
      expect(easy.stability, greaterThan(good.stability));
      expect(good.stability, greaterThan(again.stability));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/algorithms/fsrs6_algorithm_new_card_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement FSRS6Algorithm with core math and new card handling**

Create `lib/src/algorithms/fsrs6/fsrs6_algorithm.dart`:

```dart
import 'dart:math';

import '../../core/srs_algorithm.dart';
import '../../core/srs_rating.dart';
import '../../models/srs_card_state.dart';
import '../../models/scheduling_preview.dart';
import '../../utils/interval_formatter.dart';
import 'fsrs6_config.dart';

/// FSRS-6 (Free Spaced Repetition Scheduler) algorithm implementation.
///
/// Reference: https://github.com/open-spaced-repetition/fsrs4anki/wiki/The-Algorithm
class FSRS6Algorithm implements SRSAlgorithm {
  final FSRS6Config config;
  final Random _random;

  FSRS6Algorithm({FSRS6Config? config, Random? random})
      : config = config ?? FSRS6Config(),
        _random = random ?? Random();

  // Shorthand for weights
  List<double> get _w => config.weights;

  /// The decay constant derived from w20.
  double get _decay => -_w[20];

  /// The factor used in the forgetting curve.
  double get _factor => pow(0.9, 1.0 / _decay) - 1;

  @override
  SRSCardState getInitialCardState(String cardId) {
    return SRSCardState(cardId: cardId);
  }

  @override
  SRSCardState calculateNextReview({
    required SRSCardState currentState,
    required SRSRating rating,
  }) {
    final now = DateTime.now();

    switch (currentState.cardPhase) {
      case CardPhase.newCard:
        return _handleNewCard(currentState, rating, now);
      case CardPhase.learning:
        return _handleLearning(currentState, rating, now);
      case CardPhase.review:
        return _handleReview(currentState, rating, now);
      case CardPhase.relearning:
        return _handleRelearning(currentState, rating, now);
    }
  }

  @override
  SchedulingPreview getSchedulingPreview(SRSCardState cardState) {
    final againState = calculateNextReview(
        currentState: cardState, rating: SRSRating.again);
    final hardState = calculateNextReview(
        currentState: cardState, rating: SRSRating.hard);
    final goodState = calculateNextReview(
        currentState: cardState, rating: SRSRating.good);
    final easyState = calculateNextReview(
        currentState: cardState, rating: SRSRating.easy);

    final now = DateTime.now();
    final againDays = againState.dueDate.difference(now).inSeconds / 86400.0;
    final hardDays = hardState.dueDate.difference(now).inSeconds / 86400.0;
    final goodDays = goodState.dueDate.difference(now).inSeconds / 86400.0;
    final easyDays = easyState.dueDate.difference(now).inSeconds / 86400.0;

    return SchedulingPreview(
      againInterval: IntervalFormatter.format(againDays),
      hardInterval: IntervalFormatter.format(hardDays),
      goodInterval: IntervalFormatter.format(goodDays),
      easyInterval: IntervalFormatter.format(easyDays),
      againDays: againDays,
      hardDays: hardDays,
      goodDays: goodDays,
      easyDays: easyDays,
    );
  }

  // ---------------------------------------------------------------------------
  // Initial stability & difficulty (for first review of new card)
  // ---------------------------------------------------------------------------

  /// Initial stability based on rating. Uses w0-w3.
  double _initStability(SRSRating rating) {
    return max(_w[rating.value - 1], 0.01);
  }

  /// Initial difficulty based on rating. Uses w4, w5.
  double _initDifficulty(SRSRating rating) {
    final d = _w[4] - exp(_w[5] * (rating.value - 1)) + 1;
    return _clampDifficulty(d);
  }

  // ---------------------------------------------------------------------------
  // Difficulty update
  // ---------------------------------------------------------------------------

  /// Updates difficulty after a review. Mean-reverts toward D0(4).
  double _nextDifficulty(double d, SRSRating rating) {
    final d0Easy = _w[4] - exp(_w[5] * (4 - 1)) + 1; // D0 for Easy rating
    final delta = d - _w[6] * (rating.value - 3);
    final newD = _w[7] * d0Easy + (1 - _w[7]) * delta;
    return _clampDifficulty(newD);
  }

  // ---------------------------------------------------------------------------
  // Retrievability (forgetting curve)
  // ---------------------------------------------------------------------------

  /// Current retrievability given elapsed days and stability.
  double _retrievability(int elapsedDays, double stability) {
    if (stability <= 0 || elapsedDays <= 0) return 1.0;
    return pow(1 + _factor * elapsedDays / stability, _decay).toDouble();
  }

  // ---------------------------------------------------------------------------
  // Stability updates
  // ---------------------------------------------------------------------------

  /// Stability after successful recall (Hard/Good/Easy).
  double _stabilityAfterRecall(
      double s, double d, double r, SRSRating rating) {
    final modifier = rating == SRSRating.hard
        ? _w[15]
        : rating == SRSRating.easy
            ? _w[16]
            : 1.0;
    final newS =
        s * (exp(_w[8]) * (11 - d) * pow(s, -_w[9]) * (exp(_w[10] * (1 - r)) - 1) * modifier + 1);
    return max(newS, 0.01);
  }

  /// Stability after forgetting (Again).
  double _stabilityAfterForgetting(double s, double d, double r) {
    final longTerm = _w[11] *
        pow(d, -_w[12]) *
        (pow(s + 1, _w[13]) - 1) *
        exp(_w[14] * (1 - r));
    final shortTerm = s / exp(_w[17] * _w[18]);
    return max(min(longTerm, shortTerm), 0.01);
  }

  /// Stability for same-day reviews (elapsed < 1 day).
  double _sameDayStability(double s, SRSRating rating) {
    final g = rating.value;
    final multiplier = exp(_w[17] * (g - 3 + _w[18])) * pow(s, -_w[19]);
    // For Good/Easy, ensure at least 1.0x multiplier
    final effectiveMultiplier =
        (rating == SRSRating.good || rating == SRSRating.easy)
            ? max(multiplier, 1.0)
            : multiplier;
    return max(s * effectiveMultiplier, 0.01);
  }

  // ---------------------------------------------------------------------------
  // Interval calculation
  // ---------------------------------------------------------------------------

  /// Calculates the next interval in days from stability and desired retention.
  double _nextInterval(double stability) {
    final interval =
        (stability / _factor) * (pow(config.desiredRetention, 1.0 / _decay) - 1);
    return min(max(interval, 0), config.maximumInterval.toDouble());
  }

  /// Applies fuzzing to an interval (if enabled).
  double _fuzz(double days) {
    if (!config.enableFuzzing || days < 2.5) return days;

    var delta = 1.0;
    if (days >= 2.5) delta += 0.15 * (min(days, 7) - 2.5);
    if (days >= 7) delta += 0.1 * (min(days, 20) - 7);
    if (days >= 20) delta += 0.05 * (days - 20);

    final minIvl = max(days - delta, 1.0);
    final maxIvl = days + delta;
    return minIvl + _random.nextDouble() * (maxIvl - minIvl);
  }

  // ---------------------------------------------------------------------------
  // State transition handlers
  // ---------------------------------------------------------------------------

  SRSCardState _handleNewCard(
      SRSCardState state, SRSRating rating, DateTime now) {
    final stability = _initStability(rating);
    final difficulty = _initDifficulty(rating);

    if (rating == SRSRating.easy) {
      // Easy → graduate immediately to review
      final intervalDays = config.easyInterval.toDouble();
      return state.copyWith(
        cardPhase: CardPhase.review,
        stability: stability,
        difficulty: difficulty,
        dueDate: now.add(Duration(days: config.easyInterval)),
        lastReview: now,
        elapsedDays: 0,
        scheduledDays: intervalDays.round(),
        reps: 1,
        totalReviews: 1,
        learningStepIndex: 0,
      );
    }

    // Again/Hard → step 0, Good → step 1 (if available)
    int stepIndex;
    int intervalSeconds;
    switch (rating) {
      case SRSRating.again:
        stepIndex = 0;
        intervalSeconds = config.learningSteps[0];
      case SRSRating.hard:
        stepIndex = 0;
        if (config.learningSteps.length >= 2) {
          intervalSeconds =
              ((config.learningSteps[0] + config.learningSteps[1]) / 2).round();
        } else {
          intervalSeconds = config.learningSteps[0];
        }
      case SRSRating.good:
        if (config.learningSteps.length > 1) {
          stepIndex = 1;
          intervalSeconds = config.learningSteps[1];
        } else {
          // Only one step — graduate
          return state.copyWith(
            cardPhase: CardPhase.review,
            stability: stability,
            difficulty: difficulty,
            dueDate: now.add(Duration(days: config.graduatingInterval)),
            lastReview: now,
            elapsedDays: 0,
            scheduledDays: config.graduatingInterval,
            reps: 1,
            totalReviews: 1,
            learningStepIndex: 0,
          );
        }
      case SRSRating.easy:
        // Handled above
        stepIndex = 0;
        intervalSeconds = 0;
    }

    return state.copyWith(
      cardPhase: CardPhase.learning,
      stability: stability,
      difficulty: difficulty,
      dueDate: now.add(Duration(seconds: intervalSeconds)),
      lastReview: now,
      elapsedDays: 0,
      scheduledDays: 0,
      totalReviews: 1,
      learningStepIndex: stepIndex,
    );
  }

  SRSCardState _handleLearning(
      SRSCardState state, SRSRating rating, DateTime now) {
    final elapsedDays = state.lastReview != null
        ? now.difference(state.lastReview!).inSeconds / 86400.0
        : 0.0;
    final isSameDay = elapsedDays < 1;

    double newStability;
    double newDifficulty = _nextDifficulty(state.difficulty, rating);

    if (isSameDay) {
      newStability = _sameDayStability(state.stability, rating);
    } else {
      final r = _retrievability(elapsedDays.ceil(), state.stability);
      if (rating == SRSRating.again) {
        newStability = _stabilityAfterForgetting(state.stability, state.difficulty, r);
      } else {
        newStability = _stabilityAfterRecall(state.stability, state.difficulty, r, rating);
      }
    }

    if (rating == SRSRating.easy) {
      // Easy → graduate immediately
      final intervalDays = _fuzz(_nextInterval(newStability));
      final clampedDays = max(intervalDays, config.easyInterval.toDouble());
      return state.copyWith(
        cardPhase: CardPhase.review,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: (clampedDays * 86400).round())),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        scheduledDays: clampedDays.round(),
        reps: state.reps + 1,
        totalReviews: state.totalReviews + 1,
        learningStepIndex: 0,
      );
    }

    if (rating == SRSRating.again) {
      // Reset to first learning step
      return state.copyWith(
        cardPhase: CardPhase.learning,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: config.learningSteps[0])),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        totalReviews: state.totalReviews + 1,
        learningStepIndex: 0,
      );
    }

    if (rating == SRSRating.hard) {
      // Stay at current step, use average of adjacent steps or current
      int intervalSeconds;
      final idx = state.learningStepIndex;
      if (idx + 1 < config.learningSteps.length) {
        intervalSeconds =
            ((config.learningSteps[idx] + config.learningSteps[idx + 1]) / 2)
                .round();
      } else {
        intervalSeconds = (config.learningSteps[idx] * 1.5).round();
      }
      return state.copyWith(
        cardPhase: CardPhase.learning,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: intervalSeconds)),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        totalReviews: state.totalReviews + 1,
        learningStepIndex: idx,
      );
    }

    // Good → next step or graduate
    final nextStep = state.learningStepIndex + 1;
    if (nextStep < config.learningSteps.length) {
      return state.copyWith(
        cardPhase: CardPhase.learning,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: config.learningSteps[nextStep])),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        totalReviews: state.totalReviews + 1,
        learningStepIndex: nextStep,
      );
    }

    // Graduate
    final intervalDays = _fuzz(
      max(_nextInterval(newStability), config.graduatingInterval.toDouble()),
    );
    return state.copyWith(
      cardPhase: CardPhase.review,
      stability: newStability,
      difficulty: newDifficulty,
      dueDate: now.add(Duration(seconds: (intervalDays * 86400).round())),
      lastReview: now,
      elapsedDays: elapsedDays.round(),
      scheduledDays: intervalDays.round(),
      reps: state.reps + 1,
      totalReviews: state.totalReviews + 1,
      learningStepIndex: 0,
    );
  }

  SRSCardState _handleReview(
      SRSCardState state, SRSRating rating, DateTime now) {
    final elapsedDays = state.lastReview != null
        ? max(now.difference(state.lastReview!).inSeconds / 86400.0, 0)
        : 0.0;
    final isSameDay = elapsedDays < 1;

    double newStability;
    double newDifficulty = _nextDifficulty(state.difficulty, rating);

    if (isSameDay) {
      newStability = _sameDayStability(state.stability, rating);
    } else {
      final r = _retrievability(elapsedDays.ceil(), state.stability);
      if (rating == SRSRating.again) {
        newStability =
            _stabilityAfterForgetting(state.stability, state.difficulty, r);
      } else {
        newStability =
            _stabilityAfterRecall(state.stability, state.difficulty, r, rating);
      }
    }

    if (rating == SRSRating.again) {
      // Lapse → relearning (or stay in review if no relearning steps)
      if (config.relearningSteps.isNotEmpty) {
        return state.copyWith(
          cardPhase: CardPhase.relearning,
          stability: newStability,
          difficulty: newDifficulty,
          dueDate: now.add(Duration(seconds: config.relearningSteps[0])),
          lastReview: now,
          elapsedDays: elapsedDays.round(),
          scheduledDays: 0,
          lapses: state.lapses + 1,
          totalReviews: state.totalReviews + 1,
          learningStepIndex: 0,
        );
      }
      // No relearning steps: stay in review with FSRS interval
      final intervalDays = _fuzz(_nextInterval(newStability));
      return state.copyWith(
        cardPhase: CardPhase.review,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: (intervalDays * 86400).round())),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        scheduledDays: intervalDays.round(),
        lapses: state.lapses + 1,
        totalReviews: state.totalReviews + 1,
        learningStepIndex: 0,
      );
    }

    // Hard/Good/Easy → stay in review
    final intervalDays = _fuzz(_nextInterval(newStability));
    return state.copyWith(
      cardPhase: CardPhase.review,
      stability: newStability,
      difficulty: newDifficulty,
      dueDate: now.add(Duration(seconds: (intervalDays * 86400).round())),
      lastReview: now,
      elapsedDays: elapsedDays.round(),
      scheduledDays: intervalDays.round(),
      reps: state.reps + 1,
      totalReviews: state.totalReviews + 1,
      learningStepIndex: 0,
    );
  }

  SRSCardState _handleRelearning(
      SRSCardState state, SRSRating rating, DateTime now) {
    final elapsedDays = state.lastReview != null
        ? max(now.difference(state.lastReview!).inSeconds / 86400.0, 0)
        : 0.0;
    final isSameDay = elapsedDays < 1;

    double newStability;
    double newDifficulty = _nextDifficulty(state.difficulty, rating);

    if (isSameDay) {
      newStability = _sameDayStability(state.stability, rating);
    } else {
      final r = _retrievability(elapsedDays.ceil(), state.stability);
      if (rating == SRSRating.again) {
        newStability =
            _stabilityAfterForgetting(state.stability, state.difficulty, r);
      } else {
        newStability =
            _stabilityAfterRecall(state.stability, state.difficulty, r, rating);
      }
    }

    if (rating == SRSRating.again) {
      return state.copyWith(
        cardPhase: CardPhase.relearning,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: config.relearningSteps[0])),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        totalReviews: state.totalReviews + 1,
        learningStepIndex: 0,
      );
    }

    if (rating == SRSRating.hard) {
      final idx = state.learningStepIndex;
      final intervalSeconds = config.relearningSteps[
          idx < config.relearningSteps.length ? idx : config.relearningSteps.length - 1];
      return state.copyWith(
        cardPhase: CardPhase.relearning,
        stability: newStability,
        difficulty: newDifficulty,
        dueDate: now.add(Duration(seconds: intervalSeconds)),
        lastReview: now,
        elapsedDays: elapsedDays.round(),
        totalReviews: state.totalReviews + 1,
        learningStepIndex: idx,
      );
    }

    // Good/Easy → graduate back to review
    final intervalDays = _fuzz(
      max(_nextInterval(newStability), config.graduatingInterval.toDouble()),
    );
    return state.copyWith(
      cardPhase: CardPhase.review,
      stability: newStability,
      difficulty: newDifficulty,
      dueDate: now.add(Duration(seconds: (intervalDays * 86400).round())),
      lastReview: now,
      elapsedDays: elapsedDays.round(),
      scheduledDays: intervalDays.round(),
      reps: state.reps + 1,
      totalReviews: state.totalReviews + 1,
      learningStepIndex: 0,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  double _clampDifficulty(double d) => d.clamp(1.0, 10.0);
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/algorithms/fsrs6_algorithm_new_card_test.dart
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/algorithms/fsrs6/fsrs6_algorithm.dart test/algorithms/fsrs6_algorithm_new_card_test.dart
git commit -m "feat: implement FSRS-6 algorithm with core math and new card transitions"
```

---

## Task 10: FSRS-6 Algorithm — Learning, Review, Relearning Tests

**Files:**
- Create: `test/algorithms/fsrs6_algorithm_learning_test.dart`
- Create: `test/algorithms/fsrs6_algorithm_review_test.dart`
- Create: `test/algorithms/fsrs6_algorithm_relearning_test.dart`
- Create: `test/algorithms/fsrs6_algorithm_preview_test.dart`

- [ ] **Step 1: Write learning state tests**

Create `test/algorithms/fsrs6_algorithm_learning_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  SRSCardState _makeLearningCard() {
    final newCard = algorithm.getInitialCardState('card_1');
    return algorithm.calculateNextReview(
        currentState: newCard, rating: SRSRating.good);
  }

  group('FSRS6Algorithm — Learning', () {
    test('Again on learning → reset to step 0', () {
      final learning = _makeLearningCard();
      expect(learning.cardPhase, CardPhase.learning);

      final result = algorithm.calculateNextReview(
          currentState: learning, rating: SRSRating.again);

      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, 0);
    });

    test('Hard on learning → stays at current step', () {
      final learning = _makeLearningCard();
      final result = algorithm.calculateNextReview(
          currentState: learning, rating: SRSRating.hard);

      expect(result.cardPhase, CardPhase.learning);
      expect(result.learningStepIndex, learning.learningStepIndex);
    });

    test('Good on learning at final step → graduates to review', () {
      final learning = _makeLearningCard();
      // learningStepIndex should be 1 (final step for [60, 600])
      expect(learning.learningStepIndex, 1);

      final result = algorithm.calculateNextReview(
          currentState: learning, rating: SRSRating.good);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, greaterThan(learning.reps));
    });

    test('Easy on learning → graduates to review', () {
      final learning = _makeLearningCard();
      final result = algorithm.calculateNextReview(
          currentState: learning, rating: SRSRating.easy);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, greaterThan(learning.reps));
    });

    test('totalReviews increments on each review', () {
      final learning = _makeLearningCard();
      final result = algorithm.calculateNextReview(
          currentState: learning, rating: SRSRating.good);
      expect(result.totalReviews, learning.totalReviews + 1);
    });
  });
}
```

- [ ] **Step 2: Write review state tests**

Create `test/algorithms/fsrs6_algorithm_review_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  /// Creates a card in review phase by graduating through learning.
  SRSCardState _makeReviewCard() {
    var card = algorithm.getInitialCardState('card_1');
    card = algorithm.calculateNextReview(
        currentState: card, rating: SRSRating.easy);
    // Simulate time passing so it's not a same-day review
    return card.copyWith(
      lastReview: DateTime.now().subtract(const Duration(days: 5)),
      elapsedDays: 5,
    );
  }

  group('FSRS6Algorithm — Review', () {
    test('Again on review → relearning, lapses increment', () {
      final review = _makeReviewCard();
      final result = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.again);

      expect(result.cardPhase, CardPhase.relearning);
      expect(result.lapses, review.lapses + 1);
    });

    test('Hard on review → stays in review', () {
      final review = _makeReviewCard();
      final result = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.hard);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Good on review → stays in review with longer interval', () {
      final review = _makeReviewCard();
      final result = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.good);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Easy on review → stays in review with longest interval', () {
      final review = _makeReviewCard();
      final result = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.easy);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, review.reps + 1);
    });

    test('Easy interval > Good interval > Hard interval', () {
      final review = _makeReviewCard();
      final hard = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.hard);
      final good = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.good);
      final easy = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.easy);

      expect(easy.scheduledDays, greaterThanOrEqualTo(good.scheduledDays));
      expect(good.scheduledDays, greaterThanOrEqualTo(hard.scheduledDays));
    });

    test('difficulty decreases with easy, increases with again', () {
      final review = _makeReviewCard();
      final again = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.again);
      final easy = algorithm.calculateNextReview(
          currentState: review, rating: SRSRating.easy);

      expect(again.difficulty, greaterThan(easy.difficulty));
    });
  });
}
```

- [ ] **Step 3: Write relearning state tests**

Create `test/algorithms/fsrs6_algorithm_relearning_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  SRSCardState _makeRelearningCard() {
    var card = algorithm.getInitialCardState('card_1');
    card = algorithm.calculateNextReview(
        currentState: card, rating: SRSRating.easy);
    card = card.copyWith(
      lastReview: DateTime.now().subtract(const Duration(days: 5)),
      elapsedDays: 5,
    );
    // Lapse: again on review → relearning
    card = algorithm.calculateNextReview(
        currentState: card, rating: SRSRating.again);
    return card;
  }

  group('FSRS6Algorithm — Relearning', () {
    test('card enters relearning after lapse', () {
      final card = _makeRelearningCard();
      expect(card.cardPhase, CardPhase.relearning);
    });

    test('Again on relearning → stays in relearning', () {
      final card = _makeRelearningCard();
      final result = algorithm.calculateNextReview(
          currentState: card, rating: SRSRating.again);

      expect(result.cardPhase, CardPhase.relearning);
      expect(result.learningStepIndex, 0);
    });

    test('Hard on relearning → stays in relearning', () {
      final card = _makeRelearningCard();
      final result = algorithm.calculateNextReview(
          currentState: card, rating: SRSRating.hard);

      expect(result.cardPhase, CardPhase.relearning);
    });

    test('Good on relearning → graduates back to review', () {
      final card = _makeRelearningCard();
      final result = algorithm.calculateNextReview(
          currentState: card, rating: SRSRating.good);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, card.reps + 1);
    });

    test('Easy on relearning → graduates back to review', () {
      final card = _makeRelearningCard();
      final result = algorithm.calculateNextReview(
          currentState: card, rating: SRSRating.easy);

      expect(result.cardPhase, CardPhase.review);
      expect(result.reps, card.reps + 1);
    });
  });
}
```

- [ ] **Step 4: Write scheduling preview tests**

Create `test/algorithms/fsrs6_algorithm_preview_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  late FSRS6Algorithm algorithm;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
  });

  group('FSRS6Algorithm — Scheduling Preview', () {
    test('preview for new card returns four intervals', () {
      final card = algorithm.getInitialCardState('card_1');
      final preview = algorithm.getSchedulingPreview(card);

      expect(preview.againInterval, isNotEmpty);
      expect(preview.hardInterval, isNotEmpty);
      expect(preview.goodInterval, isNotEmpty);
      expect(preview.easyInterval, isNotEmpty);
    });

    test('preview days are monotonically increasing', () {
      final card = algorithm.getInitialCardState('card_1');
      final preview = algorithm.getSchedulingPreview(card);

      expect(preview.easyDays, greaterThanOrEqualTo(preview.goodDays));
      expect(preview.goodDays, greaterThanOrEqualTo(preview.hardDays));
      expect(preview.hardDays, greaterThanOrEqualTo(preview.againDays));
    });

    test('preview for review card has all positive days', () {
      var card = algorithm.getInitialCardState('card_1');
      card = algorithm.calculateNextReview(
          currentState: card, rating: SRSRating.easy);
      card = card.copyWith(
        lastReview: DateTime.now().subtract(const Duration(days: 5)),
        elapsedDays: 5,
      );

      final preview = algorithm.getSchedulingPreview(card);

      expect(preview.againDays, greaterThan(0));
      expect(preview.hardDays, greaterThan(0));
      expect(preview.goodDays, greaterThan(0));
      expect(preview.easyDays, greaterThan(0));
    });
  });
}
```

- [ ] **Step 5: Run all algorithm tests**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/algorithms/
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add test/algorithms/
git commit -m "test: add comprehensive tests for learning, review, relearning states and preview"
```

---

## Task 11: Study Type Adapters

**Files:**
- Create: `lib/src/study_types/flashcard_adapter.dart`
- Create: `lib/src/study_types/mcq_adapter.dart`
- Create: `lib/src/study_types/typing_adapter.dart`
- Create: `lib/src/study_types/true_false_adapter.dart`
- Create: `test/study_types/flashcard_adapter_test.dart`
- Create: `test/study_types/mcq_adapter_test.dart`
- Create: `test/study_types/typing_adapter_test.dart`
- Create: `test/study_types/true_false_adapter_test.dart`

- [ ] **Step 1: Write all adapter tests**

Create `test/study_types/flashcard_adapter_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/study_types/flashcard_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  final adapter = FlashcardAdapter();

  group('FlashcardAdapter', () {
    test('passes through again', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.again)),
        SRSRating.again,
      );
    });

    test('passes through hard', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.hard)),
        SRSRating.hard,
      );
    });

    test('passes through good', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.good)),
        SRSRating.good,
      );
    });

    test('passes through easy', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.easy)),
        SRSRating.easy,
      );
    });
  });
}
```

Create `test/study_types/mcq_adapter_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/study_types/mcq_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('MCQAdapter', () {
    final adapter = MCQAdapter();

    test('incorrect answer → again', () {
      final outcome = MCQOutcome(
          isCorrect: false, responseTimeMs: 5000, optionsCount: 4);
      expect(adapter.mapOutcome(outcome), SRSRating.again);
    });

    test('correct + slow response → hard', () {
      // Default average is 10000ms, > 2x = > 20000ms
      final outcome = MCQOutcome(
          isCorrect: true, responseTimeMs: 25000, optionsCount: 4);
      expect(adapter.mapOutcome(outcome), SRSRating.hard);
    });

    test('correct + normal response → good', () {
      final outcome = MCQOutcome(
          isCorrect: true, responseTimeMs: 8000, optionsCount: 4);
      expect(adapter.mapOutcome(outcome), SRSRating.good);
    });

    test('correct + fast response → easy', () {
      // < 0.5x average = < 5000ms
      final outcome = MCQOutcome(
          isCorrect: true, responseTimeMs: 3000, optionsCount: 4);
      expect(adapter.mapOutcome(outcome), SRSRating.easy);
    });

    test('custom averageResponseTimeMs changes thresholds', () {
      final customAdapter = MCQAdapter(averageResponseTimeMs: 5000);
      // > 2x 5000 = > 10000
      final slow = MCQOutcome(
          isCorrect: true, responseTimeMs: 12000, optionsCount: 4);
      expect(customAdapter.mapOutcome(slow), SRSRating.hard);

      // < 0.5x 5000 = < 2500
      final fast = MCQOutcome(
          isCorrect: true, responseTimeMs: 2000, optionsCount: 4);
      expect(customAdapter.mapOutcome(fast), SRSRating.easy);
    });

    test('more options makes timing more generous', () {
      final adapter2 = MCQAdapter(averageResponseTimeMs: 10000, optionsWeight: 0.1);
      // With 4 options: effective average = 10000 * (1 + 0.1 * 4) = 14000
      // fast threshold = 14000 * 0.5 = 7000
      final outcome = MCQOutcome(
          isCorrect: true, responseTimeMs: 6000, optionsCount: 4);
      expect(adapter2.mapOutcome(outcome), SRSRating.easy);
    });
  });
}
```

Create `test/study_types/typing_adapter_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/study_types/typing_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('TypingAdapter', () {
    final adapter = TypingAdapter();

    test('wrong → again', () {
      final outcome = TypingOutcome(accuracy: TypingAccuracy.wrong);
      expect(adapter.mapOutcome(outcome), SRSRating.again);
    });

    test('close → hard', () {
      final outcome = TypingOutcome(accuracy: TypingAccuracy.close);
      expect(adapter.mapOutcome(outcome), SRSRating.hard);
    });

    test('exact without response time → good', () {
      final outcome = TypingOutcome(accuracy: TypingAccuracy.exact);
      expect(adapter.mapOutcome(outcome), SRSRating.good);
    });

    test('exact + slow response → good', () {
      final outcome = TypingOutcome(
          accuracy: TypingAccuracy.exact, responseTimeMs: 5000);
      expect(adapter.mapOutcome(outcome), SRSRating.good);
    });

    test('exact + fast response → easy', () {
      // Default threshold is 3000ms
      final outcome = TypingOutcome(
          accuracy: TypingAccuracy.exact, responseTimeMs: 2000);
      expect(adapter.mapOutcome(outcome), SRSRating.easy);
    });

    test('custom fastThresholdMs changes easy cutoff', () {
      final customAdapter = TypingAdapter(fastThresholdMs: 5000);
      final outcome = TypingOutcome(
          accuracy: TypingAccuracy.exact, responseTimeMs: 4000);
      expect(customAdapter.mapOutcome(outcome), SRSRating.easy);
    });
  });
}
```

Create `test/study_types/true_false_adapter_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/study_types/true_false_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('TrueFalseAdapter', () {
    final adapter = TrueFalseAdapter();

    test('incorrect → again', () {
      final outcome = TrueFalseOutcome(isCorrect: false, responseTimeMs: 3000);
      expect(adapter.mapOutcome(outcome), SRSRating.again);
    });

    test('correct + slow → hard', () {
      // Default average is 5000ms, > 2x = > 10000ms
      final outcome = TrueFalseOutcome(isCorrect: true, responseTimeMs: 12000);
      expect(adapter.mapOutcome(outcome), SRSRating.hard);
    });

    test('correct + normal → good', () {
      final outcome = TrueFalseOutcome(isCorrect: true, responseTimeMs: 4000);
      expect(adapter.mapOutcome(outcome), SRSRating.good);
    });

    test('correct + fast → easy', () {
      // < 0.5x 5000 = < 2500
      final outcome = TrueFalseOutcome(isCorrect: true, responseTimeMs: 2000);
      expect(adapter.mapOutcome(outcome), SRSRating.easy);
    });

    test('custom averageResponseTimeMs changes thresholds', () {
      final customAdapter = TrueFalseAdapter(averageResponseTimeMs: 3000);
      // < 0.5x 3000 = < 1500
      final fast = TrueFalseOutcome(isCorrect: true, responseTimeMs: 1000);
      expect(customAdapter.mapOutcome(fast), SRSRating.easy);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/study_types/
```

Expected: FAIL — adapter files don't exist.

- [ ] **Step 3: Implement FlashcardAdapter**

Create `lib/src/study_types/flashcard_adapter.dart`:

```dart
import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// Adapter for flashcard reviews — direct rating passthrough.
class FlashcardAdapter implements StudyTypeAdapter<FlashcardOutcome> {
  const FlashcardAdapter();

  @override
  SRSRating mapOutcome(FlashcardOutcome outcome) => outcome.rating;
}
```

- [ ] **Step 4: Implement MCQAdapter**

Create `lib/src/study_types/mcq_adapter.dart`:

```dart
import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// Adapter for MCQ (multiple choice) reviews.
///
/// Maps correctness and response time to [SRSRating].
class MCQAdapter implements StudyTypeAdapter<MCQOutcome> {
  /// Baseline average response time in milliseconds.
  final int averageResponseTimeMs;

  /// How much the number of options influences timing thresholds.
  final double optionsWeight;

  const MCQAdapter({
    this.averageResponseTimeMs = 10000,
    this.optionsWeight = 0.1,
  });

  @override
  SRSRating mapOutcome(MCQOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;

    final effectiveAverage =
        averageResponseTimeMs * (1 + optionsWeight * outcome.optionsCount);
    final time = outcome.responseTimeMs;

    if (time > effectiveAverage * 2) return SRSRating.hard;
    if (time < effectiveAverage * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}
```

- [ ] **Step 5: Implement TypingAdapter**

Create `lib/src/study_types/typing_adapter.dart`:

```dart
import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// Adapter for typing/spelling reviews.
///
/// Maps accuracy and optional response time to [SRSRating].
class TypingAdapter implements StudyTypeAdapter<TypingOutcome> {
  /// Response time threshold in ms below which exact answers become easy.
  final int fastThresholdMs;

  const TypingAdapter({this.fastThresholdMs = 3000});

  @override
  SRSRating mapOutcome(TypingOutcome outcome) {
    switch (outcome.accuracy) {
      case TypingAccuracy.wrong:
        return SRSRating.again;
      case TypingAccuracy.close:
        return SRSRating.hard;
      case TypingAccuracy.exact:
        if (outcome.responseTimeMs != null &&
            outcome.responseTimeMs! < fastThresholdMs) {
          return SRSRating.easy;
        }
        return SRSRating.good;
    }
  }
}
```

- [ ] **Step 6: Implement TrueFalseAdapter**

Create `lib/src/study_types/true_false_adapter.dart`:

```dart
import '../core/srs_rating.dart';
import '../models/outcomes.dart';
import 'study_type_adapter.dart';

/// Adapter for true/false reviews.
///
/// Maps correctness and response time to [SRSRating].
class TrueFalseAdapter implements StudyTypeAdapter<TrueFalseOutcome> {
  /// Baseline average response time in milliseconds.
  final int averageResponseTimeMs;

  const TrueFalseAdapter({this.averageResponseTimeMs = 5000});

  @override
  SRSRating mapOutcome(TrueFalseOutcome outcome) {
    if (!outcome.isCorrect) return SRSRating.again;

    final time = outcome.responseTimeMs;
    if (time > averageResponseTimeMs * 2) return SRSRating.hard;
    if (time < averageResponseTimeMs * 0.5) return SRSRating.easy;
    return SRSRating.good;
  }
}
```

- [ ] **Step 7: Run all adapter tests**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/study_types/
```

Expected: PASS.

- [ ] **Step 8: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/study_types/ test/study_types/
git commit -m "feat: add FlashcardAdapter, MCQAdapter, TypingAdapter, TrueFalseAdapter"
```

---

## Task 12: Requeuing Strategy

**Files:**
- Create: `lib/src/session/requeuing_strategy.dart`
- Create: `test/session/requeuing_strategy_test.dart`

- [ ] **Step 1: Write requeuing strategy tests**

Create `test/session/requeuing_strategy_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/session/requeuing_strategy.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';

void main() {
  final strategy = DefaultRequeuingStrategy();

  group('DefaultRequeuingStrategy', () {
    test('again always requeues regardless of phase', () {
      for (final phase in CardPhase.values) {
        final card = SRSCardState(cardId: 'c', cardPhase: phase);
        expect(strategy.shouldRequeue(card, SRSRating.again), true,
            reason: 'again + $phase should requeue');
      }
    });

    test('hard requeues learning and relearning', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.learning),
          SRSRating.hard,
        ),
        true,
      );
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.relearning),
          SRSRating.hard,
        ),
        true,
      );
    });

    test('hard does not requeue review', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.review),
          SRSRating.hard,
        ),
        false,
      );
    });

    test('good requeues learning (not at final step)', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(
              cardId: 'c', cardPhase: CardPhase.learning, learningStepIndex: 0),
          SRSRating.good,
          totalLearningSteps: 2,
        ),
        true,
      );
    });

    test('good does not requeue learning at final step', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(
              cardId: 'c', cardPhase: CardPhase.learning, learningStepIndex: 1),
          SRSRating.good,
          totalLearningSteps: 2,
        ),
        false,
      );
    });

    test('good does not requeue review', () {
      expect(
        strategy.shouldRequeue(
          SRSCardState(cardId: 'c', cardPhase: CardPhase.review),
          SRSRating.good,
        ),
        false,
      );
    });

    test('easy never requeues', () {
      for (final phase in CardPhase.values) {
        final card = SRSCardState(cardId: 'c', cardPhase: phase);
        expect(strategy.shouldRequeue(card, SRSRating.easy), false,
            reason: 'easy + $phase should not requeue');
      }
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/session/requeuing_strategy_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement RequeuingStrategy**

Create `lib/src/session/requeuing_strategy.dart`:

```dart
import '../core/srs_rating.dart';
import '../models/srs_card_state.dart';

/// Abstract interface for determining whether a card should be re-added
/// to the study session queue after a review.
abstract class RequeuingStrategy {
  /// Returns true if the card should be added back to the end of the queue.
  ///
  /// [updatedState] is the card state AFTER the review.
  /// [rating] is the rating given.
  /// [totalLearningSteps] is the number of learning steps configured.
  bool shouldRequeue(
    SRSCardState updatedState,
    SRSRating rating, {
    int totalLearningSteps,
  });
}

/// Default requeuing strategy matching standard SRS behavior.
class DefaultRequeuingStrategy implements RequeuingStrategy {
  const DefaultRequeuingStrategy();

  @override
  bool shouldRequeue(
    SRSCardState updatedState,
    SRSRating rating, {
    int totalLearningSteps = 2,
  }) {
    switch (rating) {
      case SRSRating.again:
        return true;

      case SRSRating.hard:
        return updatedState.cardPhase == CardPhase.learning ||
            updatedState.cardPhase == CardPhase.relearning;

      case SRSRating.good:
        if (updatedState.cardPhase == CardPhase.learning) {
          return updatedState.learningStepIndex < totalLearningSteps - 1;
        }
        return false;

      case SRSRating.easy:
        return false;
    }
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/session/requeuing_strategy_test.dart
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/session/requeuing_strategy.dart test/session/requeuing_strategy_test.dart
git commit -m "feat: add RequeuingStrategy interface and DefaultRequeuingStrategy"
```

---

## Task 13: StudySession

**Files:**
- Create: `lib/src/session/study_session.dart`
- Create: `test/session/study_session_test.dart`

- [ ] **Step 1: Write study session tests**

Create `test/session/study_session_test.dart`:

```dart
import 'dart:collection';
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_srs/src/session/study_session.dart';
import 'package:dart_srs/src/session/requeuing_strategy.dart';
import 'package:dart_srs/src/core/srs_rating.dart';
import 'package:dart_srs/src/models/srs_card_state.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_algorithm.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/study_types/flashcard_adapter.dart';
import 'package:dart_srs/testing/in_memory_store.dart';
import 'package:dart_srs/src/exceptions/srs_exceptions.dart';

void main() {
  late FSRS6Algorithm algorithm;
  late FlashcardAdapter adapter;
  late InMemoryCardStateStore store;
  late List<SRSCardState> cards;

  setUp(() {
    algorithm = FSRS6Algorithm(config: FSRS6Config(enableFuzzing: false));
    adapter = const FlashcardAdapter();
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

      // Rate all easy — no requeues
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

      // Again → card goes back in queue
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
      // card_2 is still in queue, and card_0 was requeued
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
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/session/study_session_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement StudySession**

Create `lib/src/session/study_session.dart`:

```dart
import 'dart:collection';

import '../core/srs_algorithm.dart';
import '../core/srs_rating.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/review_log.dart';
import '../models/session_result.dart';
import '../models/session_stats.dart';
import '../models/srs_card_state.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import 'requeuing_strategy.dart';

/// Session lifecycle states.
enum SessionState { notStarted, active, paused, completed }

/// Manages the lifecycle of a study session.
class StudySession {
  final List<String> _cardIds;
  final SRSAlgorithm _algorithm;
  final CardStateStore _store;
  final RequeuingStrategy _requeueingStrategy;
  final ReviewLogger? _reviewLogger;

  final Queue<SRSCardState> _queue = Queue();
  final Set<String> _reviewedCardIds = {};

  SessionState _state = SessionState.notStarted;
  SessionStats _stats = const SessionStats();
  DateTime? _startedAt;
  DateTime? _cardShownAt;
  bool _isSubmitting = false;

  StudySession({
    required List<String> cardIds,
    required SRSAlgorithm algorithm,
    required CardStateStore store,
    required RequeuingStrategy requeueingStrategy,
    ReviewLogger? reviewLogger,
  })  : _cardIds = cardIds,
        _algorithm = algorithm,
        _store = store,
        _requeueingStrategy = requeueingStrategy,
        _reviewLogger = reviewLogger;

  /// Current session state.
  SessionState get state => _state;

  /// Current card at the front of the queue, or null if empty.
  SRSCardState? get currentCard => _queue.isNotEmpty ? _queue.first : null;

  /// Current session statistics.
  SessionStats get stats => _stats;

  /// Session result, available after completion.
  SessionResult? get result {
    if (_state != SessionState.completed) return null;
    return SessionResult(
      stats: _stats,
      duration: _stats.endedAt != null && _stats.startedAt != null
          ? _stats.endedAt!.difference(_stats.startedAt!)
          : Duration.zero,
      cardsReviewed: _reviewedCardIds.length,
    );
  }

  /// Number of cards remaining in the queue.
  int get remainingCards => _queue.length;

  /// Starts the session by loading cards from the store.
  Future<void> start() async {
    if (_state != SessionState.notStarted) {
      throw const SessionStateException(
          'Session can only be started from notStarted state.');
    }

    if (_cardIds.isEmpty) {
      _startedAt = DateTime.now();
      _stats = _stats.copyWith(startedAt: _startedAt, endedAt: _startedAt);
      _state = SessionState.completed;
      return;
    }

    final cards = await _store.getCardsByIds(_cardIds);
    int newCount = 0;
    int reviewCount = 0;
    for (final card in cards) {
      _queue.add(card);
      if (card.isNew) {
        newCount++;
      } else {
        reviewCount++;
      }
    }

    _startedAt = DateTime.now();
    _cardShownAt = _startedAt;
    _stats = _stats.copyWith(
      totalCards: cards.length,
      newCards: newCount,
      reviewCards: reviewCount,
      startedAt: _startedAt,
    );
    _state = SessionState.active;
  }

  /// Submits a review for the current card.
  Future<void> submitReview(SRSRating rating) async {
    if (_state == SessionState.completed) {
      throw const SessionStateException(
          'Cannot submit review on a completed session.');
    }
    if (_state != SessionState.active) {
      throw const SessionStateException(
          'Session must be active to submit reviews.');
    }
    if (_isSubmitting) return; // Prevent concurrent reviews
    _isSubmitting = true;

    try {
      final currentCard = _queue.removeFirst();
      final now = DateTime.now();

      // Track time
      final cardTimeSeconds = _cardShownAt != null
          ? now.difference(_cardShownAt!).inSeconds
          : 0;

      // Calculate new state
      final previousState = currentCard;
      final updatedState = _algorithm.calculateNextReview(
        currentState: currentCard,
        rating: rating,
      );

      // Save to store
      await _store.saveCardState(updatedState);

      // Optional logging
      if (_reviewLogger != null) {
        final log = ReviewLog(
          cardId: currentCard.cardId,
          rating: rating,
          reviewedAt: now,
          previousStability: previousState.stability,
          previousDifficulty: previousState.difficulty,
          previousPhase: previousState.cardPhase,
          newStability: updatedState.stability,
          newDifficulty: updatedState.difficulty,
          newPhase: updatedState.cardPhase,
          newScheduledDays: updatedState.scheduledDays,
          responseTimeMs: cardTimeSeconds * 1000,
        );
        // Non-blocking: don't let log failure stop the review
        try {
          await _reviewLogger!.logReview(log);
        } catch (_) {}
      }

      // Track stats
      _reviewedCardIds.add(currentCard.cardId);
      _stats = _stats.copyWith(
        againCount: _stats.againCount + (rating == SRSRating.again ? 1 : 0),
        hardCount: _stats.hardCount + (rating == SRSRating.hard ? 1 : 0),
        goodCount: _stats.goodCount + (rating == SRSRating.good ? 1 : 0),
        easyCount: _stats.easyCount + (rating == SRSRating.easy ? 1 : 0),
        totalTimeSeconds: _stats.totalTimeSeconds + cardTimeSeconds,
      );

      // Requeue if needed
      if (_requeueingStrategy.shouldRequeue(updatedState, rating)) {
        _queue.addLast(updatedState);
      }

      // Check completion
      if (_queue.isEmpty) {
        _state = SessionState.completed;
        _stats = _stats.copyWith(endedAt: DateTime.now());
      } else {
        _cardShownAt = DateTime.now();
      }
    } finally {
      _isSubmitting = false;
    }
  }

  /// Pauses the session.
  void pause() {
    if (_state != SessionState.active) {
      throw const SessionStateException(
          'Can only pause an active session.');
    }
    _state = SessionState.paused;
  }

  /// Resumes a paused session.
  void resume() {
    if (_state != SessionState.paused) {
      throw const SessionStateException(
          'Can only resume a paused session.');
    }
    _state = SessionState.active;
    _cardShownAt = DateTime.now();
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/session/study_session_test.dart
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/session/study_session.dart test/session/study_session_test.dart
git commit -m "feat: add StudySession with lifecycle management, requeuing, and stats"
```

---

## Task 14: SRSEngine (Orchestrator)

**Files:**
- Create: `lib/src/core/srs_engine.dart`
- Create: `test/engine/srs_engine_test.dart`

- [ ] **Step 1: Write engine tests**

Create `test/engine/srs_engine_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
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
      final card = algorithm.getInitialCardState('card_1');
      store.seed([card]);

      await engine.reviewCard(
          'card_1', FlashcardOutcome(rating: SRSRating.good));

      final updated = await store.getCardState('card_1');
      expect(updated, isNotNull);
      expect(updated!.cardPhase, isNot(CardPhase.newCard));
      expect(updated.totalReviews, 1);
    });

    test('reviewCard throws CardNotFoundException for missing card', () async {
      expect(
        () => engine.reviewCard(
            'nonexistent', FlashcardOutcome(rating: SRSRating.good)),
        throwsA(isA<CardNotFoundException>()),
      );
    });

    test('getDueCards returns due cards', () async {
      final dueCard = SRSCardState(
        cardId: 'due_1',
        cardPhase: CardPhase.review,
        dueDate: DateTime.now().subtract(const Duration(hours: 1)),
      );
      final futureCard = SRSCardState(
        cardId: 'future_1',
        cardPhase: CardPhase.review,
        dueDate: DateTime.now().add(const Duration(days: 5)),
      );
      store.seed([dueCard, futureCard]);

      final dueCards = await engine.getDueCards();
      expect(dueCards.length, 1);
      expect(dueCards.first.cardId, 'due_1');
    });

    test('getSchedulingPreview returns preview for card', () async {
      final card = algorithm.getInitialCardState('card_1');
      store.seed([card]);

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
          'card_1', FlashcardOutcome(rating: SRSRating.good));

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

      // Should not throw even without logger
      await engine.reviewCard(
          'card_1', FlashcardOutcome(rating: SRSRating.good));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/engine/srs_engine_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement SRSEngine**

Create `lib/src/core/srs_engine.dart`:

```dart
import 'srs_algorithm.dart';
import 'srs_rating.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/review_log.dart';
import '../models/scheduling_preview.dart';
import '../models/srs_card_state.dart';
import '../session/requeuing_strategy.dart';
import '../session/study_session.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import '../study_types/study_type_adapter.dart';

/// Main orchestrator that ties algorithm, adapter, storage, and logging together.
///
/// Type parameter [T] is the study-type-specific outcome class.
class SRSEngine<T> {
  final SRSAlgorithm algorithm;
  final StudyTypeAdapter<T> adapter;
  final CardStateStore store;
  final ReviewLogger? reviewLogger;

  SRSEngine({
    required this.algorithm,
    required this.adapter,
    required this.store,
    this.reviewLogger,
  });

  /// Reviews a card: fetch → adapt outcome → calculate → save → log.
  ///
  /// Returns the updated [SRSCardState].
  Future<SRSCardState> reviewCard(String cardId, T outcome) async {
    final currentState = await store.getCardState(cardId);
    if (currentState == null) {
      throw CardNotFoundException(cardId);
    }

    final rating = adapter.mapOutcome(outcome);
    final updatedState = algorithm.calculateNextReview(
      currentState: currentState,
      rating: rating,
    );

    await store.saveCardState(updatedState);

    if (reviewLogger != null) {
      final log = ReviewLog(
        cardId: cardId,
        rating: rating,
        reviewedAt: DateTime.now(),
        previousStability: currentState.stability,
        previousDifficulty: currentState.difficulty,
        previousPhase: currentState.cardPhase,
        newStability: updatedState.stability,
        newDifficulty: updatedState.difficulty,
        newPhase: updatedState.cardPhase,
        newScheduledDays: updatedState.scheduledDays,
      );
      try {
        await reviewLogger!.logReview(log);
      } catch (_) {
        // Non-blocking: log failure doesn't prevent review
      }
    }

    return updatedState;
  }

  /// Returns all cards currently due for review.
  Future<List<SRSCardState>> getDueCards() {
    return store.getDueCards(DateTime.now());
  }

  /// Returns a scheduling preview for a card.
  Future<SchedulingPreview> getSchedulingPreview(String cardId) async {
    final state = await store.getCardState(cardId);
    if (state == null) throw CardNotFoundException(cardId);
    return algorithm.getSchedulingPreview(state);
  }

  /// Creates a [StudySession] for the given card IDs.
  StudySession createSession(
    List<String> cardIds, {
    RequeuingStrategy? requeueingStrategy,
  }) {
    return StudySession(
      cardIds: cardIds,
      algorithm: algorithm,
      store: store,
      requeueingStrategy: requeueingStrategy ?? const DefaultRequeuingStrategy(),
      reviewLogger: reviewLogger,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
cd D:/projects/flutter/dart_srs && flutter test test/engine/srs_engine_test.dart
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/src/core/srs_engine.dart test/engine/srs_engine_test.dart
git commit -m "feat: add SRSEngine orchestrator with review, preview, and session creation"
```

---

## Task 15: Barrel Exports

**Files:**
- Create: `lib/dart_srs.dart`
- Create: `lib/testing.dart`

- [ ] **Step 1: Create the main barrel export**

Create `lib/dart_srs.dart`:

```dart
/// A pluggable spaced repetition engine for Flutter.
///
/// Ships with FSRS-6 algorithm and multiple study type adapters.
library dart_srs;

// Core
export 'src/core/srs_engine.dart';
export 'src/core/srs_algorithm.dart';
export 'src/core/srs_rating.dart';

// Algorithms
export 'src/algorithms/fsrs6/fsrs6_algorithm.dart';
export 'src/algorithms/fsrs6/fsrs6_config.dart';
export 'src/algorithms/fsrs6/fsrs6_constants.dart';

// Study Type Adapters
export 'src/study_types/study_type_adapter.dart';
export 'src/study_types/flashcard_adapter.dart';
export 'src/study_types/mcq_adapter.dart';
export 'src/study_types/typing_adapter.dart';
export 'src/study_types/true_false_adapter.dart';

// Models
export 'src/models/srs_card_state.dart';
export 'src/models/scheduling_preview.dart';
export 'src/models/review_log.dart';
export 'src/models/session_stats.dart';
export 'src/models/session_result.dart';
export 'src/models/outcomes.dart';

// Session
export 'src/session/study_session.dart';
export 'src/session/requeuing_strategy.dart';

// Storage
export 'src/storage/card_state_store.dart';
export 'src/storage/review_logger.dart';

// Utils
export 'src/utils/interval_formatter.dart';

// Exceptions
export 'src/exceptions/srs_exceptions.dart';
```

- [ ] **Step 2: Create the testing barrel export**

Create `lib/testing.dart`:

```dart
/// Testing utilities for dart_srs consumers.
///
/// Provides an in-memory [CardStateStore] implementation for unit tests.
library dart_srs_testing;

export 'testing/in_memory_store.dart';
```

- [ ] **Step 3: Run all tests to verify everything works with barrel exports**

```bash
cd D:/projects/flutter/dart_srs && flutter test
```

Expected: PASS.

- [ ] **Step 4: Run flutter analyze**

```bash
cd D:/projects/flutter/dart_srs && flutter analyze
```

Expected: No errors. Fix any lint issues.

- [ ] **Step 5: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add lib/dart_srs.dart lib/testing.dart
git commit -m "feat: add barrel exports for dart_srs and dart_srs/testing"
```

---

## Task 16: Example & Final Verification

**Files:**
- Create: `example/example.dart`

- [ ] **Step 1: Create usage example**

Create `example/example.dart`:

```dart
// ignore_for_file: unused_local_variable
import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';

Future<void> main() async {
  // 1. Set up the engine
  final algorithm = FSRS6Algorithm(); // Uses reference defaults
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
  print('Card 1 preview — Again: ${preview.againInterval}, '
      'Hard: ${preview.hardInterval}, '
      'Good: ${preview.goodInterval}, '
      'Easy: ${preview.easyInterval}');

  // 5. Run a study session
  final session = engine.createSession(
    ['card_1', 'card_2', 'card_3', 'card_4'],
  );
  await session.start();

  while (session.state == SessionState.active) {
    final card = session.currentCard!;
    print('Reviewing: ${card.cardId}');
    await session.submitReview(SRSRating.good);
  }

  print('Session complete! '
      'Cards reviewed: ${session.result!.cardsReviewed}, '
      'Duration: ${session.result!.duration}');

  // 6. MCQ example
  final mcqEngine = SRSEngine(
    algorithm: FSRS6Algorithm(),
    adapter: MCQAdapter(averageResponseTimeMs: 8000),
    store: store,
  );

  // Reset card_0 for MCQ demo
  await store.saveCardState(algorithm.getInitialCardState('card_0'));
  final mcqResult = await mcqEngine.reviewCard(
    'card_0',
    MCQOutcome(isCorrect: true, responseTimeMs: 3000, optionsCount: 4),
  );
  print('MCQ result — phase: ${mcqResult.cardPhase}, '
      'next due: ${mcqResult.dueDate}');
}
```

- [ ] **Step 2: Run all tests one final time**

```bash
cd D:/projects/flutter/dart_srs && flutter test
```

Expected: ALL PASS.

- [ ] **Step 3: Run flutter analyze one final time**

```bash
cd D:/projects/flutter/dart_srs && flutter analyze
```

Expected: No errors.

- [ ] **Step 4: Commit**

```bash
cd D:/projects/flutter/dart_srs
git add example/example.dart
git commit -m "docs: add usage example demonstrating flashcard and MCQ flows"
```

- [ ] **Step 5: Run the example to verify it works**

```bash
cd D:/projects/flutter/dart_srs && dart run example/example.dart
```

Expected: Prints review results, preview intervals, and session summary without errors.

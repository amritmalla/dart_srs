# dart_srs - Spaced Repetition Flutter Package Analysis

> Analysis and design specification for `dart_srs`, a Flutter package providing a pluggable spaced repetition engine with multiple algorithm and study type support.

## Table of Contents

- [1. Overview](#1-overview)
- [2. Design Goals](#2-design-goals)
- [3. Architecture](#3-architecture)
- [4. Core Interfaces](#4-core-interfaces)
- [5. Algorithm Layer: FSRS-6](#5-algorithm-layer-fsrs-6)
- [6. Study Type Adapters](#6-study-type-adapters)
- [7. Data Models](#7-data-models)
- [8. Session Management](#8-session-management)
- [9. Storage Interface](#9-storage-interface)
- [10. Review Logger Plugin](#10-review-logger-plugin)
- [11. Scheduling Preview](#11-scheduling-preview)
- [12. Error Handling & Edge Cases](#12-error-handling--edge-cases)
- [13. Package Structure](#13-package-structure)
- [14. Public API Surface](#14-public-api-surface)
- [15. Usage Examples](#15-usage-examples)
- [16. Future Extensibility](#16-future-extensibility)

---

## 1. Overview

### What is dart_srs?

`dart_srs` is a Flutter package that provides a complete spaced repetition system (SRS) engine. It ships with the FSRS-6 algorithm and supports multiple study types (flashcards, MCQs, typing, true/false) through a pluggable adapter pattern.

### Key Characteristics

- **Flutter package** — depends on Flutter SDK, usable in any Flutter app
- **Strategy pattern architecture** — algorithms and study types are independent, pluggable axes of extension
- **Session management included** — manages card queues, requeuing, and session statistics
- **Abstract storage** — the package defines a storage interface; the consuming app provides the implementation
- **Optional review logging** — opt-in audit trail via a plugin interface
- **Scheduling preview** — shows users what interval each rating would produce, with human-readable formatting

### Design Principle: Reference Implementation First

The FSRS-6 implementation follows the **original FSRS-6 algorithm specification** as defined in the [open-spaced-repetition project](https://github.com/open-spaced-repetition/fsrs4anki) and used by Anki. Where any app-specific implementation diverges from the reference spec, the package uses the reference. The [FSRS-6 algorithm wiki](https://github.com/open-spaced-repetition/fsrs4anki/wiki/The-Algorithm) and the [reference Go implementation](https://github.com/open-spaced-repetition/go-fsrs) are the authoritative sources.

---

## 2. Design Goals

### Primary Goals

1. **Correct FSRS-6 implementation** — faithful to the reference algorithm, not an app-specific fork
2. **Study-type awareness** — the package understands different study types and handles rating mapping internally
3. **Pluggable algorithms** — FSRS-6 ships first; new algorithms (SM-2, Leitner, etc.) can be added without modifying existing code
4. **Session management** — complete study session lifecycle with card queueing, requeuing, and stats
5. **Storage agnostic** — works with any persistence backend the consuming app chooses

### Non-Goals

- No built-in persistence (no Hive, SQLite, etc. bundled)
- No UI components — purely logic and data
- No network/sync capabilities — that's the app's responsibility
- No card content management — the package schedules cards, it doesn't store flashcard text/images

---

## 3. Architecture

### Strategy Pattern with Study Type Adapters

The architecture separates two independent dimensions of extension:

1. **Algorithm** — how scheduling is calculated (FSRS-6, future SM-2, Leitner, etc.)
2. **Study Type** — how user outcomes map to algorithm ratings (flashcard, MCQ, typing, etc.)

### Component Diagram

```
+--------------------------------------------------+
|                    SRSEngine                      |
|             (Main Orchestrator)                   |
+--------+----------+----------+-------------------+
         |          |          |
         v          v          v
+--------+--+  +----+-----+  +-+---------------+
| SRSAlgorithm|  |StudyType |  | CardStateStore  |
| (interface) |  |Adapter   |  | (interface)     |
+--------+----+  |(interface)|  +-----------------+
         |       +-----+----+       ^
         v             v            |
+--------+----+  +-----+--------+  | (app implements)
|FSRS6Algorithm|  |FlashcardAdapter|
|             |  |MCQAdapter      |
|(future:     |  |TypingAdapter   |
| SM2Algorithm|  |TrueFalseAdapter|
| Leitner...) |  |(future: custom)|
+-------------+  +---------------+

         +------------------+
         | ReviewLogger     |
         | (optional plugin)|
         +------------------+
              ^
              | (app implements, opt-in)
```

### Data Flow: Review Card

```
1. Consumer calls engine.reviewCard(cardId, outcome)
2. Engine fetches card state from CardStateStore
3. StudyTypeAdapter maps outcome → SRSRating
4. SRSAlgorithm calculates next card state from current state + rating
5. Engine saves updated card state to CardStateStore
6. ReviewLogger (if provided) logs the review
7. Updated card state returned to consumer
```

---

## 4. Core Interfaces

### SRSAlgorithm

The abstract contract every spaced repetition algorithm must implement:

- **`calculateNextReview(SRSCardState currentState, SRSRating rating)`** — given the current card state and a rating, return the updated card state with new stability, difficulty, due date, and phase
- **`getInitialCardState(String cardId)`** — return the default state for a brand-new card
- **`getSchedulingPreview(SRSCardState cardState)`** — return a preview of what interval each of the four ratings would produce

### StudyTypeAdapter

The abstract contract for mapping study-type-specific outcomes to universal ratings:

- **`mapOutcome(dynamic outcome)`** — takes a study-type-specific outcome object and returns an `SRSRating`
- Each adapter defines its own strongly-typed outcome class

### CardStateStore

The abstract storage interface the consuming app must implement:

- See [Section 9: Storage Interface](#9-storage-interface) for full method list

### ReviewLogger

Optional plugin interface for audit logging:

- See [Section 10: Review Logger Plugin](#10-review-logger-plugin) for details

### SRSEngine

The main orchestrator that ties all interfaces together:

- Constructed with `SRSAlgorithm` + `StudyTypeAdapter` + `CardStateStore` + optional `ReviewLogger`
- **`reviewCard(String cardId, dynamic outcome)`** — full review pipeline: fetch → adapt → calculate → save → log
- **`createSession(List<String> cardIds)`** — create a `StudySession` for a list of cards
- **`getSchedulingPreview(String cardId)`** — get formatted interval preview for a card
- **`getDueCards()`** — get all cards currently due for review

---

## 5. Algorithm Layer: FSRS-6

### Overview

FSRS-6 (Free Spaced Repetition Scheduler, version 6) is a modern spaced repetition algorithm with 21 trainable parameters. It models memory with two key metrics: **stability** (how strong the memory is) and **difficulty** (how hard the card is). The implementation follows the reference specification from the open-spaced-repetition project and Anki.

### Reference Sources

- Algorithm specification: https://github.com/open-spaced-repetition/fsrs4anki/wiki/The-Algorithm
- Reference Go implementation: https://github.com/open-spaced-repetition/go-fsrs
- Anki's FSRS integration for default values and behavior

### Configuration

The FSRS-6 algorithm accepts full configuration at construction with sensible defaults from the reference implementation:

| Parameter | Type | Default | Description |
|---|---|---|---|
| `weights` | `List<double>?` | 21 reference defaults | Trainable parameters w0-w20, null uses defaults |
| `desiredRetention` | `double` | 0.9 | Target retention rate (0.0-1.0) |
| `maximumInterval` | `int` | 3650 | Maximum interval in days (10 years) |
| `learningSteps` | `List<int>` | Per Anki defaults | Learning steps in seconds |
| `relearningSteps` | `List<int>` | Per Anki defaults | Relearning steps in seconds |
| `graduatingInterval` | `int` | Per Anki defaults | Days when graduating from learning to review |
| `easyInterval` | `int` | Per Anki defaults | Days for easy rating on new card |
| `enableFuzzing` | `bool` | Per Anki defaults | Randomize intervals to prevent review bunching |

All defaults are sourced from the Anki/FSRS reference implementation, not from any specific app.

### 21 Trainable Parameters (w0-w20)

| Parameter | Name | Purpose |
|---|---|---|
| w0 | S0(Again) | Initial stability for "Again" rating |
| w1 | S0(Hard) | Initial stability for "Hard" rating |
| w2 | S0(Good) | Initial stability for "Good" rating |
| w3 | S0(Easy) | Initial stability for "Easy" rating |
| w4 | D0(1) | Initial difficulty base |
| w5 | Decay factor | Difficulty decay in initial phase |
| w6 | Difficulty delta | Difficulty change multiplier |
| w7 | Mean reversion | Pull toward average difficulty |
| w8 | Recall exponent | Stability growth base |
| w9 | Recall power | Stability growth dampening |
| w10 | Retrievability factor | Impact of memory retrieval |
| w11 | Forget stability base | Forgetting curve foundation |
| w12 | Forget difficulty exp | Difficulty impact on forgetting |
| w13 | Forget stability power | Forgetting curve curvature |
| w14 | Forget retrievability | Retrievability impact on forgetting |
| w15 | Hard penalty | Reduce growth for "Hard" rating |
| w16 | Easy bonus | Boost growth for "Easy" rating |
| w17 | Same-day stability | Short-term learning factor |
| w18 | Same-day offset | Same-day learning baseline |
| w19 | Same-day decay | Same-day stability dampening |
| w20 | Decay (trainable) | Forgetting curve decay exponent |

### Core FSRS-6 Formulas

**Retrievability (forgetting curve):**

```
R(t, S) = (1 + factor * t / S) ^ decay
where:
  factor = 0.9 ^ (1 / decay) - 1
  t = elapsed days since last review
  S = current stability
  decay = -w20 (negated, trainable)
```

**Next interval from desired retention:**

```
I(r, S) = (S / factor) * (r ^ (1 / decay) - 1)
where:
  r = desired retention (e.g., 0.9)
```

**Stability after successful recall (Hard/Good/Easy):**

```
S'_recall = S * (e^w8 * (11 - D) * S^(-w9) * (e^(w10 * (1 - R)) - 1) * modifier + 1)
where:
  modifier = w15 if Hard, w16 if Easy, 1.0 if Good
  D = current difficulty
  R = current retrievability
```

**Stability after forgetting (Again):**

```
S'_forget = min(long_term, short_term)
where:
  long_term  = w11 * D^(-w12) * ((S + 1)^w13 - 1) * e^(w14 * (1 - R))
  short_term = S / e^(w17 * w18)
```

**Same-day stability (reviews < 1 day apart):**

```
S' = S * e^(w17 * (G - 3 + w18)) * S^(-w19)
where:
  G = rating value (1-4)
  Minimum 1.0x multiplier for Good/Easy
```

**Difficulty update:**

```
D' = w7 * D0(4) + (1 - w7) * (D - w6 * (G - 3))
where:
  D0(4) = initial difficulty for rating 4
  G = rating value
  Result clamped to [1.0, 10.0]
```

### Card Phases

| Phase | Value | Description |
|---|---|---|
| `newCard` | 0 | Never reviewed |
| `learning` | 1 | In initial learning phase |
| `review` | 2 | Graduated to review phase |
| `relearning` | 3 | Forgot and re-entered learning |

### State Transitions

**From NewCard:**

| Rating | Next Phase | Interval |
|---|---|---|
| Again | Learning | First learning step |
| Hard | Learning | Average of first two steps (or first step if only one) |
| Good | Learning or Review | Next learning step, or graduate if at final step |
| Easy | Review | Easy interval (days) |

**From Learning:**

| Rating | Next Phase | Interval |
|---|---|---|
| Again | Learning | Reset to first learning step |
| Hard | Learning | Average of adjacent steps or 1.5x current |
| Good | Learning or Review | Next step, or graduate if at final step |
| Easy | Review | FSRS-calculated interval |

**From Review:**

| Rating | Next Phase | Interval |
|---|---|---|
| Again | Relearning or Review | First relearning step or FSRS-calculated |
| Hard | Review | FSRS-calculated |
| Good | Review | FSRS-calculated |
| Easy | Review | FSRS-calculated |

**From Relearning:**

| Rating | Next Phase | Interval |
|---|---|---|
| Again | Relearning | First relearning step |
| Hard | Relearning | Current relearning step |
| Good | Review | FSRS-calculated |
| Easy | Review | FSRS-calculated |

### Fuzzing (Interval Randomization)

Optional feature to prevent review bunching. Applied to intervals >= 2.5 days:

```
delta = 1.0
if days >= 2.5:  delta += 0.15 * min(days, 7) - 2.5
if days >= 7:    delta += 0.1 * min(days, 20) - 7
if days >= 20:   delta += 0.05 * (days - 20)

fuzzedInterval = random(days - delta, days + delta)
```

### FSRS Metrics Explained

- **Stability (S):** How many days until the probability of recall drops to the desired retention. Higher stability = longer intervals. Range: 0.01 to infinity.
- **Difficulty (D):** How hard a card is to remember. Affects how quickly stability grows. Range: 1.0 (easiest) to 10.0 (hardest).
- **Retrievability (R):** Current probability of successfully recalling the card. Decays over time according to the forgetting curve. Range: 0.0 to 1.0.

---

## 6. Study Type Adapters

### Overview

Study type adapters bridge the gap between study-type-specific user outcomes and the universal `SRSRating` that algorithms understand. Each adapter defines its own outcome type and mapping logic.

### How Adapters Work

1. The user completes a review in their study type (e.g., answers an MCQ)
2. The app creates the appropriate outcome object (e.g., `MCQOutcome`)
3. The adapter maps that outcome to an `SRSRating` (again/hard/good/easy)
4. The algorithm uses the `SRSRating` to calculate the next card state

### Built-in Adapters

#### FlashcardAdapter

Direct passthrough — the user explicitly selects a rating.

| User Input | SRSRating |
|---|---|
| again | again |
| hard | hard |
| good | good |
| easy | easy |

**Outcome:** `FlashcardOutcome { SRSRating rating }`

No configuration needed.

#### MCQAdapter

Maps multiple-choice results to ratings using correctness and response time.

| isCorrect | Response Time | SRSRating |
|---|---|---|
| false | any | again |
| true | > 2x average | hard |
| true | normal range | good |
| true | < 0.5x average | easy |

**Outcome:** `MCQOutcome { bool isCorrect, int responseTimeMs, int optionsCount }`

**Configuration:**
- `averageResponseTimeMs` (default: 10000) — baseline for time comparison
- `optionsWeight` (default: 0.1) — how much option count influences thresholds (more options = more generous timing)

#### TypingAdapter

Maps typing/spelling accuracy to ratings.

| Accuracy | Response Time | SRSRating |
|---|---|---|
| wrong | any | again |
| close (minor typo) | any | hard |
| exact | normal or slow | good |
| exact | fast (< threshold) | easy |

**Outcome:** `TypingOutcome { TypingAccuracy accuracy, int? responseTimeMs }` where `TypingAccuracy` is `exact | close | wrong`

**Configuration:**
- `fastThresholdMs` (default: 3000) — response time below this promotes exact → easy

Note: "Close" vs "wrong" classification is the app's responsibility. The adapter receives the pre-classified accuracy, not raw text.

#### TrueFalseAdapter

Maps binary true/false results to ratings using correctness and response time.

| isCorrect | Response Time | SRSRating |
|---|---|---|
| false | any | again |
| true | > 2x average | hard |
| true | normal range | good |
| true | < 0.5x average | easy |

**Outcome:** `TrueFalseOutcome { bool isCorrect, int responseTimeMs }`

**Configuration:**
- `averageResponseTimeMs` (default: 5000) — lower than MCQ since true/false is simpler

### Custom Adapters

Consuming apps can create custom adapters for any study type not shipped with the package (e.g., image matching, audio recognition, fill-in-the-blank, sentence ordering). They implement the `StudyTypeAdapter` interface with their own outcome type and mapping logic.

---

## 7. Data Models

### SRSCardState

The universal card state tracked by any algorithm:

| Field | Type | Description |
|---|---|---|
| `cardId` | `String` | Unique card identifier |
| `stability` | `double` | Memory strength in days |
| `difficulty` | `double` | Card difficulty (1.0-10.0) |
| `cardPhase` | `CardPhase` | Current learning phase (newCard/learning/review/relearning) |
| `dueDate` | `DateTime` | When next review is due |
| `lastReview` | `DateTime?` | Timestamp of last review |
| `elapsedDays` | `int` | Days since last review |
| `scheduledDays` | `int` | Interval scheduled for current review |
| `reps` | `int` | Successful review count (Good + Easy) |
| `lapses` | `int` | Times forgotten (Again count) |
| `totalReviews` | `int` | Total review count |
| `learningStepIndex` | `int` | Position in learning steps sequence |
| `metadata` | `Map<String, dynamic>?` | Algorithm-specific extra data for future algorithms |

### SRSRating

Universal rating enum — the algorithm's language:

| Rating | Value | Meaning |
|---|---|---|
| `again` | 1 | Didn't remember (lapse) |
| `hard` | 2 | Significant difficulty recalling |
| `good` | 3 | Correct recall with some effort |
| `easy` | 4 | Instant, effortless recall |

### CardPhase

| Phase | Value | Description |
|---|---|---|
| `newCard` | 0 | Never reviewed |
| `learning` | 1 | In initial learning phase |
| `review` | 2 | Graduated to review phase |
| `relearning` | 3 | Forgot, re-entered learning |

### Study Type Outcomes

Each study type has its own strongly-typed outcome class:

**FlashcardOutcome:**
- `rating` (SRSRating) — direct rating selection

**MCQOutcome:**
- `isCorrect` (bool) — whether the answer was correct
- `responseTimeMs` (int) — time taken to answer
- `optionsCount` (int) — number of options presented

**TypingOutcome:**
- `accuracy` (TypingAccuracy: exact/close/wrong) — pre-classified accuracy
- `responseTimeMs` (int?) — optional response time, used for exact → easy promotion

**TrueFalseOutcome:**
- `isCorrect` (bool) — whether the answer was correct
- `responseTimeMs` (int) — time taken to answer

### SchedulingPreview

What each rating would produce for a given card:

| Field | Type | Description |
|---|---|---|
| `againInterval` | `String` | Human-readable interval for Again (e.g., "10m") |
| `hardInterval` | `String` | Human-readable interval for Hard (e.g., "1d") |
| `goodInterval` | `String` | Human-readable interval for Good (e.g., "3d") |
| `easyInterval` | `String` | Human-readable interval for Easy (e.g., "7d") |
| `againDays` | `double` | Raw interval in days for Again |
| `hardDays` | `double` | Raw interval in days for Hard |
| `goodDays` | `double` | Raw interval in days for Good |
| `easyDays` | `double` | Raw interval in days for Easy |

**Formatting rules:**
- < 1 minute → "60s"
- < 1 hour → "10m"
- < 1 day → "3h"
- < 30 days → "5d"
- < 365 days → "2mo"
- >= 1 year → "1.5y"

### ReviewLog (Optional)

Immutable audit record for a single review:

| Field | Type | Description |
|---|---|---|
| `cardId` | `String` | Card that was reviewed |
| `rating` | `SRSRating` | Rating given |
| `reviewedAt` | `DateTime` | When the review happened |
| `previousStability` | `double` | Stability before review |
| `previousDifficulty` | `double` | Difficulty before review |
| `previousPhase` | `CardPhase` | Phase before review |
| `newStability` | `double` | Stability after review |
| `newDifficulty` | `double` | Difficulty after review |
| `newPhase` | `CardPhase` | Phase after review |
| `newScheduledDays` | `int` | New interval in days |
| `responseTimeMs` | `int?` | Time taken to respond |

### SessionStats

Aggregated session statistics:

| Field | Type | Description |
|---|---|---|
| `againCount` | `int` | Number of Again ratings |
| `hardCount` | `int` | Number of Hard ratings |
| `goodCount` | `int` | Number of Good ratings |
| `easyCount` | `int` | Number of Easy ratings |
| `totalCards` | `int` | Total cards in session |
| `newCards` | `int` | New cards reviewed |
| `reviewCards` | `int` | Review cards reviewed |
| `totalTimeSeconds` | `int` | Total session time |
| `startedAt` | `DateTime?` | Session start time |
| `endedAt` | `DateTime?` | Session end time |

### SessionResult

Returned when a session completes:

| Field | Type | Description |
|---|---|---|
| `stats` | `SessionStats` | Final session statistics |
| `duration` | `Duration` | Total session duration |
| `cardsReviewed` | `int` | Unique cards reviewed (excluding requeues) |

---

## 8. Session Management

### Overview

The package includes a full `StudySession` class that manages the lifecycle of a study session — card queuing, review submission, requeuing, and statistics.

### Session Lifecycle

```
create(cardIds) → notStarted
       |
    start() → active
       |
    submitReview() → active (loops until queue empty)
       |                |
    pause() → paused    |
       |                |
    resume() → active   |
       |                |
    complete() → completed (auto when queue empty)
```

### Session States

| State | Description |
|---|---|
| `notStarted` | Session created, cards loaded, not yet started |
| `active` | Session in progress, cards being reviewed |
| `paused` | Session paused (e.g., app backgrounded) |
| `completed` | All cards reviewed, session finished |

### Card Queue Behavior

- Cards are loaded into an internal queue at session start
- `currentCard` — exposes the front of the queue without removing it
- On review submission, the engine processes the rating and decides whether to requeue or advance
- Queue is processed sequentially — one card at a time

### Requeuing Strategy

The package ships with a `DefaultRequeuingStrategy` and exposes a `RequeuingStrategy` interface for custom behavior.

**Default requeuing rules:**

| Rating | Card Phase | Action |
|---|---|---|
| again | any | Always requeue to end |
| hard | learning / relearning | Requeue to end |
| hard | review | Advance (don't requeue) |
| good | learning (not at final step) | Requeue to end |
| good | learning (at final step) / review | Advance |
| easy | any | Advance (never requeue) |

### Stats Tracking

Stats are updated in real-time after each review:

- Rating counts increment per rating given
- Time tracked per card (from card shown to rating submitted)
- New vs review card counts maintained
- `SessionStats` accessible at any point during the session
- Final `SessionResult` returned on completion

### Session Completion

When the queue is empty, the session auto-transitions to `completed` and returns a `SessionResult` containing final stats, duration, and unique cards reviewed count.

---

## 9. Storage Interface

### CardStateStore

The abstract storage interface that consuming apps must implement. All methods are async.

**Methods:**

| Method | Parameters | Returns | Description |
|---|---|---|---|
| `getCardState` | `String cardId` | `Future<SRSCardState?>` | Fetch a single card state by ID |
| `saveCardState` | `SRSCardState state` | `Future<void>` | Save/update a single card state |
| `saveCardStates` | `List<SRSCardState> states` | `Future<void>` | Batch save multiple card states |
| `getDueCards` | `DateTime now` | `Future<List<SRSCardState>>` | Get all cards due for review |
| `getNewCards` | `int limit` | `Future<List<SRSCardState>>` | Get new cards up to limit |
| `getCardsByIds` | `List<String> cardIds` | `Future<List<SRSCardState>>` | Fetch multiple cards by IDs |
| `deleteCardState` | `String cardId` | `Future<void>` | Delete a card state |

### Design Principles

- **No storage backend prescribed** — Hive, SQLite, Drift, SharedPreferences, REST API, or anything else
- **All methods async** — accommodates both local and remote storage
- **Exceptions propagate** — the package does not catch storage errors; they bubble up to the consumer
- **Batch operations included** — `saveCardStates` for efficiency when processing multiple cards

### Integration with Engine

The `SRSEngine` receives a `CardStateStore` at construction. All card state reads and writes flow through this interface. The engine never accesses storage directly.

### Testing Helper

The package ships an `InMemoryCardStateStore` under a separate import (`dart_srs/testing.dart`) for consumers to use in their unit tests. This is a simple in-memory implementation backed by a `Map` — not intended for production use.

---

## 10. Review Logger Plugin

### Overview

An optional plugin for capturing immutable audit logs of every review. Opted into at engine construction.

### ReviewLogger Interface

**Methods:**

| Method | Parameters | Returns | Description |
|---|---|---|---|
| `logReview` | `ReviewLog log` | `Future<void>` | Persist a single review log entry |

### How It Integrates

- Passed as an optional parameter to `SRSEngine` constructor
- If provided: engine automatically generates a `ReviewLog` after each review and calls `logReview()`
- If null: no logging overhead, no review logs generated
- Logging is non-blocking — a failure in logging does not prevent the review from being saved

### Use Cases

- Algorithm tuning — review logs contain before/after state for every review, enabling FSRS parameter optimization
- Analytics — retention rates, difficulty trends, study pattern analysis
- Audit trails — compliance or data recovery scenarios

---

## 11. Scheduling Preview

### Overview

The scheduling preview feature shows users what interval each rating would produce before they make a choice. This helps users make informed rating decisions.

### How It Works

1. Consumer calls `engine.getSchedulingPreview(cardId)` or `algorithm.getSchedulingPreview(cardState)`
2. The algorithm simulates all four ratings against the current card state
3. Returns a `SchedulingPreview` with both raw intervals (days) and human-readable strings

### Formatting Rules

The package includes built-in interval formatting:

| Duration Range | Format | Example |
|---|---|---|
| < 1 minute | seconds | "60s" |
| < 1 hour | minutes | "10m" |
| < 1 day | hours | "3h" |
| < 30 days | days | "5d" |
| < 365 days | months | "2mo" |
| >= 1 year | years | "1.5y" |

Both formatted strings and raw numeric values are provided so consumers can use either.

---

## 12. Error Handling & Edge Cases

### Error Philosophy

The package is **transparent with errors**. Storage exceptions propagate directly to the consumer. The package only throws its own exceptions for API misuse or invalid configuration.

### Package-Defined Exceptions

| Exception | When Thrown |
|---|---|
| `SRSEngineNotInitializedException` | Calling engine methods before providing required dependencies |
| `CardNotFoundException` | `reviewCard(cardId)` called but store returns null |
| `SessionStateException` | Invalid session transitions (e.g., review on completed session) |
| `InvalidConfigurationException` | Invalid algorithm config (e.g., retention outside 0-1, wrong weight count) |

### Edge Cases

| Edge Case | Behavior |
|---|---|
| Same-day review (0 elapsed days) | Uses FSRS-6 same-day stability formula |
| Card reviewed before due date | Uses actual elapsed time, not scheduled interval |
| Stability drops below minimum | Clamped to 0.01 (prevents division by zero) |
| Difficulty exceeds bounds | Clamped to 1.0-10.0 |
| Interval exceeds maximum | Clamped to `maximumInterval` config value |
| Empty card list for session | Session immediately transitions to `completed` with zero stats |
| Review on completed session | Throws `SessionStateException` |
| Null card state from store | Throws `CardNotFoundException` with the card ID |
| Concurrent reviews on same session | Processed sequentially — second call waits for first |

### Configuration Validation

`FSRS6Config` validates all parameters at construction time:

- `desiredRetention` must be in range (0.0, 1.0) exclusive
- `maximumInterval` must be > 0
- `weights` must have exactly 21 elements (if provided)
- `learningSteps` and `relearningSteps` must be non-empty with positive values
- `graduatingInterval` and `easyInterval` must be > 0

Invalid configuration throws `InvalidConfigurationException` with a descriptive message.

---

## 13. Package Structure

```
dart_srs/
├── lib/
│   ├── dart_srs.dart                      # Public barrel export
│   ├── src/
│   │   ├── core/
│   │   │   ├── srs_engine.dart            # Main orchestrator
│   │   │   ├── srs_algorithm.dart         # Abstract algorithm interface
│   │   │   └── srs_rating.dart            # Universal rating enum
│   │   ├── algorithms/
│   │   │   └── fsrs6/
│   │   │       ├── fsrs6_algorithm.dart   # FSRS-6 implementation
│   │   │       ├── fsrs6_config.dart      # Configuration class
│   │   │       └── fsrs6_constants.dart   # Default parameters & weights
│   │   ├── study_types/
│   │   │   ├── study_type_adapter.dart    # Abstract adapter interface
│   │   │   ├── flashcard_adapter.dart     # Flashcard: 4-rating passthrough
│   │   │   ├── mcq_adapter.dart           # MCQ: correctness + time
│   │   │   ├── typing_adapter.dart        # Typing: accuracy-based
│   │   │   └── true_false_adapter.dart    # True/False: correctness + time
│   │   ├── models/
│   │   │   ├── srs_card_state.dart        # Universal card state
│   │   │   ├── scheduling_preview.dart    # Interval preview model
│   │   │   ├── review_log.dart            # Optional audit log model
│   │   │   ├── session_stats.dart         # Session statistics
│   │   │   └── outcomes.dart              # All outcome classes
│   │   ├── session/
│   │   │   ├── study_session.dart         # Session lifecycle manager
│   │   │   ├── requeuing_strategy.dart    # Abstract + default requeuing
│   │   │   └── session_result.dart        # Completion result model
│   │   ├── storage/
│   │   │   ├── card_state_store.dart      # Abstract storage interface
│   │   │   └── review_logger.dart         # Optional logging interface
│   │   └── utils/
│   │       └── interval_formatter.dart    # Human-readable formatting
│   └── testing/
│       └── in_memory_store.dart           # Test helper for consumers
├── test/
│   ├── algorithms/
│   │   └── fsrs6_algorithm_test.dart
│   ├── study_types/
│   │   ├── mcq_adapter_test.dart
│   │   ├── typing_adapter_test.dart
│   │   └── true_false_adapter_test.dart
│   ├── session/
│   │   └── study_session_test.dart
│   └── engine/
│       └── srs_engine_test.dart
├── example/
│   └── example.dart
├── pubspec.yaml
├── README.md
├── CHANGELOG.md
└── LICENSE
```

---

## 14. Public API Surface

### Single Import

All public APIs available via: `import 'package:dart_srs/dart_srs.dart';`

Testing utilities via: `import 'package:dart_srs/testing.dart';`

### Exported Classes & Enums

**Engine:**
- `SRSEngine` — main orchestrator

**Algorithm:**
- `SRSAlgorithm` — abstract interface
- `FSRS6Algorithm` — FSRS-6 implementation
- `FSRS6Config` — FSRS-6 configuration

**Adapters:**
- `StudyTypeAdapter` — abstract interface
- `FlashcardAdapter`
- `MCQAdapter`
- `TypingAdapter`
- `TrueFalseAdapter`

**Models:**
- `SRSCardState` — universal card state
- `SRSRating` — rating enum (again/hard/good/easy)
- `CardPhase` — phase enum (newCard/learning/review/relearning)
- `SchedulingPreview` — interval preview
- `ReviewLog` — audit log entry
- `SessionStats` — session statistics
- `SessionResult` — session completion result

**Outcomes:**
- `FlashcardOutcome`
- `MCQOutcome`
- `TypingOutcome`
- `TrueFalseOutcome`
- `TypingAccuracy` — enum (exact/close/wrong)

**Storage:**
- `CardStateStore` — abstract storage interface
- `ReviewLogger` — abstract logging interface

**Session:**
- `StudySession`
- `RequeuingStrategy` — abstract interface
- `DefaultRequeuingStrategy`
- `SessionState` — enum (notStarted/active/paused/completed)

**Exceptions:**
- `SRSEngineNotInitializedException`
- `CardNotFoundException`
- `SessionStateException`
- `InvalidConfigurationException`

**Testing (separate import):**
- `InMemoryCardStateStore`

### Not Public (Internal)

- FSRS-6 internal math functions (retrievability, stability calculations, forgetting curve)
- Fuzzing implementation details
- Interval formatting internals

---

## 15. Usage Examples

### Basic Flashcard Setup

```
1. Create FSRS6Algorithm with default config
2. Create FlashcardAdapter
3. Implement CardStateStore for your storage backend (e.g., Hive)
4. Create SRSEngine with algorithm + adapter + store
5. Call engine.reviewCard(cardId, FlashcardOutcome(rating: SRSRating.good))
```

### MCQ Study Session

```
1. Create FSRS6Algorithm
2. Create MCQAdapter with custom average response time
3. Implement CardStateStore
4. Create SRSEngine
5. Get due cards: engine.getDueCards()
6. Create session: engine.createSession(cardIds)
7. Start session: session.start()
8. Loop: show session.currentCard, get answer, call session.submitReview(MCQOutcome(...))
9. Session auto-completes when queue empty
10. Access session.result for final stats
```

### Custom Study Type

```
1. Define your outcome class (e.g., AudioRecognitionOutcome)
2. Implement StudyTypeAdapter with your mapping logic
3. Create SRSEngine with your custom adapter
4. Use exactly like built-in adapters
```

### With Review Logging

```
1. Implement ReviewLogger for your backend
2. Pass it to SRSEngine constructor
3. Reviews are automatically logged — no extra code needed
```

---

## 16. Future Extensibility

### Adding New Algorithms

New algorithms implement the `SRSAlgorithm` interface:

- **SM-2 (SuperMemo 2):** Classic ease-factor algorithm. Would use `metadata` to store ease factor since it's not part of the core `SRSCardState` fields.
- **Leitner System:** Box-based algorithm. Would use `metadata` to store current box number.
- **Custom algorithms:** Any algorithm that can express scheduling as "given card state + rating → new card state" fits the interface.

No existing code needs to change when adding a new algorithm.

### Adding New Study Types

New study types implement the `StudyTypeAdapter` interface:

- Define an outcome class with the relevant data fields
- Implement the mapping from outcome to `SRSRating`
- Pass the adapter to `SRSEngine`

Potential future study types: fill-in-the-blank, image matching, audio recognition, sentence ordering, drag-and-drop matching.

### Package Evolution Path

1. **v1.0** — FSRS-6 + 4 study types + session management + storage interface + optional logging
2. **v1.x** — Bug fixes, parameter tuning, community feedback
3. **v2.0** — Additional algorithms (SM-2, Leitner), more study types, localized interval formatting

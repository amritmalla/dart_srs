# dart_srs

[![Pub Version](https://img.shields.io/pub/v/dart_srs.svg)](https://pub.dev/packages/dart_srs)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Pub Points](https://img.shields.io/pub/points/dart_srs.svg)](https://pub.dev/packages/dart_srs)

A **pluggable spaced repetition (SRS) engine** for **Dart** (no Flutter SDK required). Use it from Flutter apps, servers, or CLI tools. It ships with an **FSRS-6** scheduler, a classic **SM-2** scheduler, **study-type adapters** (flashcards, MCQ, typing, true/false), optional **review logging**, and a **study session** helper for linear review flows.

The package is **storage-agnostic**: you implement `CardStateStore` (SQLite, Hive, REST, etc.) and plug it into `SRSEngine`.

**Repository:** [github.com/amritmalla/dart_srs](https://github.com/amritmalla/dart_srs)

## Requirements

- Dart SDK **^3.10.7** (see `pubspec.yaml`)

## Installation

Add `dart_srs` to your project:

```bash
dart pub add dart_srs
```

This will add a line to your package's `pubspec.yaml` (and run `dart pub get`):

```yaml
dependencies:
  dart_srs: ^1.4.0
```

Alternatively, you can depend on Git directly:

```yaml
dependencies:
  dart_srs:
    git:
      url: https://github.com/amritmalla/dart_srs.git
      ref: main
```

## Features

- **`SRSAlgorithm`** — implement your own scheduler, or use **`FSRS6Algorithm`** with **`FSRS6Config`** (21 weights, learning/relearning steps, desired retention, fuzzing, etc.) or the classic **`SM2Algorithm`**. FSRS-6 is the recommended choice.
- **`SRSEngine<T>`** — coordinates algorithm + **`StudyTypeAdapter<T>`** + **`CardStateStore`**; maps typed outcomes to **`SRSRating`** and persists **`SRSCardState`**.
- **`StudySession`** — queue-based session with **`RequeuingStrategy`** (default requeues **Again** and some **Hard**/**Good** learning cases).
- **Scheduling preview** — human-readable intervals for all four ratings (`SchedulingPreview`).
- **`ReviewStats`** — real retention and the cards that keep being missed, from your review logs ([guide](doc/statistics.md)).
- **JSON** — `toJson` and `fromJson` on **`SRSCardState`** and **`ReviewLog`** for saving and syncing.
- **Optional `ReviewLogger`** — audit trail via **`ReviewLog`** (failures go to an optional **`onLogError`**, so reviews still complete).
- **Testing** — import `package:dart_srs/testing.dart` for **`InMemoryCardStateStore`**.

## Quick start

Full runnable sample: [`example/example.dart`](example/example.dart).

```dart
import 'package:dart_srs/dart_srs.dart';
import 'package:dart_srs/testing.dart';

Future<void> main() async {
  final algorithm = FSRS6Algorithm(config: FSRS6Config());
  final store = InMemoryCardStateStore();

  await store.saveCardState(algorithm.getInitialCardState('word_1'));

  final engine = SRSEngine<FlashcardOutcome>(
    algorithm: algorithm,
    adapter: const FlashcardAdapter(),
    store: store,
  );

  final next = await engine.reviewCard(
    'word_1',
    const FlashcardOutcome(rating: SRSRating.good),
  );
  // Use next.dueDate, next.cardPhase, next.stability, etc.
}
```

### Study session

```dart
final session = engine.createSession(['id_a', 'id_b', 'id_c']);
await session.start();

while (session.state == SessionState.active) {
  final card = session.currentCard!;
  // Show card to the user, then:
  await session.submitReview(SRSRating.good);
}

final summary = session.result; // stats, duration, cardsReviewed
```

### Mixing study modes

```dart
final engine = SRSEngine(
  algorithm: FSRS6Algorithm(config: FSRS6Config()),
  store: store,
  adapter: MixedAdapter()
    ..add(const MCQAdapter())
    ..add(const TypingAdapter()),
);
final session = engine.createSession(['word_1', 'word_2']);
await session.start();

// Pass the answer; the adapter turns it into a rating.
await session.submitOutcome(
  const MCQOutcome(isCorrect: true, responseTimeMs: 4200, optionsCount: 4),
);
await session.submitOutcome(
  const TypingOutcome(accuracy: TypingAccuracy.exact),
);
```

### Scheduling buttons (preview)

```dart
final preview = await engine.getSchedulingPreview('word_1');
// preview.againInterval, .hardInterval, .goodInterval, .easyInterval (strings)
// preview.againDays, … (numeric days from now)
```

## Architecture

| Piece | Role |
|--------|------|
| `SRSAlgorithm` | Given current `SRSCardState` + `SRSRating`, returns the next state. |
| `SRSEngine` | Loads state from store, runs adapter + algorithm, saves state, optional logging. |
| `StudyTypeAdapter<T>` | Maps your UI outcome type `T` to `SRSRating` (Again / Hard / Good / Easy). |
| `CardStateStore` | Persistence for `SRSCardState` (due queries, bulk load by id, etc.). |
| `StudySession` | In-memory queue over a fixed id list; takes ratings or outcomes, then calls algorithm + store. |

Ratings align with common SRS UIs: **`SRSRating.again`**, **`hard`**, **`good`**, **`easy`**. Card lifecycle phases are **`CardPhase`**: `newCard`, `learning`, `review`, `relearning`.

## Built-in adapters and outcomes

| Adapter | Outcome type | Notes |
|---------|----------------|-------|
| `FlashcardAdapter` | `FlashcardOutcome` | User picks the rating directly. |
| `MCQAdapter` | `MCQOutcome` | Maps correctness + response time + option count to a rating, Good at most unless `allowEasy` is set. |
| `TypingAdapter` | `TypingOutcome` | Uses `TypingAccuracy` (exact / close / wrong), which `TypedAnswerChecker` can work out from the typed text. |
| `TrueFalseAdapter` | `TrueFalseOutcome` | Same rules as MCQ, with fixed time limits. |
| `MixedAdapter` | Any of the above, or yours | Combines adapters to mix study modes. |

Implement **`StudyTypeAdapter<MyOutcome>`** for custom modalities.

## Configuration (FSRS-6)

`FSRS6Config` validates on construction:

- **`weights`** — exactly **21** doubles (defaults in `FSRS6Constants.defaultWeights`).
- **`desiredRetention`** — in `(0.0, 1.0)`; default `0.9`.
- **`learningSteps`** / **`relearningSteps`** — positive step lengths in **seconds** (see defaults in `FSRS6Constants`).
- **`maximumInterval`** — cap in days, applied to every review interval.
- **`graduatingInterval`**, **`easyInterval`** — minimum days when a card leaves learning, or is rated Easy before review. Default `1`, so FSRS decides.
- **`enableFuzzing`** — spreads intervals of 3 days or more. Previews are never fuzzed.

With fuzzing off, stability, difficulty, steps and due dates are tested against the official **py-fsrs 6.3.4**.

Invalid values throw **`InvalidConfigurationException`**.

## Implementing storage

Implement **`CardStateStore`** with your database or backend. You must support:

- `getCardState` / `saveCardState` / `saveCardStates`
- `getDueCards(DateTime now)` — cards that are not new and `dueDate` is before `now`
- `getNewCards(int limit)` — cards in `CardPhase.newCard`
- `getCardsByIds` — order should match how you want the session queue built (the session uses the list returned; missing ids are omitted)
- `deleteCardState`

See the **[doc/](doc/README.md)** folder for split guides (storage, engine vs session, adapters, FSRS-6, testing).

## Testing

```dart
import 'package:dart_srs/testing.dart';

final store = InMemoryCardStateStore();
store.seed([/* SRSCardState ... */]);
store.clear();
```

`InMemoryCardStateStore` is intended for **tests and demos**, not production persistence.

## Exceptions

| Type | Typical cause |
|------|----------------|
| `CardNotFoundException` | Engine asked for a missing `cardId`. |
| `SessionStateException` | Invalid session transition (e.g. submit after complete). |
| `InvalidConfigurationException` | Bad `FSRS6Config`. |

## Documentation

- **[doc/README.md](doc/README.md)** — index of topic guides (overview, installation, architecture, storage, engine/session, adapters, FSRS-6, testing, exceptions).
- **API reference** — run `dart doc` in this package; HTML is emitted under `doc/api/`.

## Development

```bash
dart pub get
dart analyze
dart test
dart run example/example.dart
```

## References

- FSRS family of algorithms (weights and behavior are configured via `FSRS6Config`; tune weights for your dataset when optimizing retention).

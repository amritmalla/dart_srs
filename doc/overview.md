# Overview

**dart_srs** is a **storage-agnostic** spaced repetition engine for **Dart**. You plug in:

1. An **`SRSAlgorithm`** (built-in: **`FSRS6Algorithm`** and **`SM2Algorithm`**)
2. A **`CardStateStore`** (your database or API)
3. Optionally a **`StudyTypeAdapter<T>`** when you want typed outcomes from your UI mapped to **`SRSRating`**

The library schedules **when** cards are due and updates **stability**, **difficulty**, and **phase**. It does not render widgets or assume a UI framework.

## Dart, not Flutter

- **No Flutter SDK** is required to depend on or test this package.
- A **Flutter** app is just another Dart program: add `dart_srs` to your app’s `pubspec.yaml` like any other Dart package.
- CLI tools, **Dart** backends, and **Flutter** frontends can all share the same scheduling logic.

## Core vocabulary

| Term | Meaning |
|------|---------|
| **Card** | Identified by **`cardId`** (string). State lives in **`SRSCardState`**. |
| **Rating** | **`SRSRating`**: `again`, `hard`, `good`, `easy` (Anki-style four buttons). |
| **Phase** | **`CardPhase`**: `newCard`, `learning`, `review`, `relearning`. |
| **Due** | **`dueDate`** has passed; see **`SRSCardState.isDue`**. |

## New cards

When your domain creates a new memorizable item, persist an initial state from the algorithm (do not hand-roll partial states):

```dart
final state = algorithm.getInitialCardState(cardId);
await store.saveCardState(state);
```

The FSRS state machine expects consistent fields as phases change.

## Further reading

- [Architecture](architecture.md) — how the pieces connect
- [Storage](storage.md) — implementing persistence
- [Engine and session](engine-and-session.md) — applying reviews in code

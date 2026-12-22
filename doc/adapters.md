# Study type adapters

**`StudyTypeAdapter<T>`** converts your application’s review outcome type **`T`** into **`SRSRating`**. **`SRSEngine<T>`** is generic over that **`T`**.

## Built-in adapters

| Adapter | Outcome type | Behavior (summary) |
|---------|--------------|---------------------|
| **`FlashcardAdapter`** | **`FlashcardOutcome`** | User (or caller) supplies the rating directly. |
| **`MCQAdapter`** | **`MCQOutcome`** | Wrong is Again, slow is Hard, otherwise Good. The Hard limit grows with the option count. **`allowEasy: true`** also rates fast answers Easy. |
| **`TypingAdapter`** | **`TypingOutcome`** | Maps **`TypingAccuracy`** (`exact`, `close`, `wrong`). |
| **`TrueFalseAdapter`** | **`TrueFalseOutcome`** | Same rules as MCQ, with fixed time limits. |
| **`MixedAdapter`** | any | Passes each outcome to the adapter added for its type. |

Outcome types live in **`package:dart_srs/dart_srs.dart`** (see **`outcomes.dart`**).

## Mixing study modes

**`MixedAdapter`** lets one engine or session handle several modes:

```dart
final adapter = MixedAdapter()
  ..add(const MCQAdapter())
  ..add(const TypingAdapter());
```

If two adapters accept the same outcome, the first one added is used. An outcome no adapter accepts throws an **`ArgumentError`** before anything is saved.

## Custom adapter

1. Define an immutable (or stable) outcome type **`T`** produced by your UI or service.
2. Implement **`StudyTypeAdapter<T>`** with **`SRSRating mapOutcome(T outcome)`**.
3. Construct **`SRSEngine<T>(adapter: ..., ...)`**.

To record the mode in **`ReviewLog`**, have the outcome implement **`StudyOutcome`**:

```dart
class ListeningOutcome implements StudyOutcome {
  const ListeningOutcome({required this.isCorrect, this.responseTimeMs});

  final bool isCorrect;

  @override
  final int? responseTimeMs;

  @override
  String get studyType => 'listening';
}
```

Outcomes that do not implement it still work, but are logged with a **`null`** **`studyType`**.

Keep **`mapOutcome`** **deterministic** for the same input so tests and support stay predictable.

## Sessions

A session from **`SRSEngine.createSession`** uses the engine's adapter: call **`submitOutcome(outcome)`**. To pass a rating directly, call **`submitReview(rating)`**.

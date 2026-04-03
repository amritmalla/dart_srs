# Study type adapters

**`StudyTypeAdapter<T>`** converts your application’s review outcome type **`T`** into **`SRSRating`**. **`SRSEngine<T>`** is generic over that **`T`**.

## Built-in adapters

| Adapter | Outcome type | Behavior (summary) |
|---------|--------------|---------------------|
| **`FlashcardAdapter`** | **`FlashcardOutcome`** | User (or caller) supplies the rating directly. |
| **`MCQAdapter`** | **`MCQOutcome`** | Uses correctness, response time, and option count heuristics. |
| **`TypingAdapter`** | **`TypingOutcome`** | Maps **`TypingAccuracy`** (`exact`, `close`, `wrong`). |
| **`TrueFalseAdapter`** | **`TrueFalseOutcome`** | Similar timing-style heuristics to MCQ. |

Outcome types live in **`package:dart_srs/dart_srs.dart`** (see **`outcomes.dart`**).

## Custom adapter

1. Define an immutable (or stable) outcome type **`T`** produced by your UI or service.
2. Implement **`StudyTypeAdapter<T>`** with **`SRSRating mapOutcome(T outcome)`**.
3. Construct **`SRSEngine<T>(adapter: ..., ...)`**.

Keep **`mapOutcome`** **deterministic** for the same input so tests and support stay predictable.

## Session note

**`StudySession`** does **not** use adapters; it takes **`SRSRating`** directly. If you use both engine and session, map your UI to **`SRSRating`** in the session path yourself.

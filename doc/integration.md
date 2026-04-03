# Integrating dart_srs into your app

This guide complements the [README](../README.md) with practical notes for production integrations.

## 1. Card identity and initial state

- Use a stable string **`cardId`** (primary key from your domain: vocabulary id, note id, etc.).
- When the user creates a new memorizable item, persist:

```dart
final state = algorithm.getInitialCardState(cardId);
await store.saveCardState(state);
```

Do not invent partial states; the algorithm expects consistent `SRSCardState` fields through its phase machine.

## 2. Implementing `CardStateStore`

### Due cards

`getDueCards(DateTime now)` should return cards where:

- `cardPhase != CardPhase.newCard`, and  
- `dueDate.isBefore(now)` (strictly before is what the in-memory reference uses).

Adjust if your product treats “due now” as inclusive; keep behavior consistent with **`SRSCardState.isDue`**, which uses `DateTime.now().isAfter(dueDate)`.

### New cards

`getNewCards(int limit)` returns cards in **`CardPhase.newCard`**. Your app may apply deck filters, ordering, or daily limits **before** or **inside** this method.

### Session loading: `getCardsByIds`

`StudySession.start()` loads cards via `getCardsByIds(_cardIds)`. Cards **missing** from storage are skipped (not enqueued). Ensure ids passed into `createSession` already exist in the store, or accept a shorter queue.

## 3. Two ways to apply a review

### A. `SRSEngine.reviewCard(cardId, outcome)`

Use when your UI already produces a typed outcome (`FlashcardOutcome`, `MCQOutcome`, custom type). The engine:

1. Loads state  
2. Maps `outcome` → `SRSRating` via the adapter  
3. Computes next state  
4. Saves and optionally logs  

### B. `StudySession.submitReview(SRSRating)`

Use when the session UI maps directly to the four SRS buttons. The session does not use `StudyTypeAdapter`; ratings are explicit.

You can use **both** in the same app (e.g. engine for quick review, session for focused mode) as long as the **same** `CardStateStore` and `SRSAlgorithm` instances see the same persisted state.

## 4. `ReviewLogger`

Implement **`ReviewLogger`** to append **`ReviewLog`** rows (analytics, sync, debugging). Implementations should avoid throwing; the engine **catches** and ignores logger errors so user progress is not blocked. If your backend can fail, queue retries inside your logger.

## 5. Requeuing during learning

**`DefaultRequeuingStrategy`** requeues cards after certain ratings so they appear again in the same session (typical for short learning steps). To customize (e.g. different step counts), implement **`RequeuingStrategy`** and pass it to:

```dart
engine.createSession(ids, requeueingStrategy: MyStrategy());
```

Note: `DefaultRequeuingStrategy.shouldRequeue` accepts **`totalLearningSteps`** (default `2`) for **Good** in learning; align this with `FSRS6Config.learningSteps.length` if you change step counts.

## 6. Custom `StudyTypeAdapter`

1. Define an immutable outcome type `T` produced by your widget.  
2. Implement `StudyTypeAdapter<T>` with `SRSRating mapOutcome(T outcome)`.  
3. Use `SRSEngine<T>(adapter: ..., ...)`.

Keep mapping **deterministic** for the same user input so debugging and support stay tractable.

## 7. Custom `SRSAlgorithm`

Implement:

- `getInitialCardState`  
- `calculateNextReview`  
- `getSchedulingPreview` (for button labels; can delegate to hypothetical next states)

Register the same instance on **`SRSEngine`** and **`StudySession`** if you use sessions.

## 8. Time and tests

`FSRS6Algorithm` uses **`DateTime.now()`** inside scheduling. For deterministic tests, construct `FSRS6Algorithm(config: ..., random: Random(0))` and consider wrapping time in your own layer if you need full clock control (the library does not inject a clock today).

## 9. Metadata

`SRSCardState.metadata` is an optional `Map<String, dynamic>` for app-specific fields. The FSRS implementation does not read it; you are responsible for serialization in your store.

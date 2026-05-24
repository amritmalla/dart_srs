# Engine and study session

## Two ways to apply a review

### A. `SRSEngine.reviewCard(cardId, outcome)`

Use when your code (or UI layer) produces a **typed outcome** such as **`FlashcardOutcome`**, **`MCQOutcome`**, or your own type `T`.

The engine:

1. Loads **`SRSCardState`** from **`CardStateStore`**
2. Maps **`outcome` → SRSRating`** via **`StudyTypeAdapter<T>`**
3. Runs **`SRSAlgorithm.calculateNextReview`**
4. Saves the new state
5. Optionally calls **`ReviewLogger.logReview`** (see below)

### B. `StudySession.submitReview(SRSRating)`

Use when the study flow already maps directly to the **four SRS buttons**. The session **does not** use **`StudyTypeAdapter`**; you pass **`SRSRating`** explicitly.

### Using both in one app

You may use **engine** and **session** in the same application (e.g. quick review vs focused session) as long as the **same** store and algorithm instances observe **one** persisted source of truth for each **`cardId`**.

## Study session lifecycle

- **`createSession`** → **`start()`** → loop **`submitReview`** while **`SessionState.active`**
- **`pause()`** / **`resume()`** for interruptions
- When the queue is empty, **`SessionState.completed`**; inspect **`session.result`** for stats and duration

## Requeuing during learning

**`DefaultRequeuingStrategy`** puts some cards back on the queue after certain ratings (typical for short learning steps). Pass a custom strategy:

```dart
engine.createSession(ids, requeueingStrategy: MyStrategy());
```

**`DefaultRequeuingStrategy.shouldRequeue`** takes **`totalLearningSteps`** (default **2**) for **`good`** in **learning**. If you change **`FSRS6Config.learningSteps`**, align this parameter with your step count.

## Review logging

Implement **`ReviewLogger`** to persist **`ReviewLog`** rows (analytics, sync, debugging).

The engine and session **catch** logger failures and **ignore** them so a failed log does not block scheduling. If your backend is unreliable, **queue and retry** inside your logger implementation.

## Related

- [Adapters](adapters.md) — mapping outcomes for **`SRSEngine`**
- [Architecture](architecture.md) — overview diagram of roles

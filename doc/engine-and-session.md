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

### B. `StudySession`

Use for a queue of cards. Submit each answer in one of two ways:

- **`submitOutcome(outcome)`** rates a typed outcome with the engine's **`StudyTypeAdapter`**, like **`reviewCard`**.
- **`submitReview(rating)`** takes an **`SRSRating`** directly, for the **four SRS buttons**.

If saving fails, the error is thrown and the card stays current, so you can submit again.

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

After **`good`**, a learning card returns until it reaches its last step, and a relearning card returns until it graduates. **`StudySession`** passes the number of **`FSRS6Config.learningSteps`** to the strategy as **`totalLearningSteps`**. With other algorithms the strategy's own default applies (**2**).

## Review logging

Implement **`ReviewLogger`** to persist **`ReviewLog`** rows (analytics, sync, debugging).

**`studyType`** holds the study mode (**`flashcard`**, **`mcq`**, **`typing`**, **`trueFalse`** or your own), and **`responseTimeMs`** the outcome's response time. In a session, the session's timer is used when the outcome has no time. **`submitReview`** logs a **`null`** **`studyType`**.

The engine and session **catch** logger failures and **ignore** them so a failed log does not block scheduling. Pass **`onLogError`** to **`SRSEngine`** to hear about them. If your backend is unreliable, **queue and retry** inside your logger implementation.

## Related

- [Adapters](adapters.md) — mapping outcomes for **`SRSEngine`**
- [Architecture](architecture.md) — overview diagram of roles

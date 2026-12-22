# Architecture

## Component roles

| Piece | Role |
|-------|------|
| **`SRSAlgorithm`** | Given current **`SRSCardState`** and **`SRSRating`**, returns the next state. |
| **`SRSEngine<T>`** | Loads state from **`CardStateStore`**, maps outcome `T` → rating via **`StudyTypeAdapter`**, runs the algorithm, saves (and optionally logs). |
| **`StudyTypeAdapter<T>`** | Maps your app-specific outcome type to **`SRSRating`**. |
| **`CardStateStore`** | Persistence and queries for **`SRSCardState`**. |
| **`StudySession`** | In-memory queue over a list of card ids; accepts ratings, or outcomes through the engine's adapter. |

## Ratings

**`SRSRating`** matches common SRS UIs:

- **`again`** — forgot or very hard
- **`hard`**
- **`good`**
- **`easy`**

## Card phases

**`CardPhase`** describes where a card is in the lifecycle:

- **`newCard`** — never successfully graduated into review
- **`learning`** — short-step learning
- **`review`** — main graduated schedule
- **`relearning`** — lapse recovery

## Scheduling preview

**`SchedulingPreview`** exposes human-readable intervals (and numeric day offsets) for each rating **from the current state**, useful for button labels in any UI (web, desktop, Flutter, terminal).

## Data flow (engine)

1. App calls **`SRSEngine.reviewCard(cardId, outcome)`**.
2. Engine loads **`SRSCardState`** from the store.
3. Adapter maps **`outcome`** → **`SRSRating`**.
4. Algorithm computes the next **`SRSCardState`**.
5. Engine saves state; optional **`ReviewLogger`** runs (errors are ignored so the review still commits).

## Data flow (session)

1. **`StudySession.start()`** loads cards by id from the store into a queue.
2. App shows **`currentCard`** and calls **`submitReview(SRSRating)`**, or **`submitOutcome(outcome)`** to rate the answer with the adapter.
3. Session updates the store and may **requeue** the card per **`RequeuingStrategy`**.

See [Engine and session](engine-and-session.md) for when to use which API.

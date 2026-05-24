# Storage (`CardStateStore`)

You implement **`CardStateStore`** against SQLite, Hive, files, a REST API, or any backend. The package stays agnostic to how you serialize **`SRSCardState`**.

## Card identity

Use a stable string **`cardId`** (primary key from your domain: vocabulary id, note id, etc.).

## Due cards

**`getDueCards(DateTime now)`** should return cards where:

- **`cardPhase != CardPhase.newCard`**, and  
- **`dueDate.isBefore(now)`** (the reference **`InMemoryCardStateStore`** uses strict *before*).

If your product treats “due now” as inclusive of the exact instant, keep that consistent with **`SRSCardState.isDue`**, which uses **`DateTime.now().isAfter(dueDate)`**.

## New cards

**`getNewCards(int limit)`** returns cards in **`CardPhase.newCard`**. You may apply deck filters, ordering, or daily limits inside this method or before calling it.

## Session loading: `getCardsByIds`

**`StudySession.start()`** loads cards with **`getCardsByIds(_cardIds)`**. Any **missing** id is **omitted** from the queue (no placeholder). Either ensure all session ids exist in storage or accept a shorter session.

## Required operations

- **`getCardState`** / **`saveCardState`** / **`saveCardStates`**
- **`getDueCards`**, **`getNewCards`**, **`getCardsByIds`**
- **`deleteCardState`**

## Metadata

**`SRSCardState.metadata`** is an optional **`Map<String, dynamic>`** for app-only fields. The built-in FSRS algorithm **does not read** it. You own serialization and migration.

## Tests and demos

For unit tests, use **`InMemoryCardStateStore`** from **`package:dart_srs/testing.dart`**. See [Testing](testing.md).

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

**`SRSCardState.metadata`** is an optional **`Map<String, dynamic>`** for app-only fields. **`FSRS6Algorithm`** **does not read** it. **`SM2Algorithm`** keeps each card's ease there under **`sm2Ease`**, so save **`metadata`** if you use it ([SM-2](sm2.md)). You own serialization and migration.

## Tests and demos

For unit tests, use **`InMemoryCardStateStore`** from **`package:dart_srs/testing.dart`**. See [Testing](testing.md).

## Saving as JSON

**`SRSCardState`** and **`ReviewLog`** convert to and from JSON:

```dart
final text = jsonEncode(card.toJson());
final card = SRSCardState.fromJson(jsonDecode(text));
```

- Phases and ratings are saved by name, such as `review` or `good`, and dates as UTC text. These names will not change.
- Every field is included. Values in **`metadata`** must be JSON-compatible.
- Unknown fields are ignored. For cards, missing fields get their defaults, except **`cardId`**, **`cardPhase`** and **`dueDate`**. For logs, only **`responseTimeMs`** and **`studyType`** may be missing.
- Missing required fields and invalid values throw a **`FormatException`** that names the field.

Restored dates are in UTC. Call **`toLocal()`** to display them.

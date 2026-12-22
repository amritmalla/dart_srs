# Statistics

**`ReviewStats`** works out statistics from the **`ReviewLog`** entries your **`ReviewLogger`** saves:

```dart
final monthAgo = DateTime.now().subtract(const Duration(days: 30));
final stats = ReviewStats(
  logs.where((log) => log.reviewedAt.isAfter(monthAgo)),
);

stats.retention;                     // 0.87, or null with no data
stats.byStudyType['mcq']?.retention; // one study mode
stats.missedCards(limit: 20);        // worst first
```

Pass only the logs you want to cover. Days are calendar days in the device's time zone.

## Retention

**`retention`** is the share of reviews that were remembered, meaning not rated Again. Compare it with **`FSRS6Config.desiredRetention`**.

- Only cards in the **review** phase count, not new, learning or relearning cards.
- Only a card's first review of the day counts, because repeating it minutes later proves little.
- **`recallCount`** is the number of reviews behind the figure. A small number makes it unreliable.

**`byStudyType`** gives the same statistics for each study mode. Compare modes with care: multiple choice is easier than typing, and part of the score is lucky guesses.

## Words that keep being missed

**`missedCards`** lists cards to practise:

- A card is included when it was rated Again on at least **2** different days (**`minimumMisses`**).
- It is dropped after **2** study days in a row without an Again (**`recoveredAfter`**).
- The day a card is first studied is ignored, because forgetting a new card is normal.

Practising these cards does not change their schedule unless you submit the answers as reviews.

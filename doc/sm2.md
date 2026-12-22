# SM-2

**`SM2Algorithm`** is the classic SuperMemo SM-2 scheduler. **`FSRS6Algorithm`** is the better default: it models memory directly and lets you choose a target retention. Use SM-2 when you want a simple, familiar schedule or a baseline to compare against.

```dart
final engine = SRSEngine<FlashcardOutcome>(
  algorithm: SM2Algorithm(),
  adapter: const FlashcardAdapter(),
  store: store,
);
```

## Rules

- The first two successful reviews give **1** and **6** days. After that, each interval is the previous one times the card's **ease**, rounded up.
- Ease starts at **2.5** and never drops below **1.3**.

| Rating | SM-2 grade | Ease | Interval |
|--------|------------|------|----------|
| **`again`** | 2 | unchanged | back to 1 day |
| **`hard`** | 3 | −0.14 | next in the sequence |
| **`good`** | 4 | unchanged | next in the sequence |
| **`easy`** | 5 | +0.10 | next in the sequence |

The new ease applies to the interval being set. **`maximumInterval`** caps intervals (default **36500** days), and **`clock`** works as it does for FSRS. There are no learning steps or fuzzing.

This follows the [published description](https://super-memory.org/english/ol/sm2.htm). SuperMemo's sample source code differs slightly: it rounds to the nearest day, uses the ease from before the review, and also lowers the ease after a failure.

SM-2 also asks for cards graded below 4 to be repeated the same day. **`StudySession`** repeats **`again`** cards, but not **`hard`** ones.

## Save `metadata`

Ease is stored in **`SRSCardState.metadata`** under **`SM2Algorithm.easeKey`** (`sm2Ease`). If your store drops **`metadata`**, every card stays at 2.5. Your own keys are kept. **`ReviewLog`** does not record ease.

## Switching algorithms

- **SM-2 to FSRS:** a card without stability and difficulty gets fresh values at its next review.
- **FSRS to SM-2:** the card continues from its current interval with an ease of 2.5. Its stability and difficulty are left as they were.

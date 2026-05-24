# Testing

## In-memory store

Import:

```dart
import 'package:dart_srs/testing.dart';
```

**`InMemoryCardStateStore`** implements **`CardStateStore`** in memory. It exposes:

- **`seed(List<SRSCardState>)`** — preload states
- **`clear()`** — reset between tests
- **`store`** — unmodifiable view of the map (for assertions)

Use it in **unit tests** and **local demos**, not as production persistence.

## Example pattern

```dart
final algorithm = FSRS6Algorithm(config: FSRS6Config());
final store = InMemoryCardStateStore();
await store.saveCardState(algorithm.getInitialCardState('t1'));

final engine = SRSEngine<FlashcardOutcome>(
  algorithm: algorithm,
  adapter: const FlashcardAdapter(),
  store: store,
);

await engine.reviewCard('t1', const FlashcardOutcome(rating: SRSRating.good));
```

## Determinism

See [FSRS-6 configuration](fsrs6-configuration.md) for **`Random`** and time considerations.

## API documentation

Run **`dart doc`** in the package root to generate HTML API docs under **`doc/api/`** (see [.gitignore](../.gitignore); generated output is often excluded from git).

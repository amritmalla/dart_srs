# FSRS-6 configuration

The default algorithm is **`FSRS6Algorithm`** with **`FSRS6Config`**.

## Validated fields

Construction runs validation; invalid input throws **`InvalidConfigurationException`**.

- **`weights`** — exactly **21** `double` values (defaults: **`FSRS6Constants.defaultWeights`**).
- **`desiredRetention`** — strictly between **0.0** and **1.0** (default **0.9**).
- **`learningSteps`** / **`relearningSteps`** — non-empty lists of **positive** integers (minute-based steps in the default interpretation).
- **`maximumInterval`** — **> 0** (default large cap, e.g. days-scale upper bound).
- **`graduatingInterval`**, **`easyInterval`** — **> 0**.
- **`enableFuzzing`** — whether interval fuzzing is applied (default **true**).

See **`FSRS6Constants`** for default lists and tuning starting points.

## Custom `SRSAlgorithm`

To replace FSRS:

1. Implement **`SRSAlgorithm`**: **`getInitialCardState`**, **`calculateNextReview`**, **`getSchedulingPreview`**.
2. Use the **same instance** on **`SRSEngine`** and **`StudySession`** if both are used.

**`getSchedulingPreview`** can be implemented by simulating each rating’s next state (as **`FSRS6Algorithm`** does).

## Time and randomness

**`FSRS6Algorithm`** uses **`DateTime.now()`** internally during scheduling. The library does not inject a clock.

For more deterministic **tests**, pass a fixed **`Random`** into **`FSRS6Algorithm(config: ..., random: Random(0))`**. For full control over “now”, wrap calls in your own layer or freeze time in integration tests at the app level.

## References

Tuning **weights** and **desired retention** is dataset-specific; treat defaults as a starting point, not a universal optimum.

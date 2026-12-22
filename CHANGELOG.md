## 1.2.0

- Added `SM2Algorithm`, the classic SM-2 scheduler, as an alternative to `FSRS6Algorithm`. It keeps each card's ease in `SRSCardState.metadata`, so your store must save `metadata` to use it. See [doc/sm2.md](doc/sm2.md).

## 1.1.0

**Schedules change in this release.** `FSRS6Algorithm` now matches the official py-fsrs 6.3.4, verified over 1,512 reference reviews. Stored card states stay valid; new intervals apply from each card's next review.

Fixed:

- Difficulty now uses FSRS-6 linear damping. One Again could push a card straight to the maximum difficulty of 10, which shortened its later intervals.
- Learning and relearning reviews now update stability and difficulty. They were ignored before.
- Again on a review card the same day now uses the short-term stability formula.
- Easy on a new card now uses the FSRS interval (8 days by default) instead of a fixed 4.
- Fuzzing now works. A misplaced bracket left most intervals unchanged. It now also applies when a card graduates.
- `maximumInterval` now caps intervals when a card leaves learning or relearning.
- Good in relearning now moves through every relearning step instead of graduating at once.
- Hard on a later learning step repeats that step. On a single step it waits 1.5 times the step, for new cards too.
- A stored step index beyond the configured steps graduates the card instead of throwing.
- A review card with no stored stability or difficulty is initialized instead of producing `NaN`.
- `StudySession` now requeues Good using the configured number of learning steps. It always assumed 2.
- `DefaultRequeuingStrategy` now requeues Good while a card is still in relearning, which happens with several relearning steps.
- `StudySession` now logs `responseTimeMs` in real milliseconds instead of rounding down to whole seconds.

Changed:

- `graduatingInterval` and `easyInterval` are now minimums, and `easyInterval` defaults to `1` (was `4`). At `1`, FSRS decides. Set a higher value to raise short intervals; fuzzing never goes below it.
- `MCQAdapter` and `TrueFalseAdapter` now rate a correct answer Good at most, because recognizing an answer is easier than recalling it. Pass `allowEasy: true` to rate fast answers Easy again.
- `MCQAdapter`'s Hard limit now grows with `optionsCount`, as its Easy limit does: 28 seconds for 4 options by default (was 20).
- `getSchedulingPreview` no longer includes fuzzing, so it returns the same values each time.

Added:

- Optional `clock` on `FSRS6Algorithm`, `SRSEngine` and `StudySession`.
- `allowEasy` on `MCQAdapter` and `TrueFalseAdapter`.

Documentation: learning steps are in seconds, not minutes.

## 1.0.1

- Documentation: Update README.md with pub.dev installation instructions, add badges, and remove internal publication checklist.
- Package preparation: Restructured documentation directories (moved guides from `docs/` to `doc/`), added MIT license, and resolved a static analysis warning.

## 1.0.0

- Initial version.
- Documentation: README, pubspec metadata, and split guides under [doc/](doc/README.md) (Dart-first; prose moved from single `doc/integration.md`).

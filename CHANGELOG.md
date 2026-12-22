## 1.4.0

- Added `TypedAnswerChecker`, which compares typed text with the accepted answers and returns the `TypingAccuracy` for a `TypingOutcome`. It allows for typos, accents, capital letters and punctuation. See [doc/adapters.md](doc/adapters.md).
- Added `ReviewStats`, which works out the real retention rate and the cards that keep being missed from your review logs. See [doc/statistics.md](doc/statistics.md).
- Added `toJson` and `fromJson` to `SRSCardState` and `ReviewLog`. See [doc/storage.md](doc/storage.md).
- Added `onLogError` to `SRSEngine` and `StudySession`. It reports a failing `ReviewLogger`, which used to be hidden.
- Added `SRSCardState.isDueAt`, which works with a custom clock.
- `SRSCardState` and `ReviewLog` objects with the same data are now equal, so a `Set` keeps only one of them.
- `InMemoryCardStateStore` now returns a card that is due exactly now.
- Shortened the package description to fit pub.dev's limit.
- Documentation: removed a broken link.

## 1.3.0

Sessions, engines and review logs now support study modes such as MCQ and typing.

### Upgrading from 1.0.1

**Review dates will change.** Since 1.1.0, FSRS-6 scheduling matches the official py-fsrs 6.3.4. Your code and stored cards keep working. New intervals apply from each card's next review, and existing due dates are not moved.

- Easy on a new card now gives about 8 days instead of 4.
- Intervals after a forgotten card are usually longer.
- Fuzzing now works, so intervals of 3 days or more vary slightly. Turn it off with `enableFuzzing: false`.
- Correct MCQ and True/False answers are rated Good at most. Use `allowEasy: true` to allow Easy again.
- MCQ answers are rated Hard after 28 seconds with 4 options (was 20).
- Learning steps are in seconds. The old docs wrongly said minutes, so check any custom steps.
- If you store review logs, add a nullable `studyType` column to keep the study mode.

Upgrading is recommended, because 1.0.1 has the scheduling bugs listed under 1.1.0. If you need time to prepare, `dart_srs: 1.0.1` keeps you on that version for now.

### Changes in 1.3.0

Added:

- `StudySession.submitOutcome` takes an answer, such as an `MCQOutcome`, and rates it with the engine's adapter. `submitReview` still takes a rating.
- `MixedAdapter` lets one engine or session handle several study modes.
- `ReviewLog.studyType` records the study mode: `flashcard`, `mcq`, `typing`, `trueFalse` or your own name. Add a nullable column if you store logs and want to keep it.
- `StudyOutcome`, an interface that gives a custom outcome a study mode and response time in logs.
- Optional `responseTimeMs` on `FlashcardOutcome`.

Changed:

- `SRSEngine.reviewCard` now logs the outcome's response time. It was always `null` before.
- `StudySession` is now `StudySession<T>`, and the built-in outcomes implement `StudyOutcome`. Only code that implements these classes itself needs updating.

Fixed:

- If saving a card fails during a `StudySession`, the card now stays current so it can be retried. It used to be dropped, which could leave the session stuck.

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

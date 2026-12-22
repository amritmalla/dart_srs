"""Generates test/fixtures/fsrs6_reference.json from the official py-fsrs.

    pip install fsrs==6.3.4
    python tool/generate_fsrs6_reference.py

The Dart scheduler is tested against this output, so never write the fixture
from dart_srs itself: that would only prove the code agrees with itself.
"""

import importlib.metadata
import json
import pathlib
import random
from datetime import datetime, timedelta, timezone

from fsrs import Card, Rating, Scheduler, State
from fsrs.scheduler import DEFAULT_PARAMETERS

MINUTE, DAY = 60, 86400

CONFIGS = {
    "default": {},
    "retention_080": {"retention": 0.8},
    "max_interval_30": {"max": 30},
    "many_steps": {"learning": [60, 300, 600], "relearning": [600, 1200]},
    "single_step": {"learning": [120], "relearning": [600]},
    "custom_weights": {
        "weights": [round(w * 1.1, 4) for w in DEFAULT_PARAMETERS],
        "retention": 0.93,
    },
}


def scheduler(c, fuzz=False):
    return Scheduler(
        parameters=c.get("weights", DEFAULT_PARAMETERS),
        desired_retention=c.get("retention", 0.9),
        learning_steps=[timedelta(seconds=s) for s in c.get("learning", [60, 600])],
        relearning_steps=[timedelta(seconds=s) for s in c.get("relearning", [600])],
        maximum_interval=c.get("max", 36500),
        enable_fuzzing=fuzz,
    )


def ratings(rng):
    """Every rating as an opener, one all-Good run, then mixed histories."""
    yield [3] * 12
    for first in (1, 2, 3, 4):
        for _ in range(5):
            yield [first] + rng.choices([1, 2, 3, 4], weights=[2, 2, 5, 2], k=11)


def gap_seconds(rng, due):
    """Reviews happen on time, early the same day, early, and overdue."""
    kind = rng.random()
    if kind < 0.6:
        return due
    if kind < 0.75:
        return rng.randint(1, 20) * MINUTE
    if kind < 0.85:
        return max(MINUTE, due // 2)
    return due + rng.randint(1, 30) * DAY


def history(sched, sequence, rng):
    now = datetime(2026, 1, 1, tzinfo=timezone.utc)
    card, gap, rows = Card(card_id=1, due=now), 0, []
    for rating in sequence:
        now += timedelta(seconds=gap)
        card, _ = sched.review_card(card, Rating(rating), now)
        due = int((card.due - now).total_seconds())
        rows.append(
            [gap, rating, card.stability, card.difficulty,
             State(card.state).name.lower(), card.step or 0, due]
        )
        gap = gap_seconds(rng, due)
    return rows


def fuzz_bounds():
    """Smallest and largest fuzzed interval for each unfuzzed interval."""
    import fsrs.scheduler as module

    sched, real = scheduler({"max": 365}, fuzz=True), module.random
    out = []
    try:
        for days in range(1, 366):
            pair = []
            for value in (0.0, 1 - 1e-12):
                module.random = lambda value=value: value
                pair.append(sched._get_fuzzed_interval(interval=timedelta(days=days)).days)
            out.append([days, *pair])
    finally:
        module.random = real
    return out


def main():
    rng = random.Random(20261222)
    cases = [
        {"name": name, "config": c,
         "histories": [history(scheduler(c), s, rng) for s in ratings(rng)]}
        for name, c in CONFIGS.items()
    ]
    out = {
        "source": f"py-fsrs {importlib.metadata.version('fsrs')}",
        "columns": ["gapSeconds", "rating", "stability", "difficulty",
                    "phase", "step", "dueInSeconds"],
        "cases": cases,
        "fuzzBounds": {"maximumInterval": 365, "columns": ["days", "min", "max"],
                       "rows": fuzz_bounds()},
    }
    path = pathlib.Path(__file__).parent.parent / "test/fixtures/fsrs6_reference.json"
    path.write_text(json.dumps(out, separators=(",", ":")) + "\n")
    print(path, sum(len(h) for c in cases for h in c["histories"]), "reviews")


if __name__ == "__main__":
    main()

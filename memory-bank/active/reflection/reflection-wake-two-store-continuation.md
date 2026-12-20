---
task_id: wake-two-store-continuation
date: 2026-12-20
complexity_level: 2
---

# Reflection: Wake Two-Store Continuation and Missing MEMORY_DIR Warning

## Summary

Fixed all three targeted CodeRabbit review 6401835208 findings on PR #7 (`txrk9.multi-store-filing`): bare `wake` global pagination now continues via `memo wake global <part> <T>` into project memory (and project pagination `memo wake <part> <T>` skips repeating global), global blocking compression refusals during bare `wake` keep `--global nap` while retrying with bare `memo wake`, and a missing explicitly-set `$MEMORY_DIR` emits a concise, accurate ratchet-style warning without ordering `memo init`. All `109529` assertions in `test.py` pass and QA passed on the first run.

## Requirements vs Outcome

Every requirement and acceptance criterion in `projectbrief.md` was delivered as specified, with Item 4 (`CMD = "memo"`) left dismissed. Explicit `wake --global` remains global-only, the unset-`$MEMORY_DIR` fresh-user path is unchanged, and `memory-bank/systemPatterns.md` was updated in place to match.

## Plan Accuracy

The plan required two quick Preflight revisions before Build, both catching real test-design bugs before any code was written: (1) `forget --here 0-1` cascades and drops 3 summaries, so repairing `proj_store` after `bw_blank` required re-napping `0-1`, `2-3`, and `0-3` (and generalizing the nap-free rule to whichever store is read last whenever asserting `endswith("You are awake.")`), and (2) explicitly specifying `usage: memo wake [part [T]]` and the three edge behaviors (`== Global memory ==` header on continuations, warning suppression on project continuations, and missing-global fallback for `memo wake global`). Once Preflight passed, Build ran cleanly with zero code rework; the only minor surprise was that `cli.pretty()` evaluated outside `invoke()` used `TEST_HOME` instead of the fixture's temporary `HOME`.

## Build & QA Observations

Strict TDD (stub → red → green) and the `follow_wake()` subprocess loop helper made the multi-part two-store continuation contract easy to verify end-to-end. QA passed immediately with only two minor non-blocking advisories (repeated argument validation between `wake_both()` and `cmd_wake()`, and a dense sentence in `systemPatterns.md`).

## Insights

### Technical
- `pretty(p)` folds against the current `HOME` environment variable; inside `test.py`, `invoke()` temporarily swaps `HOME` to the fixture's `base`, so assertions computed *after* `invoke()` returns must assert `~/...` rather than calling `cli.pretty(path)` against `TEST_HOME`.
- Any test asserting `stdout.rstrip().endswith("You are awake.")` requires zero pending compressions on the *last store read*, because `cmd_wake()` prints trailing `next_nap()` prompts after `You are awake.`
- Distinguishing `os.path.exists(g)` when `not os.path.isdir(g)` prevents a false `"does not exist"` warning when `$MEMORY_DIR` points at a regular file.

### Process
- Preflight with a different model family (`claude-opus-5-5-high`) paid for itself twice before Build by catching the cascading `forget` repair trap and the un-napped global fixture trap in scratch-store probes.
- Adding a `follow_wake()` agent-contract loop helper turned multi-step pagination checks into a reusable behavioral oracle rather than brittle single-step string checks.

### Million-Dollar Question

If two-store wake had been foundational from the start, `cmd_wake` would separate rendering a store's cover lines as of `T` from printing/paginating, allowing `wake_both` to decide cleanly whether to paginate per-store or emit a single cursor across both stores without mutating module globals (`ME`, `SCOPE_GLOBAL`, `KNOBS`). Given this fork's constraint to stay a minimal diff from upstream single-file `memo`, adding `both=False` and `memo wake global <part> <T>` is the cleanest solution.

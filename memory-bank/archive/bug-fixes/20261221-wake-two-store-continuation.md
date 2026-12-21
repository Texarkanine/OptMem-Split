---
task_id: wake-two-store-continuation
complexity_level: 2
date: 2026-12-21
status: completed
---

# TASK ARCHIVE: Wake Two-Store Continuation and Missing MEMORY_DIR Warning

## SUMMARY

Addressed Items 1, 2, and 3 from CodeRabbit [review 6401835208](https://github.com/Texarkanine/OptMem-Split/pull/7#pullrequestreview-6401835208) on [PR #7](https://github.com/Texarkanine/OptMem-Split/pull/7) (`txrk9.multi-store-filing`, build commit `6c9b3d4`). Bare `memo wake` now continues paginated global reads into project memory via `memo wake global <part> <T>`, skips repeating global memory or missing-global notices on project pagination (`memo wake <part> <T>`), retries blocking global compression refusals with bare `memo wake`, and warns concisely and accurately when an explicitly configured `$MEMORY_DIR` is missing without ordering `memo init`. Item 4 (`CMD = "memo"`) remained dismissed.

## REQUIREMENTS

- **Global pagination continuation in bare `wake` ([issue #6](https://github.com/Texarkanine/OptMem-Split/issues/6)):** Following printed continuation orders from bare `wake` when global memory spans multiple parts must finish global memory and read project memory before printing `You are awake.`; explicit `memo wake --global [part [T]]` must stay global-only.
- **Global blocking compression refusal during bare `wake`:** Keep `--global` on the printed `nap` order while telling the agent to retry with bare `memo wake` (not `memo --global wake`); explicit `memo wake --global` keeps retrying with `memo --global wake`.
- **Missing explicitly-set `$MEMORY_DIR` warning during bare `wake`:** Keep bare `wake`'s soft-failure behavior (exit 0, project wakes, nothing created at `$MEMORY_DIR`, `--global` commands still hard-fail in `store()`), while printing a concise, strictly accurate ratchet-style warning naming `$MEMORY_DIR` and the folded path (`pretty(g)`) without instructing the agent to run `memo init`. Unset `$MEMORY_DIR` preserves the fresh-user message.
- **Tests and docs:** Cover all behaviors and edge cases via TDD in `test.py` and reconcile `memory-bank/systemPatterns.md`.

## IMPLEMENTATION

- `memo`:
  - Extended `cmd_wake(d, args, tail=True, both=False)` with `w = CMD if both else wake_cmd()` for retry/usage/error commands and `cont = ("%s wake global" % CMD) if (both and SCOPE_GLOBAL) else ("%s wake" % w)` for pagination footers, keeping `--global`/`--here` on `note`/`nap`/`forget` and keeping explicit `wake --global` unchanged.
  - Updated `wake_both(args)` to validate arguments upfront before touching disk (`usage: memo wake [part [T]]`), continue global pagination via `memo wake global <part> <T>` into project memory, skip the global phase on numeric project continuation `memo wake <part> <T>`, and emit a two-line warning (`Warning: MEMORY_DIR (<pretty path>) <reason>; global memory was not loaded.` / `Tell the user so they can fix MEMORY_DIR (do not run \`memo init\` unasked).`) distinguishing `does not exist` vs. `is not a directory` via `os.path.exists(g)` when `$MEMORY_DIR` is set and missing. Top-level usage line (`memo:5`) remained unchanged because `global` is a printed-only continuation token.
- `test.py`:
  - Updated `test_store_routing()` for non-existent and regular-file `$MEMORY_DIR` warnings, repaired `proj_store` completely (`forget` + re-nap `0-1`, `2-3`, `0-3`, clear `WAKE_LINES=`) after `bw_blank` in `test_wake_and_printed_commands()`, updated `test_wake_and_printed_commands()` to verify `memo wake global 2 <T>` reaches project and `memo wake 2 <T>` omits `== Global memory:`, and added `test_wake_two_store_continuation()` with a `follow_wake()` subprocess loop helper.
- `memory-bank/systemPatterns.md`:
  - Rewrote lines 11 and 17 in place to document bare `wake` missing-`$MEMORY_DIR` warning, `memo wake global <part> <T>` continuation, project pagination non-repetition, and bare `memo wake` retry on global blocking refusals.

## TESTING

- Followed strict TDD (stub tests, stub interface, failing red run confirming all targeted assertions failed, then green implementation).
- Verified with `python3 -m py_compile memo test.py` and full `python3 test.py` (`109529 passed, 0 failed`).
- Preflight (`claude-opus-5-5-high`) caught two test/plan issues prior to Build and passed (`PASS WITH ADVISORY`) on revision 2.
- Semantic QA (`claude-opus-5-5-high`) passed on the first run (`PASS`, `109529 passed, 0 failed`) with two minor non-blocking advisories (repeated argument validation between `wake_both()` and `cmd_wake()`, and a dense sentence in `systemPatterns.md`).

## LESSONS LEARNED

- `pretty(p)` folds against the active `HOME` environment variable; inside `test.py`, `invoke()` swaps `HOME` to the fixture's `base`, so assertions evaluated after `invoke()` returns must match the folded `~/...` string rather than calling `cli.pretty(path)` under `TEST_HOME`.
- Any test asserting `stdout.rstrip().endswith("You are awake.")` requires zero pending compressions on whichever store is read last, because `cmd_wake()` prints trailing `next_nap()` prompts after `You are awake.`
- Distinguishing `os.path.exists(g)` when `not os.path.isdir(g)` prevents falsely reporting `"does not exist"` when `$MEMORY_DIR` points at a regular file.

## PROCESS IMPROVEMENTS

- Running Preflight with a different model family (`claude-opus-5-5-high`) caught the cascading `forget` 3-summary repair trap and the un-napped global fixture trap in scratch-store probes before any production code was written.
- Adding a `follow_wake()` agent-contract loop helper turned multi-step pagination checks into a reusable end-to-end oracle rather than brittle single-step string checks.

## TECHNICAL IMPROVEMENTS

- If two-store wake had been foundational from the start, `cmd_wake` would separate rendering a store's cover lines as of `T` from printing/paginating so `wake_both` could paginate without mutating module globals (`ME`, `SCOPE_GLOBAL`, `KNOBS`). Given this fork's minimal-diff constraint from upstream single-file `memo`, `both=False` and `memo wake global <part> <T>` is the cleanest design.

## NEXT STEPS

Push `txrk9.multi-store-filing` to update [PR #7](https://github.com/Texarkanine/OptMem-Split/pull/7) and await final review / merge.

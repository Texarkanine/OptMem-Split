# Task: Wake Two-Store Continuation and Missing MEMORY_DIR Warning

* Task ID: wake-two-store-continuation
* Complexity: Level 2
* Type: simple enhancement / bug fix

Fix three findings from CodeRabbit [review 6401835208](https://github.com/Texarkanine/OptMem-Split/pull/7#pullrequestreview-6401835208) on [PR #7](https://github.com/Texarkanine/OptMem-Split/pull/7) (`txrk9.multi-store-filing`):
1. Bare `memo wake` with a paginated global store ([issue #6](https://github.com/Texarkanine/OptMem-Split/issues/6)) continues through `memo wake global <part> <T>` and then reads project memory before printing `You are awake.`, while `memo wake <part> <T>` continues project pagination without repeating global memory, and explicit `memo wake --global [part [T]]` stays global-only.
2. Bare `memo wake` blocked by a missing global cover summary prints `memo --global nap …` and `then run memo wake again.` (returning to two-store startup), while explicit `memo wake --global` keeps `then run memo --global wake again.`
3. Bare `memo wake` with an explicitly set missing `$MEMORY_DIR` keeps its soft-failure behavior (exit 0, project wakes, nothing created at `$MEMORY_DIR`, `--global` still hard-fails) and prints a concise, strictly accurate ratchet-style warning naming `$MEMORY_DIR` and the folded path (`pretty(g)`), distinguishing non-existent vs. non-directory, and instructing the agent to tell the user rather than running `memo init` unasked. Unset `$MEMORY_DIR` keeps the fresh-user message unchanged.

## Test Plan (TDD)

### Behaviors to Verify

- **Global pagination in bare `wake` reaches project (2 parts):** Global has 4 records with `PART_LINES=2`, project has notes → `memo wake` prints global part 1 and `Not awake yet. Run: memo wake global 2 4` (no project header, no `You are awake.`); running the printed order prints global part 2, `== Project memory: … ==`, project notes, and ends with `You are awake.`
- **Multi-page global pagination (3 parts) chains cleanly:** Global has 6 records with `PART_LINES=2`, project has a note → `memo wake` → `memo wake global 2 6` → `memo wake global 3 6`; parts 1 and 2 omit project header and `You are awake.`; part 3 prints global part 3, project note, and `You are awake.`
- **Both global and project paginate:** Global has 4 records (`PART_LINES=2`) and project has 4 records (`PART_LINES=2`) → `memo wake` offers `memo wake global 2 4` → running it prints global part 2 + project part 1 and offers `memo wake 2 4` → running `memo wake 2 4` prints project part 2 without repeating `== Global memory:` and ends with `You are awake.`
- **Project-only pagination does not repeat global:** Global has 1 part, project has 2 parts → `memo wake` prints global + project part 1 + `Not awake yet. Run: memo wake 2 <Tp>` → `memo wake 2 <Tp>` prints project part 2 without repeating `== Global memory:` and ends with `You are awake.`
- **Global pagination snapshot stability:** Global note added between `memo wake` and `memo wake global 2 4` → continuation renders global as of `T=4` without shifting part boundaries, then reads project.
- **Explicit `wake --global` stays global-only:** Multi-part global with `memo wake --global` → prints `Not awake yet. Run: memo --global wake 2 4`; following it ends with `You are awake.` and never includes project header or project notes.
- **Global blocking compression refusal during bare `wake`:** Global has `WAKE_LINES=2`, 4 memories, summary `0-1` forgotten, project has a note → `memo wake` exits 1, prints `memo --global nap 0-1 …` and `then run memo wake again.` (not `memo --global wake`), omits project header; after running the printed `nap` and running bare `memo wake`, both global and project memory print and end with `You are awake.`
- **Global blocking compression refusal during explicit `wake --global`:** Same global state with `memo wake --global` → exits 1, prints `memo --global nap 0-1 …` and `then run memo --global wake again.`
- **Invalid bare `wake` continuation args (edge cases):** `memo wake global`, `memo wake global abc`, `memo wake foo`, `memo wake global 99 4`, `memo wake global 2 99`, `memo wake --global global 2 4` → exit 1, print valid `usage:` or `Run: memo wake` (or `Run: memo --global wake`), and usage errors create no project store in a fresh repo.
- **Missing explicitly-set `$MEMORY_DIR` (non-existent path) during bare `wake`:** `$MEMORY_DIR` set to a non-existent path → `memo wake` exits 0, creates nothing at `$MEMORY_DIR`, prints `Warning: MEMORY_DIR (<pretty path>) does not exist; global memory was not loaded.` and `Tell the user so they can fix MEMORY_DIR (do not run \`memo init\` unasked).`, does NOT print `No global memory yet` or `To create one, run: memo init`, wakes project, and ends with `You are awake.`
- **Missing explicitly-set `$MEMORY_DIR` (regular file, not a directory) during bare `wake`:** `$MEMORY_DIR` set to an existing regular file → `memo wake` exits 0, stdout prints `Warning: MEMORY_DIR (<pretty path>) is not a directory; global memory was not loaded.` (never falsely says `does not exist`), wakes project, and ends with `You are awake.`
- **Unset `$MEMORY_DIR` with missing `~/.optmem/memory` (regression guard):** `memo wake` exits 0, prints `No global memory yet; only this project will be remembered.` and `To create one, run: memo init`, wakes project, and ends with `You are awake.`

### Test Infrastructure

- Framework: standalone Python 3 assertion script (`test.py`) using `check()`, `invoke()`, and `subprocess.run()` with `PATH_WITH_MEMO`
- Test location: `test.py` at repository root (`python3 test.py`)
- Conventions: grouped test functions (`test_*()`) called directly at module bottom (`test.py:1475-1479`), isolated temp dirs cleaned up in `finally:`, automatic `check_printed_commands()` invariant check on every `invoke()` call
- New test files: none

## Implementation Plan

### 1. Bare `wake` continuation, global refusal retry, and missing `$MEMORY_DIR` warning — executable

- Files: `memo`, `test.py`

1. Stub tests:
   - Add empty stub function `test_wake_two_store_continuation()` in `test.py` (with docstring describing the multi-part global continuation, dual pagination, snapshot pinning, explicit `--global` isolation, global blocking refusal retry, invalid continuation args, and set-vs-unset missing `$MEMORY_DIR` cases) and call it alongside `test_wake_and_printed_commands()` at `test.py:1478`.
2. Stub interface:
   - Update `cmd_wake(d, args, tail=True, both=False)` signature and docstring in `memo` (keeping default `both=False` and existing behavior untouched before running red).
3. Write tests and run red:
   - Update `test_store_routing()` (`test.py:1157-1162`) to assert the new `Warning: MEMORY_DIR (...) does not exist` ratchet warning (no `No global memory yet` / `To create one, run: memo init`) and add the regular-file `$MEMORY_DIR` check.
   - Update `test_wake_and_printed_commands()` (`test.py:1388-1407`): repair `proj_store` after the blank-summary test (`forget` + `nap` `0-1`, reset `WAKE_LINES=`), assert `pw2` does not repeat `== Global memory:`, and assert `gw1` prints `memo wake global 2 <T>` whose execution reaches `== Project memory:` and ends with `You are awake.`
   - Implement all assertions in `test_wake_two_store_continuation()` in `test.py`.
   - Run `python3 test.py` and confirm the new/updated tests fail as expected.
4. Write code and run green:
   - In `memo` `cmd_wake(d, args, tail=True, both=False)`: compute `w = CMD if both else wake_cmd()` for retry/usage/error commands (`memo wake` inside `wake_both`, `memo --global wake` for explicit `wake --global`) and `cont = ("%s wake global" % CMD) if (both and SCOPE_GLOBAL) else ("%s wake" % w)` for the `Not awake yet. Run: %s %d %d` footer.
   - In `memo` `wake_both(args)`: parse and validate `args` upfront (`[]`, `["global", part[, T]]`, or `[part[, T]]`) before touching disk; pass `g_args` to `cmd_wake(g, g_args, tail=False, both=True)` when `read_global` is true; skip global when continuing project pagination (`p_args`); pass `both=True` to project `cmd_wake(d, p_args, both=True)`; emit the concise ratchet-style `Warning: MEMORY_DIR (...) <reason>; global memory was not loaded.` message when `os.environ.get("MEMORY_DIR")` is set and `not os.path.isdir(g)`, preserving the fresh-user message when `MEMORY_DIR` is unset; update `wake_both`'s docstring.
   - Run `python3 test.py` and confirm the full suite passes with zero failures.

### 2. Reconcile architecture documentation — prose/policy

- Files: `memory-bank/systemPatterns.md`
- No tests: prose/policy artifact

1. Update `memory-bank/systemPatterns.md` to accurately reflect that `--global` commands fail on a missing global store without creating it, whereas bare `wake` still loads project memory — inviting `memo init` when `$MEMORY_DIR` is unset and warning concisely (without ordering `memo init`) when `$MEMORY_DIR` is explicitly set and missing.
2. Note in `memory-bank/systemPatterns.md` that bare `wake` global pagination continues via `memo wake global <part> <T>` before reading project memory, and global blocking refusals during bare `wake` retry with bare `memo wake`.

## Technology Validation

No new technology - validation not required.

## Dependencies

- Existing `memo` CLI and `test.py` suite (Python 3 stdlib + git on PATH).

## Challenges & Mitigations

- **Stale corrupted `proj_store` in `test_wake_and_printed_commands()` (`test.py:1384-1396`):** The blank-summary test corrupts `proj_store/TREE/2` and leaves `WAKE_LINES=2` set on `--here`, which previously went unnoticed because `gw2` ran `--global wake 2 <T>` and skipped project. Mitigation: repair `proj_store` (`forget` + `nap`, clear `WAKE_LINES=`) right after the blank-summary check, and isolate new multi-store continuation tests in `test_wake_two_store_continuation()`.
- **`check_printed_commands()` regex scanning (`test.py:138`):** Every line printed by `invoke()` matching `Run: `, `usage: `, `To create one, run: `, `Record the first with: `, or `then run ` is parsed as a runnable `memo` command. Mitigation: ensure the missing-`$MEMORY_DIR` warning contains none of those prefix triggers and `memo wake global <k> <T>` satisfies `sub == "wake"` with `not has_here`.
- **Inaccurate message when `$MEMORY_DIR` is a regular file:** `os.path.isdir(g)` is `False` for both non-existent paths and regular files. Mitigation: branch the reason phrase on `os.path.exists(g)` (`"is not a directory"` vs `"does not exist"`).

## Pre-Mortem

- **Global pagination test trips on leftover corrupted `proj_store` from earlier in the same function:** Already covered by Challenge 1 (explicitly repair `proj_store` after `bw_blank` and isolate new continuation tests).
- **Agent prompt obedience causes an agent to run `memo init` despite warning:** Mitigated by naming `$MEMORY_DIR` and the missing path and explicitly stating `(do not run \`memo init\` unasked)` without using `To create one, run:` / `Run:` command prefixes.
- **In-process tests pass while printed continuations break under real shell/PATH execution:** Mitigated by executing printed `Not awake yet. Run: ...` orders via `subprocess.run(..., shell=True, env=bare_env)` with `PATH_WITH_MEMO` in both `test_wake_and_printed_commands()` and `test_wake_two_store_continuation()`.
- **Invalid `memo wake <bad>` arguments accidentally auto-create a project store before failing:** Mitigated by validating `args` in `wake_both()` before calling `store()`, and adding an explicit test checking no project store is created on bad usage args.

## Status

- [x] Initialization complete
- [x] Test planning complete (TDD)
- [x] Implementation plan complete
- [x] Technology validation complete
- [x] Pre-Mortem complete
- [ ] Preflight
- [ ] Build
- [ ] QA

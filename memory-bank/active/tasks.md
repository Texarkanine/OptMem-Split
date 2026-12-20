# Task: Wake Two-Store Continuation and Missing MEMORY_DIR Warning

* Task ID: wake-two-store-continuation
* Complexity: Level 2
* Type: simple enhancement / bug fix

Fix three findings from CodeRabbit [review 6401835208](https://github.com/Texarkanine/OptMem-Split/pull/7#pullrequestreview-6401835208) on [PR #7](https://github.com/Texarkanine/OptMem-Split/pull/7) (`txrk9.multi-store-filing`):
1. Bare `memo wake` with a paginated global store ([issue #6](https://github.com/Texarkanine/OptMem-Split/issues/6)) continues through `memo wake global <part> <T>` and then reads project memory before printing `You are awake.`, while `memo wake <part> <T>` continues project pagination without repeating global memory, and explicit `memo wake --global [part [T]]` stays global-only.
2. Bare `memo wake` blocked by a missing global cover summary prints `memo --global nap …` and `then run memo wake again.` (returning to two-store startup), while explicit `memo wake --global` keeps `then run memo --global wake again.`
3. Bare `memo wake` with an explicitly set missing `$MEMORY_DIR` keeps its soft-failure behavior (exit 0, project wakes, nothing created at `$MEMORY_DIR`, `--global` still hard-fails) and prints a concise, strictly accurate ratchet-style warning naming `$MEMORY_DIR` and the folded path (`pretty(g)`), distinguishing non-existent vs. non-directory, and instructing the agent to tell the user rather than running `memo init` unasked. Unset `$MEMORY_DIR` keeps the fresh-user message unchanged.

### Explicit Design Decisions (Preflight-resolved)

- **Usage docstring & error text:** `memo wake global <part> <T>` is an internal printed-only continuation token, so the user-facing usage line in `memo:5` stays `{memo} wake [--global] [part [T]]`, while `wake_both`'s docstring documents the continuation forms. Invalid bare-`wake` arguments in `wake_both()` print exact stderr `usage: memo wake [part [T]]` (via `die("usage: %s wake [part [T]]" % CMD)`) and exit 1 before touching disk.
- **Global continuation header:** `memo wake global <k> <T>` prints the `== Global memory: what is true in every project ==` header on continuation parts (consistent with `== Project memory: <path> ==` printing on project continuation parts `memo wake <k> <T>`).
- **Project continuation warning suppression & `memo wake <part> [T]` semantics:** Any numeric `memo wake <part> [T]` is the project-pagination continuation form and skips the global phase (`read_global = False`), so neither global memory nor a missing-`$MEMORY_DIR`/fresh-user notice is repeated on project page 2+. Bare `memo wake` (no arguments) is the two-store entry point.
- **`memo wake global <k> <T>` with missing global store:** Falls through the missing-global branch in `wake_both()`, prints the appropriate missing-`$MEMORY_DIR` warning or fresh-user notice, creates nothing at `g`, and wakes project memory from part 1.
- **Per-store pagination kept over unified two-store document:** Preserves independent per-store `PART_LINES`/`PART_CHARS` configs, preserves `memo wake 2 <T>`, avoids gathering dual-store trailing naps, and honors minimal diff from upstream.

## Test Plan (TDD)

### Behaviors to Verify

- **Global pagination in bare `wake` reaches project (2 parts):** Global has 4 records with `PART_LINES=2`, project has fully napped notes (0 pending naps) → `memo wake` prints global part 1 and `Not awake yet. Run: memo wake global 2 4` (no project header, no `You are awake.`); running the printed order prints `== Global memory: what is true in every project ==`, global part 2, `== Project memory: … ==`, project notes, and ends with `You are awake.`
- **Multi-page global pagination (3 parts) chains cleanly:** Global has 6 records with `PART_LINES=2`, project has 1 note (0 pending naps) → `memo wake` → `memo wake global 2 6` → `memo wake global 3 6`; parts 1 and 2 include `== Global memory:` and omit project header and `You are awake.`; part 3 prints `== Global memory:`, global part 3, `== Project memory:`, project note, and ends with `You are awake.`
- **Both global and project paginate:** Global has 4 records (`PART_LINES=2`) and project has 4 fully napped records (`PART_LINES=2`) → `memo wake` offers `memo wake global 2 4` → running it prints global part 2 + project part 1 and offers `memo wake 2 4` → running `memo wake 2 4` prints `== Project memory:` and project part 2 without repeating `== Global memory:` and ends with `You are awake.`
- **Project-only pagination does not repeat global or missing-global notices:**
  - With live global + 2-part project: `memo wake` prints global + project part 1 + `Not awake yet. Run: memo wake 2 <Tp>` → `memo wake 2 <Tp>` prints project part 2 without repeating `== Global memory:` and ends with `You are awake.`
  - With missing `$MEMORY_DIR` + 2-part project: `memo wake` prints the `Warning: MEMORY_DIR` notice + project part 1 → `memo wake 2 <Tp>` suppresses the warning and prints only project part 2 + `You are awake.`
- **Global pagination snapshot stability:** Global note added between `memo wake` and `memo wake global 2 4` → continuation renders global as of `T=4` without shifting part boundaries, then reads project.
- **Explicit `wake --global` stays global-only:** Multi-part global (4 fully napped records, 0 pending naps, `PART_LINES=2`) with `memo wake --global` → prints `Not awake yet. Run: memo --global wake 2 4`; following it ends with `You are awake.` and never includes project header or project notes.
- **Global blocking compression refusal during bare `wake`:** Global has `WAKE_LINES=2`, 4 memories, summary `0-1` forgotten, project has 1 note → `memo wake` exits 1, prints `memo --global nap 0-1 …` and `then run memo wake again.` (not `memo --global wake`), omits project header; after running the printed `nap`s (0-1, 2-3, 0-3) and running bare `memo wake`, both global and project memory print and end with `You are awake.`
- **Global blocking compression refusal during explicit `wake --global`:** Same global state with `memo wake --global` → exits 1, prints `memo --global nap 0-1 …` and `then run memo --global wake again.`
- **Invalid bare `wake` continuation args (edge cases):**
  - `memo wake global`, `memo wake global abc`, `memo wake foo` → exit 1, stderr contains exact `usage: memo wake [part [T]]`, and no project store is created in a fresh repo.
  - `memo wake global 99 4`, `memo wake global 2 99` → exit 1, stderr contains `Run: memo wake` (not `--global`).
  - `memo wake --global global 2 4` → exit 1, stderr contains `usage: memo --global wake [part [T]]`.
- **`memo wake global 2 4` when global store is missing:** With `$MEMORY_DIR` set to a missing path → exits 0, creates nothing at `$MEMORY_DIR`, prints `Warning: MEMORY_DIR (<pretty path>) does not exist; global memory was not loaded.`, wakes project memory from part 1, and ends with `You are awake.`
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
   - Add empty stub function `test_wake_two_store_continuation()` in `test.py` (with docstring covering multi-part global continuation, dual pagination, warning suppression on project continuation, snapshot pinning, explicit `--global` isolation, global blocking refusal retry, invalid continuation args, `memo wake global` with missing global, and set-vs-unset missing `$MEMORY_DIR` cases) and call it alongside `test_wake_and_printed_commands()` at `test.py:1478`.
2. Stub interface:
   - Update `cmd_wake(d, args, tail=True, both=False)` signature and docstring in `memo` (keeping default `both=False` and existing behavior untouched before running red).
3. Write tests and run red:
   - Update `test_store_routing()` (`test.py:1157-1162`) to assert the new `Warning: MEMORY_DIR (...) does not exist` ratchet warning (no `No global memory yet` / `To create one, run: memo init`) and add the regular-file `$MEMORY_DIR` check (`is not a directory`).
   - Update `test_wake_and_printed_commands()` (`test.py:1352-1407`):
     - Assert `pw2` does not repeat `== Global memory:`.
     - After `bw_blank` (`test.py:1388`), repair `proj_store` completely: `forget --here 0-1`, then re-nap all three dropped summaries (`nap --here 0-1 "p01"`, `nap --here 2-3 "p23"`, `nap --here 0-3 "all p"`), then `config --here WAKE_LINES=` so 0 naps remain pending.
     - Update the global pagination check (`test.py:1390-1407`) to expect `memo wake global 2 <T>` and verify executing it prints `== Global memory:`, `== Project memory:`, and ends with `You are awake.`
   - Implement all assertions in `test_wake_two_store_continuation()` in `test.py`, including a small `follow_wake()` helper that loops printed `Not awake yet. Run: …` orders via `subprocess.run(..., shell=True, env=bare_env)` until `You are awake.` appears (bounded loop), verifying every record appears once without skipping/repeating a store. Keep the last store read in every fixture asserting `endswith("You are awake.")` free of pending naps (single-note or fully napped: e.g. `0-1`, `2-3`, `0-3` for 4-note stores, plus `4-5` for 6-note stores).
   - Run `python3 test.py` and confirm the new/updated tests fail as expected.
4. Write code and run green:
   - In `memo` `cmd_wake(d, args, tail=True, both=False)`: compute `w = CMD if both else wake_cmd()` for retry/usage/error commands (`memo wake` inside `wake_both`, `memo --global wake` for explicit `wake --global`) and `cont = ("%s wake global" % CMD) if (both and SCOPE_GLOBAL) else ("%s wake" % w)` for the `Not awake yet. Run: %s %d %d` footer.
   - In `memo` `wake_both(args)`: parse and validate `args` upfront (`[]`, `["global", part[, T]]`, or `[part[, T]]`, dying with `usage: memo wake [part [T]]` before touching disk on invalid args); pass `g_args` to `cmd_wake(g, g_args, tail=False, both=True)` when `read_global` is true; skip global (and missing-global notices) when continuing project pagination (`p_args`); pass `both=True` to project `cmd_wake(d, p_args, both=True)`; emit the concise ratchet-style `Warning: MEMORY_DIR (<pretty path>) <reason>; global memory was not loaded.\nTell the user so they can fix MEMORY_DIR (do not run \`memo init\` unasked).\n` message when `os.environ.get("MEMORY_DIR")` is set and `not os.path.isdir(g)` (with `reason = "is not a directory" if os.path.exists(g) else "does not exist"`), preserving the fresh-user message when `MEMORY_DIR` is unset; update `wake_both`'s docstring (leaving `memo:5` top-level usage line unchanged since `global` is a printed-only continuation token).
   - Run `python3 test.py` and confirm the full suite passes with zero failures.

### 2. Reconcile architecture documentation — prose/policy

- Files: `memory-bank/systemPatterns.md`
- No tests: prose/policy artifact

1. Update `memory-bank/systemPatterns.md` to accurately reflect that `--global` commands fail on a missing global store without creating it, whereas bare `wake` still loads project memory — inviting `memo init` when `$MEMORY_DIR` is unset and warning concisely (without ordering `memo init`) when `$MEMORY_DIR` is explicitly set and missing.
2. Note in `memory-bank/systemPatterns.md` that bare `wake` global pagination continues via `memo wake global <part> <T>` before reading project memory (and project pagination `memo wake <part> <T>` skips repeating global), and global blocking refusals during bare `wake` retry with bare `memo wake`.

## Technology Validation

No new technology - validation not required.

## Dependencies

- Existing `memo` CLI and `test.py` suite (Python 3 stdlib + git on PATH).

## Challenges & Mitigations

- **Stale corrupted `proj_store` in `test_wake_and_printed_commands()` (`test.py:1384-1396`):** The blank-summary test corrupts `proj_store/TREE/2` and leaves `WAKE_LINES=2` set on `--here`, and `forget --here 0-1` drops 3 summaries (`0-1`, `2-3`, `0-3`). Mitigation: after `bw_blank`, run `forget --here 0-1`, re-nap `0-1`, `2-3`, and `0-3`, and clear `WAKE_LINES=`; also ensure the last store read in every new test fixture asserting `endswith("You are awake.")` (including global in explicit `wake --global`) has 0 pending naps.
- **`check_printed_commands()` regex scanning (`test.py:138`):** Every line printed by `invoke()` matching `Run: `, `usage: `, `To create one, run: `, `Record the first with: `, or `then run ` is parsed as a runnable `memo` command. Mitigation: ensure the missing-`$MEMORY_DIR` warning contains none of those prefix triggers and `memo wake global <k> <T>` satisfies `sub == "wake"` with `not has_here`.
- **Inaccurate message when `$MEMORY_DIR` is a regular file:** `os.path.isdir(g)` is `False` for both non-existent paths and regular files. Mitigation: branch the reason phrase on `os.path.exists(g)` (`"is not a directory"` vs `"does not exist"`).

## Pre-Mortem

- **Global pagination test trips on leftover corrupted `proj_store` or pending naps after `forget`:** Already covered by Challenge 1 (re-nap all 3 summaries `0-1`, `2-3`, `0-3` after `forget --here 0-1` and keep new fixtures nap-free).
- **Agent prompt obedience causes an agent to run `memo init` despite warning:** Mitigated by naming `$MEMORY_DIR` and the missing path and explicitly stating `(do not run \`memo init\` unasked)` without using `To create one, run:` / `Run:` command prefixes.
- **In-process tests pass while printed continuations break under real shell/PATH execution:** Mitigated by executing printed `Not awake yet. Run: ...` orders via `subprocess.run(..., shell=True, env=bare_env)` with `PATH_WITH_MEMO` in both `test_wake_and_printed_commands()` and `test_wake_two_store_continuation()`.
- **Invalid `memo wake <bad>` arguments accidentally auto-create a project store before failing:** Mitigated by validating `args` in `wake_both()` before calling `store()`, with exact `usage: memo wake [part [T]]` assertions and directory non-existence checks.

## Status

- [x] Initialization complete
- [x] Test planning complete (TDD)
- [x] Implementation plan complete
- [x] Technology validation complete
- [x] Pre-Mortem complete
- [x] Preflight
- [x] Build
- [x] QA

## QA Results

**Result:** PASS (advisories only). Full suite: `109529 passed, 0 failed`.

- Advisory (DRY, minor): `wake_both()` validates arguments in two near-identical branches, and `cmd_wake()` validates them again. The behavior is correct and the plan required upfront validation; one combined check would be tighter.
- Advisory (documentation, minor): the `systemPatterns.md` "Prompt prints runnable commands" paragraph is now one dense sentence. It is accurate and rewritten in place.
- No completeness, regression, integrity, KISS, or YAGNI issues. Every requirement and acceptance criterion is implemented and covered by tests that check behavior.

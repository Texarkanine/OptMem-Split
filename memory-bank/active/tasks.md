# Task: slobac-branch-remediation (command token and Windows home)

* Task ID: slobac-branch-remediation
* Complexity: Level 2
* Type: simple enhancement (rework)

Printed orders name the command `memo`. `test.py` keeps `USERPROFILE` equal to the temporary `HOME` it is using. Wake paging is unchanged.

## Test Plan (TDD)

### Behaviors to Verify

- **Usage names `memo`**: `memo --help` → stdout uses `memo` as the command token and does not contain the script path `pretty(MEMO)`.
- **Setup block names `memo`**: `init` → stdout contains `memo wake` and `memo note --here`, and does not contain the script path.
- **Empty wake hints**: bare `wake` with an initialized empty global store and an empty project → the hint lines are `memo --global note "<one line>"` and `memo --here note "<one line>"`.
- **Printed order runs from `PATH`**: a `note --here` that prints a nap order → the order's first token is `memo`, and the order runs when a directory containing an executable named `memo` is on `PATH`. It is not required to run when `PATH` is only `/usr/bin:/bin`.
- **Scope flags stay**: a printed `note`/`nap`/`recall`/`zoom`/`forget`/`config`/`import` still has exactly one of `--here` or `--global`. A printed `wake` still has no `--here`. `wake --here` still fails and names `` `memo wake` `` and `` `memo wake --global` ``.
- **Paging unchanged**: a paginated bare wake still prints `memo wake <k> <T>` for the project half and `memo --global wake <k> <T>` for the global half, and still returns before the project memory when the global half is unfinished.
- **`invoke` home pair**: `invoke` with `HOME` set to a temp directory → during `cli.main`, `USERPROFILE` equals that `HOME`; after return, `USERPROFILE` is the previous value.
- **Startup home pair**: after `test.py` sets its temp home → `USERPROFILE` equals `HOME`.
- **Subprocess home pair**: the fresh-user `init` subprocess, whose env sets `HOME` to its own temp directory → creates `HOME/.optmem/memory/config` (on Windows this is the check that already fails when `USERPROFILE` points somewhere else).

### Test Infrastructure

- Framework: `python3 test.py` (`check()`, top-level assertions, and the five branch-added functions).
- Test location: `test.py` at the repository root.
- Conventions: no new test module. Change the existing printed-command assertions and add one spy around `invoke`.
- New test files: none.

## Implementation Plan

### 1. Command token is `memo` — executable

- Files: `memo`, `test.py`

1. Stub tests: point the existing printed-command assertions at the word `memo`. In `check_printed_commands`, expect `tokens[0] == "memo"`. Provision one temp directory containing the script as `memo` (mode `0o755`) and `memo.cmd` whose body is `@"<sys.executable>" "%~dp0memo" %*` (the leading `@` stops `cmd.exe` from echoing the line). Prepend that directory to the existing `PATH` with `os.pathsep` so `git` and `python3` stay resolvable, and use that `PATH` for both the fresh-user `bare` env (`test.py` around line 262) and `bare_env` in `test_wake_and_printed_commands` (around line 1265, including the five `shell=True` runs and the docstring around line 1233). Assert the printed nap order starts with `memo `. In `test_wake_and_printed_commands`, expect `` `memo wake` `` and `` `memo wake --global` ``, and expect the empty-wake checks to contain `memo --global note` and `memo --here note`. In `test_store_routing` (around line 1219), expect `usage: memo --global zoom <lo>-<hi>`. Assert `--help` stdout contains `memo wake`, and `init` stdout contains `memo wake` and `memo note --here`. Neither contains `cli.pretty(MEMO)`.
2. Stub interface: no new production function. The token is the existing `ME` string.
3. Write tests and run red: `python3 test.py` fails because `ME` is still `pretty(__file__)`.
4. Write code and run green: set `ME` and `wake_cmd()` from the literal `memo`, including `main()`'s reset and the `init` / missing-global `init` hint. Format `__doc__` and `TEMPLATE` with `memo`. Replace the comment above `ME` so it states that setup puts `memo` on `PATH`. Leave `pretty()` on store paths. Leave `wake_both`'s early return and both paging footers' control flow as they are. Re-run `python3 test.py`.

### 2. `USERPROFILE` follows the temp `HOME` — executable

- Files: `test.py`

1. Stub tests: a spy wrapped around `cli.main` inside one `invoke(["-h"], env=...)` call. Assert `USERPROFILE` equals the env's `HOME` during the call and equals `TEST_HOME` after it. Assert `os.environ["USERPROFILE"] == TEST_HOME` at startup.
2. Stub interface: none. `invoke`'s signature stays `(args, env=None, cwd=None)`.
3. Write tests and run red: the spy fails because `invoke` does not set `USERPROFILE`.
4. Write code and run green: at startup set `USERPROFILE` to `TEST_HOME`. In `invoke`, save and restore `USERPROFILE` with the other env keys. When `env` contains `HOME`, set `USERPROFILE` to that `HOME`. When it does not, set `USERPROFILE` to `TEST_HOME` instead of popping it, so Windows cannot fall back to `HOMEDRIVE` and `HOMEPATH`. Set `fresh["USERPROFILE"]` to `fresh["HOME"]`, and set `USERPROFILE` on `bare_env`. Re-run `python3 test.py`. Copy `memo`, `test.py`, and `relink-path-stores` to a Windows temp directory and run `C:\Python313\python.exe test.py` with the real `USERPROFILE`. Before and after, `S:\Users\Austin\.optmem` must not exist. Other Windows failures are reported and not fixed in this rework.

### 3. Prompt and pattern docs — prose/policy

- Files: `memory-bank/systemPatterns.md`, `memory-bank/techContext.md`, `README.md`
- No tests: prose/policy artifact

1. In `systemPatterns.md`, replace both sentences that say printed orders use `pretty(__file__)` or that `ME` is the tool path (the opening paragraph and the "Prompt prints runnable commands" paragraph). State that printed orders use the word `memo` plus the scope flag, and that setup puts `memo` on `PATH`. Keep `pretty()` as the way store paths are folded.
2. In `memory-bank/techContext.md`, name `USERPROFILE` next to `HOME` and `XDG_DATA_HOME` in the test-isolation sentence.
3. In `README.md`, change the prompt block so the command is `memo`. Leave the install sentence that the file lands at `~/.optmem/memo` and that `~/.optmem` goes on `PATH`.

### 4. PR #7 body — prose/policy

- Files: none (GitHub PR body on `Texarkanine/OptMem-Split` pull 7)
- No tests: prose/policy artifact

1. Update the PR body so it matches the current head: printed orders use the word `memo`, the test isolation names `USERPROFILE` with `HOME` and `XDG_DATA_HOME`, and the wake text says to read wake to the end rather than the older "do not pipe it through head, tail, or a pager" wording. Remove the minimal-`PATH` and `/tmp/.../memo` transcript claims this rework retires.

## Technology Validation

No new technology - validation not required. Windows Python 3.13 is already at `C:\Python313\python.exe`.

## Dependencies

- Python 3 (`python3 test.py`)
- Windows Python 3.13 for the one validation run
- `git` and `gh` for the PR body

## Challenges & Mitigations

- **A `pretty(__file__)` call left on a printed order**: After the `memo` edit, search `memo` for `pretty(__file__)` and keep only calls that are not a command token. The known command sites are `ME`, `wake_cmd`, `main`, the usage format, `TEMPLATE`, and the missing-global `init` hint.
- **Paging edited by accident**: Do not change the `if not done: return` in `wake_both` or the assertions around `test.py` lines 1341–1357 except where the expected token becomes the word `memo`. The project page stays `memo wake <k> <T>`. The unfinished global page stays `memo --global wake <k> <T>` and still omits the project memory.
- **Windows run turns into a Windows port**: The run checks that the real profile gained no `.optmem` directory. Failures that are not that isolation, and not caused by the new `memo` token, are recorded and left.
- **`cmd` will not run an extensionless `memo`**: The PATH test writes `memo.cmd` beside the executable, starting with `@`, so the printed word `memo` resolves on Windows without a product launcher and without echoing the batch line. Linux executes the file named `memo`. The temp bin is prepended to the existing `PATH`; it does not replace it.
- **No PATH diagnostic in `cmd_init`**: A `shutil.which("memo")` notice at `init` was considered and declined. Setup already says to put `memo` on `PATH`. This rework does not add a new check.
- **Fresh-user subprocess still inherits a different `USERPROFILE`**: `fresh` and `bare_env` set `USERPROFILE` to their own `HOME`. `invoke` does the same for in-process calls.

## Pre-Mortem

- **The token change and the home change land in one edit and a red run cannot tell them apart**: Unit 1 goes green before unit 2's spy is added.
- **README keeps `~/.optmem/memo` inside the prompt after `TEMPLATE` changes**: Unit 3 is a separate step and names that block. The install location sentence stays, so a blanket replace would be wrong.
- **The Windows run writes the real profile because a subprocess env was missed**: The before/after check of `S:\Users\Austin\.optmem` is part of unit 2. `invoke`, `fresh`, and `bare_env` are the three env constructors. Startup sets the pair before `memo` is imported.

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

- Status: PASS
- Findings:
  - KISS: PASS. Centralized `CMD = "memo"` in `memo` and set `ME = CMD`. Prepending a temporary bin containing `memo` and `memo.cmd` to `PATH` in `test.py` avoids complex launcher abstractions.
  - DRY: PASS. Centralized `CMD` and `PATH_WITH_MEMO` reused across all command emission and subprocess execution sites.
  - YAGNI: PASS. Kept surgical changes without speculative abstractions (such as unnecessary `home_env()` helper classes or attempting an out-of-scope Windows port).
  - Completeness: PASS. All 4 planned units (command token `memo`, `USERPROFILE` temp `HOME` pairing, docs sync, and PR #7 body update) are fully implemented and verified.
  - Regression: PASS. Zero test regressions; `python3 test.py` passed all 109,367 checks with 0 failures. Wake paging was preserved intact.
  - Integrity: PASS. No stray debug logs, scaffolding debris, or unmanaged test state. The `invoke` spy in `test.py` restores `cli.main` cleanly in a `finally` block.
  - Documentation: PASS. `systemPatterns.md`, `techContext.md`, and `README.md` are aligned with the new `memo` command token and `USERPROFILE` isolation. PR #7 body is updated on GitHub.
  - Advisory (Pre-existing Windows gaps): The native Windows test run hit known pre-existing non-isolation errors (`os.symlink` privilege WinError 1314, strerror text differences, `chmod 0`), confirming the scope constraint was respected.

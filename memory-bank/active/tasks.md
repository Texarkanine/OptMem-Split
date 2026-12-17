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

1. Stub tests: point the existing printed-command assertions at the word `memo`. In `check_printed_commands`, expect `tokens[0] == "memo"`. In the fresh-user block, stop requiring `PATH=/usr/bin:/bin`; put a temp directory first on `PATH` with an executable named `memo` (the script, mode `0o755`) and a `memo.cmd` next to it whose body is `"<sys.executable>" "%~dp0memo" %*` so Windows `cmd` can resolve the same printed word. Assert the printed nap order starts with `memo `. In `test_wake_and_printed_commands`, expect `` `memo wake` ``, `` `memo wake --global` ``, and `usage: memo --global zoom <lo>-<hi>`. Assert `--help` and `init` stdout contain `memo wake` and do not contain `cli.pretty(MEMO)`.
2. Stub interface: no new production function. The token is the existing `ME` string.
3. Write tests and run red: `python3 test.py` fails because `ME` is still `pretty(__file__)`.
4. Write code and run green: set `ME` and `wake_cmd()` from the literal `memo`, including `main()`'s reset and the `init` / missing-global `init` hint. Format `__doc__` and `TEMPLATE` with `memo`. Replace the comment above `ME` so it states that setup puts `memo` on `PATH`. Leave `pretty()` on store paths. Leave `wake_both`'s early return and both paging footers' control flow as they are. Re-run `python3 test.py`.

### 2. `USERPROFILE` follows the temp `HOME` — executable

- Files: `test.py`

1. Stub tests: a spy wrapped around `cli.main` inside one `invoke(["-h"], env=...)` call. Assert `USERPROFILE` equals the env's `HOME` during the call and equals `TEST_HOME` after it. Assert `os.environ["USERPROFILE"] == TEST_HOME` at startup.
2. Stub interface: none. `invoke`'s signature stays `(args, env=None, cwd=None)`.
3. Write tests and run red: the spy fails because `invoke` does not set `USERPROFILE`.
4. Write code and run green: at startup set `USERPROFILE` to `TEST_HOME`. In `invoke`, save and restore `USERPROFILE` with the other env keys, and when `env` contains `HOME` set `USERPROFILE` to that `HOME`. Set `fresh["USERPROFILE"]` to `fresh["HOME"]`, and set `USERPROFILE` on `bare_env`. Re-run `python3 test.py`. Copy `memo`, `test.py`, and `relink-path-stores` to a Windows temp directory and run `C:\Python313\python.exe test.py` with the real `USERPROFILE`. Before and after, `S:\Users\Austin\.optmem` must not exist. Other Windows failures are reported and not fixed in this rework.

### 3. Prompt and pattern docs — prose/policy

- Files: `memory-bank/systemPatterns.md`, `README.md`
- No tests: prose/policy artifact

1. In `systemPatterns.md`, state that printed orders use the word `memo` plus the scope flag, and that setup puts `memo` on `PATH`. Keep `pretty()` as the way store paths are folded.
2. In `README.md`, change the prompt block so the command is `memo`. Leave the install sentence that the file lands at `~/.optmem/memo` and that `~/.optmem` goes on `PATH`.

### 4. PR #7 body — prose/policy

- Files: none (GitHub PR body on `Texarkanine/OptMem-Split` pull 7)
- No tests: prose/policy artifact

1. If the PR body says printed commands use the script path, update it so it says they use the word `memo`.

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
- **`cmd` will not run an extensionless `memo`**: The PATH test writes `memo.cmd` beside the executable so the printed word `memo` resolves on Windows without a product launcher. Linux executes the file named `memo`.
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
- [ ] Preflight
- [ ] Build
- [ ] QA

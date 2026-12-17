---
task_id: slobac-branch-remediation
complexity_level: 2
date: 2026-12-17
status: completed
---

# TASK ARCHIVE: slobac-branch-remediation

## SUMMARY

Cleaned the tests this branch added, then changed printed orders to the word `memo` and kept the test home off the real Windows profile. Wake paging was left as [issue #6](https://github.com/Texarkanine/OptMem-Split/issues/6).

The first cycles fixed the 14 branch-touched SLOBAC findings, gave `memo.config()` and `memo.main(argv=None)` a real reset (that also stopped a global `WAKE_LINES` override from leaking into the project half of bare `wake`), and filed [issue #8](https://github.com/Texarkanine/OptMem-Split/issues/8) for splitting `test.py`. A follow-up cut the branch-added tests from `8.96s` and 146 `memo` processes to `0.86s` and none, and from about 6,350 repeated command checks to 16 shapes.

The last cycle set `CMD = "memo"` for every printed order, usage line, and the setup block. Store paths still use `pretty()`. `test.py` sets `USERPROFILE` to the same temporary directory as `HOME`.

## REQUIREMENTS

- Fix branch-touched SLOBAC findings. Leave pre-existing tests alone. Track the monolithic `test.py` split in an issue.
- Remove dead and repeated test work from [PR #7 comment #7021229465](https://github.com/Texarkanine/OptMem-Split/pull/7#issuecomment-7021229465).
- Printed orders are the word `memo`, plus the scope flag they already carry. Setup puts `memo` on `PATH`.
- `test.py` must not write the real Windows profile. `USERPROFILE` follows the temporary `HOME`.
- Do not change wake paging.

## IMPLEMENTATION

`memo`: `config(d)` restores knob defaults before applying a store. `main(argv=None)` resets `ME`, `SCOPE_GLOBAL`, and the knobs. `CMD = "memo"` is what `ME`, `wake_cmd()`, usage, and `TEMPLATE` print. `wake_both()` still returns before the project memory when the global half has another page.

`test.py`: in-process `invoke()`, `SEEN_CMD_SHAPES`, and `make_repo()`. A directory under the temp home holds an executable `memo` and a `memo.cmd` shim, and is prepended to `PATH`. Startup, `invoke()`, the fresh-user subprocess, and `bare_env` set `USERPROFILE` with `HOME`. If a call passes no `HOME`, `USERPROFILE` stays on the temp home.

`README.md` prompt, `memory-bank/systemPatterns.md`, and `memory-bank/techContext.md` match that contract. The install sentence still says the file lands at `~/.optmem/memo`.

## TESTING

`python3 test.py` ended at 109367 passed, 0 failed. `python3 -m py_compile memo test.py relink-path-stores` passed. QA passed.

Windows Python 3.13 ran the suite from `S:\Users\Austin\AppData\Local\Temp\optmem-split-win`. `S:\Users\Austin\.optmem` was absent before and after. The suite then stopped: `os.symlink` raised WinError 1314, a file used as `MEMORY_DIR` reports "The system cannot find the path specified" rather than "Not a directory", and `chmod 0` does not produce "Permission denied". Those gaps were already there. This task did not change them.

## LESSONS LEARNED

- `config(d)` has to restore defaults before it applies overrides, or a global knob leaks into the project half of bare `wake`.
- On Windows, `os.path.expanduser("~")` reads `USERPROFILE`, not `HOME`.
- `~/.optmem/memo` is a prefix of `~/.optmem/memory`. Replacing the command path has to be an exact match.
- `gh` in this checkout defaults to `upstream` (`VictorTaelin/OptMem`). Pass `-R Texarkanine/OptMem-Split`.

## PROCESS IMPROVEMENTS

Preflight on this last cycle caught a `PATH` wipe and a mis-filed assertion before any production edit. That is the check to keep. A native Windows run can prove the profile was not touched, and it cannot finish this suite until symlink creation and `chmod 0` are handled on purpose.

## TECHNICAL IMPROVEMENTS

Nothing further in this task. An immutable per-invocation context, and splitting `test.py`, stay with issue #8. Wake paging stays with issue #6.

## NEXT STEPS

None for this task. Issue #6 and issue #8 stay open.

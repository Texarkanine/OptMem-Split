# Tech Context

One Python 3 file, no package manager, no dependencies. Installers are POSIX `install.sh` (also supports Git Bash / MSYS2 on Windows) and PowerShell `install.ps1` for native Windows, which also writes a `~/.optmem/memo.cmd` shim.

## Environment Setup

Python 3.7+ with a working `python3`, `python`, or `py -3` (Windows). Git is used at runtime to resolve project scope from `origin` and the checkout root; it is not a build dependency.

## Build Tools

None for the tool. `install.sh` and `install.ps1` download `memo` into `~/.optmem` (plus `memo.cmd` on Windows). The `anim/` GIF is a separate Node tree and is not part of the tool.

## Testing Process

`python3 test.py` from the repo root. The suite is a single script of assertions against the `memo` CLI (in-process and subprocess). Windows path encodings are asserted on POSIX via `ntpath` (`path_slug` / `repo_slug`); see `WINDOWS.md` for a native smoke with `MEMORY_DIR` pinned.

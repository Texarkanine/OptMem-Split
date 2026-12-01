# Windows support

OptMem runs on native Windows (PowerShell and `cmd.exe`, no WSL required) as
well as Git Bash / MSYS2.

## Install

PowerShell (Windows PowerShell 5.1 or PowerShell 7):

```powershell
irm https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/install.ps1 | iex
```

Git Bash / MSYS2:

```sh
curl -fsSL https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/install.sh | sh
```

Both install `~/.optmem/memo` plus a `~/.optmem/memo.cmd` shim so native
Windows shells can run `memo` directly without relying on `#!` shebangs. Put
`%USERPROFILE%\.optmem` on `PATH` to type `memo` anywhere.

## What changed
- `install.ps1` downloads `memo`, detects Python 3.7+ (`py -3`, `python`,
  `python3`, skipping uninstalled Microsoft Store stubs), writes `memo.cmd`,
  and runs `memo init`.
- `install.sh` probes `python3`, `python`, and `py -3`, invokes the discovered
  interpreter directly, and also creates `memo.cmd` under Git Bash / MSYS2 /
  Cygwin.
- `invoker()` in `memo` emits runnable Windows commands (`memo.cmd` when the
  shim is present and path has no spaces, otherwise `python <path>` /
  `py -3 <path>` / `<sys.executable> <path>`), so `AGENTS.md` instructions and
  `Run:` prompts execute as printed in both `cmd.exe` and PowerShell.
- `import fcntl` is guarded — falls back to `None` on platforms without it.
- `locked()` uses `msvcrt` advisory locking with spin/backoff when `fcntl`
  is unavailable, so parallel sessions (the documented multi-process case)
  queue instead of raising `Resource deadlock avoided`.
- The `.lock` file is opened in append mode (`"a"`) rather than `"w"`, which
  would truncate and break locks held by other processes on Windows.

## Test (Windows native, no WSL)
```bat
python memo init
set MEMORY_DIR=C:\path\to\mem
python memo note "first memory"
python memo note "second memory"
python memo wake
```
Concurrency: 8 parallel `memo note` processes writing 1600 memories
resulted in 1600/1600 records persisted (lock verified).

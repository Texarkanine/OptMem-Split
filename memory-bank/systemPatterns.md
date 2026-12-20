# System Patterns

## How This System Works

The product is one Python file (`memo`) plus an installer that drops it at `~/.optmem/memo`. Setup puts `memo` on `PATH`. Every command the tool prints uses that word.

There are two kinds of store. The global one lives at `$MEMORY_DIR` when set, else `~/.optmem/memory`, and is created only by `memo init`. Project stores live under `$XDG_DATA_HOME/optmem` (default `~/.local/share/optmem`), keyed by the git origin reduced to `owner/repo`, falling back to the checkout or cwd path, and are unaffected by `$MEMORY_DIR`.

Every single-store command (`note`, `nap`, `recall`, `zoom`, `forget`, `config`, `import`) requires explicit `--here` or `--global` anywhere in argv; omitting both or passing both fails before touching disk. Bare `wake` reads both memories (global first, then project), `wake --global` reads only the global memory, and `wake --here` is an error. Help (`-h`, `--help` anywhere, or `memo help`) prints usage to stdout and exits before `store()` runs. Only exact `--here`, `--global`, `-h`, and `--help` tokens are treated as flags; all other arguments are positional data (do not replace this with `argparse` prefix/option parsing).

A missing global store (whether at `$MEMORY_DIR` or the default path) is an error for every `--global` command and is never auto-created outside `init`. Bare `wake` still loads project memory when the global store is missing: if `$MEMORY_DIR` is unset it invites `memo init`; if `$MEMORY_DIR` is explicitly set it emits a concise warning naming the folded path without ordering `memo init`. A project store is created on first write: its name is read off the repo, so there is no typo to guard. Violating that split silently opens a second identity.

Records are fixed width. Position is identity. `LOG.txt` and `TREE/` are append-only / rebuildable; never edit them by hand. Parallel sessions serialize on a `.lock` file.

## Prompt prints runnable commands

Every `Run:` line is an order the agent must be able to execute as printed. The command in those lines is the word `memo`. `ME` carries ` --here` or ` --global` for single-store commands. Printed `wake` commands never carry `--here`: explicit `wake --global` and `zoom` use `wake_cmd()` (`memo wake` for project scope, `memo --global wake` for global scope); inside bare `wake` (`wake_both()`), retry and error orders stay bare `memo wake` (including global blocking compression refusals), global pagination continues via `memo wake global <part> <T>` before reading project memory, and project pagination continues via `memo wake <part> <T>` without repeating global memory. Store paths stay folded with `pretty()`.

## Origin is the project identity

HTTPS, SSH, and host aliases for the same `owner/repo` must resolve to one directory. An empty or missing remote is a different identity (path fallback), not a global store. Resolve the path before encoding that fallback as relative parts under `path/` (`path_slug`). On Linux and macOS, `getcwd` and the git toplevel are already physical, so the key does not change. On Windows the current directory can still name a symlink, a junction, or a substituted drive, and that spelling can leave a store behind. Never `join` an absolute filesystem path as a component, or Windows drive letters throw the store out of `optmem`. Memo does not move an old store. The repository script `relink-path-stores` lists path-local stores whose path resolves somewhere else, and moves a store only with `--move`. The installer does not copy it onto a user machine. The script leaves a store in place when the resolved directory is missing or the destination already exists. Any project-scoped `memo` command (including bare `wake`) creates a missing project store, including an empty one, and that empty directory is enough to block the move.

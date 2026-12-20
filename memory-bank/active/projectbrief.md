# Project Brief

## User Story

As an operator running AI coding agents across multiple projects with OptMem-Split, I want bare `memo wake` to reliably reach project memory after global pagination or global compression recovery, and to warn concisely and accurately when an explicitly configured `$MEMORY_DIR` is missing, so that agents never silently skip project context or blindly initialize a stray global identity.

## Use-Case(s)

### Use-Case 1: Bare `wake` with paginated global memory

Global memory spans multiple pages (e.g., `PART_LINES` or `PART_CHARS` cap) and the user is in a project. Running `memo wake` prints global part 1 with a continuation order that, when followed through the remaining global parts, proceeds into project memory and only prints `You are awake.` once the combined two-store read completes. Explicit `memo wake --global [part [T]]` remains global-only.

### Use-Case 2: Bare `wake` blocked on missing global summary

Global memory is missing a summary needed by its wake cover. Running `memo wake` exits 1, prints the `memo --global nap …` compression order, and tells the agent to run bare `memo wake` again (not `memo --global wake`) so that completing the compression returns the agent to two-store startup. Explicit `memo wake --global` still tells the agent to retry with `memo --global wake`.

### Use-Case 3: Bare `wake` with explicitly set missing `$MEMORY_DIR`

`$MEMORY_DIR` is set in the environment to a path that does not exist (typo or unavailable location). Running `memo wake` keeps its soft-failure behavior (still wakes project memory, exits 0, creates nothing at `$MEMORY_DIR`, and `--global` commands still hard-fail in `store()`), while emitting a concise, accurate, ratchet-style warning naming `$MEMORY_DIR` and the missing path so the agent either addresses or surfaces it to the operator/sysadmin — without instructing the agent to blindly run `memo init` there. When `$MEMORY_DIR` is unset and `~/.optmem/memory` does not exist, the fresh-user message stays unchanged.

## Requirements

1. Address Items 1, 2, and 3 from CodeRabbit [review 6401835208](https://github.com/Texarkanine/OptMem-Split/pull/7#pullrequestreview-6401835208) on [PR #7](https://github.com/Texarkanine/OptMem-Split/pull/7) (`txrk9.multi-store-filing`). Item 4 (`CMD = "memo"`) remains dismissed.
2. **Global pagination continuation in bare `wake` ([issue #6](https://github.com/Texarkanine/OptMem-Split/issues/6)):** Following the printed continuation commands from bare `wake` when global memory has multiple parts must finish global memory and read project memory before reporting `You are awake.` Explicit `wake --global` remains global-only.
3. **Global blocking compression refusal in bare `wake`:** Keep `--global` on the printed `nap` command, and instruct the agent to retry with bare `memo wake` (not `memo --global wake`). Explicit `wake --global` keeps retrying with `memo --global wake`.
4. **Missing explicitly-set `$MEMORY_DIR` warning in bare `wake`:** Keep bare `wake` soft-failing (exit 0, wakes project, creates nothing at `$MEMORY_DIR`, `--global` commands still fail in `store()`). Distinguish set-and-missing `$MEMORY_DIR` from unset-default missing `~/.optmem/memory`: emit a concise, efficient, strictly accurate ratchet-style warning naming the missing path and `$MEMORY_DIR` so the agent surfaces or addresses it rather than running `memo init` blindly.
5. Update `test.py` (following TDD) and `memory-bank/systemPatterns.md` (and `memo` usage/comments if CLI syntax changes) to match.

## Constraints

1. Preserve `CMD = "memo"` for all printed commands and keep every printed command runnable as printed (verified by `test.py`'s `check_printed_commands()`).
2. Keep `memo` a single-file, zero-dependency Python 3 script with minimal, clean diff from upstream.
3. Follow TDD (`always-tdd.mdc`) for all executable behavior changes.
4. Keep the `$MEMORY_DIR` warning concise, accurate, and token-efficient (it enters every waking agent's context).
5. Preserve the fresh-user path when `$MEMORY_DIR` is unset and `~/.optmem/memory` does not exist (`test.py:279-290`).

## Acceptance Criteria

1. Bare `wake` against a multi-part global store prints a runnable continuation that reads all remaining global parts and then reads project memory (including project pagination if project also spans multiple parts), printing `You are awake.` only at the very end.
2. Explicit `wake --global [part [T]]` reads only global memory, paginates only global memory, and prints `You are awake.` at the end of global memory.
3. Bare `wake` blocked by a missing global summary prints `memo --global nap …` and `then run memo wake again.`; explicit `wake --global` blocked by a missing global summary prints `memo --global nap …` and `then run memo --global wake again.`
4. Bare `wake` with `$MEMORY_DIR` set to a non-existent path exits 0, creates nothing at `$MEMORY_DIR`, wakes project memory, and prints a concise warning naming `$MEMORY_DIR` and the missing path without ordering `memo init`.
5. Bare `wake` with `$MEMORY_DIR` unset and no `~/.optmem/memory` keeps printing the fresh-user `No global memory yet` + `memo init` message.
6. `python3 test.py` passes completely with zero failures, and `memory-bank/systemPatterns.md` accurately reflects the behavior.

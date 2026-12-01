#!/bin/sh
# OptMem installer. Run it again to update: it only replaces the tool, and
# `memo init` never touches memories that already exist.
#
#   curl -fsSL https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/install.sh | sh

set -e
DIR="$HOME/.optmem"
URL="${OPTMEM_URL:-https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/memo}"

find_python() {
  for cand in python3 python; do
    if command -v "$cand" >/dev/null 2>&1 && \
       "$cand" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 7) else 1)' >/dev/null 2>&1; then
      PY="$cand"
      PY_ARGS=""
      return 0
    fi
  done
  if command -v py >/dev/null 2>&1 && \
     py -3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 7) else 1)' >/dev/null 2>&1; then
    PY="py"
    PY_ARGS="-3"
    return 0
  fi
  return 1
}

find_python || {
  echo "OptMem is one Python file, and this machine has no Python 3.7+." >&2
  echo "Install Python 3, then run this line again." >&2
  exit 1
}

mkdir -p "$DIR"
curl -fsSL "$URL" -o "$DIR/memo.new"
mv "$DIR/memo.new" "$DIR/memo"
chmod +x "$DIR/memo"

case "$(uname -s 2>/dev/null || true)" in
  MINGW*|MSYS*|CYGWIN*)
    # On Windows shells (Git Bash / MSYS2 / Cygwin), also drop a memo.cmd shim
    # so native PowerShell / cmd.exe and memo's printed commands run directly.
    "$PY" $PY_ARGS - "$DIR/memo.cmd.new" <<'EOF'
import os, sys
lines = ["@echo off"]
if os.name == "nt":
    exe = sys.executable.replace("%", "%%")
    lines.append('if exist "%s" goto :pinned' % exe)
lines += [
    "where py >nul 2>&1",
    "if not errorlevel 1 goto :py",
    'python "%~dp0memo" %*',
    "exit /b %ERRORLEVEL%",
]
if os.name == "nt":
    lines += [
        ":pinned",
        '"%s" "%%~dp0memo" %%*' % exe,
        "exit /b %ERRORLEVEL%",
    ]
lines += [
    ":py",
    'py -3 "%~dp0memo" %*',
    "exit /b %ERRORLEVEL%",
]
with open(sys.argv[1], "wb") as f:
    f.write(("\r\n".join(lines) + "\r\n").encode("utf-8"))
EOF
    mv "$DIR/memo.cmd.new" "$DIR/memo.cmd"
    ;;
esac

exec "$PY" $PY_ARGS "$DIR/memo" init

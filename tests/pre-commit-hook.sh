#!/bin/sh
#
# Installed as .git/hooks/pre-commit by tests/install-hooks.sh (a plain file
# copy -- we deliberately never set core.hooksPath, so nothing in git config
# is touched to wire this up).
#
# Finds a usable Python interpreter and delegates the actual staged-file
# discovery / verify_xml.py invocation to tests/pre-commit-hook.py.
#
# To skip this check for one commit: git commit --no-verify

root=$(git rev-parse --show-toplevel) || exit 1

if command -v python3 >/dev/null 2>&1; then
    PY=python3
elif command -v python >/dev/null 2>&1; then
    PY=python
else
    echo "pre-commit: no python3/python found on PATH -- skipping XML verification." >&2
    exit 0
fi

exec "$PY" "$root/tests/pre-commit-hook.py"

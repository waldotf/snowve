#!/bin/sh
#
# Installed as .git/hooks/pre-commit by tests/install-hooks.sh (a plain file
# copy -- we deliberately never set core.hooksPath, so nothing in git config
# is touched to wire this up).
#
# Finds a usable Python interpreter and delegates the actual staged-file
# discovery and the checkers to tests/pre-commit-hook.py.
#
# To skip this check for one commit: git commit --no-verify

root=$(git rev-parse --show-toplevel) || exit 1

# Try each name by running it: on Windows, python3 is often only the Microsoft Store stub, which
# exists on PATH but does not run.
PY=
for candidate in python3 python py; do
    if "$candidate" -c "import sys" >/dev/null 2>&1; then
        PY=$candidate
        break
    fi
done
if [ -z "$PY" ]; then
    echo "pre-commit: no working python3/python/py found on PATH -- skipping the checks." >&2
    exit 0
fi

# The hooks folder is shared by every worktree of the repo, and branches from before the checks have
# no tests/ folder: let those commit unchecked.
[ -f "$root/tests/pre-commit-hook.py" ] || exit 0

exec "$PY" "$root/tests/pre-commit-hook.py"

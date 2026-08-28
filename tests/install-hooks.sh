#!/bin/sh
# Installs this repo's git hooks into .git/hooks/.
#
# We install by copying files into .git/hooks/ rather than setting
# core.hooksPath, so this never touches git config. Re-run this script any
# time tests/pre-commit-hook.sh or tests/pre-commit-hook.py change --
# .git/hooks/pre-commit is not tracked by git, so edits to the source files
# here don't take effect until this is re-run.

set -e

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

cp tests/pre-commit-hook.sh .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit

echo "Installed .git/hooks/pre-commit (runs tests/pre-commit-hook.py -> tests/verify_xml.py on staged XML)."

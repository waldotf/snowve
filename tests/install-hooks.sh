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

# In a linked worktree .git is a file; --git-path gives the hooks folder all worktrees share.
hooks=$(git rev-parse --git-path hooks)
mkdir -p "$hooks"
cp tests/pre-commit-hook.sh "$hooks/pre-commit"
chmod +x "$hooks/pre-commit"

echo "Installed $hooks/pre-commit (runs tests/pre-commit-hook.py: verify_xml.py on staged XML, luacheck_blocks.py on staged Lua)."

#!/usr/bin/env python3
"""
Logic for the git pre-commit hook. Taken from megawac1/snowve (snowve-dev, tests/) and cut down
to the checks that fit this repo: the C++ lint is left out.

This file is the tracked source of truth for the hook's behavior. It is invoked by the installed
hook at .git/hooks/pre-commit (see tests/pre-commit-hook.sh and tests/install-hooks.sh).
.git/hooks/pre-commit itself is not tracked, and nothing in git config (core.hooksPath) is
touched to wire it up.

- Staged XML files (added/copied/modified/renamed): tests/verify_xml.py on exactly that set, so a
  commit is blocked only by problems in the XML it is about to record. (Its file-name check over
  UI/ and Mods/ runs on every call, whatever files were named.)
- Staged Lua files: tests/luacheck_blocks.py (function/if/for/... matched against end).
- CvTraitClasses.h/.cpp or the check itself staged: tests/check_trait_save.py (every trait value the DLL keeps
  per player is saved or rebuilt on load). It reads the working tree, not the staged version.
- Staged Lua files or DLL source (tools/dll/source): tests/check_skipped_hooks.py over the whole repo, so
  no script listens to a GameEvent the DLL skips.

To skip the checks for one commit: git commit --no-verify
"""
import os
import subprocess
import sys


def main():
    repo_root = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"],
        capture_output=True, text=True, check=True,
    ).stdout.strip()

    diff = subprocess.run(
        ["git", "diff", "--cached", "--name-only", "--diff-filter=ACMR", "-z"],
        cwd=repo_root, capture_output=True, text=True, check=True,
    ).stdout
    staged = [p for p in diff.split("\0") if p]

    def staged_with(ext):
        paths = [os.path.join(repo_root, p) for p in staged if p.lower().endswith(ext)]
        return [p for p in paths if os.path.isfile(p)]

    rc = 0
    xml_files = staged_with(".xml")
    if xml_files:
        print("pre-commit: checking %d staged XML file(s) with verify_xml.py..." % len(xml_files))
        script = os.path.join(repo_root, "tests", "verify_xml.py")
        result = subprocess.run([sys.executable, script] + xml_files, cwd=repo_root)
        if result.returncode != 0:
            print()
            print("verify_xml.py found issues in the XML files staged for this commit.")
            print("Fix the issues above, re-stage, and commit again.")
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = result.returncode

    lua_files = staged_with(".lua")
    if lua_files:
        print("pre-commit: checking %d staged Lua file(s) with luacheck_blocks.py..." % len(lua_files))
        script = os.path.join(repo_root, "tests", "luacheck_blocks.py")
        result = subprocess.run([sys.executable, script] + lua_files, cwd=repo_root,
                                capture_output=True, text=True)
        problems = [line for line in result.stdout.splitlines() if not line.startswith("ok ")]
        if problems:
            print("\n".join(problems))
        if result.stderr:
            print(result.stderr, end="")
        if result.returncode != 0:
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = rc or result.returncode

    trait_files = ("cvtraitclasses.h", "cvtraitclasses.cpp", "check_trait_save.py")
    if any(os.path.basename(p).lower() in trait_files for p in staged):
        print("pre-commit: checking that trait values survive a load with check_trait_save.py...")
        script = os.path.join(repo_root, "tests", "check_trait_save.py")
        result = subprocess.run([sys.executable, script], cwd=repo_root)
        if result.returncode != 0:
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = rc or result.returncode

    if lua_files or any(p.replace("\\", "/").startswith("tools/dll/source/") for p in staged):
        print("pre-commit: checking skipped GameEvents with check_skipped_hooks.py...")
        script = os.path.join(repo_root, "tests", "check_skipped_hooks.py")
        result = subprocess.run([sys.executable, script], cwd=repo_root)
        if result.returncode != 0:
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = rc or result.returncode

    return rc


if __name__ == "__main__":
    sys.exit(main())

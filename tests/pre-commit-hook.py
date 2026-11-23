#!/usr/bin/env python3
"""
Logic for the git pre-commit hook that verifies staged XML files.

This file is the tracked source of truth for the hook's behavior. It is
invoked by the installed hook at .git/hooks/pre-commit (see
tests/pre-commit-hook.sh and tests/install-hooks.sh). .git/hooks/pre-commit
itself is NOT tracked by git (hooks live outside the repo's tracked tree,
and we deliberately never touch git config -- e.g. core.hooksPath -- to
wire this up instead; see Claude.md).

Finds every staged XML file (added/copied/modified/renamed) and runs
tests/verify_xml.py against exactly that set, so a commit is blocked only
by problems in the XML it's about to record -- not by unrelated dirty
files elsewhere in the working tree.

If UI/SnowveDraftCivs.lua or docs/Civilizations.md is staged, verify_xml.py runs
even with no XML staged, for its drafter list and civ docs checks.

If any staged file is Lua or DLL source, also runs tests/check_skipped_hooks.py,
which fails if a script listens to a GameEvent the DLL no longer raises.

If any staged file is DLL C++ source, also runs tests/lint_cpp.py --staged, which
reports only findings on the staged lines, so old issues never block a commit.

To skip this check for one commit: git commit --no-verify
"""
import os
import subprocess
import sys

DRAFTER_FILES = ("UI/SnowveDraftCivs.lua", "docs/Civilizations.md")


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

    xml_files = [
        os.path.join(repo_root, p) for p in staged
        if p.lower().endswith(".xml")
    ]
    xml_files = [p for p in xml_files if os.path.isfile(p)]
    # The drafter list and the civ docs are checked against each other (check_draft_civs,
    # check_doc_draft_tiers), which verify_xml.py runs whatever files it is given: name the civ
    # XML so a commit touching only those two still runs them.
    if not xml_files and any(p in DRAFTER_FILES for p in staged):
        xml_files = [os.path.join(repo_root, "Override", "CIV5Civilizations.xml")]

    rc = 0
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

    if any(p.lower().endswith(".lua") or p.startswith("CvGameCoreDLL_Expansion2/") for p in staged):
        print("pre-commit: checking Lua GameEvents listeners with check_skipped_hooks.py...")
        script = os.path.join(repo_root, "tests", "check_skipped_hooks.py")
        result = subprocess.run([sys.executable, script], cwd=repo_root)
        if result.returncode != 0:
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = rc or result.returncode

    if any(p.startswith("CvGameCoreDLL_Expansion2/") and p.endswith((".cpp", ".h", ".hpp", ".inl"))
           for p in staged):
        print("pre-commit: checking staged DLL source lines with lint_cpp.py...")
        script = os.path.join(repo_root, "tests", "lint_cpp.py")
        result = subprocess.run([sys.executable, script, "--staged"], cwd=repo_root)
        if result.returncode != 0:
            print("(To bypass this check for one commit: git commit --no-verify)")
            rc = rc or result.returncode

    return rc


if __name__ == "__main__":
    sys.exit(main())

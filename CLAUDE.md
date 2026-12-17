# Malros Mod

The Malros Mod for Civilization V, a teamer mod, developed on the `skirm` branch of this fork. The original
Malros Mod is upstream commit `f065f314` (megawac, 8.5.3, June 2026); everything after it is this fork's work.

Several sessions work on this repo at the same time. Work on your own branch in your own worktree
(`git worktree add -b <branch> ../<name> skirm`), never switch branches in a checkout someone else uses.
Merging into `skirm`, pushing and tagging happen only when the user says so.

## How games are set up

Rules may assume how Malros games are played. Don't spend effort on things that never come up, and don't list
them as caveats in texts, the changelog or the player docs:

- **No city-states** on the map: no influence, quests, gifts or city-state wars.
- **AI behaviour doesn't matter.** Don't spend effort on AI evaluation, AI timing or AI edge cases, and don't
  mention AI side effects. Game state must still stay in sync on every client, whoever owns it.

## Texts players read

- In-game texts (traits, units, buildings, promotions, notifications) state the effect, short, without
  explanations. Civilopedia history and Dawn of Man texts are flavour and separate.
- Faith costs are given as the game shows them on Quick speed: `FaithCost * 67 / 100`, rounded down to a
  multiple of 10 (a Mosque with `FaithCost` 120 costs 80).

## Changelog and player docs

Four places tell players about the mod. A change that players notice updates all that apply, in the same commit:

- **`CHANGELOG.md`**: what changed, under `## Unreleased`, grouped by civilization or topic (Social policies,
  Wonders, Interface, ...). One short entry per change, with the old value where that helps ("+8 XP per Great
  Work (was +7)").
- **`CHANGES-FROM-MALROS.md`** and **`g_MalrosChanges`** in `UI/Main Menu/SkirmPatchNotes.lua` (the main menu's
  "Changes from Malros Mod" list): where the mod differs from the original Malros Mod, stated as what applies now,
  without old values, "now", "again", "changed" or "fixed". Word each effect like its in-game text. The Lua list
  is a short form of the file; keep both in step.
- **`g_PatchNotes`** in the same Lua file: the main menu's patch notes for the next release, a few lines per
  topic. Written by hand before a release.

What goes into the commit message instead, not into any of these:

- Technical details: DLL columns and functions, Lua function and file names, art defines, file paths, how a
  value was measured, things that were tried and did not work.
- Build notes such as "needs the DLL rebuilt" or "built with tools/native-civs/x.mjs". They go stale.

Older changelog entries have such notes; leave them, but don't add new ones.

## Releases

1. Write the patch notes in `g_PatchNotes` (Subtitle and Sections).
2. `tools/set-version.sh <version>` (e.g. `8.5.3-B4.0`) sets the version in every place it is shown
   (`MPModsPack.Civ5Pkg`, the lobby title in `Override/CIV5Units_Mongol.xml`, `UI/InGame/InGame.lua`, the patch
   notes ID), renames `## Unreleased` in the changelog and commits "Version <version>". It then commits the build's
   files (that commit without `publish.py`'s `EXCLUDED`) on the local `skirm` branch as "Update skirm to <version>",
   without checking anything out. It tags and pushes nothing; it prints the commands. Run it on `skirm-dev`.
   In this fork the development branch itself is `skirm`, so the snapshots go to the local `release-skirm`
   (`git config skirm.releaseBranch release-skirm`), which tracks `upstream/skirm` (megawac1/snowve); the script
   then prints `git push upstream release-skirm:skirm`. Run it on the release branch (e.g. `release/<version>`).
3. Tag and publish as in `tools/installer/README.md`.

Between releases the version labels show the last release. That is expected; only the script changes them.

## Commits

- One commit per change, so each can be reverted alone and `git log` reads as a list of decisions.
- The subject is the change in one line. The body says what was wrong, what changed and anything the next reader
  would otherwise have to find out again: measured values, format limits, deliberate omissions, what was tried.
- While iterating on a commit that is not pushed yet, amend it instead of stacking "fix the fix" commits.
  Anything already pushed gets a new commit.
- Check the line endings after editing Override XML or Lua: they are CRLF, and Git Bash `sed`/`awk` write LF.

## Checks

`tests/` holds checkers taken from megawac1/snowve: `verify_xml.py` (well-formed XML, rows in the wrong table or
nested in another row, unknown columns, duplicate IDs, broken references, CRLF, file names used twice in `UI/` and
`Mods/`), `luacheck_blocks.py` (Lua `function`/`if`/`for` ... `end` pairing) and `check_skipped_hooks.py`.
Run `python tests/verify_xml.py` before committing XML. `check_trait_save.py` fails when a value in the DLL's
`CvPlayerTraits` is neither saved nor rebuilt on load. `sh tests/install-hooks.sh` installs a pre-commit hook that
runs them on the staged files;
GitLab CI runs them over the whole tree on pushes to the fork. Findings the repo already had are listed in
`KNOWN_ISSUES` in `verify_xml.py` and only warn; when you fix one, remove its entry.

The DLL answers GameEvents nothing listens to without releasing the game core lock (`s_aszUnlistenedLuaHooks` in
`Lua/CvLuaSupport.cpp`). Before adding a `GameEvents.<Name>` listener, remove `<Name>` from that table, or the listener
never runs; `check_skipped_hooks.py` fails until you do. A new GameEvent with no listener can go into the table.

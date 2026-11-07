# Handoff: laptop reset on 2026-11-07

Before the laptop was reset, all unfinished local work was pushed to `origin`
(gitlab.com/FevziVila/snowve-bingusslopification). Nothing was merged into
`skirm`, no tag was created or moved, so no build was published. Work that was
not committed got a commit named "WIP before laptop reset: ..."; these commits
contain the state as it was, unfinished and not live-tested.

Branch names: `wip/<old local branch name>`. Existing remote branches were not
changed. Continue with `git fetch origin` and `git switch -c <name> origin/wip/<name>`.

## DLL

- `dll-source` (this branch): `skirm` at 8.5.3-B3.7.2 plus the C++ source of the
  game DLL, build script and docs. See [`tools/dll/README.md`](../dll/README.md).
  The source previously existed only in temporary folders on the laptop.
- `wip/feature/ai-options`: AI lobby options (DLL + XML + changelog), based on
  B3.7.2. Built, not released, not live-tested.

## Branches pushed for the reset

| Remote branch | Content | State |
| --- | --- | --- |
| `wip/feature/ai-options` | AI lobby options in the DLL, includes `dll-source` | built, not live-tested |
| `wip/feature/simcity-rework` | Sim City rework worktree (Cirria art, Rocket Scientists) | released in B3.7.1 (`1da5a39c` on `skirm`); of the files it touches, only 5 still differ from `skirm` (mostly `tools/native-civs/` notes), `skirm` being the later state |
| `wip/simcity-test` | detached test worktree of the same rework, on `e96a3477` | 3 files still differ from `skirm`; otherwise released |
| `wip/test/rohan-civ` | LotR: Rohan test civ (`Mods/Rohan/`, `tools/rohan/`), on top of the Rohirrim model prototype | prototype |
| `wip/feature/lotr-civs` | LotR: imported Middle Earth Civilizations art, Rohirrim model prototype | prototype |
| `wip/feature/mordor-civ` | Mordor: staged unit art from Middle Earth Civilizations under `tools/civart/lotr/mec/` (orcs, Nazgul, sounds, XML) | only assets, nothing wired up |
| `wip/skirm-replay-archive` | old diverged branch of the main checkout with its uncommitted state: Player Indicators, Call of Duty art and `SkirmCod.lua`, `DiploCorner.lua`, settle plans/minimap UI, `tools/cod-art/`, `tools/native-civs/`, `tools/paraguay/`, Quebec handoff in `AGENTS.md` | the new files (`SkirmCod.lua`, `DiploCorner.lua`, `UI/Art/`, `tools/cod-art/`, `tools/paraguay/`) are on `skirm` already; compare the rest before using it. `origin/skirm-replay-archive` has one newer commit (`e5ed2fcd`, Tikal Ajaw) that this WIP does not have |
| `wip/feature/skirmish-local-recorder` | local Skirmish replay recorder (C++ `CvSkirmLocalRecorder.cpp`, build/install/package scripts, viewer), B3.5 test package | prototype; save/restart capture tested locally |
| `wip/backup/skirmish-recorder-before-b34` | recorder state before it was rebased on B3.4 | backup |
| `wip/native-civs-mod-source` | local native civs test assembly (Minecraft, Pokemon, Wallachia), formerly `tools/native-civs/local/mod-source` | history only |
| `wip/civs/minecraft-simcity-cod` | Minecraft, Sim City and Call of Duty prepared for a merge request to upstream Snowve (`gitlab.com/megawac1/snowve`) | not submitted |
| `wip/fix/minecraft-texts` | Minecraft: Steve and Creative Mode descriptions | one commit, not in a release |
| `wip/fix/tikal-texts` | Tikal: Ajaw ranged strengths by era | one commit, not in a release |
| `wip/fix/wallachia-texts` | Wallachia texts in base-game style | one commit, not in a release |
| `wip/release/8.5.3-b3.7` | first B3.7 test build commit (version and patch notes) | superseded by the released B3.7.x |

All other local branches were already contained in remote branches.

## Not uploaded

- Release and test zips (`Downloads/`, `tools/native-civs/local/*.zip`,
  `tools/native-civs/local/release/`, about 6 GB): the released builds are in
  the GitLab package registry; the PR1.x/SimCity-Test zips were local test builds.
- `Downloads/Malros Mod vDEV4.zip` (1 GB): its C++ source is in `dll-source`
  (commit `e1309ba7`); the rest is the old vDEV4 mod.
- `tools/skirmish-replay/local-build/` of the recorder worktree (1.1 GB of
  builds and test captures) and `tools/native-civs/local/` (build logs,
  intermediate XML, test executables).
- Downloaded third-party mods in `Downloads/` (Assassin's Creed `.civ5mod`,
  LotR Rohan `.rar`, Blender scripts); their used parts are in the branches.

## Notes from the assistants' memory on the laptop

These were stored in `~/.claude` and are lost with the reset:

- Repository: `origin` is the fork gitlab.com/FevziVila/snowve-bingusslopification.
  "Upstream" means gitlab.com/megawac1/snowve (branches `snowve`, `snowve-dev`).
  The release branch is `skirm`; a release is an annotated tag like `8.5.3-B3.7.2`
  on `skirm`, which starts the GitLab CI publish job (`tools/installer/README.md`).
  Latest release: 8.5.3-B3.7.2 (`3330bea5`), not live-tested.
- Commits were made with `git -c user.name=fevzi -c user.email=fevzi.vila@dpschool.io`
  because no git identity was configured on the laptop.
- Replacing a published release: `git push origin :refs/tags/<tag>`, then push
  the new tag. GitLab removes the old release even though the API may still
  answer 200 right after the delete.
- In-game texts (traits, units, buildings, promotions, notifications) state
  effects only, short, without explanations. Explanations go into `CHANGELOG.md`.
  Flavour texts (Civilopedia history, Dawn of Man) are separate.
- EUI: the user plays with EUI (`Assets/DLC/UI_bc1_xits`). Its setup screens use
  `UI/GameSetup/PopulateUniques.lua`, not `UniqueBonuses.lua`, so changes to the
  list of civ uniques must cover both and the Civilopedia civ page. A `.lua`
  without its own `.xml` gets EUI's `.xml`; ship matching pairs.
- `Override/CIV5Units_Mongol.xml` was double-encoded (UTF-8 read as cp1252)
  from B3.4 until 2026-11-05. After bulk edits check it with
  `grep -a -c -P '\xC3[\x83\x82]|\xC3\xA2\xE2\x82' Override/CIV5Units_Mongol.xml`
  (expected 0). Do not rewrite it with tools that assume ANSI, such as
  Windows PowerShell 5.1 `Set-Content` defaults.
- Git Bash `sed`/`awk` rewrote CRLF files as LF on the laptop; check line
  endings after editing Override XML or Lua.
- Sim City: leader `LEADER_SIMCITY_CIRRIA` (First Citizen of Sim City, no Mayor
  traces). Apollo and Rocket Scientists count as one project per team. The
  Rocket Scientists texts must not explain that rule.
- Quebec turn-only gold bonus: investigation in `tools/quebec/HANDOFF.md`
  (branch `skirm-replay-archive`); not fixed, not live-tested.
- Codex history was in `~/.codex/sessions/`; nothing of it was uploaded.

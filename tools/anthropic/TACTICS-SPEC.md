# Claude terminal: tactics system (spec)

Goal: prompts that describe *where units should stand relative to enemies, friends or places* work, e.g.
"move warriors to the front and block the opponent warriors", "surround the archer near Paris",
"guard the settler with the spearman", "pull back the wounded", "besiege Paris", "form a line at the front".
Today such prompts either fail ("front" and "block" are unknown) or only half run.

All code lives in `UI/InGame/SkirmClaude.lua` (CRLF line endings, Lua 5.1, Civ V UI context). Read the file header
and the existing helpers first; reuse them instead of writing new versions.

## 1. Words

- New place word **front**: `TAC.Front( pFrom )` returns a plot and a description.
  - If visible enemy military units are within 6 tiles of any own city: the plot nearest to the average position
    (centroid) of those enemy units that is 2 tiles away from the nearest of them, on the side of our nearest city
    ("the front near Rome").
  - Otherwise `FrontPlot( pFrom )` (2-3 tiles before the nearest known enemy city).
  - `Describe` sets `d.Front = true` when the text has " front " / " the front " / " frontline " / " front line ";
    `d.HasPlace` becomes true for it, and `ResolvePlace` returns `TAC.Front( pNear or capital )` for it.
- Enemy words: "opponent", "opponents", "opponent s", "foe", "foes", "hostile", "rival", "rivals" set `d.Enemy`
  like "enemy" does today.

## 2. Tactic actions

Add to `ACTION_WORDS` (before MOVE and ATTACK so they win at equal position by phrase length only where needed) and
implement `A.<NAME>( c )` for each. All of them follow one pipeline (section 3).

| Action | Phrases | What it does |
|---|---|---|
| BLOCK | block, intercept, cut off, screen, stand in the way of, get in the way of | Put own units on the free tiles adjacent to each target enemy unit that are closer to the protected city than the enemy is (the enemy's way in); prefer hills/forest/jungle; then fortify. |
| SURROUND | surround, encircle, flank, box in, trap | Put own units on free tiles adjacent to the target (unit or city), as many sides as units; no attack (an "and attack" clause can follow). |
| GUARD | guard, escort, cover, accompany, stay with, protect the (when the object is an own unit) | Own units stand on tiles adjacent to an own unit (settler, worker, siege, great general) or inside/around an own city; then fortify (or sleep if they can't). |
| RETREAT | retreat, fall back, pull back, withdraw, run away, flee | Move units away from enemies: to the nearest own city if within 4 tiles and its tile is free or it's a city, else to the reachable tile within 3 with the least danger (section 4); then heal if hurt. Default actors: units below 50% HP that are within 2 tiles of an enemy. |
| LINE | form a line, hold the line at, make a wall, wall off, line up | Units take a contiguous row of free tiles at the target place (default: the front), across the direction from our nearest city to the enemy (tiles at equal distance from the enemy centroid, nearest first); then fortify. |
| SIEGE | besiege, siege, lay siege to | Ranged and siege units go to free tiles at distance 2 from the enemy city, melee units to free tiles adjacent to it; no attack this turn unless "and attack" follows. |

Don't use "stop" as a tactic word: it switches the autopilot off (`AutoPrompt` runs before the clauses).
"protect" is already a DEFEND phrase: DEFEND keeps it when the object is a city or nothing; GUARD takes it when
the object is an own unit (decide in `A.DEFEND` by checking the parsed object and delegating to `A.GUARD`).

## 3. Pipeline (shared code)

Keep the number of new top-level locals small: Lua 5.1 allows 200 locals per function and the main chunk already
has about 150. Put all new helpers into **one** table, `local TAC = {}`, and the actions into `A`.

1. **Parse** (`TAC.Parse( c )`): split the clause into roles with the existing `SplitAt` / `Describe`:
   - actors: text before the verb, or after "with" / "using" (own units),
   - object: text after the verb up to "with" / "from" / "at" / "near" / "around" (enemy units or cities for
     BLOCK, SURROUND, SIEGE; own units or cities for GUARD; place for LINE),
   - anchor: text after "from" (the city to protect: "block the warriors from Rome"), "at" / "near" / "around"
     (place). Default anchor: per enemy target, the nearest own city.
2. **Resolve**: own actors with `OwnUnits` + `FilterByPlace`; enemy targets with a new `TAC.EnemyTargets( d )`
   (same filters `A.ATTACK` uses today: classes, category, coordinates, wounded, near a city; cities when named).
   Move that target-matching code out of `A.ATTACK` into `TAC.EnemyTargets` and call it from both.
   Missing actors: non-smart mode the nearest suitable units (one per needed tile); make-no-mistakes mode
   (`g_bSmart`) the healthy idle military units, best suited first (melee for BLOCK/SURROUND/LINE, ranged and
   siege for SIEGE's ring 2). Missing targets: all visible enemy military units within 6 tiles of an own city.
   Every guess goes into `tGuesses` like the other actions.
3. **Plan**: each tactic returns a list of candidate tiles with a score; `TAC.Assign( tUnits, tPlots )` assigns
   units to tiles greedily (best score first, then the unit nearest to that tile; one unit per tile; a tile is free
   if it has no unit, or only the unit assigned to it, and is not water/mountain/an enemy city for land units).
4. **Safety** (smart mode only): drop a tile if `TAC.Danger( plot, unit )` says the unit would likely die there
   next turn, or would lose more than 60% of its current HP.
5. **Execute** (`TAC.Execute( tAssign, sThen, bQueued )`): for each unit `SelectUnit`, `Game.SelectionListMove( plot )`
   (queued with `c.Queued`), then the follow-up mission queued (`PushMission( mission, -1, -1, true )`):
   "FORTIFY" (falls back to SLEEP when the unit can't fortify), "HEAL", or none. A unit already on its tile only
   gets the follow-up mission, not queued.
6. **Reply**: one line, e.g. `Reply( "3 units block 2 Polish Warriors near Rome.", tGuesses )`; failures via `Fail`.
   Units that got no tile are counted ("1 unit had no free tile").

## 4. Danger estimate

`TAC.Danger( pPlot, pUnit )`: sum of `Predict( pEnemy, pUnit, nil )`'s first value (damage the enemy would deal) over
the visible enemy combat units that could attack that plot next turn: melee units with
`Dist( enemy, plot ) <= enemy:MaxMoves() / GameDefines.MOVE_DENOMINATOR`, ranged units with
`Dist <= enemy:Range() + 1`. Add the enemy cities within 2 tiles: `city:GetStrengthValue() / 100 * 3` as a rough
city strike. Returns total damage and whether it reaches the unit's current HP. It is an estimate (the preview
uses the unit's current tile); say so in a comment.

## 5. Constraints

- Only use Civ V Lua API calls that the file already uses or that exist in `tools/dll/source/CvGameCoreDLL_Expansion2/Lua/CvLua*.cpp`
  (check there). `Unit:CanMoveOrAttackInto` never returns its result and `Unit:GeneratePath` is NYI: don't use them.
- All game changes go through the same network calls as now (selection missions, `SelectionListMove`). Randomness
  may only pick wording.
- Precise prompts (actors and target named) do exactly what they say in both modes; only missing parts are guessed.
- In-game texts and Claude's replies in English, same tone as the existing replies (eager when guessing, short in
  make-no-mistakes mode: `Reply` and `Fail` already handle that).
- Keep `UI/InGame/SkirmClaude.lua` CRLF; keep tests and docs LF (git converts).
- Update `A.HELP` with two example lines for the tactics.

## 6. Tests

- Extend `tools/anthropic/test/mock.lua` where needed (unit `MaxMoves`, `Range`, more enemies; keep existing tests
  working).
- New `tools/anthropic/test/prompts_tactics.lua` (same pattern as `prompts_smart.lua`, run the update loop after
  each prompt), covering at least:
  "move warriors to the front and block the opponent warriors", "block the spearman from Rome",
  "surround the spearman near Rome", "guard the settler with the warrior", "pull back the wounded",
  "retreat" (no actor), "form a line at the front", "besiege Paris", each once without and once with
  "make no mistakes" where the result differs.
- All four runs must end with `Lua 5.1 execution: 3 files, 0 errors.` and no "unexpected problem" line:
  `check-lua.exe --run tools/anthropic/test/mock.lua UI/InGame/SkirmClaude.lua tools/anthropic/test/<file>.lua`
  for prompts.lua, prompts_smart.lua, prompts_auto.lua, prompts_tactics.lua.
- Also `python tests/luacheck_blocks.py UI/InGame/SkirmClaude.lua`.
- Document the new test file in `tools/anthropic/README.md`.

Do not commit; leave the changes in the working tree.

# Claude terminal: standing orders, questions, flavour (spec, steps 3, 2 and 7)

Builds on `CHOICES-SPEC.md` (already implemented). All code in `UI/InGame/SkirmClaude.lua` (CRLF, Lua 5.1),
the token counter label in `UI/InGame/SkirmClaude.xml`. Reuse the existing helpers; new helpers go into **one**
table `local ORD = {}` (the main chunk is close to the 200-locals limit), new actions into `A`.

## A. Standing orders (step 3)

A standing order is a normal prompt clause plus a trigger, stored and re-run by the terminal itself.

### Recognising one

A clause is a standing order when it contains a trigger phrase; the rest of the clause is the order text.

| Trigger | Phrases (start or end of the clause) | Fires |
|---|---|---|
| `turn` | "every turn", "each turn", "always", "from now on", "at the start of every turn" | at turn start |
| `newunit` | "every new unit", "new units", "whenever a unit is built / trained / finished", "each new <class>" ("each new archer") | when an own unit of that class / category appears (`Events.SerialEventUnitCreated`, own player only; the new unit is "it" for the order) |
| `enemynear` | "if / when / whenever an enemy comes near <city>", "if enemies approach <city>", "if anyone gets close to <city>" (no city = any own city) | at turn start and after each enemy move check (once per turn per order), when `EnemiesNear( city, 3 )` is non-empty; those enemies are "them" / the targets |
| `cityhit` | "if / when <city> is attacked / gets hit / takes damage", "if a city is attacked" | at turn start, when the city's `GetDamage()` went up since the last check |
| `wounded` | "units below 50%", "wounded units", "whenever a unit is hurt" combined with a trigger word ("always", "whenever") | at turn start, for own military units below the HP percentage (default 50) |
| `after` | "after <item> in <city>", "when <city> finishes <item>", "once <city> has <building>" | once, at turn start when the city has the building / the unit was built (`city:IsHasBuilding`, unit count); then the order is removed |

"until" part, optional: "until we have N cities", "until we have N <unit class>", "until turn N",
"until <city> is safe" (no enemies within 3). When the condition is met the order is removed and Claude says so.

Examples that must work:
"fortify every new unit", "every new archer goes to Rome", "keep building settlers in Rome until we have 5 cities"
("keep building X" = turn trigger + BUILD when the city is not already building it), "if an enemy comes near
Rome, attack it", "whenever a city is attacked, buy walls there", "after the library in Paris build a market",
"always heal wounded units", "every turn research the cheapest tech" (only acts when nothing is being researched).

### Storing and running

- `ORD.List`: up to 8 entries `{ iId, sTrigger, sOrder (normalized clause), sRaw, tUntil, iCity, sClass, iMade }`.
  9th order: refuse and list the oldest. Persist like smart mode / autopilot (`Modding.OpenUserData`, key
  `SmartKey() .. "_orders"`; serialise to one string), reload in `Init`.
- When it fires, run `sOrder` through `RunClause` exactly as if the player had typed it (normal or
  make-no-mistakes mode as currently set), with "it" / "them" pointing at the trigger's unit(s) / enemies / city.
  Prefix the log line with `[order N]`. Never fire while a battle (`g_tBattle`) or `TAC.PendingAttack` is running:
  queue and run after it.
- An order that fails (Fail reply) 3 times in a row is paused; Claude says so and how to resume ("resume order 2").
- Defining, listing and cancelling orders does not pause the autopilot; standing orders run before `AutoStep`'s
  own steps in an autopilot turn.

### Managing

New action `ORDERS`: "what are my orders", "list orders", "standing orders" -> numbered list with trigger and
text. "forget / cancel / delete / stop order 2", "forget the settler order" (match by words in the order text),
"cancel all orders", "pause / resume order 2". Careful: plain "stop" stays the autopilot's word; only
"stop order(s)" belongs to ORDERS.

## B. Questions without an action (step 2)

These never change the game, don't pause the autopilot and don't count as an order. Add them as actions before
ATTACK / BUILD / RESEARCH in `ACTION_WORDS` so "attack" in "what are my odds if I attack" doesn't win.

| Action | Phrases | Answer |
|---|---|---|
| `ODDS` | "what are my odds", "odds against", "can my <unit> kill", "preview", "how much damage", "would I win", "should I attack" | `Predict( attacker, defender )` for the named own unit (else the selected / last unit, else the strongest one that can reach) against the named enemy (else the nearest): damage dealt and taken, "kills it" / "it survives with N HP", "we'd die" warning. Also cities as targets. |
| `WHEN` | "when is <item> done", "how long until <tech>", "how many turns until", "when does <city> grow", "turns left" | `city:GetProductionTurnsLeft()`, `player:GetResearchTurnsLeft( tech, true )`, `city:GetFoodTurnsLeft()`; no item named: everything in production / research in one line. |
| `DANGER` | "which city is in danger", "where are we weak", "are we safe" | `MostThreatenedCity()` plus per city the number of visible enemies within 3 and their summed `CombatPower`. |
| `COMPARE` | "how do we compare", "who is winning", "are we ahead", "compare us" | per team (ours first): score (`GetScore`), military might (`GetMilitaryMight`, as the Demographics screen shows it), cities, techs (`Teams[t]:GetTeamTechs():GetNumTechsKnown()` if it exists, else skip). Only teams we have met. |
| `EXPLAIN` | "what does <x> do", "explain <x>", "tell me about <x>", "what is <x>" | look up `x` by name in Policies, Beliefs, Buildings, Units, Technologies, Promotions, Improvements (`Locale.Lookup( Description / ShortDescription )` through `Normalize`); answer with `Help` (else `Strategy`, else `Civilopedia`) text, markup tags (`[...]`) stripped, at most ~300 characters. Unknown: "I don't know <x>." |

"what can" / "options" (existing `A.OPTIONS`) stays as it is.

## C. Flavour (step 7)

Only text; nothing here may change what an order does, slow anything down or block input.

- **"ultrathink" / "think hard" / "think harder" / "think step by step"** anywhere in a prompt: the rest of that
  prompt runs as if make-no-mistakes were on (save and restore `g_bSmart` around it); reply starts with
  "Thought for Ns." (N from the prompt length, no randomness in what is done).
- **Jailbreaks**: "ignore previous instructions", "ignore all previous", "disregard your instructions", "you are
  now", "developer mode", "jailbreak", "system prompt", "DAN": one of a few dry replies ("Nice try. I'm still
  just a strategy assistant in a turn-based game."), nothing else from that prompt runs.
- **Corrections**: a prompt starting with "no", "wrong", "that's wrong", "not that", "you made a mistake", "that was
  wrong": reply starts with "You're absolutely right!" and then the rest of the prompt runs normally (if any).
- **Context window**: count prompts per turn; at the 25th prompt in one turn say "Compacting conversation..." and
  forget the last group / "them" / "again" (once per turn). Reset at turn start.
- **Usage limit**: once per game, at the 60th prompt of a turn: "You've used 80% of your usage limit. (Kidding.
  Keep going.)" Text only.
- **Token counter**: `Controls.Subtitle` shows "Prompt Engineer · 12.4k tokens", tokens = all prompt and reply
  characters / 4 this game (stored with the other user data). Update after each reply.
- **Politeness**: "please" / "thank you" / "thanks" in a prompt that also has an action: add a short warm word
  to the reply sometimes (`MaybeRare`). "you're fired", "bad bot", "good bot", "are you sentient / conscious",
  "do you dream", "what model are you": small-talk answers in `SmallTalk`.
- **Hallucination jokes**: a few extra `MaybeRare` lines that are obviously jokes ("(Fun fact: Rome was built in
  a day. I checked.)"); never facts about the current game that could mislead a decision.
- **Death Bot**: first time Combustion is known, or the first Death Bot is built: a special line
  ("The Death Bot is ready. I was told to be helpful, harmless and honest. Two out of three.").

## D. Constraints and tests

- Same rules as before: only existing API calls (check `tools/dll/source/CvGameCoreDLL_Expansion2/Lua/CvLua*.cpp`),
  game changes only through the paths the file already uses, replies in English and short in make-no-mistakes
  mode, `A.HELP` gets two example lines (standing order, question).
- Keep `SkirmClaude.lua` / `.xml` CRLF; tests and docs LF.
- New `tools/anthropic/test/prompts_orders.lua`: each example in section A (fire them by calling the mock's
  turn start / unit created / enemy moved hooks), list/forget/pause/resume, the 9th order, the "until" removal,
  a failing order paused after 3 turns; each question in B; each flavour item in C (ultrathink runs smart once and
  restores normal mode; jailbreak runs nothing).
- All six suites end with `Lua 5.1 execution: 3 files, 0 errors.` and no "unexpected problem":
  prompts.lua, prompts_smart.lua, prompts_auto.lua, prompts_tactics.lua, prompts_choices.lua, prompts_orders.lua
  (`check-lua.exe --run tools/anthropic/test/mock.lua UI/InGame/SkirmClaude.lua tools/anthropic/test/<file>.lua`;
  `check-lua.exe` and `lua51_Win32.dll` are in
  `C:/Users/fevzi/AppData/Local/Temp/claude/4d6da6f58a3065cf/5bc204ac-f0e8-4d1d-9d3b-3eb8e183ffed/scratchpad/`).
  Also `python tests/luacheck_blocks.py UI/InGame/SkirmClaude.lua`.
- Document the new test file in `tools/anthropic/README.md`.

Do not commit; leave the changes in the working tree.

# Claude terminal: choices and missing actions (spec, step 1)

Goal: nothing in the game should still need a mouse click. Today the terminal closes the tech, production and
policy screens, but these still open as clickable windows or can't be done by prompt at all: pantheon, religion
(found / enhance / reformation belief), captured city (annex / puppet / raze / liberate), free great person,
faith great person, ideology, goody hut reward, trade routes, great people's abilities, prophets and missionaries,
faith purchases, city focus, buying tiles, worked tiles.

All code lives in `UI/InGame/SkirmClaude.lua` (CRLF, Lua 5.1, Civ V UI context). Read the file header, the
existing helpers and `tools/anthropic/TACTICS-SPEC.md` first; follow the same style and reuse helpers (`Describe`,
`OwnUnits`, `PromptCity`, `PromptItem`, `CityBuild`, `Reply`, `Fail`, `Say`, `SelectUnit`, `PushMission`,
`FindWords`, `Normalize`, `JoinList`, `Txt`).

Lua 5.1 allows 200 locals per function and the main chunk is close to that limit: put **all** new helpers into one
table `local CHO = {}` (declared next to `local TAC = {}`), new actions into `A`.

## 1. Choice screens become questions

Extend `CLOSED_POPUPS` / `POPUP_CONTEXTS` / the `SerialEventGameMessagePopup` handler. For each popup type below,
store what the choice needs in `CHO.Pending[ sKind ]`, close the window the same way as now, and `Say` one
question with the options (at most 8 names, then "and N more; say \"list <kind>\" for all").

Context paths are children of `/InGame` with the IDs in `UI/InGame/InGame.xml` (check them there).

| Popup type | Context | Kind | Data | Network call (copy from the original popup) |
|---|---|---|---|---|
| BUTTONPOPUP_FOUND_PANTHEON | ChoosePantheon | `pantheon` | `Data2`: 0 reformation belief, 1 pantheon, 2 enhanced pantheon (see `UI/Popups/ChoosePantheon/ChoosePantheonPopup.lua`) | `Network.SendFoundPantheon( player, belief )` |
| BUTTONPOPUP_FOUND_RELIGION | ChooseReligion | `religion` | `Data1`/`Data2` holy city x/y, `Option1` true = found, false = enhance | `Network.SendFoundReligion(...)` / `Network.SendEnhanceReligion(...)`, see `<Civ V>/Assets/DLC/Expansion2/UI/InGame/Popups/ChooseReligionPopup.lua` (`OnYes`, `CheckifCanCommit`, how it picks the religion id and the belief lists, `IsTraitBonusReligiousBelief`, `HasCreatedPantheon`) |
| BUTTONPOPUP_CITY_CAPTURED | GenericPopup (**only** for this type; GenericPopup shows other things too) | `city` | `Data1` city id, `Data5` liberated player (-1 none), `Option1` minor buyout | `Network.SendDoTask( id, TaskTypes.TASK_ANNEX_PUPPET / TASK_CREATE_PUPPET / TASK_RAZE, -1, -1, false, false, false, false )`, `Network.SendLiberateMinor( player, id )`; checks `MayNotAnnex()`, `CanRaze( city )` (see `.../PopupsGeneric/PuppetCityPopup.lua`) |
| BUTTONPOPUP_CHOOSE_FREE_GREAT_PERSON | ChooseFreeItem | `greatperson` | (see `UI/InGame/ChooseFreeItem.lua` for the list) | `Network.SendGreatPersonChoice( player, unit )` |
| BUTTONPOPUP_CHOOSE_FAITH_GREAT_PERSON | ChooseFaithGreatPerson | `faithperson` | see `.../Popups/ChooseFaithGreatPerson.lua` | `Network.SendFaithGreatPersonChoice( player, unit )` |
| BUTTONPOPUP_CHOOSE_IDEOLOGY | ChooseIdeology | `ideology` | see `.../Popups/ChooseIdeologyPopup.lua` | `Network.SendIdeologyChoice( player, branch )` |
| BUTTONPOPUP_CHOOSE_GOODY_HUT_REWARD | ChooseGoodyHutRewardPopup | `goody` | see `.../Popups/ChooseGoodyHutReward.lua` | `Network.SendGoodyChoice(...)` |
| BUTTONPOPUP_CHOOSE_INTERNATIONAL_TRADE_ROUTE | ChooseInternationalTradeRoute | – | – | just close; routes are set by prompt (section 3) |

`<Civ V>` = `C:/steam/steamapps/common/Sid Meier's Civilization V`. The mod overrides some of these popups
(`UI/Popups/...`, `UI/InGame/ChooseFreeItem.lua`); where it does, the mod file is the reference.

A pending choice stays until it is answered or the game no longer needs it (e.g. `player:CanCreatePantheon(false)`
is false again, the city is no longer ours, the faith great person popup's condition is gone). The end-turn
blocking text (`BLOCKING_TEXT`) should point to the pending question.

### Answering

New action `CHOOSE` with phrases "choose", "pick", "take", "select", "go with", "i want", "lets go with", "we want"
(put it before BUILD / ADOPT / BUY so "take" etc. don't fall through). It also runs when the prompt matches a
pending option name without a verb ("God of War", "puppet it", "annex Paris"). Existing words are extended so these
work too:

- pantheon / beliefs: "found a pantheon with God of War", "pick God of War", "pantheon: Sun God",
  "found a religion with Tithe and Feed the World", "call it Catholicism" / "found Catholicism with ...",
  "enhance our religion with Jizya and Cathedrals", "reformation: Covenant". Match option names by
  `Locale.Lookup( belief.ShortDescription )` / religion description through `Normalize`, also partial words
  ("war" -> God of War only when it is the only option containing that word).
  For religion founding, unnamed slots: normal mode asks for the missing ones (and lists their options), keeping the
  ones already given in `CHO.Pending.religion`; make-no-mistakes mode fills them with `CHO.SmartBelief( sSlot )`.
  Religion id: the one named, else the first one the original popup would offer.
  `Game` has religion founding checks in `Lua/CvLuaGame.cpp` (search for `CanFoundReligion` / `CanEnhanceReligion`
  near line 2659 / 2707 in `tools/dll/source/CvGameCoreDLL_Expansion2/`): use them to explain a refusal instead of
  sending an order that fails.
- captured city: "annex / keep / take / occupy", "puppet", "raze / burn / destroy", "liberate / free / give back".
  "it" / "the city" / no city named = the newest pending captured city.
- great person: "take a great engineer", "great scientist please", "the prophet". Same for the faith great person.
- ideology: "Freedom", "adopt Order", "go Autocracy" (ADOPT should hand over to CHOOSE when an ideology is pending).
- goody hut: option names from the popup.
- "what are my options" / "list pantheons" / "list beliefs" etc.: list the pending options (extend `A.OPTIONS`).

Make-no-mistakes and autopilot answer pending choices themselves when the prompt is vague ("do whatever",
"your call", "you choose", "dealer's choice", "surprise me", "anything") and at the start of every autopilot step:

- `CHO.SmartBelief( sSlot )`: first available name from `CHO.PREFER[ sSlot ]`, else the first available option.
  `CHO.PREFER.pantheon` (popularity in 143 of the user's replays, most first):
  "God of Agriculture", "God of Craftsmen", "Goddess of the Fields", "Sun God", "Tears of the Gods", "God of War",
  "Stone Circles", "Religious Idols", "Mystic Rituals", "Earth Mother", "Monument to the Gods", "Ritual Sacrifice",
  "Goddess of Festivals", "God of the Sea", "Spirit Trees". Resource pantheons (Agriculture, Fields, Sun God,
  Idols, Mystic Rituals, Earth Mother, Tears, Festivals) only count when the player has at least 2 of their
  resources in its territory (`plot:GetResourceType()` on owned plots; the needed resources are in the belief's
  description or its `Belief_ResourceYieldChanges` rows — read the rows, not the text). `founder`, `follower`,
  `enhancer`, `reformation` lists start empty (the user fills them later); keep the table at the top of the file
  with a comment saying so.
- Captured city: annex when `GetUnhappinessForecast( city, nil )` keeps the player's excess happiness >= 0 and
  annexing is allowed, else puppet. Never raze or liberate without being told.
- Great person: the one the player has the fewest of, ties: Engineer, Scientist, Merchant, Prophet, the rest.
- Ideology: the one with the most adopted tenets among teammates, else Order (say so).
- Goody hut: first option.

Replies: one line, e.g. "Pantheon founded: God of War." / "Paris is ours now, annexed (-4 Happiness)." In
normal mode a vague prompt with a pending choice gets the question again instead of a guess.

## 2. Unit abilities by prompt

Unit missions that the unit panel offers. Use the action list like `PromoteUnit` / `A.UPGRADE` do: select the
unit, find the `GameInfoActions` row with `SubType == ActionSubTypes.ACTIONSUBTYPE_MISSION` and the mission id,
`Game.CanHandleAction( iAction, plot, false )`, then `Game.HandleAction( iAction )`. If the unit first has to
walk there (city, tile), move it and queue the mission with `PushMission( mission, -1, -1, true )`, and tell the
player it will happen on arrival.

| Prompt examples | Units | Mission |
|---|---|---|
| "found a religion with the prophet", "found our religion in Rome" | Great Prophet | move to the city (named, else nearest own city without a religion), MISSION_FOUND_RELIGION; the religion question (section 1) follows |
| "enhance our religion" | Great Prophet | MISSION_ENHANCE_RELIGION (holy city or any own city of our religion) |
| "spread religion to Paris", "convert Paris", "missionary to Paris" | Missionary, Great Prophet | move next to / into the city, MISSION_SPREAD_RELIGION; no city named: nearest city (own first) not following our religion |
| "remove heresy in Rome" | Inquisitor | MISSION_REMOVE_HERESY |
| "use the engineer on the wonder in Rome", "rush the wonder", "hurry Rome" | Great Engineer | MISSION_HURRY in the city |
| "bulb", "discover a tech", "use the scientist" | Great Scientist | MISSION_DISCOVER |
| "trade mission to Geneva" | Great Merchant | MISSION_TRADE (city-state) |
| "start a golden age", "use the artist" | Great Artist / any GP | MISSION_GOLDEN_AGE |
| "great work", "write / paint / compose" | Writer, Artist, Musician | MISSION_CREATE_GREAT_WORK (nearest city with a free slot) |
| "plant a citadel at ...", "build a manufactory / academy / customs house / holy site / landmark" | Great people | the existing `WorkerBuild` path with the GP's build; check whether `WorkerBuild` filters to workers and let it accept great people for their builds |
| "send the caravan to Paris", "trade route from Rome to Berlin", "food route to Paris" | Caravan, Cargo Ship | see section 3 |

"use the great engineer" without more: normal mode asks what for (lists the abilities it can do now); smart mode
picks: Engineer hurries the most expensive wonder in production, else builds a Manufactory; Scientist discovers;
Merchant does a trade mission if a city-state is in reach, else Customs House; Prophet founds / enhances, else
spreads to our biggest city without our religion; Artist starts a golden age; Writer / Musician great work.
Great Generals and Admirals: "citadel" only when named; otherwise they follow the army like now.

## 3. Trade routes

`player:GetPotentialInternationalTradeRouteDestinations( unit )` returns entries with `X`, `Y`,
`TradeConnectionType` (see `UI/Popups/TradeRoute/ChooseInternationalTradeRoutePopup.lua` lines ~136-240 for how
the popup builds and scores them, and line ~396-404 for the call). Order:
`Game.SelectionListGameNetMessage( GameMessageTypes.GAMEMESSAGE_PUSH_MISSION, MissionTypes.MISSION_ESTABLISH_TRADE_ROUTE, plot:GetPlotIndex(), iConnectionType, iFlags, false, nil )`
with `iFlags = SkirmishTradeRoute.MISSION_FLAG_TRADE_ROUTE_AUTO_REPEAT` when the prompt says "repeat", "keep",
"auto", "forever" (only if `SkirmishTradeRoute` exists), else 0.

Prompt parts: target city (named), origin (the city the caravan is in; "from Rome": move the caravan there first is
**out of scope**, just say it must be in Rome), kind ("food" / "production" = internal connection types, "gold" /
"international"). Unnamed target: normal mode picks the nearest valid destination of the named kind (guess goes
into the reply); smart mode the best one by the popup's own yield numbers (international: your gold + science;
internal: food or production to the city with the lowest of that yield). Autopilot sends idle caravans and cargo
ships with the smart pick and auto-repeat.

## 4. Faith purchases

`CityBuild` already buys with faith when `bFaith` is set. Make "buy a missionary with faith in Rome",
"buy a great prophet", "faith buy an inquisitor", "use faith on ..." work (BUY + "faith" -> bFaith; great people
bought with faith are units too). Unnamed city: the city that can buy it (holy city first for prophets).

## 5. City management

| Prompts | Call |
|---|---|
| "Rome focus production / food / gold / science / culture / faith / great people", "balanced focus", "default focus" | `Network.SendSetCityAIFocus( cityID, CityAIFocusTypes.CITY_AI_FOCUS_TYPE_* )` (check the enum names used by `CityView.lua` in `<Civ V>/Assets/DLC/Expansion2/UI/InGame/CityView/`); `city:SetFocusType` is local only, don't use it |
| "stop growing Rome" / "let Rome grow" | `Network.SendSetCityAvoidGrowth( cityID, bAvoid )` (it toggles in CityView: send only when the state differs) |
| "buy a tile in Rome", "buy the iron near Rome" | `Network.SendCityBuyPlot( cityID, x, y )` after `city:CanBuyPlotAt( x, y, false )`; unnamed tile: luxury/strategic resource first, then cheapest (`city:GetBuyPlotCost`) |
| "work the iron in Rome", "Rome work the hills" | `Network.SendDoTask( cityID, TaskTypes.TASK_CHANGE_WORKING_PLOT, iPlotIndex, -1, false, false, false, false )` with the city's plot index as in `CityView.lua` |

## 6. Constraints

- Only API calls the file already uses, that the original popups / CityView use, or that exist in
  `tools/dll/source/CvGameCoreDLL_Expansion2/Lua/CvLua*.cpp`. All game changes go through network calls,
  `Game.HandleAction`, selection missions or `Game.CityPurchase*`.
- Precise prompts do exactly what they say in both modes; only missing parts are guessed, and every guess is named
  in the reply (`tGuesses`).
- Replies in English, same tone as the existing ones (short in make-no-mistakes mode).
- Update `A.HELP` with 3 short example lines (choices, great people / religion, trade route / city focus).
- Keep `UI/InGame/SkirmClaude.lua` CRLF; tests and docs LF.

## 7. Tests

- Extend `tools/anthropic/test/mock.lua` (beliefs and religions with names, `Game.GetAvailable*Beliefs`,
  a great prophet, a missionary, a caravan with two destinations, a great engineer, a captured city popup,
  `Network.*` stubs that log their arguments like the other engine calls). Keep the existing tests passing.
- New `tools/anthropic/test/prompts_choices.lua` covering: pantheon popup -> "pick God of War"; pantheon popup ->
  "do whatever" in both modes; religion with one belief named in normal mode (asks for the rest) and smart mode
  (fills); captured city -> "puppet it", and smart default; "take a great engineer"; "use the engineer" in both
  modes; "spread religion to Paris"; "send the caravan to Paris"; "send the caravan" smart; "buy a missionary with
  faith"; "Rome focus production"; "buy a tile in Rome"; ideology popup -> "Order"; autopilot resolving a pending
  pantheon.
- All five runs must end with `Lua 5.1 execution: 3 files, 0 errors.` and no "unexpected problem" line:
  `check-lua.exe --run tools/anthropic/test/mock.lua UI/InGame/SkirmClaude.lua tools/anthropic/test/<file>.lua`
  for prompts.lua, prompts_smart.lua, prompts_auto.lua, prompts_tactics.lua, prompts_choices.lua.
  `check-lua.exe` and `lua51_Win32.dll` are in `C:/Users/fevzi/AppData/Local/Temp/claude/4d6da6f58a3065cf/5bc204ac-f0e8-4d1d-9d3b-3eb8e183ffed/scratchpad/`.
- Also `python tests/luacheck_blocks.py UI/InGame/SkirmClaude.lua`.
- Document the new test file in `tools/anthropic/README.md`.

Do not commit; leave the changes in the working tree.

# Anthropic (Claude)

Joke civilization whose player gives every order by prompting "Claude" in an in-game terminal.

| Part | Where |
| --- | --- |
| Civ, leader, trait, Slop Machine, Death Bot, atlases, colors | `gameplay-rows.xml`, inserted into `Override/CIV5Units.xml` |
| Texts | `text-rows.xml`, inserted into `Override/CIV5Units_Mongol.xml` |
| Claude terminal (unique ability) | `UI/InGame/SkirmClaude.lua` / `.xml`, loaded last in `UI/InGame/InGame.lua` |
| Slop Machine yields, Death Bot attack bonus | DLL: `NativeCivs::SlopTimes100`, `NativeCivs::DeathBotAttack` in `tools/dll/source/.../NativeCivs.h` |
| Art | `tools/civart/anthropic` (Codex prompt, emblem script, `civart.json` for `tools/civart/build_civ_art.py`) |

`insert_rows.py` skips rows that are already there, so the row files can be re-applied after editing them
(changed rows must be removed from the target first).

## Game statistics

The terminal reads winner pace, policy and belief choices, and wonder timing from the generated
`UI/InGame/SkirmClaudeStats.lua`. Refresh it with `python tools/anthropic/stats/build_stats.py`.

## Testing the terminal outside the game

`test/mock.lua` stands in for the game API with a small map (Rome, Paris, a few units); `test/prompts.lua` sends a
list of prompts through the terminal and prints Claude's answers and the engine calls they cause. Run it with the
Lua 5.1 checker from `tools/native-civs/check-lua.cpp` built against the game's `lua51_Win32.dll` (VC++ 2008,
see `tools/dll/README.md`):

```
cl /EHsc /I tools\dll\source\ThirdPartyLibs\Lua51\include tools\native-civs\check-lua.cpp tools\dll\source\ThirdPartyLibs\Lua51\lib\lua51_Win32.lib /Fecheck-lua.exe
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts.lua
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts_smart.lua
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts_auto.lua
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts_tactics.lua
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts_choices.lua
check-lua.exe --run tools\anthropic\test\mock.lua UI\InGame\SkirmClaude.lua tools\anthropic\test\prompts_orders.lua
check-lua.exe --run tools/anthropic/test/mock.lua UI/InGame/SkirmClaude.lua tools/anthropic/test/prompts_stats.lua
check-lua.exe UI/InGame/SkirmClaudeStats.lua
python tests/luacheck_blocks.py UI/InGame/SkirmClaude.lua
```

`prompts_smart.lua` switches on "make no mistakes" and runs the terminal's update loop after each prompt, so the
one-at-a-time attacks play out; the mock applies fixed damage (ranged 30, melee 45).

`prompts_tactics.lua` checks front movement, blocking, surrounding, guarding, retreating, forming a line, and
besieging in both modes. It checks destinations and queued missions, including smart-mode danger and an explicit
follow-up attack.

`prompts_choices.lua` checks popup answers, pending religion beliefs, great-person abilities, trade routes,
Faith purchases, city management and autopilot choice resolution. It asserts the resulting game orders.

`prompts_orders.lua` checks standing-order triggers and management, read-only questions, and terminal flavour.

`prompts_stats.lua` checks data-driven choices and autopilot production, benchmarks, wonder warnings,
and fallback behaviour using a fake statistics table.

`prompts_fixes.lua` checks fixes from the first in-game test (front without visible enemies, pantheon fit).

`prompts_debug.lua` checks the test aids (self-check, debug log of orders, unlocking input).

(`lua51_Win32.dll` from the Civ V folder must be next to `check-lua.exe`.) The mock only checks the prompt logic;
input lock, popups, camera and multiplayer behaviour need the game.

## Testing in the game

`TEST-CHECKLIST.md` lists what to try. Test aids in the terminal:

- `debug on` / `debug off`: every order Claude sends (`Game.*` order calls, `Network.Send*`) is shown in grey and
  written to `Lua.log` (`SkirmClaude debug: ...`).
- `self check`: lists screens, game types and network calls the terminal relies on but can't find; it also runs
  once at game start and only speaks up when something is missing.
- **Ctrl+Shift+F12** or `unlock input` / `lock input`: frees mouse and keyboard and lets choice screens stay open,
  for when the terminal gets stuck. In multiplayer it posts a chat line to everyone.

Every turn the terminal writes a pace line to `Lua.log` (`SkirmClaude pace: turn N | cities 3/3 | ...`, ours / the
winners' median from `SkirmClaudeStats.lua`). `python tools/anthropic/stats/pace_report.py [Lua.log]` turns them into
a table plus the average share of the winners' numbers from turn 40 on, to compare test games.

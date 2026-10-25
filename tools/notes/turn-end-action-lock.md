# Open task: no unit actions in the last seconds of the turn timer

Status: planned, not started (2026-10-25). Goal: fewer resyncs in big multiplayer games (6 players, 2 teams, war from first contact, many unit moves, Great Generals moved constantly).

## Idea

In the last ~5 seconds of the multiplayer turn timer, the local player cannot move or attack with units. A short notice explains why.

## Rules for the implementation

- **UI side only.** Swallow the local player's input before any command is sent: right-click move, left-click in move/attack target mode, the unit panel's action buttons, hotkeys, city ranged attacks. Nothing goes over the network, so nothing can desync.
- **Never in game logic** (`GameEvents.*`, anything that runs on every client). Wall-clock time differs between clients, so a time-based rule there would itself cause desyncs.
- An input path that is missed only stays unblocked; it does no harm.

## Open questions

- **Remaining time.** The shipped `CvGameCore_Expansion2.dll` has no Lua getter for the remaining turn time or the total turn length. Its strings only show `HasTurnTimerExpired`, `IsTurnTimerPaused`, `EndTurnTimerReset`, `EndTurnTimerPause`, `GetTurnSlice`, and `PreGame.GetPitbossTurnTime`. The base game's `ActionInfoPanel.lua` probably draws the timer bar from an engine event with a percentage (`Events.EndTurnTimerUpdate(percentComplete)`), but that is from memory and not verified. So the lock may have to be "last x % of the timer".
- **Does it help?** That orders at turn end cause resyncs is common experience in the Civ V community, not proven in code.

## Next steps

1. Read the base game's `Assets\UI\InGame\WorldView\ActionInfoPanel.lua` in the Civ V install and confirm how the timer is updated (event name, value, total length).
2. Build a test build that blocks moves and attacks after a configurable threshold and shows the notice.
3. Test in a real multiplayer game with the turn timer on.

## Related open points from the same review

- `UI/Popups/GoldScienceConvert/GoldScienceConvertPopup.lua` calls `Player:DoConvertGoldToScience` from a button. The DLL changes gold and science directly, without a network message, so every use desyncs. Not decided yet: hide the button in multiplayer, or add a DLL task like the `TASK_SKIRM_*` ones AutoPromo sends with `Network.SendDoTask`.
- Lobby defaults are already Quick Combat on, Quick Movement on, Simultaneous Turns on, Dynamic Turns off. Locking Quick Combat and Quick Movement so the host cannot turn them off was offered, not decided.

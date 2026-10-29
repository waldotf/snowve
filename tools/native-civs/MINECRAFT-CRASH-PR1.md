# Minecraft turn-change crash in PR1

Reported and investigated on 2026-10-29. PR1.1 corrects the identified invalid
notification payload; an in-game retest is still pending.

## Evidence

- The local game crash dump
  `civilizationv_403694_crash_2026_10_29T12_36_25C0.mdmp` records an access
  violation (`0xc0000005`, null read) in `CivilizationV.exe`.
- The loaded mod DLL path is `Assets/DLC/Malros-Native-Civs-PR1/`.
  Its installed bytes match the released PR1 DLL, SHA-256
  `168246deb9ad836b589977151dca6b9e0d393c81579e27a25f7114f1bf05a567`.
- At fault-time ESP + 12, the dump contains `0x4d435252` (`1296257618`), the
  private Minecraft notification tag passed in PR1's GameDataIndex field.
- The actual installed stock Expansion2
  `UI/InGame/WorldView/NotificationPanel.lua`, lines 343-350, treats
  `NOTIFICATION_GREAT_PERSON_ACTIVE_PLAYER` GameDataIndex as a unit type and
  calls `UI.GetUnitPortraitIcon(thisUnitType, ePlayer)`. Our tag is not a unit.

This establishes a concrete invalid unit-portrait request at the reported
turn-change path. The dump does not provide a fully symbolized engine call
stack, so successful gameplay after the correction still needs confirmation.

## Correction and checks

- Use `NOTIFICATION_GENERIC` and GameDataIndex `-1` in the native turn handler.
- Recognize the Creative notice by notification type, localized text/summary
  and the explicit empty data field; retain the turn stamp and player checks.
- Tests reject the old Great Person/tag combination and unrelated generic
  notices while accepting the new Creative notice.
- DLL compiles with 0 errors; its exports remain identical to the shipped DLL.
  All 74 UI Lua files pass Lua 5.1 parsing; staged Lua regression tests pass.
- PR1.1 DLL SHA-256:
  `3834081102aff6055829a9a2a1ce03e0b254b808d8ebb5837a6d3f381b285664`.
  Matching debug symbols are retained locally in `local/symbols/PR1.1/`.

Deliver the complete PR1.1 package because the notification producer and popup
adapter both changed. Do not install PR1 and PR1.1 side by side. No files in the
user's game installation were changed during this investigation.

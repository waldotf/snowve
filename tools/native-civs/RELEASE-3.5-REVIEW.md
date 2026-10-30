# B3.5 release review

- Repository AGENTS.md and installer publishing instructions reviewed.
- origin/skirm and origin/release/8.5.3-b3.4 resolve to 78e7cb7e; B3.5 tag was absent.
- Gameplay changes use XML for supported building yields, policy values and feature removal.
- Native hooks are limited to local population Unhappiness, the Legalism grant,
  church combat aura and exact additional pillage healing; legacy Dracula grants removed.
- Effective unit/improvement/promotion and localization rows checked. Two stale
  disabled-Temple help texts were corrected during review.
- XML parses, no nested Rows, no duplicate numeric row IDs. The art table's
  repeated PROJECTILE identifier is an existing composite-key value, not a new ID collision.
- Changed gameplay XML/Lua preserve CRLF; diff whitespace check passes with
  cr-at-eol for the package XML's existing CRLF representation.
- All 77 UI Lua files parse with Lua 5.1. Focused candidate C++ tests pass for
  local Unhappiness, Legalism timing/exclusions, church aura and pillage healing.
- Candidate x86 DLL compiled/linked with VC2008; DLL SHA-256:
  4b2311aa39510a49ec6a4423565c2f8392e763e780f2b16caff3d1140be0c3d7.
- All five current-version locations use 8.5.3-B3.5; older changelog entries retained.
- Installer code is unchanged, so its separate version does not change.
- No upstream tests/ checker was run. No live-game or human multiplayer test is claimed.
- No recorder or Quebec gameplay changes are included.

Archive and GitLab publication results are recorded in the task's final report.

# Project guidance

- Scope: this addon uses only the repository at `E:\wow\Bears-HP-Alarm`.
- Bears_HP_Alarm targets retail World of Warcraft (Midnight 12.1.5+) and also supports World of Warcraft: Forever (interface 16001). Do not add other Classic variants.
- The addon must be self-contained. Do not depend on other addons or libraries, and do not check for them. Use only Blizzard APIs. Do not add Ace libraries, `Libs/`, or externals to `.pkgmeta`.
- Do not use ElvUI libraries, code, or its `E` namespace, and do not add other UI frameworks.
- Keep the addon Lua 5.1 compatible.
- Health events are registered only while in combat. Do not run per-event or per-frame work outside combat, except for the minimap button and the options panel.
- Keep the folder name, TOC filename, addon name, and SavedVariables prefix (`BearsHPAlarmDB`) consistent.
- Primary target is World of Warcraft: Forever. Retail is supported when it works.
- On retail, `UnitHealth` and `UnitHealthMax` are secret in combat. Read health through `UnitHealthPercent` in that case, and guard with `issecretvalue` before comparing or doing arithmetic.
- The alarm must work during combat. Do not gate it on anything that is blocked in combat.
- Update `README.md` and `CHANGELOG.md` when behavior changes.

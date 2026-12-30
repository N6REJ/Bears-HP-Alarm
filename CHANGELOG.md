# Bears HP Alarm

## Unreleased

- feat: threshold is a slider again (10-50%, default 30%) in the plain options panel.
- chore: removed the Ace3 libraries. The addon has no dependencies and uses only Blizzard APIs.
- chore: health events are registered only while in combat, so the addon does no work outside combat.
- feat: README badges (WoW version, license, GitHub, CurseForge downloads and version) and CurseForge project ID 1919128 in the TOC.
- feat: initial release. Plays `Media/low-hp.wav` during combat when your health is at or below the threshold, 30% by default.
- feat: the alarm fires once per drop. It re-arms after health rises 5% above the threshold, and when combat ends.
- feat: entering combat while already below the threshold sounds the alarm immediately.
- feat: options panel with enable toggle, threshold slider (10-50%, default 30%), and Test alarm button. Also `/hpalarm` (or `/hpa`), `/hpalarm test`, and `/hpalarm toggle`.
- feat: movable minimap button. Left-click opens options, right-click turns the alarm on or off, and drag moves it. It can be hidden from the options panel.
- feat: addon icon and minimap icon (`Media/hp-alarm-icon.tga`).
- feat: screen flash when the alarm sounds, with a "Screen flash" option (on by default)
- feat: Test alarm button in options (Actions) plays the sound and screen flash. Also `/hpalarm test`.
- chore: alarm sound is now `Media/low-hp.mp3` (converted from the WAV, about 16 KB instead of 97 KB).

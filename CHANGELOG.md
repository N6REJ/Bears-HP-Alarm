# Bears HP Alarm

## 2026.12.30.4

- chore: removed the Screen flash option. The vignette is always on in combat, and the enable toggle turns the whole alarm on or off.

## 2026.12.30.3

- feat: the red tint is a soft radial vignette around the edges of the screen, so the middle stays clear. It pulses in combat.
- chore: Forever only. Retail (interface 120105) is removed from the TOC and the docs.

## 2026.12.30.2

- feat: pulsing red screen tint in combat when your health is at or below the threshold (10-50%, default 30%). The tint is drawn by the game from a health curve, so it works on Forever, where health is hidden from addons in combat.
- feat: options panel with enable toggle, threshold slider, screen flash toggle, minimap button toggle, Test flash button, and a debug log.
- feat: `/hpa debug` opens a copyable debug log that records health checks while it is open. `/hpa debug clear` empties it.
- feat: movable minimap button. Left-click opens options, right-click turns the alarm on or off, and drag moves it. It can be hidden from the options panel.
- feat: addon icon and minimap icon.
- chore: removed the alarm sound. The game doesn't let addons trigger a sound from health in combat on Forever, so the alarm is visual only.
- chore: removed the Ace3 libraries. The addon has no dependencies and uses only Blizzard APIs.
- chore: health events are registered only while in combat, so the addon does no work outside combat.

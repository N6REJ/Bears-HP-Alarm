# Bears-HP-Alarm

[![WoW Version](https://img.shields.io/badge/WoW-Forever%20%26%20Retail-darkgreen)](https://worldofwarcraft.blizzard.com/) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) [![GitHub](https://img.shields.io/badge/GitHub-Source-blue?logo=github)](https://github.com/N6REJ/Bears-HP-Alarm) [![CurseForge Project](https://img.shields.io/badge/CurseForge-Project%20Page-orange?logo=curseforge)](https://www.curseforge.com/wow/addons/bears-hp-alarm) [![CurseForge Downloads](https://img.shields.io/curseforge/dt/1919128?logo=curseforge&label=CurseForge%20Downloads)](https://www.curseforge.com/wow/addons/bears-hp-alarm) [![CurseForge Version](https://img.shields.io/curseforge/v/1919128?logo=curseforge&label=CurseForge%20Version)](https://www.curseforge.com/wow/addons/bears-hp-alarm)

A low HP warning for World of Warcraft. In combat, the screen pulses red when your health drops to a set percentage. The default is 30%.

## Features

- A pulsing red vignette around the edges of the screen while you are in combat and your health is at or below the threshold. The middle of the screen stays clear.
- Threshold slider from 10% to 50%, default 30%.
- Options panel with an enable toggle, a screen flash toggle, a minimap button toggle, a Test flash button, and a debug log.
- Movable minimap button: left-click opens options, right-click turns the alarm on or off, and drag moves it around the minimap.
- No dependencies. Uses only Blizzard APIs.

## Commands

- `/hpalarm` or `/hpa`: open options
- `/hpalarm test`: show the red flash for a few seconds
- `/hpalarm toggle`: turn the alarm on or off
- `/hpalarm debug`: open the debug log window, which records health checks while it is open
- `/hpalarm debug clear`: empty the debug log

## Limitations

Forever hides your health from addons in combat. The addon can't read the health number during a fight, so the alarm is visual only. It doesn't play a sound in combat. The red tint is drawn by the game from a health curve, and the addon never sees the value.

## Supported clients

- World of Warcraft: Forever (interface 16001), the primary target
- Retail (interface 120105), supported

## Installation

Copy the `Bears_HP_Alarm` folder into `Interface\AddOns`, or install from CurseForge once published.

## License

MIT. See `LICENSE`.

## Support

If you enjoy Bears HP Alarm, you can support development with a donation:

[![Donate with PayPal](https://img.shields.io/badge/Donate-PayPal-blue?logo=paypal)](https://www.paypal.me/BearLeeAble)

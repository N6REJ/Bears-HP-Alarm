# Bears-HP-Alarm

[![WoW Version](https://img.shields.io/badge/WoW-Forever%20%26%20Retail-darkgreen)](https://worldofwarcraft.blizzard.com/) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) [![GitHub](https://img.shields.io/badge/GitHub-Source-blue?logo=github)](https://github.com/N6REJ/Bears-HP-Alarm) [![CurseForge Project](https://img.shields.io/badge/CurseForge-Project%20Page-orange?logo=curseforge)](https://www.curseforge.com/wow/addons/bears-hp-alarm) [![CurseForge Downloads](https://img.shields.io/curseforge/dt/1919128?logo=curseforge&label=CurseForge%20Downloads)](https://www.curseforge.com/wow/addons/bears-hp-alarm) [![CurseForge Version](https://img.shields.io/curseforge/v/1919128?logo=curseforge&label=CurseForge%20Version)](https://www.curseforge.com/wow/addons/bears-hp-alarm)

Low HP alarm for World of Warcraft. Plays a warning sound during combat when your health drops to a set percentage. The default is 30%.

## Features

- Plays `Media/low-hp.mp3` when your health is at or below the threshold while you are in combat.
- Flashes the screen red when the alarm sounds (can be turned off in options).
- Fires once per drop. It re-arms after health rises 5% above the threshold, and after each combat.
- Entering combat while already below the threshold sounds the alarm right away.
- Options panel with an enable toggle, a threshold slider (10-50%, default 30%), a minimap button toggle, and a Test button.
- Movable minimap button: left-click opens options, right-click turns the alarm on or off, and drag moves it around the minimap.

## Commands

- `/hpalarm` or `/hpa`: open options
- `/hpalarm test`: play the alarm sound
- `/hpalarm toggle`: turn the alarm on or off

## Supported clients

- World of Warcraft: Forever (interface 16001), the primary target
- Retail (interface 120105), supported

## Installation

Copy the `Bears_HP_Alarm` folder into `Interface\AddOns`, or install from CurseForge or Wago once published.

## Development

The Ace3 libraries under `Libs/` are not stored in git. The packager fetches them at release time (see `.pkgmeta`). To run from a git checkout, copy `Libs/` from another Ace3-based addon or from the Ace3 SVN.

## License

MIT. See `LICENSE`.

## Support

If you enjoy Bears HP Alarm, you can support development with a donation:

[![Donate with PayPal](https://img.shields.io/badge/Donate-PayPal-blue?logo=paypal)](https://www.paypal.me/BearLeeAble)

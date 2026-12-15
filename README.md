# BazLoot

[![Forever 1.60.1](https://img.shields.io/badge/Forever-1.60.1-c69b3a)](https://www.curseforge.com/wow/addons/bazloot) [![Retail 12.1.7](https://img.shields.io/badge/Retail-12.1.7-0074e0)](https://www.curseforge.com/wow/addons/bazloot) [![Latest Release](https://img.shields.io/github/release-date/BazAddons/BazLoot?label=Latest%20Release&color=2ea44f)](https://github.com/BazAddons/BazLoot/releases/latest) [![website bazaddons.com](https://img.shields.io/badge/website-bazaddons.com-e8590c)](https://bazaddons.com)

Beautiful, animated loot popups for World of Warcraft: Forever, with Retail supported too.

## Features

- Popups for items you loot, items your group loots, money (looted, sold, mail, quest rewards, trades) and currencies.
- Styles: Glass, Dark panel, Quality ribbon, Minimal. Tint, opacity, quality borders, accent stripe, drop shadow, countdown bar.
- Motion: slide, rise, drop, pop, zoom or fade in; smooth, springy, elastic or bouncy; fade, slide, shrink or float away.
- Effects by rarity: pulsing glow, sweeping shine, sparkles, arrival flash.
- Repeats merge into one popup with a count bump. Hover pauses, Shift-click links, Ctrl-click previews, right-click dismisses.
- Detailed filters, never/always lists, combat handling and sounds by rarity.

## Commands

| Command | Does |
| --- | --- |
| `/bl` | Open settings |
| `/bl test` | Sample popups (`epic`, `legendary` for one) |
| `/bl unlock` / `/bl lock` | Show or hide the anchor to move popups |
| `/bl reset` | Default position |
| `/bl clear` | Dismiss every popup |

## Development

`python tests/run.py` compiles every file as Lua 5.1 and runs a smoke test against a stubbed client (needs `pip install lupa`).

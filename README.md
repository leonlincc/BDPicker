# BDPicker

An in-game card advisor and auto-picker for **Azeroth Survivors**.

中文说明见 [README.zh-CN.md](README.zh-CN.md)。

BDPicker reads the game's own `AZSCARDS` payload (no OCR, no screen reading), scores the 3–4 cards on
screen against your own priority rules, draws a red border / arrow on the recommended card, and can
auto-pick, auto-reroll, auto-skip and auto-banish for you.

> Unofficial fan-made addon. Not affiliated with the game's developer. Use at your own risk.

## Features

- **Priority rules** — match a card by `name + affix + rarity`, ordered top-to-bottom; the first hit wins.
- **Four build categories** — spells, rings, trinkets, amulets. Each build plan keeps its own rules
  *and* its own build lists, so switching a plan switches everything together.
- **Build plans are per class** — plans carry a class tag; the list only shows plans for the class you
  are currently playing.
- **Auto actions** — auto pick spell / gear, auto reroll, auto skip, auto banish (needs a cap and a
  banish charge), with a configurable step interval (min 1 s).
- **Caps** — per-spell / per-item target caps (level, damage, area, cooldown, absorb, crit, crit damage,
  duration). Stats are counted **for the current run only** and reset automatically when a new run starts.
- **Priority ordering by drag** — hold a row in the rule list for 0.3 s and drag; ↑↓ also works.
- **Main HUD** — draggable/resizable panel with `Min` / `Close` buttons; `/bdp show` reopens it.

## Install

1. Copy the `BDPicker` folder into
   `<Game Folder>\Interface\AddOns\BDPicker`.
2. The addon requires `AzerothSurvivors` (declared as a dependency).
3. In game, type `/reload`, then `/bdp config` to open the settings window.

## Commands

| Command | What it does |
| --- | --- |
| `/bdp` | Show help |
| `/bdp show` | Show the main panel |
| `/bdp hide` | Hide the main panel |
| `/bdp config` | Open the settings window |
| `/bdp auto spell on\|off` | Auto pick spells |
| `/bdp auto item on\|off` | Auto pick items |
| `/bdp reroll on\|off` | Auto reroll when nothing is prioritized |
| `/bdp skip on\|off` | Auto skip when rerolls are unavailable |
| `/bdp gold reroll on\|off` | Allow spending gold on rerolls |
| `/bdp gold skip on\|off` | Allow spending gold on skips |
| `/bdp gap 2` | Seconds between auto steps (1–60) |
| `/bdp min 50` | Do not auto pick below this score |
| `/bdp cap <name> <field> <value>` | Set a target cap |
| `/bdp pick` | Run one auto pick on the current hand (for testing) |
| `/bdp diag` | Diagnostics: which drivers are running, recent log |
| `/bdp pool` | Learned "spell → affix" table |
| `/bdp scale 0.85` | Settings window scale (0 = auto) |

## Localization

- Chinese clients (`zhCN` / `zhTW`): full Chinese UI (default).
- Any other locale: the UI switches to English automatically via `GetLocale()`.
  English coverage includes the main panel, chat messages, the help text, the "set up your build"
  prompt, the settings tabs, major buttons and stat/rarity names. Long explanatory tooltips fall back
  to Chinese for now.

## Compatibility

- WoW-API 3.3.5-style client (`## Interface: 30300`), Lua 5.1.
- No third-party libraries.

## License

MIT — see [LICENSE](LICENSE).

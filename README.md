# BDPicker

《艾泽拉斯幸存者·重生》（Azeroth Survivors Reborn）的卡牌顾问与自动选择插件。

BDPicker 读取游戏自己下发的 `AZSCARDS` 报文，按你自己设的优先级规则给屏上的 3–4 张卡打分，
在建议选的那张上画红框和箭头，并且可以代你自动选卡、自动刷新、自动跳过、自动放逐。

> 非官方插件，与游戏开发方无关。使用风险自负。

当前版本 **v2.16.50**。安装包见 [Releases](https://github.com/leonlincc/BDPicker/releases)。

## 功能

- **优先级规则** —— 按「名字 + 词条 + 稀有度」匹配，从上到下第一条命中即生效。
- **四类构筑** —— 技能 / 戒指 / 饰品 / 护符。每套构筑方案自带独立的规则 *和* 独立的构筑列表，切方案就整套切换。
- **构筑方案按职业区分** —— 方案带职业标签，列表里只显示当前职业的方案。
- **自动操作** —— 自动选技能 / 装备、自动刷新、自动跳过、自动放逐（需要先设上限并有放逐次数），每步间隔可调（最小 1 秒）。
- **目标上限** —— 技能 / 物品都能设等级、伤害、范围、冷却、吸收、暴击几率、暴击伤害、持续时间等上限。
  属性只统计**当前这一局**，新局自动清零。
- **长按拖动排序** —— 规则行按住 0.3 秒即可拖动改优先级，也能用 ↑↓。
- **主界面** —— 可拖动、可缩放的悬浮面板，带 `Min` / `Close` 按钮，`/bdp show` 可重新打开。

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/f1dd4196-8929-4443-aefd-2ee4c1e9a49b" />

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/8317b2f2-af05-4294-8f00-69f7e8d58211" />
<img width="528" height="250" alt="image" src="https://github.com/user-attachments/assets/e55fa944-67b7-4d8a-88a0-9492fad13181" />




这是挂机通宵的战绩：
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/1d28ddcd-a011-4e98-b6d3-7970245744d0" />



## 安装

1. 把 `BDPicker` 文件夹放进 `<游戏目录>\Interface\AddOns\BDPicker`。
2. 插件依赖 `AzerothSurvivors`（已在 toc 里声明）。
3. 进游戏 `/reload`，然后 `/bdp config` 打开设置窗口。

## 命令

| 命令 | 作用 |
| --- | --- |
| `/bdp` | 查看帮助 |
| `/bdp show` | 显示主窗口 |
| `/bdp hide` | 隐藏主窗口 |
| `/bdp config` | 打开设置窗口 |
| `/bdp auto spell on\|off` | 自动选技能 |
| `/bdp auto item on\|off` | 自动选装备 |
| `/bdp reroll on\|off` | 没有优先项时自动刷新 |
| `/bdp skip on\|off` | 刷不出来时自动跳过 |
| `/bdp gold reroll on\|off` | 允许花金币刷新 |
| `/bdp gold skip on\|off` | 允许花金币跳过 |
| `/bdp gap 2` | 自动操作每步之间的间隔（秒，1–60） |
| `/bdp min 50` | 低于该分不自动选 |
| `/bdp cap <名字> <字段> <数值>` | 设目标上限 |
| `/bdp pick` | 对当前这手牌手动执行一次自动选（测试用） |
| `/bdp diag` | 诊断：哪几条驱动在跑、最近日志 |
| `/bdp pool` | 查看已学到的「技能 → 词条」表 |
| `/bdp scale 0.85` | 设置窗口缩放（0 = 自动） |

## 语言

- 中文客户端（`zhCN` / `zhTW`）：完整中文界面（默认）。
- 其它语言：通过 `GetLocale()` 自动切成英文界面。英文覆盖主窗、聊天提示、帮助、构筑提醒弹窗、
  设置页页签与主要按钮、词条与稀有度名。少数长说明文字（tooltip 正文、上限面板的说明句）目前仍回退中文。

## 兼容性

- WoW API 3.3.5 风格客户端（`## Interface: 30300`），Lua 5.1。
- 不依赖任何第三方库。

## 许可

MIT，见 [LICENSE](LICENSE)。

---

# BDPicker

An in-game card advisor and auto-picker for **Azeroth Survivors Reborn**.

BDPicker reads the game's own `AZSCARDS` payload (no OCR, no screen reading), scores the 3–4 cards on
screen against your own priority rules, draws a red border / arrow on the recommended card, and can
auto-pick, auto-reroll, auto-skip and auto-banish for you.

> Unofficial fan-made addon. Not affiliated with the game's developer. Use at your own risk.

Current version **v2.16.50**. Installer: [Releases](https://github.com/leonlincc/BDPicker/releases).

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

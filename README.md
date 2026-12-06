# BDPicker

《艾泽拉斯幸存者·重生》（Azeroth Survivors Reborn）的卡牌顾问与自动选择插件。

BDPicker 读取游戏自己下发的 `AZSCARDS` 报文，按你自己设的优先级规则给屏上的 3–4 张卡打分，
在建议选的那张上画红框和箭头，并且可以代你自动选卡、自动刷新、自动跳过、自动放逐。

> 非官方插件，与游戏开发方无关。使用风险自负。

当前版本 **v2.16.84**。安装包见 [Releases](https://github.com/leonlincc/BDPicker/releases)。

## 功能

- **优先级规则** —— 按「名字 + 词条 + 稀有度」匹配，从上到下第一条命中即生效。
- **四类构筑** —— 技能 / 戒指 / 饰品 / 护符。每套构筑方案自带独立的规则 *和* 独立的构筑列表，切方案就整套切换。
- **构筑方案按职业区分** —— 方案带职业标签，列表里只显示当前职业的方案。
- **安全删除方案** —— 当前职业只剩一个方案时禁用删除；点「删除」后按钮变为「确认删除」，再点一次执行删除。删除后不自动选中其它方案，同一按钮变为「撤销」，可恢复刚删的方案（含规则、构筑列表和选中状态）；点击任意其它方案后按钮恢复为「删除」。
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
| `/bdp gold skip on\|off` | 跳过有金币奖励时才允许自动跳过（跳过本身不花金币） |
| `/bdp gap 2` | 自动操作每步之间的间隔（秒，1–60） |
| `/bdp min 50` | 低于该分不自动选 |
| `/bdp cap <名字> <字段> <数值>` | 设目标上限 |
| `/bdp pick` | 对当前这手牌手动执行一次自动选（测试用） |
| `/bdp diag` | 诊断：哪几条驱动在跑、最近日志 |
| `/bdp pool` | 查看已学到的「技能 → 词条」表 |
| `/bdp scale 0.85` | 设置窗口缩放（0 = 自动） |

主窗口底部统计口径：`刷新(已用/可用)` 中可用次数 = 本手免费刷新上限 + 已花金币刷新次数；
`跳过金币(N)` 是跳过手牌累计获得的金币，不是消耗。

### 排查用的选卡记录

WoW 插件不能写本地文件，记录保存在 `SavedVariables` 的 `BDPickerDebugDB.debugRuns` 中，
配置则保存在同一存档文件的 `BDPickerDB`（两个全局互相独立，但本客户端按插件文件夹名
合并写在 `BDPicker.lua` 里）：**每局一个独立条目**（`run0001-<时间戳>` 等），相当于一个按局分开的调试文件。

每局条目包含：

- 表头 `class`（职业）、角色/服务器、`version`（插件版本）、`bd`（本局构筑名、全部规则、focus、规则签名）。
- `events` 时间线：开局 `run_start`（含版本与完整规则快照），局中规则生效时的 `rules` 事件（签名前后对比）。
- `deals` 每手发牌快照：每次牌到达即记录全部牌面（名字、词条、稀有度、基础分/得分、命中规则及原因、护符优先级等）、资源上下文 `ctx`、决策依据与规则快照。被跳过、放逐、连续刷新的手也在其中。
- `hands` 选卡记录：真正选中的那一手，字段口径与 `deals` 一致，额外带 `pickIdx` / `pickName` / `source`。
- `actions` 动作时间线：刷新、跳过、放逐、**选卡**（含玩家手动点牌）按发生顺序记录，并附资源与关卡上下文。

**只保留最近 3 局**：新建一局时自动淘汰最旧的一局，循环覆盖，不再有 1GB 字节上限；
单局内不限手数。用 `/bdp debug on` 开启、`/bdp debug off` 关闭（默认关闭），`/bdp debug clear` 清空。
需要排查时，把 `WTF\\Account\\<账号>\\SavedVariables\\BDPicker.lua` 提供给助手，
并说明要取其中的 `BDPickerDebugDB` 段（同文件里的 `BDPickerDB` 是真实配置，如不便提供可自行删去该段）。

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

Current version **v2.16.84**. Installer: [Releases](https://github.com/leonlincc/BDPicker/releases).

## Features

- **Priority rules** — match a card by `name + affix + rarity`, ordered top-to-bottom; the first hit wins.
- **Four build categories** — spells, rings, trinkets, amulets. Each build plan keeps its own rules
  *and* its own build lists, so switching a plan switches everything together.
- **Build plans are per class** — plans carry a class tag; the list only shows plans for the class you
  are currently playing.
- **Safe plan deletion** — delete is disabled when only one plan is visible for the current class.
  Click `Delete` and the button becomes `Confirm Delete`; click again to delete. No other plan is
  auto-selected afterwards — the same button becomes `Undo` and restores the deleted plan with its
  rules, build lists and selected state. Clicking any other plan turns the button back to `Delete`.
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
| `/bdp gold skip on\|off` | Allow auto skipping only when the skip pays gold (skipping is free) |
| `/bdp gap 2` | Seconds between auto steps (1–60) |
| `/bdp min 50` | Do not auto pick below this score |
| `/bdp cap <name> <field> <value>` | Set a target cap |
| `/bdp pick` | Run one auto pick on the current hand (for testing) |
| `/bdp diag` | Diagnostics: which drivers are running, recent log |
| `/bdp pool` | Learned "spell → affix" table |
| `/bdp scale 0.85` | Settings window scale (0 = auto) |

The panel footer shows `Rerolls(used/available)`: available = free rerolls for this hand plus gold
rerolls already spent. `Skip gold(N)` is gold earned by skipping, not gold spent.

### Pick-debug records

Add-ons cannot write local files in WoW, so records live in `SavedVariables` under
`BDPickerDebugDB.debugRuns`, while config lives in `BDPickerDB` of the same file — this client names
the save after the addon folder, so both globals are written into `BDPicker.lua`. **One entry per run**
(`run0001-<timestamp>`, ...) — effectively one debug file per run. Each entry contains:

- Header: `class`, character/realm, addon `version`, and `bd` (build name, **all rules**, focus, rule signature).
- `events` timeline: `run_start` (with version and full rule snapshot), plus `rules` events when rules are applied mid-run (before/after signatures).
- `deals` per-deal snapshots: written the moment every hand arrives, with all cards (names, affixes, rarity, base/final score, matched rule and reason, amulet priority), resource `ctx`, decision rationale and rule snapshot. Skipped, banished and repeatedly rerolled hands are included.
- `hands` pick records: the hand actually picked, same card fields as `deals`, plus `pickIdx` / `pickName` / `source`.
- `actions` timeline: rerolls, skips, banishes and **picks** (including manual clicks) in order, with resource and level context.

No hand limit. **Only the latest 3 runs are kept**: starting a new run discards the oldest one,
cycling over — the old 1GB byte cap is gone.
Use `/bdp debug on` to enable and `/bdp debug off` to disable (off by default); `/bdp debug clear` wipes logs.
When debugging, provide `WTF\Account\<account>\SavedVariables\BDPicker.lua` to the assistant and ask
them to read its `BDPickerDebugDB` section (`BDPickerDB` in the same file holds your real builds;
you may remove that section before sending).

## 更新记录 / Changelog

### v2.16.84（2026-12-06）

- **调试日志改为最近 3 局循环覆盖**：新建一局时自动淘汰最旧的一局，只保留最近 3 局（`debugRuns` 带 `seq` 局号），取代原来的 1GB 字节软上限；不再出现 `truncated` 截断。
- **修正排查说明**：本客户端的 SavedVariables 按插件文件夹命名，`BDPickerDB`（配置）与 `BDPickerDebugDB`（日志）两个全局都写在 `SavedVariables\BDPicker.lua`；排查时提供该文件并取 `BDPickerDebugDB` 段，不再误指 `BDPickerDebugDB.lua`。

### v2.16.84 (English)

- **Debug logs keep the latest 3 runs**: starting a new run discards the oldest one (`debugRuns` now carries a `seq`), replacing the old 1GB byte cap; no more `truncated` cutoff.
- **Corrected troubleshooting docs**: this client names the save after the addon folder, so both `BDPickerDB` (config) and `BDPickerDebugDB` (logs) live in `SavedVariables\BDPicker.lua`. Provide that file and read its `BDPickerDebugDB` section; `BDPickerDebugDB.lua` does not exist.

### v2.16.83（2026-12-06）

- **每手发牌快照 `deals`**：每次牌到达即写一份完整快照（全部牌面/词条/分数/命中规则、资源上下文 `ctx`、决策与规则快照），不再只在选卡时记录。被跳过、放逐、连续刷新的手也能完整还原，整局可重放。
- **规则变更事件 `events`**：每局开头写一条 `run_start`（含插件版本、职业、方案、完整规则快照）；局中规则生效时追加 `rules` 事件（签名前后对比）。可据此还原"哪一刻用的是哪套规则"。
- **动作时间线补全**：选卡也写入 `actions`（此前只有刷新/跳过/放逐）；玩家在游戏界面手动点牌同样记为 `pick`；动作记录新增 `cardKind`、关卡/局内时间、`rc`/连刷/累计金币刷新等字段。
- 调试日志写入统一走 1GB 软上限检查；`CollectDebugHand` 让 `deals` 与 `hands` 的牌面字段口径完全一致。

### v2.16.83 (English)

- **Per-deal snapshots `deals`**: a full snapshot is written the moment each hand arrives (all cards/affixes/scores/matched rules, resource `ctx`, decision and rule snapshot), no longer only on pick. Skipped, banished and repeatedly rerolled hands are fully recoverable; the whole run can be replayed.
- **Rule-change events `events`**: each run starts with a `run_start` entry (addon version, class, build, full rule snapshot); applying rules mid-run appends a `rules` event (before/after signatures). You can tell exactly which rule set was active at any point.
- **Fuller action timeline**: picks now go into `actions` (previously only reroll/skip/banish); manual clicks in the game UI are recorded as `pick` too; action entries add `cardKind`, level/in-run time, `rc`/reroll chain/total gold rerolls.
- All debug writes share the 1GB soft cap; `CollectDebugHand` keeps `deals` and `hands` card fields identical.

### v2.16.82（2026-12-06）

- **调试日志独立存档**：debug 数据从 `BDPickerDB` 拆到独立的 `BDPickerDebugDB`（`## SavedVariables: BDPickerDB, BDPickerDebugDB`）。真实配置仍在 `BDPickerDB.lua`，排错日志单独在 `BDPickerDebugDB.lua`；出问题时只需发送后者，不会泄露构筑与规则。旧存档中的 debug 数据会自动迁移过去。
- **补齐每手选择记录**：每手记录新增 `ctx`（本手剩余免费刷新 `rr`、放逐 `bn`、刷新上限、金币、刷新费用 `rc`、跳过奖励 `sk`、累计跳过金币、金币刷新数、连刷数、最后动作），以及关卡/时间等上下文。
- **动作时间线**：刷新、跳过、放逐、选卡全部记入 `actions`；跳过的手没有选卡也会在下一手牌到达时补记，避免漏掉操作。
- `/bdp debug on` 开启时明确提示日志写入 `BDPickerDebugDB`。

### v2.16.82 (English)

- **Debug log in a separate save**: debug data moved from `BDPickerDB` to a dedicated `BDPickerDebugDB` (`## SavedVariables: BDPickerDB, BDPickerDebugDB`). Real config stays in `BDPickerDB.lua`; troubleshooting logs live in `BDPickerDebugDB.lua`, so you can send only the latter without exposing builds/rules. Old debug data is migrated automatically.
- **Fuller per-hand records**: each hand now stores `ctx` (remaining free rerolls `rr`, banishes `bn`, reroll cap, gold, reroll cost `rc`, skip reward `sk`, total skip gold, gold rerolls, reroll chain, last action) plus level/time context.
- **Action timeline**: rerolls, skips, banishes and picks are all recorded in `actions`; skipped hands (no pick) are flushed when the next hand arrives, so no action is lost.
- `/bdp debug on` now confirms logs go to `BDPickerDebugDB`.

### v2.16.61–v2.16.81（2026-12-06，豆包）

- 新增 `/bdp debug on|off|clear`：默认关闭，开启后逐手记录整手牌（卡名、词条、稀有度、分数、命中规则与规则快照），每局一个独立记录表，开头含职业、角色/服务器与本局使用的构筑（全部规则）。
- 新增排错日志 `dbgLog`（最近 500 条），记录刷新/跳过/金币流水等运行时细节。
- 通过按键与托盘按钮挂钩，修正手动刷新/跳过金币的计数捕获。

### v2.16.61–v2.16.81 (English, by Doubao)

- Added `/bdp debug on|off|clear` (off by default). When enabled, every hand is recorded with all cards (name, affixes, rarity, score, matched rule and rule snapshot), one table per run, headed by class, character/realm and the build in use (all rules).
- Added `dbgLog` (last 500 entries) for reroll/skip/gold-flow runtime details.
- Hooked keys and tray buttons to fix manual reroll/skip gold counting.

### v2.16.60（2026-12-05）

- 修复低优先级规则覆盖高优先级规则：最终选卡现在先比较规则优先级，只有同优先级才比较基础分/最终分，不再靠加分间接保证优先级。
- 修复高优先级护符被低优先级护符替换：`SameItem` 统一处理 `:`、`：`、`·`、`・` 与空格差异，并按规范 id / 技能后缀识别同一护符；护符防替换同时参考「构筑·护符」顺序和优先级规则，规则里有但构筑列表漏掉的护符也会受到保护。
- 修复调试记录整局为空：新局开始会重置手号去重状态；即使护符替换确认框拦住了第一次 pick，也会记录这一手的完整决策。
- 装备数据变化后自动重算当前手牌的护符防替换标记。

### v2.16.60 (English)

- Fixed low-priority rules overriding high-priority ones: the final pick now compares rule priority first and only uses scores as a tie-breaker within the same priority.
- Fixed high-priority amulets being replaced by lower-priority ones: `SameItem` now normalizes `:` / `：` / `·` / `・` and whitespace, and compares canonical ids or spell suffixes. Amulet protection reads both the amulet build order and priority rules, so an amulet missing from the build list is still protected when its rule exists.
- Fixed debug logs being empty for a whole run: the hand de-duplication state is reset for each new run, and a hand is logged even when the amulet replacement confirmation prevents the first pick from being sent.
- Amulet replacement flags are recalculated whenever gear data changes.

### v2.16.59（2026-12-05）

- 修复跨职业导入：独立导入与合并导入现在都会按当前职业校验物品/护符规则，法师专属护符不会再进入圣骑士方案。
- 修复载入清理失效：存档纠错改用严格物品集合（只含职业静态可出现的物品/护符，不再把“已出现”的观察项当合法目标），并严格按护符后缀对应技能判断职业归属。
- 若载入时职业数据尚未就绪，会在收到职业/技能数据后自动再清理一次。

### v2.16.59 (English)

- Fixed cross-class imports: both standalone and merge imports now validate item/amulet rules against the current class, so mage-only amulet rules no longer enter a paladin plan.
- Fixed save cleanup: sanitizing now uses a strict item set (only static class-valid items/amulets, excluding merely "seen" entries) and checks amulet spell ownership by suffix.
- If class data is not ready at load time, cleanup is retried automatically once spell data arrives.

### v2.16.58（2026-12-05）

- 导入构筑字符串时会先询问导入方式：「合并到当前方案」把勾选的构筑内容与优先级规则追加到当前方案末尾；「独立导入新方案」则用导入内容新建一个独立方案。
- 合并导入会沿用现有的类别勾选与职业校验：非本职业技能/技能规则仍会被跳过，构筑内容去重后追加。
- 当前未选中方案时，导入直接按「独立导入新方案」处理。

### v2.16.58 (English)

- Importing a build string now asks how to import: `Merge into current plan` appends the selected build entries and priority rules to the end of the current plan; `Import as new plan` creates a separate plan.
- Merge import honors the existing category checkboxes and class validation; off-class spells/rules are still skipped and build entries are de-duplicated before appending.
- When no plan is selected, import falls back to `Import as new plan`.

### v2.16.57（2026-12-05）

- 修复主面板统计：护符获取次数改用「规范 id + 显示名」双键计数；刷新次数统一为「本手免费已用 + 金币刷新数」口径；跳过金钱按客户端 `sk` 奖励字段直接累计，面板文案改为「跳过金币(N)」。
- 修复设置页：「刷新当前规则」按钮仅在规则有改动时显示。
- 改版选卡调试记录：`BDPickerDB.debugRuns` 每局一条，表头记录职业与完整 BD 规则，不限手数，单局 1GB 软上限；移除游戏内调试命令，仅用于读取存档后排查。
- BD 方案删除交互：当前职业只剩一个方案时禁用删除；原「删除」按钮按「删除 → 确认删除 → 删除后变撤销」状态切换；删除后不自动选中其它方案，点击其它方案后按钮恢复为「删除」。撤销会恢复方案规则、构筑列表与选中状态。

### v2.16.57 (English)

- Fixed panel stats: amulet pick counts now use canonical-id + display-name keys; reroll display uses a consistent "free used this hand + gold rerolls" formula; skip gold is accumulated directly from the client's `sk` reward field.
- Settings: "Refresh current rules" is shown only when rules are dirty.
- Reworked pick-debug records: `BDPickerDB.debugRuns`, one entry per run, class and full BD rules at the top, no hand limit, soft 1GB cap per run; in-game debug commands removed.
- Safer build-plan deletion: disabled when only one plan is visible; the same button cycles `Delete → Confirm Delete → Undo`; deletion leaves no plan selected, and clicking another plan restores the `Delete` button. Undo restores rules, build lists and selection.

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

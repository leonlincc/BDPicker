local P = BDPicker
if not P then return end

local EN = false
local loc
do
	local ok, v = pcall(GetLocale)
	if ok and type(v) == "string" and v ~= "" then
		loc = v
		EN = (v ~= "zhCN" and v ~= "zhTW")
	end
end
P.EN = EN
P.LOCALE = loc or "zhCN"

if not EN then
	function P.Translate(s) return s end
	return
end

local D = {
	["|cffffffff/bdp show|r        显示主窗口"] = "|cffffffff/bdp show|r        Show the panel",
	["|cffffffff/bdp hide|r        隐藏主窗口"] = "|cffffffff/bdp hide|r        Hide the panel",
	["|cffffffff/bdp config|r      打开配置窗口"] = "|cffffffff/bdp config|r      Open config window",
	["|cff888888以下为进阶项|r"] = "|cff888888Advanced|r",
	["|cffffffff/bdp auto 技能 on|off|r   自动选技能"] = "|cffffffff/bdp auto spell on|off|r  Auto pick spells",
	["|cffffffff/bdp auto 物品 on|off|r   自动选物品"] = "|cffffffff/bdp auto item on|off|r   Auto pick items",
	["|cffffffff/bdp reroll on|off|r     自动刷新（没有优先项时）"] = "|cffffffff/bdp reroll on|off|r     Auto reroll when nothing prioritized",
	["|cffffffff/bdp skip on|off|r       自动跳过（刷不出来时）"] = "|cffffffff/bdp skip on|off|r       Auto skip when out of rerolls",
	["|cffffffff/bdp gold reroll on|off|r 刷新允许花金币"] = "|cffffffff/bdp gold reroll on|off|r Allow gold for rerolls",
	["|cffffffff/bdp gold skip on|off|r   有金币奖励时才允许跳过"] = "|cffffffff/bdp gold skip on|off|r   Allow skip only when it pays gold",
	["|cffffffff/bdp gap 2|r     自动操作每一步之间的间隔（秒，最小 1）"] = "|cffffffff/bdp gap 2|r     Seconds between auto steps (min 1)",
	["|cffffffff/bdp min 50|r    低于该分不自动选"] = "|cffffffff/bdp min 50|r    Do not auto pick below this score",
	["|cffffffff/bdp cap 奉献 等级 10|r  设目标（等级/伤害/范围/冷却/吸收/暴击几率/暴击伤害/持续时间）"] = "|cffffffff/bdp cap Consecration level 10|r  Set a cap",
	["|cffffffff/bdp pick|r      手动对本手牌执行一次自动选（测试用）"] = "|cffffffff/bdp pick|r      Run one auto pick on this hand (test)",
	["|cffffffff/bdp diag|r      诊断：四条驱动是否在跑、日志"] = "|cffffffff/bdp diag|r      Diagnostics: drivers and log",
	["|cffffffff/bdp pool|r      查看已学到的「技能→词条」表"] = "|cffffffff/bdp pool|r      Learned spell to affix table",
	["|cffffffff/bdp scale 0.85|r 设置窗口缩放（0 = 自动）"] = "|cffffffff/bdp scale 0.85|r Config window scale (0 = auto)",

	["关闭主窗口：之后用 /bdp show 再打开"] = "Close the panel: reopen with /bdp show",
	["最小化 / 展开：只留标题栏和这一排开关"] = "Minimize / expand: keep only the title row and these toggles",
	["主窗口已关闭（/bdp show 可再打开）"] = "Panel closed (/bdp show to reopen)",
	["主窗口已打开"] = "Panel opened",
	["主窗口关闭"] = "Panel closed",
	["打开 BD Picker 设置面板"] = "Open BDPicker settings",
	["设置界面未加载"] = "Settings not loaded",
	["设置窗口缩放恢复自动"] = "Config scale back to auto",
	["设置窗口缩放 "] = "Config scale ",

	["|cff00ff88BD Picker|r  设置   |cff888888v"] = "|cff00ff88BDPicker|r  Config   |cff888888v",
	["构筑方案"] = "Build Plan",
	["优先级规则"] = "Priority Rules",
	["功能开关"] = "Toggles",
	["构筑"] = "Build",
	["局内"] = "In Run",
	["清空"] = "Clear",
	["技能"] = "Spell",
	["戒指"] = "Ring",
	["饰品"] = "Trinket",
	["护符"] = "Amulet",
	["装备"] = "Gear",
	["物品"] = "Item",
	["任意"] = "Any",
	["不限"] = "Any affix",
	["待命"] = "Idle",
	["方案"] = "Plan",
	["通用"] = "General",
	["全部"] = "All",
	["普通"] = "Common",
	["优秀"] = "Uncommon",
	["稀有"] = "Rare",
	["史诗"] = "Epic",
	["传说"] = "Legendary",

	["伤害"] = "Damage",
	["暴击几率"] = "Crit Chance",
	["暴击伤害"] = "Crit Damage",
	["范围"] = "Area",
	["冷却时间"] = "Cooldown",
	["冷却"] = "Cooldown",
	["吸收"] = "Absorb",
	["持续时间"] = "Duration",
	["目标"] = "Target",
	["治疗"] = "Healing",
	["移动速度"] = "Move Speed",
	["护甲"] = "Armor",
	["幸运"] = "Luck",
	["金币"] = "Gold",
	["经验值"] = "XP",
	["经验"] = "XP",
	["拾取范围"] = "Pickup Range",
	["每秒生命值"] = "Health per sec",
	["最大生命值"] = "Max Health",
	["生命值"] = "Health",
	["效果范围"] = "Radius",
	["生命回复"] = "Health Regen",
	["伤害减免"] = "Damage Reduction",
	["生命恢复"] = "Health Restore",
	["技能目标"] = "Spell Target",
	["传说护符"] = "Legendary Amulet",
	["新护符"] = "New Amulet",

	["保存上限"] = "Save Cap",
	["清空上限"] = "Clear Cap",
	["取消选择"] = "Deselect",
	["加入优先级规则"] = "to priority rules",
	["加入优先级"] = "Add to Priority",
	["加入优先级 · "] = "Add to Priority · ",
	["自动放逐（到上限后不再要这张卡）"] = "Auto banish (drop cards at cap)",
	["自动放逐（先填上限）"] = "Auto banish (set a cap first)",
	["自动放逐"] = "Auto banish",
	["自动选技能"] = "Auto pick spells",
	["自动选装备"] = "Auto pick gear",
	["自动刷新"] = "Auto reroll",
	["自动跳过"] = "Auto skip",
	["刷新用金币"] = "Paid rerolls",
	["跳过用金币"] = "Paid skips",
	["跳过奖励金币"] = "Gold-earning skips",
	["主窗字号"] = "Panel font",
	["每手最多刷新"] = "Max rerolls per hand",
	["自动间隔(秒)"] = "Step interval (s)",
	["自动操作间隔（秒）"] = "Step interval (s)",
	["输出到聊天框"] = "Output to chat",
	["清空当前方案"] = "Clear this plan",
	["清空词条学习"] = "Clear affix data",
	["新建"] = "New",
	["复制"] = "Copy",
	["删除"] = "Delete",
	["重新抽取"] = "Reroll",
	["全选"] = "All",
	["全不选"] = "None",
	["取消"] = "Cancel",
	["关闭"] = "Close",
	["最小"] = "Min",
	["展开"] = "Expand",
	["设置"] = "Settings",
	["一起删掉"] = "Delete both",
	["保存"] = "Save",

	["|cff888888建议|r |cff44ff44#%d|r"] = "|cff888888Pick|r |cff44ff44#%d|r",
	["|cff888888等待卡片…|r"] = "|cff888888Waiting for cards...|r",
	["|cff888888等待卡片…（已上翻 %d 行）|r"] = "|cff888888Waiting... (%d lines up)|r",
	["  |cff888888（综合评分·不自动）|r"] = "  |cff888888(score only, not auto)|r",
	["  |cff888888上次: |r"] = "  |cff888888Last: |r",
	["|cffff5555封顶：|r"] = "|cffff5555Capped: |r",
	[" |cffff5555封顶|r"] = " |cffff5555CAP|r",
	["|cff666666本局还没统计数据|r"] = "|cff666666No data this run yet|r",
	["|cff666666还没填上限|r"] = "|cff666666No caps set|r",
	["|cff888888未取到职业|r"] = "|cff888888Class unknown|r",

	["知道了，继续按算法选"] = "OK, keep using the algorithm",
	["|cffffcc00先设置自己的 BD|r"] = "|cffffcc00Set up your own build first|r",
	["现在还没有任何优先级规则，自动选择只能按算法综合评分推荐，不一定是你要的那张。\n"] = "No priority rules yet, so auto picking can only follow the algorithm's score - it may not pick what you want.\n",
	["建议先 /bdp config 打开设置窗，在「构筑方案」里排好技能 / 装备的优先级。\n"] = "Open /bdp config and put your spell / gear priorities into a build plan.\n",
	["点下面的按钮后，这一手及之后的自动选择会继续按算法进行。"] = "After you confirm, this hand and later ones keep using the algorithm.",

	["已把 "] = "Added ",
	["已把 %s 加入优先级规则"] = "Added %s to priority rules",
	["已移出 %s，并删掉 %d 条对应规则"] = "Removed %s and deleted %d rule(s)",
	["已删除当前构筑方案"] = "Deleted the current build plan",
	["至少要留一个构筑方案"] = "Keep at least one build plan",
	["已保存 %s 的目标：%s"] = "Saved cap for %s: %s",
	["已清空 "] = "Cleared ",
	[" 的目标"] = " cap",
	["先点一个技能或物品，再填它的上限"] = "Pick a spell or item first, then set its caps",
	["先点一个技能"] = "Pick a spell first",
	["新的一局：属性统计清零"] = "New run: run stats reset",
	["没有规则，按算法自动选"] = "No rules, auto picking by score",
	["没有规则，确认提示后才会自动选"] = "No rules: confirm the prompt first",
	["没有规则命中的卡，不会自动选"] = "No rule hit, not auto picked",
	["，本类暂无规则"] = ", no rules for this type",
	["综合评分推荐：%s%s（%s）"] = "Score pick: %s%s (%s)",
	["自动选卡"] = "Auto pick",
	["自动刷新（第 %d 次，%s）"] = "Auto reroll (#%d, %s)",
	["自动刷新（第 %d 次）"] = "Auto reroll (#%d)",
	["|cffffcc00自动刷新|r 第 %d 次（%s）"] = "|cffffcc00Auto reroll|r #%d (%s)",
	["自动放逐 #%d %s（%s）"] = "Auto banish #%d %s (%s)",
	["|cffff6666自动放逐|r #%d %s（已到目标上限）\n%s"] = "|cffff6666Auto banish|r #%d %s (cap reached)\n%s",
	["|cff44ff44自动选卡|r #%d %s（%s）\n%s"] = "|cff44ff44Auto pick|r #%d %s (%s)\n%s",
	["|cffff5555自动跳过|r（%s）"] = "|cffff5555Auto skip|r (%s)",
	["自动跳过（%s）"] = "Auto skip (%s)",
	["自动跳过%s"] = "Auto skip %s",
	["手动选 #%d %s（%s）"] = "Manual pick #%d %s (%s)",
	["规则·"] = "Rule·",
	["|cff888888规则·无（已达上限放逐）|r"] = "|cff888888Rule·none (banished at cap)|r",
	["|cff888888规则·无（按综合评分选）|r"] = "|cff888888Rule·none (score pick)|r",
	["命中第 %d 条优先级规则"] = "Matched priority rule #%d",
	["→ 自动选择就是这一张"] = "-> this is the auto pick",
	["综合评分 %d"] = "Score %d",
	["护符不换：%s 在构筑里排在「%s」之后，已佩戴的那件优先级更高"] = "Amulet kept: %s ranks below %s in the build",
	["点击 = 切到这套方案来编辑；局内选卡会按当前方案判定"] = "Click = switch to this plan for editing",
	["双击名字 = 改名（回车确认，Esc 放弃）"] = "Double-click the name to rename (Enter to confirm)",
	["这套方案里有 %d 条优先级规则"] = "%d priority rules in this plan",
	["构筑方案："] = "Build plan: ",
	["|cff888888%s %d 件|r"] = "|cff888888%s: %d items|r",
	["该技能、物品是基于算法推荐"] = "This pick follows the algorithm",

	["已获得"] = "owned",
	["未获得"] = "not owned",
	["已佩戴"] = "equipped",
	["已装备"] = "equipped",
	["当前数值："] = "Current: ",
	["当前：这一局还没拿到"] = "Now: not picked this run",
	["初始（图鉴基础）："] = "Base (catalog): ",
	[" · 每级 +"] = " / +",
	["每级 +"] = "per rank +",
	["这件没有静态数值表（游戏只给当前效果文本）"] = "No static stat table for this item (game only exposes its current effect text)",
	["初始：这件没有静态数值表（游戏只给当前效果文本）"] = "Base: no static stat table for this item (game only exposes its current effect text)",
	["目标+"] = "targets +",
	["范围+"] = "area +",
	["伤害+"] = "damage +",
	["点燃+"] = "burn +",
	["削弱+"] = "weaken +",
	["眩晕 "] = "stun ",
	["重置冷却"] = "reset cooldown",
	["构筑第 "] = "build slot ",
	[" 位"] = "",
	["现在还没有任何物品优先级规则，自动选装备只能按算法综合评分推荐，不一定是你要的那件。"] = "No item priority rules yet, so auto-pick falls back to the algorithm score and may not be the piece you want.",
	["点下面的按钮后，这一手及之后的自动选装备会继续按算法进行。"] = "After you confirm, this hand and later auto-picks keep using the algorithm.",
	["现在还没有任何技能优先级规则，自动选技能只能按算法综合评分推荐，不一定是你要的那张。"] = "No spell priority rules yet, so auto-pick falls back to the algorithm score and may not be the card you want.",
	["点下面的按钮后，这一手及之后的自动选技能会继续按算法进行。"] = "After you confirm, this hand and later auto-picks keep using the algorithm.",
	["BD 图标大小"] = "BD icon size",
	["主窗顶部 BD 图标条的图标边长（"] = "Icon edge length of the BD strip (",
	[" 像素，默认 26）。"] = " px, default 26).",
	["按住这个金色小方块左右拖动即可实时改变；图标放大后主窗卡片区会相应下移。"] = "Drag the gold handle left/right to change it live; the card area moves down as icons grow.",
	["长按生效，开始拖拽 %s（%s）"] = "Long-press armed, dragging %s (%s)",
	["已起拖：拖到右侧「优先级规则」列表松手 = 加入规则"] = "Dragging: release over the priority rules list to add it",
	["已起拖：把光标移到右侧「优先级规则」列表再松手"] = "Dragging: move the cursor onto the priority rules list, then release",
	["已对准优先级列表：松手就加入规则"] = "On the rules list: release to add it as a rule",
	["已对准优先级列表：松手追加到末尾"] = "On the rules list: release to append it at the end",
	["已把 %s 加入优先级规则（%s）"] = "Added %s to the priority rules (%s)",
	["没加上："] = "Could not add: ",
	["导出构筑"] = "Export build",
	["导入构筑"] = "Import build",
	["导入整个构筑"] = "Import whole build",
	["只导入技能/物品"] = "Import skills/items only",
}

local order = {}
for k in pairs(D) do order[#order + 1] = k end
table.sort(order, function(a, b) return #a > #b end)

local function Replace(s, key, val)
	local from, out = 1, {}
	while true do
		local a, b = string.find(s, key, from, true)
		if not a then break end
		out[#out + 1] = string.sub(s, from, a - 1)
		out[#out + 1] = val
		from = b + 1
	end
	if #out == 0 then return nil end
	out[#out + 1] = string.sub(s, from)
	return table.concat(out)
end

local cache = {}

function P.Translate(s)
	if type(s) ~= "string" or s == "" then return s end
	local hit = cache[s]
	if hit then return hit end
	local out = D[s]
	if not out then
		out = s
		for _, k in ipairs(order) do
			local v = Replace(out, k, D[k])
			if v then out = v end
		end
		if out == s then out = s end
	end
	cache[s] = out
	return out
end

do
	local ok, fs = pcall(function()
		local f = CreateFrame("Frame", nil, UIParent)
		local t = f:CreateFontString(nil, "OVERLAY")
		f:Hide()
		return t
	end)
	if ok and fs then
		local mt = getmetatable(fs)
		local idx = mt and mt.__index
		if type(idx) == "table" and idx.SetText then
			local old = idx.SetText
			idx.SetText = function(self, text)
				if type(text) == "string" then text = P.Translate(text) end
				return old(self, text)
			end
		end
	end
end

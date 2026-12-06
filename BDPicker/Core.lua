

local ADDON = "BDPicker"
local P = {}
BDPicker = P
P.VERSION = "2.16.84"

P.RARITY_CN = { [0] = "普通", [1] = "优秀", [2] = "稀有", [3] = "史诗", [4] = "传说" }
P.RARITY_COLOR = { [0] = "ffffffff", [1] = "ff1eff00", [2] = "ff0070dd", [3] = "ffa335ee", [4] = "ffff8000" }

P.WILD = "任意"

P.LINE_CN = {
	d = "伤害", c = "冷却时间", t = "目标", a = "范围", u = "持续时间",
	k = "暴击几率", m = "伤害", h = "治疗", b = "吸收",
}

P.SKILL_AFFIX_ORDER = {
	"伤害", "暴击几率", "暴击伤害", "范围", "冷却时间", "吸收", "持续时间", "目标", "治疗",
}

P.ITEM_AFFIX_ORDER = {
	"伤害", "暴击伤害", "暴击几率", "范围", "冷却时间", "吸收",
	"治疗", "持续时间", "最大生命值", "移动速度", "护甲", "幸运",
	"金币", "经验值", "拾取范围", "每秒生命值",
}

P.AFFIX_ORDER = P.SKILL_AFFIX_ORDER
P.AFFIXES = { "不限", "伤害", "暴击几率", "暴击伤害", "范围", "冷却时间", "吸收" }

P.AFFIX_LETTERS = {
	["伤害"] = { "d", "m" },
	["范围"] = { "a" },
	["暴击几率"] = { "k" },
	["暴击伤害"] = {},
	["冷却时间"] = { "c" },
	["吸收"] = { "b" },
	["治疗"] = { "h" },
	["持续时间"] = { "u" },
	["目标"] = { "t" },
}

P.AFFIX_TEXT = {
	["伤害"] = { "伤害" },
	["暴击几率"] = { "暴击几率" },
	["暴击伤害"] = { "暴击伤害" },
	["范围"] = { "效果范围", "范围" },
	["冷却时间"] = { "冷却" },
	["吸收"] = { "吸收" },
	["治疗"] = { "治疗" },
	["持续时间"] = { "持续时间" },
	["最大生命值"] = { "最大生命值", "生命值" },
	["移动速度"] = { "移动速度" },
	["护甲"] = { "护甲" },
	["幸运"] = { "幸运" },
	["金币"] = { "金币" },
	["经验值"] = { "经验" },
	["拾取范围"] = { "拾取范围" },
	["每秒生命值"] = { "每秒生命值", "生命回复" },
}

P.RARITY_OPTIONS = {
	{ label = "不限", v = -1 },
	{ label = "普通", v = 0 },
	{ label = "优秀", v = 1 },
	{ label = "稀有", v = 2 },
	{ label = "史诗", v = 3 },
	{ label = "传说", v = 4 },
}

local function AffixDefaults(order, on)
	local t = {}
	for _, name in ipairs(order) do t[name] = on end
	return t
end

local DEFAULTS = {
	autoSpell = false,
	autoItem = false,

	autoReroll = false,
	rerollUseGold = true,
	rerollMax = 2,
	autoSkip = false,
	skipUseGold = true,
	autoBanish = false,
	chatOut = true,
	panelFont = 11,
	legendBase = {},
	pickCount = {},
	autoPickRetry = 2,
	caps = {},
	acc = {},
	uiScale = 0,
	delay = 0.4,
	stepGap = 1,
	minScore = 0,
	rules = {},
	weights = { d = 1.2, c = 1.0, t = 1.2, a = 0.6, u = 0.8, k = 1.2, m = 1.2, h = 0.4, b = 0.3 },
	rarity = { [0] = 0, [1] = 15, [2] = 40, [3] = 75, [4] = 120 },
	newSpell = 20,
	keywords = {
		["暴击伤害"] = 1.1, ["暴击几率"] = 1.5, ["效果范围"] = 0.5, ["冷却时间"] = 1.0,
		["伤害减免"] = 1.0, ["持续时间"] = 0.8, ["最大生命值"] = 0.8, ["每秒生命值"] = 0.6,
		["生命恢复"] = 0.5, ["移动速度"] = 2.0, ["拾取范围"] = 0.2, ["技能目标"] = 1.0,
		["经验值"] = 0.3, ["伤害"] = 1.2, ["暴击"] = 1.2, ["范围"] = 0.5, ["冷却"] = 1.0,
		["金币"] = 0.3, ["治疗"] = 0.5, ["护甲"] = 0.6, ["幸运"] = 1.5, ["充能"] = 1.0,
		["目标"] = 1.0,
	},
	avoid = { ["闪避"] = -0.5, ["减速"] = -1.0, ["无法受到治疗"] = -3.0 },
seenItems = {},
itemAffixSeen = {},
pools = {},
	poolCount = {},

	skillAffix = AffixDefaults(P.SKILL_AFFIX_ORDER, true),
	itemAffix = (function()
		local on = {
			["伤害"] = true, ["暴击伤害"] = true, ["暴击几率"] = true, ["范围"] = true,
			["冷却时间"] = true, ["吸收"] = true, ["移动速度"] = true, ["幸运"] = true,
		}
		local t = {}
		for _, n in ipairs(P.ITEM_AFFIX_ORDER) do t[n] = on[n] or false end
		return t
	end)(),
}

-- 调试数据单独存到 BDPickerDebugDB，和真实配置 BDPickerDB 彻底分开：
-- 用户出问题时只需发 BDPickerDebugDB.lua，不会泄露构筑/规则等真实配置。
local DEBUG_DEFAULTS = {
	debug = false,
	debugRuns = {},
	debugSeq = 0,
	dbgLog = {},
}

function P.EnsureDebugDB()
	if type(BDPickerDebugDB) ~= "table" then BDPickerDebugDB = {} end
	local d = BDPickerDebugDB
	for k, v in pairs(DEBUG_DEFAULTS) do
		if type(v) == "table" then
			if type(d[k]) ~= "table" then d[k] = {} end
		elseif d[k] == nil then
			d[k] = v
		end
	end
	-- 迁移：豆包旧版把 debug 数据写在 BDPickerDB 里，搬到独立存档后清掉
	local db = BDPickerDB
	if type(db) == "table" then
		for _, k in ipairs({ "debugRuns", "debugSeq", "dbgLog" }) do
			if d[k] == nil or (type(d[k]) == "table" and next(d[k]) == nil) then
				if db[k] ~= nil then d[k] = db[k] end
			end
			db[k] = nil
		end
		if db.debug ~= nil then
			if d.debug == false then d.debug = db.debug and true or false end
			db.debug = nil
		end
	end
	return d
end

function P.EnsureDB()
	if type(BDPickerDB) ~= "table" then BDPickerDB = {} end
	P.EnsureDebugDB()
	local db = BDPickerDB
	for k, v in pairs(DEFAULTS) do
		if type(v) == "table" then
			if type(db[k]) ~= "table" then db[k] = {} end
			for k2, v2 in pairs(v) do
				if db[k][k2] == nil then db[k][k2] = v2 end
			end
		elseif db[k] == nil then
			db[k] = v
		end
	end
	if db.auto ~= nil then
		if db.auto then db.autoSpell, db.autoItem = true, true end
		db.auto = nil
	end
	if type(db.skillBonus) == "table" and #db.rules == 0 then
		local tmp = {}
		for name, v in pairs(db.skillBonus) do
			if type(name) == "string" and name ~= "" then
				table.insert(tmp, { name = name, v = tonumber(v) or 0 })
			end
		end
		table.sort(tmp, function(a, b) return a.v > b.v end)
		for _, e in ipairs(tmp) do
			table.insert(db.rules, { kind = "spell", name = e.name, affix = "不限", rarity = -1 })
		end
		db.skillBonus = nil
	end
	local ALIAS = { ["冷却"] = "冷却时间", ["持续时间"] = "持续时间", ["目标"] = "不限", ["治疗"] = "治疗" }
	local clean = {}
	for i = 1, #db.rules do
		local r = db.rules[i]
		if type(r) == "table" then
			if r.affix and ALIAS[r.affix] then r.affix = ALIAS[r.affix] end
			if r.rarity == nil then r.rarity = -1 end
			if not r.kind then r.kind = "spell" end
			if r.picks == nil then r.picks = 0 end

			if not r.lspell then
				local okE, e = pcall(P.ItemEntry, r.name)
				if okE and e and e.spell then
					r.lspell, r.len = e.spell, e.en
					r.name = P.LegendName(e)
				end
			end
			table.insert(clean, r)
		end
	end
	db.rules = clean

	if db.pos == nil then db.pos = "BOTTOMLEFT" end
	if db.x == nil then db.x = 12 end
	if db.y == nil then db.y = 150 end
	if db.show == nil then db.show = true end
	if db.panelScale == nil then db.panelScale = 1 end
	if db.winPos == nil then db.winPos = { point = "CENTER", rel = "CENTER", x = 0, y = 10 } end

	if type(db.focus) ~= "table" then db.focus = {} end
	do
		local migrated = nil
		for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
			if type(db.focus[cat]) ~= "table" then
				if cat == "spell" and #db.focus > 0 then
					migrated = db.focus
					db.focus = { spell = {} }
					for _, v in ipairs(migrated) do
						if type(v) == "string" and v ~= "" then table.insert(db.focus.spell, v) end
					end
				else
					db.focus[cat] = {}
				end
			end
		end
		for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
			local keep = {}
			for _, v in ipairs(db.focus[cat] or {}) do
				if type(v) == "string" and v ~= "" then table.insert(keep, v) end
			end
			db.focus[cat] = keep
		end
	end
	if type(db.slotOf) ~= "table" then db.slotOf = {} end

	if type(db.runSet) ~= "table" then db.runSet = {} end
	if type(db.offSet) ~= "table" then db.offSet = {} end
	for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
		if type(db.runSet[cat]) ~= "table" then db.runSet[cat] = {} end
		if type(db.offSet[cat]) ~= "table" then db.offSet[cat] = {} end
	end

	if db.showArrow == nil then db.showArrow = true end
	if db.showCardBorder == nil then db.showCardBorder = true end
	if db.arrowColor == nil then db.arrowColor = "red" end
	if db.borderColor == nil then db.borderColor = "red" end

	if type(db.builds) ~= "table" or #db.builds == 0 then
		db.builds = { { name = P.DefaultBuildName(), rules = db.rules, focus = db.focus } }
		db.buildIdx = 1
	end
	db.buildIdx = tonumber(db.buildIdx) or 1
	-- 0 表示删除后刻意不选中任何方案，重载时保持该状态。
	if db.buildIdx ~= 0 and not db.builds[db.buildIdx] then db.buildIdx = 1 end
	for i, b in ipairs(db.builds) do
		if type(b) ~= "table" then db.builds[i] = { name = "方案" .. i, rules = {} } end
		if type(b.rules) ~= "table" then b.rules = {} end
		if type(b.name) ~= "string" or b.name == "" then b.name = "方案" .. i end
		if type(b.cls) ~= "string" or b.cls == "" then b.cls = P.GuessBuildClass(b.name) end
		if type(b.focus) ~= "table" then b.focus = {} end
	end
	if db.buildIdx > 0 and db.builds[db.buildIdx] then
		db.builds[db.buildIdx].rules = db.rules
		if type(db.focus) ~= "table" then db.focus = {} end
		db.builds[db.buildIdx].focus = db.focus
	else
		if type(db.rules) ~= "table" then db.rules = {} end
		if type(db.focus) ~= "table" then db.focus = {} end
	end
end

function P.DefaultBuildName()
	local cls = (P.CurrentClassName and P.CurrentClassName()) or "通用"
	return cls .. " · 主方案"
end

function P.GuessBuildClass(name)
	local gens = AZS_GEN and AZS_GEN.classes
	if type(name) == "string" and type(gens) == "table" then
		for _, c in ipairs(gens) do
			local en = c.name or c.token
			local cn = (AZS_L and AZS_L[en]) or en
			if type(cn) == "string" and cn ~= "" and string.sub(name, 1, #cn) == cn then
				return c.token
			end
		end
	end
	return P.CurrentClassToken()
end

function P.Builds()
	return BDPickerDB and BDPickerDB.builds or {}
end

function P.CurrentBuild()
	local builds = P.Builds()
	return builds[BDPickerDB.buildIdx or 1]
end

function P.SwitchBuild(i)
	local db = BDPickerDB
	if not db.builds[i] then return false end
	if db.builds[db.buildIdx] then
		db.builds[db.buildIdx].rules = db.rules
		db.builds[db.buildIdx].focus = db.focus
	end
	db.buildIdx = i
	db.rules = db.builds[i].rules
	if type(db.builds[i].focus) ~= "table" then db.builds[i].focus = {} end
	db.focus = db.builds[i].focus
	P.Log("切换构筑方案 → %s", tostring(db.builds[i].name))

	if P.EnsureRulesInBuild then P.EnsureRulesInBuild() end
	P.OnDBChanged()
	return true
end

function P.AddBuild(name)
	local db = BDPickerDB
	local builds = db.builds
	local n = #builds + 1
	local entry = { name = name or (P.DefaultBuildName() .. " " .. n), rules = {}, cls = P.CurrentClassToken(), focus = {} }
	local current = builds[db.buildIdx]
	if current and type(db.rules) == "table" then
		current.rules = db.rules
		current.focus = db.focus
	end
	table.insert(builds, entry)
	db.buildIdx = #builds
	db.rules = entry.rules
	db.focus = entry.focus
	P.OnDBChanged()
	return entry
end

function P.DuplicateBuild()
	local db = BDPickerDB
	local src = db.builds[db.buildIdx]
	if not src then return nil end

	local copyRules = {}
	for i, r in ipairs(db.rules) do
		local t = {}
		for k, v in pairs(r) do t[k] = v end
		copyRules[i] = t
	end
	local copyFocus = {}
	for cat, list in pairs(db.focus or {}) do
		local t = {}
		for k, v in ipairs(list) do t[k] = v end
		copyFocus[cat] = t
	end
	local entry = { name = tostring(src.name) .. " 副本", rules = copyRules, cls = src.cls or P.CurrentClassToken(), focus = copyFocus }
	table.insert(db.builds, entry)
	db.buildIdx = #db.builds
	db.rules = entry.rules
	db.focus = entry.focus
	P.OnDBChanged()
	return entry
end

local function CopyBuildRules(src)
	local out = {}
	for i, r in ipairs(src or {}) do
		if type(r) == "table" then
			local c = {}
			for k, v in pairs(r) do c[k] = v end
			out[i] = c
		end
	end
	return out
end

local function CopyBuildFocus(src)
	local out = {}
	for cat, list in pairs(src or {}) do
		if type(list) == "table" then
			local c = {}
			for k, v in ipairs(list) do c[k] = v end
			out[cat] = c
		end
	end
	return out
end

local function CopyBuildEntry(b)
	if type(b) ~= "table" then return nil end
	local out = {}
	for k, v in pairs(b) do
		if k == "rules" then out[k] = CopyBuildRules(v)
		elseif k == "focus" then out[k] = CopyBuildFocus(v)
		else out[k] = v end
	end
	return out
end

-- 返回 undo 快照（truthy），便于设置页提供「撤销删除」。
-- noSelect=true 时删除后不自动选中其它方案（buildIdx=0），由设置页提供撤销入口。
function P.RemoveBuild(i, noSelect)
	local db = BDPickerDB
	if #db.builds <= 1 then return nil end
	i = i or db.buildIdx
	if not db.builds[i] then return nil end
	local originalIdx = tonumber(db.buildIdx) or 1
	if db.builds[originalIdx] and type(db.rules) == "table" then
		db.builds[originalIdx].rules = db.rules
		db.builds[originalIdx].focus = db.focus
	end
	local undo = {
		index = i,
		originalIdx = originalIdx,
		entry = CopyBuildEntry(db.builds[i]),
		prevRules = CopyBuildRules(db.rules),
		prevFocus = CopyBuildFocus(db.focus),
	}
	table.remove(db.builds, i)
	if noSelect then
		db.buildIdx = 0
		db.rules = {}
		db.focus = {}
	else
		local selected = originalIdx
		if i < selected then selected = selected - 1 end
		if selected > #db.builds then selected = #db.builds end
		if selected < 1 then selected = 1 end
		db.buildIdx = selected
		db.rules = db.builds[db.buildIdx].rules
		if type(db.builds[db.buildIdx].focus) ~= "table" then db.builds[db.buildIdx].focus = {} end
		db.focus = db.builds[db.buildIdx].focus
	end
	P.OnDBChanged()
	return undo
end

function P.RestoreBuild(undo)
	local db = BDPickerDB
	if type(undo) ~= "table" or type(undo.entry) ~= "table" then return false end
	if type(db.builds) ~= "table" then return false end
	local current = db.buildIdx or 1
	if db.builds[current] and type(db.rules) == "table" then
		db.builds[current].rules = db.rules
		db.builds[current].focus = db.focus
	end
	local idx = tonumber(undo.index) or (#db.builds + 1)
	if idx < 1 then idx = 1 end
	if idx > #db.builds + 1 then idx = #db.builds + 1 end
	local restored = CopyBuildEntry(undo.entry)
	if not restored then return false end
	table.insert(db.builds, idx, restored)
	local selected = tonumber(undo.originalIdx) or idx
	if selected < 1 then selected = 1 end
	if selected > #db.builds then selected = #db.builds end
	local b = db.builds[selected]
	if b then
		if selected == idx then
			b.rules = CopyBuildRules(undo.entry.rules)
			b.focus = CopyBuildFocus(undo.entry.focus)
		else
			b.rules = CopyBuildRules(undo.prevRules)
			b.focus = CopyBuildFocus(undo.prevFocus)
		end
		db.buildIdx = selected
		db.rules = b.rules
		db.focus = b.focus
	end
	P.OnDBChanged()
	return true
end

function P.RenameBuild(i, name)
	local db = BDPickerDB
	if not db.builds[i] or not name or name == "" then return false end
	db.builds[i].name = name
	P.OnDBChanged()
	return true
end

P.EXPORT_CATS = { "spell", "ring", "trinket", "amulet" }

local B64SET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function B64Enc(raw)
	local out = {}
	local n = #raw
	local i = 1
	while i <= n do
		local a = string.byte(raw, i) or 0
		local b = string.byte(raw, i + 1)
		local c = string.byte(raw, i + 2)
		local v = a * 65536 + (b or 0) * 256 + (c or 0)
		local i1 = math.floor(v / 262144) % 64
		local i2 = math.floor(v / 4096) % 64
		local i3 = math.floor(v / 64) % 64
		local i4 = v % 64
		out[#out + 1] = string.sub(B64SET, i1 + 1, i1 + 1) .. string.sub(B64SET, i2 + 1, i2 + 1) ..
			(b and string.sub(B64SET, i3 + 1, i3 + 1) or "=") ..
			(c and string.sub(B64SET, i4 + 1, i4 + 1) or "=")
		i = i + 3
	end
	return table.concat(out)
end

local B64MAP
local function B64Dec(txt)
	if not B64MAP then
		B64MAP = {}
		for k = 1, 64 do B64MAP[string.byte(B64SET, k)] = k - 1 end
	end
	local out = {}
	local buf, bits = 0, 0
	local n = #txt
	for i = 1, n do
		local ch = string.byte(txt, i)
		if ch and B64MAP[ch] then
			buf = buf * 64 + B64MAP[ch]
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local p = math.floor(buf / (2 ^ bits)) % 256
				out[#out + 1] = string.char(p)
				buf = buf % (2 ^ bits)
			end
		end
	end
	return table.concat(out)
end

local function EscTok(v)
	v = tostring(v or "")
	v = string.gsub(v, "%%", "%%25")
	v = string.gsub(v, "%|", "%%7C")
	v = string.gsub(v, ",", "%%2C")
	return v
end

local function UnescTok(v)
	v = string.gsub(tostring(v or ""), "%%7C", "|")
	v = string.gsub(v, "%%2C", ",")
	v = string.gsub(v, "%%25", "%%")
	return v
end

function P.ExportBuildText(i)
	local idx = i or (BDPickerDB.buildIdx or 1)
	local b = P.Builds()[idx]
	if not b then return nil, "没有选中的构筑" end
	local live = (idx == (BDPickerDB.buildIdx or 1))
	local parts = { "BDP2", "b" .. EscTok(b.name), "c" .. EscTok(b.cls or "") }
	for _, cat in ipairs(P.EXPORT_CATS) do
		local list = ((live and BDPickerDB.focus or b.focus) or {})[cat] or {}
		local names = {}
		for _, n in ipairs(list) do names[#names + 1] = EscTok(n) end
		parts[#parts + 1] = "f" .. cat
		parts[#parts + 1] = table.concat(names, ",")
	end
	for _, r in ipairs((live and BDPickerDB.rules or b.rules) or {}) do
		if type(r) == "table" and r.name then
			parts[#parts + 1] = "r" .. (r.kind or "spell")
			parts[#parts + 1] = EscTok(r.name) .. "," .. tostring(tonumber(r.rarity) or -1) .. "," ..
				EscTok(r.affix or "不限") .. "," .. tostring(tonumber(r.picks) or 0) .. "," ..
				(r.last and "1" or "0")
		end
	end
	local plain = table.concat(parts, "|")
	return "BDP2:" .. B64Enc(plain)
end

function P.DecodeBuildText(text)
	if type(text) ~= "string" then return nil, "内容是空的" end
	local src = string.gsub(text, "%s", "")
	if src == "" then return nil, "内容是空的" end
	if string.sub(src, 1, 5) == "BDP2:" then
		local plain = B64Dec(string.sub(src, 6))
		if string.sub(plain, 1, 4) ~= "BDP2" then return nil, "构筑串损坏（解码后不是 BDPicker 格式）" end
		src = plain
	end
	if string.sub(src, 1, 4) ~= "BDP2" then return nil, "不是 BDPicker 的构筑串（应以 BDP2 开头）" end
	local toks = {}
	for t in string.gmatch(src, "[^|]+") do toks[#toks + 1] = t end
	if toks[1] ~= "BDP2" then return nil, "版本标记不对" end
	local out = { name = nil, cls = nil, focus = {}, rules = {} }
	for _, cat in ipairs(P.EXPORT_CATS) do out.focus[cat] = {} end
	local i = 2
	while toks[i] do
		local t = toks[i]
		local head = string.sub(t, 1, 1)
		if head == "b" then
			out.name = UnescTok(string.sub(t, 2))
			i = i + 1
		elseif head == "c" then
			out.cls = UnescTok(string.sub(t, 2))
			i = i + 1
		elseif head == "f" then
			local cat = string.sub(t, 2)
			if not out.focus[cat] then out.focus[cat] = {} end
			local lst = toks[i + 1] or ""
			for n in string.gmatch(lst, "[^,]+") do
				if n ~= "" then out.focus[cat][#out.focus[cat] + 1] = UnescTok(n) end
			end
			i = i + 2
		elseif head == "r" then
			local kind = string.sub(t, 2)
			local body = toks[i + 1] or ""
			local name, rarity, affix, picks, last = string.match(body, "^([^,]*),([^,]*),([^,]*),([^,]*),?([^,]*)$")
			if name and name ~= "" then
				out.rules[#out.rules + 1] = {
					kind = (kind == "item") and "item" or "spell",
					name = UnescTok(name),
					rarity = tonumber(rarity) or -1,
					affix = UnescTok(affix or "不限"),
					picks = tonumber(picks) or 0,
					last = (last == "1") and true or nil,
				}
			end
			i = i + 2
		else
			i = i + 1
		end
	end
	if not out.name or out.name == "" then return nil, "缺少构筑名字" end
	return out
end

function P.UniqueBuildName(base)
	base = tostring(base or "导入方案")
	local builds = P.Builds()
	local exists = {}
	for _, b in ipairs(builds) do exists[tostring(b.name or "")] = true end
	if not exists[base] then return base end
	local n = 2
	while exists[base .. " · 导入" .. n] do n = n + 1 end
	return base .. " · 导入" .. n
end

function P.SpellInClass(name)
	local list = P.Catalog("spell")
	if #list == 0 then return true end
	for i = 1, #list do
		if list[i].name == name then return true end
	end
	return false
end

function P.ImportBuildData(data, mode, opts)
	if type(data) ~= "table" then return false, "内容解析失败" end
	opts = opts or {}
	local cats = opts.cats
	local function On(cat)
		if type(cats) ~= "table" then return true end
		return cats[cat] ~= false
	end
	local db = BDPickerDB
	local cur = P.CurrentClassToken()
	local itemToken = cur or data.cls
	local res = { added = 0, skippedSpell = 0, skippedRules = 0, classBad = false }
	if data.cls and data.cls ~= "" and cur and data.cls ~= cur then
		res.classBad = true
		local okName, cname = pcall(ClassName, data.cls)
		res.clsName = (okName and cname) or data.cls
	end

	if mode == "build" then
		if db.builds[db.buildIdx] then
			db.builds[db.buildIdx].rules = db.rules
			db.builds[db.buildIdx].focus = db.focus
		end
		local focus = {}
		for _, cat in ipairs(P.EXPORT_CATS) do
			focus[cat] = {}
			local src = (data.focus or {})[cat] or {}
			if On(cat) then
				for _, n in ipairs(src) do
					if cat == "spell" and (res.classBad or not P.SpellInClass(tostring(n))) then
						res.skippedSpell = res.skippedSpell + 1
					else
						focus[cat][#focus[cat] + 1] = n
					end
				end
			end
		end
		local rules = {}
		for _, r in ipairs(data.rules or {}) do
			local isSpell = (r.kind or "spell") == "spell"
			local allowed
			if isSpell then
				allowed = On("spell") and not res.classBad and P.SpellInClass(tostring(r.name or ""))
			else
				allowed = (On("ring") or On("trinket") or On("amulet"))
					and P.ItemRuleAllowed(tostring(r.name or ""), itemToken)
			end
			if allowed then
				rules[#rules + 1] = r
			else
				res.skippedRules = res.skippedRules + 1
				if isSpell then res.skippedSpell = res.skippedSpell + 1 end
			end
		end
		local base = data.name
		if res.classBad then base = tostring(base) .. " · 仅物品" end
		local entry = {
			name = P.UniqueBuildName(base),
			cls = res.classBad and (cur or data.cls) or (data.cls or cur),
			focus = focus,
			rules = rules,
		}
		table.insert(db.builds, entry)
		for _, cat in ipairs(P.EXPORT_CATS) do
			if type(entry.focus[cat]) ~= "table" then entry.focus[cat] = {} end
		end
		res.name = entry.name
		P.OnDBChanged()
		return true, res
	end

	if mode == "merge" then
		local current = db.builds[db.buildIdx]
		if not current then return false, "当前没有选中的方案，无法合并" end
		local mergeToken = current.cls or cur
		current.rules = db.rules
		current.focus = db.focus

		local focus = db.focus
		if type(focus) ~= "table" then focus = {}; db.focus = focus; current.focus = focus end
		for _, cat in ipairs(P.EXPORT_CATS) do
			if type(focus[cat]) ~= "table" then focus[cat] = {} end
			local seen = {}
			for _, v in ipairs(focus[cat]) do seen[tostring(v)] = true end
			if On(cat) then
				for _, n in ipairs((data.focus or {})[cat] or {}) do
					if cat == "spell" and (res.classBad or not P.SpellInClass(tostring(n))) then
						res.skippedSpell = res.skippedSpell + 1
					elseif not seen[tostring(n)] then
						focus[cat][#focus[cat] + 1] = n
						seen[tostring(n)] = true
						res.added = res.added + 1
					end
				end
			end
		end

		local rules = db.rules
		if type(rules) ~= "table" then rules = {}; db.rules = rules; current.rules = rules end
		local addedRules = 0
		for _, r in ipairs(data.rules or {}) do
			local isSpell = (r.kind or "spell") == "spell"
			local allowed
			if isSpell then
				allowed = On("spell") and not res.classBad and P.SpellInClass(tostring(r.name or ""))
			else
				allowed = (On("ring") or On("trinket") or On("amulet"))
					and P.ItemRuleAllowed(tostring(r.name or ""), mergeToken)
			end
			if allowed then
				local c = {}
				for k, v in pairs(r) do c[k] = v end
				rules[#rules + 1] = c
				addedRules = addedRules + 1
			else
				res.skippedRules = res.skippedRules + 1
				if isSpell then res.skippedSpell = res.skippedSpell + 1 end
			end
		end
		res.rulesAdded = addedRules
		current.rules = rules
		current.focus = focus
		P.OnDBChanged()
		return true, res
	end

	local focus = db.focus
	if type(focus) ~= "table" then focus = {}; db.focus = focus end
	for _, cat in ipairs(P.EXPORT_CATS) do
		if type(focus[cat]) ~= "table" then focus[cat] = {} end
		local seen = {}
		for _, v in ipairs(focus[cat]) do seen[tostring(v)] = true end
		if On(cat) then
			for _, n in ipairs((data.focus or {})[cat] or {}) do
				if cat == "spell" and (res.classBad or not P.SpellInClass(tostring(n))) then
					res.skippedSpell = res.skippedSpell + 1
				elseif not seen[tostring(n)] then
					focus[cat][#focus[cat] + 1] = n
					seen[tostring(n)] = true
					res.added = res.added + 1
				end
			end
		end
	end
	P.OnDBChanged()
	return true, res
end

function P.BDSpellSet(token)
	local groups = AZS_GEN and AZS_GEN.spells
	if type(groups) ~= "table" then return nil end
	local list = groups[token or P.CurrentClassToken()]
	if type(list) ~= "table" then return nil end
	local set = {}
	for _, sp in ipairs(list) do
		if type(sp) == "table" and sp.name then set[(P.LStr and P.LStr(sp.name)) or tostring(sp.name)] = true end
	end
	if next(set) == nil then return nil end
	return set
end

function P.BDClassToken()
	local db = BDPickerDB
	local b = db and db.builds and db.builds[db.buildIdx or 1]
	if type(b) == "table" and type(b.cls) == "string" and b.cls ~= "" then return b.cls end
	return P.CurrentClassToken()
end

function P.BDItemSet(token)
	if type(AZS_GEN) ~= "table" or type(AZS_GEN.spells) ~= "table" then return nil end
	token = token or P.BDClassToken()
	local set = {}
	local ok, list = pcall(P.ItemEntries, token)
	if ok and type(list) == "table" then
		for _, e in ipairs(list) do
			if e and e.name then set[tostring(e.name)] = true end
			if e and e.en then set[tostring(e.en)] = true end
			if e and e.spell then set[P.LegendName(e)] = true end
		end
	end
	local okC, cat = pcall(P.Catalog, "item", token)
	if okC and type(cat) == "table" then
		for _, e in ipairs(cat) do
			if e and e.name then set[tostring(e.name)] = true end
		end
	end
	if next(set) == nil then return nil end
	return set
end

-- 严格规则校验集合：只取当前职业静态可出现的物品/护符，不把“已出现”的观察项当合法目标。
function P.ItemRuleSet(token)
	if type(AZS_GEN) ~= "table" or type(AZS_GEN.spells) ~= "table" then return nil end
	token = token or P.BDClassToken()
	local set = {}
	local ok, list = pcall(P.ItemEntries, token)
	if ok and type(list) == "table" then
		for _, e in ipairs(list) do
			if type(e) == "table" then
				if e.en and e.en ~= "" then
					set[tostring(e.en)] = true
					local zh = (P.LStr and P.LStr(tostring(e.en))) or nil
					if zh and zh ~= "" then set[tostring(zh)] = true end
				end
				if e.zh and e.zh ~= "" then set[tostring(e.zh)] = true end
				if e.spell then
					local ln = P.LegendName(e)
					if ln and ln ~= "" then set[tostring(ln)] = true end
					local szh = (P.SpellZhName and P.SpellZhName(e.spell)) or nil
					if szh then
						if e.en then set[tostring(e.en) .. ":" .. tostring(szh)] = true end
						if e.zh then set[tostring(e.zh) .. ":" .. tostring(szh)] = true end
					end
				end
			end
		end
	end
	if next(set) == nil then return nil end
	return set
end

function P.ItemRuleAllowed(name, token, set)
	name = tostring(name or "")
	if name == "" then return false end
	token = token or P.CurrentClassToken()
	if not token then return true end
	set = set or P.ItemRuleSet(token)
	if not set then return true end
	if set[name] then return true end
	local base, suffix = P.SplitLegend(name)
	if suffix then
		local key = (P.SpellKeyByName and P.SpellKeyByName(suffix)) or nil
		if key and P.ClassHasSpell(key, token) and (not base or base == "" or set[base]) then return true end
	end
	return false
end

function P.SanitizeBD()
	local db = BDPickerDB
	if type(db) ~= "table" then return 0, 0 end
	local liveToken = P.CurrentClassToken()
	P._sanitizePending = (P.ItemRuleSet(liveToken) == nil) and true or nil
	if P.CleanStoredNames then pcall(P.CleanStoredNames) end
	if P.CoerceLastRules then pcall(P.CoerceLastRules) end
	if P.ResetStatSnapshot then pcall(P.ResetStatSnapshot) end
	local itemSet = P.BDItemSet()
	local gen = AZS_GEN
	if type(gen) ~= "table" or type(gen.spells) ~= "table" then itemSet = nil end
	local removedS, removedI = 0, 0

	local function prune(list, kind, spellSet, items, token)
		if type(list) ~= "table" then return end
		local i = #list
		while i >= 1 do
			local nm = tostring(list[i])
			local bad = false
			if kind == "spell" then
				bad = (spellSet ~= nil) and (not spellSet[nm])
			else
				bad = (items ~= nil) and not P.ItemRuleAllowed(nm, token, items)
			end
			if bad then
				table.remove(list, i)
				if kind == "spell" then removedS = removedS + 1 else removedI = removedI + 1 end
			end
			i = i - 1
		end
	end

	local function pruneRules(list, spellSet, items, token)
		if type(list) ~= "table" then return end
		local i = #list
		while i >= 1 do
			local r = list[i]
			if type(r) == "table" and r.name then
				local nm = tostring(r.name)
				local bad
				if (r.kind or "spell") == "spell" then
					bad = (spellSet ~= nil) and (not spellSet[nm])
			else
				bad = (items ~= nil) and not P.ItemRuleAllowed(nm, token, items)
			end
			if bad then
				table.remove(list, i)
				removedS = removedS + 1
				end
			end
			i = i - 1
		end
	end

	local function clean(root, cls)
		if type(root) ~= "table" then return end
		local spellSet = cls and P.BDSpellSet(cls) or nil
		local itemSetCls = cls and P.ItemRuleSet(cls) or nil
		for _, cat in ipairs(P.EXPORT_CATS) do
			prune(root.focus and root.focus[cat], (cat == "spell") and "spell" or "item", spellSet, itemSetCls, cls)
		end
		pruneRules(root.rules, spellSet, itemSetCls, cls)
	end

	for _, b in ipairs(db.builds or {}) do
		if type(b) == "table" then clean(b, b.cls) end
	end
	local curB = db.builds and db.builds[db.buildIdx]
	local curToken = P.CurrentClassToken()
	local spellSetLive = P.BDSpellSet(curToken)
	if not (curB and curB.focus == db.focus) then
		if type(db.focus) == "table" then
			local itemSetLive = P.ItemRuleSet(curToken)
			for _, cat in ipairs(P.EXPORT_CATS) do
				prune(db.focus[cat], (cat == "spell") and "spell" or "item", spellSetLive, itemSetLive, curToken)
			end
		end
	end
	if not (curB and curB.rules == db.rules) then pruneRules(db.rules, spellSetLive, P.ItemRuleSet(curToken), curToken) end

	local rS, rI = removedS, removedI
	if rS > 0 or rI > 0 then
		P.OnDBChanged()
		pcall(Print, string.format("存档纠错：移除 %d 个不属于本职业的技能/规则、%d 个无效物品", rS, rI))
	end
	if type(db.itemNames) == "table" then
		for en, zh in pairs(db.itemNames) do
			if zh == en then db.itemNames[en] = nil end
		end
	end
	local merged = P.MergeDuplicateRules and (P.MergeDuplicateRules() or 0) or 0
	if merged > 0 then
		pcall(Print, string.format("存档纠错：合并 %d 条重复的同一件装备规则", merged))
	end
	if P.HarvestLegendBases then
		local learned = P.HarvestLegendBases() or 0
		if learned > 0 then pcall(P.Log, "学到 %d 条护符中文基名", learned) end
	end
	return rS, rI
end

P.CATS = {
	{ key = "spell", label = "技能", rule = "spell" },
	{ key = "ring", label = "戒指", rule = "item" },
	{ key = "trinket", label = "饰品", rule = "item" },
	{ key = "amulet", label = "护符", rule = "item" },
}
function P.CatLabel(cat)
	for _, c in ipairs(P.CATS) do if c.key == cat then return c.label end end
	return "技能"
end
function P.RuleKind(cat)
	return (cat == "spell") and "spell" or "item"
end

P.ITEM_SLOT_BY_KEY = {
	["accuria"] = "ring",
	["archimtiros"] = "ring",
	["ashen_band"] = "ring",
	["blooddrinker"] = "ring",
	["dark_iron"] = "ring",
	["devoured"] = "ring",
	["dragonslayer"] = "ring",
	["elder_council_signet"] = "ring",
	["elementium_signet"] = "ring",
	["quick_strike"] = "ring",
	["seal_damned"] = "ring",
	["spell_power"] = "ring",
	["abomination_jar"] = "trinket",
	["bell_of_enraging_resonance"] = "trinket",
	["blackhand"] = "trinket",
	["bloodlust_brooch"] = "trinket",
	["carrot"] = "trinket",
	["chosen"] = "trinket",
	["crusade"] = "trinket",
	["darkmoon_volcano"] = "trinket",
	["deathbringer"] = "trinket",
	["dragonspine"] = "trinket",
	["earthstrike"] = "trinket",
	["eldre_thalas"] = "trinket",
	["foreign_object"] = "trinket",
	["fury_of_angerforge"] = "trinket",
	["greatness"] = "trinket",
	["guldan_skull"] = "trinket",
	["heart_of_ignacious"] = "trinket",
	["hoj"] = "trinket",
	["hourglass"] = "trinket",
	["insignia"] = "trinket",
	["lifegiving"] = "trinket",
	["madness"] = "trinket",
	["onyxia_blood"] = "trinket",
	["phylactery"] = "trinket",
	["remote"] = "trinket",
	["soulstone"] = "trinket",
	["star_of_mystaria"] = "trinket",
	["tep"] = "trinket",
	["theralions_mirror"] = "trinket",
	["tsunami"] = "trinket",
	["violet_eye"] = "trinket",
	["war_horn"] = "trinket",
	["animated_chain"] = "amulet",
	["darkmoon"] = "amulet",
	["dragonwrath"] = "amulet",
	["enlightenment"] = "amulet",
	["eye_of_hakkar"] = "amulet",
	["fallen_dragon"] = "amulet",
	["fangs_of_the_father"] = "amulet",
	["fire_lord"] = "amulet",
	["jeklik"] = "amulet",
	["malice_stone"] = "amulet",
	["mark_of_fordring"] = "amulet",
	["onyxia_tooth"] = "amulet",
	["prestor"] = "amulet",
	["shadowmourne"] = "amulet",
	["south_seas_kelp"] = "amulet",
	["steadfast_might"] = "amulet",
	["talvash"] = "amulet",
	["thoridal"] = "amulet",
	["valanyr"] = "amulet",
	["vek_nilash"] = "amulet",
	["warglaives"] = "amulet",
	["woven_ivy"] = "amulet",
}

P.LEGEND_AMULETS = {
	{ spell = "adrenaline_rush", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "aimed_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "anti_magic_shell", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "arcane_barrage", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "arcane_explosion", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "arcane_missiles", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "arcane_power", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "arcane_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "auto_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "avengers_shield", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "avenging_wrath", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "backstab", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "barkskin", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "battle_shout", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "berserk", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "black_arrow", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "black_ox_statue", en = "Amulet of the Ancients", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "blackout_kick", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "blade_dance", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "blade_flurry", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "bladestorm", en = "Amulet of the Ancients", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "blast_wave", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "blizzard", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "blood_boil", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "bloodlust", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "bloodrage", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "bloodthirst", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "blur", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "breath_of_fire", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "chain_lightning", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "chains_of_ice", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "chaos_bolt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "chaos_nova", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "chaos_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "charging_ox_wave", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "chi_burst", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "chi_explosion", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "chi_orbit", en = "Amulet of the Ancients", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "chi_wave", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "chimera_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "circle_of_healing", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "cleave", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "cloak_of_shadows", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "collapsing_star", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "concussive_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "cone_of_cold", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "consecration", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "consume", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "corruption", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "crackling_jade_lightning", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "crusader_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "curse_of_agony", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "darkness", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "death_and_decay", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "death_coil", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "death_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "deep_freeze", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "demo_shout", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "demon_spikes", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "demonic_empowerment", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_13" },
	{ spell = "demons_bite", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "devouring_plague", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "dh_metamorphosis", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "dispersion", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "divine_shield", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "divine_storm", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "dk_death_coil", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "dragons_breath", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "drain_life", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "earth_shock", en = "Earthshatter Seal", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "entangling_roots", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "envenom", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "eviscerate", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "execute", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "exorcism", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "expel_harm", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "exploding_keg", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "explosive_shot", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "explosive_trap", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "eye_beam", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "faerie_fire", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "fan_of_knives", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "fear", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "fel_devastation", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "fel_rush", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "felblade", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "feral_spirit", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "fiery_brand", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "fire_blast", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "fire_nova", en = "Cinderheart Pendant", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "fireball", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "fists_of_fury", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "flame_shock", en = "Emberwake Pendant", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "flamestrike", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "fortifying_brew", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "frost_nova", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "frost_shock", en = "Winter's Embrace", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "frost_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "frost_trap", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "frostbolt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "frostfire_bolt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "ghostly_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "gouge", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "hammer_of_justice", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "hammer_of_the_righteous", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "hammer_of_wrath", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "haunt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "healing_sphere", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "heart_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "hellfire", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "heroic_throw", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "heroism", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "holy_fire", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "holy_light", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "holy_nova", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "holy_shield", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "holy_shock", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "holy_wrath", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "horn_of_winter", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "howling_blast", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "hundred_hand_slap", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "hunters_mark", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "hurricane", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "ice_barrier", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "ice_block", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "ice_lance", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "icebound_fortitude", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "icy_touch", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "icy_veins", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "immolate", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "immolation_aura", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "immolation_trap", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "insect_swarm", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "invoke_xuen", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "jab", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "judgement", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "keg_smash", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "kidney_shot", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "kill_command", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "kill_shot", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "killing_spree", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "lacerate", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "lava_burst", en = "Magmaheart Pendant", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "lava_lash", en = "Cinderlash Pendant", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "leg_sweep", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "lightning_bolt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "lightwell", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "living_bomb", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "magma_totem", en = "Amulet of the Ancients", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "mana_tea", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "mangle", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "metamorphosis", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "mind_blast", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "mind_flay", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "mind_sear", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "mirror_image", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "moonfire", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "mortal_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "multi_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "mutilate", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "obliterate", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "penance", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "pestilence", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "plague_strike", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "polymorph", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "power_infusion", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "psychic_scream", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "pw_shield", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "pyroblast", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "rain_of_fire", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "rapid_fire", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "redemption", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "regrowth", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "rejuvenation", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "rend", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "renew", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "renewing_mist", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "ring_of_peace", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "riptide", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "rising_sun_kick", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "rockbiter", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "rupture", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "rushing_jade_wind", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "sacred_shield", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "scourge_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "seal_fate", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "searing_pain", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "searing_totem", en = "Amulet of the Ancients", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "serpent_sting", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "shadow_bolt", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "shadowflame", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "shadowfury", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "shear", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "shield_slam", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "shield_wall", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "shockwave", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "shred", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "sigil_of_flame", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "sigil_of_misery", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "sinister_strike", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "slice_and_dice", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "smite", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "song_of_chiji", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "soul_cleave", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "soul_fire", en = "Charm of the Fated Hour", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "spectral_sight", en = "Eye of Leotheras", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "spinning_crane_kick", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "spirit_bomb", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "starfall", en = "Stormcaller's Amulet", icon = "INV_Jewelry_Necklace_AhnQiraj_02" },
	{ spell = "starfire", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "steady_shot", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "storm_earth_and_fire", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "stormstrike", en = "Eye of the Tempest", icon = "INV_Jewelry_Necklace_16" },
	{ spell = "strike_of_the_windlord", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "summon_gargoyle", en = "The Legionlord's Medallion", icon = "INV_Jewelry_Necklace_23" },
	{ spell = "sw_pain", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "swipe", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "the_hunt", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "thorns", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "throw_glaive", en = "Talisman of the Tempest", icon = "INV_Jewelry_Necklace_30Naxxramas" },
	{ spell = "thunder_clap", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "tiger_palm", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "tigereye_brew", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "touch_of_death", en = "The Reaper's Amulet", icon = "INV_Jewelry_Necklace_27Naxxramas" },
	{ spell = "typhoon", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "unholy_blight", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "unstable_affliction", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "vampiric_touch", en = "Pendant of the Plague", icon = "INV_Jewelry_Necklace_28Naxxramas" },
	{ spell = "vengeful_retreat", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "victory_rush", en = "Medallion of the Bladestorm", icon = "INV_Jewelry_Necklace_18" },
	{ spell = "void_metamorphosis", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "void_ray", en = "Breath of the Black Dragon", icon = "INV_Jewelry_Necklace_19" },
	{ spell = "volley", en = "Amulet of the Inferno", icon = "INV_Jewelry_Necklace_AhnQiraj_04" },
	{ spell = "whirling_dragon_punch", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "whirlwind", en = "Heart of the Earthshaker", icon = "INV_Jewelry_Necklace_AhnQiraj_03" },
	{ spell = "wild_growth", en = "The Eternal Talisman", icon = "INV_Jewelry_Necklace_21" },
	{ spell = "wrath", en = "Eye of the Splitting Sky", icon = "INV_Jewelry_Necklace_16" },
}

P.ITEM_CLASSES = {
	["dragonwrath"] = { "MAGE", "WARLOCK", "PRIEST", "SHAMAN", "DRUID" },
	["fangs_of_the_father"] = { "ROGUE" },
	["shadowmourne"] = { "DEATHKNIGHT" },
	["thoridal"] = { "HUNTER" },
	["warglaives"] = { "WARRIOR", "ROGUE", "DEMONHUNTER" },
}

local VALID_SLOT = { ring = true, trinket = true, amulet = true }
local RING_ICON = "INV_Jewelry_Ring"
local RING_WORD = { "Ring", "Band", "Seal", "Signet" }

function P.ItemKeyOf(name)
	if not name or name == "" then return nil end
	local gen = AZS_GEN
	if not gen then return nil end
	for _, list in ipairs({ gen.jewels, gen.amulets }) do
		if list then
			for i = 1, #list do
				local it = list[i]
if it and it.key and ((P.LStr and P.LStr(it.name)) or it.name) == name then
	return it.key
end
			end
		end
	end
	return nil
end

function P.SlotOf(name, icon)
	local db = BDPickerDB
local s = db and db.slotOf and db.slotOf[name]
	if s and VALID_SLOT[s] then return s end
	local e = P.ItemEntry(name)
	if e and VALID_SLOT[e.slot] then return e.slot end
	local key = P.ItemKeyOf(name)
	if key and P.ITEM_SLOT_BY_KEY[key] then return P.ITEM_SLOT_BY_KEY[key] end
	if icon and string.find(tostring(icon), RING_ICON, 1, true) then return "ring" end
	local nm = tostring(name or "")
	for _, w in ipairs(RING_WORD) do
		if string.find(nm, w, 1, true) then return "ring" end
	end
	return "trinket"
end

function P.NoteSlot(name, slot)
	if not name or name == "" or not slot or slot == "" then return end
	if not VALID_SLOT[tostring(slot)] then return end
	local db = BDPickerDB
	if not db then return end
	if type(db.slotOf) ~= "table" then db.slotOf = {} end
	db.slotOf[name] = slot
end

local itemIndex, legendByZh, legendBySpell, itemOrder, itemToken

function P.SpellZhName(spellKey)
	if not spellKey then return nil end
	local groups = AZS_GEN and AZS_GEN.spells
	if groups then
		for _, list in pairs(groups) do
			for i = 1, #list do
				if list[i].key == spellKey then
					return (P.LStr and P.LStr(list[i].name)) or list[i].name
				end
			end
		end
	end
	return spellKey
end

P.LEGEND_SEPS = { ":", "：", "·", "・" }

function P.HasNonAscii(str)
	if type(str) ~= "string" then return false end
	for i = 1, #str do
		if string.byte(str, i) > 127 then return true end
	end
	return false
end

function P.SepCount(str)
	if type(str) ~= "string" then return 0 end
	local n = 0
	for _, sep in ipairs(P.LEGEND_SEPS) do
		local from = 1
		while true do
			local at = string.find(str, sep, from, true)
			if not at then break end
			n = n + 1
			from = at + #sep
		end
	end
	return n
end

function P.Utf8Valid(str)
	if type(str) ~= "string" then return false end
	local i, n = 1, #str
	while i <= n do
		local b = string.byte(str, i)
		if b < 0x80 then
			i = i + 1
		elseif b >= 0xC2 and b <= 0xDF then
			local c = string.byte(str, i + 1)
			if not c or c < 0x80 or c > 0xBF then return false end
			i = i + 2
		elseif b >= 0xE0 and b <= 0xEF then
			local c1, c2 = string.byte(str, i + 1), string.byte(str, i + 2)
			if not c1 or not c2 or c1 < 0x80 or c1 > 0xBF or c2 < 0x80 or c2 > 0xBF then return false end
			i = i + 3
		elseif b >= 0xF0 and b <= 0xF4 then
			local c1, c2, c3 = string.byte(str, i + 1), string.byte(str, i + 2), string.byte(str, i + 3)
			if not c1 or not c2 or not c3 then return false end
			if c1 < 0x80 or c1 > 0xBF or c2 < 0x80 or c2 > 0xBF or c3 < 0x80 or c3 > 0xBF then return false end
			i = i + 4
		else
			return false
		end
	end
	return true
end

function P.NameOk(str)
	if type(str) ~= "string" or str == "" then return false end
	if not P.Utf8Valid(str) then return false end
	if P.SepCount(str) > 1 then return false end
	return true
end

function P.TrimSep(str)
	local nm = tostring(str or "")
	nm = string.gsub(nm, "^%s+", "")
	nm = string.gsub(nm, "%s+$", "")
	for _, sep in ipairs(P.LEGEND_SEPS) do
		while true do
			local tail = string.sub(nm, -#sep)
			if tail ~= sep then break end
			nm = string.sub(nm, 1, #nm - #sep)
			nm = string.gsub(nm, "%s+$", "")
		end
	end
	return nm
end

function P.SplitLegend(name)
	local nm = tostring(name or "")
	nm = string.gsub(nm, "^%s+", "")
	nm = string.gsub(nm, "%s+$", "")
	if nm == "" then return nil end
	if P.SepCount(nm) > 1 then return nil end
	local at, len
	for _, sep in ipairs(P.LEGEND_SEPS) do
		local i = string.find(nm, sep, 1, true)
		if i and (not at or i < at) then at, len = i, #sep end
	end
	if not at then return nil end
	local base = string.sub(nm, 1, at - 1)
	local suffix = string.sub(nm, at + len)
	base = string.gsub(base, "%s+$", "")
	suffix = string.gsub(suffix, "^%s+", "")
	suffix = string.gsub(suffix, "%s+$", "")
	if base == "" or suffix == "" then return nil end
	return base, suffix
end

function P.LegendName(entry)
	local db = BDPickerDB
	local en = entry and entry.en
	local base = db and db.legendBase and entry and entry.spell and db.legendBase[entry.spell]
	if not base and db and db.itemNames and en then base = db.itemNames[tostring(en)] end
	if not base then base = (P.LStr and P.LStr(en or "")) or en end
	base = P.TrimSep(base)
	if base == "" then base = tostring(en or "") end
	local zh = P.SpellZhName(entry and entry.spell) or (entry and entry.spell) or ""
	return base .. ":" .. tostring(zh)
end

local function SpellOwners()
	local map = {}
	local groups = AZS_GEN and AZS_GEN.spells
	if type(groups) ~= "table" then return map end
	for tk, list in pairs(groups) do
		local up = string.upper(tostring(tk))
		for _, sp in ipairs(list or {}) do
			local k = sp and sp.key
			if k then
				if not map[k] then map[k] = {} end
				local owners = map[k]
				owners[#owners + 1] = { token = tk, up = up }
			end
		end
	end
	return map
end
P.SpellOwners = SpellOwners

local function ClassSpellSet(token)
	local set = {}
	local list = token and AZS_GEN and AZS_GEN.spells and AZS_GEN.spells[token]
	for i = 1, #(list or {}) do set[list[i].key] = true end
	return set
end

function P.ClassHasSpell(spellKey, token)
	if not spellKey then return false end
	if not token then return false end
	local list = AZS_GEN and AZS_GEN.spells and AZS_GEN.spells[token]
	for i = 1, #(list or {}) do if list[i].key == spellKey then return true end end
	return false
end

function P.BuildItemIndex(token)
	token = token or P.BDClassToken()
	if itemIndex and itemToken == token then return itemIndex end
	itemToken = token
	itemIndex, legendByZh, legendBySpell, itemOrder = {}, {}, {}, {}
	local function allow(key)
		local cls = key and P.ITEM_CLASSES[key]
		if not cls then return true end
		if not token then return true end
		for _, t in ipairs(cls) do if t == token then return true end end
		return false
	end
	local built = {}
	local function put(e)
		local en = e.en
		if not en or en == "" then return end
		local id = e.spell and ("L:" .. tostring(e.spell)) or ("I:" .. tostring(en))
		local have = built[id]
		if have then
			if e.icon and not have.icon then have.icon = e.icon end
			if e.key and not have.key then have.key = e.key end
			itemIndex[tostring(en)] = have
			if e.zh and e.zh ~= "" and not have.spell then itemIndex[e.zh] = have end
			return
		end
		built[id] = e
		local mapped = BDPickerDB and BDPickerDB.itemNames and BDPickerDB.itemNames[tostring(en)]
		if mapped == en then mapped = nil end
		local zh = e.zh or mapped or ((P.LStr and P.LStr(en)) or en)
		e.zh = zh
		if BDPickerDB and zh ~= en and P.Utf8Valid(tostring(zh)) and P.SepCount(tostring(zh)) == 0 then
			BDPickerDB.itemNames = BDPickerDB.itemNames or {}
			BDPickerDB.itemNames[tostring(en)] = zh
		end
		if not e.spell then itemIndex[zh] = e end
		itemIndex[en] = e
		itemOrder[#itemOrder + 1] = e
	end
	local gen = AZS_GEN
	if gen then
		for _, it in ipairs(gen.jewels or {}) do
			if allow(it.key) then
				put({ slot = P.ITEM_SLOT_BY_KEY[it.key] or "trinket", en = it.name, icon = it.icon, key = it.key })
			end
		end
		for _, it in ipairs(gen.amulets or {}) do
			local nm = tostring(it.name or "")
			if nm ~= "" then
				local base, suffix = P.SplitLegend(nm)
				local sk = suffix and P.SpellKeyByName and P.SpellKeyByName(suffix) or nil
				if sk then
					if P.ClassHasSpell(sk, token) then
						base = base or nm
						put({ slot = "amulet", en = base, icon = it.icon, key = it.key, spell = sk })
					end
				elseif allow(it.key) then
					put({ slot = "amulet", en = nm, icon = it.icon, key = it.key })
				end
			end
		end
	end

	local spells = ClassSpellSet(token)
	local owners = SpellOwners()
	local myUp = string.upper(tostring(token or ""))
	for _, row in ipairs(P.LEGEND_AMULETS or {}) do
		local own = owners[row.spell]
		local mine = false
		if own and #own > 0 and token and token ~= "" then
			for _, o in ipairs(own) do
				if o.token == token or o.up == myUp then mine = true; break end
			end
		end
		if mine and spells[row.spell] and not legendBySpell[row.spell] then
			local e = { slot = "amulet", en = row.en, icon = row.icon, spell = row.spell }
			local nm = P.LegendName(e)
			local zbase = string.match(nm, "^(.+)[:：]")
			e.zh = zbase
			itemIndex[nm] = e
			local zh = tostring((P.SpellZhName(row.spell)) or row.spell)
			itemIndex[tostring(row.en) .. ":" .. zh] = e
			put(e)
			legendByZh[zh] = e
			legendBySpell[row.spell] = e
		end
	end
	return itemIndex
end

function P.ItemEntry(name)
	if not name or name == "" then return nil end
	P.BuildItemIndex()
	local e = itemIndex[name]
	if e then return e end
	local _, suffix = P.SplitLegend(name)
	if suffix then
		local le = legendByZh[suffix]
		if le then return le end
		local key = P.SpellKeyByName and P.SpellKeyByName(suffix)
		if key then
			le = legendBySpell[key]
			if le then return le end
		end
		local zh = P.SpellZhName and P.SpellZhName(key)
		if zh then
			le = legendByZh[zh]
			if le then return le end
		end
	end
	return nil
end

function P.ItemMeta(name, lspell)
	local db = BDPickerDB
	local map = (db and db.itemNames) or {}
	local function relMap(en, zh)
		if type(en) ~= "string" or en == "" then return end
		if type(zh) ~= "string" or zh == "" then return end
		if en == zh then return end
		if not P.Utf8Valid(zh) or P.SepCount(zh) > 0 then return end
		if not BDPickerDB then return end
		BDPickerDB.itemNames = BDPickerDB.itemNames or {}
		BDPickerDB.itemNames[en] = zh
	end
	if lspell and lspell ~= "" then
		local en = nil
		for _, row in ipairs(P.LEGEND_AMULETS or {}) do
			if row.spell == lspell then en = row.en; break end
		end
		local mapped = db and db.itemNames and en and db.itemNames[tostring(en)]
		if mapped == en then mapped = nil end
		local zh = mapped or (db and db.legendBase and db.legendBase[lspell])
			or (en and ((P.LStr and P.LStr(en)) or en)) or nil
		relMap(en, zh)
		return { id = "L:" .. tostring(lspell), spell = lspell, en = en, zh = zh }
	end
	name = tostring(name or "")
	if name == "" then return nil end
	if string.sub(name, 1, 2) == "L:" then return P.ItemMeta(nil, string.sub(name, 3)) end
	if string.sub(name, 1, 2) == "I:" then return P.ItemMeta(string.sub(name, 3), nil) end
	local okE, e = pcall(P.ItemEntry, name)
	if okE and e then
		if e.spell then return P.ItemMeta(nil, e.spell) end
		local en = e.en or name
		local zh = e.zh or map[en] or ((P.LStr and P.LStr(en)) or en)
		relMap(en, zh)
		return { id = "I:" .. tostring(en), en = en, zh = zh, slot = e.slot }
	end
	local base, suffix = P.SplitLegend(name)
	if base then
		local key = P.SpellKeyByName and P.SpellKeyByName(suffix)
		if key then return P.ItemMeta(nil, key) end
		local okB, be = pcall(P.ItemEntry, base)
		if okB and be and not be.spell then
			local en = be.en or base
			local zh = be.zh or map[en] or ((P.LStr and P.LStr(en)) or en)
			relMap(en, zh)
			return { id = "I:" .. tostring(en), en = en, zh = zh, slot = be.slot }
		end
	end
	return { id = "I:" .. name, en = name, zh = map[name] or name }
end

function P.CanonId(name, lspell)
	local m = P.ItemMeta(name, lspell)
	if not m or not m.id then return "I:" .. tostring(name or "") end
	return m.id
end

function P.CanonText(name, lspell)
	local m = P.ItemMeta(name, lspell)
	if not m then return tostring(name or "") end
	if m.spell then
		local base = P.TrimSep(m.zh or m.en or m.spell)
		if base == "" then base = tostring(m.en or m.spell) end
		return base .. ":" .. tostring(P.SpellZhName(m.spell) or m.spell)
	end
	return tostring(m.zh or m.en or name or "")
end

function P.ItemKnown(name, token)
	if not name or name == "" then return false end
	token = token or P.BDClassToken()
	local ok, e = pcall(P.ItemEntry, name)
	if ok and e then return true end
	local _, suffix = P.SplitLegend(name)
	if suffix then
		local key = P.SpellKeyByName and P.SpellKeyByName(suffix)
		if key and P.ClassHasSpell(key, token) then return true end
	end
	return false
end

function P.ClassSpellData(token)
	local g = AZS_GEN and AZS_GEN.spells
	if type(g) ~= "table" or not token then return nil end
	return g[token]
end

function P.ItemVisibleFor(name, token)
	if not name or name == "" then return false end
	token = token or P.BDClassToken()
	if not token then return true end
	if not P.ClassSpellData(token) then return true end
	local sk = nil
	local ok, e = pcall(P.ItemEntry, name)
	if ok and e and e.spell then
		sk = e.spell
	else
		local _, suffix = P.SplitLegend(name)
		if suffix and P.SpellKeyByName then sk = P.SpellKeyByName(suffix) end
	end
	if not sk then return true end
	return P.ClassHasSpell(sk, token) and true or false
end

function P.CapKey(name)
	local e = P.ItemEntry(name)
	if e and e.spell then return "L:" .. e.spell end
	return name
end

function P.LearnLegendBase(spellKey, realName)
	if not spellKey or not realName then return end
	local base = P.SplitLegend(realName)
	if not base or base == "" then return end
	local db = BDPickerDB
	if not db then return end
	if type(db.legendBase) ~= "table" then db.legendBase = {} end
	if type(db.itemNames) ~= "table" then db.itemNames = {} end
	for _, row in ipairs(P.LEGEND_AMULETS or {}) do
		if row.spell == spellKey and row.en and row.en ~= "" and row.en ~= base then
			db.itemNames[row.en] = base
			break
		end
	end
	if db.legendBase[spellKey] == base then return end
	db.legendBase[spellKey] = base
	P.ResetCatalog()
end

function P.CleanStoredNames()
	local db = BDPickerDB
	if type(db) ~= "table" then return 0 end
	local n = 0
	if type(db.itemNames) == "table" then
		local dead = {}
		for k, v in pairs(db.itemNames) do
			if type(k) ~= "string" or type(v) ~= "string" or v == k or not P.NameOk(k)
				or not P.Utf8Valid(v) or P.SepCount(v) > 0 then
				dead[#dead + 1] = k
			end
		end
		for i = 1, #dead do db.itemNames[dead[i]] = nil; n = n + 1 end
	end
	for _, fld in ipairs({ "slotOf", "icons", "seenItems", "legendBase", "itemZeros" }) do
		local t = db[fld]
		if type(t) == "table" then
			local dead = {}
			for k in pairs(t) do if not P.NameOk(k) then dead[#dead + 1] = k end end
			for i = 1, #dead do t[dead[i]] = nil; n = n + 1 end
		end
	end
	local function cleanList(list)
		if type(list) ~= "table" then return end
		local i = #list
		while i >= 1 do
			if not P.NameOk(list[i]) then
				table.remove(list, i)
				n = n + 1
			end
			i = i - 1
		end
	end
	local function dedupeList(list, cat)
		if type(list) ~= "table" then return end
		local keep, seen = {}, {}
		for _, nm in ipairs(list) do
			local cid = (cat == "spell") and ("S:" .. tostring(nm)) or P.CanonId(nm)
			if not seen[cid] then
				seen[cid] = true
				keep[#keep + 1] = nm
			end
		end
		if #keep == #list then return end
		n = n + (#list - #keep)
		for i = #list, 1, -1 do list[i] = nil end
		for i = 1, #keep do list[i] = keep[i] end
	end

	local function cleanRoot(root)
		if type(root) ~= "table" then return end
		if type(root.focus) == "table" then
			for _, cat in ipairs(P.EXPORT_CATS) do
				cleanList(root.focus[cat])
				dedupeList(root.focus[cat], cat)
			end
		end
		if type(root.rules) == "table" then
			local i = #root.rules
			while i >= 1 do
				local r = root.rules[i]
				if type(r) == "table" and r.name and not P.NameOk(tostring(r.name)) then
					table.remove(root.rules, i)
					n = n + 1
				end
				i = i - 1
			end
		end
	end
	cleanRoot(db)
	if type(db.runSet) == "table" then
		for _, cat in ipairs(P.EXPORT_CATS) do
			cleanList(db.runSet[cat])
			dedupeList(db.runSet[cat], cat)
		end
	end
	if type(db.offSet) == "table" then
		for _, cat in ipairs(P.EXPORT_CATS) do
			cleanList(db.offSet[cat])
			dedupeList(db.offSet[cat], cat)
		end
	end
	for _, b in ipairs(db.builds or {}) do
		if type(b) == "table" and b.focus ~= db.focus then
			if type(b.focus) == "table" then
				for _, cat in ipairs(P.EXPORT_CATS) do
					cleanList(b.focus[cat])
					dedupeList(b.focus[cat], cat)
				end
			end
		end
		if type(b) == "table" and b.rules ~= db.rules and type(b.rules) == "table" then
			local i = #b.rules
			while i >= 1 do
				local r = b.rules[i]
				if type(r) == "table" and r.name and not P.NameOk(tostring(r.name)) then
					table.remove(b.rules, i)
					n = n + 1
				end
				i = i - 1
			end
		end
	end
	if n > 0 then
		P.ResetCatalog()
		P.OnDBChanged()
		pcall(Print, string.format("存档纠错：清掉 %d 条乱码/重复分隔符的名字", n))
	end
	return n
end

function P.HarvestLegendBases()
	local db = BDPickerDB
	if type(db) ~= "table" then return 0 end
	if not (AZS_GEN and AZS_GEN.spells) or not P.SpellKeyByName then return 0 end
	P.BuildItemIndex()
	local learned = 0
	local function try(nm)
		if type(nm) ~= "string" or nm == "" then return end
		if P.SepCount(nm) ~= 1 then return end
		local base, suffix = P.SplitLegend(nm)
		if not base or not suffix then return end
		if not P.HasNonAscii(base) then return end
		local key = P.SpellKeyByName(suffix)
		if not key then return end
		local en
		for _, row in ipairs(P.LEGEND_AMULETS or {}) do
			if row.spell == key then en = row.en; break end
		end
		if not en then return end
		local mapped = db.itemNames and db.itemNames[en]
		if mapped and P.HasNonAscii(mapped) and P.SepCount(tostring(mapped)) == 0 then return end
		if db.legendBase and db.legendBase[key] == base then return end
		P.LearnLegendBase(key, nm)
		learned = learned + 1
	end
	for nm in pairs(db.slotOf or {}) do try(nm) end
	for nm in pairs(db.seenItems or {}) do try(nm) end
	for nm in pairs(db.icons or {}) do try(nm) end
	local function scanRules(list)
		for _, r in ipairs(list or {}) do
			if type(r) == "table" and (r.kind or "spell") ~= "spell" then try(r.name) end
		end
	end
	scanRules(db.rules)
	local function scanRoot(root)
		if type(root) ~= "table" then return end
		if type(root.focus) == "table" then
			for _, cat in ipairs(P.EXPORT_CATS) do
				for _, nm in ipairs(root.focus[cat] or {}) do try(nm) end
			end
		end
		scanRules(root.rules)
	end
	scanRoot(db)
	if type(db.runSet) == "table" then
		for _, cat in ipairs(P.EXPORT_CATS) do
			for _, nm in ipairs(db.runSet[cat] or {}) do try(nm) end
		end
	end
	if type(db.offSet) == "table" then
		for _, cat in ipairs(P.EXPORT_CATS) do
			for _, nm in ipairs(db.offSet[cat] or {}) do try(nm) end
		end
	end
	for _, b in ipairs(db.builds or {}) do
		if type(b) == "table" and b.focus ~= db.focus then scanRoot(b) end
	end
	if learned > 0 then P.ResetCatalog() end
	return learned
end

function P.ResetCatalog()
	itemIndex, itemToken = nil, nil
end

function P.ItemEntries(token)
	P.BuildItemIndex(token)
	local out = {}
	for i = 1, #itemOrder do out[i] = itemOrder[i] end
	return out
end

function P.RunSpells()
	local out = {}
	local seen = {}
	local rows = AZS_SPELLS
	if type(rows) == "table" then
		for _, row in ipairs(rows) do
			local name
			if AZS_SpellName then name = AZS_SpellName(row.spell) end
			if not name then name = row.key end
			if name and name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(out, { name = name, rank = tonumber(row.rank), icon = P.IconFor("spell", name) })
			end
		end
	end
	if #out == 0 then
		for name in pairs((BDPickerDB and BDPickerDB.acc) or {}) do
			if not seen[name] then
				seen[name] = true
				table.insert(out, { name = name, rank = nil, icon = P.IconFor("spell", name) })
			end
		end
		table.sort(out, function(a, b) return tostring(a.name) < tostring(b.name) end)
	end

	local focus = BDPickerDB and BDPickerDB.focus and BDPickerDB.focus.spell
	if type(focus) == "table" then
		for _, name in ipairs(focus) do
			if name and name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(out, { name = name, rank = nil, icon = P.IconFor("spell", name), manual = true })
			end
		end
	end
	return out
end

local function FocusList(cat)
	local db = BDPickerDB
	if not db then return {} end
	if type(db.focus) ~= "table" then db.focus = {} end
	if type(db.focus[cat]) ~= "table" then db.focus[cat] = {} end
	return db.focus[cat]
end

local function RunSetList(cat)
	local db = BDPickerDB
	if not db then return {} end
	if type(db.runSet) ~= "table" then db.runSet = {} end
	if type(db.runSet[cat]) ~= "table" then db.runSet[cat] = {} end
	return db.runSet[cat]
end

local function OffList(cat)
	local db = BDPickerDB
	if not db then return {} end
	if type(db.offSet) ~= "table" then db.offSet = {} end
	if type(db.offSet[cat]) ~= "table" then db.offSet[cat] = {} end
	return db.offSet[cat]
end
P.FocusList, P.RunSetList, P.OffList = FocusList, RunSetList, OffList

local function ItemCid(cat, name)
	if (cat or "spell") == "spell" then return "S:" .. tostring(name) end
	return P.CanonId(name)
end
P.ItemCid = ItemCid

local function ListRemove(list, name, cat)
	local cid = ItemCid(cat, name)
	for i, v in ipairs(list) do
		if v == name or ItemCid(cat, v) == cid then
			table.remove(list, i)
			return true
		end
	end
	return false
end

local function ListAdd(list, name, cat)
	local cid = ItemCid(cat, name)
	for _, v in ipairs(list) do if ItemCid(cat, v) == cid then return false end end
	table.insert(list, name)
	return true
end

function P.BuildList(cat)
	local db = BDPickerDB
	local out, seen = {}, {}
	local function add(name, manual)
		if not name or name == "" then return end
		local cid = (cat == "spell") and ("S:" .. tostring(name)) or P.CanonId(name)
		if seen[cid] then return end
		if cat ~= "spell" and not P.NameOk(tostring(name)) then return end
		if cat ~= "spell" and not P.ItemVisibleFor(name, P.BDClassToken()) then return end
		seen[cid] = true
		table.insert(out, {
			name = name, id = cid,
			label = (cat == "spell") and tostring(name) or P.CanonText(name),
			rank = P.RunRank(name, cat),
			icon = P.IconFor(cat == "spell" and "spell" or "item", name),
			manual = manual, state = P.StateOf(name, cat) or "build",
		})
	end

	for _, name in ipairs(FocusList(cat)) do add(name, true) end
	for _, name in ipairs(RunSetList(cat)) do add(name, true) end
	for _, name in ipairs(OffList(cat)) do add(name, true) end
	return out
end

function P.RunRank(name, cat)
	if cat and cat ~= "spell" then return nil end
	for _, e in ipairs(P.RunSpells()) do
		if e.name == name then return e.rank end
	end
	return nil
end

function P.InRun(name, cat)
	cat = cat or "spell"
	if not name then return false end
	if cat == "spell" then
		for _, e in ipairs(P.RunSpells()) do if e.name == name and not e.manual then return true end end
	end
	for _, v in ipairs(FocusList(cat)) do if v == name then return true end end
	return false
end

P.STATE_LABEL = { build = "构筑", run = "局内", off = "清空" }

function P.StateOf(name, cat)
	cat = cat or "spell"
	if not name then return nil end
	local cid = ItemCid(cat, name)
	for _, v in ipairs(OffList(cat)) do if ItemCid(cat, v) == cid then return "off" end end

	for _, v in ipairs(RunSetList(cat)) do if ItemCid(cat, v) == cid then return "run" end end
	if P.InFocus(name, cat) then return "build" end
	return nil
end

function P.SetState(name, cat, st)
	if not name or name == "" then return false end
	cat = cat or "spell"
	local focus, run, off = FocusList(cat), RunSetList(cat), OffList(cat)
	if st == "build" then
		ListRemove(off, name, cat)
		ListRemove(run, name, cat)
		ListAdd(focus, name, cat)
	elseif st == "run" then
		ListRemove(off, name, cat)
		ListRemove(focus, name, cat)
		ListAdd(run, name, cat)
	elseif st == "off" then
		ListRemove(focus, name, cat)
		ListRemove(run, name, cat)
		ListAdd(off, name, cat)
	elseif st == nil then
		ListRemove(focus, name, cat)
		ListRemove(run, name, cat)
		ListRemove(off, name, cat)
		st = "blank"
	else
		return false
	end
	P.Log("构筑状态[%s] %s = %s", tostring(cat), tostring(name), tostring(P.STATE_LABEL[st] or st))
	if st == "build" and not P._inEnsureBuild then P.EnsureRuleFor(cat, name) end
	return true
end

function P.BuildPos(cat, name)
	if not name then return nil end
	for i, v in ipairs(FocusList(cat or "spell")) do
		if v == name then return i end
	end
	return nil
end

function P.MoveFocus(cat, name, target)
	if not name or not target or name == target then return false end
	local list = FocusList(cat or "spell")
	local from, to
	for i, v in ipairs(list) do
		if v == name then from = i end
		if v == target then to = i end
	end
	if not from or not to or from == to then return false end
	local v = table.remove(list, from)
	table.insert(list, to, v)
	P.OnDBChanged()
	return true
end

-- 护符在不同来源里会出现「护符:技能」「护符: 技能」「护符·技能」等写法。
-- 旧版 SameItem 只做精确匹配 + 冒号后缀匹配，导致高优先级护符认不出来，低优先级护符就能覆盖它。
local function NormalItemName(s)
	s = tostring(s or "")
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	for _, sep in ipairs(P.LEGEND_SEPS or {}) do
		if sep ~= ":" then s = string.gsub(s, sep, ":") end
	end
	s = string.gsub(s, "%s*:%s*", ":")
	return s
end
P.NormalItemName = NormalItemName

function P.SameItem(a, b)
	if not a or not b or a == "" or b == "" then return false end
	a, b = tostring(a), tostring(b)
	if a == b then return true end
	local na, nb = NormalItemName(a), NormalItemName(b)
	if na == nb then return true end

	local okCA, ca = pcall(P.CanonId, a)
	local okCB, cb = pcall(P.CanonId, b)
	if okCA and okCB and ca and cb and ca == cb then return true end

	local ba, sa = string.match(na, "^([^:]+):(.+)$")
	local bb, sb = string.match(nb, "^([^:]+):(.+)$")
	if ba and bb then
		if sa == sb then return true end
		local ka = P.SpellKeyByName and P.SpellKeyByName(sa) or nil
		local kb = P.SpellKeyByName and P.SpellKeyByName(sb) or nil
		if ka and kb and ka == kb then return true end
		return false
	end
	-- 装备栏有时只给基础名（不带技能后缀），允许它匹配同基础名的任一变体。
	if ba and not bb and P.SpellKeyByName and P.SpellKeyByName(sa) then
		return na == nb or ba == nb
	end
	if bb and not ba and P.SpellKeyByName and P.SpellKeyByName(sb) then
		return nb == na or bb == na
	end

	local okA, ka = pcall(P.ItemKeyOf, a)
	local okB, kb = pcall(P.ItemKeyOf, b)
	if okA and okB and ka and kb and ka == kb then return true end
	return false
end

function P.BuildPosAny(cat, name)
	local direct = P.BuildPos(cat, name)
	if direct then return direct end
	for i, v in ipairs(FocusList(cat or "spell")) do
		if P.SameItem(v, name) then return i end
	end
	return nil
end

function P.WornAmulet()
	local gear = _G.AZS_GEAR
	if type(gear) ~= "table" then return nil, nil end
	for _, g in ipairs(gear) do
		if type(g) == "table" and g.slot == "amulet" then
			return tostring(g.name or ""), g
		end
	end
	return nil, nil
end

-- 护符优先级统一取自「构筑·护符」顺序，后面补上优先级规则里出现但没进构筑的护符。
-- 这样即使构筑列表漏了某项，规则本身仍然能保护已佩戴的高优先级护符。
function P.AmuletPriority(name)
	if not name or name == "" then return nil end
	local list = P.FocusList("amulet") or {}
	for i, v in ipairs(list) do
		if P.SameItem(v, name) then return i end
	end
	local rank = #list
	local rules = P.ActiveRules() or {}
	for _, r in ipairs(rules) do
		if type(r) == "table" and P.KindOf(r.kind) == "item" then
			local okCat, cat = pcall(P.CatOfRule, r)
			if okCat and cat == "amulet" then
				local rn = P.RuleDisplayName(r)
				local inFocus = false
				for _, v in ipairs(list) do
					if P.SameItem(v, rn) then inFocus = true; break end
				end
				if not inFocus then
					rank = rank + 1
					if P.SameItem(rn, name) then return rank end
				end
			end
		end
	end
	return nil
end

function P.AmuletBlock(card)
	if type(card) ~= "table" then return false end
	local isAmulet = (card.mode == "amulet" or card.slot == "amulet")
	if not isAmulet then
		local okE, e = pcall(P.ItemEntry, card._cname or card._name or "")
		if okE and e and e.slot == "amulet" then isAmulet = true end
	end
	if not isAmulet then return false end

	local worn = P.WornAmulet()
	if not worn or worn == "" then return false end
	if P.SameItem(worn, card._cname or card._name) then return false end

	local wp = P.AmuletPriority(worn)
	if not wp then return false end
	local cp = P.AmuletPriority(card._cname or card._name)
	-- 已佩戴护符有优先级，而新护符不在构筑/规则里：它属于最低优先级，不能覆盖。
	if not cp then return true, worn, wp, nil end
	if cp <= wp then return false end
	return true, worn, wp, cp
end

function P.CycleState(name, cat)
	local st = P.StateOf(name, cat) or "build"
	local nxt = ({ build = "run", run = "off", off = "build" })[st] or "build"
	P.SetState(name, cat, nxt)
	return nxt
end
function P.InFocus(name, cat)
	cat = cat or "spell"
	local cid = ItemCid(cat, name)
	for _, v in ipairs(FocusList(cat)) do if ItemCid(cat, v) == cid then return true end end
	return false
end

function P.CatOfRule(r)
	if type(r) ~= "table" then return nil end
	if P.KindOf(r.kind) == "spell" then return "spell" end
	local name = r.name
	if r.lspell then name = P.RuleDisplayName(r) end
	if not name or name == "" then return nil end
	local ok, e = pcall(P.ItemEntry, name)
	if ok and e and e.slot then return e.slot end
	return nil
end

function P.EnsureRulesInBuild()
	P._inEnsureBuild = true
	local db = BDPickerDB
	if not db or type(db.rules) ~= "table" then return 0 end
	local fixed = 0
	for _, r in ipairs(db.rules) do
		if type(r) == "table" then
			local name = r.name
			if r.lspell then name = P.RuleDisplayName(r) end
			if name and name ~= "" then
				local cat = P.CatOfRule(r)
				if cat and P.StateOf(name, cat) ~= "build" then
					P.SetState(name, cat, "build")
					fixed = fixed + 1
				end
			end
		end
	end
	P._inEnsureBuild = nil
	if fixed > 0 then P.OnDBChanged() end
	return fixed
end

function P.EnsureRuleFor(cat, name)
	if not name or name == "" then return false end
	local db = BDPickerDB
	if not db or type(db.rules) ~= "table" then return false end
	local kind = (cat == "spell") and "spell" or "item"
	local okE, e = pcall(P.ItemEntry, name)
	local lspell = (okE and e and e.spell) or nil
	local wanted = (kind == "spell") and ("spell:" .. tostring(name))
		or ("item:" .. P.CanonId(name, lspell))
	for _, r in ipairs(db.rules) do
		if type(r) == "table" and P.RuleId(r) == wanted then return false end
	end
	P.AddRule(kind, name)
	return true
end

function P.AddToRun(name, cat)
	if not name or name == "" then return false end
	cat = cat or "spell"
	if P.InFocus(name, cat) then return false end
	table.insert(FocusList(cat), name)
	P.Log("加入构筑[%s] %s", tostring(cat), tostring(name))
	P.EnsureRuleFor(cat, name)
	return true
end

function P.RemoveFromRun(name, cat)
	cat = cat or "spell"
	local list = FocusList(cat)
	for i, v in ipairs(list) do
		if v == name then
			table.remove(list, i)
			P.Log("从构筑[%s]移除 %s", tostring(cat), tostring(name))
			return true
		end
	end
	return false
end

function P.ToggleRun(name, cat)
	cat = cat or "spell"
	if P.StateOf(name, cat) ~= nil then
		P.SetState(name, cat, nil)
		return false
	end
	P.SetState(name, cat, "build")
	return true
end

P.COLORS = {
	{ key = "red", label = "红", r = 1.00, g = 0.20, b = 0.16 },
	{ key = "orange", label = "橙", r = 1.00, g = 0.58, b = 0.00 },
	{ key = "yellow", label = "黄", r = 1.00, g = 0.84, b = 0.04 },
	{ key = "green", label = "绿", r = 0.27, g = 1.00, b = 0.27 },
	{ key = "cyan", label = "青", r = 0.19, g = 0.85, b = 1.00 },
	{ key = "blue", label = "蓝", r = 0.10, g = 0.50, b = 1.00 },
	{ key = "purple", label = "紫", r = 0.76, g = 0.36, b = 0.96 },
}

function P.ColorOf(key)
	for _, c in ipairs(P.COLORS) do
		if c.key == key then return c.r, c.g, c.b end
	end
	local d = P.COLORS[1]
	return d.r, d.g, d.b
end

function P.ColorLabel(key)
	for _, c in ipairs(P.COLORS) do
		if c.key == key then return c.label end
	end
	return "红"
end

function P.AddRule(kind, name)
	if not name or name == "" then return false, "名字是空的" end
	local r = { kind = kind, name = name, affix = "不限", rarity = -1, picks = 0 }

	local okE, e = pcall(P.ItemEntry, name)
	if okE and e and e.spell then
		r.lspell, r.len = e.spell, e.en
	end
	r.cid = P.CanonId(name, r.lspell)
	r.name = P.CanonText(name, r.lspell)
	table.insert(BDPickerDB.rules, r)
	P.MergeDuplicateRules()
	P.EnsureRulesInBuild()
	P.OnDBChanged()
	return true
end

function P.InsertRuleAt(kind, name, beforeIdx)
	if not name or name == "" then return false, "名字是空的" end
	local rules = BDPickerDB.rules
	local r = { kind = kind, name = name, affix = "不限", rarity = -1, picks = 0 }
	local okE, e = pcall(P.ItemEntry, name)
	if okE and e and e.spell then
		r.lspell, r.len = e.spell, e.en
	end
	r.cid = P.CanonId(name, r.lspell)
	r.name = P.CanonText(name, r.lspell)
	local pos = #rules + 1
	if beforeIdx and rules[beforeIdx] and type(rules[beforeIdx]) == "table" and
		(rules[beforeIdx].kind == kind or rules[beforeIdx].kind == "any") then
		pos = beforeIdx
	end
	table.insert(rules, pos, r)
	P.MergeDuplicateRules()
	P.EnsureRulesInBuild()
	P.OnDBChanged()
	return true, "added"
end

function P.RuleDisplayName(r)
	if type(r) ~= "table" then return "" end
	if (r.kind or "spell") == "spell" then return tostring(r.name or "") end
	if r.lspell then return P.CanonText(nil, r.lspell) end
	if r.cid then return P.CanonText(r.cid) end
	return P.CanonText(r.name)
end

function P.ItemPickKey(name, lspell)
	return P.CanonId(name, lspell)
end

function P.RuleId(r)
	if type(r) ~= "table" then return "" end
	if (r.kind or "spell") == "spell" then
		return "spell:" .. tostring(r.name or "")
	end
	if r.cid then return "item:" .. tostring(r.cid) end
	return "item:" .. P.CanonId(r.name, r.lspell)
end

function P.SetRuleLast(i, on)
	local db = BDPickerDB
	local r = db and db.rules and db.rules[i]
	if not r then return end
	if on then
		r.last = true
		r.rarity = -1
		r.affix = "不限"
		r.picks = 0
		i = P.MoveRuleToEnd(i) or i
	else
		r.last = nil
	end
	P.OnDBChanged()
	return i
end

function P.MoveRuleToEnd(i)
	local rules = BDPickerDB and BDPickerDB.rules
	local r = rules and rules[i]
	if not r then return i end
	local kind = r.kind or "spell"
	table.remove(rules, i)
	local pos = #rules + 1
	for k = #rules, 1, -1 do
		if (rules[k].kind or "spell") == kind then pos = k + 1; break end
	end
	table.insert(rules, pos, r)
	return pos
end

function P.CoerceLastRules()
	local n = 0
	for _, r in ipairs(BDPickerDB.rules or {}) do
		if type(r) == "table" and r.last == true then
			if (tonumber(r.rarity) or -1) >= 0 then r.rarity = -1; n = n + 1 end
			if r.affix and r.affix ~= "不限" and r.affix ~= "" then r.affix = "不限"; n = n + 1 end
			if (tonumber(r.picks) or 0) > 0 then r.picks = 0; n = n + 1 end
		end
	end
	if n > 0 then P.OnDBChanged() end
	return n
end

function P.SetRulePicks(i, n)
	local r = BDPickerDB.rules[i]
	if not r then return end
	r.picks = tonumber(n) or 0
	if r.picks < 0 then r.picks = 0 end
	P.OnDBChanged()
end

function P.RulePicksUsed(r)
	if type(r) ~= "table" then return 0 end
	if r.kind == "spell" then
		local want = r.name or ""
		if want == "" then return 0 end
		for _, e in ipairs(P.RunSpells()) do
			if e.name and (e.name == want or string.find(e.name, want, 1, true)) then
				return tonumber(e.rank) or 0
			end
		end
		return 0
	end
	local pc = (BDPickerDB and BDPickerDB.pickCount) or {}
	local a = tonumber(pc[P.RuleId(r)]) or 0
	local b = 0
	if r.name and r.name ~= "" then
		local okC, cid = pcall(P.CanonId, r.name, r.lspell)
		if okC and cid then b = tonumber(pc["item:" .. tostring(cid)]) or 0 end
	end
	if b > a then return b end
	return a
end

-- 构筑条里的名字、卡牌上的显示名和规范 id 可能不一致（护符尤其常见），
-- 查询时三种写法都试一遍，避免「获得 N 次」永远显示成 1。
function P.ItemPicks(name, lspell)
	local st = P.State
	local key = tostring(name or "")
	local cid = nil
	local ok, canon = pcall(P.CanonId, name, lspell)
	if ok and canon and canon ~= "" then cid = tostring(canon) end
	local db = BDPickerDB
	if cid and type(db) == "table" and type(db.pickCount) == "table" then
		local pc = tonumber(db.pickCount["item:" .. cid])
		if pc and pc > 0 then return pc end
	end
	if type(st) == "table" and type(st.itemPicks) == "table" then
		if cid and cid ~= key then
			local n = tonumber(st.itemPicks[cid])
			if n and n > 0 then return n end
		end
		local n = tonumber(st.itemPicks[key])
		if n and n > 0 then return n end
	end
	return 1
end

function P.ResetItemPicks()
	local st = P.State
	if type(st) == "table" then st.itemPicks = {} end
end

function P.NotePicked(card)
	local db = BDPickerDB
	if not db or type(card) ~= "table" then return end
	local st0 = P.State
	if type(st0) == "table" and st0.itemCountedCard == card then return end
	if type(db.pickCount) ~= "table" then db.pickCount = {} end
	local ok, canon = pcall(P.CanonId, card._cname or card._name, card._lspell)
	local cid = (ok and canon and canon ~= "") and tostring(canon)
		or ("I:" .. tostring(card._cname or card._name or ""))
	local id = "item:" .. cid
	db.pickCount[id] = (tonumber(db.pickCount[id]) or 0) + 1
	local st = P.State
	if type(st) == "table" then
		st.itemPicks = st.itemPicks or {}
		local nm = card._name or card._cname
		if nm then
			nm = tostring(nm)
			st.itemPicks[nm] = (tonumber(st.itemPicks[nm]) or 0) + 1
		end
		if cid and cid ~= nm then
			st.itemPicks[cid] = (tonumber(st.itemPicks[cid]) or 0) + 1
		end
		if card._cname and tostring(card._cname) ~= nm and tostring(card._cname) ~= cid then
			local cn = tostring(card._cname)
			st.itemPicks[cn] = (tonumber(st.itemPicks[cn]) or 0) + 1
		end
	end
	if type(st) == "table" then st.itemCountedCard = card end
	if P.RefreshStrip then pcall(P.RefreshStrip) end
	P.Log("记一次装备选择：%s", id)
end

function P.ResetPickCount()
	BDPickerDB.pickCount = {}
end

function P.CopyRule(i)
	local db = BDPickerDB
	local rules = db and db.rules
	local r = rules and rules[i]
	if not r then return false end
	local c = {}
	for k, v in pairs(r) do c[k] = v end
	c.picks = 0
	table.insert(rules, i + 1, c)
	P.OnDBChanged()
	P.Log("复制规则 #%d → #%d（%s）", i, i + 1, tostring(c.name or c.lspell or "?"))
	return true, i + 1
end

function P.RuleKey(r)
	if type(r) ~= "table" then return "" end
	return table.concat({ P.RuleId(r), tostring(r.kind or "spell"), tostring(r.affix or ""),
		tostring(r.rarity or -1), tostring(r.picks or 0), r.last and "1" or "0" }, "|")
end

function P.MergeDuplicateRules()
	local db = BDPickerDB
	if type(db) ~= "table" or type(db.rules) ~= "table" then return 0 end
	local lists, n = { db.rules }, 0
	for _, b in ipairs(db.builds or {}) do
		if type(b) == "table" and type(b.rules) == "table" and b.rules ~= db.rules then
			lists[#lists + 1] = b.rules
		end
	end
	for _, list in ipairs(lists) do
		local seen = {}
		local i = #list
		while i >= 1 do
			local r = list[i]
			if type(r) == "table" and r.name then
				local k = P.RuleKey(r)
				if seen[k] then
					table.remove(list, i)
					n = n + 1
				else
					seen[k] = true
				end
			end
			i = i - 1
		end
	end
	if n > 0 then P.OnDBChanged() end
	return n
end

function P.RemoveRule(i)
	local db = BDPickerDB
	if db.rules[i] then
		table.remove(db.rules, i)
		P.OnDBChanged()
	end
end

function P.MoveRule(i, dir)
	local db = BDPickerDB
	local r = db.rules[i]
	if not r then return end
	local kind = r.kind or "spell"
	local step = (dir < 0) and -1 or 1
	local j = i + step
	while db.rules[j] do
		if (db.rules[j].kind or "spell") == kind then break end
		j = j + step
	end
	if not db.rules[j] then return end
	if (db.rules[i].last == true) ~= (db.rules[j].last == true) then return end
	db.rules[i], db.rules[j] = db.rules[j], db.rules[i]
	P.OnDBChanged()
end

function P.MoveRuleTo(fromIdx, toIdx)
	local db = BDPickerDB
	local rules = db.rules or {}
	local r = rules[fromIdx]
	if not r then return false, "起点不存在" end
	toIdx = tonumber(toIdx)
	if not toIdx then return false, "落点不存在" end
	if toIdx < 1 then toIdx = 1 end
	if toIdx > #rules + 1 then toIdx = #rules + 1 end
	local t = rules[toIdx]
	if t and (t.kind or "spell") ~= (r.kind or "spell") then return false, "不能跨类型挪动" end
	if t and (r.last == true) ~= (t.last == true) then return false, "兜底规则只能在兜底规则之间换位" end
	if fromIdx == toIdx then return true, "same" end
	table.remove(rules, fromIdx)
	if toIdx > #rules + 1 then toIdx = #rules + 1 end
	table.insert(rules, toIdx, r)
	P.OnDBChanged()
	return true, "moved"
end

function P.RuleView(kind)
	local out = {}
	for i = 1, #BDPickerDB.rules do
		local r = BDPickerDB.rules[i]
		if type(r) == "table" and (r.kind == kind or r.kind == "any") then
			out[#out + 1] = { rule = r, idx = i }
		end
	end
	return out
end

function P.RuleCount(kind)
	local n = 0
	for i = 1, #BDPickerDB.rules do
		local r = BDPickerDB.rules[i]
		if type(r) == "table" and (r.kind == kind or r.kind == "any") then n = n + 1 end
	end
	return n
end

function P.SetRuleAffix(i, affix)
	local r = BDPickerDB.rules[i]
	if not r then return end
	r.affix = affix
	P.OnDBChanged()
end

function P.SetRuleRarity(i, rarity)
	local r = BDPickerDB.rules[i]
	if not r then return end
	r.rarity = tonumber(rarity) or -1
	P.OnDBChanged()
end

function P.CycleAffix(i)
	local r = BDPickerDB.rules[i]
	if not r then return end
	local idx = 1
	for k, v in ipairs(P.AFFIXES) do if v == r.affix then idx = k; break end end
	r.affix = P.AFFIXES[(idx % #P.AFFIXES) + 1]
	P.OnDBChanged()
end

local RSN = { snap = nil, sig = "", ref = nil, dirty = false, note = false, btnHidden = false }
P.RuleSnap = RSN
P.refreshers = {}
function P.RegisterRefresh(fn) table.insert(P.refreshers, fn) end

local function CopyRules(src)
	local out = {}
	for i, r in ipairs(src or {}) do
		if type(r) == "table" then
			local c = {}
			for k, v in pairs(r) do c[k] = v end
			out[i] = c
		end
	end
	return out
end

function P.RulesSignature(list)
	local parts = {}
	for i, r in ipairs(list or {}) do
		if type(r) == "table" then
			parts[i] = table.concat({
				tostring(r.kind), tostring(r.name), tostring(r.lspell), tostring(r.cid),
				tostring(r.rarity), tostring(r.affix), tostring(r.picks), tostring(r.last == true),
			}, "\2")
		end
	end
	return table.concat(parts, "\3")
end

function P.IsRunLive()
	local run = AZS_RUN
	local ph = run and run.ph
	return ph == "playing" or ph == "paused"
end

function P.ActiveRules()
	local db = BDPickerDB
	local rules = (db and type(db.rules) == "table") and db.rules or nil
	if not rules then return {} end
	if not P.IsRunLive() then return rules end
	if type(RSN.snap) ~= "table" or RSN.ref ~= rules then P.InitRulesSnap() end
	return (type(RSN.snap) == "table" and RSN.snap) or rules
end

function P.InitRulesSnap()
	local db = BDPickerDB
	if type(db) ~= "table" or type(db.rules) ~= "table" then return end
	if type(RSN.snap) == "table" and RSN.ref == db.rules then return end
	RSN.ref = db.rules
	RSN.snap = CopyRules(db.rules)
	RSN.sig = P.RulesSignature(RSN.snap)
	RSN.dirty = false
end

function P.RulesDirtyNow()
	local db = BDPickerDB
	if type(db) ~= "table" or type(db.rules) ~= "table" then return false end
	if type(RSN.snap) ~= "table" then return false end
	if RSN.ref ~= db.rules then return false end
	return (P.RulesSignature(db.rules) ~= tostring(RSN.sig or ""))
end

function P.ApplyRulesNow(quiet)
	local db = BDPickerDB
	if type(db) ~= "table" or type(db.rules) ~= "table" then return false end
	local prevSig = tostring(RSN.sig or "")
	RSN.ref = db.rules
	RSN.snap = CopyRules(db.rules)
	RSN.sig = P.RulesSignature(RSN.snap)
	RSN.dirty = false
	RSN.note = nil
	RSN.btnHidden = nil
	if P.NoteDebugEvent and tostring(RSN.sig) ~= prevSig then
		pcall(P.NoteDebugEvent, "rules", string.format("规则生效：签名 %s → %s（%d 条）",
			prevSig ~= "" and prevSig or "无", tostring(RSN.sig), #RSN.snap))
	end
	if not quiet then
		P.Print("当前BD已经更新")
	end
	P.OnDBChanged()
	return true
end

function P.OnDBChanged()

	local db = BDPickerDB
	if db and type(db.builds) == "table" and db.builds[db.buildIdx] and type(db.rules) == "table" then
		db.builds[db.buildIdx].rules = db.rules
		db.builds[db.buildIdx].focus = db.focus
	end
	if db and type(db.rules) == "table" then
		if RSN.ref ~= db.rules then
			RSN.ref = db.rules
			RSN.snap = CopyRules(db.rules)
			RSN.sig = P.RulesSignature(RSN.snap)
			RSN.dirty = false
			RSN.note = nil
			RSN.btnHidden = nil
		else
			local dirty = P.RulesDirtyNow()
			if dirty and not RSN.dirty and not RSN.note then
				RSN.note = true
				P.Print("规则已改动，但还没生效：设置页点「刷新当前规则」立刻生效，或等下一局自动生效")
			end
			RSN.dirty = dirty
		end
	end
	for _, fn in ipairs(P.refreshers) do if fn then pcall(fn) end end
	if P.RefreshPanel then pcall(P.RefreshPanel) end
	if P.Rescore then
		pcall(P.Rescore)
		if P.Plan then pcall(P.Plan) end
	end
end

P.log = {}
function P.Log(fmt, ...)
	local msg
	if select("#", ...) > 0 then msg = string.format(fmt, ...) else msg = tostring(fmt) end
	local t = GetTime and GetTime() or 0
	table.insert(P.log, string.format("%6.2fs  %s", t, msg))
	while #P.log > 30 do table.remove(P.log, 1) end
end

-- 排错日志：debug on 时才写，落盘到独立存档 BDPickerDebugDB（最近 500 条）。
function P.Dbg(fmt, ...)
	local msg
	if select("#", ...) > 0 then msg = string.format(fmt, ...) else msg = tostring(fmt) end
	local db = BDPickerDebugDB
	if type(db) ~= "table" or db.debug ~= true then return end
	if type(db.dbgLog) ~= "table" then db.dbgLog = {} end
	local t = (GetTime and GetTime()) or 0
	db.dbgLog[#db.dbgLog + 1] = string.format("%7.2fs  %s", t, msg)
	while #db.dbgLog > 500 do table.remove(db.dbgLog, 1) end
end

local function LStr(en)
	if AZS_L and AZS_L[en] then return AZS_L[en] end
	return en
end
P.LStr = LStr

local classNames, classHex
local function BuildClassMap()
	classNames, classHex = {}, {}
	for _, c in ipairs((AZS_GEN and AZS_GEN.classes) or {}) do
		classNames[c.token] = LStr(c.name or c.token)
		classHex[c.token] = c.hex
	end
end

local function ClassName(token)
	if not classNames then BuildClassMap() end
	return classNames[token] or token
end

function P.ClassHex(token)
	if not classHex then BuildClassMap() end
	return classHex[token]
end

function P.IconPath(icon)
	if type(icon) ~= "string" or icon == "" then return "Interface\\Icons\\INV_Misc_QuestionMark" end
	if string.find(icon, "\\", 1, true) then return icon end
	return "Interface\\Icons\\" .. icon
end

local iconSpell, iconItem
local function BuildIconMaps()
	iconSpell, iconItem = {}, {}
	for _, list in pairs((AZS_GEN and AZS_GEN.spells) or {}) do
		for _, s in ipairs(list) do
			if s.icon then
				iconSpell[LStr(s.name)] = s.icon
				iconSpell[s.name] = s.icon
				if s.key then iconSpell[s.key] = s.icon end
			end
		end
	end
	local function fill(list)
		for _, it in ipairs(list or {}) do
			if it.icon then
				iconItem[LStr(it.name)] = it.icon
				iconItem[it.name] = it.icon
				if it.key then iconItem[it.key] = it.icon end
			end
		end
	end
	fill(AZS_GEN and AZS_GEN.jewels)
	fill(AZS_GEN and AZS_GEN.amulets)
	for _, row in ipairs(P.LEGEND_AMULETS or {}) do
		if row.icon then
			iconItem[row.en] = row.icon
			local zh = P.SpellZhName(row.spell)
			if zh then iconItem[tostring(row.en) .. ":" .. tostring(zh)] = row.icon end
		end
	end
end

function P.NoteItemIcon(name, icon)
	if not name or name == "" or not icon or icon == "" then return end
	local db = BDPickerDB
	if type(db) ~= "table" then return end
	if type(db.icons) ~= "table" then db.icons = {} end
	if db.icons[name] == icon then return end
	db.icons[name] = icon
	local e = P.ItemEntry(name)
	if not e then return end
	if e.key then db.icons[e.key] = icon end
	if e.en then
		db.icons[e.en] = icon
		if e.spell then
			local zh = P.SpellZhName(e.spell)
			if zh then db.icons[tostring(e.en) .. ":" .. tostring(zh)] = icon end
		end
	end
	if e.spell then
		db.icons["L:" .. tostring(e.spell)] = icon
		local ln = P.LegendName(e)
		if db.icons[ln] ~= icon then db.icons[ln] = icon end
	end
end

function P.IconFor(kind, name)
	if not name then return nil end
	local db = BDPickerDB
	if kind ~= "spell" then
		local cached = db and db.icons and db.icons[name]
		if cached then return cached end
		local e = P.ItemEntry(name)
		if e and e.icon then return e.icon end
	end
	if not iconSpell then BuildIconMaps() end
	local m = (kind == "spell") and iconSpell or iconItem
	if not m then return nil end
	return m[name]
end

function P.CurrentClassToken()
	local token
	if UnitClass then
		local ok, _, t = pcall(UnitClass, "player")
		if ok then token = t end
	end
	if type(token) ~= "string" or token == "" then
		token = (BDPickerDB and BDPickerDB.lastClass) or nil
	end
	if type(token) == "string" and token ~= "" then
		if BDPickerDB then BDPickerDB.lastClass = token end
		return token
	end
	return nil
end

function P.CurrentClassName()
	local token = P.CurrentClassToken()
	if not token then return nil end
	local c = AZS_GEN and AZS_GEN.classByToken and AZS_GEN.classByToken[token]
	if type(c) == "table" and c.name then return LStr(c.name) end
	return ClassName(token)
end

function P.SyncClass()
	local ok, _, token = pcall(UnitClass, "player")
	if not ok or type(token) ~= "string" or token == "" then return false end
	local db = BDPickerDB
	if not db then return false end
	local old = db.lastClass
	db.lastClass = token
	P.classKnown = true
	local builds = db.builds or {}
	local cur = builds[db.buildIdx or 1]
	local switched = false
	if cur and cur.cls and cur.cls ~= token then
		for i = 1, #builds do
			if builds[i] and builds[i].cls == token then
				P.SwitchBuild(i)
				switched = true
				break
			end
		end
	end
	if switched or old ~= token then
		if P.Settings and P.Settings.Refresh then pcall(P.Settings.Refresh) end
		P.OnDBChanged()
	end
	P.Log("职业同步：%s（原 %s）%s", tostring(token), tostring(old), switched and "已切到本职业方案" or "")
	return true
end

local function RecordPool(name, lines)
	if not name or name == "" then return end
	local db = BDPickerDB
	db.pools[name] = db.pools[name] or {}
	for _, l in ipairs(lines or {}) do
		if l.code then db.pools[name][l.code] = true end
	end
	db.poolCount[name] = (db.poolCount[name] or 0) + 1
end

function P.KnownPool(name)
	local pool = BDPickerDB and BDPickerDB.pools and BDPickerDB.pools[name]
	if not pool then return nil end
	local any = false
	for _, v in pairs(pool) do if v then any = true; break end end
	if not any then return nil end
	return pool
end

function P.AffixPossible(kind, name, affix)
	if affix == "不限" or affix == "" or not affix then return true end
	if kind ~= "spell" then return true end
	local pool = P.KnownPool(name)
	if not pool then return nil end
	for _, code in ipairs(P.AFFIX_LETTERS[affix] or {}) do
		if pool[code] then return true end
	end
	return false
end

function P.AffixSelected(kind, affix)
	local db = BDPickerDB
	local sel = (kind == "item") and db.itemAffix or db.skillAffix
	return sel and sel[affix] and true or false
end

function P.AffixOrder(kind)
	return (kind == "item") and P.ITEM_AFFIX_ORDER or P.SKILL_AFFIX_ORDER
end

function P.SetAffixSelected(kind, affix, on)
	local db = BDPickerDB
	local sel = (kind == "item") and db.itemAffix or db.skillAffix
	sel[affix] = on and true or false
	P.OnDBChanged()
end

function P.AffixOptions(kind, name)
	local out = { { label = "不限", v = "不限" } }
	local order = P.AffixOrder(kind)
	local count = 0
	for _, a in ipairs(order) do
		if P.AffixSelected(kind, a) then
			local ok = P.AffixPossible(kind, name, a)
			if ok == true then
				table.insert(out, { label = a, v = a })
				count = count + 1
			elseif ok == nil then
				table.insert(out, { label = a .. " |cff777777?|r", v = a, unknown = true })
				count = count + 1
			end
		end
	end
	if count == 0 then
		table.insert(out, { label = "|cff888888（没有勾选词条）|r", v = "不限" })
	end
	return out
end

function P.RarityOptions()
	local out = {}
	for _, o in ipairs(P.RARITY_OPTIONS) do
		local label = o.label
		if o.v >= 0 then label = string.format("|c%s%s|r", P.RARITY_COLOR[o.v] or "ffffffff", label) end
		table.insert(out, { label = label, v = o.v })
	end
	return out
end

function P.RarityLabel(v)
	v = tonumber(v)
	if v == nil or v < 0 then return "不限" end
	return string.format("|c%s%s|r", P.RARITY_COLOR[v] or "ffffffff", P.RARITY_CN[v] or "?")
end

function P.Catalog(kind, token)
	token = token or P.BDClassToken()
	if kind == "spell" then
		local out, seen = {}, {}
		local groups = AZS_GEN and AZS_GEN.spells
		local own = token and groups and groups[token]
		local function add(s2, tk, group)
			if type(s2) ~= "table" then return end
			local key = tostring(s2.key or s2.name or "")
			if key == "" or seen[key] then return end
			seen[key] = true
			table.insert(out, { kind = "spell", name = P.LStr(s2.name), key = s2.key,
				icon = s2.icon, group = group, hex = P.ClassHex(tk), cid = "S:" .. key })
		end
		if own then
			local cname = P.CurrentClassName()
			for _, sp in ipairs(own) do add(sp, token, cname) end
		elseif groups then
			for tk, list in pairs(groups) do
				for _, sp in ipairs(list or {}) do add(sp, tk, ClassName(tk)) end
			end
		end
		table.sort(out, function(x, y) return tostring(x.name) < tostring(y.name) end)
		return out
	end
	local out, seen = {}, {}
	for _, cat in ipairs({ "ring", "trinket", "amulet" }) do
		for _, it in ipairs(P.CatalogCat(cat, token) or {}) do
			local cid = it.cid or P.CanonId(it.name)
			if not seen[cid] then
				seen[cid] = true
				table.insert(out, it)
			end
		end
	end
	table.sort(out, function(x, y) return tostring(x.name) < tostring(y.name) end)
	return out
end

function P.CatalogCat(cat, token)
	if cat == "spell" or not cat then return P.Catalog("spell", token) end
	token = token or P.BDClassToken()
	local out, seen = {}, {}
	local function add(name, icon, group, key, entry)
		if not name or name == "" then return end
		local sp = entry and entry.spell or nil
		if not P.ItemVisibleFor(name, token) then return end
		local cid = P.CanonId(name, sp)
		local have = seen[cid]
		if have then
			if not have.icon and icon then have.icon = icon end
			if not have.key and key then have.key = key end
			return
		end
		local row = { kind = "item", name = P.CanonText(name, sp), icon = icon, group = group,
			key = key, cat = cat, spell = sp, en = entry and entry.en or nil, cid = cid }
		seen[cid] = row
		table.insert(out, row)
	end
	for _, e in ipairs(P.ItemEntries(token) or {}) do
		if e.slot == cat then
			if e.spell then
				add(e.en, e.icon, "传说护符", nil, e)
			else
				add((P.LStr and P.LStr(e.en)) or e.en, e.icon, P.CatLabel(cat), e.key, e)
			end
		end
	end
	for name, slot in pairs((BDPickerDB and BDPickerDB.slotOf) or {}) do
		if slot == cat and P.NameOk(tostring(name)) then
			local okE, e = pcall(P.ItemEntry, name)
			if not (okE and e) then add(name, P.IconFor("item", name), "已出现") end
		end
	end
	table.sort(out, function(x, y) return tostring(x.name) < tostring(y.name) end)
	return out
end

local function ParseLines(str)
	local out = {}
	for code, n in string.gmatch(tostring(str or ""), "(%a)(%d+)") do
		table.insert(out, { code = code, n = tonumber(n) or 0 })
	end
	return out
end

local function LineText(l)
	local label = P.LINE_CN[l.code] or l.code
	if l.code == "c" then
		return string.format("|cff66ccff%s-%d%%|r", label, l.n)
	elseif l.code == "t" then
		return string.format("|cff66ccff%s+%d|r", label, l.n)
	end
	return string.format("|cff66ccff%s+%d%%|r", label, l.n)
end
P.LineText = LineText

local function BaseScoreSpell(card, db)
	local score = db.rarity[tonumber(card.rarity) or 0] or 0
	if tonumber(card.new) == 1 then score = score + db.newSpell end
	for _, l in ipairs(card._lines or {}) do
		local w = db.weights[l.code]
		if w then score = score + w * l.n end
	end
	return score
end

local function BaseScoreItem(card, db)
	local score = db.rarity[tonumber(card.rarity) or 0] or 0
	local text = card.effect or ""
	for word, w in pairs(db.avoid) do
		if text:find(word, 1, true) then score = score + w end
	end
	local kws = {}
	for word, w in pairs(db.keywords) do table.insert(kws, { word = word, w = w }) end
	table.sort(kws, function(a, b) return #a.word > #b.word end)
	for part in string.gmatch(text .. ",", "([^,]+)") do
		local num = tonumber(string.match(part, "%d+%.?%d*")) or 1
		if num > 300 then num = 300 end
		local covered = {}
		for _, kw in ipairs(kws) do
			if part:find(kw.word, 1, true) then
				local dup = false
				for _, c in ipairs(covered) do
					if string.find(c, kw.word, 1, true) then dup = true; break end
				end
				if not dup then
					score = score + kw.w * num
					table.insert(covered, kw.word)
				end
			end
		end
	end
	return score
end

function P.KindOf(kind)
	if kind == "jewel" or kind == "item" then return "item" end
	if kind == "spell" then return "spell" end
	return kind
end

local function AffixHit(kind, card, affix)
	kind = P.KindOf(kind)
	if affix == "不限" or affix == "" or not affix then return true end
	if kind == "spell" then
		for _, code in ipairs(P.AFFIX_LETTERS[affix] or {}) do
			if card._letterSet and card._letterSet[code] then return true end
		end
		return false
	end
	local text = card._matchText or card.effect or ""
	for _, word in ipairs(P.AFFIX_TEXT[affix] or { affix }) do
		if string.find(text, word, 1, true) then return true end
	end
	return false
end
P.AffixHit = AffixHit

function P.RuleBonus(kind, card, lastOnly)
	kind = P.KindOf(kind)
	local rules = P.ActiveRules()
	if not rules or #rules == 0 then return 0, nil end
	local name = card._cname or card._name or ""
	local text = card._matchText or ""
	local cardR = tonumber(card.rarity) or 0
	if not lastOnly and type(card) == "table" then card._ruleWhy = nil end

	local total = 0
	for i = 1, #rules do
		local rr0 = rules[i]
		if type(rr0) == "table" and (rr0.name or rr0.lspell) and (rr0.kind == kind or rr0.kind == "any") then
			total = total + 1
		end
	end
	local ord = 0
	local why = nil
	for i = 1, #rules do
		local r = rules[i]
		if type(r) == "table" and (r.name or r.lspell) and (r.kind == kind or r.kind == "any") then
			ord = ord + 1
			local isLast = (r.last == true)
			local skipThis = (lastOnly and not isLast) or ((not lastOnly) and isLast)
			local rn = tostring(r.name or "")
			local nameLike = false
			if name ~= "" and rn ~= "" then
				nameLike = (name == rn) or (string.find(name, rn, 1, true) ~= nil)
					or (string.find(rn, name, 1, true) ~= nil)
			end
			if not nameLike and r.lspell then
				local rd = P.RuleDisplayName(r)
				if rd ~= "" and (name == rd or string.find(name, rd, 1, true) ~= nil) then nameLike = true end
			end

			local picks = tonumber(r.picks) or 0
			local used = 0
			if picks > 0 then used = P.RulePicksUsed(r) end
			if picks > 0 and used >= picks then
				if nameLike and not lastOnly then
					why = string.format("「%s」次数已用 %d/%d", P.RuleDisplayName(r), used, picks)
				end
			else
				local hit = false
				if r.lspell then
					local cl = card._lspell
					if cl ~= nil and string.lower(tostring(cl)) == string.lower(tostring(r.lspell)) then
						hit = true
					elseif nameLike then
						hit = true
					end
				elseif rn == P.WILD then
					hit = true
				elseif rn ~= "" and name ~= "" then
					if string.find(name, rn, 1, true) then hit = true end
				end
				if not hit and not r.lspell and text ~= "" and kind == "item" and rn ~= "" then
					if string.find(text, rn, 1, true) then hit = true end
				end
				if hit and not skipThis then
					local rr = tonumber(r.rarity)
					if rr == nil or rr < 0 then rr = nil end
					if rr == nil or rr == cardR then
						if AffixHit(kind, card, r.affix) then
							return (total - ord + 1) * 10000, ord, r
						end
						if nameLike and not lastOnly then
							why = string.format("「%s」词条不符（要 %s）", P.RuleDisplayName(r), tostring(r.affix))
						end
					else
						if nameLike and not lastOnly then
							why = string.format("「%s」稀有度不符（要 %s）", P.RuleDisplayName(r),
								tostring(P.RARITY_CN[rr] or rr))
						end
					end
				end
			end
		end
	end
	if why and not lastOnly and type(card) == "table" and card._ruleWhy == nil then card._ruleWhy = why end
	return 0, nil
end

function P.RuleMatchesName(r, name)
	if type(r) ~= "table" or not name then return false end
	if r.name == name then return true end
	if r.lspell and P.RuleDisplayName(r) == name then return true end
	return false
end

function P.RulesForName(kind, name)
	kind = P.KindOf(kind)
	local out = {}
	local rules = BDPickerDB and BDPickerDB.rules or {}
	for i, r in ipairs(rules) do
		if type(r) == "table" and (r.kind == kind or r.kind == "any") and P.RuleMatchesName(r, name) then
			out[#out + 1] = { idx = i, rule = r }
		end
	end
	return out
end

function P.RemoveRulesForName(kind, name)
	local n = 0
	local rules = BDPickerDB and BDPickerDB.rules or {}
	for i = #rules, 1, -1 do
		local r = rules[i]
		if type(r) == "table" and (P.KindOf(r.kind) == P.KindOf(kind) or r.kind == "any") and
			P.RuleMatchesName(r, name) then
			table.remove(rules, i)
			n = n + 1
		end
	end
	if n > 0 then P.OnDBChanged() end
	return n
end

function P.RuleText(r)
	if type(r) ~= "table" then return "" end
	local parts = {}
	local kindTxt = (r.kind == "spell" and "技能") or (r.kind == "item" and "装备") or "全部"
	table.insert(parts, kindTxt)
	table.insert(parts, "“" .. P.RuleDisplayName(r) .. "”")
	local rr = tonumber(r.rarity)
	if rr and rr >= 0 then table.insert(parts, P.RARITY_CN[rr] or "?") end

	local aff = r.affix
	if aff and P.LINE_CN[aff] then aff = P.LINE_CN[aff] end
	if aff and aff ~= "不限" then table.insert(parts, aff) end
	local picks = tonumber(r.picks) or 0
	if picks > 0 then table.insert(parts, "选 " .. picks .. " 次") end
	if r.last then table.insert(parts, "兜底升级") end
	return table.concat(parts, " · ")
end

P.CAP_FIELDS = {
	{ k = "rank", label = "等级", unit = "" },
	{ k = "dmg", label = "伤害", unit = "%" },
	{ k = "area", label = "范围", unit = "%" },
	{ k = "cd", label = "冷却", unit = "%" },
	{ k = "absorb", label = "吸收", unit = "%" },
	{ k = "crit", label = "暴击几率", unit = "%" },
	{ k = "critdmg", label = "暴击伤害", unit = "%" },
	{ k = "dur", label = "持续时间", unit = "%" },
}

P.CAP_BY_CODE = { d = "dmg", a = "area", c = "cd", b = "absorb", k = "crit", m = "critdmg", u = "dur" }

P.CAP_CODES = {
	dmg = { "d", "m" }, area = { "a" }, cd = { "c" }, absorb = { "b" },
	crit = { "k" }, critdmg = { "m" }, dur = { "u" },
}

function P.CapAllowed(name)
	local pool = P.KnownPool(name)
	if not pool then return nil end
	local out = { rank = true }
	for fk, codes in pairs(P.CAP_CODES) do
		for _, c in ipairs(codes) do
			if pool[c] then out[fk] = true break end
		end
	end
	return out
end

P.ITEM_CAP_FIELDS = {
	{ k = "i_crit", label = "暴击几率", unit = "%", stat = "crit" },
	{ k = "i_critd", label = "暴击伤害", unit = "%", stat = "critd" },
	{ k = "i_dmg", label = "伤害", unit = "%", stat = "dmg" },
	{ k = "i_area", label = "范围", unit = "%", stat = "area" },
	{ k = "i_cd", label = "冷却时间", unit = "%", stat = "cdr" },
	{ k = "i_hp", label = "最大生命值", unit = "%" },
	{ k = "i_spd", label = "移动速度", unit = "%", stat = "spd" },
	{ k = "i_armor", label = "护甲", unit = "%" },
	{ k = "i_luck", label = "幸运", unit = "%", stat = "luck" },
	{ k = "i_absorb", label = "吸收", unit = "%" },
	{ k = "i_heal", label = "治疗", unit = "%" },
	{ k = "i_dur", label = "持续时间", unit = "%" },
	{ k = "i_gold", label = "金币", unit = "%", stat = "gold" },
	{ k = "i_xp", label = "经验值", unit = "%", stat = "xp" },
	{ k = "i_pick", label = "拾取范围", unit = "" },
	{ k = "i_regen", label = "每秒生命值", unit = "" },
}

local ALL_CAP_FIELDS

function P.AllCapFields()
	if not ALL_CAP_FIELDS then
		ALL_CAP_FIELDS = {}
		for _, f in ipairs(P.CAP_FIELDS) do ALL_CAP_FIELDS[#ALL_CAP_FIELDS + 1] = f end
		for _, f in ipairs(P.ITEM_CAP_FIELDS) do ALL_CAP_FIELDS[#ALL_CAP_FIELDS + 1] = f end
	end
	return ALL_CAP_FIELDS
end

local AFFIX_MASK = {
	["伤害"] = { "暴击伤害" },
	["范围"] = { "拾取范围" },
}
function P.NoteItemAffixes(name, text)
	name = P.CapKey(name)
	if not name or name == "" or not text or text == "" then return end
	local db = BDPickerDB
	if not db then return end
	if type(db.itemAffixSeen) ~= "table" then db.itemAffixSeen = {} end
	local set = db.itemAffixSeen[name]
	if not set then set = {}; db.itemAffixSeen[name] = set end
	local changed = false
	for _, f in ipairs(P.ITEM_CAP_FIELDS) do
		local probe = text
		for _, longer in ipairs(AFFIX_MASK[f.label] or {}) do
			probe = string.gsub(probe, longer, "")
		end
		if string.find(probe, f.label, 1, true) then
			if not set[f.k] then set[f.k] = true; changed = true end
		end
	end
	if changed and P.OnDBChanged then pcall(P.OnDBChanged) end
end

function P.ItemAffixSet(name)
	name = P.CapKey(name)
	local set = BDPickerDB and BDPickerDB.itemAffixSeen and BDPickerDB.itemAffixSeen[name]
	if not set then return nil end
	for _, v in pairs(set) do if v then return set end end
	return nil
end

function P.RuneStat(stat)
	if not stat or not AZS_RUNSTATS then return nil end
	return tonumber(AZS_RUNSTATS[stat])
end

function P.CapFieldsForName(name)
	name = P.CapKey(name)
	local nm = tostring(name or "")
	local db = BDPickerDB
	if db and db.slotOf and db.slotOf[nm] then return P.ITEM_CAP_FIELDS end
	if P.ItemKeyOf(nm) then return P.ITEM_CAP_FIELDS end
	if db and db.itemAffixSeen and db.itemAffixSeen[nm] then return P.ITEM_CAP_FIELDS end
	return P.CAP_FIELDS
end

function P.CapOf(name, key)
	name = P.CapKey(name)
	local c = BDPickerDB.caps[name]
	if not c then return nil end
	local v = tonumber(c[key])
	if v and v > 0 then return v end
	return nil
end

function P.SetCap(name, key, v)
	name = P.CapKey(name)
	local c = BDPickerDB.caps[name]
	v = tonumber(v)
	if not c then
		if v == nil or v <= 0 then return end
		c = {}
		BDPickerDB.caps[name] = c
	end
	if v == nil or v <= 0 then
		c[key] = nil
	else
		c[key] = v
	end

	do
		local any = false
		for _, f in ipairs(P.AllCapFields()) do
			local x = tonumber(c[f.k])
			if x and x > 0 then any = true break end
		end
		if not any then c.banish = nil end
	end
end

function P.CapSummary(name)
	name = P.CapKey(name)
	local parts = {}
	for _, f in ipairs(P.CapFieldsForName(name)) do
		local v = P.CapOf(name, f.k)
		if v then table.insert(parts, string.format("%s≤%d%s", f.label, v, f.unit)) end
	end
	if #parts == 0 then return "不限" end
	if P.CapBanish(name) then parts[#parts + 1] = "放逐" end
	return table.concat(parts, " ")
end

function P.HasCap(name)
	name = P.CapKey(name)
	local c = BDPickerDB and BDPickerDB.caps and BDPickerDB.caps[name]
	if not c then return false end
	for _, f in ipairs(P.CapFieldsForName(name)) do
		local v = tonumber(c[f.k])
		if v and v > 0 then return true end
	end
	return false
end

function P.CapBanish(name)
	name = P.CapKey(name)
	local c = BDPickerDB and BDPickerDB.caps and BDPickerDB.caps[name]
	return (c and c.banish == true) or false
end

function P.SetCapBanish(name, on)
	name = P.CapKey(name)
	if not name then return false, "没有技能名" end
	if on and not P.HasCap(name) then
		return false, "先给这个技能填一个上限，才能开自动放逐"
	end
	local c = BDPickerDB.caps[name]
	if not c then
		if not on then return true end
		c = {}
		BDPickerDB.caps[name] = c
	end
	c.banish = on and true or nil
	return true
end

local function CapUnit(f, v)
	if f.unit == "%" then return string.format("%.1f%%", v) end
	return string.format("%.1f", v)
end

local function CardValueFor(card, label)
	local text = tostring((card and (card._matchText or card.effect)) or "")
	if text == "" then return nil end
	local at = string.find(text, label, 1, true)
	if not at then return nil end
	local seg = string.sub(text, at, at + 48)
	local cut = string.find(seg, ",", 1, true)
	if cut then seg = string.sub(seg, 1, cut - 1) end
	local best
	for num in string.gmatch(seg, "(%d+%.?%d*)") do
		local v = tonumber(num)
		if v and (not best or v > best) then best = v end
	end
	return best
end

function P.CardCapReason(kind, card)
	if not card then return nil end
	if kind ~= "spell" then

		local name = card._cname or card._name or ""
		for _, f in ipairs(P.ITEM_CAP_FIELDS) do
			local cap = P.CapOf(name, f.k)
			if cap then
				local cur = f.stat and P.RuneStat(f.stat) or CardValueFor(card, f.label)
				if cur and cur >= cap then
					return string.format("%s 当前 %s，已到上限 %d%s", f.label, CapUnit(f, cur), cap, f.unit or "")
				end
			end
		end
		return nil
	end
	local name = card._cname or card._name or ""
	local hasCap = false
	for _, f in ipairs(P.CAP_FIELDS) do
		if P.CapOf(name, f.k) then hasCap = true; break end
	end
	if not hasCap then return nil end

	local maxRank = P.CapOf(name, "rank")
	local rank = tonumber(card.rank)
	if maxRank and rank and rank > maxRank then
		return string.format("等级 %d 已到上限 %d", rank, maxRank)
	end

	local acc = BDPickerDB.acc[name] or {}
	for _, l in ipairs(card._lines or {}) do
		local key = P.CAP_BY_CODE[l.code]
		local cap = key and P.CapOf(name, key)
		if cap then
			local cur = tonumber(acc[key]) or 0
			local n = tonumber(l.n) or 0
			if key == "absorb" then
				local tipV = P.SpellAbsorb and P.SpellAbsorb(card.spell)
				if tipV then n, cur = tipV, tipV end
				local nv = (cur > n) and cur or n
				if nv > cap then
					return string.format("吸收 %d%% 超上限 %d%%", nv, cap)
				end
			elseif cur + n > cap then
				return string.format("%s 累计 %d%% + %d%% 超上限 %d%%",
					(P.LINE_CN[l.code] or l.code), cur, n, cap)
			end
		end
	end
	return nil
end

local function AbsorbFromTip(spell)
	if not spell then return nil end
	local id = tonumber(spell)
	if not id then return nil end
	local tips, spells = AZS_SPELLTIPS, AZS_SPELLS
	if type(tips) ~= "table" or type(spells) ~= "table" then return nil end
	local key
	for i = 1, #spells do
		local s = spells[i]
		if s and tonumber(s.spell) == id then key = s.key; break end
	end
	if not key then return nil end
	local text = tips[key]
	if type(text) ~= "string" or text == "" then return nil end
	local v = string.match(text, "(%d+)%%")
	return tonumber(v)
end
P.SpellAbsorb = AbsorbFromTip

function P.Accumulate(card)
	if not card or not (card._cname or card._name) then return end
	local nm = P.CapKey(card._cname or card._name)
	local acc = BDPickerDB.acc[nm]
	if not acc then acc = {}; BDPickerDB.acc[nm] = acc end
	for _, l in ipairs(card._lines or {}) do
		local key = P.CAP_BY_CODE[l.code]
		if key then
			local n = tonumber(l.n) or 0
			if key == "absorb" then
				local tipV = P.SpellAbsorb and P.SpellAbsorb(card.spell)
				if tipV then
					n = tipV
					acc[key] = n
				elseif (acc[key] or 0) < n then
					acc[key] = n
				end
			else
				acc[key] = (acc[key] or 0) + n
			end
		end
	end
end

function P.ResetAcc()
	BDPickerDB.acc = {}
end

local tipFrame, tipBody, tipMeasure

local function EnsureTip()
	if tipFrame then return tipFrame end
	tipFrame = CreateFrame("Frame", "BDPickerTip", UIParent)
	tipFrame:SetWidth(300)
	tipFrame:SetHeight(60)
	tipFrame:SetFrameStrata("TOOLTIP")
	tipFrame:SetFrameLevel(1000)
	tipFrame:EnableMouse(false)
	tipFrame:SetClampedToScreen(true)
	if tipFrame.SetBackdrop then

		tipFrame:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		tipFrame:SetBackdropColor(0.06, 0.06, 0.065, 1)
		tipFrame:SetBackdropBorderColor(0.62, 0.56, 0.46, 1)
	end
	tipMeasure = tipFrame:CreateFontString(nil, "OVERLAY")
	do
		local obj = _G["AzeriteFont11Outline"]
		if obj then
			tipMeasure:SetFontObject(obj)
		else
			pcall(function() tipMeasure:SetFont("Fonts\\ARKai_T.ttf", 11, "OUTLINE") end)
		end
	end
	tipMeasure:SetText("")
	tipBody = tipFrame:CreateFontString(nil, "OVERLAY")
	do

		local obj = _G["AzeriteFont11Outline"]
		if obj then
			tipBody:SetFontObject(obj)
		else
			local done = false
			for _, path in ipairs({ "Fonts\\ARKai_T.ttf", "Fonts\\ARHei.ttf", "Fonts\\FRIZQT__.TTF" }) do
				if not done then
					local ok = pcall(function() tipBody:SetFont(path, 11, "OUTLINE") end)
					if ok then done = true end
				end
			end
			if not done then tipBody:SetFontObject(GameFontNormalSmall) end
		end
	end
	tipBody:SetJustifyH("LEFT")
	tipBody:SetJustifyV("TOP")
	tipBody:SetPoint("TOPLEFT", tipFrame, "TOPLEFT", 10, -8)
	tipBody:SetPoint("TOPRIGHT", tipFrame, "TOPRIGHT", -10, -8)
	tipFrame:Hide()

	if AZS_SetOnTopOfScreens then pcall(AZS_SetOnTopOfScreens, "BDPickerTip", true) end
	return tipFrame
end

local function TipPlain(t)
	t = string.gsub(tostring(t or ""), "|c%x%x%x%x%x%x%x%x", "")
	t = string.gsub(t, "|r", "")
	return t
end

local function TipMeasureWidth(t)
	if not tipMeasure then return 0 end
	pcall(function() tipMeasure:SetText(t) end)
	local ok, w = pcall(function() return tipMeasure:GetStringWidth() end)
	pcall(function() tipMeasure:SetText("") end)
	if ok and type(w) == "number" and w > 0 then return w end
	return 0
end

local function TipCharList(text)
	local t = {}
	for ch in string.gmatch(tostring(text or ""), "[\1-\127\194-\244][\128-\191]*") do
		t[#t + 1] = ch
	end
	return t
end
P.TipCharList = TipCharList

local function TipWidthFor(lines)
	local maxW = 0
	for _, l in ipairs(lines or {}) do
		local plain = TipPlain(l[1])
		if string.find(plain, "基础值", 1, true) or string.find(plain, "当前值", 1, true) then
			local w = TipMeasureWidth(plain)
			if w <= 0 then w = #TipCharList(plain) * 11 end
			if w > maxW then maxW = w end
		end
	end
	if maxW <= 0 then return 330 end
	local width = maxW + 26
	if width < 200 then width = 200 elseif width > 560 then width = 560 end
	return width
end
P.TipWidthFor = TipWidthFor

local function TipWrapText(text, width)
	text = tostring(text or "")
	if text == "" or not width or width <= 40 then return { text } end
	local chars = TipCharList(text)
	if #chars <= 1 then return { text } end
	local chunks = {}
	local base = 1
	local guard = 0
	while base <= #chars and guard < 200 do
		guard = guard + 1
		local widthOf = function(n)
			local piece = table.concat(chars, "", base, n)
			local w = TipMeasureWidth(piece)
			if w <= 0 then w = n > 0 and (#TipCharList(piece) * 11) or 0 end
			return w, piece
		end
		local restW = widthOf(#chars)
		if restW <= width then
			chunks[#chunks + 1] = table.concat(chars, "", base, #chars)
			break
		end
		local best = 0
		local lo, hi = base, #chars
		while lo <= hi do
			local mid = math.floor((lo + hi) / 2)
			local w = widthOf(mid)
			if w <= width then
				best = mid
				lo = mid + 1
			else
				hi = mid - 1
			end
		end
		if best < base then best = base end
		if best >= #chars then
			chunks[#chunks + 1] = table.concat(chars, "", base, #chars)
			break
		end
		local cut = best
		for k = best, math.max(base, best - 8), -1 do
			if chars[k] == " " then
				cut = k - 1
				break
			end
		end
		if cut < base then cut = best end
		chunks[#chunks + 1] = table.concat(chars, "", base, cut)
		base = cut + 1
		while base <= #chars and chars[base] == " " do base = base + 1 end
	end
	if #chunks == 0 then chunks[1] = text end
	return chunks
end
P.TipWrapText = TipWrapText

local function TipShow(owner, lines)
	EnsureTip()
	local width = TipWidthFor(lines)
	local out = {}
	local bodyWidth = width - 20
	for _, l in ipairs(lines or {}) do
		local text = l[1] or ""
		local r, g, b = l[2], l[3], l[4]
		local chunks = TipWrapText(text, bodyWidth)
		for _, chunk in ipairs(chunks) do
			if r then
				out[#out + 1] = string.format("|cff%02x%02x%02x%s|r",
					math.floor((r or 1) * 255), math.floor((g or 1) * 255), math.floor((b or 1) * 255), chunk)
			else
				out[#out + 1] = chunk
			end
		end
	end
	tipBody:SetText(table.concat(out, "\n"))

	pcall(function() tipBody:SetWordWrap(true) end)
	P.lastTipWidth = width
	tipFrame:SetWidth(width)
	local h = #out * 15 + 16
	local ok, v = pcall(function() return tipBody:GetStringHeight() end)
	if ok and v and v > 0 then h = v + 16 end
	if h < 32 then h = 32 end
	tipFrame:SetHeight(h)

	local x, y = 0, 0
	if GetCursorPosition then
		local okc, cx, cy = pcall(GetCursorPosition)
		if okc and cx and cy then
			local s = 1
			if UIParent and UIParent.GetEffectiveScale then
				local ok2, sv = pcall(function() return UIParent:GetEffectiveScale() end)
				if ok2 and sv and sv > 0 then s = sv end
			end
			x, y = cx / s, cy / s
		end
	end
	tipFrame:ClearAllPoints()
	local scrW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920
	if x + width + 20 > scrW then
		tipFrame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x - 14, y - 18)
	else
		tipFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x + 14, y - 18)
	end
	tipFrame:Show()
end

local function TipHide()
	if tipFrame then tipFrame:Hide() end
	if GameTooltip and type(GameTooltip.Hide) == "function" then pcall(GameTooltip.Hide, GameTooltip) end
end
P.TipShow, P.TipHide = TipShow, TipHide
P.EnsureTip = EnsureTip

function P.SpellAliases(entry)
	local out = {}
	if type(entry) ~= "table" then return out end
	local id = tonumber(entry.spell)
	if id and AZS_SpellName then
		local nm = AZS_SpellName(id)
		if type(nm) == "string" and nm ~= "" then out[#out + 1] = nm end
	end
	if type(entry.key) == "string" then
		if AZS_SpellName then
			local kw = AZS_SpellName(entry.key)
			if type(kw) == "string" and kw ~= "" and kw ~= entry.key then out[#out + 1] = kw end
		end
		out[#out + 1] = entry.key
		local groups = AZS_GEN and AZS_GEN.spells
		if type(groups) == "table" then
			for _, list in pairs(groups) do
				if type(list) == "table" then
					for _, sp in ipairs(list) do
						if type(sp) == "table" and sp.key == entry.key then
							out[#out + 1] = (P.LStr and P.LStr(sp.name)) or sp.name or entry.key
						end
					end
				end
			end
		end
	end
	if entry.name then out[#out + 1] = (P.LStr and P.LStr(entry.name)) or entry.name end
	return out
end

function P.SpellNameOf(entry)
	local aliases = P.SpellAliases(entry)
	return aliases[1]
end

function P.SpellMatches(entry, name)
	if not name then return false end
	for _, cand in ipairs(P.SpellAliases(entry)) do
		if cand == name then return true end
	end
	return false
end

function P.StarterKey()
	local token = P.CurrentClassToken and P.CurrentClassToken() or nil
	local c = token and AZS_GEN and AZS_GEN.classByToken and AZS_GEN.classByToken[token]
	if type(c) ~= "table" then return nil end
	return c.starter
end

function P.StarterSpellName()
	local key = P.StarterKey()
	if not key then return nil end
	local token = P.CurrentClassToken and P.CurrentClassToken() or nil
	local list = AZS_GEN and AZS_GEN.spells and AZS_GEN.spells[token]
	if type(list) == "table" then
		for _, sp in ipairs(list) do
			if type(sp) == "table" and sp.key == key then
				return (P.LStr and P.LStr(sp.name)) or sp.name or key
			end
		end
	end
	return key
end

function P.SpellOwned(name)
	if not name or name == "" then return false end
	if P.SpellKeyOf(name) then return true end
	local abil = _G.AZS_ABILITIES
	if type(abil) == "table" then
		for _, a in ipairs(abil) do
			if type(a) == "table" then
				if P.SpellMatches(a, name) then
					if (tonumber(a.rank) or 0) >= 1 then return true end
				end
			end
		end
	end
	local st = P.State
	if st and st.learned and st.learned[name] then return true end
	local starter = P.StarterSpellName()
	if starter and starter == name then return true end
	return false
end

function P.BanishMark(name)
	if not name then return false end
	local st = P.State
	if type(st) ~= "table" or type(st.banished) ~= "table" then return false end
	return st.banished[tostring(name)] and true or false
end

function P.NoteSpellOwned(card)
	local nm = card and card._name
	if not nm then return end
	local st = P.State
	if type(st) ~= "table" then return end
	st.learned = st.learned or {}
	st.learned[nm] = true
	local rk = tonumber(card and card.new) or tonumber(card and card.rank) or 0
	st.knownRank = st.knownRank or {}
	if rk > 0 and rk > (st.knownRank[nm] or 0) then st.knownRank[nm] = rk end
	if P.RefreshStrip then pcall(P.RefreshStrip) end
end

function P.MarkLastRule(name)
	if not name then return end
	local st = P.State
	if type(st) ~= "table" then return end
	st.lastRuleMarks = st.lastRuleMarks or {}
	st.lastRuleMarks[tostring(name)] = true
end

function P.LastRuleMark(name)
	local st = P.State
	if type(st) ~= "table" or not st.lastRuleMarks then return nil end
	return st.lastRuleMarks[tostring(name)] or nil
end

function P.MarkBanished(name)
	if not name then return end
	local st = P.State
	if type(st) ~= "table" then return end
	st.banished = st.banished or {}
	st.banished[tostring(name)] = true
end

function P.SyncOwnedSpells()
	local st = P.State
	if type(st) ~= "table" then return 0 end
	st.learned = st.learned or {}
	st.knownRank = st.knownRank or {}
	local n = 0
	local list = _G.AZS_SPELLS
	if type(list) == "table" then
		for _, sp in ipairs(list) do
			if type(sp) == "table" then
				local nm = P.SpellNameOf(sp)
				if nm and nm ~= "" then
					st.learned[nm] = true
					local r = tonumber(sp.rank) or 0
					if r >= 1 and r > (st.knownRank[nm] or 0) then st.knownRank[nm] = r end
					n = n + 1
				end
			end
		end
	end
	local abil = _G.AZS_ABILITIES
	if type(abil) == "table" then
		for _, a in ipairs(abil) do
			if type(a) == "table" and (tonumber(a.rank) or 0) >= 1 then
				local nm = P.SpellNameOf(a)
				if nm and nm ~= "" then
					st.learned[nm] = true
					local r = tonumber(a.rank) or 0
					if r >= 1 and r > (st.knownRank[nm] or 0) then st.knownRank[nm] = r end
					n = n + 1
				end
			end
		end
	end
	if n > 0 and P.RefreshStrip then pcall(P.RefreshStrip) end
	return n
end

function P.SpellRank(name)
	if not name or name == "" then return nil end
	local _, sp = P.SpellKeyOf(name)
	if sp then
		local r = tonumber(sp.rank)
		if r and r >= 1 then return r end
	end
	local st = P.State
	if type(st) == "table" and type(st.knownRank) == "table" then
		local r = tonumber(st.knownRank[name])
		if r and r >= 1 then return r end
	end
	local abil = _G.AZS_ABILITIES
	if type(abil) == "table" then
		for _, a in ipairs(abil) do
			if type(a) == "table" then
				if P.SpellMatches(a, name) then
					local r = tonumber(a.rank)
					if r and r >= 1 then return r end
				end
			end
		end
	end
	local starter = P.StarterSpellName()
	if starter and starter == name then return 1 end
	return nil
end

function P.SpellKeyOf(name)
	for _, s in ipairs(AZS_SPELLS or {}) do
		if P.SpellMatches(s, name) then return s.key, s end
	end
	return nil
end

local function fmtNum(v)
	if type(v) ~= "number" then return tostring(v) end
	if v == math.floor(v) then return string.format("%d", v) end
	return string.format("%.1f", v)
end

function P.AbilByName(name)
	if not name or name == "" then return nil end
	local abil = _G.AZS_ABILITIES
	if type(abil) ~= "table" then return nil end
	for _, a in ipairs(abil) do
		if type(a) == "table" then
			if P.SpellMatches(a, name) then return a end
		end
	end
	return nil
end

function P.SpellKeyByName(name)
	if not name or name == "" then return nil end
	name = tostring(name)
	local k = P.SpellKeyOf(name)
	if k then return k end
	local groups = AZS_GEN and AZS_GEN.spells
	if type(groups) == "table" then
		for _, list in pairs(groups) do
			if type(list) == "table" then
				for _, sp in ipairs(list) do
					if type(sp) == "table" then
						local zh = (P.LStr and P.LStr(sp.name)) or sp.name
						if zh == name or sp.name == name or sp.key == name then return sp.key end
					end
				end
			end
		end
	end
	local a = P.AbilByName(name)
	if a and a.key then return a.key end
	return nil
end

function P.Mech()
	local b = _G.BDPickerMechanics
	if type(b) == "table" then return b end
	return nil
end

local function FirstMatch(text, patterns)
	for _, p in ipairs(patterns) do
		local n = tonumber(string.match(text, p))
		if n then return n end
	end
	return nil
end

function P.ParseSpellText(text)
	if not text or text == "" then return nil end
	text = tostring(text)
	local hit = FirstMatch(text, { "各造成(%d+)点", "造成(%d+)点伤害", "造成(%d+)点", "(%d+)点伤害",
		"deals (%d+) damage", "deals (%d+)" })
	local radius = FirstMatch(text, { "(%d+)码范围内", "(%d+)码内", "(%d+)码", "within (%d+) yards", "(%d+) yards" })
	local secs = FirstMatch(text, { "持续(%d+)秒", "持续 (%d+) 秒", "持续(%d+)s", "lasts (%d+) sec", "(%d+) sec" })
	local targets = FirstMatch(text, { "最多(%d+)个", "(%d+)个敌人", "up to (%d+) enem" })
	if not (hit or radius or secs or targets) then return nil end
	return { hit = hit, radius = radius, secs = secs, targets = targets }
end

function P.LiveDb()
	local db = BDPickerDB
	if not db then return nil end
	db.live = db.live or {}
	db.live.spells = db.live.spells or {}
	db.live.spellByKey = db.live.spellByKey or {}
	db.live.items = db.live.items or {}
	return db.live
end

function P.SpellIdOf(name)
	if not name or name == "" then return nil end
	for _, sp in ipairs(AZS_SPELLS or {}) do
		if type(sp) == "table" and P.SpellMatches(sp, name) then
			local id = tonumber(sp.spell)
			if id and id > 0 then return id, sp end
			return nil, sp
		end
	end
	return nil
end

function P.LiveSpell(name)
	local live = P.LiveDb()
	if not live then return nil end
	local id = P.SpellIdOf(name)
	if id and live.spells[tostring(id)] then
		return live.spells[tostring(id)]
	end
	local key = P.SpellKeyByName(name)
	local mapId = key and live.spellByKey[key]
	if mapId and live.spells[tostring(mapId)] then
		return live.spells[tostring(mapId)]
	end
	return nil
end

function P.LearnSpell(key, id, rank, cdmax, text, name)
	if not key then return nil end
	local live = P.LiveDb()
	if not live then return nil end
	local recId = tonumber(id)
	if recId and recId > 0 then
		recId = tostring(math.floor(recId))
	else
		recId = nil
	end
	if not recId then recId = live.spellByKey[tostring(key)] end
	if not recId then recId = "key:" .. tostring(key) end
	live.spellByKey[tostring(key)] = recId
	local rec = live.spells[recId] or {}
	rec.id = tonumber(id) or rec.id
	rec.key = tostring(key)
	if name and name ~= "" then rec.name = tostring(name) end
	if not rec.name and AZS_SpellName and rec.id then rec.name = AZS_SpellName(rec.id) end
	rec.rank = tonumber(rank) or rec.rank or 0
	local cd = tonumber(cdmax)
	if cd and cd > 0 then rec.cd = cd end
	if text and text ~= "" then rec.text = tostring(text) end
	local parsed = P.ParseSpellText(text)
	if parsed then
		if parsed.hit then rec.hit = parsed.hit end
		if parsed.radius then rec.radius = parsed.radius end
		if parsed.secs then rec.secs = parsed.secs end
		if parsed.targets then rec.targets = parsed.targets end
	end
	rec.at = (GetTime and GetTime()) or 0
	local rankNow = tonumber(rec.rank) or 0
	if rankNow >= 1 then
		rec.byRank = rec.byRank or {}
		rec.byRank[tostring(rankNow)] = { hit = rec.hit, radius = rec.radius, secs = rec.secs,
			targets = rec.targets, cd = rec.cd, text = rec.text, at = rec.at }
	end
	live.spells[recId] = rec
	return rec
end

function P.LearnSpellTip(key)
	if not key then return nil end
	key = tostring(key)
	local sp
	for _, one in ipairs(AZS_SPELLS or {}) do
		if type(one) == "table" and one.key == key then
			sp = one
			break
		end
	end
	local id = sp and tonumber(sp.spell) or nil
	local rank = sp and tonumber(sp.rank) or nil
	local cdmax = sp and tonumber(sp.cdmax) or nil
	local text = AZS_SPELLTIPS and AZS_SPELLTIPS[key]
	return P.LearnSpell(key, id, rank, cdmax, text, id and AZS_SpellName and AZS_SpellName(id))
end

function P.LiveItem(name)
	local live = P.LiveDb()
	if not live then return nil end
	local e = P.ItemEntry(name)
	local key = (e and e.key) or tostring(name)
	return live.items[key]
end

function P.LearnItem(name, count, text, slot)
	if not name then return nil end
	local live = P.LiveDb()
	if not live then return nil end
	local e = P.ItemEntry(name)
	local key = (e and e.key) or ("name:" .. tostring(name))
	local rec = live.items[key] or {}
	rec.key = key
	rec.name = tostring(name)
	rec.slot = slot or (e and e.slot) or rec.slot
	local n = tonumber(count) or rec.count or 1
	if n < 1 then n = 1 end
	rec.count = n
	if text and text ~= "" then rec.text = tostring(text) end
	rec.at = (GetTime and GetTime()) or 0
	if rec.text then
		rec.byCount = rec.byCount or {}
		rec.byCount[tostring(n)] = rec.text
	end
	live.items[key] = rec
	return rec
end

function P.SpellFactLines(name)
	local out = {}
	local key = P.SpellKeyByName(name)
	local abil = P.AbilByName(name)
	local rankNow = 0
	local _, spNow = P.SpellKeyOf(name)
	rankNow = tonumber(spNow and spNow.rank) or 0
	if rankNow <= 0 then rankNow = P.SpellRank(name) or (abil and tonumber(abil.rank)) or 0 end

	local live = P.LiveSpell(name)
	local snap = live and live.byRank and live.byRank["1"]
	local m = P.Mech()
	local seed = m and m.spells and m.spells[key]
	local cdNow = (snap and snap.cd) or (seed and seed.cooldown)
	local hitNow = (snap and snap.hit) or (seed and seed.hit)
	local radiusNow = (snap and snap.radius) or (seed and seed.radius)
	local targetsNow = (snap and snap.targets) or (seed and seed.targets)
	local secsNow = snap and snap.secs
	if not secsNow and seed and seed.shapeData then
		local timed = seed.shapeData[seed.shape]
		secsNow = timed and timed.secs
	end
	local parts = {}
	if cdNow and cdNow > 0 then parts[#parts + 1] = "冷却 " .. fmtNum(cdNow) .. "s" end
	if hitNow and hitNow > 0 then parts[#parts + 1] = "伤害 " .. fmtNum(hitNow) end
	if radiusNow and radiusNow > 0 then parts[#parts + 1] = "范围 " .. fmtNum(radiusNow) .. "m" end
	if not radiusNow and seed and seed.range and seed.range > 0 then
		if not cdNow and not hitNow then
			parts[#parts + 1] = "距离 " .. fmtNum(seed.range) .. "m"
		end
	end
	if targetsNow then parts[#parts + 1] = "×" .. tostring(targetsNow) end
	if secsNow and secsNow > 0 then parts[#parts + 1] = "持续 " .. fmtNum(secsNow) .. "s" end
	if #parts > 0 then
		out[#out + 1] = { "基础值：" .. table.concat(parts, " · "), 0.84, 0.74, 0.51 }
	else
		out[#out + 1] = { "基础值：等待数据更新", 0.55, 0.55, 0.55 }
	end

	if rankNow >= 2 then
		local parts = {}
		local _, sp = P.SpellKeyOf(name)
		local baseCd = (snap and snap.cd) or (seed and seed.cooldown)
		local cdmax = tonumber(sp and sp.cdmax)
		if cdmax and baseCd and math.abs(cdmax - baseCd) > 0.05 then
			parts[#parts + 1] = "冷却 " .. fmtNum(cdmax) .. "s"
		end
		local src = live and live.byRank and live.byRank[tostring(rankNow)] or nil
		if not src and AZS_SPELLTIPS and AZS_SPELLTIPS[key] and P.ParseSpellText then
			local okP, seen = pcall(P.ParseSpellText, AZS_SPELLTIPS[key])
			if okP then src = seen end
		end
		if src then
			if src.cd and cdmax == nil and baseCd and math.abs(src.cd - baseCd) > 0.05 then
				parts[#parts + 1] = "冷却 " .. fmtNum(src.cd) .. "s"
			end
			if src.hit and hitNow and math.abs(src.hit - hitNow) > 0.5 then
				parts[#parts + 1] = "伤害 " .. fmtNum(src.hit)
			end
			if src.radius and radiusNow and src.radius ~= radiusNow then
				parts[#parts + 1] = "范围 " .. fmtNum(src.radius) .. "m"
			end
			if src.targets and targetsNow and src.targets ~= targetsNow then
				parts[#parts + 1] = "×" .. tostring(src.targets)
			end
			if src.secs and secsNow and math.abs(src.secs - secsNow) > 0.05 then
				parts[#parts + 1] = "持续 " .. fmtNum(src.secs) .. "s"
			end
		end
		if #parts > 0 then
			out[#out + 1] = { "当前值：" .. table.concat(parts, " · "), 0.55, 0.82, 0.14 }
		elseif src or cdmax then
			out[#out + 1] = { "当前值：和 1 级一样", 0.55, 0.82, 0.14 }
		else
			out[#out + 1] = { "当前值：等待数据更新", 0.55, 0.55, 0.55 }
		end
	end

	local tip = key and AZS_SPELLTIPS and AZS_SPELLTIPS[key]
	local desc = (abil and abil.text and abil.text ~= "") and tostring(abil.text) or nil
	if tip and tip ~= "" then
		local first = true
		for line in string.gmatch(tostring(tip) .. "\n", "(.-)\n") do
			if line ~= "" then
				if first then
					out[#out + 1] = { "效果描述：" .. line, 0.78, 0.78, 0.78 }
					first = false
				else
					out[#out + 1] = { line, 0.78, 0.78, 0.78 }
				end
			end
		end
	elseif desc then
		out[#out + 1] = { "效果描述：" .. desc, 0.78, 0.78, 0.78 }
	else
		out[#out + 1] = { "效果描述：本局还没收到这个技能的文本", 0.55, 0.55, 0.55 }
	end
	return out
end

function P.WithSpellFacts(lines, name)
	local facts = P.SpellFactLines(name)
	if #facts == 0 then return lines end
	for _, l in ipairs(facts) do lines[#lines + 1] = l end
	return lines
end

local panel = CreateFrame("Frame", "BDPickerFrame", UIParent)
local rows = {}
local title, footer
local MAX_ROWS = 4
local MAX_LINES = 34

local state = { kind = nil, cards = {}, hand = 0, waiting = nil, lastPick = nil, recent = {} }
P.State = state

local function ApplyFont(fs, size, flags)
	local obj = _G["AzeriteFont" .. size .. "Outline"]
	if obj then fs:SetFontObject(obj); return end
	for _, path in ipairs({ "Fonts\\ARKai_T.ttf", "Fonts\\ARHei.ttf", "Fonts\\FRIZQT__.TTF" }) do
		local ok = pcall(function() fs:SetFont(path, size, flags or "") end)
		if ok then return end
	end
	fs:SetFontObject(GameFontNormalSmall)
end
P.ApplyFont = ApplyFont

local PANEL_W = 376
local TITLE_Y = -6
local ROW_H = 36
local MAX_ROW_H = 46
local MIN_ROW_H = 16
local BAR_H = 18
local STRIP_GAP = 2
local STRIP_ICON_ROWS = 2
local STRIP_MIN_SIZE = 26
local STRIP_MAX_SIZE = 44
local STRIP_DEF_SIZE = 32
local STRIP_TOP = TITLE_Y - 18
local STRIP_LABEL_H = 10
local STRIP_CARDS_GAP = 8
local PROTECT_H = 4 * MIN_ROW_H + BAR_H

local function StripIconSize()
	local v = tonumber(BDPickerDB and BDPickerDB.stripSize) or STRIP_DEF_SIZE
	if v < STRIP_MIN_SIZE then v = STRIP_MIN_SIZE elseif v > STRIP_MAX_SIZE then v = STRIP_MAX_SIZE end
	return math.floor(v + 0.5)
end

local function StripPerRow()
	local size = StripIconSize()
	local w = ((panel and panel:GetWidth()) or PANEL_W) - 14
	local per = math.floor((w + STRIP_GAP) / (size + STRIP_GAP))
	if per < 1 then per = 1 end
	return per
end

local function StripCount()
	local n = 0
	for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
		n = n + #(P.FocusList(cat) or {})
	end
	return n
end

function P.UiMode()
	local db = BDPickerDB
	if db and (db.uiMode == "mini" or db.uiMode == "tiny") then return db.uiMode end
	if db and db.collapsed then return "tiny" end
	return "full"
end

local function StripRowLimit()
	local m = P.UiMode()
	if m == "mini" then return 1 end
	if m == "tiny" then return 0 end
	return STRIP_ICON_ROWS
end

local function StripRows()
	local per = StripPerRow()
	local rows = math.ceil(StripCount() / per)
	if rows < 1 then rows = 1 end
	local limit = StripRowLimit()
	if rows > limit then rows = limit end
	if rows < 0 then rows = 0 end
	return rows
end

local function StripPitch()
	return StripIconSize() + STRIP_GAP + STRIP_LABEL_H
end
P.StripPitch = StripPitch

local function StripHeight()
	return StripPitch() * StripRows()
end

local function CardYTop()
	return STRIP_TOP - StripHeight() - STRIP_CARDS_GAP
end
P.StripIconSize, P.StripHeight, P.CardYTop = StripIconSize, StripHeight, CardYTop

function P.SetStripSize(v)
	local n = tonumber(v) or STRIP_DEF_SIZE
	n = math.floor(n + 0.5)
	if n < STRIP_MIN_SIZE then n = STRIP_MIN_SIZE elseif n > STRIP_MAX_SIZE then n = STRIP_MAX_SIZE end
	if BDPickerDB and BDPickerDB.stripSize ~= n then
		BDPickerDB.stripSize = n
		if P.RefreshPanel then pcall(P.RefreshPanel) end
	end
	return n
end
P.STRIP_MIN_SIZE, P.STRIP_MAX_SIZE = STRIP_MIN_SIZE, STRIP_MAX_SIZE

local strip = CreateFrame("Frame", "BDPickerStrip", panel)
strip:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, STRIP_TOP)
strip:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, STRIP_TOP)
strip:SetHeight(StripHeight())
panel._strip = strip
local stripBtns = {}
local SLOT_CN = { ring = "戒指", trinket = "饰品", amulet = "护符" }

local function StripWorn(name)
	local gear = _G.AZS_GEAR
	if type(gear) ~= "table" then return nil end
	for _, g in ipairs(gear) do
		if type(g) == "table" and g.name and P.SameItem(g.name, name) then return g end
	end
	return nil
end

local function LegendRow(name)
	local e = P.ItemEntry(name)
	local spell = e and e.spell
	if not spell then return nil end
	local m = P.Mech()
	local rows = m and m.legends
	if type(rows) ~= "table" then return nil end
	for _, row in ipairs(rows) do
		if type(row) == "table" and row.spell == spell then return row end
	end
	return nil
end

local function EffectsLine(row)
	if not row then return nil end
	local parts = {}
	for _, ef in ipairs(row.effects or {}) do
		if type(ef) == "table" then
			if ef.targets then parts[#parts + 1] = "目标+" .. tostring(ef.targets) end
			if ef.area then parts[#parts + 1] = string.format("范围+%d%%", math.floor(ef.area * 100 + 0.5)) end
			if ef.damage then parts[#parts + 1] = string.format("伤害+%d%%", math.floor(ef.damage * 100 + 0.5)) end
			if ef.burn and ef.burn.share then
				parts[#parts + 1] = string.format("点燃+%d%%", math.floor(ef.burn.share * 100 + 0.5))
			end
			if ef.stun and ef.stun.secs then parts[#parts + 1] = "眩晕 " .. fmtNum(ef.stun.secs) .. "s" end
			if ef.weaken then parts[#parts + 1] = string.format("削弱+%d%%", math.floor(ef.weaken * 100 + 0.5)) end
			if ef.reset then parts[#parts + 1] = "重置冷却" end
		elseif type(ef) == "string" then
			parts[#parts + 1] = ef
		end
	end
	if #parts == 0 then return nil end
	local s = "初始（图鉴基础）：" .. table.concat(parts, " · ")
	if row.growth then s = s .. string.format(" · 每级 +%d%%", math.floor(row.growth * 100 + 0.5)) end
	return s
end

local ITEM_STAT_CN = {
	damage = "伤害", cooldown = "冷却", crit = "暴击", crit_damage = "暴击伤害",
	max_health = "最大生命", reduction = "减伤", speed = "移速", luck = "幸运",
	gold = "金币", xp = "经验", regen = "生命回复", pickup = "拾取范围",
	targets = "目标", area = "范围", thorns = "荆棘", lifesteal = "吸血",
	splash = "溅射", echo = "回响", ignite = "点燃", explode = "爆炸",
	jump = "跳跃", kill_heal = "击杀回复", dot_haste = "持续伤害急速",
	duration = "持续", again = "再触发", share = "占比", secs = "秒",
}

local function StatText(k, v)
	local label = ITEM_STAT_CN[k] or tostring(k)
	v = tonumber(v)
	if not v then return nil end
	if v <= 1 then
		return string.format("%s +%d%%", label, math.floor(v * 100 + 0.5))
	end
	return string.format("%s +%s", label, fmtNum(v))
end

local function ItemMechLine(name)
	local e = P.ItemEntry(name)
	local key = e and e.key
	local m = P.Mech()
	if not key or not m or type(m.items) ~= "table" then return nil end
	local row = m.items[key]
	if type(row) ~= "table" then return nil end
	local parts = {}
	local base = tonumber(row.base)
	if base and base > 0 then
		local label = ITEM_STAT_CN[row.behavior] or "效果"
		if base <= 1 then
			parts[#parts + 1] = string.format("%s +%d%%", label, math.floor(base * 100 + 0.5))
		else
			parts[#parts + 1] = string.format("%s +%s", label, fmtNum(base))
		end
	end
	for _, ef in ipairs(row.effects or {}) do
		local txt
		if type(ef) == "string" then
			txt = ITEM_STAT_CN[ef] or ef
		elseif type(ef) == "table" then
			if type(ef[1]) == "string" and #ef == 2 then
				txt = StatText(ef[1], ef[2])
			else
				local bits = {}
				for k, v in pairs(ef) do
					if type(k) == "string" then
						local one = StatText(k, v)
						if one then bits[#bits + 1] = one end
					end
				end
				if #bits > 0 then txt = table.concat(bits, " ") end
			end
		end
		if txt then parts[#parts + 1] = txt end
	end
	if #parts == 0 then return nil end
	return table.concat(parts, " · ")
end

local function StripTips(entry, idx)
	local lines = {}
	local nm = tostring(entry.name)
	if entry.kind == "spell" then
		local owned = P.SpellOwned(nm)
		if owned then
			local rank = tonumber(P.SpellRank(nm)) or 1
			table.insert(lines, { string.format("%s（%d级）", nm, rank), 1, 1, 1 })
		else
			table.insert(lines, { string.format("%s（未获得）", nm), 1, 1, 1 })
		end
		if P.BanishMark(nm) then
			table.insert(lines, { "本局已放逐：这手牌里它被主动放逐掉了", 1, 0.3, 0.3 })
		elseif owned and P.NameAtCap(nm, "spell") then
			local why = P.CapReason(nm, "spell")
			table.insert(lines, { why and ("本局不再自动升级：" .. why)
				or "本局不再自动升级", 1, 0.82, 0.15 })
		end
		if P.WithSpellFacts then P.WithSpellFacts(lines, nm) end
		return lines
	end
	local g = StripWorn(nm)
	local slot = SLOT_CN[entry.cat] or entry.cat
	local lvl = P.ItemPicks(nm)
	local state
	if not g then
		state = "未获得"
	else
		state = string.format("获得 %d 次", lvl)
	end
	table.insert(lines, { string.format("%s（%s · %s）", nm, slot, state), 1, 1, 1 })
	local recItem = P.LiveItem(nm)
	local first = recItem and recItem.byCount and recItem.byCount["1"]
	if first and first ~= "" then
		table.insert(lines, { "基础值：初始（游戏实测）" .. string.gsub(tostring(first), " · ", " / "),
			0.84, 0.74, 0.51 })
	else
		local eff = EffectsLine(LegendRow(nm))
		if not eff then eff = ItemMechLine(nm) end
		if eff then
			table.insert(lines, { "基础值：初始（预置）" .. eff, 0.84, 0.74, 0.51 })
		else
			table.insert(lines, { "基础值：等待数据更新", 0.55, 0.55, 0.55 })
		end
	end
	if g and g.text and g.text ~= "" then
		local txt = string.gsub(tostring(g.text), " · ", " / ")
		if (lvl or 1) > 1 then
			table.insert(lines, { "当前值：" .. txt, 0.55, 0.85, 1 })
		end
		table.insert(lines, { "效果描述：" .. txt, 0.78, 0.78, 0.78 })
	else
		if (lvl or 1) > 1 then
			table.insert(lines, { "当前值：这一局还没拿到", 0.55, 0.55, 0.55 })
		end
		if eff then
			table.insert(lines, { "效果描述：" .. eff, 0.78, 0.78, 0.78 })
		else
			table.insert(lines, { "效果描述：这一局还没拿到", 0.55, 0.55, 0.55 })
		end
	end
	if P.BanishMark(nm) then
		table.insert(lines, { "本局已放逐：这手牌里它被主动放逐掉了", 1, 0.3, 0.3 })
	elseif g and P.NameAtCap(nm, "item") then
		local why = P.CapReason(nm, "item")
		table.insert(lines, { why and ("本局不再自动升级：" .. why)
			or "本局不再自动升级", 1, 0.82, 0.15 })
	end
	return lines
end

local function StripBtn(i)
	local b = stripBtns[i]
	if b then return b end
	b = CreateFrame("Frame", nil, strip)
	b:SetWidth(StripIconSize())
	b:SetHeight(StripIconSize())
	b:SetFrameLevel((strip:GetFrameLevel() or 0) + 2)
	b:EnableMouse(true)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.icon:SetWidth(StripIconSize())
	b.icon:SetHeight(StripIconSize())
	b.ring = {}
	for _, side in ipairs({ "top", "bottom", "left", "right" }) do
		local t = b:CreateTexture(nil, "OVERLAY")
		t:SetTexture(0.95, 0.13, 0.13, 1)
		t:Hide()
		b.ring[side] = t
	end
	b.lvl = b:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(b.lvl, 10, "OUTLINE")
	b.lvl:SetPoint("TOP", b, "BOTTOM", 0, 1)
	b.lvl:SetJustifyH("CENTER")
	b.lvl:SetText("")
	pcall(function() b.lvl:SetShadowOffset(1, -1) end)
	b:SetScript("OnEnter", function(self)
		if not self._entry then return end
		P.TipShow(self, StripTips(self._entry, self._idx))
	end)
	b:SetScript("OnLeave", function() P.TipHide() end)
	stripBtns[i] = b
	return b
end

function P.RefreshStrip()
	if not strip then return end
	if not BDPickerDB or not BDPickerDB.show or P.UiMode() == "tiny" then strip:Hide(); return end
	local order, seenId = {}, {}
	for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
		local kind = (cat == "spell") and "spell" or "item"
		for _, nm in ipairs(P.FocusList(cat) or {}) do
			local cid = (cat == "spell") and ("S:" .. tostring(nm)) or P.CanonId(nm)
			if not seenId[cid] then
				seenId[cid] = true
				order[#order + 1] = { cat = cat, kind = kind, name = nm }
			end
		end
	end
	if #order == 0 then strip:Hide(); return end
	local size = StripIconSize()
	local per = StripPerRow()
	local maxN = per * StripRowLimit()
	if maxN < 1 then strip:Hide(); return end
	strip:SetHeight(StripHeight())
	strip:Show()
	for i, e in ipairs(order) do
		if i > maxN then break end
		local b = StripBtn(i)
		local col = math.floor((i - 1) / per)
		local k = (i - 1) % per
		b:SetWidth(size)
		b:SetHeight(size)
		b.icon:SetWidth(size)
		b.icon:SetHeight(size)
		b:ClearAllPoints()
		local pitch = StripPitch()
		b:SetPoint("TOPLEFT", strip, "TOPLEFT", k * (size + STRIP_GAP), -(col * pitch))
		b._entry, b._idx = e, i
		local ie = P.ItemEntry(e.name)
		local icon = (ie and ie.icon) or P.IconFor(e.kind, e.name)
		b.icon:SetTexture(P.IconPath(icon))
		local owned
		if e.kind == "spell" then
			owned = P.SpellOwned(e.name)
		else
			owned = (StripWorn(e.name) ~= nil)
		end
		if owned and e.kind ~= "spell" and P.LearnItem then
			local ge = StripWorn(e.name)
			pcall(P.LearnItem, e.name, P.ItemPicks(e.name), ge and ge.text, e.cat)
		end
		b._owned = owned
		if owned then
			b.icon:SetVertexColor(1, 1, 1)
			b.icon:SetAlpha(1)
		else
			b.icon:SetVertexColor(0.34, 0.34, 0.34)
			b.icon:SetAlpha(0.5)
		end
		if b.ring then
			local th = 2
			local R = b.ring
			R.top:ClearAllPoints()
			R.top:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
			R.top:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
			R.top:SetHeight(th)
			R.bottom:ClearAllPoints()
			R.bottom:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
			R.bottom:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
			R.bottom:SetHeight(th)
			R.left:ClearAllPoints()
			R.left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
			R.left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
			R.left:SetWidth(th)
			R.right:ClearAllPoints()
			R.right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
			R.right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
			R.right:SetWidth(th)
			local banned = P.BanishMark(e.name)
			local capped = (not banned) and owned and P.NameAtCap(e.name, e.kind)
			local lastHit = (not banned) and P.LastRuleMark(e.name)
			b._mark = banned and "banish" or (lastHit and "last" or (capped and "cap" or nil))
			if banned then
				for _, t in pairs(R) do t:SetTexture(0.95, 0.13, 0.13, 1) end
			elseif lastHit then
				for _, t in pairs(R) do t:SetTexture(1, 0.45, 0.10, 1) end
			elseif capped then
				for _, t in pairs(R) do t:SetTexture(1, 0.82, 0.15, 1) end
			end
			for _, t in pairs(R) do
				if banned or lastHit or capped then t:Show() else t:Hide() end
			end
		end
		if b.lvl then
			local showLv, lvText = false, ""
			if owned and e.kind == "spell" then
				showLv, lvText = true, string.format("%d", tonumber(P.SpellRank(e.name)) or 1)
			elseif owned then
				showLv, lvText = true, string.format("%d", P.ItemPicks(e.name))
			end
			if showLv then
				b.lvl:SetText(lvText)
				pcall(function() b.lvl:SetTextColor(1, 0.82, 0.15) end)
				b.lvl:Show()
			else
				b.lvl:SetText("")
				b.lvl:Hide()
			end
		end
		b:Show()
	end
	for i = math.min(#order, maxN) + 1, #stripBtns do stripBtns[i]:Hide() end
end

function P.CapReason(name, kind)
	if not name then return nil end
	if kind == "spell" then
		local maxRank = P.CapOf(name, "rank")
		local rank = tonumber(P.SpellRank(name)) or 0
		if maxRank and rank >= maxRank then
			return string.format("等级上限 %d 级", maxRank)
		end
		local acc = BDPickerDB and BDPickerDB.acc and BDPickerDB.acc[name]
		if type(acc) == "table" then
			for _, f in ipairs(P.CAP_FIELDS or {}) do
				if f.k ~= "rank" then
					local cap = P.CapOf(name, f.k)
					local cur = tonumber(acc[f.k]) or 0
					if cap and cur >= cap then
						return string.format("%s上限 %s%s", f.label or f.k, fmtNum(cap), f.unit or "")
					end
				end
			end
		end
		return nil
	end
	for _, f in ipairs(P.ITEM_CAP_FIELDS or {}) do
		local cap = P.CapOf(name, f.k)
		if cap then
			local cur = f.stat and P.RuneStat and P.RuneStat(f.stat) or nil
			if tonumber(cur) and tonumber(cur) >= cap then
				return string.format("%s上限 %s%s", f.label or f.k, fmtNum(cap), f.unit or "")
			end
		end
	end
	return nil
end

function P.NameAtCap(name, kind)
	return P.CapReason(name, kind) ~= nil
end

function P.StripTipLines(i)
	local b = stripBtns[i]
	if not b or not b._entry then return nil end
	return StripTips(b._entry, b._idx)
end

function P.StripRing(i)
	local b = stripBtns[i]
	if not b or not b.ring or not b.ring.top then return false end
	return b.ring.top:IsShown() and true or false
end

function P.StripMark(i)
	local b = stripBtns[i]
	if not b then return nil end
	return b._mark
end

function P.StripBadge(i)
	local b = stripBtns[i]
	if not b or not b.lvl then return nil end
	if b.lvl:IsShown() == false then return nil end
	return b.lvl:GetText()
end


local function ToTopLeft(pt, x, y, w, h, s)
	pt = pt or "BOTTOMLEFT"
	x, y, s = tonumber(x) or 0, tonumber(y) or 0, tonumber(s) or 1
	w, h = tonumber(w) or 0, tonumber(h) or 0
	if pt == "TOPLEFT" then return x, y end
	if pt == "TOPRIGHT" then return x - w * s, y end
	if pt == "BOTTOMLEFT" then return x, y + h * s end
	if pt == "BOTTOMRIGHT" then return x - w * s, y + h * s end
	if pt == "CENTER" then return x - w * s * 0.5, y + h * s * 0.5 end
	return x, y
end
P.ToTopLeft = ToTopLeft

local CHIPS = {
	{ key = "autoSpell", label = "技能" },
	{ key = "autoItem", label = "装备" },
	{ key = "autoReroll", label = "刷新" },
	{ key = "autoSkip", label = "跳过" },
	{ key = "autoBanish", label = "放逐" },
}
local CHIP_W, CHIP_GAP = 50, 2
local HEAD_BTN_W = 76
local chips = {}

local CHIP_TIPS = {
	autoSpell = "自动选技能：升级界面出技能卡时自动选建议那张",
	autoItem = "自动选装备：宝藏界面出装备卡时自动选建议那张",
	autoReroll = "自动刷新：这手牌没有优先项时自动重新抽取",
	autoSkip = "自动跳过：刷新用不了（次数/金币不够）时自动跳过",
	["autoBanish"] = "自动放逐：给了目标上限（并在上限面板里勾了放逐）的技能/物品，达到目标后自动放逐",
}

local function LayoutChips()
	local n = #CHIPS
	local gap = 2
	local w = (panel:GetWidth() or PANEL_W)
	local avail = w * 0.55 - 6 - HEAD_BTN_W - (n - 1) * gap
	local cw = math.floor(avail / n)
	if cw < 30 then cw = 30 elseif cw > 50 then cw = 50 end
	for i, b in ipairs(chips) do
		b:SetWidth(cw)
		b:ClearAllPoints()
		b:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6 - HEAD_BTN_W - (n - i) * (cw + gap), TITLE_Y)
	end
end
P.LayoutChips = LayoutChips

local function MakeChip(spec, idx)
	local b = CreateFrame("Button", nil, panel)
	b:SetWidth(CHIP_W)
	b:SetHeight(15)
	b:SetFrameLevel((panel:GetFrameLevel() or 0) + 6)

	b:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6 - (#CHIPS - idx) * (CHIP_W + CHIP_GAP), TITLE_Y)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.bg:SetTexture(1, 1, 1, 0.09)
	b.text = b:CreateFontString(nil, "OVERLAY")
	ApplyFont(b.text, 10, "OUTLINE")
	b.text:SetAllPoints(b)
	b.text:SetJustifyH("CENTER")
	b._key, b._label = spec.key, spec.label
	b:SetScript("OnClick", function()
		BDPickerDB[spec.key] = not BDPickerDB[spec.key]
		P.Log("主窗口切换 %s = %s", spec.key, tostring(BDPickerDB[spec.key]))
		P.RefreshPanel()
		if P.Settings and P.Settings.Refresh then pcall(P.Settings.Refresh) end
	end)
	b:SetScript("OnEnter", function(self)
		self.bg:SetTexture(1, 1, 1, 0.2)
		TipShow(self, {
			{ spec.label .. "：点一下切换", 1, 1, 1 },
			{ CHIP_TIPS[spec.key] or "", 0.7, 0.7, 0.7 },
		})
	end)
	b:SetScript("OnLeave", function(self)
		self.bg:SetTexture(1, 1, 1, 0.09)
		TipHide()
	end)
	chips[#chips + 1] = b
	return b
end

local function BuildUI()
	do

		local w = tonumber(BDPickerDB.panelW) or PANEL_W
		if w < 300 then w = 300 elseif w > 640 then w = 640 end
		panel:SetWidth(w)
		if panel.SetResizable then panel:SetResizable(true) end

		if panel.SetMinResize then
			panel:SetMinResize(300, 40)
			panel:SetMaxResize(640, 600)
		end

		local s = tonumber(BDPickerDB.panelScale) or 1
		if s < 0.7 then s = 0.7 elseif s > 1.8 then s = 1.8 end
		panel:SetScale(s)
	end

	panel:SetFrameStrata("DIALOG")
	panel:SetFrameLevel(30)
	if panel.SetBackdrop then

		panel:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 10,
			insets = { left = 2, right = 2, top = 2, bottom = 2 },
		})
		panel:SetBackdropColor(0.035, 0.035, 0.04, 0.94)
		panel:SetBackdropBorderColor(0.61, 0.55, 0.46, 1)
	end
	panel:SetMovable(true)
	panel:EnableMouse(true)
	panel:SetClampedToScreen(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
	panel:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()

		local pt, _, rel, x, y = self:GetPoint(1)
		if pt then
			BDPickerDB.pos, BDPickerDB.rel = pt, rel
			BDPickerDB.x, BDPickerDB.y = x, y
		end
	end)
	do
		local db = BDPickerDB
		local pt = db.pos or "TOPLEFT"

		local rel = db.rel or pt
		local x, y = db.x, db.y
		if not x or not y then x, y = 40, -60 end
		panel:SetPoint(pt, UIParent, rel, x, y)
	end

	title = panel:CreateFontString(nil, "OVERLAY")
	ApplyFont(title, 12, "OUTLINE")
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, TITLE_Y + 1)
	title:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -118, TITLE_Y + 1)
	title:SetWordWrap(false)
	title:SetJustifyH("LEFT")
	title:SetText("|cff00ff88BD Picker|r")

	local accent = panel:CreateTexture(nil, "ARTWORK")
	accent:SetTexture(0.61, 0.55, 0.46, 0.8)
	accent:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -22)
	accent:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -22)
	accent:SetHeight(1)

	for i, spec in ipairs(CHIPS) do MakeChip(spec, i) end

	local function MakeHeaderBtn(label, rightX, tip, onClick)
		local b = CreateFrame("Button", nil, panel)
		b:SetWidth(34)
		b:SetHeight(15)
		b:SetFrameLevel((panel:GetFrameLevel() or 0) + 8)
		b:SetPoint("TOPRIGHT", panel, "TOPRIGHT", rightX, TITLE_Y)
		b.bg = b:CreateTexture(nil, "BACKGROUND")
		b.bg:SetAllPoints(b)
		b.bg:SetTexture(1, 1, 1, 0.10)
		b.text = b:CreateFontString(nil, "OVERLAY")
		ApplyFont(b.text, 10, "OUTLINE")
		b.text:SetAllPoints(b)
		b.text:SetJustifyH("CENTER")
		b.text:SetText(label)
		b:SetScript("OnClick", onClick)
		b._tip = tip
		b:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.26)
			TipShow(self, { { self._tip or tip, 1, 1, 1 } })
		end)
		b:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, 0.10)
			TipHide()
		end)
		return b
	end

	local closeBtn = MakeHeaderBtn("关闭", -6, "关闭主窗口：之后用 /bdp show 再打开", function()
		BDPickerDB.show = false
		BDPickerDB.collapsed = nil
		if panel then panel._collapsed = nil end
		P.Log("主窗口关闭")
		P.RefreshPanel()
		if P.Settings and P.Settings.Refresh then pcall(P.Settings.Refresh) end
	end)
	local minBtn = MakeHeaderBtn("最小", -42, "最小化 / 展开：只留标题栏和这一排开关", function()
		P.ToggleCollapse()
	end)
	panel._closeBtn, panel._minBtn = closeBtn, minBtn

	local function MakeRow(i)
		local r = CreateFrame("Frame", nil, panel)
		r:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, CardYTop() - (i - 1) * ROW_H)
		r:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, CardYTop() - (i - 1) * ROW_H)
		r:SetHeight(34)
		r:EnableMouse(true)
		r:SetFrameLevel((panel:GetFrameLevel() or 0) + 3)
		r.bg = r:CreateTexture(nil, "BACKGROUND")
		r.bg:SetAllPoints(r)
		r.bg:SetTexture(1, 1, 1, 0.05)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetWidth(28)
		r.icon:SetHeight(28)
		r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 3, -3)
		r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		r.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		r.mark = r:CreateTexture(nil, "OVERLAY")
		r.mark:SetWidth(3)
		r.mark:SetHeight(28)
		r.mark:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -3)
		r.mark:SetTexture(0.3, 1, 0.3, 1)
		r.mark:Hide()
		r.text = r:CreateFontString(nil, "OVERLAY")
		ApplyFont(r.text, 11)
		r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 36, -4)
		r.text:SetPoint("TOPRIGHT", r, "TOPRIGHT", -54, -4)
		r.text:SetJustifyH("LEFT")
		r.text:SetJustifyV("TOP")
		r.text:SetHeight(30)
		r.score = r:CreateFontString(nil, "OVERLAY")
		ApplyFont(r.score, 12, "OUTLINE")
		r.score:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -6)
		r.score:SetJustifyH("RIGHT")
		r:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.13)
			local card = self._card
			if not card then return end
			local lines = {}
			local rar = P.RARITY_CN[tonumber(card.rarity) or 0] or "?"
			table.insert(lines, { string.format("%s  %s", rar, card._name or "?"), 1, 1, 1 })
			if state.kind == "jewel" then
				table.insert(lines, { card._desc or "", 0.75, 0.75, 0.75 })
			else
				for _, l in ipairs(card._lines or {}) do
					local txt = (P.LINE_CN[l.code] or l.code) .. (l.code == "c" and (" -" .. l.n .. "%") or (" +" .. l.n))
					table.insert(lines, { txt, 0.75, 0.75, 0.75 })
				end
			end
			table.insert(lines, { string.format("综合评分 %d", math.floor((card._score or 0) + 0.5)), 1, 0.85, 0.4 })
			if card._rule then
				table.insert(lines, { string.format("命中第 %d 条优先级规则", card._rule), 0.5, 0.8, 1 })
			end
			if self._best then table.insert(lines, { "→ 自动选择就是这一张", 0.35, 1, 0.35 }) end
			if card._capped then
				table.insert(lines, { "|cffff5555封顶：|r" .. card._capped, 1, 0.45, 0.45 })
				table.insert(lines, { "目标：" .. P.CapSummary(card._name or ""), 0.6, 0.6, 0.6 })
			end
			TipShow(self, lines)
		end)
		r:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, self._best and 0.14 or 0.05)
			TipHide()
		end)
		rows[i] = r
		return r
	end

	function P.EnsureRows(n)
		if not n or n < MAX_ROWS then n = MAX_ROWS end
		if n > MAX_LINES then n = MAX_LINES end
		local i = #rows + 1
		while i <= n do MakeRow(i); i = i + 1 end
	end
	for i = 1, MAX_ROWS do MakeRow(i) end

	footer = panel:CreateFontString(nil, "OVERLAY")
	ApplyFont(footer, 10)
	footer:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 10, 5)
	footer:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -64, 5)
	footer:SetJustifyH("LEFT")
	footer:SetJustifyV("MIDDLE")
	footer:SetHeight(12)
	footer:SetWordWrap(false)

	if AZS_SetOnTopOfScreens then AZS_SetOnTopOfScreens("BDPickerFrame", true) end
	if BDPickerDB.collapsed then panel._collapsed = true end

	local gear = CreateFrame("Button", nil, panel)
	gear:SetFrameLevel((panel:GetFrameLevel() or 0) + 5)
	gear:SetWidth(52)
	gear:SetHeight(14)
	gear:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -6, 3)
	gear.text = gear:CreateFontString(nil, "OVERLAY")
	ApplyFont(gear.text, 10, "OUTLINE")
	gear.text:SetPoint("CENTER", gear, "CENTER", 0, 0)
	gear.text:SetText("|cff66ccff设置|r")
	gear:SetScript("OnClick", function() if P.OpenSettings then P.OpenSettings() end end)

	local grip = CreateFrame("Button", nil, panel)
	grip:SetWidth(18)
	grip:SetHeight(18)
	grip:SetFrameLevel((panel:GetFrameLevel() or 0) + 9)
	grip:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
	for i = 1, 2 do
		local len = i * 5
		local hline = grip:CreateTexture(nil, "OVERLAY")
		hline:SetTexture(0.75, 0.75, 0.75, 0.8)
		hline:SetWidth(len)
		hline:SetHeight(1)
		hline:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2 + i * 4)
		local vline = grip:CreateTexture(nil, "OVERLAY")
		vline:SetTexture(0.75, 0.75, 0.75, 0.8)
		vline:SetWidth(1)
		vline:SetHeight(len)
		vline:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2 - i * 4, 2)
	end

	panel._gear, panel._grip = gear, grip

	local stats = panel:CreateFontString(nil, "OVERLAY")
	ApplyFont(stats, 9, "OUTLINE")
	stats:SetPoint("RIGHT", gear, "LEFT", -8, 0)
	stats:SetJustifyH("RIGHT")
	stats:SetText("")
	panel._stats = stats
	footer:ClearAllPoints()
	footer:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 10, 5)
	footer:SetPoint("RIGHT", stats, "LEFT", -6, 0)
	grip:SetScript("OnMouseDown", function(_, button)
		if button and button ~= "LeftButton" then return end
		panel._sizing = true
		if panel.StartSizing then panel:StartSizing("BOTTOMRIGHT") end
	end)
	grip:SetScript("OnMouseUp", function()
		pcall(function() panel:StopMovingOrSizing() end)
		panel._sizing = false
		BDPickerDB.panelW = math.floor((panel:GetWidth() or PANEL_W) + 0.5)
		BDPickerDB.panelH = math.floor((panel:GetHeight() or 60) + 0.5)
		P.Log("主窗尺寸 %dx%d", BDPickerDB.panelW, BDPickerDB.panelH)
		P.RefreshPanel()
	end)
	grip:SetScript("OnHide", function()
		panel._sizing = false
		pcall(function() panel:StopMovingOrSizing() end)
	end)
gear:SetScript("OnEnter", function()
		TipShow(gear, { { "打开 BD Picker 设置面板", 1, 1, 1 } })
	end)
	gear:SetScript("OnLeave", function() TipHide() end)

	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		if not state or #state.cards > 0 then return end
		local src = (state.chat and #state.chat > 0) and state.chat or (state.recent or {})
		local n = #src
		local cap = math.max(1, panel._fitRows or MAX_ROWS)
		if n <= cap then return end
		local off = tonumber(state.chatOffset) or 0
		if (delta or 0) > 0 then off = off + 1 else off = off - 1 end
		if off < 0 then off = 0 end
		if off > n - cap then off = n - cap end
		state.chatOffset = off
		P.RefreshPanel()
	end)

	panel:SetScript("OnUpdate", function()
		P.beatD = (P.beatD or 0) + 1
		pcall(P.TryAutoPick, "panel")
		if P.UpdateOverlay then pcall(P.UpdateOverlay) end
	end)
end

local function RarityTag(r)
	r = tonumber(r) or 0
	return string.format("|c%s%s|r", P.RARITY_COLOR[r] or "ffffffff", P.RARITY_CN[r] or "?")
end
P.RarityTag = RarityTag

local rowFontSize = {}

local function RowInset(r, idle)
	r.text:ClearAllPoints()
	if idle then
		r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 8, -3)
		r.text:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -3)

		r.text:SetWordWrap(false)
	else
		local icon = math.min((r._rh or 34) - 6, 28)
		if icon < 12 then icon = 12 end
		r.text:SetPoint("TOPLEFT", r, "TOPLEFT", icon + 6, -3)
		r.text:SetPoint("TOPRIGHT", r, "TOPRIGHT", -52, -3)
		r.text:SetWordWrap(true)
	end
end
P.RowInset = RowInset

local function LayoutRows(rowH, shown, fontSize)
	for i = 1, #rows do
		local r = rows[i]
		if not r then break end
		r._clipped = (shown and i > shown) or nil
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, CardYTop() - (i - 1) * rowH)
		r:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, CardYTop() - (i - 1) * rowH)
		r:SetHeight(rowH - 2)
		local icon = math.min(rowH - 6, 28)
		if icon < 12 then icon = 12 end
		r.icon:SetWidth(icon)
		r.icon:SetHeight(icon)
		r.icon:ClearAllPoints()
		r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 3, -3)
		r.mark:ClearAllPoints()
		r.mark:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -2)
		r.mark:SetHeight(rowH - 4)

		local fs = tonumber(fontSize) or (rowH >= 30 and 11 or (rowH >= 24 and 10 or 9))
		if rowFontSize[i] ~= fs then
			rowFontSize[i] = fs
			ApplyFont(r.text, fs)
			ApplyFont(r.score, fs + 1, "OUTLINE")
		end
		r.text:ClearAllPoints()
		r.text:SetPoint("TOPLEFT", r, "TOPLEFT", icon + 6, -3)
		r.text:SetPoint("TOPRIGHT", r, "TOPRIGHT", -52, -3)
		r.text:SetHeight(rowH - 4)
		r.score:ClearAllPoints()
		r.score:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -5)
		r._rh = rowH
	end
end

function P.SetUiMode(mode)
	if not BDPickerDB then return end
	if mode ~= "mini" and mode ~= "tiny" then mode = "full" end
	BDPickerDB.uiMode = (mode == "full") and nil or mode
	BDPickerDB.collapsed = (mode == "tiny") and true or nil
	if panel then panel._collapsed = (mode == "tiny") end
	P.Log("主窗口 uiMode = %s", mode)
	P.RefreshPanel()
end

function P.ToggleCollapse()
	local m = P.UiMode()
	if m == "full" then
		P.SetUiMode("mini")
	elseif m == "mini" then
		P.SetUiMode("tiny")
	else
		P.SetUiMode("full")
	end
end

-- sk 是「跳过本手可获得的金币」（客户端文案 Skip +N gold）。
-- 自动跳过时记下当时的 sk，下一手牌到达后入账；手动跳过仍按金币增量等于 sk 识别。
function P.CreditSkip(reward, tag, force)
	local r = tonumber(reward)
	if not r or r <= 0 then
		P.Dbg("跳过未入账：奖励值为 %s（sk/界面/记忆都没拿到）", tostring(reward))
		return false
	end
	local hand = tonumber(state.hand) or 0
	local last = tonumber(state.skipCreditHand)
	if not force and last and hand <= last then
		P.Dbg("跳过未入账：手号未前进（hand=%d 上次=%d）", hand, last)
		return false
	end
	state.skipCreditHand = hand
	state.skipAutoCreditedHand = hand
	state.skipGold = (tonumber(state.skipGold) or 0) + r
	state.skipGoldKeep = nil
	P.Log("跳过奖励 +%d 金币（%s，本局累计 %d）", r, tostring(tag or "跳过"), state.skipGold)
	P.Dbg("跳过入账 +%d（%s）hand=%d 本局累计=%d", r, tostring(tag or "跳过"), hand, state.skipGold)
	if P.NoteDebugAction then pcall(P.NoteDebugAction, "skip", string.format("%s 奖励金币 +%d", tostring(tag or "跳过"), r)) end
	if P.UpdateStats then pcall(P.UpdateStats) end
	return true
end

function P.TallySkipGold(goldNow, reward, pending)
	local r = tonumber(reward)
	if not r or r <= 0 then return false end
	if state.skipCreditHand == state.hand then return false end
	if tonumber(state.skipAutoCreditedHand) == ((tonumber(state.hand) or 0) - 1) then return false end
	local g, prev = tonumber(goldNow), tonumber(state.prevGold)
	local ok
	if pending then
		ok = (g == nil or prev == nil or g >= prev)
	else
		ok = (g ~= nil and prev ~= nil and (g - prev) == r)
	end
	if not ok then return false end
	state.skipGold = (tonumber(state.skipGold) or 0) + r
	state.skipCreditHand = state.hand
	state.skipPending = nil
	P.Log("跳过奖励 +%d 金币（本局累计 %d）", r, state.skipGold)
	P.UpdateStatSnapshot()
	if P.UpdateStats then pcall(P.UpdateStats) end
	return true
end

function P.UpdateStatSnapshot()
	local rr = tonumber(state.rr)
	if rr == nil then
		local bn0 = tonumber(state.bn)
		if bn0 ~= nil then
			local tb0 = math.max(tonumber(BDPickerDB.maxBn) or 0, bn0)
			local ub0 = tb0 - bn0
			if ub0 < 0 then ub0 = 0 end
			state.statBUsed, state.statBTotal = ub0, tb0
		end
		return
	end
	local bn = tonumber(state.bn)
	local learned = tonumber(BDPickerDB.maxRr) or 1
	if learned < 1 then learned = 1 end
	local handR = tonumber(state.runRRBase) or tonumber(state.handRR)
	if handR == nil then handR = rr end
	if handR < 0 then handR = 0 end
	local goldR = tonumber(state.goldRerolls) or 0
	if goldR < 0 then goldR = 0 end
	local usedFree = handR - rr
	if usedFree < 0 then usedFree = 0 end
	if usedFree > handR then usedFree = handR end
	local usedR = usedFree + goldR
	local totalR = handR
	if totalR <= 0 then totalR = learned end
	local totalB = math.max(tonumber(BDPickerDB.maxBn) or 0, bn or 0)
	local usedB
	if bn ~= nil then
		usedB = totalB - bn
	else
		usedB = tonumber(state.statBUsed) or 0
	end
	if usedB < 0 then usedB = 0 end
	state.statRUsed, state.statRTotal = usedR, totalR
	state.statBUsed, state.statBTotal = usedB, totalB
end

function P.ResetStatSnapshot()
	state.skipArmed, state.skipArmedAt = nil, nil
	state.rerollArmed, state.rerollArmedAt = nil, nil
	state.rerollBase, state.rerollPrice, state.rerollAt = nil, nil, nil
	state.mailGold = nil
	state.statRUsed = 0
	state.statRTotal = tonumber(state.runRRBase) or tonumber(BDPickerDB.maxRr) or 1
	state.statBUsed = 0
	state.statBTotal = tonumber(BDPickerDB.maxBn) or 0
end

function P.UpdateStats()
	if not panel or not panel._stats then return end
	if tonumber(state.rr) ~= nil then pcall(P.UpdateStatSnapshot) end
	local usedR, totalR = tonumber(state.statRUsed), tonumber(state.statRTotal)
	local usedB, totalB = tonumber(state.statBUsed), tonumber(state.statBTotal)
	if usedR == nil or usedB == nil then
		local rr = tonumber(state.rr) or 0
		local handR = tonumber(state.runRRBase) or tonumber(state.handRR) or rr
		local goldR = tonumber(state.goldRerolls) or 0
		if goldR < 0 then goldR = 0 end
		totalR = totalR or handR
		if not totalR or totalR <= 0 then totalR = tonumber(BDPickerDB.maxRr) or 1 end
		usedR = math.max(0, math.min(handR - rr, handR)) + goldR
		local bn = tonumber(state.bn) or 0
		totalB = totalB or math.max(tonumber(BDPickerDB.maxBn) or 0, bn)
		usedB = totalB - bn
		if usedB < 0 then usedB = 0 end
	end
	local gold = tonumber(state.skipGold) or 0
	panel._stats:SetText(string.format("|cff8d8878刷新(%d/%d) 放逐(%d/%d) 跳过金币(%d)|r",
		usedR, totalR, usedB, totalB, gold))
end

function P.RefreshPanel()
	if not panel then return end
	P.lastHand, P.lastKind = state.cards, state.kind
	if not BDPickerDB.show then panel:Hide(); return end
	panel:Show()

	if P.LayoutChips then pcall(P.LayoutChips) end
	local isItem = state.kind == "jewel"
	local modeText = isItem and "物品" or (state.kind and "技能" or "待命")
	title:SetText("|cff00ff88BD Picker|r |cff8d8878" .. modeText .. "|r")
	if P.RefreshStrip then pcall(P.RefreshStrip) end

	for _, chip in ipairs(chips) do
		local on = BDPickerDB[chip._key]
		chip.text:SetText(string.format("%s |c%s%s|r", chip._label,
			on and "ff44ff44" or "ff888888", on and "开" or "关"))
		chip.bg:SetTexture(on and 0.08 or 0.05, on and 0.4 or 0.05, on and 0.16 or 0.05, 0.9)
	end

	local uiMode = P.UiMode()
	if panel._minBtn then
		panel._minBtn.text:SetText(uiMode == "full" and "迷你" or (uiMode == "mini" and "最小" or "展开"))
		local tip = uiMode == "full" and "迷你：只留标题、开关和一排 BD 图标"
			or (uiMode == "mini" and "最小：只留标题和开关" or "展开：恢复完整窗口")
		panel._minBtn._tip = tip
	end
	if uiMode == "tiny" then
		panel:SetHeight(24)
		footer:Hide()
		for i = 1, #rows do rows[i]:Hide() end
		if panel._gear then panel._gear:Hide() end
		if panel._strip then panel._strip:Hide() end
		if panel._grip then panel._grip:Hide() end
		if panel._stats then panel._stats:Hide() end
		return
	end
	if uiMode == "mini" then
		panel:SetHeight(-STRIP_TOP + StripHeight() + 6)
		footer:Hide()
		for i = 1, #rows do rows[i]:Hide() end
		if panel._gear then panel._gear:Hide() end
		if panel._grip then panel._grip:Hide() end
		if panel._stats then panel._stats:Hide() end
		if panel._strip then panel._strip:Show() end
		return
	end
	if panel._gear then panel._gear:Show() end
	if panel._grip then panel._grip:Show() end
	if panel._stats then panel._stats:Show() end
	P.UpdateStats()

	local needH = -CardYTop() + 4 * ROW_H + BAR_H
	local keep = tonumber(BDPickerDB.panelH)
	local h
	if panel._sizing then
		h = panel:GetHeight() or needH
	else
		h = keep or needH
	end
	if h < 44 then h = 44 end
	panel:SetHeight(h)

	local avail = h + CardYTop() - BAR_H
	local want = tonumber(BDPickerDB.panelFont) or 11
	if want < 8 then want = 8 elseif want > 16 then want = 16 end

	local font = want
	while font > 8 and (font * 2 + 8) * 4 > avail do font = font - 1 end
	local rowH = font * 2 + 8
	if rowH > MAX_ROW_H + 6 then rowH = MAX_ROW_H + 6 end
	if rowH < MIN_ROW_H then rowH = MIN_ROW_H end

	local shown = math.floor(avail / rowH)
	if avail < MIN_ROW_H * 4 then
		shown = math.max(0, math.floor(avail / MIN_ROW_H))
	end
	if shown > MAX_LINES then shown = MAX_LINES end
	if P.EnsureRows then P.EnsureRows(math.max(shown, MAX_ROWS)) end
	panel._fitRows = math.max(shown, 1)
	LayoutRows(rowH, shown, font)

	local idleLines = {}
	if #state.cards == 0 then
		local src = (state.chat and #state.chat > 0) and state.chat or (state.recent or {})
		local n = #src
		local cap = math.max(1, shown or MAX_ROWS)

		local off = tonumber(state.chatOffset) or 0
		if off > n - cap then off = n - cap end
		if off < 0 then off = 0 end
		state.chatOffset = off
		local last = n - off
		local from = math.max(1, last - cap + 1)
		for k = from, last do idleLines[#idleLines + 1] = src[k] end
	end

	local best, bestScore = nil, -1e9
	for i, card in ipairs(state.cards) do
		if (card._score or 0) > bestScore then best, bestScore = i, card._score end
	end

	if state.plan and state.plan.pickIdx then best = state.plan.pickIdx end

	for i = 1, #rows do
		local r = rows[i]
		local card = ((i <= MAX_ROWS) and not r._clipped) and state.cards[i] or nil
		if card then

			local rcol = P.RARITY_COLOR[tonumber(card.rarity) or 0] or "ffffffff"
			local head = string.format("%d  %s |c%s%s|r", i, RarityTag(card.rarity), rcol, card._name or "?")
			if not isItem then
				if tonumber(card.new) == 1 then
					head = head .. " |cff44ff44新|r"
				else
					head = head .. string.format(" |cff999999%d»%d|r", (tonumber(card.rank) or 1) - 1, tonumber(card.rank) or 1)
				end
			end
			if card._rule then head = head .. string.format(" |cff66ccff规则%d|r", card._rule) end
			if card._capped then head = head .. " |cffff5555封顶|r" end
			local body
			if isItem then
				body = card._desc or ""
			else
				local parts = {}
				for _, l in ipairs(card._lines or {}) do table.insert(parts, LineText(l)) end
				body = table.concat(parts, "  ")
			end
			if i == best then head = "|cff44ff44▶|r " .. head end
			RowInset(r, false)
			r.text:SetText(head .. "\n" .. body)
			r.score:SetText(string.format("%d", math.floor((card._score or 0) + 0.5)))
			r.score:SetTextColor(0.9, 0.85, 0.5)
			r.bg:SetTexture(1, 1, 1, i == best and 0.14 or 0.05)
			r.icon:SetTexture(P.IconPath(P.IconFor(isItem and "item" or "spell", card._name)))
			r.icon:Show()
			r.mark:Show()
			if i == best then r.mark:SetTexture(0.3, 1, 0.3, 1) else r.mark:SetTexture(0.45, 0.45, 0.45, 1) end
			r._card, r._best = card, (i == best)
			r:Show()
		elseif #state.cards == 0 and idleLines[i] and not r._clipped then

			RowInset(r, true)
			r.text:SetText(idleLines[i])
			r.score:SetText("")
			r.icon:Hide()
			r.mark:Hide()
			r.bg:SetTexture(1, 1, 1, 0.035)
			r._card, r._best = nil, nil
			r:Show()
		else
			r.text:SetText("")
			r.score:SetText("")
			r._card, r._best = nil, nil
			r:Hide()
		end
	end

	if #state.cards > 0 then
		local txt = string.format("|cff888888建议|r |cff44ff44#%d|r", best or 0)
		if state.plan and state.plan.fallback and not state.plan.fallbackAuto then

			txt = txt .. "  |cff888888（综合评分·不自动）|r"
		end
		if state.lastPick then txt = txt .. "  |cff888888上次: |r" .. state.lastPick end
		footer:SetText(txt)
	else

		local off = tonumber(state.chatOffset) or 0
		if off > 0 then
			footer:SetText(string.format("|cff888888等待卡片…（已上翻 %d 行）|r", off))
		else
			footer:SetText("|cff888888等待卡片…|r")
		end
	end
end

local function ScoreHand(kind, list)
	local db = BDPickerDB
	for _, card in ipairs(list) do
		local base = (kind == "jewel") and BaseScoreItem(card, db) or BaseScoreSpell(card, db)
		local bonus, ruleIdx, ruleObj = P.RuleBonus(kind, card)
		card._base = base
		card._score = base + bonus
		card._rule = ruleIdx
		card._ruleObj = ruleObj
		local lastBonus, lastIdx, lastObj = P.RuleBonus(kind, card, true)
		card._lastRule = lastIdx
		card._lastRuleObj = lastObj
		card._lastScore = base + (lastBonus or 0)

		if kind == "jewel" then
			local blocked, worn, wp, cp = P.AmuletBlock(card)
			if blocked then
				card._noReplace = true
				card._blockWorn, card._blockWornPos, card._blockMyPos = worn, wp, cp
			end
		end
	end
	return list
end

local function BestIndex()
	local best, bestScore = nil, -1e9
	for i, card in ipairs(state.cards) do
		if (card._score or 0) > bestScore then best, bestScore = i, card._score end
	end
	return best, bestScore
end
P.BestIndex = BestIndex

local function OnCards(msg)
	-- 上一手若被跳过/放逐（没有选卡），动作还缓存在 handActions，先补记到当前局时间线。
	if P.DebugOn() and P.FlushPendingDebugActions then pcall(P.FlushPendingDebugActions) end
	state.hand = state.hand + 1
	state.waiting = nil
	local f = (AZS_Fields and AZS_Fields(msg)) or {}
	local payload = string.match(msg, ";c=(.*)$") or ""

	local kind = f.kind
	if kind ~= "jewel" and kind ~= "spell" then
		kind = string.find(payload, "~", 1, true) and "jewel" or "spell"
	end
	state.kind = kind
	state.kindRaw = f.kind

	local prevSkipReward = state.skipReward
	state.skipReward = tonumber(f.sk) or tonumber(AZS_CARDS and AZS_CARDS.sk) or 0
	if state.skipReward <= 0 then state.skipReward = P.SkipGoldFromUI() or 0 end
	if state.skipReward <= 0 and type(BDPickerDB) == "table" then
		state.skipReward = tonumber(BDPickerDB.skipGoldUnit) or 0
	end
	if state.skipReward > 0 then
		state.skipRewardLast = state.skipReward
		if type(BDPickerDB) == "table" then BDPickerDB.skipGoldUnit = state.skipReward end
	end
	state.gold = tonumber(f.gold)
	if state.lastAction ~= "reroll" then state.rerollChain = 0 end
	state.cards = {}

	if payload ~= "" then
		local rr = tonumber(f.rr) or 0
		local bn = tonumber(f.bn) or 0
		local runGold = (AZS_RUN and tonumber(AZS_RUN.gold)) or nil
		if P.ConfirmReroll then pcall(P.ConfirmReroll, tonumber(f.gold) or runGold) end
		if state.skipGoldKeep then
			state.skipGold = 0
			state.skipGoldKeep = nil
			state.skipPending = nil
			state.skipCreditHand = nil
			state.skipAutoCreditedHand = nil
			state.skipAwaitGold = nil
			state.skipArmed, state.skipArmedAt = nil, nil
			state.rerollArmed, state.rerollArmedAt = nil, nil
			state.mailGold = nil
		end
		local skipPending = (state.skipPending == true)
		P.TallySkipGold(runGold, prevSkipReward, skipPending)
		state.skipPending = nil
		local prevRR, prevBn, prevGold = state.prevRR, state.prevBn, state.prevGold
		local acted = (state.handChanged == true)
		state.handChanged = nil
		local sameHand, newHand = false, (prevRR == nil)
		if prevRR ~= nil then
			if rr < prevRR then
				sameHand = true
			elseif rr > prevRR then
				newHand = true
			elseif acted then
				newHand = true
			else
				sameHand = true
			end
		end
		-- 金币刷新的计数全部由按键/按钮上的动作挂钩负责（见 P.ArmAction），这里不再用金币差额补记
		state.bn, state.rr = bn, rr
		-- 分母 = 本局第一次看到的「重新抽取 N」，天赋加成已经体现在这个数字里，
		-- 所以整局锁死不再改：第一次 6 就是 6，第一次 5 就是 5。
		if state.runRRBase == nil then state.runRRBase = rr end
		state.handRR = state.runRRBase
		if newHand then
			state.goldPaidPending = nil
		end
		state.prevRR, state.prevBn, state.prevGold = rr, bn, runGold
		state.goldSeen = runGold
		P.Dbg("报文 hand=%d rr=%s bn=%s gold=%s rc=%s sk=%s %s", tonumber(state.hand) or -1,
			tostring(rr), tostring(bn), tostring(runGold), tostring(f.rc), tostring(state.skipReward),
			newHand and "新手" or "同手")
		state.skipRewardPrev = state.skipReward
		if rr > (tonumber(BDPickerDB.maxRr) or 1) then BDPickerDB.maxRr = rr end
		if bn > (tonumber(BDPickerDB.maxBn) or 0) then BDPickerDB.maxBn = bn end
		P.UpdateStatSnapshot()
	end

	if kind == "jewel" then
		local names = { "mode", "rarity", "icon", "name", "effect", "detail", "note", "slot" }
		for entry in string.gmatch(payload, "[^/]+") do
			local row, i = {}, 1
			for v in string.gmatch(entry .. "~", "([^~]*)~") do
				if names[i] then
					row[names[i]] = (names[i] == "rarity") and (tonumber(v) or 0) or v
				end
				i = i + 1
			end
			if row.name then
				local parts = {}
				for part in string.gmatch((row.effect or "") .. ",", "([^,]+)") do
					local clean = string.gsub(part, "^%s+", "")
					clean = string.gsub(clean, "%s+$", "")
					if clean ~= "" then table.insert(parts, clean) end
				end
				local desc = table.concat(parts, " · ")
				local MODE_CN = { amulet = "新护符", empower = "强化", grow = "强化", gold = "金币", new = "新增" }
				if row.mode and MODE_CN[row.mode] then
					desc = "|cff999999" .. MODE_CN[row.mode] .. "|r " .. desc
				end
				row._desc = desc
				row._name = row.name
				row._cname = row.name
				row._matchText = (row.effect or "") .. "," .. (row.detail or "")

				P.NoteItemIcon(row.name, row.icon)
				local okE, e = pcall(P.ItemEntry, row.name)
				if okE and e and e.spell then
					row._lspell, row._item = e.spell, e
					row._shown = row.name
					P.LearnLegendBase(e.spell, row.name)
					row._cname = P.LegendName(e)
					row._name = row._cname
					P.NoteItemIcon(row._cname, row.icon)
					if not row.icon or row.icon == "" then row.icon = e.icon end
					if e.slot then P.NoteSlot(row._cname, e.slot) end
				elseif okE and e then
					row._item = e
					row._cname = (P.LStr and P.LStr(e.en)) or row.name
				end

				P.NoteItemAffixes(row._cname, row._matchText)

				P.NoteSlot(row._cname, row.slot)
				if not BDPickerDB.seenItems[row._cname] then
					BDPickerDB.seenItems[row._cname] = true
				end
				table.insert(state.cards, row)
			end
		end
	else
		local list = AZS_List and AZS_List((string.gsub(payload, "/", ";")),
			{ "key", "spell", "rank", "rarity", "new", "lines" }) or {}
		for _, row in ipairs(list) do
			local id = tonumber(row.spell)
			row._name = (id and AZS_SpellName and AZS_SpellName(id)) or row.key or "?"
			row._cname = row._name
			row._lines = ParseLines(row.lines)
			local set = {}
			for _, l in ipairs(row._lines) do set[l.code] = true end
			row._letterSet = set
			row._matchText = ""
			RecordPool(row._name, row._lines)
			table.insert(state.cards, row)
		end
	end

	ScoreHand(state.kind, state.cards)

	if state.kind == "spell" then
		state.learned = state.learned or {}
		for _, card in ipairs(state.cards) do
			local nm = card._name
			local nw = tonumber(card.new) or 0
			local rk = tonumber(card.rank) or 0
			if nm and rk > 0 then
				state.knownRank = state.knownRank or {}
				if rk > (state.knownRank[nm] or 0) then state.knownRank[nm] = rk end
				if nw ~= 1 then state.learned[nm] = true end
			end
		end
	end

	for i, card in ipairs(state.cards) do
		local reason = P.CardCapReason(state.kind, card)
		if reason then card._capped = reason end
	end

	P.RefreshPanel()
	P.Plan()
	if P.UpdateOverlay then pcall(P.UpdateOverlay) end
	-- 每手牌一到达就写一份完整快照（含被跳过/放逐/刷新的手），保证能整局重放。
	if P.DebugOn() and P.RecordDebugDeal then pcall(P.RecordDebugDeal, "deal") end
end

function P.Rescore()
	if not state or not state.cards or #state.cards == 0 then return false end
	for _, card in ipairs(state.cards) do
		card._noReplace, card._blockWorn, card._blockWornPos, card._blockMyPos = nil, nil, nil, nil
	end
	ScoreHand(state.kind, state.cards)
	for i, card in ipairs(state.cards) do
		card._capped = P.CardCapReason(state.kind, card)
	end
	P.RefreshPanel()
	P.Plan(true)
	if P.UpdateOverlay then pcall(P.UpdateOverlay) end
	return true
end

local function TrayUsable(name)
	local b = _G[name]
	if not b then return true, "没有这个按钮" end
	local ok, off = pcall(function() return b.off end)
	if ok and off then return false, "游戏里按钮置灰（off）" end
	local ok2, shown = pcall(function() return b:IsShown() end)
	if ok2 and shown == false then return false, "游戏里按钮已隐藏" end
	return true, nil
end
P.TrayUsable = TrayUsable

function P.SkipReady()
	local f = AZS_CARDS or {}
	if f.kind ~= "spell" and f.kind ~= "jewel" then return false end
	local usable = TrayUsable("AZSCardsSkip")
	return usable and true or false
end

function P.RerollReady()
	local usable = TrayUsable("AZSCardsReroll")
	if not usable then return false end
	if type(Busy) == "function" and Busy() then return false end
	return true
end

-- 玩家自己按 X 跳过时，插件必须也能记一笔
function P.OnSkipFired(why)
	local f = AZS_CARDS or {}
	if f.kind ~= "spell" and f.kind ~= "jewel" then return end
	local now = GetTime()
	if state.skipFireAt and now - state.skipFireAt < 1.0 then return end
	state.skipFireAt = now
	local sk = tonumber(state.skipReward)
	if not sk or sk <= 0 then sk = tonumber(state.skipRewardLast) end
	if not sk or sk <= 0 then sk = tonumber(BDPickerDB.skipGoldUnit) end
	P.Dbg("检测到跳过（%s）sk=%s 累计=%s", tostring(why), tostring(sk), tostring(state.skipGold))
	state.skipAwaitGold = (AZS_RUN and tonumber(AZS_RUN.gold)) or true
	if sk and sk > 0 then
		if P.CreditSkip(sk, "跳过·" .. tostring(why), true) then
			state.skipAwaitGold = nil
			P.Print(string.format("|cffff3333跳过记入金币|r +%d（本局累计 %d）", sk, state.skipGold))
		end
	end
end

-- 手动动作记账：游戏的 Skip / Reroll 是 Cards.lua 里的局部函数，全局拿不到，
-- 所以在按键与托盘按钮上挂钩，捕获到动作就直接记一次，不再等报文、不再猜金币差。
-- （开箱子得的金币是 20、40…逐次递增，靠金币变化判断会误判，所以只看事件本身。）
function P.ArmAction(kind)
	local now = GetTime()
	local sk = tonumber(state.skipReward) or tonumber(AZS_CARDS and AZS_CARDS.sk) or 0

	if kind == "skip" then
		local kindCard = AZS_CARDS and AZS_CARDS.kind
		if kindCard ~= "spell" and kindCard ~= "jewel" then return end
		if state.skipFiredAt and now - state.skipFiredAt < 0.6 then return end
		state.skipFiredAt = now
		if sk <= 0 then
			P.Dbg("捕获跳过，但没有奖励值，不记")
			return
		end
		P.Dbg("捕获跳过 sk=%s 本局累计=%s", tostring(sk), tostring(state.skipGold))
		if P.CreditSkip(sk, "手动跳过", true) then
			P.Print(string.format("|cffff3333跳过记入金币|r +%d（本局累计 %d）", sk, state.skipGold))
		end

	elseif kind == "reroll" then
		if state.rerollFiredAt and now - state.rerollFiredAt < 0.6 then return end
		state.rerollFiredAt = now
		local f = AZS_CARDS or {}
		local rr = tonumber(state.rr)
		if rr == nil then rr = tonumber(f.rr) or 0 end
		-- 还有免费次数时，次数由 rr 的减少自然体现，不额外记
		if rr > 0 then
			P.Dbg("捕获刷新（免费）rr=%s，不额外计数", tostring(rr))
			return
		end
		-- 按下去的这一刻，报文里的 rc 就是「这一次」要付的价（刷完才变成下一次的 300/900）
		local price = tonumber(f.rc) or tonumber(state.rerollCost) or 0
		local gold = (AZS_RUN and tonumber(AZS_RUN.gold)) or tonumber(state.gold) or 0
		if price > 0 and gold < price then
			P.Dbg("捕获刷新但金币不够这一次（%s < %s），不记", tostring(gold), tostring(price))
			return
		end
		state.rerollBase = gold
		state.rerollPrice = price
		state.rerollAt = now
		P.Dbg("待确认刷新：本次价=%s 金币=%s", tostring(price), tostring(gold))
	else
		return
	end
end

-- 刷新扣款核对：按下去时的金币 - 现在的金币 ≥ 本次刷新价（容掉掉落收入，按 80% 算），才记一次
function P.ConfirmReroll(newGold)
	local base = tonumber(state.rerollBase)
	local price = tonumber(state.rerollPrice)
	if base == nil or price == nil then return end
	local now = GetTime()
	if now - (tonumber(state.rerollAt) or 0) > 30 then
		state.rerollBase, state.rerollPrice, state.rerollAt = nil, nil, nil
		P.Dbg("待确认刷新超时作废")
		return
	end
	newGold = tonumber(newGold)
	if newGold == nil then return end
	local drop = base - newGold
	local need = (price > 0) and math.floor(price * 0.8) or 1
	if drop < need then
		P.Dbg("刷新核对：金币 %s→%s 只掉了 %d（需要 %d）", tostring(base), tostring(newGold), drop, need)
		return
	end
	state.rerollBase, state.rerollPrice, state.rerollAt = nil, nil, nil
	state.goldRerolls = (tonumber(state.goldRerolls) or 0) + 1
	P.Log("金币刷新 +1（扣 %d，本局累计 %d）", drop, state.goldRerolls)
	P.Dbg("确认金币刷新：金币 %s→%s 掉了 %d，价 %d，累计=%d", tostring(base), tostring(newGold),
		drop, price, state.goldRerolls)
	P.Print(string.format("|cffff3333金币刷新计数|r +1（本局第 %d 次）", state.goldRerolls))
	if P.UpdateStatSnapshot then pcall(P.UpdateStatSnapshot) end
	if P.UpdateStats then pcall(P.UpdateStats) end
end

-- 玩家自己按 R 刷新时，免费次数已为 0 就说明这次花的是金币
function P.OnRerollFired(why)
	local now = GetTime()
	if state.rerollFireAt and now - state.rerollFireAt < 0.8 then return end
	state.rerollFireAt = now
	local f = AZS_CARDS or {}
	local rr = tonumber(state.rr)
	if rr == nil then rr = tonumber(f.rr) or 0 end
	P.Dbg("检测到刷新（%s）rr=%s rc=%s gold=%s 累计=%s", tostring(why), tostring(rr),
		tostring(f.rc), tostring(AZS_RUN and AZS_RUN.gold), tostring(state.goldRerolls))
	if rr > 0 then return end
	state.goldRerolls = (tonumber(state.goldRerolls) or 0) + 1
	state.goldPaidPending = true
	state.lastAction = "reroll"
	state.handChanged = true
	P.Log("金币刷新 +1（%s，本手累计 %d）", tostring(why), state.goldRerolls)
	P.Dbg("金币刷新 +1（%s）累计=%d", tostring(why), state.goldRerolls)
	if P.NoteDebugAction then pcall(P.NoteDebugAction, "reroll", string.format("%s 金币刷新（rr=%s rc=%s）", tostring(why), tostring(rr), tostring(f.rc))) end
	P.Print(string.format("|cffff3333金币刷新计数|r +1（本手第 %d 次）", state.goldRerolls))
	if P.UpdateStatSnapshot then pcall(P.UpdateStatSnapshot) end
	if P.UpdateStats then pcall(P.UpdateStats) end
end

-- 金币刷新可能不重发卡片报文，所以直接盯金币：免费次数已为 0、金币下降正好是刷新价，就记一次。
function P.NoteGoldTick()
	local g = AZS_RUN and tonumber(AZS_RUN.gold)
	if g == nil then return end
	local prev = tonumber(state.goldSeen)
	state.goldSeen = g
	if prev ~= nil and g ~= prev and P.Dbg then
		if g < prev or state.rerollBase then
			P.Dbg("金币流水 %d→%d（%+d）", prev, g, g - prev)
		end
	end
	-- 刷新的扣款核对要跟着实时金币走，不能等卡片报文（报文里的 gold 晚一步）
	if P.ConfirmReroll then pcall(P.ConfirmReroll, g) end
end

function P.CanReroll()
	local f = AZS_CARDS or {}
	local usable, why = TrayUsable("AZSCardsReroll")
	if not usable then return false, "“重新抽取”按钮当前不可用（" .. tostring(why) .. "）" end
	if Busy and Busy() then return false, "游戏正在处理上一手牌" end
	if (tonumber(f.rr) or 0) > 0 then return true, "还有免费刷新" end
	local cost = tonumber(f.rc) or 0
	local gold = (AZS_RUN and tonumber(AZS_RUN.gold)) or 0
	if not BDPickerDB.rerollUseGold then return false, "刷新要花金币，但“刷新用金币”是关的" end
	if gold >= cost then return true, string.format("花 %d 金币（现有 %d）", cost, gold) end
	return false, string.format("金币不够（现有 %d，需要 %d）", gold, cost)
end

function P.CanSkip()
	local f = AZS_CARDS or {}
	if f.kind and f.kind ~= "spell" and f.kind ~= "jewel" then
		return false, "这一手没有「跳过」"
	end
	local usable, why = TrayUsable("AZSCardsSkip")
	if not usable then return false, "“跳过”按钮当前不可用（" .. tostring(why) .. "）" end
	if Busy and Busy() then return false, "游戏正在处理上一手牌" end
	local sk = tonumber(f.sk) or 0
	if sk > 0 and not BDPickerDB.skipUseGold then
		return false, string.format("跳过可得 %d 金币，但“跳过奖励金币”是关的", sk)
	end
	return true, sk > 0 and string.format("跳过可得 %d 金币", sk) or "跳过没有金币奖励"
end

function P.ClickButton(name)
	local b = _G[name]
	if not b then return false end
	local ok, off = pcall(function() return b.off end)
	if ok and off then return false end
	local fn
	local okS, sc = pcall(function() return b:GetScript("OnClick") end)
	if okS then fn = sc end
	if type(fn) == "function" then
		local okc = pcall(fn, b)
		if okc then return true end
	end
	if type(_G.Click) == "function" then
		local okc = pcall(_G.Click, b)
		if okc then return true end
	end
	return false
end

function P.Recent(text)
	if not text or text == "" then return end
	state.recent = state.recent or {}
	table.insert(state.recent, 1, text)
	while #state.recent > 6 do table.remove(state.recent) end
end

local function Queue(action, idx)
	local now = GetTime()
	local gap = tonumber(BDPickerDB.stepGap) or 1
	if gap < 1 then gap = 1 elseif gap > 60 then gap = 60 end
	local wait = math.max(gap, tonumber(BDPickerDB.delay) or 0.4)
	local hp = state.plan
	local isLast = (action == "pick" and hp and hp.lastRule and hp.hand == state.hand and hp.pickIdx == idx) and true or false
	local w = {
		action = action, hand = state.hand, kind = state.kind, idx = idx,
		name = idx and (state.cards[idx] or {})._name or nil,
		at = now + wait, untilT = now + wait + 8, tries = 0, lastAt = nil,
		lastRule = isLast,
	}
	state.waiting = w
	P.lastTryReason = string.format("已排队：%s", action == "pick" and ("选 #" .. idx) or action)
	P.Log("排队 %s @%.2f（hand=%d kind=%s）", action, w.at, state.hand, tostring(state.kind))
	if P.TakeOver then pcall(P.TakeOver) end
	return w
end

function P.NoteRunTick()
	local run = _G.AZS_RUN
	if type(run) ~= "table" then return end
	local ph = run.ph
	local t = tonumber(run.t)
	local lastT, lastPh = state.runT, state.runPh
	local newRun = false
	if lastT == nil and lastPh == nil then
		if (ph == nil) or (ph == "ready") or (t and t < 3) then newRun = true end
	end
	if t then
		if lastT and t < (lastT - 2) then newRun = true end
		if not lastT or not newRun then state.runT = t end
	end
	if ph then
		if ph == "playing" and lastPh == "ready" then newRun = true end
		if ph == "playing" and lastPh == nil and t and t < 10 then newRun = true end
		state.runPh = ph
	end
	if newRun then
		BDPickerDB.acc = {}
		BDPickerDB.bdWarned = nil
		BDPickerDB.bdWarnedItem = nil
		state.banished = {}
		state.lastRuleMarks = {}
		state.skipGoldKeep = true
		state.banishUsed = 0
		state.rrTotal = 0
		state.handRR = nil
		state.runRRBase = nil
		state.handChanged = nil
		state.rr = nil
		state.bn = nil
		state.goldRerolls = 0
		state.goldPaidPending = nil
		state.goldSeen = nil
		state.prevRR, state.prevBn, state.prevGold = nil, nil, nil
		state.skipRewardPrev = nil
		state.skipPending = nil
		state.skipCreditHand = nil
		state.skipAwaitGold = nil
		state.skipFireAt = nil
		state.rerollFireAt = nil
		P.ResetStatSnapshot()
		if P.ApplyRulesNow then pcall(P.ApplyRulesNow, true) end
		state.debugRunId = nil
		if P.DebugOn() and P.NewDebugRun then pcall(P.NewDebugRun) end
		state.learned = {}
		state.knownRank = {}
		state.itemPicks = {}
		state.itemCountedCard = nil
		state.runT = t or 0
		P.Log("新的一局：属性统计清零")
		if P.ResetPickCount then pcall(P.ResetPickCount) end
		if P.RefreshPanel then pcall(P.RefreshPanel) end
	end
end

function P.SetStepGap(v)
	local n = tonumber(v) or 1
	if n < 1 then n = 1 elseif n > 60 then n = 60 end
	BDPickerDB.stepGap = n
	return n
end

local bdWarnFrame

local function WarnButton(parent, w, label, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(w)
	b:SetHeight(22)
	b:SetFrameLevel(((parent and parent:GetFrameLevel()) or 0) + 30)
	if b.SetBackdrop then
		b:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 8,
			insets = { left = 2, right = 2, top = 2, bottom = 2 },
		})
		b:SetBackdropColor(0.12, 0.12, 0.12, 0.95)
		b:SetBackdropBorderColor(0.9, 0.75, 0.3, 1)
	end
	b.text = b:CreateFontString(nil, "OVERLAY")
	ApplyFont(b.text, 11)
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.text:SetText(label)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self)
		if self.SetBackdropBorderColor then self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1) end
	end)
	b:SetScript("OnLeave", function(self)
		if self.SetBackdropBorderColor then self:SetBackdropBorderColor(0.42, 0.42, 0.42, 1) end
	end)
	return b
end

function P.WarnFlag(kind)
	return (kind == "item" or kind == "jewel") and "bdWarnedItem" or "bdWarned"
end

function P.IsBDWarned(kind)
	return BDPickerDB and BDPickerDB[P.WarnFlag(kind)] and true or false
end

function P.ShowBDWarn(kind)
	kind = (kind == "item" or kind == "jewel") and "item" or "spell"
	if bdWarnFrame then
		bdWarnFrame._kind = kind
		if bdWarnFrame.body then
			bdWarnFrame.body:SetText(kind == "item"
				and ("现在还没有任何物品优先级规则，自动选装备只能按算法综合评分推荐，不一定是你要的那件。\n"
					.. "建议先 /bdp config 打开设置窗，在「构筑方案 · 物品」里排好装备的优先级。\n"
					.. "点下面的按钮后，这一手及之后的自动选装备会继续按算法进行。")
				or ("现在还没有任何技能优先级规则，自动选技能只能按算法综合评分推荐，不一定是你要的那张。\n"
					.. "建议先 /bdp config 打开设置窗，在「构筑方案 · 技能」里排好技能的优先级。\n"
					.. "点下面的按钮后，这一手及之后的自动选技能会继续按算法进行。"))
		end
		bdWarnFrame:Show()
		return bdWarnFrame
	end
	local f = CreateFrame("Frame", "BDPickerBDWarn", UIParent)
	bdWarnFrame = f
	f:SetWidth(440)
	f:SetHeight(176)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(950)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 10,
			insets = { left = 2, right = 2, top = 2, bottom = 2 },
		})
		f:SetBackdropColor(0.035, 0.035, 0.04, 0.97)
		f:SetBackdropBorderColor(0.9, 0.75, 0.3, 1)
	end
	f.title = f:CreateFontString(nil, "OVERLAY")
	ApplyFont(f.title, 13, "OUTLINE")
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
	f.title:SetText("|cffffcc00先设置自己的 BD|r")

	f.body = f:CreateFontString(nil, "OVERLAY")
	ApplyFont(f.body, 11)
	f.body:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -38)
	f.body:SetWidth(412)
	f.body:SetJustifyH("LEFT")
	f.body:SetJustifyV("TOP")
	f._kind = kind
	f.body:SetText("现在还没有任何优先级规则，自动选择只能按算法综合评分推荐。\n"
		.. "建议先 /bdp config 打开设置窗，在「构筑方案」里排好技能 / 装备的优先级。\n"
		.. "点下面的按钮后，这一手及之后的自动选择会继续按算法进行。")

	f.ok = WarnButton(f, 170, "知道了，继续按算法选", function()
		f:Hide()
		BDPickerDB[P.WarnFlag(f._kind)] = true
		P.Plan()
		P.RefreshPanel()
	end)
	f.ok:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
	f:Show()
	return f
end

function P.Show(dry)
	BDPickerDB.show = true
	BDPickerDB.collapsed = nil
	if panel then panel._collapsed = nil end
	if not dry then P.RefreshPanel() end
	return true
end

P.SCORE_NEED = { spell = 6, ring = 2, trinket = 2, amulet = 1 }

function P.RuleCats()
	local seen, cnt = {}, { spell = 0, ring = 0, trinket = 0, amulet = 0 }
	for _, r in ipairs(P.ActiveRules()) do
		local nm = tostring(r.name or "")
		if nm ~= "" then
			local cat = "spell"
			if (r.kind or "spell") ~= "spell" then
				local okE, e = pcall(P.ItemEntry, nm)
				cat = (okE and e and e.slot) or nil
				if not cat and okE and e and e.spell then cat = "amulet" end
			end
			if cat and cnt[cat] ~= nil then
				local k = cat .. "\1" .. nm
				if not seen[k] then
					seen[k] = true
					cnt[cat] = cnt[cat] + 1
				end
			end
		end
	end
	return cnt
end

function P.ScoreNeed(cat)
	local need = P.SCORE_NEED[cat or "spell"] or 0
	return need
end

function P.CardCat(card)
	local nm = type(card) == "table" and card._name or card
	local okE, e = pcall(P.ItemEntry, nm or "")
	if okE and e and e.slot then return e.slot end
	return "trinket"
end

function P.Plan(dry)
	state.plan = nil
	if #state.cards == 0 or not state.kind then return nil end
	local db = BDPickerDB
	local isItem = state.kind == "jewel"
	local best, bestScore = BestIndex()

	local blockedIdx, blockedWorn = nil, nil
	for i, card in ipairs(state.cards) do
		if card._noReplace and not blockedIdx then blockedIdx, blockedWorn = i, card._blockWorn end
	end

	local cats = P.RuleCats()
	local scoreOpen = {}
	for cat, need in pairs(P.SCORE_NEED) do
		scoreOpen[cat] = ((cats[cat] or 0) < need)
	end

	-- 规则优先级是硬约束：先比规则顺序（_rule 越小越高），同优先级再比分数。
	-- 旧版只比 _score，基础分过高时低优先级规则会反超高优先级规则。
	local ruleIdx, ruleScore, rulePrio = nil, nil, nil
	local rawIdx, rawScore = nil, nil
	for i, card in ipairs(state.cards) do
		if not card._capped and not card._noReplace and (card._score or 0) >= (db.minScore or 0) then
			if card._rule ~= nil then
				local prio = tonumber(card._rule) or 1e9
				if not ruleIdx or prio < rulePrio
					or (prio == rulePrio and (card._score or 0) > ruleScore) then
					ruleIdx, ruleScore, rulePrio = i, card._score, prio
				end
			end
			local open
			if isItem then open = scoreOpen[P.CardCat(card)] and true or false
			else open = scoreOpen.spell and true or false end
			if open and (not rawIdx or (card._base or card._score or 0) > rawScore) then
				rawIdx, rawScore = i, (card._base or card._score or 0)
			end
		end
	end

	local pickIdx, pickScore = ruleIdx, ruleScore
	local fallback = false
	if not pickIdx then pickIdx, pickScore, fallback = rawIdx, rawScore, (rawIdx ~= nil) end

	local wantKind = isItem and "item" or "spell"
	local kindRules = 0
	for _, r in ipairs(P.ActiveRules()) do
		if (r.kind or "spell") == wantKind then kindRules = kindRules + 1 end
	end
	local hasRules = kindRules > 0

	local okReroll, whyReroll = P.CanReroll()
	local okSkip, whySkip = P.CanSkip()

	local lastPick, lastScore, lastPrio, lastHit = nil, nil, nil, false
	if ruleIdx == nil and okReroll == false and okSkip then
		for i, card in ipairs(state.cards) do
			if not card._capped and not card._noReplace and card._lastRule ~= nil
				and (card._lastScore or 0) >= (db.minScore or 0) then
				local prio = tonumber(card._lastRule) or 1e9
				if not lastPick or prio < lastPrio
					or (prio == lastPrio and (card._lastScore or 0) > (lastScore or -1e9)) then
					lastPick, lastScore, lastPrio = i, card._lastScore, prio
				end
			end
		end
	end
	if lastPick then
		pickIdx, pickScore, fallback, lastHit = lastPick, lastScore, false, true
	end

	local ruleHit = lastHit or ((not fallback) and pickIdx ~= nil and state.cards[pickIdx]._rule ~= nil)
	local good = hasRules and pickIdx ~= nil and ruleHit
	local plan = {
		kind = state.kind, isItem = isItem, best = best, bestScore = bestScore,
		pickIdx = pickIdx, good = good, hasRules = hasRules, ruleHit = ruleHit,
		kindRules = kindRules,
		canReroll = okReroll, canSkip = okSkip,
		rerollWhy = whyReroll, skipWhy = whySkip,
		rerolls = state.rerollChain or 0,
		blockedIdx = blockedIdx, blockedWorn = blockedWorn,
		ruleIdx = ruleIdx, ruleScore = ruleScore, rulePrio = rulePrio, rawIdx = rawIdx,
		lastPrio = lastPrio, fallback = fallback, lastRule = lastHit,
		scoreOpen = scoreOpen, ruleCats = cats,
	}
	if plan.canReroll == false then plan.canReroll = false end
	plan.hand = state.hand
	if not hasRules then

		plan.canReroll, plan.canSkip, plan.good = false, false, false
		plan.noRules = true
		plan.why = string.format("这一手（%s）还没有对应的优先级规则", isItem and "装备" or "技能")
	end

	local banishIdx = nil
	plan.banishHint = nil
	if not plan.good and hasRules then
		local bn = tonumber(state.bn) or tonumber((AZS_CARDS or {}).bn) or 0
		for i, card in ipairs(state.cards) do
			local nm = card._name
			if card._capped and nm and P.CapBanish(nm) then
				plan.banishHint = i
				if db.autoBanish and bn > 0 then
					banishIdx = i
				end
				break
			end
		end
	end
	plan.banishIdx = banishIdx
	plan.canBanish = banishIdx ~= nil
	state.plan = plan

	if pickIdx == nil and ruleIdx == nil and state.scoreMuteHand ~= state.hand then
		local closed = {}
		for _, cat in ipairs({ "spell", "ring", "trinket", "amulet" }) do
			local need = P.SCORE_NEED[cat] or 0
			if not scoreOpen[cat] then
				closed[#closed + 1] = string.format("%s %d/%d", P.CatLabel(cat) or cat, cats[cat] or 0, need)
			end
		end
		if #closed > 0 then
			state.scoreMuteHand = state.hand
			P.Log("规则已铺满（%s），综合评分不参与推荐", table.concat(closed, "、"))
		end
	end
	if fallback and pickIdx and state.fallbackHand ~= state.hand then
		state.fallbackHand = state.hand
		local autoNow = (isItem and db.autoItem or db.autoSpell) and not hasRules
		P.Print(string.format("综合评分推荐：%s%s（%s）",
			tostring(state.cards[pickIdx] and state.cards[pickIdx]._name or "?"),
			hasRules and "" or "，本类暂无规则",
			autoNow and (P.IsBDWarned(plan.kind == "jewel" and "item" or "spell") and "没有规则，按算法自动选" or "没有规则，确认提示后才会自动选")
				or "没有规则命中的卡，不会自动选"))
	end

	if blockedIdx and blockedIdx == best and not plan.good and hasRules then
		if state.blockNoticeHand ~= state.hand then
			state.blockNoticeHand = state.hand
			P.Print(string.format("护符不换：%s 在构筑里排在「%s」之后，已佩戴的那件优先级更高",
				tostring(state.cards[blockedIdx] and state.cards[blockedIdx]._name or "?"),
				tostring(blockedWorn)))
		end
	end

	local autoPick = db.autoSpell
	if isItem then autoPick = db.autoItem end
	if autoPick and not hasRules and pickIdx and not dry then
		plan.fallbackAuto = true
		local warnKind = isItem and "item" or "spell"
		if not P.IsBDWarned(warnKind) then
			P.ShowBDWarn(warnKind)
			P.Log("没有%s规则，先弹 BD 提示（hand=%d）", isItem and "物品" or "技能", state.hand)
			return plan
		end
		state.lastAction = "pick"
		state.handChanged = true
		return Queue("pick", pickIdx)
	end
	P.Log("PLAN kind=%s(pick=%s) good=%s best=%s/%d pick=%s 该类规则=%d autoPick=%s banish=%s", tostring(state.kind),
		tostring(isItem), tostring(good), tostring(best), math.floor((bestScore or 0) + 0.5),
		tostring(pickIdx), kindRules, tostring(autoPick), tostring(banishIdx))

	if autoPick and good and not dry then
		state.lastAction = "pick"
		state.handChanged = true
		return Queue("pick", pickIdx)
	end
	if good then return plan end

	if banishIdx and not dry then
		state.lastAction = "banish"
		return Queue("banish", banishIdx)
	end
	if plan.noRules then return plan end

	if db.autoReroll and not dry then
		local okR = P.CanReroll()
		if okR and (state.rerollChain or 0) < (tonumber(db.rerollMax) or 2) then
			state.lastAction = "reroll"
			return Queue("reroll")
		end
	end
	if db.autoSkip and not dry and okSkip then
		state.lastAction = "skip"
		state.handChanged = true
		return Queue("skip")
	end

	if db.autoSkip and not okSkip then
		P.Log("自动跳过没生效：%s", tostring(whySkip))
	end
	if db.autoReroll and not okReroll then
		P.Log("自动刷新没生效：%s", tostring(whyReroll))
	end
	return plan
end

local DEBUG_KEEP_RUNS = 3 -- 只保留最近 3 局，新建一局时循环覆盖最旧的（SavedVariables 无法真正切文件）

local function PlainText(s)
	s = tostring(s or "")
	s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
	s = string.gsub(s, "|r", "")
	return s
end

local function CardAffixes(card)
	if state.kind == "spell" or card._lines then
		local out = {}
		for _, l in ipairs(card._lines or {}) do
			local label = P.LINE_CN[l.code] or tostring(l.code)
			local n = tonumber(l.n) or 0
			if l.code == "c" then out[#out + 1] = label .. "-" .. n .. "%"
			elseif l.code == "t" then out[#out + 1] = label .. "+" .. n
			else out[#out + 1] = label .. "+" .. n .. "%" end
		end
		return table.concat(out, "、")
	end
	local out = {}
	for part in string.gmatch((card.effect or "") .. ",", "([^,]+)") do
		local v = string.gsub(part, "^%s+", "")
		v = string.gsub(v, "%s+$", "")
		if v ~= "" then out[#out + 1] = v end
	end
	local hits = {}
	for _, aff in ipairs(P.ITEM_AFFIX_ORDER) do
		if P.AffixHit("item", card, aff) then hits[#hits + 1] = aff end
	end
	if #hits > 0 then
		return table.concat(hits, "、") .. "｜原文：" .. table.concat(out, " · ")
	end
	return table.concat(out, " · ")
end

local function RuleDesc(r, idx)
	if type(r) ~= "table" then return "" end
	local rr = tonumber(r.rarity)
	local rar = (rr and rr >= 0) and (P.RARITY_CN[rr] or tostring(rr)) or "不限"
	local aff = r.affix or "不限"
	if P.LINE_CN[aff] then aff = P.LINE_CN[aff] end
	local picks = tonumber(r.picks) or 0
	return string.format("规则#%d %s｜%s｜%s｜上限%s", tonumber(idx) or 0,
		P.RuleDisplayName(r), rar, aff, picks > 0 and tostring(picks) or "不限")
end

local function DecisionText(plan)
	if not plan then return "无决策记录" end
	if plan.lastRule then return "兜底升级命中规则" end
	if plan.ruleHit then return "命中优先级规则" end
	if plan.fallback then return "综合评分兜底（未命中优先级规则）" end
	if plan.noRules then return "本类无规则，按算法自动选" end
	return "未命中规则"
end

local function CopySimple(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = CopySimple(x) end
	return out
end

local function EstimateBytes(v, depth)
	if depth > 10 then return 0 end
	local t = type(v)
	if t == "string" then return #v + 2 end
	if t == "number" then return 14 end
	if t == "boolean" then return 6 end
	if t ~= "table" then return 4 end
	local n = 16
	for k, x in pairs(v) do
		n = n + EstimateBytes(k, depth + 1) + EstimateBytes(x, depth + 1) + 4
	end
	return n
end

-- 跳过奖励的兜底来源：直接读游戏界面上的「跳过 +10金币 / Skip +10 gold」。
-- 报文里的 sk 偶尔取不到（不同手牌、不同客户端语言），界面文案一直在。
function P.SkipGoldFromUI()
	local function fromText(t)
		if type(t) ~= "string" then return 0 end
		if not (string.find(t, "跳过", 1, true) or string.find(t, "跳過", 1, true)
			or string.find(t, "Skip", 1, true)) then
			return 0
		end
		return tonumber(string.match(t, "%+(%d+)")) or 0
	end
	local function scan(frame)
		if not frame then return 0 end
		local ok, v = pcall(function()
			if frame.GetText then
				local n = fromText(frame:GetText())
				if n > 0 then return n end
			end
			if frame.GetRegions then
				for _, r in ipairs({ frame:GetRegions() }) do
					if r and r.GetText then
						local n = fromText(r:GetText())
						if n > 0 then return n end
					end
				end
			end
			return 0
		end)
		if ok and tonumber(v) and tonumber(v) > 0 then return tonumber(v) end
		return 0
	end
	local b = _G["AZSCardsSkip"]
	local n = scan(b)
	if n > 0 then return n end
	if b and b.GetParent then
		local okP, p = pcall(function() return b:GetParent() end)
		if okP then
			n = scan(p)
			if n > 0 then return n end
		end
	end
	return 0
end

-- 手牌记录默认关闭：只有 /bdp debug on 打开后才写，避免存档无限膨胀。
function P.DebugOn()
	return (type(BDPickerDebugDB) == "table") and (BDPickerDebugDB.debug == true)
end

function P.DebugCount()
	local db = BDPickerDebugDB
	local runs = (type(db) == "table" and type(db.debugRuns) == "table") and db.debugRuns or {}
	local n, bytes = 0, 0
	for _, r in pairs(runs) do
		n = n + 1
		if type(r) == "table" then bytes = bytes + (tonumber(r.bytes) or 0) end
	end
	return n, bytes
end

function P.DebugClear()
	local n = P.DebugCount()
	local db = BDPickerDebugDB
	if type(db) == "table" then
		db.debugRuns = {}
		db.debugSeq = 0
		db.dbgLog = {}
	end
	state.debugRunId = nil
	state.recordedHand = nil
	state.dealRecordedHand = nil
	state.handActions = nil
	return n
end

-- 只保留最近 DEBUG_KEEP_RUNS 局：按局号排序删掉最旧的，避免存档无限膨胀。
-- 局号存在 run.seq（debugSeq 递增）里；老记录没有 seq 时退回按 id 中的编号排。
local function PruneDebugRuns(db)
	if type(db) ~= "table" or type(db.debugRuns) ~= "table" then return end
	local runs, ids = db.debugRuns, {}
	for id in pairs(runs) do ids[#ids + 1] = id end
	local function seqOf(id)
		local r = runs[id]
		if type(r) == "table" and tonumber(r.seq) then return tonumber(r.seq) end
		return tonumber(string.match(id, "run(%d+)")) or 0
	end
	table.sort(ids, function(a, b) return seqOf(a) < seqOf(b) end)
	local keep = DEBUG_KEEP_RUNS
	while #ids > keep do
		local id = table.remove(ids, 1)
		runs[id] = nil
	end
end

-- WoW 插件不能写本地文件：每局一个独立记录表，等效于「一个调试文件」。
-- 开头写职业、角色/服务器和本局使用的构筑（含全部规则）。
function P.NewDebugRun()
	local db = BDPickerDebugDB
	if type(db) ~= "table" then return nil end
	if type(db.debugRuns) ~= "table" then db.debugRuns = {} end
	db.debugSeq = (tonumber(db.debugSeq) or 0) + 1
	local stamp = (type(time) == "function") and time() or 0
	local id = string.format("run%04d-%s", db.debugSeq, tostring(stamp))
	local className, classToken = UnitClass("player")
	local cfg = BDPickerDB
	local build = (type(cfg) == "table" and cfg.builds and cfg.builds[cfg.buildIdx or 1]) or {}
	local run = {
		id = id,
		seq = db.debugSeq,
		at = stamp ~= 0 and stamp or nil,
		player = UnitName("player"),
		realm = GetRealmName and GetRealmName() or nil,
		class = { name = className, token = classToken },
		version = P.VERSION,
		bd = {
			name = build.name or "",
			index = tonumber(cfg and cfg.buildIdx) or 1,
			rules = CopyRules((cfg and cfg.rules) or {}),
			rulesSig = P.RulesSignature((cfg and cfg.rules) or {}),
			focus = CopySimple((cfg and cfg.focus) or {}),
		},
		bytes = 0,
		hands = {},
		deals = {},
		events = {},
		actions = {},
	}
	db.debugRuns[id] = run
	PruneDebugRuns(db) -- 新建一局就把超出 3 局的最旧记录淘汰掉
	state.debugRunId = id
	-- 手号每局从 1 重新开始，必须一起重置，否则会出现整局 hands 为空。
	state.recordedHand = nil
	state.dealRecordedHand = nil
	state.handActions = nil
	-- 首条事件写清本局开始时间与完整规则快照，作为整局时间线的锚点。
	run.events[#run.events + 1] = {
		at = stamp ~= 0 and stamp or nil,
		hand = 0,
		kind = "run_start",
		detail = string.format("版本 %s · 职业 %s · 方案 %s · 规则 %d 条",
			P.VERSION, tostring(classToken), tostring(build.name), #((cfg and cfg.rules) or {})),
		version = P.VERSION,
		rulesSig = run.bd.rulesSig,
		activeSig = tostring(RSN.sig or ""),
		rules = (function()
			local out = {}
			for j, r in ipairs(P.ActiveRules() or {}) do
				local line = RuleDesc(r, j)
				if line ~= "" then out[#out + 1] = line end
			end
			return out
		end)(),
		ruleSnap = CopyRules(P.ActiveRules() or {}),
	}
	P.Log("调试记录新建一局：%s（职业 %s / 方案 %s / 规则 %d 条）", id,
		tostring(classToken), tostring(build.name), #((cfg and cfg.rules) or {}))
	return run
end

-- 记录一手牌里发生的动作（刷新/跳过/放逐/选卡），保证「每手选择」可完整复现。
-- 动作先缓存在 state.handActions，写手牌记录时一并落盘；跳过的手没有选卡也会补记。
function P.NoteDebugAction(kind, detail)
	if not P.DebugOn() then return end
	state.handActions = state.handActions or {}
	state.handActions[#state.handActions + 1] = {
		at = (type(time) == "function") and time() or nil,
		kind = tostring(kind or "?"),
		hand = tonumber(state.hand) or 0,
		cardKind = state.kind or nil,
		detail = tostring(detail or ""),
		rr = tonumber(state.rr), bn = tonumber(state.bn),
		runRRBase = tonumber(state.runRRBase), handRR = tonumber(state.handRR),
		gold = tonumber(AZS_RUN and AZS_RUN.gold) or tonumber(state.gold),
		rc = tonumber(AZS_CARDS and AZS_CARDS.rc),
		sk = tonumber(state.skipReward),
		skipGold = tonumber(state.skipGold),
		goldRerolls = tonumber(state.goldRerolls),
		rerollChain = tonumber(state.rerollChain),
		level = (type(AZS_RUN) == "table" and tonumber(AZS_RUN.level)) or nil,
		timeInRun = (type(AZS_RUN) == "table" and (tonumber(AZS_RUN.time) or tonumber(AZS_RUN.t))) or nil,
	}
end
P.NoteDebugAction = P.NoteDebugAction

-- 把一手牌里发生的动作补记到当前局的 actions 时间线（不受手牌去重影响）。
local function FlushDebugActions(run)
	if not run or type(state.handActions) ~= "table" or #state.handActions == 0 then return end
	if type(run.actions) ~= "table" then run.actions = {} end
	for _, a in ipairs(state.handActions) do
		run.bytes = (tonumber(run.bytes) or 0) + EstimateBytes(a, 0)
		run.actions[#run.actions + 1] = a
	end
	state.handActions = {}
end

function P.FlushPendingDebugActions()
	local db = BDPickerDebugDB
	if type(db) ~= "table" or not state.debugRunId then return end
	local run = (type(db.debugRuns) == "table") and db.debugRuns[state.debugRunId] or nil
	FlushDebugActions(run)
end

-- 采集当前手牌的完整快照（牌面/规则/资源/决策），选卡记录与发牌快照共用，
-- 保证两处字段口径完全一致，排查时不会因快照不同而误判。
local function CollectDebugHand()
	local active = P.ActiveRules() or {}
	local ruleList = {}
	for j, r in ipairs(active) do
		local line = RuleDesc(r, j)
		if line ~= "" then ruleList[#ruleList + 1] = line end
	end
	local cards = {}
	for j, c in ipairs(state.cards or {}) do
		local okP, prio = pcall(P.AmuletPriority, c._cname or c._name)
		cards[j] = {
			idx = j,
			name = PlainText(c._name or c.name or "?"),
			canonical = PlainText(c._cname or c._name or ""),
			rarity = tonumber(c.rarity) or 0,
			rarityName = P.RARITY_CN[tonumber(c.rarity) or 0] or "?",
			affixes = PlainText(CardAffixes(c)),
			effect = PlainText(c.effect or ""),
			detail = PlainText(c.detail or ""),
			base = math.floor((tonumber(c._base) or 0) * 100 + 0.5) / 100,
			score = math.floor((tonumber(c._score) or 0) * 100 + 0.5) / 100,
			ruleIdx = c._rule,
			rule = PlainText(RuleDesc(c._ruleObj, c._rule)),
			ruleWhy = PlainText(c._ruleWhy or ""),
			capped = c._capped and true or nil,
			noReplace = c._noReplace and true or nil,
			amuletPriority = (okP and prio) or nil,
			lastRule = c._lastRule,
			lastRuleDesc = PlainText(RuleDesc(c._lastRuleObj, c._lastRule)),
		}
	end
	local okW, wornName = false, nil
	if state.kind == "jewel" and P.WornAmulet then okW, wornName = pcall(P.WornAmulet) end
	local cfg = BDPickerDB
	local plan = state.plan
	return {
		hand = state.hand,
		kind = state.kind,
		reason = DecisionText(plan),
		good = plan and plan.good and true or false,
		ruleHit = plan and plan.ruleHit and true or false,
		fallback = plan and plan.fallback and true or false,
		lastRule = plan and plan.lastRule and true or false,
		rulePrio = plan and plan.rulePrio or nil,
		lastPrio = plan and plan.lastPrio or nil,
		wornAmulet = (okW and wornName ~= "" and wornName) or nil,
		blockedIdx = plan and plan.blockedIdx or nil,
		blockedWorn = plan and plan.blockedWorn or nil,
		banishIdx = plan and plan.banishIdx or nil,
		ctx = {
			rr = tonumber(state.rr),
			bn = tonumber(state.bn),
			runRRBase = tonumber(state.runRRBase),
			handRR = tonumber(state.handRR),
			gold = tonumber(AZS_RUN and AZS_RUN.gold) or tonumber(state.gold),
			rerollCost = tonumber(AZS_CARDS and AZS_CARDS.rc),
			skipReward = tonumber(state.skipReward),
			skipGold = tonumber(state.skipGold),
			goldRerolls = tonumber(state.goldRerolls),
			rerollChain = tonumber(state.rerollChain),
			lastAction = state.lastAction or nil,
		},
		level = (type(AZS_RUN) == "table" and tonumber(AZS_RUN.level)) or nil,
		timeInRun = (type(AZS_RUN) == "table" and (tonumber(AZS_RUN.time) or tonumber(AZS_RUN.t))) or nil,
		rulesSig = P.RulesSignature(active),
		activeSig = tostring(RSN.sig or ""),
		dbSig = P.RulesSignature((cfg and cfg.rules) or {}),
		rules = ruleList,
		ruleSnap = CopyRules(active),
		cards = cards,
	}
end

-- 写入当前局的一类记录（hands/deals/events）。局数由 PruneDebugRuns 控制在最近 3 局。
local function AppendDebugRecord(run, rec, key)
	local list = (type(run) == "table" and type(run[key]) == "table") and run[key] or nil
	if not list then return false end
	run.bytes = (tonumber(run.bytes) or 0) + EstimateBytes(rec, 0)
	list[#list + 1] = rec
	return true
end

-- 记录一局中的关键事件（规则生效/调试开启等），带完整规则快照，便于按时间线还原。
function P.NoteDebugEvent(kind, detail)
	if not P.DebugOn() then return end
	local db = BDPickerDebugDB
	if type(db) ~= "table" or type(db.debugRuns) ~= "table" or not state.debugRunId then return end
	local run = db.debugRuns[state.debugRunId]
	if not run then return end
	local cfg = BDPickerDB
	local active = P.ActiveRules() or {}
	local ruleList = {}
	for j, r in ipairs(active) do
		local line = RuleDesc(r, j)
		if line ~= "" then ruleList[#ruleList + 1] = line end
	end
	local rec = {
		at = (type(time) == "function") and time() or nil,
		hand = tonumber(state.hand) or 0,
		kind = tostring(kind or "event"),
		detail = tostring(detail or ""),
		level = (type(AZS_RUN) == "table" and tonumber(AZS_RUN.level)) or nil,
		rulesSig = P.RulesSignature((cfg and cfg.rules) or {}),
		activeSig = tostring(RSN.sig or ""),
		rules = ruleList,
		ruleSnap = CopyRules(active),
	}
	AppendDebugRecord(run, rec, "events")
end

-- 每手牌真正被选中时写一条记录到当前局；不限手数，局数由 PruneDebugRuns 控制在最近 3 局。
function P.RecordDebugHand(i, source)
	if not P.DebugOn() then return end
	local db = BDPickerDebugDB
	if type(db) ~= "table" then return end
	if state.recordedHand == state.hand then
		P.Dbg("调试记录跳过：本手已记过（hand=%s）", tostring(state.hand))
		return
	end
	local idx = tonumber(i) or 0
	local card = state.cards and state.cards[idx]
	if not card then
		P.Dbg("调试记录跳过：手牌快照里没有 #%d（共 %d 张）", idx, #(state.cards or {}))
		return
	end
	local run = (type(db.debugRuns) == "table" and state.debugRunId)
		and db.debugRuns[state.debugRunId] or nil
	if not run then run = P.NewDebugRun() end
	if not run then return end

	-- 选卡也进动作时间线，保证 actions 能完整串起「刷新→跳过→选卡」的顺序。
	P.NoteDebugAction("pick", string.format("选卡 #%d %s（%s）", idx,
		tostring(card._name or card.name or "?"), tostring(source or "auto")))
	local base = CollectDebugHand()
	local rec = {
		at = (type(time) == "function") and time() or nil,
		hand = base.hand,
		kind = base.kind,
		source = source or "auto",
		pickIdx = idx,
		pickName = PlainText(card._name or card.name or "?"),
		reason = base.reason,
		good = base.good,
		ruleHit = base.ruleHit,
		fallback = base.fallback,
		lastRule = base.lastRule,
		rulePrio = base.rulePrio,
		lastPrio = base.lastPrio,
		wornAmulet = base.wornAmulet,
		blockedIdx = base.blockedIdx,
		blockedWorn = base.blockedWorn,
		banishIdx = base.banishIdx,
		ctx = base.ctx,
		actions = state.handActions or {},
		level = base.level,
		timeInRun = base.timeInRun,
		rulesSig = base.rulesSig,
		activeSig = base.activeSig,
		dbSig = base.dbSig,
		rules = base.rules,
		ruleSnap = base.ruleSnap,
		cards = base.cards,
	}
	if not AppendDebugRecord(run, rec, "hands") then return end
	FlushDebugActions(run) -- 动作单独落一份时间线，跳过的手也能核对
	state.recordedHand = state.hand
	state.handActions = nil
	P.Log("调试记录：%s 第%d手 选#%d %s", tostring(run.id), state.hand, idx, rec.pickName)
end

-- 每手牌到达时立刻写一份完整快照，不限是否选卡。
-- 这样被跳过/放逐/连续刷新的手也能完整还原当时的牌面、规则、资源与决策。
function P.RecordDebugDeal(source)
	if not P.DebugOn() then return end
	local db = BDPickerDebugDB
	if type(db) ~= "table" then return end
	if not state.cards or #state.cards == 0 then return end
	if state.dealRecordedHand == state.hand then return end
	local run = (type(db.debugRuns) == "table" and state.debugRunId)
		and db.debugRuns[state.debugRunId] or nil
	if not run then run = P.NewDebugRun() end
	if not run then return end

	local base = CollectDebugHand()
	local rec = {
		at = (type(time) == "function") and time() or nil,
		hand = base.hand,
		kind = base.kind,
		source = source or "deal",
		reason = base.reason,
		good = base.good,
		ruleHit = base.ruleHit,
		fallback = base.fallback,
		lastRule = base.lastRule,
		rulePrio = base.rulePrio,
		lastPrio = base.lastPrio,
		wornAmulet = base.wornAmulet,
		blockedIdx = base.blockedIdx,
		blockedWorn = base.blockedWorn,
		banishIdx = base.banishIdx,
		ctx = base.ctx,
		level = base.level,
		timeInRun = base.timeInRun,
		rulesSig = base.rulesSig,
		activeSig = base.activeSig,
		dbSig = base.dbSig,
		rules = base.rules,
		ruleSnap = base.ruleSnap,
		cards = base.cards,
	}
	if AppendDebugRecord(run, rec, "deals") then
		state.dealRecordedHand = state.hand
	end
end

local function DoPick(i, source)
	local gamePick = _G.AZS_PickCard
	local ok = false
	if type(gamePick) == "function" then
		-- 标记「由插件发起」，避免下面的选卡钩子把同一次选卡重复记成手动。
		state.pluginPicking = true
		ok = pcall(gamePick, i)
		state.pluginPicking = nil
	end
	if not ok and AZS and type(AZS.SendCommand) == "function" then
		pcall(AZS.SendCommand, "pick " .. i)
		ok = true
	end
	if ok then pcall(P.RecordDebugHand, i, source) end
	return ok
end

local function RawPick(i)
	if AZS and type(AZS.SendCommand) == "function" then
		pcall(AZS.SendCommand, "pick " .. i)
		return true
	end
	return false
end

local function SendCmd(cmd)
	if AZS and type(AZS.SendCommand) == "function" then
		pcall(AZS.SendCommand, cmd)
		return true
	end
	return false
end

function P.TryAutoPick(driver)
	local w = state.waiting
	if not w then return end

	if w.hand ~= state.hand or (w.kind and w.kind ~= state.kind) then
		P.Log("放弃排队：手牌/界面变了（%s→%s kind %s→%s）", tostring(w.hand), tostring(state.hand),
			tostring(w.kind), tostring(state.kind))
		state.waiting = nil
		return
	end
	local now = GetTime()
	P.diagTicks = (P.diagTicks or 0) + 1
	P.diagLastTick = now
	if not w.firstTick then
		w.firstTick = true
		P.Log("首次 tick（driver=%s）", tostring(driver))
	end
	if now < w.at then return end
	if now > (w.untilT or (w.at + 8)) then
		state.waiting = nil
		P.lastTryReason = "超时放弃"
		P.Log("超时放弃")
		P.Print("|cffff8800自动选卡超时，已放弃（/bdp diag 看日志）|r")
		return
	end
	if w.lastAt and now - w.lastAt < 1.1 then return end

	if w.action == "reroll" then
		state.waiting = nil
		state.rerollChain = (state.rerollChain or 0) + 1
		local ok = false
		if type(_G.Reroll) == "function" then ok = pcall(_G.Reroll) end
		if not ok then ok = SendCmd("reroll") end
		if not ok then ok = P.ClickButton("AZSCardsReroll") end
		if ok and (tonumber(AZS_CARDS and AZS_CARDS.rr) or 0) <= 0 then
			state.goldRerolls = (tonumber(state.goldRerolls) or 0) + 1
			state.goldPaidPending = true
			P.Log("金币刷新 +1（花 %s 金币，本手累计金币刷新 %d）",
				tostring((AZS_CARDS and AZS_CARDS.rc) or "?"), state.goldRerolls)
			P.Dbg("金币刷新（点按钮记账）+1 累计=%d", state.goldRerolls)
		end
		if P.NoteDebugAction then
			pcall(P.NoteDebugAction, "reroll",
				string.format("自动刷新第%d次（%s，rr=%s rc=%s）", state.rerollChain or 0,
					ok and "已发出" or "失败", tostring(AZS_CARDS and AZS_CARDS.rr), tostring(AZS_CARDS and AZS_CARDS.rc)))
		end
		P.Log("自动刷新（第 %d 次，%s）", state.rerollChain, ok and "已发出" or "失败")
		if P.UpdateStatSnapshot then pcall(P.UpdateStatSnapshot) end
		if P.UpdateStats then pcall(P.UpdateStats) end
		local hand = P.HandNamesColored()
		P.Print(string.format("|cffffcc00自动刷新|r 第 %d 次（%s）", state.rerollChain,
			hand or "这手牌没有优先项"))
		P.Recent(string.format("自动刷新（第 %d 次）", state.rerollChain))
		return
	end

	if w.action == "skip" then
		state.waiting = nil
		state.rerollChain = 0
		local ok = false
		if type(_G.Skip) == "function" then ok = pcall(_G.Skip) end
		if not ok then ok = SendCmd("skip") end
		if not ok then ok = P.ClickButton("AZSCardsSkip") end
		if ok then
			local sk = tonumber(state.skipReward)
			if not sk or sk <= 0 then sk = tonumber(state.skipRewardLast) end
			local credited = P.CreditSkip(sk, "自动跳过")
			if not credited then
				state.skipPending = true
				state.skipAwaitGold = (AZS_RUN and tonumber(AZS_RUN.gold)) or true
			end
		end
		if P.NoteDebugAction then
			pcall(P.NoteDebugAction, "skip",
				string.format("自动跳过（%s，sk=%s 累计金币=%s）", ok and "已发出" or "失败",
					tostring(state.skipReward), tostring(state.skipGold)))
		end
		P.Recent(string.format("自动跳过%s", ok and "" or "（没能点动按钮）"))
		if P.UpdateStats then pcall(P.UpdateStats) end
		P.Log("自动跳过（%s）sk=%s 累计=%s", ok and "已发出" or "失败",
			tostring(state.skipReward), tostring(state.skipGold))
		local hand = P.HandNamesColored()
		P.Print(string.format("|cffff5555自动跳过|r（%s）", hand or "这手牌没有优先项"))
		return
	end

	if w.action == "banish" then

		local card = w.idx and state.cards[w.idx]
		if not card or (card._name or "") ~= (w.name or "") then
			P.Log("放弃排队：卡片已变（放逐 #%s %s）", tostring(w.idx), tostring(w.name))
			state.waiting = nil
			return
		end
		state.waiting = nil
		state.rerollChain = 0
		local ok = false
		if type(_G.Banish) == "function" then ok = pcall(_G.Banish, w.idx) end
		if not ok then ok = SendCmd("banish " .. tostring(w.idx)) end
		P.Log("自动放逐 #%d %s（%s）", w.idx, tostring(w.name), ok and "已发出" or "失败")
		if P.NoteDebugAction then
			pcall(P.NoteDebugAction, "banish",
				string.format("自动放逐 #%d %s（%s）", w.idx, tostring(w.name), ok and "已发出" or "失败"))
		end
		local ruleLine = P.RuleLine(card) or "|cff888888规则·无（已达上限放逐）|r"
		P.Print(string.format("|cffff6666自动放逐|r #%d %s（已到目标上限）\n%s",
			w.idx, P.RarityTxt(w.name, card.rarity), ruleLine))
		state.lastPick = string.format("放逐 %d. %s", w.idx, tostring(w.name))
		P.Recent(state.lastPick)
		if ok then state.banishUsed = (tonumber(state.banishUsed) or 0) + 1 end
		if ok and w.name then P.MarkBanished(w.name) end
		if P.RefreshStrip then pcall(P.RefreshStrip) end
		P.RefreshPanel()
		return
	end

	local card = w.idx and state.cards[w.idx]
	if not card or (card._name or "") ~= (w.name or "") then
		P.Log("放弃排队：卡片已变（#%s %s）", tostring(w.idx), tostring(w.name))
		state.waiting = nil
		return
	end
	local maxTries = tonumber(BDPickerDB.autoPickRetry) or 2
	if maxTries < 1 then maxTries = 1 end
	if w.tries >= maxTries then
		state.waiting = nil
		P.Log("已达到本次最多 %d 次，停止重试", maxTries)
		return
	end
	w.lastAt = now
	w.tries = (w.tries or 0) + 1

	if w.tries == 1 and P.RecordDebugHand then
		local okR, errR = pcall(P.RecordDebugHand, w.idx, "auto")
		if not okR then
			P.Log("调试记录写入失败：%s", tostring(errR))
			P.Dbg("调试记录写入失败：%s", tostring(errR))
		elseif not (state.cards and state.cards[w.idx]) then
			P.Dbg("调试记录跳过：选卡前手牌快照里没有 #%s", tostring(w.idx))
		end
	end
	local ok
	if w.tries == 1 then ok = DoPick(w.idx, "auto") else ok = RawPick(w.idx) end
	P.Log("第%d次尝试 pick %d（%s）", w.tries, w.idx, ok and "已发出" or "失败")
	if w.tries == 1 then
		P.Accumulate(card)
		P.lastTryReason = string.format("第1次尝试选 #%d %s（%s）", w.idx, tostring(w.name), ok and "已发出" or "失败")

		local ruleLine = P.RuleLine(card, w.lastRule) or "|cff888888规则·无（按综合评分选）|r"
		local myOrd = tonumber(card._rule)
		local skipBest = nil
		for i, c in ipairs(state.cards or {}) do
			if i ~= w.idx and c._rule then
				if (not myOrd or c._rule < myOrd) and (not skipBest or c._rule < skipBest._rule) then
					skipBest = c
				end
			end
		end
		if skipBest then
			ruleLine = ruleLine .. string.format("\n|cff888888更高优先没选：%s（规则%d）%s|r",
				tostring(skipBest._name or "?"), tonumber(skipBest._rule) or 0,
				skipBest._ruleWhy and ("｜" .. tostring(skipBest._ruleWhy)) or "")
		end
		P.Print(string.format("|cff44ff44自动选卡|r #%d %s（%s）\n%s",
			w.idx, P.RarityTxt(w.name, card.rarity), P.HandNamesColored() or "?", ruleLine))
		state.lastPick = string.format("%d. %s", w.idx, tostring(w.name))
		P.Recent("选了 " .. state.lastPick)
		if w.lastRule and w.name then
			P.MarkLastRule(w.name)
			P.Log("兜底升级命中：%s", tostring(w.name))
			if P.RefreshStrip then pcall(P.RefreshStrip) end
		end
		if w.kind == "jewel" then P.NotePicked(card) else P.NoteSpellOwned(card) end
		P.RefreshPanel()
	end
	if w.tries >= maxTries then state.waiting = nil end
end

local ticker = CreateFrame("Frame", "BDPickerTicker", UIParent)
ticker:SetWidth(1)
ticker:SetHeight(1)
ticker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
ticker:SetScript("OnUpdate", function()
	P.beatA = (P.beatA or 0) + 1
	pcall(P.TryAutoPick, "ticker")
	if P.UpdateOverlay then pcall(P.UpdateOverlay) end
end)
ticker:SetFrameStrata("BACKGROUND")
ticker:Show()

local hooked, wrapped = false, false

local function TakeOverCardsUpdate()
	if wrapped then return true end
	local cf = AZSCardsFrame
	if not cf or type(cf.SetScript) ~= "function" then return false end
	if type(cf.GetScript) ~= "function" then return false end
	local orig
	local okG, v = pcall(function() return cf:GetScript("OnUpdate") end)
	if okG then orig = v end
	local ok = pcall(function()
		cf:SetScript("OnUpdate", function(self, elapsed)
			if orig then pcall(orig, self, elapsed) end
			P.beatC = (P.beatC or 0) + 1
			pcall(P.TryAutoPick, "cardsOnUpdate")
			if P.UpdateOverlay then pcall(P.UpdateOverlay) end
		end)
	end)
	if ok then
		wrapped = true
		P.Log("已接管 AZSCardsFrame 的 OnUpdate（原函数 %s）", orig and "有" or "无")
	end
	return ok
end
P.TakeOver = TakeOverCardsUpdate

local function HookCardsFrame()
	local cf = AZSCardsFrame
	if not cf then return false end
	if not hooked and type(cf.HookScript) == "function" then
		local ok = pcall(function()
			cf:HookScript("OnUpdate", function()
				P.beatB = (P.beatB or 0) + 1
				pcall(P.TryAutoPick, "hook")
				if P.UpdateOverlay then pcall(P.UpdateOverlay) end
			end)
		end)
		hooked = ok
		if ok then P.Log("已 HookScript AZSCardsFrame.OnUpdate") end
	end
	TakeOverCardsUpdate()
	return hooked or wrapped
end
P.HookCardsFrame = HookCardsFrame

function P.RarityTxt(t, rarity)
	local hex = P.RARITY_COLOR[tonumber(rarity) or 0] or "ffffffff"
	return "|c" .. hex .. tostring(t) .. "|r"
end
function P.RedTxt(t) return "|cffff5555" .. tostring(t) .. "|r" end
function P.GreenTxt(t) return "|cff55ff55" .. tostring(t) .. "|r" end

function P.HandNames()
	if not state or #(state.cards or {}) == 0 then return nil end
	local names = {}
	for _, card in ipairs(state.cards) do names[#names + 1] = tostring(card._name or "?") end
	return table.concat(names, ",")
end

function P.HandNamesColored()
	if not state or #(state.cards or {}) == 0 then return nil end
	local names = {}
	for _, card in ipairs(state.cards) do
		names[#names + 1] = P.RarityTxt(card._name or "?", card.rarity)
	end
	return table.concat(names, ",")
end

function P.RuleLine(card, last)
	if type(card) ~= "table" then return nil end
	local r = card._ruleObj
	local idx = card._rule
	if last and card._lastRuleObj then r, idx = card._lastRuleObj, card._lastRule end
	if not r then return nil end
	local kindTxt = (r.kind == "spell" and "技能") or (r.kind == "item" and "装备") or ""
	local head = "规则·" .. kindTxt .. tostring(idx or "")
	local rname = P.RuleDisplayName(r)
	local rr = tonumber(r.rarity)
	local rar = (rr and rr >= 0) and (P.RARITY_CN[rr] or "?") or "不限"
	local aff = r.affix or "不限"
	if P.LINE_CN[aff] then aff = P.LINE_CN[aff] end
	local parts = { head }
	if rname ~= "" then parts[#parts + 1] = rname end
	parts[#parts + 1] = rar
	parts[#parts + 1] = aff
	if last and card._lastRuleObj then
		parts[#parts + 1] = "（兜底升级）"
		return "|cffff7722" .. table.concat(parts, " ") .. "|r"
	end
	return "|cff66ccff" .. table.concat(parts, " ") .. "|r"
end

local function StripCodes(txt)
	local t = string.gsub(tostring(txt), "|c%x%x%x%x%x%x%x%x", "")
	t = string.gsub(t, "|r", "")
	return t
end
P.StripCodes = StripCodes

function P.WhyLast()
	local cards = (P.State and P.State.cards) or {}
	if #cards == 0 then
		P.Print("现在没有牌面数据：先在游戏里开一手卡再输入 /bdp why")
		return
	end
	P.Print(string.format("这一手 %d 张卡的判定：", #cards))
	for i, c in ipairs(cards) do
		local bits = {}
		bits[#bits + 1] = string.format("#%d %s", i, tostring(c._name or c.name or "?"))
		bits[#bits + 1] = "法术=" .. tostring(c._lspell or "-")
		bits[#bits + 1] = "稀有=" .. tostring(c.rarity or "-")
		if c._rule then
			bits[#bits + 1] = string.format("命中规则%d", tonumber(c._rule) or 0)
		else
			bits[#bits + 1] = "没有命中规则"
		end
		if c._capped then bits[#bits + 1] = "已达上限" end
		if c._noReplace then bits[#bits + 1] = "不替换已佩戴" end
		if c._ruleWhy then bits[#bits + 1] = "原因：" .. tostring(c._ruleWhy) end
		P.Print(" " .. table.concat(bits, " · "))
	end
end

local function Print(msg)
	local txt = tostring(msg)
	if P.EN and P.Translate then txt = P.Translate(txt) end

	local out = true
	if BDPickerDB and BDPickerDB.chatOut == false then out = false end
	if out and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00ff88BD Picker|r " .. txt) end

	if state then
		state.chat = state.chat or {}
		local line = txt
		state.chat[#state.chat + 1] = line
		while #state.chat > 60 do table.remove(state.chat, 1) end
		state.chatOffset = 0
		if BDPickerDB and BDPickerDB.show and #state.cards == 0 then pcall(P.RefreshPanel) end
	end
end
P.Print = Print

function P.Help()
	Print("|cffffffff/bdp show|r        显示主窗口")
	Print("|cffffffff/bdp hide|r        隐藏主窗口")
	Print("|cffffffff/bdp config|r      打开配置窗口")
	Print("|cff888888以下为进阶项|r")
	Print("|cffffffff/bdp auto 技能 on|off|r   自动选技能")
	Print("|cffffffff/bdp auto 物品 on|off|r   自动选物品")
	Print("|cffffffff/bdp reroll on|off|r     自动刷新（没有优先项时）")
	Print("|cffffffff/bdp skip on|off|r       自动跳过（刷不出来时）")
	Print("|cffffffff/bdp gold reroll on|off|r 刷新允许花金币")
	Print("|cffffffff/bdp gold skip on|off|r   有金币奖励时才允许跳过")
	Print("|cffffffff/bdp gap 2|r     自动操作每一步之间的间隔（秒，最小 1）")
	Print("|cffffffff/bdp min 50|r    低于该分不自动选")
	Print("|cffffffff/bdp cap 奉献 等级 10|r  设目标（等级/伤害/范围/冷却/吸收/暴击几率/暴击伤害/持续时间）")
	Print("|cffffffff/bdp pick|r      手动对本手牌执行一次自动选（测试用）")
	Print("|cffffffff/bdp debug on|off|r   手牌排错记录开关（默认关）")
	Print("|cffffffff/bdp debug clear|r    清空已记录的手牌日志")
	Print("|cffffffff/bdp diag|r      诊断：四条驱动是否在跑、日志")
	Print("|cffffffff/bdp pool|r      查看已学到的「技能→词条」表")
	Print("|cffffffff/bdp scale 0.85|r 设置窗口缩放（0 = 自动）")
end

local function DumpLog()
	local n = #P.log
	if n == 0 then Print("日志为空：加载后还没收到过卡片事件") return end
	local from = math.max(1, n - 9)
	for i = from, n do Print("|cff888888" .. P.log[i] .. "|r") end
end

local function HandleCommand(msg)
	msg = msg or ""
	local cmd, rest = string.match(msg, "^(%S*)%s*(.*)$")
	cmd = string.lower(cmd or "")

	if cmd == "" or cmd == "help" or cmd == "?" then
		P.Help()
	elseif cmd == "config" or cmd == "设置" then
		if P.OpenSettings then P.OpenSettings() else Print("设置界面未加载") end
	elseif cmd == "export" or cmd == "导出" then
		if P.OpenSettings then pcall(P.OpenSettings) end
		if P.Settings and P.Settings.BuildIOOpen then
			P.Settings.BuildIOOpen("export")
		else
			Print("设置界面未加载，先 /bdp config")
		end
	elseif cmd == "import" or cmd == "导入" then
		if P.OpenSettings then pcall(P.OpenSettings) end
		if P.Settings and P.Settings.BuildIOOpen then
			P.Settings.BuildIOOpen("import")
		else
			Print("设置界面未加载，先 /bdp config")
		end
	elseif cmd == "panel" then
		BDPickerDB.show = not BDPickerDB.show
		P.RefreshPanel()
	elseif cmd == "show" then
		P.Show()
		Print("主窗口已打开")
	elseif cmd == "hide" or cmd == "close" then
		BDPickerDB.show = false
		BDPickerDB.collapsed = nil
		if panel then panel._collapsed = nil end
		P.RefreshPanel()
		Print("主窗口已关闭（/bdp show 可再打开）")
	elseif cmd == "auto" then
		local what, val = string.match(rest, "(%S*)%s*(%S*)")
		what, val = string.lower(what or ""), string.lower(val or "")
		local on = (val == "on" or val == "1" or val == "开" or val == "true")
		if what == "spell" or what == "技能" then
			BDPickerDB.autoSpell = on
			Print("自动选技能 = " .. (on and "开" or "关"))
		elseif what == "item" or what == "物品" then
			BDPickerDB.autoItem = on
			Print("自动选物品 = " .. (on and "开" or "关"))
		else
			Print("用法 /bdp auto spell on  或  /bdp auto item off")
		end
		P.OnDBChanged()
	elseif cmd == "reroll" or cmd == "skip" or cmd == "gold" then
		local a, b
		if cmd == "gold" then
			a, b = string.match(rest, "(%S*)%s*(%S*)")
		else
			a, b = "", rest
		end
		a, b = string.lower(a or ""), string.lower(b or "")
		if cmd == "gold" then
			local on = (b == "on" or b == "1" or b == "开")
			if a == "reroll" or a == "刷新" then
				BDPickerDB.rerollUseGold = on; Print("刷新用金币 = " .. (on and "开" or "关"))
			elseif a == "skip" or a == "跳过" then
				BDPickerDB.skipUseGold = on; Print("跳过奖励金币 = " .. (on and "开" or "关"))
			else
				Print("用法 /bdp gold reroll on  或  /bdp gold skip off")
			end
		else
			local on = (b == "on" or b == "1" or b == "开")
			if cmd == "reroll" then
				BDPickerDB.autoReroll = on; Print("自动刷新 = " .. (on and "开" or "关"))
			else
				BDPickerDB.autoSkip = on; Print("自动跳过 = " .. (on and "开" or "关"))
			end
		end
		P.OnDBChanged()
	elseif cmd == "why" or cmd == "诊断" then
		if P.WhyLast then P.WhyLast() else Print("诊断未加载") end
	elseif cmd == "cap" then
		local name, field, val = string.match(rest, "(%S+)%s+(%S+)%s+(%S+)")
local key
	for _, f in ipairs(P.CapFieldsForName(name)) do
		if field == f.k or field == f.label then key = f.k end
	end
		if name and key then
			P.SetCap(name, key, tonumber(val))
			Print(string.format("%s 目标：%s", name, P.CapSummary(name)))
		else
			Print("用法 /bdp cap 奉献 等级 10   （字段：等级/伤害/范围/冷却/吸收/暴击几率/暴击伤害/持续时间）")
		end
		elseif cmd == "gap" or cmd == "stepgap" then
		local v = tonumber(rest)
		if v then Print("自动间隔 = " .. tostring(P.SetStepGap(v)) .. " 秒") else Print("用法 /bdp gap 2（最小 1 秒）") end
	elseif cmd == "delay" then
		local v = tonumber(rest)
		if v then BDPickerDB.delay = v; Print("延迟 " .. v .. " 秒") else Print("用法 /bdp delay 0.4") end
	elseif cmd == "min" then
		local v = tonumber(rest)
		if v then BDPickerDB.minScore = v; Print("最低分 " .. v) else Print("用法 /bdp min 50") end
	elseif cmd == "pick" then
		local best = BestIndex()
		if not best then Print("当前没有卡片") return end
		if P.RecordDebugHand then pcall(P.RecordDebugHand, best, "manual") end
		local ok = DoPick(best, "manual")
		Print(string.format("手动选 #%d %s（%s）", best, (state.cards[best] or {})._name or "?",
			ok and "已发出" or "失败"))
	elseif cmd == "ctest" or cmd == "confirm" then

		if P.OpenSettings then pcall(P.OpenSettings) end
		local S = P.Settings
		if S and S.Confirm then
			S.Confirm("「审判」要从构筑里移出了。\n优先级规则里还有 1 条关于它——这只是测试弹窗，\n点哪个按钮都不会改数据。",
				function() Print("确认框测试：点了「一起删掉」（什么都没删）") end)
			Print("已打开确认框测试 · 点「一起删掉」或「取消」都会关掉")
		if S.ConfirmState then
			local shown, _, _, modalOn = S.ConfirmState()
			Print(string.format("确认框=%s · 遮罩=%s", tostring(shown), tostring(modalOn)))
		end
		else
			Print("设置界面未加载")
		end
	elseif cmd == "debug" or cmd == "调试" then
		local a = string.lower((string.match(rest, "^(%S*)") or ""))
		if a == "on" or a == "开" then
			P.EnsureDebugDB()
			BDPickerDebugDB.debug = true
			if P.NewDebugRun then pcall(P.NewDebugRun) end
			Print("|cffff3333调试记录：已开启|r（写入 BDPickerDebugDB，从本手牌起记录，用 /bdp debug off 关闭）")
		elseif a == "off" or a == "关" then
			P.EnsureDebugDB()
			BDPickerDebugDB.debug = false
			state.debugRunId = nil
			state.recordedHand = nil
			state.dealRecordedHand = nil
			state.handActions = nil
			Print("|cffff3333调试记录：已关闭|r（不再写新手牌记录，已有记录保留）")
		elseif a == "clear" or a == "清空" or a == "清理" then
			local n = P.DebugClear()
			Print(string.format("|cffff3333调试记录：已清空|r（删除 %d 局手牌记录）", n))
		else
			local n, bytes = P.DebugCount()
			Print(string.format("|cffff3333调试记录：%s|r（已有 %d 局 · %.1f KB）· 用法 /bdp debug on|off|clear",
				P.DebugOn() and "开" or "关", n, bytes / 1024))
		end
	elseif cmd == "diag" then
		HookCardsFrame()
		local cf = AZSCardsFrame
		local shown
		if cf and cf.IsShown then
			local ok, v = pcall(function() return cf:IsShown() end)
			shown = ok and tostring(v) or "调用出错"
		end
		Print(string.format("版本 %s · ticker=%d hook=%d 接管=%d 面板=%d", P.VERSION,
			P.beatA or 0, P.beatB or 0, P.beatC or 0, P.beatD or 0))
		Print(string.format("AZSCardsFrame=%s · IsShown=%s · hooked=%s · wrapped=%s",
			cf and "有" or "nil", tostring(shown), tostring(hooked), tostring(wrapped)))
		Print(string.format("AZS_PickCard=%s · SendCommand=%s · 牌=%d · 排队=%s",
			tostring(type(_G.AZS_PickCard)), tostring(AZS and type(AZS.SendCommand)),
			#state.cards, tostring(state.waiting ~= nil)))
		local pl = state.plan
		Print(string.format("界面=%s(kindRaw=%s) · 优先项=%s · 建议=%s(%s) · 可刷新=%s · 可跳过=%s",
			tostring(state.kind), tostring(state.kindRaw), tostring(pl and pl.good),
			tostring(pl and pl.pickIdx), tostring(pl and pl.fallback and "综合评分" or "规则"),
			tostring(pl and pl.pickIdx), tostring(pl and pl.canReroll), tostring(pl and pl.canSkip)))
		Print(string.format("该类规则=%s · 放逐次数=%s · 放逐候选=%s · 没有该类规则=%s",
			tostring(pl and pl.kindRules), tostring(state.bn or 0),
			tostring(pl and pl.banishIdx), tostring(pl and pl.noRules)))
		Print(string.format("自动 技能=%s 物品=%s 刷新=%s(金币%s) 跳过=%s(金币%s)",
			tostring(BDPickerDB.autoSpell), tostring(BDPickerDB.autoItem),
			tostring(BDPickerDB.autoReroll), tostring(BDPickerDB.rerollUseGold),
			tostring(BDPickerDB.autoSkip), tostring(BDPickerDB.skipUseGold)))
		Print(string.format("职业 %s(%s) · 技能 %d · 物品 %d", tostring(P.CurrentClassName()),
			tostring(P.CurrentClassToken()), #P.Catalog("spell"), #P.Catalog("item")))

		do
			local parts = {}
			for i = 1, 4 do
				local btn = _G["AZSCard" .. i]
				local v = "?"
				if btn then
					local ok, rv = pcall(function() return btn.rimFocus end)
					if ok and rv ~= nil then v = tostring(rv) end
				end
				table.insert(parts, v)
			end
			Print("卡片焦点 rimFocus=" .. table.concat(parts, "/") ..
				" · 手柄=" .. tostring(AZS_PAD and AZS_PAD.active))
		end
		Print("最近日志：")
		DumpLog()
	elseif cmd == "row" then
		local f, name = P.MicroRowFind()
		if not f then
			Print("没找到叫 Achievements / MicroMenu 的按钮，试试 /bdp row 后把这段发我")
			Print(string.format("名单：%s", table.concat(P.MICRO_ROW_NAMES, " / ")))
		else
			local list, fname = P.MicroRowFrames()
			local ty, shown = "?", "?"
			pcall(function() if type(f.GetObjectType) == "function" then ty = tostring(f:GetObjectType()) end end)
			pcall(function() if type(f.IsShown) == "function" then shown = tostring(f:IsShown()) end end)
			Print(string.format("找到 %s（类型 %s）· 同排 %d 个 · 当前显示=%s",
				tostring(name), ty, #list, shown))
			for i, g in ipairs(list) do
				local gname = "?"
				pcall(function() gname = g:GetName() or "?" end)
				Print(string.format("  #%d %s", i, tostring(gname)))
			end
		end
	elseif cmd == "log" then
		DumpLog()
	elseif cmd == "pool" then
		local pools = BDPickerDB.pools or {}
		local counts = BDPickerDB.poolCount or {}
		local n = 0
		for name, pool in pairs(pools) do
			n = n + 1
			local names = {}
			for _, code in ipairs({ "d", "m", "a", "c", "k", "u", "t", "h", "b" }) do
				if pool[code] then table.insert(names, P.LINE_CN[code] or code) end
			end
			Print(string.format("%s：%s（见过 %d 张）", name, table.concat(names, " · "), counts[name] or 0))
		end
		if n == 0 then Print("还没有学习记录：打过一张该技能的卡就会自动记下来") end
	elseif cmd == "list" then
		for i, r in ipairs(BDPickerDB.rules) do
			Print(string.format("%d. %s", i, P.RuleText(r)))
		end
		Print(string.format("自动技能:%s 自动物品:%s", BDPickerDB.autoSpell and "开" or "关",
			BDPickerDB.autoItem and "开" or "关"))
	elseif cmd == "demo" then
		BDPickerDB.show = true
		OnCards("kind=spell;src=level;lvl=31;sl=2;slm=6;rr=1;c="
			.. "a,133,20,2,0,d12a25/u,24275,4,3,1,d46/t,20271,3,0,1,u15d7k4")
		Print("已用假数据预览")
	elseif cmd == "scale" then
		local v = tonumber(rest)
		if v and v > 0 then
			BDPickerDB.uiScale = v
			if P.Settings and P.Settings.ApplyScale then P.Settings.ApplyScale() end
			Print("设置窗口缩放 " .. v)
		else
			BDPickerDB.uiScale = 0
			if P.Settings and P.Settings.ApplyScale then P.Settings.ApplyScale() end
			Print("设置窗口缩放恢复自动")
		end
	else
		P.Help()
	end
end

local function FrameOk(v)
	if type(v) ~= "table" then return nil end
	if type(v.Hide) ~= "function" or type(v.Show) ~= "function" then return nil end
	return v
end

P.MICRO_ROW_NAMES = {
	"Achievements", "AchievementsButton", "AchievementButton", "AchievementMicroButton",
	"MicroMenu", "MicroMenuBar", "MicroButtonBar", "GameMenuBar",
}

function P.MicroRowFind()
	for _, n in ipairs(P.MICRO_ROW_NAMES) do
		local f = FrameOk(_G[n])
		if f then return f, n end
	end
	local hit, hitName = nil, nil
	for k, v in pairs(_G) do
		if type(k) == "string" then
			local f = FrameOk(v)
			if f and (string.find(k, "Achievement", 1, true) or string.find(k, "MicroButton", 1, true)) then
				if not hit or #k < #hitName then hit, hitName = f, k end
			end
		end
	end
	return hit, hitName
end

function P.MicroRowFrames()
	local f, name = P.MicroRowFind()
	if not f then return {}, nil end
	local list = { f }
	local okC, cx, cy = pcall(function() return f:GetCenter() end)
	local okWH, w, h = pcall(function() return f:GetWidth(), f:GetHeight() end)
	if not okWH then w, h = nil, nil end
	local parent
	do
		local okP, p = pcall(function() return f:GetParent() end)
		if okP then parent = p end
	end
	if parent and type(parent.GetChildren) == "function" and w and h and w > 8 and h > 8 then
		local okCh, kids = pcall(function() return { parent:GetChildren() } end)
		if okCh and type(kids) == "table" then
			for _, g in ipairs(kids) do
				if FrameOk(g) and g ~= f then
					local ok2, gw, gh = pcall(function() return g:GetWidth(), g:GetHeight() end)
					local ok3, gx, gy = pcall(function() return g:GetCenter() end)
					if ok2 and ok3 and gw and gh and gx and gy and cx and cy then
						if math.abs(gw - w) <= 8 and math.abs(gh - h) <= 8 and math.abs(gy - cy) <= h * 0.75 then
							table.insert(list, g)
						end
					end
				end
			end
		end
	end
	return list, name
end

function P.ApplyHideMicroRow()
	local want = (BDPickerDB and BDPickerDB.hideMicroRow) and true or false
	if P.rowWatch then
		if want then pcall(function() P.rowWatch:Show() end) else pcall(function() P.rowWatch:Hide() end) end
	end
	if not want then
		for g in pairs(state.rowHidden or {}) do pcall(function() g:Show() end) end
		state.rowHidden = {}
		state.rowHidden = nil
		state.rowHiddenApplied = false
		state.rowHideLogged = nil
		return false
	end
	local list, name = P.MicroRowFrames()
	if #list == 0 then return false end
	state.rowHidden = state.rowHidden or {}
	for _, g in ipairs(list) do
		state.rowHidden[g] = true
		pcall(function() g:Hide() end)
	end
	state.rowHiddenApplied = true
	if not state.rowHideLogged then
		state.rowHideLogged = true
		P.Print(string.format("已隐藏左下角那一排按钮（%d 个，取自 %s）", #list, tostring(name or "?")))
	end
	return true
end

local rowWatch = CreateFrame("Frame")
P.rowWatch = rowWatch
rowWatch:Hide()
local rowElapsed = 0
rowWatch:SetScript("OnUpdate", function(self, dt)
	rowElapsed = rowElapsed + (dt or 0)
	if rowElapsed < 2 then return end
	rowElapsed = 0
	if not (BDPickerDB and BDPickerDB.hideMicroRow) then self:Hide(); return end
	pcall(P.ApplyHideMicroRow)
end)

SLASH_BDPICKER1 = "/bdp"
SLASH_BDPICKER2 = "/bdpicker"
SlashCmdList.BDPICKER = HandleCommand

local classWatch = CreateFrame("Frame")
classWatch:RegisterEvent("PLAYER_LOGIN")
classWatch:RegisterEvent("PLAYER_ENTERING_WORLD")
classWatch:SetScript("OnEvent", function()
	if P.SyncClass then pcall(P.SyncClass) end
	if P.SanitizeBD then pcall(P.SanitizeBD) end
	if P.SyncOwnedSpells then pcall(P.SyncOwnedSpells) end
	if P.Settings and P.Settings.RefreshBuilds then pcall(P.Settings.RefreshBuilds) end
	if P.ApplyHideMicroRow then pcall(P.ApplyHideMicroRow) end
end)

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")
	P.EnsureDB()
	if P.InitRulesSnap then pcall(P.InitRulesSnap) end

	P.SyncClass()
	if P.SanitizeBD then pcall(P.SanitizeBD) end
	if P.SyncOwnedSpells then pcall(P.SyncOwnedSpells) end
	P.EnsureRulesInBuild()
	BuildUI()
	if P.BuildSettings then P.BuildSettings() end
	P.RefreshPanel()
	P.Dbg("BDPicker v%s 已加载：Skip=%s Reroll=%s PickCard=%s", tostring(P.VERSION),
		tostring(type(_G.Skip)), tostring(type(_G.Reroll)), tostring(type(_G.AZS_PickCard)))
	if not P._skipHooked and type(_G.Skip) == "function" then
		P._skipHooked = true
		local origSkip = _G.Skip
		_G.Skip = function(...)
			local kind = AZS_CARDS and AZS_CARDS.kind
			local canAct = (kind == "spell" or kind == "jewel")
			P.Dbg("Skip 入口 kind=%s 可记=%s sk=%s gold=%s", tostring(kind), tostring(canAct),
				tostring(AZS_CARDS and AZS_CARDS.sk), tostring(AZS_RUN and AZS_RUN.gold))
			local a, b = origSkip(...)
			if canAct then pcall(P.OnSkipFired, "手动跳过") end
			return a, b
		end
	end

	if not P._rerollHooked and type(_G.Reroll) == "function" then
		P._rerollHooked = true
		local origReroll = _G.Reroll
		_G.Reroll = function(...)
			local f = AZS_CARDS or {}
			local kind = f.kind
			local rr = tonumber(state.rr)
			if rr == nil then rr = tonumber(f.rr) or 0 end
			local cost = tonumber(f.rc) or 0
			local gold = (AZS_RUN and tonumber(AZS_RUN.gold)) or 0
			local canAct = (kind == "spell" or kind == "jewel")
			local canPay = (cost <= 0) or (gold >= cost)
			P.Dbg("Reroll 入口 kind=%s rr=%s rc=%s gold=%s 可记=%s", tostring(kind), tostring(rr),
				tostring(cost), tostring(gold), tostring(canAct and canPay))
			local a, b = origReroll(...)
			if canAct and canPay then pcall(P.OnRerollFired, "手动刷新") end
			return a, b
		end
	end

	local cardFrame = _G.AZSCardsFrame
	if cardFrame and not cardFrame._bdpKeyHooked then
		local origKey = cardFrame.GetScript and cardFrame:GetScript("OnKeyDown")
		if type(origKey) == "function" then
			cardFrame._bdpKeyHooked = true
			cardFrame:SetScript("OnKeyDown", function(self, key)
				local k = (type(key) == "string") and string.upper(key) or nil
				local now = GetTime()
				local held = (self._bdpKey == k) and (now - (self._bdpKeyAt or 0) < 0.3)
				self._bdpKey, self._bdpKeyAt = k, now
				if not held then
					if k == "X" then
						pcall(P.ArmAction, "skip")
					elseif k == "R" then
						pcall(P.ArmAction, "reroll")
					end
				end
				return origKey(self, key)
			end)
			P.Dbg("按键钩子已挂到 AZSCardsFrame")
		else
			P.Dbg("按键钩子未挂：AZSCardsFrame 没有 OnKeyDown 脚本")
		end
	end

	local function WrapTray(name, kind)
		local b = _G[name]
		if not b then
			P.Dbg("按钮钩子未挂：全局没有 %s", tostring(name))
			return
		end
		if b._bdpTapHooked then return end
		b._bdpTapHooked = true
		b:HookScript("OnMouseUp", function(self, button)
			if button ~= "LeftButton" then return end
			if self.off then return end
			pcall(P.ArmAction, kind)
		end)
		P.Dbg("按钮钩子已挂：%s", tostring(name))
	end
	WrapTray("AZSCardsSkip", "skip")
	WrapTray("AZSCardsReroll", "reroll")

	if not P._pickHooked and type(_G.AZS_PickCard) == "function" then
		P._pickHooked = true
		local origPick = _G.AZS_PickCard
		_G.AZS_PickCard = function(i)
			local ok, a, b = pcall(origPick, i)
			if ok and state.cards and state.cards[i] then
				local card = state.cards[i]
				if state.kind == "spell" then
					if P.NoteSpellOwned then pcall(P.NoteSpellOwned, card) end
				else
					if P.NotePicked then pcall(P.NotePicked, card) end
				end
				-- 玩家在游戏界面直接点牌也算一次选卡动作，补全手动操作的时间线。
				if not state.pluginPicking and P.NoteDebugAction then
					pcall(P.NoteDebugAction, "pick", string.format("手动选卡 #%d %s", i,
						tostring(card._name or card.name or "?")))
				end
			end
			if ok then return a, b end
		end
	end

	if P.ApplyHideMicroRow then pcall(P.ApplyHideMicroRow) end

	AZS.On("AZSCARDS", OnCards)
	-- 装备变化会改变「已佩戴护符」及其优先级，必须重算 noReplace，否则旧判断会放行替换。
	AZS.On("AZSGEAR", function()
		if P.Rescore then pcall(P.Rescore) end
	end)
	AZS.On("AZSEND", function()
		P.Log("AZSEND")
		state.cards = {}
		state.plan = nil
		state.banished = {}
		state.lastRuleMarks = {}
		if state.skipPending then
			P.TallySkipGold(AZS_RUN and AZS_RUN.gold, state.skipReward, true)
		end
		state.skipPending = nil
		state.prevRR, state.prevBn = nil, nil
		state.learned = {}
		state.knownRank = {}
		state.itemPicks = {}
		state.itemCountedCard = nil
		P.RefreshPanel()
	end)
	AZS.On("AZSSPELLTIP", function(msg)
		local key = string.match(tostring(msg or ""), "^key=([^;]+)")
		if key and P.LearnSpellTip then pcall(P.LearnSpellTip, key) end
	end)
	AZS.On("AZSSPELLS", function()
		if P.SyncOwnedSpells then pcall(P.SyncOwnedSpells) end
		if P._sanitizePending then
			P._sanitizePending = nil
			if P.SanitizeBD then pcall(P.SanitizeBD) end
		end
		for _, one in ipairs(AZS_SPELLS or {}) do
			if type(one) == "table" and one.key and P.LearnSpellTip then pcall(P.LearnSpellTip, one.key) end
		end
		if #state.cards > 0 then P.RefreshPanel() end

		if P.Settings and P.Settings.RefreshRun then pcall(P.Settings.RefreshRun) end
		pcall(P.TryAutoPick, "AZSSPELLS")
	end)

	AZS.On("AZSRUN", function()
		P.Log("AZSRUN")
		if P.NoteGoldTick then pcall(P.NoteGoldTick) end
		pcall(P.NoteRunTick)
		state.recent = {}
		pcall(P.RefreshPanel)
	end)
	AZS.On("AZSCARDTIP", function() pcall(P.TryAutoPick, "AZSCARDTIP") end)
	AZS.On("AZSSTATS", function() pcall(P.TryAutoPick, "AZSSTATS") end)

	HookCardsFrame()

	Print(string.format("已加载 v%s · 输入 |cffffffff/bdp|r 打开设置", P.VERSION))
	P.Log("加载完成 v%s", P.VERSION)
end)


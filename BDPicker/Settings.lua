

local P = BDPicker
local S = {}
P.Settings = S

local frame, titleBar
local bdList, runList, catalogList, ruleList
local bdItems, bdMap = {}, {}
local searchBox, customBox
local tabBuild, tabAffix, tabSpell, tabItem, classLabel
local bdInfo, runHeader, catHead, buildHeader, buildList, tabCats
local delBtn
local checks = {}
local category = "spell"
local tab = "build"
local popup
local confirmModal

local FRAME_W, FRAME_H = 960, 700
local LEFT_X, LEFT_W = 14, 250
local RIGHT_X, RIGHT_W = 282, 660
local ROW_H = 26

local WARM = { 0.61, 0.55, 0.46 }

local function SyncLevels(f, level)
	if not f or not f.GetChildren then return end
	local lvl = level or (f.GetFrameLevel and f:GetFrameLevel()) or 0
	for _, child in ipairs({ f:GetChildren() }) do
		if not child._noSync then
			if child.SetFrameLevel then child:SetFrameLevel(lvl + 2) end
			if f.GetFrameStrata and child.SetFrameStrata then
				local ok, strata = pcall(function() return f:GetFrameStrata() end)
				if ok and strata then child:SetFrameStrata(strata) end
			end
			SyncLevels(child)
		end
	end
end
P.SyncLevels = SyncLevels

local function Skin(f)
	if f.SetBackdrop then

		f:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 10,
			insets = { left = 2, right = 2, top = 2, bottom = 2 },
		})
		f:SetBackdropColor(0.035, 0.035, 0.04, 0.95)
		f:SetBackdropBorderColor(WARM[1], WARM[2], WARM[3], 1)
	end
end

local function MakeButton(parent, w, h, label, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(w)
	b:SetHeight(h)
	Skin(b)
	b:SetBackdropColor(0.12, 0.12, 0.12, 0.92)
	b.text = b:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(b.text, 11)
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.text:SetText(label)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1) end)
	b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1) end)
	return b
end

local function TextW(fs, fallbackSize)
	if not fs then return 0 end
	local ok, v = pcall(function() return fs:GetStringWidth() end)
	if ok and v and v > 0 then return v end
	local txt = fs:GetText() or ""
	txt = string.gsub(txt, "|c%x%x%x%x%x%x%x%x", "")
	txt = string.gsub(txt, "|r", "")

	local n = 0
	for _ in string.gmatch(txt, "[^\128-\191]") do n = n + 1 end
	return n * (fallbackSize or 10)
end

local function MakeColorPicker(parent, anchorCheck, y, field)
	local sw = {}
	local startX = 4 + 18 + 5
	if anchorCheck then
		local ok, _, _, _, cx = pcall(function() return anchorCheck:GetPoint(1) end)
		if ok and cx then startX = cx + 18 + 5 end
		startX = startX + TextW(anchorCheck and anchorCheck.label, 10) + 10
	end
	for i, c in ipairs(P.COLORS) do
		local b = CreateFrame("Button", nil, parent)
		b:SetWidth(14)
		b:SetHeight(14)
		b:SetPoint("TOPLEFT", parent, "TOPLEFT", LEFT_X + startX + (i - 1) * 16, y)
		b.t = b:CreateTexture(nil, "ARTWORK")
		b.t:SetAllPoints(b)
		b.t:SetTexture(c.r, c.g, c.b, 0.95)
		b._key, b._field, b._color = c.key, field, c
		b:SetScript("OnClick", function()
			BDPickerDB[field] = c.key
			if S.syncColors then S.syncColors() end
			P.Log("叠加层颜色 %s = %s", field, c.key)
		end)
		b:SetScript("OnEnter", function(self)
			P.TipShow(self, {
				{ "颜色：" .. c.label, 1, 1, 1 },
				{ "点一下就把这一项换成这个颜色（7 选 1）", 0.75, 0.75, 0.75 },
			})
		end)
		b:SetScript("OnLeave", function() P.TipHide() end)
		sw[i] = b
	end
	return sw
end

local function MakeCheck(parent, label, getter, setter, w)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(w or 18)
	b:SetHeight(18)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.bg:SetTexture(1, 1, 1, 0.12)
	b.mark = b:CreateTexture(nil, "ARTWORK")
	b.mark:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
	b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
	b.mark:SetTexture(0.2, 1, 0.2, 0.9)
	b.label = b:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(b.label, 10)
	b.label:SetPoint("LEFT", b, "RIGHT", 5, 0)
	b.label:SetText(label)
	b.getter, b.setter = getter, setter
	b:SetScript("OnClick", function(self)
		self.setter(not self.getter())
		S.Refresh()
	end)
	table.insert(checks, b)
	return b
end

local function CheckSpan(b)
	local w = b:GetWidth() or 18
	local tw = TextW(b.label, 10)
	return w + 5 + tw + 6
end

local function FlowChecks(list, y0, gap, rowGap)
	local x0 = LEFT_X + 4
	local x, y = x0, y0
	local maxRight = LEFT_X + 900
	for _, b in ipairs(list) do
		local span = CheckSpan(b)
		if x > x0 and (x + span) > maxRight then
			x = x0
			y = y - (rowGap or 28)
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
		x = x + span + (gap or 0)
	end
	return y
end

local function AttachIcon(parent, size)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetWidth(size)
	t:SetHeight(size)
	t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	t:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
	return t
end

local function MakeScrollList(parent, width, height, rowHeight, fill)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:SetWidth(width)
	scroll:SetHeight(height)
	scroll:EnableMouseWheel(true)
	Skin(scroll)
	scroll:SetBackdropColor(0, 0, 0, 0.5)

	local content = CreateFrame("Frame", nil, scroll)
	content:SetWidth(width)
	content:SetHeight(1)
	scroll:SetScrollChild(content)

	local rows = {}
	local count = math.floor(height / rowHeight) + 3
	for i = 1, count do
		local row = CreateFrame("Button", nil, content)
		row:SetHeight(rowHeight)
		row:SetWidth(width)
		row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * rowHeight)
		row.bg = row:CreateTexture(nil, "BACKGROUND")
		row.bg:SetAllPoints(row)
		row.bg:SetTexture(1, 1, 1, 0.05)
		row:SetScript("OnEnter", function(self) self.bg:SetTexture(1, 1, 1, 0.13) end)
		row:SetScript("OnLeave", function(self) self.bg:SetTexture(1, 1, 1, 0.05) end)
		rows[i] = row
	end

	local list = { offset = 0, items = {}, scroll = scroll, content = content, rows = rows,
		visibleRows = math.floor(height / rowHeight) }

	local bar = CreateFrame("Frame", nil, scroll)
	bar:SetWidth(5)
	bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -2, -2)
	bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -2, 2)
	bar:SetFrameLevel((scroll:GetFrameLevel() or 0) + 3)
	bar.bg = bar:CreateTexture(nil, "BACKGROUND")
	bar.bg:SetAllPoints(bar)
	bar.bg:SetTexture(1, 1, 1, 0.10)
	bar.thumb = bar:CreateTexture(nil, "ARTWORK")
	bar.thumb:SetWidth(5)
	bar.thumb:SetTexture(0.72, 0.66, 0.5, 0.9)
	bar:Hide()
	list.bar = bar

	function list.UpdateBar()
		local total = #list.items * rowHeight
		if #list.items == 0 or total <= height + 1 then
			bar:Hide()
			list.barShown = false
			return
		end
		bar:Show()
		list.barShown = true
		local track = math.max(6, height - 4)
		local th = math.max(12, track * height / total)
		bar.thumb:SetHeight(th)
		local maxOff = math.max(1, total - height)
		local p = math.min(1, math.max(0, list.offset / maxOff))
		bar.thumb:ClearAllPoints()
		bar.thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -2, -2 - (track - th) * p)
	end

	function list.SetItems(items)
		list.items = items or {}
		content:SetHeight(math.max(#list.items * rowHeight, 1))
		local maxOff = math.max(0, #list.items * rowHeight - height)
		if list.offset > maxOff then
			list.offset = maxOff
			scroll:SetVerticalScroll(maxOff)
		end
		list.Refresh()
	end

	function list.Refresh()

		local first = math.floor(list.offset / rowHeight) + 1
		for i, row in ipairs(rows) do
			local idx = first + i - 1
			local data = list.items[idx]
			if data then
				local pos = (idx - 1) * rowHeight
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -pos)
				fill(row, data, idx)
				row:Show()
			else
				row:Hide()
			end
		end
		list.UpdateBar()
	end

	scroll:SetScript("OnMouseWheel", function(self, delta)
		if popup then popup:Hide() end
		local maxOff = math.max(0, #list.items * rowHeight - height)
		list.offset = math.min(maxOff, math.max(0, list.offset - delta * rowHeight))
		scroll:SetVerticalScroll(list.offset)
		list.Refresh()
	end)

	return list
end

local picksBox

local function ClosePopup()
	if popup then popup:Hide() end
	if picksBox then picksBox:Hide() end
end
S.ClosePopup = ClosePopup

local function EnsurePicksBox()
	if picksBox then return picksBox end
	picksBox = CreateFrame("EditBox", nil, frame)
	picksBox._noSync = true
	picksBox:SetWidth(46)
	picksBox:SetHeight(18)
	picksBox:SetFrameStrata("FULLSCREEN_DIALOG")
	picksBox:SetFrameLevel(((frame and frame:GetFrameLevel()) or 600) + 50)
	picksBox:EnableMouse(true)
	picksBox:SetAutoFocus(false)
	picksBox:SetMaxLetters(3)
	pcall(function() picksBox:SetNumeric(true) end)
	Skin(picksBox)
	picksBox:SetBackdropColor(0.02, 0.02, 0.02, 0.98)
	picksBox:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
	picksBox:SetTextColor(1, 1, 1)
	pcall(function() picksBox:SetFontObject(GameFontNormalSmall) end)
	picksBox:SetScript("OnEscapePressed", function(self) self:Hide() end)
	picksBox:SetScript("OnEnterPressed", function(self)
		local v = tonumber(string.match(self:GetText() or "", "%d+") or "")
		self:Hide()
		if self._idx then P.SetRulePicks(self._idx, v or 0) end
		if S.Refresh then S.Refresh() end
	end)
	picksBox:SetScript("OnEditFocusLost", function(self) self:Hide() end)
	picksBox:Hide()
	return picksBox
end

function OpenPicksBox(btn, idx, picks)
	local b = EnsurePicksBox()
	ClosePopup()
	b:ClearAllPoints()
	b:SetPoint("LEFT", btn, "LEFT", 0, 0)
	b:SetWidth(math.max(46, (btn:GetWidth() or 46)))
	b._idx = idx
	b:SetText((tonumber(picks) or 0) > 0 and tostring(picks) or "")
	b:Show()
	b:SetFocus()
	if b.HighlightText then pcall(function() b:HighlightText() end) end
end
S.OpenPicksBox = OpenPicksBox

local function EnsurePopup()
	if popup then return popup end
	popup = CreateFrame("Frame", "BDPickerPopup", frame)
	popup._noSync = true
	Skin(popup)
	popup:EnableMouse(true)
	popup:SetFrameStrata("FULLSCREEN_DIALOG")
	popup:SetFrameLevel(((frame and frame:GetFrameLevel()) or 600) + 40)
	popup.rows = {}
	popup:Hide()
	return popup
end

local function OpenPopup(anchor, items, cb)
	local p = EnsurePopup()
	p:ClearAllPoints()
	p:SetWidth(math.max(96, (anchor.GetWidth and anchor:GetWidth()) or 90) + 20)
	p:SetHeight(6 + #items * 19)
	p:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	local okr, right = pcall(function() return p:GetRight() end)
	local sw = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920
	if okr and right and right > sw - 8 then
		p:ClearAllPoints()
		p:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
	end
	p._noSync = true
	p:SetFrameLevel(((frame and frame:GetFrameLevel()) or 600) + 40)

	for i = 1, #items do
		local row = p.rows[i]
		if not row then
			row = CreateFrame("Button", nil, p)
			row:SetHeight(18)
			row.bg = row:CreateTexture(nil, "BACKGROUND")
			row.bg:SetAllPoints(row)
			row.bg:SetTexture(1, 1, 1, 0.04)
			row.text = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.text, 11)
			row.text:SetPoint("LEFT", row, "LEFT", 6, 0)
			row.text:SetJustifyH("LEFT")
			row:SetScript("OnEnter", function(self) self.bg:SetTexture(1, 1, 1, 0.16) end)
			row:SetScript("OnLeave", function(self) self.bg:SetTexture(1, 1, 1, 0.04) end)
			p.rows[i] = row
		end
		row._noSync = true
		row:SetFrameLevel(p:GetFrameLevel() + 1)
		row:SetPoint("TOPLEFT", p, "TOPLEFT", 3, -3 - (i - 1) * 19)
		row:SetWidth(p:GetWidth() - 6)
		row.text:SetText(items[i].label)
		row:SetScript("OnClick", function()
			p:Hide()
			cb(items[i].v)
		end)
		row:Show()
	end
	for i = #items + 1, #p.rows do p.rows[i]:Hide() end
	p:Show()
	p:Raise()
	return p
end
S.OpenPopup = OpenPopup

function S.ApplyScale()
	if not frame then return end
	local s = BDPickerDB and BDPickerDB.uiScale
	if not s or s <= 0 then
		local sw = (UIParent and UIParent:GetWidth()) or 0
		local sh = (UIParent and UIParent:GetHeight()) or 0
		if sw > 200 and sh > 200 then
			s = math.min(1, (sw - 24) / FRAME_W, (sh - 24) / FRAME_H)
		else
			s = 1
		end
	end
	if s < 0.55 then s = 0.55 elseif s > 1.6 then s = 1.6 end
	S.scale = s
	frame:SetScale(s)
end

function S.SavePos()
	if not frame then return end

	local point, _, rel, x, y = frame:GetPoint(1)
	if not point then return end
	BDPickerDB.winPos = { point = point, rel = rel, x = x, y = y }
end

local AFFIX_COLS = 7
local AFFIX_DX = 132

local function BuildAffixGrid(kind, order, y0)
	local grid = { kind = kind, boxes = {}, header = nil, all = nil, none = nil }
	local header = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(header, 11)
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, y0)
	header:SetJustifyH("LEFT")
	header:SetText((kind == "spell" and "技能词条" or "物品词条")
		.. "  |cff888888勾上的才会出现在词条下拉里|r")
	grid.header = header

	for i, name in ipairs(order) do
		local col = (i - 1) % AFFIX_COLS
		local rw = math.floor((i - 1) / AFFIX_COLS)

		local cb = MakeCheck(frame, name,
			function() return P.AffixSelected(kind, name) end,
			function(v) P.SetAffixSelected(kind, name, v) end, 18)
		cb:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 4 + col * AFFIX_DX, y0 - 22 - rw * 22)
		table.insert(grid.boxes, cb)
	end

	local function link(text, x, onClick)
		local b = CreateFrame("Button", nil, frame)
		b:SetWidth(46)
		b:SetHeight(14)
		b:SetPoint("TOPRIGHT", frame, "TOPRIGHT", x, y0)
		local t = b:CreateFontString(nil, "OVERLAY")
		P.ApplyFont(t, 9)
		t:SetAllPoints(b)
		t:SetJustifyH("CENTER")
		t:SetText("|cffffd866" .. text .. "|r")
		b:SetScript("OnClick", onClick)
		b:SetScript("OnEnter", function() P.TipShow(b, { { text .. "（只影响词条下拉里能选到什么）", 0.9, 0.85, 0.4 } }) end)
		b:SetScript("OnLeave", function() P.TipHide() end)
		return b
	end
	local function bulk(on)
		for _, cb in ipairs(grid.boxes) do cb.setter(on) end
		S.Refresh()
	end
	grid.none = link("全不选", -8, function() bulk(false) end)
	grid.all = link("全选", -58, function() bulk(true) end)
	return grid
end

local capsFrame, capsTitle, capsBoxes, capsName, capsNote, capsPanel, capBanish, capsCat, capsTip

function S.SaveCaps()
	if not capsName then
		P.Print("先点一个技能或物品，再填它的上限")
		return
	end
	for _, eb in ipairs(capsBoxes or {}) do
		if eb._key then
			local v = tonumber(eb:GetText() or "")
			P.SetCap(capsName, eb._key, v)
		end
	end
	P.Print(string.format("已保存 %s 的目标：%s", capsName, P.CapSummary(capsName)))
	S.RefreshCapsState()
	S.Refresh()
end

function S.RefreshCapsState()
	if not capBanish then return end
	local has = capsName and P.HasCap(capsName)
	local on = has and P.CapBanish(capsName)
	if on then capBanish.mark:Show() else capBanish.mark:Hide() end
	if has then
		capBanish.label:SetText("自动放逐（到上限后不再要这张卡）")
		capBanish.label:SetTextColor(1, 1, 1)
	else
		capBanish.label:SetText("|cff555555自动放逐（先填上限）|r")
	end
end

local function RunLevelOf(name)
	for _, e in ipairs(P.RunSpells()) do
		if e.name == name then return e.rank end
	end
	return nil
end

function S.CloseCaps()
	capsName = nil
	S.hotName = nil
	S.selected = nil
	if capsFrame then
		if capsTitle then capsTitle:SetText("目标上限 |cff888888（先点一个技能或物品）|r") end
		if capsNote then capsNote:SetText("") end
		for _, eb in ipairs(capsBoxes or {}) do
			eb:SetText("")
			eb._key, eb._field = nil, nil
		end
		for _, slot in ipairs(capsSlots or {}) do
			slot.lbl:Hide()
			slot.eb:Hide()
		end
		S.RefreshCapsState()
	end
	if S.selAddBtn then S.selAddBtn:Hide() end
end

function S.OpenCaps(cat, name)
	if name == nil then
		name, cat = cat, nil
	end
	capsName = name
	capsCat = cat or ((P.CapFieldsForName(name) == P.ITEM_CAP_FIELDS) and "item" or "spell")
	S.hotName = name
	if not capsFrame then return end
	capsFrame:Show()

	local unknown = false
	local pool
	local fields = (capsCat == "spell") and P.CAP_FIELDS or P.ITEM_CAP_FIELDS
	if capsCat == "spell" then
		pool = P.CapAllowed(name)
	else
		pool = P.ItemAffixSet(name)
	end
	unknown = (pool == nil)
	local included = {}
	for _, f in ipairs(fields) do
		included[f.k] = unknown or pool[f.k] or (P.CapOf(name, f.k) ~= nil) or false
	end
	if LayoutCaps then LayoutCaps(fields, included) end

	local lv = (capsCat == "spell") and RunLevelOf(name) or nil
	local hintTxt = unknown and "（还没见过它的词条池，先全显示）" or "（只列它拥有的词条）"
	capsTitle:SetText(string.format("目标上限 · |cffffffff%s|r%s |cff888888%s|r", tostring(name),
		lv and string.format("（当前 %d 级）", lv) or "", hintTxt))
	if capsTip then
		if capsCat == "spell" then
			capsTip:SetText("|cff888888留空 = 不限制；等级按「选完后的新等级」算|r")
		else
			capsTip:SetText("|cff888888留空 = 不限制；有对应人物属性的项按人物当前值判|r")
		end
	end

	local parts = {}
	if capsCat == "spell" then
		local acc = (BDPickerDB.acc or {})[name]
		if acc then
			for _, f in ipairs(P.CAP_FIELDS) do
				if acc[f.k] then
					local val = math.floor(acc[f.k] + 0.5)
				if f.k == "absorb" then
					table.insert(parts, string.format("吸收 %d%%（技能描述值）", val))
				else
					table.insert(parts, string.format("%s %d%%", f.label, val))
				end
				end
			end
		end
		capsNote:SetText(parts[1] and ("|cff888888本局属性统计：" .. table.concat(parts, " · ") .. "|r")
			or "|cff666666本局还没统计数据|r")
	else
		for _, f in ipairs(P.ITEM_CAP_FIELDS) do
			if P.CapOf(name, f.k) then
				local cur = f.stat and P.RuneStat(f.stat)
				if cur then table.insert(parts, string.format("%s 人物 %.1f%%", f.label, cur)) end
			end
		end
		capsNote:SetText(parts[1] and ("|cff888888人物当前：" .. table.concat(parts, " · ") .. "|r")
			or "|cff666666还没填上限|r")
	end
	S.RefreshCapsState()
	SyncLevels(frame)
end

function S.Select(cat, name)
	S.selected = { cat = cat, name = name }

	if name == P.WILD then

		if capsFrame then capsFrame:Hide() end
		S.hotName, capsName = nil, nil
	else
		S.OpenCaps(cat, name)
	end
	if S.selAddBtn then
		local kind = P.RuleKind(cat)
		P.ApplyFont(S.selAddBtn.text, 11)
		S.selAddBtn.text:SetText("加入优先级 · " .. tostring(name))
		S.selAddBtn:Show()
		S.selAddBtn._kind, S.selAddBtn._name = kind, name
	end
	S.Refresh()
end

local confirmFrame

local function EnsureConfirmModal()
	if confirmModal or not frame then return confirmModal end
	local m = CreateFrame("Frame", "BDPickerConfirmModal", frame)
	m._noSync = true
	m:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 2)
	m:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
	m:EnableMouse(true)
	m:EnableMouseWheel(true)

	m:SetFrameStrata("FULLSCREEN_DIALOG")
	m:SetFrameLevel(((frame and frame:GetFrameLevel()) or 600) + 150)
	m:SetScript("OnMouseWheel", function() end)
	m:Hide()
	confirmModal = m
	return m
end

local function HideConfirm()
	if confirmFrame then confirmFrame:Hide() end
	if confirmModal then confirmModal:Hide() end
end

local function EnsureConfirm()
	if confirmFrame then return confirmFrame end
	local f = CreateFrame("Frame", "BDPickerConfirm", frame)

	f._noSync = true
	f:SetWidth(400)
	f:SetHeight(150)
	f:SetPoint("CENTER", frame, "CENTER", 0, 30)
	f:EnableMouse(true)
	Skin(f)
	f:SetBackdropColor(0.02, 0.02, 0.03, 1)
	f:SetBackdropBorderColor(0.9, 0.78, 0.3, 1)

	f.text = f:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(f.text, 12)
	f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
	f.text:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 58)
	f.text:SetJustifyH("LEFT")
	f.text:SetJustifyV("TOP")
	f.text:SetTextColor(1, 1, 1)
	f.text:SetText("")

	local function mkBtn(label, w, isYes)
		local b = CreateFrame("Button", nil, f)
		b._noSync = true
		b:SetWidth(w)
		b:SetHeight(26)
		Skin(b)
		if isYes then
			b:SetBackdropColor(0.32, 0.24, 0.08, 1)
			b:SetBackdropBorderColor(0.95, 0.80, 0.25, 1)
		else
			b:SetBackdropColor(0.14, 0.14, 0.16, 1)
			b:SetBackdropBorderColor(0.55, 0.55, 0.55, 1)
		end

		b:SetFrameLevel(f:GetFrameLevel() + 30)
		b.text = b:CreateFontString(nil, "OVERLAY")
		P.ApplyFont(b.text, 12)
		b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.text:SetText(label)
		b.text:SetTextColor(1, 1, 1)
		b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 0.85, 0.2, 1) end)
		b:SetScript("OnLeave", function(self)
			if isYes then
				self:SetBackdropBorderColor(0.95, 0.80, 0.25, 1)
			else
				self:SetBackdropBorderColor(0.55, 0.55, 0.55, 1)
			end
		end)
		return b
	end

	local no = mkBtn("取消", 80, false)
	no:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
	no:SetScript("OnClick", function()
		HideConfirm()
		if f._onNo then f._onNo() end
	end)
	local yes = mkBtn("一起删掉", 130, true)
	yes:SetPoint("BOTTOMRIGHT", no, "BOTTOMLEFT", -10, 0)
	yes:SetScript("OnClick", function()
		HideConfirm()
		if f._onYes then f._onYes() end
	end)
	local alt = mkBtn("独立导入", 130, false)
	alt:SetPoint("BOTTOMRIGHT", yes, "BOTTOMLEFT", -10, 0)
	alt:SetScript("OnClick", function()
		HideConfirm()
		if f._onAlt then f._onAlt() end
	end)
	alt:Hide()
	f.btnNo, f.btnYes, f.btnAlt = no, yes, alt

	f:Hide()
	confirmFrame = f
	return f
end

function S.Confirm(text, onYes, onNo, opts)
	opts = opts or {}
	local f = EnsureConfirm()
	f._onYes, f._onNo, f._onAlt = onYes, onNo, opts.onAlt
	local m = EnsureConfirmModal()
	local level = tonumber(opts.level) or 700
	if m then
		m:SetFrameLevel(level - 1)
		m:Show()
	end

	f:SetFrameStrata("TOOLTIP")
	f:SetFrameLevel(level)
	if f.Raise then pcall(function() f:Raise() end) end
	f.btnNo:SetText(opts.noText or "取消")
	f.btnYes:SetText(opts.yesText or "一起删掉")
	if opts.altText then
		f.btnAlt:SetText(opts.altText)
		f.btnAlt:Show()
	else
		f.btnAlt:Hide()
	end
	f.text:SetText(tostring(text or ""))
	f:Show()
	if PlaySound then pcall(PlaySound, "ig_mainmenu_button_click") end
end

function S.CloseConfirm()
	HideConfirm()
end

function S.ConfirmState()
	if not confirmFrame then return false, nil, nil, false end
	local modalOn = (confirmModal and confirmModal:IsShown()) and true or false
	return confirmFrame:IsShown() and true or false, confirmFrame._onYes, confirmFrame._onNo, modalOn
end

local function BuildCapsPanel()
	if capsFrame then return capsFrame end
	capsFrame = CreateFrame("Frame", "BDPickerCaps", frame)
	capsFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", RIGHT_X, -440)
	capsFrame:SetWidth(RIGHT_W)
	capsFrame:SetHeight(216)
	Skin(capsFrame)
	capsFrame:SetBackdropColor(0, 0, 0, 0.55)
	capsFrame:Hide()

	capsTitle = capsFrame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(capsTitle, 12, "OUTLINE")
	capsTitle:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", 12, -8)
	capsTitle:SetWidth(RIGHT_W - 24)
	capsTitle:SetJustifyH("LEFT")
	capsTitle:SetText("目标上限")

capsTip = capsFrame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(capsTip, 9)
	capsTip:SetPoint("TOPRIGHT", capsFrame, "TOPRIGHT", -12, -10)
	capsTip:SetWidth(360)
	capsTip:SetJustifyH("RIGHT")
	capsTip:SetText("|cff888888留空 = 不限制；等级按「选完后的新等级」算|r")

	capsBoxes = {}
	capsSlots = {}

	local MAX_SLOTS = math.max(#P.CAP_FIELDS, #P.ITEM_CAP_FIELDS)
	for i = 1, MAX_SLOTS do
		local lbl = capsFrame:CreateFontString(nil, "OVERLAY")
		P.ApplyFont(lbl, 10)
		lbl:SetWidth(84)
		lbl:SetJustifyH("RIGHT")
		lbl:Hide()

		local eb = CreateFrame("EditBox", nil, capsFrame)
		eb:SetWidth(62)
		eb:SetHeight(18)
		eb:SetAutoFocus(false)
		pcall(function() eb:SetNumeric(true) end)
		P.ApplyFont(eb, 10)
		eb:SetTextInsets(4, 4, 0, 0)
		Skin(eb)
		eb:SetBackdropColor(0, 0, 0, 0.6)
		eb._key = nil
		eb:SetScript("OnEnterPressed", function()
			S.SaveCaps()
			eb:ClearFocus()
		end)
		eb:SetScript("OnEscapePressed", function() eb:ClearFocus() end)
		eb:SetScript("OnEnter", function(self)
			local f = self._field
			if not f then return end
			P.TipShow(self, { { f.label .. (f.unit ~= "" and ("（" .. f.unit .. "）") or ""), 1, 1, 1 },
				{ "留空 = 这一项不限制", 0.75, 0.75, 0.75 },
				{ (capsCat == "spell") and "填了就到达后不再要这个技能（等级按选完后的新等级判断）"
					or "填了就到达后不再要这件物品：有对应人物属性的项按人物当前属性判，其余按卡面数值判",
					0.75, 0.75, 0.75 } })
		end)
		eb:SetScript("OnLeave", function() P.TipHide() end)
		eb:Hide()
		capsBoxes[i] = eb
		capsSlots[i] = { lbl = lbl, eb = eb }
	end

	LayoutCaps = function(fields, included)
		local shown = 0
		local total = 0
		for i, f in ipairs(fields or {}) do
			local slot = capsSlots[i]
			if slot then
				total = i
				slot.f = f
				if included == nil or included[f.k] then
					local col, rw = shown % 4, math.floor(shown / 4)
					local x, y = 12 + col * 162, -36 - rw * 26
					slot.lbl:SetText(f.label)
					slot.lbl:ClearAllPoints()
					slot.lbl:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", x, y)
					slot.eb._key, slot.eb._field = f.k, f
					local v = capsName and P.CapOf(capsName, f.k)
					slot.eb:SetText(v and tostring(v) or "")
					slot.eb:ClearAllPoints()
					slot.eb:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", x + 88, y + 1)
					slot.lbl:Show()
					slot.eb:Show()
					shown = shown + 1
				else
					slot.lbl:Hide()
					slot.eb:Hide()
					slot.eb._key, slot.eb._field = nil, nil
				end
			end
		end
		for i = total + 1, #(capsSlots or {}) do
			local slot = capsSlots[i]
			slot.f = nil
			slot.lbl:Hide()
			slot.eb:Hide()
			slot.eb._key, slot.eb._field = nil, nil
		end
		local rows = math.max(1, math.ceil(math.max(shown, 1) / 4))

		capsFrame:SetHeight(math.max(216, rows * 26 + 112))
		if capsNote then
			capsNote:ClearAllPoints()
			capsNote:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", 12, -36 - rows * 26 - 6)
		end
		if capBanish then
			capBanish:ClearAllPoints()
			capBanish:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", 12, -36 - rows * 26 - 30)
		end
	end
	S.LayoutCaps = LayoutCaps

	capsNote = capsFrame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(capsNote, 10)
	capsNote:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", 12, -114)
	capsNote:SetWidth(RIGHT_W - 24)
	capsNote:SetJustifyH("LEFT")
	capsNote:SetText("")

	capBanish = CreateFrame("Button", nil, capsFrame)
	capBanish:SetWidth(18)
	capBanish:SetHeight(18)
	capBanish:SetPoint("TOPLEFT", capsFrame, "TOPLEFT", 12, -88)
	capBanish.bg = capBanish:CreateTexture(nil, "BACKGROUND")
	capBanish.bg:SetAllPoints(capBanish)
	capBanish.bg:SetTexture(1, 1, 1, 0.12)
	capBanish.mark = capBanish:CreateTexture(nil, "ARTWORK")
	capBanish.mark:SetPoint("TOPLEFT", capBanish, "TOPLEFT", 3, -3)
	capBanish.mark:SetPoint("BOTTOMRIGHT", capBanish, "BOTTOMRIGHT", -3, 3)
	capBanish.mark:SetTexture(0.2, 1, 0.2, 0.9)
	capBanish.label = capsFrame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(capBanish.label, 10)
	capBanish.label:SetPoint("LEFT", capBanish, "RIGHT", 5, 0)
	capBanish.label:SetJustifyH("LEFT")
	capBanish.label:SetText("|cff555555自动放逐（先填上限）|r")
	capBanish:SetScript("OnClick", function()
		if not capsName then
			P.Print("先在左下的目录或构筑里点一个技能或物品")
			return
		end
		if not P.CapBanish(capsName) and not P.HasCap(capsName) then
			P.Print("先给这个技能填至少一项上限并保存，自动放逐才能开")
			S.RefreshCapsState()
			return
		end
		local ok, err = P.SetCapBanish(capsName, not P.CapBanish(capsName))
		if not ok then P.Print(err or "没开成") end
		S.RefreshCapsState()
	end)
	capBanish:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "自动放逐", 1, 1, 1 },
			{ "到了这个技能的目标上限之后，再刷到它的卡、又没有更优选择，就自动放逐这张卡", 0.8, 0.8, 0.8 },
			{ "利用服务器给的放逐次数（卡片界面右下「放逐 N」），次数用完就不会放逐", 0.7, 0.7, 0.7 },
			{ "没填任何上限时不能勾（勾了也没意义：永远不会达到目标）", 0.7, 0.7, 0.7 },
		})
	end)
	capBanish:SetScript("OnLeave", function() P.TipHide() end)

	local save = MakeButton(capsFrame, 76, 20, "保存上限", function() S.SaveCaps() end)
	save:SetPoint("BOTTOMLEFT", capsFrame, "BOTTOMLEFT", 12, 10)
	local clear = MakeButton(capsFrame, 76, 20, "清空上限", function()
		if not capsName then P.Print("先点一个技能") return end
		BDPickerDB.caps[capsName] = nil
		for _, eb in ipairs(capsBoxes or {}) do eb:SetText("") end
		P.Print("已清空 " .. tostring(capsName) .. " 的目标")
		S.OpenCaps(capsCat, capsName)
		S.Refresh()
	end)
	clear:SetPoint("BOTTOMLEFT", capsFrame, "BOTTOMLEFT", 96, 10)
	local deselect = MakeButton(capsFrame, 88, 20, "取消选择", function()
		S.CloseCaps()
		S.Refresh()
	end)
	deselect:SetPoint("BOTTOMRIGHT", capsFrame, "BOTTOMRIGHT", -12, 10)
	return capsFrame
end

function S.Build()
	if frame then return end
	frame = CreateFrame("Frame", "BDPickerSettings", UIParent)
	frame:SetWidth(FRAME_W)
	frame:SetHeight(FRAME_H)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetFrameLevel(600)
	frame:EnableMouse(false)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	Skin(frame)
	frame:Hide()
	if AZS_SetOnTopOfScreens then AZS_SetOnTopOfScreens("BDPickerSettings", true) end
	if tinsert and UISpecialFrames then tinsert(UISpecialFrames, "BDPickerSettings") end

	S.ApplyScale()

	do
		local pos = BDPickerDB and BDPickerDB.winPos
		frame:ClearAllPoints()
		if pos and pos.point and pos.rel then
			frame:SetPoint(pos.point, UIParent, pos.rel, pos.x or 0, pos.y or 0)
		elseif pos and pos.point == "TOPLEFT" then

			frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos.x or 0, pos.y or 0)
		else

			frame:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
		end
	end

	titleBar = CreateFrame("Button", nil, frame)
	titleBar:SetWidth(FRAME_W - 32)
	titleBar:SetHeight(28)
	titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	titleBar:EnableMouse(true)
	titleBar:RegisterForDrag("LeftButton")
	titleBar:SetScript("OnDragStart", function(self)
		if not frame then return end
		self._moving = true
		frame:StartMoving()
	end)
	titleBar:SetScript("OnDragStop", function(self)
		if not frame then return end
		self._moving = nil
		frame:StopMovingOrSizing()
		if S.SavePos then S.SavePos() end
	end)
	titleBar:SetScript("OnMouseUp", function(self)
		if self._moving and frame then
			self._moving = nil
			frame:StopMovingOrSizing()
			if S.SavePos then S.SavePos() end
		end
	end)
	titleBar:SetScript("OnMouseDown", function(self)
		if frame and frame.SetMovable then frame:SetMovable(true) end
	end)

	local title = titleBar:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(title, 14, "OUTLINE")
	title:SetPoint("TOPLEFT", titleBar, "TOPLEFT", 14, -8)
	title:SetText("|cff00ff88BDPicker|r  设置   |cff888888v" .. (P.VERSION or "") .. "   By LeonLin|r")

	local moveHint = titleBar:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(moveHint, 10)
	moveHint:SetPoint("TOPRIGHT", titleBar, "TOPRIGHT", -40, -10)
	moveHint:SetJustifyH("RIGHT")
	moveHint:SetText("|cff8d8878拖标题栏移动 · 右下角拖动缩放|r")

	local accent = frame:CreateTexture(nil, "ARTWORK")
	accent:SetTexture(WARM[1], WARM[2], WARM[3], 0.85)
	accent:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -29)
	accent:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -29)
	accent:SetHeight(1)

	local close = MakeButton(frame, 22, 22, "X", function() ClosePopup(); frame:Hide() end)
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -4)

	local tabBar = frame:CreateTexture(nil, "BACKGROUND")
	tabBar:SetTexture(1, 1, 1, 0.05)
	tabBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -30)
	tabBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -30)
	tabBar:SetHeight(26)

	tabBuild = MakeButton(frame, 118, 26, "构筑方案", function() ClosePopup(); S.SetTab("build") end)
	tabBuild:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -30)
	tabAffix = MakeButton(frame, 118, 26, "功能开关", function() ClosePopup(); S.SetTab("affix") end)
	tabAffix:SetPoint("TOPLEFT", frame, "TOPLEFT", 126, -30)

	S.tabUnder = {}
	for i, b in ipairs({ tabBuild, tabAffix }) do
		local u = b:CreateTexture(nil, "OVERLAY")
		u:SetTexture(WARM[1], WARM[2], WARM[3], 1)
		u:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 1)
		u:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 1)
		u:SetHeight(2)
		u:Hide()
		S.tabUnder[i] = u
		b:SetScript("OnEnter", function(self) self:SetBackdropColor(0.3, 0.26, 0.12, 0.98) end)
		b:SetScript("OnLeave", function() S.Refresh() end)
	end

	local bdHead = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(bdHead, 11)
	bdHead:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -72)
	bdHead:SetWidth(LEFT_W)
	bdHead:SetJustifyH("LEFT")
	bdHead:SetText("构筑方案 |cff888888（双击名字可改名 · 先选方案再排优先级）|r")

	bdList = MakeScrollList(frame, LEFT_W, 126, ROW_H, function(row, data, idx)
		if not row.text then
			row.text = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.text, 11)
			row.text:SetPoint("LEFT", row, "LEFT", 8, 0)
			row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.text:SetJustifyH("LEFT")
			row.mark = row:CreateTexture(nil, "OVERLAY")
			row.mark:SetWidth(3)
			row.mark:SetHeight(ROW_H - 4)
			row.mark:SetPoint("LEFT", row, "LEFT", 1, 0)
			row.mark:SetTexture(0.3, 1, 0.3, 1)
			row.mark:Hide()
		end
		if row.nameBox and row.nameBox:IsShown() then
			row.nameBox:Hide()
			row.text:Show()
		end
		local real = bdMap[idx] or idx
		local cur = (BDPickerDB.buildIdx or 1) == real
		row.text:SetText((cur and "|cff44ff44" or "|cffcccccc") .. tostring(data.name) .. "|r")
		if cur then row.mark:Show() else row.mark:Hide() end
		row.bg:SetTexture(1, 1, 1, cur and 0.12 or 0.05)
		row:SetScript("OnClick", function(self)
			-- 选中任意方案后，撤销删除机会失效，按钮恢复为「删除」。
			S.buildUndo, S.buildDeleteArmed = nil, nil
			local now = GetTime()
			local dbl = (S.bdClickIdx == idx) and (now - (S.bdClickAt or 0) <= 0.5)
			S.bdClickIdx, S.bdClickAt = idx, (dbl and nil) or now
			if dbl and S.StartBuildRename then
				S.StartBuildRename(self, real)
				return
			end
			if P.SwitchBuild(real) then S.Refresh() end
		end)
		row:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.18)
			P.TipShow(self, {
				{ "构筑方案：" .. tostring(data.name), 1, 1, 1 },
				{ string.format("这套方案里有 %d 条优先级规则", #(data.rules or {})), 0.75, 0.75, 0.75 },
				{ "点击 = 切到这套方案来编辑；局内选卡会按当前方案判定", 0.75, 0.75, 0.75 },
				{ "双击名字 = 改名（回车确认，Esc 放弃）", 0.75, 0.75, 0.75 },
			})
		end)
		row:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, cur and 0.12 or 0.05)
			P.TipHide()
		end)
		row:Show()
	end)
	bdList.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -88)

	local newBtn = MakeButton(frame, 76, 20, "新建", function()
		S.buildUndo, S.buildDeleteArmed = nil, nil
		P.AddBuild()
		S.Refresh()
	end)
	newBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -218)
	local copyBtn = MakeButton(frame, 76, 20, "复制", function()
		S.buildUndo, S.buildDeleteArmed = nil, nil
		P.DuplicateBuild()
		S.Refresh()
	end)
	copyBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 86, -218)

	delBtn = MakeButton(frame, 76, 20, "删除", function()
		if S.buildUndo then
			if P.RestoreBuild(S.buildUndo) then
				S.buildUndo = nil
				P.Print("已撤销删除，构筑方案已恢复")
			else
				P.Print("撤销失败")
			end
			S.buildDeleteArmed = nil
			S.Refresh()
			return
		end

		if #bdItems <= 1 then
			S.buildDeleteArmed = nil
			P.Print("至少要留一个构筑方案，不能删除")
			S.Refresh()
			return
		end
		local target = tonumber(BDPickerDB.buildIdx) or 0
		if target < 1 or not P.Builds()[target] then
			P.Print("请先选中一个构筑方案")
			S.Refresh()
			return
		end
		if S.buildDeleteArmed ~= target then
			S.buildDeleteArmed = target
			P.Print("再点一次「确认删除」即可删除当前方案")
			S.Refresh()
			return
		end
		S.buildDeleteArmed = nil
		local undo = P.RemoveBuild(target, true)
		if undo then
			S.buildUndo = undo
			P.Print("已删除，当前未选中方案；点「撤销」可恢复")
		else
			P.Print("删除失败")
		end
		S.Refresh()
	end)
	delBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 172, -218)

	tabCats = {}
	for i, c in ipairs(P.CATS) do
		local b = MakeButton(frame, 55, 18, c.label, function()
			ClosePopup()
			if category ~= c.key then S.CloseCaps() end
			category = c.key
			S.Refresh()
		end)
		b:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + (i - 1) * 57, -244)
		tabCats[i] = b
	end

	searchBox = CreateFrame("EditBox", nil, frame)
	searchBox:SetWidth(140)
	searchBox:SetHeight(18)
	searchBox:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -268)
	searchBox:SetAutoFocus(false)
	P.ApplyFont(searchBox, 10)
	searchBox:SetTextInsets(6, 6, 0, 0)
	Skin(searchBox)
	searchBox:SetBackdropColor(0, 0, 0, 0.6)
	searchBox:SetText("")
	searchBox:SetScript("OnTextChanged", function(self) S.RefreshCatalog(self:GetText() or "") end)
	searchBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)

	classLabel = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(classLabel, 10)
	classLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 148, -269)
	classLabel:SetWidth(102)
	classLabel:SetJustifyH("LEFT")
	classLabel:SetText("")

	catalogList = MakeScrollList(frame, LEFT_W, 150, 22, function(row, data, idx)
		if not row.icon then
			row.icon = AttachIcon(row, 18)
			row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
			row.text = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.text, 10)
			row.text:SetPoint("LEFT", row, "LEFT", 28, 0)
			row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.text:SetJustifyH("LEFT")
		end
		row.icon:SetTexture(P.IconPath(data.icon))
		local st = P.StateOf(data.name, category)

		local tag = (st == "build") and "  |cff44ff44构筑|r" or ""
		row.text:SetText(string.format("|cff%s%s|r%s", data.hex or "ffffff", data.name, tag))
		row:SetScript("OnClick", function()
			ClosePopup()

			local inList = (P.StateOf(data.name, category) ~= nil)
			local nr = #P.RulesForName(P.RuleKind(category), data.name)
			if inList and nr > 0 then
				S.Confirm(string.format("「%s」要从构筑里移出了。\n优先级规则里还有 %d 条关于它——规则不能指向不在构筑里的东西，\n所以只能一起删掉，或者先不删（取消）。",
					tostring(data.name), nr),
					function()
						local k = P.RemoveRulesForName(P.RuleKind(category), data.name)
						P.ToggleRun(data.name, category)
						P.Print(string.format("已移出 %s，并删掉 %d 条对应规则", tostring(data.name), k))
						S.Refresh()
					end)
				return
			end
			P.ToggleRun(data.name, category)
			S.Refresh()
		end)
		row:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.16)
			local lines = {}
			table.insert(lines, { string.format("|cff%s%s|r", data.hex or "ffffff", data.name), 1, 1, 1 })
			if data.wild then
				table.insert(lines, { "|cffffcc00代表这一类里的任何一项|r", 1, 0.85, 0.25 })
				table.insert(lines, { "给它加优先级 = 一条对整类生效的通配规则；稀有度 / 词条 / 次数照样能收窄", 0.8, 0.8, 0.8 })
				table.insert(lines, { "它只代表「构筑里的名额」，不代替单个技能，所以不给它设目标上限", 0.75, 0.75, 0.75 })
			end
			if data.group then
				table.insert(lines, { data.group .. " · " .. P.CatLabel(category), 0.7, 0.7, 0.7 })
			end
			if category == "spell" then
				local pool = P.KnownPool(data.name)
				if pool then
					local names = {}
					for _, code in ipairs({ "d", "m", "a", "c", "k", "u", "t", "h", "b" }) do
						if pool[code] then table.insert(names, P.LINE_CN[code] or code) end
					end
					table.insert(lines, { "见过词条：" .. table.concat(names, " · "), 0.4, 0.9, 1 })
				else
					table.insert(lines, { "见过词条：还没有记录（打过一次这个技能的卡就会学习）", 0.6, 0.6, 0.6 })
				end
			end
			table.insert(lines, { st and "|cffff8888再点一次 = 从构筑里清空（列表里消失）|r"
				or "|cff88ff88点一下 = 加进构筑（下面列表里出现）|r" })
			if category == "spell" then pcall(P.WithSpellFacts, lines, data.name) end
			P.TipShow(self, lines)
		end)
		row:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, 0.05)
			P.TipHide()
		end)
		row:Show()
	end)
	catalogList.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -288)

	buildHeader = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(buildHeader, 11)
	buildHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -444)
	buildHeader:SetWidth(LEFT_W)
	buildHeader:SetJustifyH("LEFT")
	buildHeader:SetText("构筑 · 技能")

	buildList = MakeScrollList(frame, LEFT_W, 196, ROW_H, function(row, data, idx)
		if not row.icon then
			row.icon = AttachIcon(row, 18)
			row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
			row.text = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.text, 10)
			row.text:SetPoint("LEFT", row, "LEFT", 28, 0)
			row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.text:SetJustifyH("LEFT")
			row.mark = row:CreateTexture(nil, "OVERLAY")
			row.mark:SetWidth(3)
			row.mark:SetHeight(ROW_H - 4)
			row.mark:SetPoint("LEFT", row, "LEFT", 1, 0)
			row.mark:SetTexture(1, 0.35, 0.3, 1)
			row.mark:Hide()

		end
		row.icon:SetTexture(P.IconPath(data.icon or P.IconFor(P.RuleKind(category), data.name)))
		local cap =P.CapSummary(data.name)
		local hasCap = cap ~= "" and cap ~= "不限"
		local hot = S.selected and S.selected.name == data.name and S.selected.cat == category
		local hasRule = false
		local rid = (category == "spell") and ("spell:" .. tostring(data.name))
			or ("item:" .. tostring(data.id or P.CanonId(data.name)))
		for _, r in ipairs(BDPickerDB.rules or {}) do
			if P.RuleId(r) == rid then hasRule = true; break end
		end
		local dim = "ffffe0a0"
		row.text:SetText(string.format("|c%s%s|r%s%s%s", dim, tostring(data.label or data.name),
			data.rank and string.format(" |cff888888Lv%d|r", data.rank) or "",
hasCap and ("  |cff66ccff" .. cap .. "|r") or "",
			hasRule and "  |cff88ff88已入规则|r" or ""))
		if hot then row.mark:Show() else row.mark:Hide() end
		row._hot = hot

		local dragging = (S.drag and S.drag.name == data.name)
		row.bg:SetTexture(1, 1, 1, (dragging and 0.30) or (hot and 0.16 or 0.05))
		row:SetScript("OnClick", function()
			ClosePopup()
			if S._suppressSelect then S._suppressSelect = nil; return end
			S.Select(category, data.name)
		end)

		row:SetScript("OnMouseDown", function()
			if data.state ~= "build" then return end
			S._suppressSelect = nil
			S.StartBuildDrag(category, data.name)
		end)

		row:SetScript("OnMouseUp", function()
			if S.drag and S.drag.name == data.name then S.FinishBuildDrag(true) end
		end)
		row:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.2)
			local lines = {
				{ tostring(data.label or data.name) .. (data.rank and ("  当前 " .. data.rank .. " 级") or ""), 1, 1, 1 },
			}
do
		table.insert(lines, { "目标：" .. ((hasCap and cap) or "未设置（等于不限制）"), 0.5, 0.85, 1 })
			end
			table.insert(lines, { hasRule and "这条已经在优先级规则里了" or "点行本身 = 选中它，再去右上点「加入优先级」",
				0.75, 0.75, 0.75 })
			table.insert(lines, { "长按这一行 0.3 秒再拖：拖到右边优先级列表 = 直接加规则；拖到本列表别处 = 调整构筑顺序", 0.6, 0.8, 0.9 })
			if category == "spell" then pcall(P.WithSpellFacts, lines, data.name) end
			P.TipShow(self, lines)
		end)
		row:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, (hot and 0.16 or 0.05))
			P.TipHide()
		end)
		row:Show()
	end)
	buildList.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, -460)

	local expBtn = MakeButton(frame, 118, 20, "导出构筑", function() S.BuildIOOpen("export") end)
	expBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LEFT_X, 14)
	local impBtn = MakeButton(frame, 118, 20, "导入构筑", function() S.BuildIOOpen("import") end)
	impBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LEFT_X + 132, 14)
	S.exportBtn, S.importBtn = expBtn, impBtn

	local biFrame

	local function HideBI()
		if biFrame then biFrame:Hide() end
	end

	BDPickerDB.biCats = BDPickerDB.biCats or { spell = true, ring = true, trinket = true, amulet = true }
	S.biCats = BDPickerDB.biCats

	local function CatOn(cat)
		local c = BDPickerDB.biCats
		if type(c) ~= "table" then return true end
		return c[cat] ~= false
	end

	local function SyncChecks()
		local f = biFrame
		if not f then return end
		for cat, b in pairs(f.checks or {}) do
			local on = CatOn(cat)
			b.text:SetText((on and "|cff44ff44[√]|r " or "|cff888888[×]|r ") .. P.CatLabel(cat))
		end
	end

	local function BiFrame()
		if biFrame then return biFrame end
		local f = CreateFrame("Frame", "BDPickerBuildIO", frame or UIParent)
		f._noSync = true
		f:SetWidth(560)
		f:SetHeight(124)
		f:SetPoint("CENTER", frame or UIParent, "CENTER", 0, 20)
		f:EnableMouse(true)
		Skin(f)
		f:SetBackdropColor(0.02, 0.02, 0.03, 1)
		f:SetBackdropBorderColor(0.9, 0.78, 0.3, 1)

		f.title = f:CreateFontString(nil, "OVERLAY")
		P.ApplyFont(f.title, 13, "OUTLINE")
		f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -12)
		f.title:SetText("")

		f.box = CreateFrame("EditBox", nil, f)
		f.box:SetWidth(528)
		f.box:SetHeight(24)
		f.box:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -32)
		f.box:SetAutoFocus(false)
		pcall(function() f.box:SetMaxLetters(6000) end)
		P.ApplyFont(f.box, 10)
		f.box:SetTextInsets(5, 5, 0, 0)
		f.box.bg = f.box:CreateTexture(nil, "BACKGROUND")
		f.box.bg:SetAllPoints(f.box)
		f.box.bg:SetTexture(0, 0, 0, 0.7)
		f.box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); HideBI() end)

		f.checks = {}
		local cw = 122
		for i, cat in ipairs(P.EXPORT_CATS) do
			local b = MakeButton(f, cw, 18, P.CatLabel(cat), function()
				if type(BDPickerDB.biCats) ~= "table" then
					BDPickerDB.biCats = { spell = true, ring = true, trinket = true, amulet = true }
				end
				BDPickerDB.biCats[cat] = not CatOn(cat)
				SyncChecks()
			end)
			b:SetPoint("TOPLEFT", f, "TOPLEFT", 16 + (i - 1) * (cw + 4), -60)
			f.checks[cat] = b
		end

		f.btnImp = MakeButton(f, 88, 20, "导入", function() S.ApplyImport("build") end)
		f.btnImp:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 12)

		f.btnC = MakeButton(f, 80, 20, "关闭", function() HideBI() end)
		f.btnC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -108, 12)

		f:Hide()
		biFrame = f
		S.biFrame = f
		return f
	end

	local function FillIOText(f, mode, text)
		if mode == "export" then
			local cur = P.CurrentBuild()
			f:SetHeight(124)
			f.title:SetText(string.format("导出构筑 · |cffffffff%s|r", tostring(cur and cur.name or "?")))
			f.box:SetText(text or "")
			for _, b in pairs(f.checks or {}) do b:Hide() end
			f.btnImp:Hide()
		else
			f:SetHeight(164)
			f.title:SetText("导入构筑")
			f.box:SetText("")
			for _, b in pairs(f.checks or {}) do b:Show() end
			SyncChecks()
			f.btnImp:Show()
		end
	end

	function S.BuildIOOpen(mode)
		local text
		if mode == "export" then
			local err
			text, err = P.ExportBuildText()
			if not text then
				P.Print("导出失败：" .. tostring(err or "没有选中的构筑"))
				return
			end
		end
		local ok, err2 = pcall(function()
			local f = BiFrame()
			FillIOText(f, mode, text)
			f:SetFrameStrata("FULLSCREEN_DIALOG")
			f:SetFrameLevel(((frame and frame:GetFrameLevel()) or 600) + 160)
			local lv = f:GetFrameLevel()
			local children = { f.btnImp, f.btnC, f.box }
			for _, b in pairs(f.checks or {}) do children[#children + 1] = b end
			for _, b in ipairs(children) do
				if b and b.SetFrameLevel then pcall(function() b:SetFrameLevel(lv + 8) end) end
			end
			if f.Raise then pcall(function() f:Raise() end) end
			f:EnableMouse(true)
			f:Show()
			if f.box.SetFocus then pcall(function() f.box:SetFocus() end) end
			if mode == "export" then pcall(function() f.box:HighlightText() end) end
		end)
		if not ok then
			P.Print("窗口打开失败：" .. tostring(err2))
			if text then
				P.Print("构筑串如下（请整行复制）：")
				local i2 = 1
				while i2 <= #text do
					P.Print(string.sub(text, i2, i2 + 249))
					i2 = i2 + 250
				end
			end
			return
		end
		if mode == "export" then
			P.Print(string.format("已生成构筑串（%d 个字符），Ctrl+C 即可", #text))
		end
	end

	function S.ApplyImport(mode)
		local f = biFrame
		local text = f and f.box:GetText() or ""
		local data, err = P.DecodeBuildText(text)
		if not data then
			P.Print("导入失败：" .. tostring(err or "未知原因"))
			return
		end
		local cats = {}
		for _, cat in ipairs(P.EXPORT_CATS) do cats[cat] = CatOn(cat) end

		local function DoImport(importMode)
			local ok, res = P.ImportBuildData(data, importMode, { cats = cats })
			if not ok then
				P.Print("导入失败：" .. tostring(res or "未知原因"))
				return
			end
			if type(res) ~= "table" then res = { added = res } end
			if res.classBad then
				P.Print(string.format("这个构筑的技能属于「%s」，不是当前职业：技能和技能规则都没导进去（无法导入），只导了物品",
					tostring(res.clsName or "其他职业")))
			end
			if (res.skippedSpell or 0) > 0 and not res.classBad then
				P.Print(string.format("有 %d 个技能不属于当前职业，已跳过（无法导入）", res.skippedSpell))
			end
			if (res.skippedRules or 0) > 0 then
				P.Print(string.format("有 %d 条规则因为类别没勾选或职业不符被跳过", res.skippedRules))
			end
			if importMode == "build" then
				P.Print(string.format("已独立导入构筑「%s」，追加到构筑列表最后（没有切过去，需要时点它一下）", tostring(res.name)))
			elseif importMode == "merge" then
				P.Print(string.format("已把勾选的 %d 项构筑内容、%d 条优先级规则追加到当前方案末尾",
					res.added or 0, res.rulesAdded or 0))
			else
				P.Print(string.format("已把 %d 项技能/物品并进当前构筑的末尾", res.added or 0))
			end
			HideBI()
			if S.Refresh then S.Refresh() end
			if S.RefreshBuilds then S.RefreshBuilds() end
			if S.RefreshRun then S.RefreshRun() end
			if S.RefreshRules then S.RefreshRules() end
		end

		if mode == "build" then
			if not P.CurrentBuild() then
				P.Print("当前未选中方案，已按「独立导入」处理")
				DoImport("build")
				return
			end
			local lvl = ((biFrame and biFrame:GetFrameLevel()) or 600) + 40
			S.Confirm("导入构筑字符串：\n"
				.. "「合并到当前方案」= 只把勾选的内容追加到当前方案最后；\n"
				.. "「独立导入新方案」= 用导入内容新建一个独立方案。",
				function() DoImport("merge") end,
				function() end,
				{
					yesText = "合并到当前方案",
					noText = "取消",
					altText = "独立导入新方案",
					onAlt = function() DoImport("build") end,
					level = lvl,
				})
			return
		end
		DoImport(mode)
	end


	local rhead = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(rhead, 12, "OUTLINE")
	rhead:SetPoint("TOPLEFT", frame, "TOPLEFT", RIGHT_X, -72)
	rhead:SetWidth(RIGHT_W)
	rhead:SetJustifyH("LEFT")
	rhead:SetText("优先级规则")
	S.ruleHead = rhead

	local rhint = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(rhint, 10)
	rhint:SetPoint("TOPLEFT", frame, "TOPLEFT", RIGHT_X, -92)
	rhint:SetWidth(RIGHT_W)
	rhint:SetHeight(24)
	rhint:SetJustifyH("LEFT")
rhint:SetText("|cff888888从上到下 = 优先高→低，第一条命中的生效；技能规则与物品规则分开排、互不影响；点蓝格 = 稀有度，点橙格 = 词条，按住某一行 0.3 秒就能拖着重排优先级（↑↓ 也行），× 删除；左栏「构筑」里长按 0.3 秒，可直接拖进这个列表当规则|r")

local dragWatch

local function RectHit(f)
	if not f or not GetCursorPosition then return false end
	local ok, cx, cy = pcall(GetCursorPosition)
	if not ok or type(cx) ~= "number" then return false end
	local okL, l = pcall(function() return f:GetLeft() end)
	if not okL or type(l) ~= "number" then return false end
	local okR, r = pcall(function() return f:GetRight() end)
	local okT, t = pcall(function() return f:GetTop() end)
	local okB, b = pcall(function() return f:GetBottom() end)
	if not (okR and okT and okB) then return false end
	if type(r) ~= "number" or type(t) ~= "number" or type(b) ~= "number" then return false end
	local fs = 1
	local oks, sv = pcall(function() return f:GetEffectiveScale() end)
	if oks and type(sv) == "number" and sv > 0 then fs = sv end
	local us = 1
	if UIParent then
		local oku, uv = pcall(function() return UIParent:GetEffectiveScale() end)
		if oku and type(uv) == "number" and uv > 0 then us = uv end
	end
	local x, y = cx * (us / fs), cy * (us / fs)
	return x >= l and x <= r and y <= t and y >= b
end

local function ChainHit(f)
	if not f or not GetMouseFocus then return false end
	local ok, mf = pcall(GetMouseFocus)
	if not ok or not mf then return false end
	local guard = 0
	while mf and guard < 16 do
		if mf == f then return true end
		local okp, par = pcall(function() return mf:GetParent() end)
		if not okp then break end
		mf = par
		guard = guard + 1
	end
	return false
end

local function FrameHit(f)
	if not f then return false end
	if ChainHit(f) then return true end
	if MouseIsOver then
		local ok, v = pcall(MouseIsOver, f)
		if ok and v then return true end
	end
	return RectHit(f)
end

local function RulesDropTarget()
	if not ruleList then return nil end
	local now = (GetTime and GetTime() or 0)
	local hov = S.ruleHover
	if hov and hov.idx and (now - (hov.at or 0)) < 0.8 then
		for _, it in ipairs(ruleList.items or {}) do
			if it and it.idx == hov.idx then return it.idx, true end
		end
	end
	local rows = ruleList.rows
	local firstIdx = math.floor((ruleList.offset or 0) / ROW_H) + 1
	for i, r in ipairs(rows or {}) do
		if r:IsShown() then
			local view = ruleList.items[firstIdx + i - 1]
			if view and FrameHit(r) then return view.idx, true end
		end
	end
	local lf = ruleList.scroll
	if lf and FrameHit(lf) then return nil, true end
	return nil, false
end

local function DoDrop(d)
	if not d then return false end
	local beforeIdx, over = RulesDropTarget()
	if not over then return false end
	d.done = true
	S._suppressSelect = true
	local kind = P.RuleKind(d.cat)
	local ok2, how = P.InsertRuleAt(kind, d.name, beforeIdx)
	if ok2 then
		P.Print(string.format("已把 %s 加入优先级规则（%s）", tostring(d.name),
			(how == "moved" and "挪到落点") or (how == "same" and "本来就在这一条上") or "插到落点"))
		if P.Rescore then pcall(P.Rescore) end
		if S.RefreshBuilds then S.RefreshBuilds() end
		if S.RefreshRules then S.RefreshRules() end
	else
		P.Print("没加上：" .. tostring(how or "未知原因"))
	end
	return true
end

local function EnsureDragHint()
	if S.dragHint or not frame then return S.dragHint end
	local h = CreateFrame("Frame", nil, frame)
	h._noSync = true
	h:SetPoint("TOP", frame, "TOP", 0, -34)
	h:SetWidth(420)
	h:SetHeight(20)
	h:SetFrameLevel((frame:GetFrameLevel() or 600) + 30)
	h:EnableMouse(false)
	h.bg = h:CreateTexture(nil, "BACKGROUND")
	h.bg:SetAllPoints(h)
	h.bg:SetTexture(0.35, 0.26, 0.05, 0.95)
	h.text = h:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(h.text, 11, "OUTLINE")
	h.text:SetPoint("CENTER", h, "CENTER", 0, 0)
	h.text:SetText("|cffffe0a0已起拖：拖到右侧「优先级规则」列表松手 = 加入规则|r")
	h:Hide()
	S.dragHint = h
	return h
end

function S.FinishBuildDrag(drop)
	local d = S.drag
	S.drag = nil
	if dragWatch then dragWatch:Hide() end
	if S.dragHint then S.dragHint:Hide() end
	if d and drop and d.active and not d.done then DoDrop(d) end
	if S.RefreshBuilds then S.RefreshBuilds() end
end

function S.BuildDragTick(d)
	if not d then return end

	local now = (GetTime and GetTime() or 0)
	if not d.active then
		if now - (d.at or 0) < 0.3 then return end
		d.active = true
		if P.TipHide then pcall(P.TipHide) end
		if P.Log then pcall(P.Log, "长按生效，开始拖拽 %s（%s）", tostring(d.name), tostring(d.cat)) end
		local h = EnsureDragHint()
		if h then h:Show() end
		if S.RefreshBuilds then S.RefreshBuilds() end
	end

	local beforeIdx, over = RulesDropTarget()
	d.overIdx = beforeIdx
	d.over = over
	if S.dragHint and S.dragHint.text then
		if over then
			local n
			for i, it in ipairs(ruleList.items or {}) do
				if beforeIdx and it and it.idx == beforeIdx then n = i end
			end
			if n then
				S.dragHint.text:SetText(string.format("|cffaaffaa已对准第 %d 条：松手就插到它前面|r", n))
			else
				S.dragHint.text:SetText("|cffaaffaa已对准优先级列表：松手追加到末尾|r")
			end
		else
			S.dragHint.text:SetText("|cffffe0a0已起拖：把光标移到右侧「优先级规则」列表再松手|r")
		end
	end

	if not d.done and buildList then
		local rows, firstIdx = buildList.rows, math.floor(buildList.offset / ROW_H) + 1
		for i, r in ipairs(rows) do
			if r:IsShown() then
				if FrameHit(r) then
					local idx = firstIdx + i - 1
					local target = buildList.items[idx]
					if target and target.name and target.state == "build" and
						target.name ~= d.name then
						if P.MoveFocus(d.cat, d.name, target.name) then
							S.RefreshBuilds()
						end
					end
					break
				end
			end
		end
	end

	if IsMouseButtonDown then
		local ok, v = pcall(IsMouseButtonDown, "LeftButton")
		if ok and type(v) == "boolean" and v == false then
			S.FinishBuildDrag(true)
			return
		end
	elseif now - (d.at or 0) > 20 then
		S.FinishBuildDrag(false)
	end

	if now - (d.at or 0) > 30 then S.FinishBuildDrag(false) end
end

S._BuildDragTick = function() return S.BuildDragTick(S.drag) end
S._FinishBuildDrag = S.FinishBuildDrag

function S.StartBuildDrag(cat, name)
	if not name then return end

	if P.StateOf(name, cat) ~= "build" then return end

	S.drag = { cat = cat, name = name, at = (GetTime and GetTime() or 0), active = false, done = false }

	if not dragWatch then
		dragWatch = CreateFrame("Frame")
		dragWatch._noSync = true
		dragWatch:SetScript("OnUpdate", function()
			if not S.drag then dragWatch:Hide(); return end
			S.BuildDragTick(S.drag)
		end)
	end
	dragWatch:Show()
end

function S.EndBuildDrag()
	S.FinishBuildDrag(true)
end

local ruleDragWatch

function S.StartRuleDrag(fromIdx)
	if not fromIdx then return end
	if S.ruleDrag then return end
	S.ruleDrag = { idx = fromIdx, at = (GetTime and GetTime() or 0), active = false }
	if not ruleDragWatch then
		ruleDragWatch = CreateFrame("Frame")
		ruleDragWatch._noSync = true
		ruleDragWatch:SetScript("OnUpdate", function()
			local d = S.ruleDrag
			if not d then ruleDragWatch:Hide(); return end
			local down = true
			if IsMouseButtonDown then
				local ok, v = pcall(IsMouseButtonDown, "LeftButton")
				down = (ok and v) and true or false
			end
			if not down then
				if d.active then S.EndRuleDrag() else S.ruleDrag = nil; ruleDragWatch:Hide() end
				return
			end
			local now = (GetTime and GetTime() or 0)
			if not d.active then
				if now - (d.at or 0) < 0.3 then return end
				d.active = true
				if P.TipHide then pcall(P.TipHide) end
				if S.RefreshRules then S.RefreshRules() end
			end
			if not ruleList or not MouseIsOver then return end
			local rows = ruleList.rows
			local firstIdx = math.floor((ruleList.offset or 0) / ROW_H) + 1
			for i, r in ipairs(rows) do
				if r:IsShown() then
					local ok, hover = pcall(MouseIsOver, r)
					if ok and hover then
						local view = ruleList.items[firstIdx + i - 1]
						if view and view.idx and view.idx ~= d.idx then
							if P.MoveRuleTo(d.idx, view.idx) then
								d.idx = view.idx
								if P.Rescore then pcall(P.Rescore) end
								if S.RefreshRules then S.RefreshRules() end
							end
						end
						break
					end
				end
			end
		end)
	end
	ruleDragWatch:Show()
end

function S.EndRuleDrag()
	local was = S.ruleDrag and S.ruleDrag.active
	S.ruleDrag = nil
	if ruleDragWatch then ruleDragWatch:Hide() end
	if was then
		if S.RefreshRules then S.RefreshRules() end
		if P.OnDBChanged then pcall(P.OnDBChanged) end
	end
end

	S.selAddBtn = MakeButton(frame, 236, 20, "加入优先级", function()
		local kind, name = S.selAddBtn._kind, S.selAddBtn._name
		if not name then return end
		local ok, msg = P.AddRule(kind, name)
		if ok then
			P.Print(string.format("已把 %s 加入优先级规则", tostring(name)))
			S.Refresh()
		else
			P.Print("没加上：" .. tostring(msg or "未知原因"))
		end
	end)
	S.selAddBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -14, -70)
	S.selAddBtn:Hide()
	S.selAddBtn:SetScript("OnEnter", function(self)
		self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
		P.TipShow(self, {
			{ "加入优先级", 1, 1, 1 },
			{ "把左下「构筑」里选中的那一条加成一条优先级规则（默认 任意稀有度 / 不限词条）", 0.8, 0.8, 0.8 },
			{ "加完在下面列表里调稀有度、词条和先后顺序", 0.75, 0.75, 0.75 },
		})
	end)
	S.selAddBtn:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1)
		P.TipHide()
	end)

ruleList = MakeScrollList(frame, RIGHT_W, 296, ROW_H, function(row, data, idx)

	local rule = (type(data) == "table" and data.rule) or data
	local ridx = (type(data) == "table" and data.idx) or idx
		if not row.num then
			row.num = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.num, 11)
			row.num:SetPoint("LEFT", row, "LEFT", 4, 0)
			row.num:SetWidth(18)

			row.icon = AttachIcon(row, 16)
			row.icon:SetPoint("LEFT", row, "LEFT", 22, 0)

			row.kind = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.kind, 10)
			row.kind:SetPoint("LEFT", row, "LEFT", 42, 0)
			row.kind:SetWidth(60)

			row.name = row:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.name, 11)
			row.name:SetPoint("LEFT", row, "LEFT", 104, 0)
			row.name:SetWidth(120)
			row.name:SetJustifyH("LEFT")

			row.rarityBtn = MakeButton(row, 62, 18, "不限", function() end)
			row.rarityBtn:SetPoint("LEFT", row, "LEFT", 228, 0)

			row.affixBtn = MakeButton(row, 90, 18, "不限", function() end)
			row.affixBtn:SetPoint("LEFT", row, "LEFT", 294, 0)

			row.up = MakeButton(row, 20, 18, "↑", function() end)
			row.up:SetPoint("LEFT", row, "LEFT", 390, 0)
			row.down = MakeButton(row, 20, 18, "↓", function() end)
			row.down:SetPoint("LEFT", row, "LEFT", 412, 0)
			row.del = MakeButton(row, 20, 18, "×", function() end)
			row.del:SetPoint("LEFT", row, "LEFT", 434, 0)

			row.picksBtn = MakeButton(row, 46, 18, "∞", function() end)
			row.picksBtn:SetPoint("LEFT", row, "LEFT", 464, 0)

			row.copyBtn = MakeButton(row, 44, 18, "复制", function() end)
			row.copyBtn:SetPoint("LEFT", row, "LEFT", 514, 0)

			row.lastChk = CreateFrame("Button", nil, row)
			row.lastChk:SetWidth(16)
			row.lastChk:SetHeight(16)
			row.lastChk:SetPoint("LEFT", row, "LEFT", 566, 0)
			row.lastChk.bg = row.lastChk:CreateTexture(nil, "BACKGROUND")
			row.lastChk.bg:SetAllPoints(row.lastChk)
			row.lastChk.bg:SetTexture(1, 1, 1, 0.12)
			row.lastChk.mark = row.lastChk:CreateTexture(nil, "ARTWORK")
			row.lastChk.mark:SetPoint("TOPLEFT", row.lastChk, "TOPLEFT", 3, -3)
			row.lastChk.mark:SetPoint("BOTTOMRIGHT", row.lastChk, "BOTTOMRIGHT", -3, 3)
			row.lastChk.mark:SetTexture(1, 0.82, 0.15, 0.95)
			row.lastChk.label = row.lastChk:CreateFontString(nil, "OVERLAY")
			P.ApplyFont(row.lastChk.label, 10)
			row.lastChk.label:SetPoint("LEFT", row.lastChk, "RIGHT", 5, 0)
			row.lastChk.label:SetText("|cffcccccc兜底升级|r")
			row.lastChk:SetScript("OnClick", function(self)
				local r = row._rule
				if not r then return end
				local want = not (r.last == true)
				P.SetRuleLast(row.idx, want)
				if want then P.Print("已设为兜底升级：稀有度/词条/次数全部放开，并移到同类规则最末") end
				S.Refresh()
			end)
			row.lastChk:SetScript("OnEnter", function(self)
				self.bg:SetTexture(1, 0.82, 0.15, 0.35)
				P.TipShow(self, {
					{ "兜底升级", 1, 0.86, 0.3 },
					{ "勾上以后，这条规则不参与平时的自动选卡；只有「刷新用不了、只能跳过」的那一手，它才会参与命中判定，",
						0.8, 0.8, 0.8 },
					{ "只有刷新用不了、只能跳过时才启用。没勾就是普通的优先级规则。", 0.8, 0.8, 0.8 },
				})
			end)
			row.lastChk:SetScript("OnLeave", function(self)
				self.bg:SetTexture(1, 1, 1, 0.12)
				P.TipHide()
			end)
			SyncLevels(row)
		end
		row.idx = ridx
		row._rule = rule
		if row.lastChk then
			if rule.last == true then row.lastChk.mark:Show() else row.lastChk.mark:Hide() end
		end
		row.num:SetText(idx)
		row.kind:SetText(rule.kind == "spell" and "|cff66ccff技能|r" or "|cffffcc66装备|r")
		row.icon:SetTexture(P.IconPath(P.IconFor(rule.kind == "item" and "item" or "spell", rule.name)))
		row.name:SetText(rule.name)

		local hot = false
		do
			local sel = S.selected
			if sel and sel.name and (rule.kind or "spell") == P.RuleKind(sel.cat)
				and string.find(tostring(rule.name), tostring(sel.name), 1, true) then
				hot = true
			elseif S.hotName and (rule.kind or "spell") == "spell"
				and string.find(tostring(rule.name), tostring(S.hotName), 1, true) then
				hot = true
			end
		end
		if not row.mark then
			row.mark = row:CreateTexture(nil, "OVERLAY")
			row.mark:SetWidth(3)
			row.mark:SetHeight(ROW_H - 4)
			row.mark:SetPoint("LEFT", row, "LEFT", 1, 0)
			row.mark:SetTexture(1, 0.35, 0.3, 1)
		end
		if hot then row.mark:Show() else row.mark:Hide() end
		row._hot = hot
		local dragging = S.ruleDrag and S.ruleDrag.active and S.ruleDrag.idx == ridx
		row.bg:SetTexture(1, 1, 1, dragging and 0.30 or (hot and 0.13 or 0.05))
		row.rarityBtn.text:SetText(P.RarityLabel(rule.rarity))
		row.affixBtn.text:SetText(rule.affix or "不限")
		do
			local locked = (rule.last == true)
			row.rarityBtn:SetAlpha(locked and 0.35 or 1)
			row.affixBtn:SetAlpha(locked and 0.35 or 1)
			if row.picksBtn then row.picksBtn:SetAlpha(locked and 0.35 or 1) end
		end
		row.rarityBtn:SetScript("OnClick", function()
			if row._rule and row._rule.last == true then return end
			OpenPopup(row.rarityBtn, P.RarityOptions(), function(v) P.SetRuleRarity(row.idx, v) end)
		end)

		do
			local picks = tonumber(rule.picks) or 0
			row.picksBtn._picks = picks
			row.picksBtn.text:SetText(picks > 0 and tostring(picks) or "∞")
			row.picksBtn.text:SetTextColor(1, 1, 1)
			row.picksBtn:SetScript("OnClick", function(self)
				if row._rule and row._rule.last == true then return end
				OpenPicksBox(self, row.idx, picks)
			end)
			row.picksBtn:SetScript("OnEnter", function(self)
				self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
				P.TipShow(self, {
					{ "选择次数", 1, 1, 1 },
					{ picks > 0 and string.format("这条规则最多用 %d 次，用满后自动让位给下面那一条。", picks)
						or "现在不限次数（∞）。点一下可以直接输入数字，留空就是无限。", 0.8, 0.8, 0.8 },
					{ "技能按本局等级算用了几次，装备按本局拿过几次算。", 0.75, 0.75, 0.75 },
				})
			end)
			row.picksBtn:SetScript("OnLeave", function(self)
				self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1)
				P.TipHide()
			end)
		end
		row.copyBtn:SetScript("OnClick", function()
			ClosePopup()
			local ok, at = P.CopyRule(row.idx)
			if ok then
				P.Print(string.format("已复制规则到第 %d 条（次数默认 ∞）", at or (row.idx + 1)))
				S.Refresh()
			end
		end)
		row.copyBtn:SetScript("OnEnter", function(self)
			self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
			P.TipShow(self, {
				{ "复制这条规则", 1, 1, 1 },
				{ "在它下面插入一条一模一样的（名字/稀有度/词条都保留，次数重置为 ∞），改改就能当第二条用。", 0.8, 0.8, 0.8 },
			})
		end)
		row.copyBtn:SetScript("OnLeave", function(self)
			self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1)
			P.TipHide()
		end)
		row.affixBtn:SetScript("OnClick", function()
			if row._rule and row._rule.last == true then return end
			OpenPopup(row.affixBtn, P.AffixOptions(rule.kind, rule.name), function(v) P.SetRuleAffix(row.idx, v) end)
		end)
		row.up:SetScript("OnClick", function() ClosePopup(); P.MoveRule(row.idx, -1) end)
		row.down:SetScript("OnClick", function() ClosePopup(); P.MoveRule(row.idx, 1) end)
		row.del:SetScript("OnClick", function() ClosePopup(); P.RemoveRule(row.idx) end)

		local function markHover(btn, owner)
			if not btn then return end
			local fn = function()
				S.ruleHover = { idx = owner, at = (GetTime and GetTime() or 0) }
			end
			if btn.HookScript then btn:HookScript("OnEnter", fn) else btn:SetScript("OnEnter", fn) end
		end
		markHover(row.rarityBtn, ridx)
		markHover(row.affixBtn, ridx)
		markHover(row.up, ridx)
		markHover(row.down, ridx)
		markHover(row.del, ridx)
		markHover(row.picksBtn, ridx)
		markHover(row.copyBtn, ridx)
		if row.lastChk then markHover(row.lastChk, ridx) end

		row:SetScript("OnMouseDown", function(self, button)
			if button == "LeftButton" then S.StartRuleDrag(self.idx) end
		end)
		row:SetScript("OnMouseUp", function(self, button)
			if button == "LeftButton" then
				if S.drag and S.drag.active and not S.drag.done then S.FinishBuildDrag(true) end
				S.EndRuleDrag()
			end
		end)
		row:SetScript("OnEnter", function(self)
			self.bg:SetTexture(1, 1, 1, 0.2)
			S.ruleHover = { idx = ridx, at = (GetTime and GetTime() or 0) }
			local lines = {}
			table.insert(lines, { string.format("第 %d 优先级：%s", idx, P.RuleText(rule)), 1, 1, 1 })
			table.insert(lines, { "卡片同时满足「名字 + 稀有度（可不限）+ 词条（可不限）」时按这条加分。", 0.75, 0.75, 0.75 })
			table.insert(lines, { "越靠上分越高；多条都能命中时只有最上面那条生效。", 0.75, 0.75, 0.75 })
			if rule.last then
				table.insert(lines, { "这条勾了「兜底升级」：平时不参与，只有刷新用不了、只能跳过时才兜底。", 1, 0.86, 0.3 })
			end
			P.TipShow(self, lines)
		end)
		row:SetScript("OnLeave", function(self)
			self.bg:SetTexture(1, 1, 1, row._hot and 0.13 or 0.05)
			if S.ruleHover and S.ruleHover.idx == ridx then S.ruleHover = nil end
			P.TipHide()
		end)
		row:Show()
	end)
	ruleList.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", RIGHT_X, -116)
	ruleList.scroll:SetScript("OnEnter", function()
		S.ruleHoverAt = (GetTime and GetTime() or 0)
	end)

	bdInfo = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(bdInfo, 10)
	bdInfo:SetPoint("TOPLEFT", frame, "TOPLEFT", RIGHT_X, -418)
	bdInfo:SetWidth(RIGHT_W)
	bdInfo:SetJustifyH("LEFT")
	bdInfo:SetText("")

	BuildCapsPanel()

	local function AffixRows(n) return math.max(1, math.ceil(n / AFFIX_COLS)) end
	local function AffixBottom(y0, n) return y0 - 22 - (AffixRows(n) - 1) * 22 - 18 end

	local SKILL_Y = -72
	S.skillGrid = BuildAffixGrid("spell", P.SKILL_AFFIX_ORDER, SKILL_Y)
	local ITEM_Y = AffixBottom(SKILL_Y, #P.SKILL_AFFIX_ORDER) - 16
	S.itemGrid = BuildAffixGrid("item", P.ITEM_AFFIX_ORDER, ITEM_Y)

	local SEC_Y = AffixBottom(ITEM_Y, #P.ITEM_AFFIX_ORDER) - 22
	local AUTO_Y = SEC_Y - 24

	local secHead = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(secHead, 11, "OUTLINE")
	secHead:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, SEC_Y)
	secHead:SetWidth(FRAME_W - 60)
	secHead:SetJustifyH("LEFT")
	secHead:SetText("|cffffe0a0功能开关|r|cff888888 —— 看见牌之后要不要插件自己动手|r")

	local chk1 = MakeCheck(frame, "自动选技能", function() return BDPickerDB.autoSpell end,
		function(v) BDPickerDB.autoSpell = v end, 18)

	local chk2 = MakeCheck(frame, "自动选装备", function() return BDPickerDB.autoItem end,
		function(v) BDPickerDB.autoItem = v end, 18)

	local chkR = MakeCheck(frame, "自动刷新", function() return BDPickerDB.autoReroll end,
		function(v) BDPickerDB.autoReroll = v end, 18)

	local chkS = MakeCheck(frame, "自动跳过", function() return BDPickerDB.autoSkip end,
		function(v) BDPickerDB.autoSkip = v end, 18)

	local chkBanish = MakeCheck(frame, "自动放逐", function() return BDPickerDB.autoBanish end,
		function(v) BDPickerDB.autoBanish = v end, 18)
	chkBanish:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "自动放逐", 1, 1, 1 },
			{ "只对「在目标上限面板里勾了放逐」的技能/装备生效：达到目标、又没有更优选择时，自动放逐这张卡。", 0.8, 0.8, 0.8 },
		})
	end)
	chkBanish:SetScript("OnLeave", function() P.TipHide() end)

	local chkRG = MakeCheck(frame, "刷新用金币", function() return BDPickerDB.rerollUseGold end,
		function(v) BDPickerDB.rerollUseGold = v end, 18)

	local chkSG = MakeCheck(frame, "跳过奖励金币", function() return BDPickerDB.skipUseGold end,
		function(v) BDPickerDB.skipUseGold = v end, 18)
	chkSG:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "跳过奖励金币", 1, 1, 1 },
			{ "开：这手牌跳过能拿到金币时，才允许自动跳过。", 0.8, 0.8, 0.8 },
			{ "关：即使跳过有金币奖励也不自动跳过。跳过本身不花金币。", 0.8, 0.8, 0.8 },
		})
	end)
	chkSG:SetScript("OnLeave", function() P.TipHide() end)

	local chkRow = MakeCheck(frame, "隐藏左下角按钮", function() return BDPickerDB.hideMicroRow end,
		function(v)
			BDPickerDB.hideMicroRow = v
			if BDPicker.ApplyHideMicroRow then pcall(BDPicker.ApplyHideMicroRow) end
		end, 18)
	chkRow:SetScript("OnEnter", function(self)
		BDPicker.TipShow(self, {
			{ "隐藏左下角按钮", 1, 1, 1 },
			{ "开：把游戏左下角那一排按钮（含 Achievements 那一排）藏起来，界面更干净。", 0.8, 0.8, 0.8 },
			{ "关：重新显示。想核对到底藏了谁，输入 /bdp row。", 0.8, 0.8, 0.8 },
		})
	end)
	chkRow:SetScript("OnLeave", function() BDPicker.TipHide() end)

	local chkChat = MakeCheck(frame, "输出到聊天框", function() return BDPickerDB.chatOut ~= false end,
		function(v) BDPickerDB.chatOut = v end, 18)
	chkChat:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "输出到聊天框", 1, 1, 1 },
			{ "开：插件每做一件事都往游戏默认聊天框写一行绿字（自动选卡 / 刷新 / 跳过…）。", 0.8, 0.8, 0.8 },
			{ "关：不再往聊天框写，但主窗「等待卡片」时照样显示这几行。", 0.8, 0.8, 0.8 },
		})
	end)
	chkChat:SetScript("OnLeave", function() P.TipHide() end)

	local BOOL_LIST = { chk1, chk2, chkR, chkS, chkBanish, chkChat, chkRG, chkSG, chkRow }
	local BOOL_LAST_Y = FlowChecks(BOOL_LIST, AUTO_Y, 26, 30)
	local COLOR_Y = BOOL_LAST_Y - 36
	local NUM_Y = COLOR_Y - 34
	local HINT1_Y = NUM_Y - 34
	local HINT2_Y = HINT1_Y - 24

	S.switchList = BOOL_LIST
	S.layoutY = { auto = AUTO_Y, color = COLOR_Y, num = NUM_Y, hint1 = HINT1_Y }
	S._flowChecks = FlowChecks
	S._checkSpan = CheckSpan

	local chkArrow = MakeCheck(frame, "优先技能箭头指示", function() return BDPickerDB.showArrow ~= false end,
		function(v) BDPickerDB.showArrow = v end, 18)
	chkArrow:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 4, COLOR_Y)
	S.arrowSw = MakeColorPicker(frame, chkArrow, COLOR_Y, "arrowColor")

	local chkBorder = MakeCheck(frame, "技能选择框体", function() return BDPickerDB.showCardBorder ~= false end,
		function(v) BDPickerDB.showCardBorder = v end, 18)
	chkBorder:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 330, COLOR_Y)
	S.borderSw = MakeColorPicker(frame, chkBorder, COLOR_Y, "borderColor")

	S.syncColors = function()
		for _, sw in ipairs({ S.arrowSw or {}, S.borderSw or {} }) do
			for _, b in ipairs(sw) do
				local on = b._key == (BDPickerDB[b._field] or "red")
				b.t:SetAlpha(on and 1 or 0.45)
				b:SetWidth(on and 16 or 14)
				b:SetHeight(on and 16 or 14)
			end
		end
	end
	S.syncColors()

	local STRIP_MIN = (P.STRIP_MIN_SIZE or 26)
	local STRIP_MAX = (P.STRIP_MAX_SIZE or 44)

	local iconLabel = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(iconLabel, 10)
	iconLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 690, NUM_Y - 4)
	iconLabel:SetText("|cffccccccBD 图标大小|r")

	local track = CreateFrame("Frame", nil, frame)
	track:SetWidth(88)
	track:SetHeight(16)
	track:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 768, NUM_Y)
	track.bg = track:CreateTexture(nil, "BACKGROUND")
	track.bg:SetAllPoints(track)
	track.bg:SetTexture(0, 0, 0, 0.6)
	track:EnableMouse(false)

	local thumb = CreateFrame("Button", nil, track)
	thumb:SetWidth(10)
	thumb:SetHeight(16)
	thumb:SetFrameLevel((track:GetFrameLevel() or 0) + 2)
	thumb.bg = thumb:CreateTexture(nil, "ARTWORK")
	thumb.bg:SetAllPoints(thumb)
	thumb.bg:SetTexture(0.9, 0.78, 0.35, 1)
	thumb:EnableMouse(true)
	thumb._noSync = true

	local sizeVal = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(sizeVal, 10, "OUTLINE")
	sizeVal:SetPoint("LEFT", track, "RIGHT", 6, 0)
	sizeVal:SetWidth(28)
	sizeVal:SetJustifyH("LEFT")

	S.syncStripSize = function()
		local v = P.StripIconSize()
		local span = math.max(1, STRIP_MAX - STRIP_MIN)
		local p = math.min(1, math.max(0, (v - STRIP_MIN) / span))
		thumb:ClearAllPoints()
		thumb:SetPoint("TOPLEFT", track, "TOPLEFT", p * (track:GetWidth() - 10), 0)
		sizeVal:SetText(string.format("%d px", v))
	end

	local function ApplyCursorSize()
		local ok, cx, cy = pcall(GetCursorPosition)
		if not ok then return end
		local sc = (frame.GetScale and frame:GetScale()) or 1
		local l, r = track:GetLeft(), track:GetRight()
		if not l or not r or r <= l then return end
		local x = cx / sc
		local p = math.min(1, math.max(0, (x - l) / (r - l)))
		P.SetStripSize(STRIP_MIN + p * (STRIP_MAX - STRIP_MIN))
		S.syncStripSize()
	end

	thumb:SetScript("OnMouseDown", function()
		S._sizeDrag = true
		ApplyCursorSize()
	end)
	thumb:SetScript("OnMouseUp", function() S._sizeDrag = false; S.syncStripSize() end)
	thumb:SetScript("OnHide", function() S._sizeDrag = false end)
	thumb:SetScript("OnUpdate", function()
		if not S._sizeDrag then return end
		if IsMouseButtonDown then
			local ok, down = pcall(IsMouseButtonDown, "LeftButton")
			if not ok or not down then S._sizeDrag = false; return end
		end
		ApplyCursorSize()
	end)
	thumb:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "BD 图标大小", 1, 1, 1 },
			{ "主窗顶部 BD 图标条的图标边长（" .. STRIP_MIN .. "–" .. STRIP_MAX .. " 像素，默认 26）。", 0.8, 0.8, 0.8 },
			{ "按住这个金色小方块左右拖动即可实时改变；图标放大后主窗卡片区会相应下移。", 0.75, 0.75, 0.75 },
		})
	end)
	thumb:SetScript("OnLeave", function() P.TipHide() end)
	S.syncStripSize()

	local maxLabel = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(maxLabel, 10)
	maxLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 4, NUM_Y - 4)
	maxLabel:SetText("|cffcccccc每手最多刷新|r")
	local minusBtn = MakeButton(frame, 18, 18, "-", function()
		BDPickerDB.rerollMax = math.max(0, (tonumber(BDPickerDB.rerollMax) or 2) - 1)
		S.Refresh()
	end)
	minusBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 104, NUM_Y)
	local maxVal = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(maxVal, 11, "OUTLINE")
	maxVal:SetPoint("LEFT", minusBtn, "RIGHT", 8, 0)
	maxVal:SetWidth(16)
	maxVal:SetJustifyH("CENTER")
	local plusBtn = MakeButton(frame, 18, 18, "+", function()
		BDPickerDB.rerollMax = math.min(9, (tonumber(BDPickerDB.rerollMax) or 2) + 1)
		S.Refresh()
	end)
	plusBtn:SetPoint("LEFT", minusBtn, "RIGHT", 34, 0)
	S.syncMax = function() maxVal:SetText(tostring(tonumber(BDPickerDB.rerollMax) or 2)) end
	S.syncMax()

	local fontLabel = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(fontLabel, 10)
	fontLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 250, NUM_Y - 4)
	fontLabel:SetText("|cffcccccc主窗字号|r")
	local fontMinus = MakeButton(frame, 18, 18, "-", function()
		BDPickerDB.panelFont = math.max(8, (tonumber(BDPickerDB.panelFont) or 11) - 1)
		if P.RefreshPanel then P.RefreshPanel() end
		S.Refresh()
	end)
	fontMinus:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 330, NUM_Y)
	fontMinus:SetScript("OnEnter", function(self)
		P.TipShow(self, { { "主窗字号", 1, 1, 1 }, { "主窗里文字的字号（8–16）。行高跟着字号走：字号越大，一行越高、同样高度能显示的组越少。", 0.8, 0.8, 0.8 } })
	end)
	fontMinus:SetScript("OnLeave", function() P.TipHide() end)
	local fontVal = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(fontVal, 11, "OUTLINE")
	fontVal:SetPoint("LEFT", fontMinus, "RIGHT", 8, 0)
	fontVal:SetWidth(16)
	fontVal:SetJustifyH("CENTER")
	local fontPlus = MakeButton(frame, 18, 18, "+", function()
		BDPickerDB.panelFont = math.min(16, (tonumber(BDPickerDB.panelFont) or 11) + 1)
		if P.RefreshPanel then P.RefreshPanel() end
		S.Refresh()
	end)
	fontPlus:SetPoint("LEFT", fontMinus, "RIGHT", 34, 0)
	fontPlus:SetScript("OnEnter", function(self)
		P.TipShow(self, { { "主窗字号", 1, 1, 1 }, { "主窗里文字的字号（8–16）。窗口高度够、字号又小时，能显示更多「两行一组」的内容。", 0.8, 0.8, 0.8 } })
	end)
	fontPlus:SetScript("OnLeave", function() P.TipHide() end)
	S.syncFont = function() fontVal:SetText(tostring(tonumber(BDPickerDB.panelFont) or 11)) end
	S.syncFont()

	local gapLabel = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(gapLabel, 10)
	gapLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 470, NUM_Y - 4)
	gapLabel:SetText("|cffcccccc自动间隔(秒)|r")
	local gapBox = CreateFrame("EditBox", nil, frame)
	gapBox:SetWidth(40)
	gapBox:SetHeight(18)
	gapBox:SetAutoFocus(false)
	pcall(function() gapBox:SetNumeric(true) end)
	P.ApplyFont(gapBox, 10)
	gapBox:SetTextInsets(4, 4, 0, 0)
	Skin(gapBox)
	gapBox:SetBackdropColor(0, 0, 0, 0.6)
	gapBox:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X + 566, NUM_Y)
	gapBox:SetScript("OnEnterPressed", function(self)
		local n = P.SetStepGap(self:GetText())
		self:SetText(tostring(n))
		self:ClearFocus()
	end)
	gapBox:SetScript("OnEscapePressed", function(self)
		self:SetText(tostring(tonumber(BDPickerDB.stepGap) or 1))
		self:ClearFocus()
	end)
	gapBox:SetScript("OnEnter", function(self)
		P.TipShow(self, {
			{ "自动操作间隔（秒）", 1, 1, 1 },
			{ "每一步自动操作（选卡 / 刷新 / 跳过 / 放逐）都等这么久再执行，最小 1 秒、最大 60 秒。", 0.8, 0.8, 0.8 },
			{ "回车确认；想让它更快就把数改小，但不会低于 1 秒。", 0.75, 0.75, 0.75 },
		})
	end)
	gapBox:SetScript("OnLeave", function() P.TipHide() end)
	gapBox:SetText(tostring(tonumber(BDPickerDB.stepGap) or 1))
	S.syncGap = function() if gapBox then gapBox:SetText(tostring(tonumber(BDPickerDB.stepGap) or 1)) end end

	local hint2 = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(hint2, 10)
	hint2:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, HINT1_Y)
	hint2:SetWidth(FRAME_W - 60)
	hint2:SetJustifyH("LEFT")
	hint2:SetText("|cff888888这手牌没有任何“优先项”（或唯一命中的技能已封顶）时：先自动刷新，刷新用不了"
		.. "（次数/金币不够）再自动跳过；两个都不开就是等你自己点。|r")

	local hint3 = frame:CreateFontString(nil, "OVERLAY")
	P.ApplyFont(hint3, 10)
	hint3:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT_X, HINT2_Y)
	hint3:SetWidth(FRAME_W - 60)
	hint3:SetJustifyH("LEFT")
	hint3:SetText("|cff888888词条勾选只决定「词条下拉里能选到什么」，不影响自动选卡本身；"
		.. "稀有度/词条组合越具体，优先级越精准。|r")

	local resetBtn = MakeButton(frame, 88, 20, "清空当前方案", function()
		BDPickerDB.rules = {}

		local b = P.CurrentBuild()
		if b then b.rules = BDPickerDB.rules end
		if type(BDPickerDB.focus) == "table" then
			for cat, _ in pairs(BDPickerDB.focus) do BDPickerDB.focus[cat] = {} end
		end
		P.OnDBChanged()
	end)
	resetBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LEFT_X + 264, 14)

	local rulesBtn = MakeButton(frame, 92, 20, "刷新当前规则", function(self)
		if not P.RulesDirtyNow() then
			P.Print("规则没有改动，不需要刷新")
			return
		end
		P.ApplyRulesNow(false)
		P.RuleSnap.btnHidden = true
		if S.RefreshRulesBtn then S.RefreshRulesBtn() end
	end)
	rulesBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LEFT_X + 366, 14)
	rulesBtn:SetScript("OnEnter", function(self)
		self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
		P.TipShow(self, {
			{ "刷新当前规则", 1, 1, 1 },
			{ "改规则默认不马上生效：只写进方案，选卡仍按上一份。", 0.8, 0.8, 0.8 },
			{ "点这个按钮，本局立刻按新规则选卡；点完按钮就会消失。", 0.8, 0.8, 0.8 },
			{ "不点也行：下一局开始时会自动用上新规则。", 0.75, 0.75, 0.75 },
		})
	end)
	rulesBtn:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1)
		P.TipHide()
	end)
	S.rulesBtn = rulesBtn
	S.RefreshRulesBtn = function()
		if not rulesBtn then return end
		local st = P.RuleSnap or {}
		if st.dirty then
			rulesBtn:SetAlpha(1)
			rulesBtn.text:SetText("|cffffe08a刷新当前规则|r")
			rulesBtn:Show()
		else
			-- 规则没改动时不再显示（原来会显示半透明按钮）
			rulesBtn:Hide()
		end
	end
	S.RefreshRulesBtn()

	local forgetBtn = MakeButton(frame, 110, 20, "清空词条学习", function()
		BDPickerDB.pools = {}
		BDPickerDB.poolCount = {}
		P.OnDBChanged()
		P.Print("词条学习记录已清空")
	end)
	forgetBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LEFT_X + 472, 14)

	local doneBtn = MakeButton(frame, 88, 20, "关闭", function() ClosePopup(); frame:Hide() end)
	doneBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -26, 14)

	local grip = CreateFrame("Button", nil, frame)
	grip._noSync = true
	grip:SetWidth(20)
	grip:SetHeight(20)
	grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel(((frame:GetFrameLevel()) or 600) + 30)
	grip:EnableMouse(true)
	for i = 1, 3 do
		local line = grip:CreateTexture(nil, "ARTWORK")
		line:SetWidth(2 + (i - 1) * 3)
		line:SetHeight(1)
		line:SetTexture(0.75, 0.7, 0.35, 1)
		line:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -1 - (3 - i) * 4, 1 + (3 - i) * 4)
	end

	grip:SetScript("OnMouseDown", function()
		local ok, cx, cy = pcall(GetCursorPosition)
		if not ok then cx, cy = 0, 0 end
		S._drag = { scale = frame:GetScale(), x = cx, y = cy, moved = false }
	end)
	grip:SetScript("OnMouseUp", function()
		local d = S._drag
		S._drag = nil
		if d and not d.moved then
			local cur = frame:GetScale() or 1
			local preset = { 0.75, 0.9, 1.0, 1.15 }
			local nextS = preset[1]
			for _, v in ipairs(preset) do
				if v > cur + 0.01 then nextS = v; break end
			end
			BDPickerDB.uiScale = nextS
			S.ApplyScale()
			P.Print("设置窗口缩放 " .. nextS)
		end
	end)
	grip:SetScript("OnUpdate", function()
		local d = S._drag
		if not d then return end
		local ok, cx, cy = pcall(GetCursorPosition)
		if not ok then return end
		local eff = (UIParent:GetEffectiveScale() or 1)
		if eff <= 0 then eff = 1 end
		local dx = ((cx - d.x) + (d.y - cy)) / eff
		if math.abs(dx) > 3 then d.moved = true end

		local s = d.scale + dx / (FRAME_W * 0.9)
		if s < 0.55 then s = 0.55 elseif s > 1.6 then s = 1.6 end
		BDPickerDB.uiScale = s
		S.ApplyScale()
	end)

	SyncLevels(frame)
	S.buildOnly = { bdHead, bdList.scroll, newBtn, copyBtn, delBtn, buildHeader, buildList.scroll,
		searchBox, classLabel, catalogList.scroll, rhead, rhint, bdInfo, resetBtn,
		expBtn, impBtn,
		S.selAddBtn }
	for _, b in ipairs(tabCats or {}) do table.insert(S.buildOnly, b) end
	S.affixFixed = { fontLabel, fontMinus, fontVal, fontPlus, gapLabel, gapBox, iconLabel, track, sizeVal }
	S.affixOnly = { chk1, chk2, chkR, chkS, chkRG, chkSG, maxLabel, minusBtn, maxVal, plusBtn,
		hint2, hint3, forgetBtn, chkArrow, chkBorder, secHead }
	for _, w in ipairs(S.affixFixed) do table.insert(S.affixOnly, w) end
	for _, b in ipairs(S.arrowSw or {}) do table.insert(S.affixOnly, b) end
	for _, b in ipairs(S.borderSw or {}) do table.insert(S.affixOnly, b) end
	S.bdList, S.runList, S.catalogList, S.ruleList = bdList, buildList, catalogList, ruleList
	S.tabBuild, S.tabAffix = tabBuild, tabAffix
	S.capsSlots, S.customBox = capsSlots, customBox
	S.buildList, S.tabCats = buildList, tabCats
	S.buildHeader, S.classLabel = buildHeader, classLabel
	frame:SetScript("OnShow", function(self)
		if AZS_SetOnTopOfScreens then AZS_SetOnTopOfScreens("BDPickerSettings", true) end
		self:Raise()
		SyncLevels(self)
	end)
	frame:SetScript("OnHide", function()
		ClosePopup()
		S._drag = nil
	end)
end

function S.RefreshRules()
	if not ruleList then return end
	ruleList.SetItems(P.RuleView(P.RuleKind(category)))
end

function S.RefreshCatalog(filter)
	if not catalogList then return end
	local items = P.CatalogCat(category)

	local all = { { kind = P.RuleKind(category), name = P.WILD, icon = "", hex = "ffcc00", wild = true } }
	for _, it in ipairs(items) do all[#all + 1] = it end
	items = all
	if filter and filter ~= "" then
		local out = {}
		for _, it in ipairs(items) do
			if string.find(tostring(it.name), filter, 1, true) then table.insert(out, it) end
		end
		items = out
	end
	catalogList.SetItems(items)

	for i, b in ipairs(tabCats or {}) do
		local c = P.CATS[i]
		local on = c and c.key == category
		b:SetBackdropBorderColor(on and 0.9 or 0.32, on and 0.8 or 0.32, on and 0.3 or 0.32, 1)
		if b.text then
			if on then
				b.text:SetText("|cffffffff" .. c.label .. "|r")
			else
				b.text:SetText("|cffaaaaaa" .. c.label .. "|r")
			end
		end
	end
	if classLabel then
		if category == "spell" then
			local name = P.CurrentClassName()
			classLabel:SetText(name and ("|cff888888" .. name .. "（" .. (#items - 1) .. "）|r")
				or "|cff888888未取到职业|r")
		else
			classLabel:SetText(string.format("|cff888888%s %d 件|r", P.CatLabel(category), #items - 1))
		end
	end
end

function S.UpdateBuildActionButtons()
	if not delBtn then return end
	local builds = P.Builds()
	local visible = #bdItems
	local current = tonumber(BDPickerDB.buildIdx) or 0
	local armed = S.buildDeleteArmed
	if armed and (current < 1 or not builds[armed] or armed ~= current) then
		S.buildDeleteArmed = nil
		armed = nil
	end
	if S.buildUndo then
		delBtn:Enable()
		delBtn.text:SetText("|cffffd070撤销|r")
	elseif visible <= 1 or current < 1 or not builds[current] then
		delBtn:Disable()
		delBtn.text:SetText("|cff666666删除|r")
	else
		delBtn:Enable()
		delBtn.text:SetText(armed == current and "|cffffe08a确认删除|r" or "删除")
	end
	if not delBtn:IsEnabled() then delBtn:SetBackdropBorderColor(0.18, 0.18, 0.18, 1) end
	delBtn:SetScript("OnEnter", function(self)
		if not self:IsEnabled() then return end
		self:SetBackdropBorderColor(0.9, 0.8, 0.3, 1)
	end)
	delBtn:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(0.32, 0.32, 0.32, 1)
	end)
end

function S.RefreshBuilds()
	if not bdList then return end
	local builds = P.Builds()
	local token = P.CurrentClassToken()
	bdItems, bdMap = {}, {}
	local rawIdx = BDPickerDB.buildIdx
	local curIdx = tonumber(rawIdx)
	if rawIdx == nil then curIdx = 1 end
	local noSelection = (curIdx == 0)
	local hasCur = false
	for i, b in ipairs(builds) do
		if (not token) or (not b.cls) or (b.cls == token) then
			bdItems[#bdItems + 1] = b
			bdMap[#bdMap + 1] = i
			if i == curIdx then hasCur = true end
		end
	end
	if token and #bdMap > 0 and not noSelection and not hasCur then
		P.SwitchBuild(bdMap[1])
	end
	bdList.SetItems(bdItems)
	local cur = P.CurrentBuild()
	local curName = cur and cur.name or (noSelection and "未选中" or "?")
if S.ruleHead then

	local lbl = (category == "spell") and "技能" or "物品"
	S.ruleHead:SetText("优先级规则 · " .. lbl ..
		" |cff888888· |r|cffffe0a0" .. tostring(curName) .. "|r")
end
if bdInfo then
	bdInfo:SetText(string.format("|cff888888当前方案：%s · 技能规则 %d 条 / 物品规则 %d 条%s|r",
		tostring(curName), P.RuleCount("spell"), P.RuleCount("item"),
		(P.CurrentClassName() and (" · 只看 " .. P.CurrentClassName() .. " 的方案")) or ""))
end
	S.UpdateBuildActionButtons()
end

function S.StartBuildRename(row, real)
	if not row or not real then return end
	local builds = P.Builds()
	local b = builds[real]
	if not b then return end
	if not row.nameBox then
		local eb = CreateFrame("EditBox", nil, row)
		eb:SetFrameLevel((row:GetFrameLevel() or 0) + 6)
		eb:SetHeight(18)
		eb:SetPoint("LEFT", row, "LEFT", 6, 0)
		eb:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		P.ApplyFont(eb, 11)
		eb:SetAutoFocus(false)
		eb:SetMaxLetters(40)
		Skin(eb)
		eb:SetBackdropColor(0, 0, 0, 0.65)
		eb:SetTextInsets(4, 4, 0, 0)
		row.nameBox = eb
	end
	local eb = row.nameBox
	eb._real = real
	eb:SetText(tostring(b.name))
	row.text:Hide()
	eb:Show()
	eb:SetFocus()
	if eb.HighlightText then pcall(function() eb:HighlightText() end) end
	eb:SetScript("OnEnterPressed", function(self)
		local txt = self:GetText() or ""
		txt = string.gsub(txt, "^%s+", "")
		txt = string.gsub(txt, "%s+$", "")
		if txt ~= "" then P.RenameBuild(self._real, txt) end
		self:ClearFocus()
		self:Hide()
		row.text:Show()
		S.Refresh()
	end)
	eb:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		self:Hide()
		row.text:Show()
	end)
	eb:SetScript("OnEditFocusLost", function(self)
		self:Hide()
		row.text:Show()
	end)
end

function S.RefreshRun()
	if not buildList then return end
	local rows = P.BuildList(category)
	buildList.SetItems(rows)
	if buildHeader then

		buildHeader:SetText("构筑 · " .. P.CatLabel(category))
	end
end

function S.CapsName()
	return capsName
end

function S.SetTab(name)
	tab = (name == "affix") and "affix" or "build"
	if tab == "affix" then S.CloseCaps() end
	S.Refresh()
end

function S.Refresh()
	if not frame then return end
	ClosePopup()
	local isBuild = (tab == "build")

	if tabBuild and tabAffix then
		for i, b in ipairs({ tabBuild, tabAffix }) do
			local on = (i == 1) and isBuild or (i == 2) and (not isBuild)
			b:SetBackdropColor(on and 0.22 or 0.05, on and 0.19 or 0.05, on and 0.08 or 0.06, on and 0.98 or 0.85)
			b:SetBackdropBorderColor(on and 0.9 or 0.24, on and 0.8 or 0.24, on and 0.3 or 0.24, 1)
			if b.text then
				b.text:SetText((on and "|cffffffff" or "|cff8c8c8c") .. (i == 1 and "构筑方案" or "功能开关") .. "|r")
			end
			if S.tabUnder and S.tabUnder[i] then
				if on then S.tabUnder[i]:Show() else S.tabUnder[i]:Hide() end
			end
		end
	end

	local showBuild = isBuild
	for _, w in ipairs(S.buildOnly or {}) do
		if w then if showBuild then w:Show() else w:Hide() end end
	end
	for _, w in ipairs(S.affixOnly or {}) do
		if w then if showBuild then w:Hide() else w:Show() end end
	end
	if not isBuild and S.syncColors then S.syncColors() end
	if S.syncStripSize then S.syncStripSize() end
	if isBuild then
		S.RefreshCatalog(searchBox and searchBox:GetText() or "")
		S.RefreshBuilds()
		S.RefreshRun()
		if ruleList then
ruleList.SetItems(P.RuleView(P.RuleKind(category)))
			ruleList.scroll:Show()
		end
		if capsFrame then
			capsFrame:Show()
if not capsName and capsTitle then
		capsTitle:SetText("目标上限 |cff888888（先在左下的目录/构筑里点一个技能或物品）|r")
	end
			S.RefreshCapsState()
		end
		if S.selAddBtn then
			if S.selected and S.selected.name then
				S.selAddBtn.text:SetText("加入优先级 · " .. tostring(S.selected.name))
				S.selAddBtn._kind, S.selAddBtn._name = P.RuleKind(S.selected.cat), S.selected.name
				S.selAddBtn:Show()
			else
				S.selAddBtn:Hide()
			end
		end
	else
		if capsFrame then capsFrame:Hide() end
		if ruleList then ruleList.scroll:Hide() end
	end

	local showAffix = not isBuild
	local function toggleGrid(g, show)
		if not g then return end
		if g.header then if show then g.header:Show() else g.header:Hide() end end
		for _, cb in ipairs(g.boxes) do
			if show then cb:Show() else cb:Hide() end
			if cb.label then if show then cb.label:Show() else cb.label:Hide() end end
		end
		if g.all then if show then g.all:Show() else g.all:Hide() end end
		if g.none then if show then g.none:Show() else g.none:Hide() end end
	end
	toggleGrid(S.skillGrid, showAffix)
	toggleGrid(S.itemGrid, showAffix)
	if S.RefreshRulesBtn then S.RefreshRulesBtn() end

	for _, c in ipairs(checks) do
		local vis = c.getter and showAffix
		if c.mark then
			if c.getter and c.getter() then c.mark:Show() else c.mark:Hide() end
		end
		if c.label then if vis then c.label:Show() else c.label:Hide() end end
		if c.bg then if vis then c:Show() else c:Hide() end end
	end

	if S.syncMax then S.syncMax() end
	if S.syncFont then S.syncFont() end
	if S.syncGap then S.syncGap() end
end

function P.BuildSettings()
	S.Build()
	P.RegisterRefresh(S.Refresh)
end

function P.OpenSettings()
	if not frame then S.Build() end
	P.RegisterRefresh(S.Refresh)
	S.ApplyScale()
	S.Refresh()
	frame:Show()
	frame:Raise()
	SyncLevels(frame)
end

function P.CloseSettings()
	if frame then frame:Hide() end
end


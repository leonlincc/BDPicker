

local P = BDPicker
if not P then return end

local B = { hover = {}, pick = nil, pickAt = 0, ready = {} }
P.Overlay = B

local RED = { 1, 0.12, 0.12, 1 }

local function Solid(parent, layer, c)
	local t = parent:CreateTexture(nil, layer or "OVERLAY")
	local col = c or RED
	t:SetTexture(col[1], col[2], col[3], 1)
	return t
end

local function ArrowColor()
	local db = BDPickerDB
	if P.ColorOf and db and db.arrowColor then return P.ColorOf(db.arrowColor) end
	return RED[1], RED[2], RED[3]
end

local function BorderColor()
	local db = BDPickerDB
	if P.ColorOf and db and db.borderColor then return P.ColorOf(db.borderColor) end
	return RED[1], RED[2], RED[3]
end

local function ArrowShown()
	return not (BDPickerDB and BDPickerDB.showArrow == false)
end

local function BorderShown()
	return not (BDPickerDB and BDPickerDB.showCardBorder == false)
end

local function MakeBorder(owner, thick)
	if not owner then return nil end
	thick = thick or 3
	local b = {}
	b.top = Solid(owner)
	b.top:SetPoint("TOPLEFT", owner, "TOPLEFT", 0, 0)
	b.top:SetPoint("TOPRIGHT", owner, "TOPRIGHT", 0, 0)
	b.top:SetHeight(thick)

	b.bot = Solid(owner)
	b.bot:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", 0, 0)
	b.bot:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", 0, 0)
	b.bot:SetHeight(thick)

	b.left = Solid(owner)
	b.left:SetPoint("TOPLEFT", owner, "TOPLEFT", 0, 0)
	b.left:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", 0, 0)
	b.left:SetWidth(thick)

	b.right = Solid(owner)
	b.right:SetPoint("TOPRIGHT", owner, "TOPRIGHT", 0, 0)
	b.right:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", 0, 0)
	b.right:SetWidth(thick)

	B.SetBorder(b, false)
	return b
end

function B.SetBorder(b, on, alpha, colorKey)
	if not b then return end
	local a = alpha or 1
	local r, g, bl = BorderColor()
	if colorKey and P.ColorOf then r, g, bl = P.ColorOf(colorKey) end
	for _, t in ipairs({ b.top, b.bot, b.left, b.right }) do
		t:SetTexture(r, g, bl, 1)
		if on then
			t:SetAlpha(a)
			t:Show()
		else
			t:Hide()
		end
	end
end

local function PaintArrow(arrow)
	if not arrow or not arrow._strips then return end
	local r, g, b = ArrowColor()
	for _, t in ipairs(arrow._strips) do t:SetTexture(r, g, b, 1) end
end

local function MakeTriangle(parent, w, h, strips)
	parent = parent or UIParent
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(w)
	f:SetHeight(h)
	f._strips = {}
	strips = strips or 8
	local r, g, b = ArrowColor()
	for i = 1, strips do
		local t = Solid(f, "OVERLAY", { r, g, b })
		f._strips[i] = t
		local k = (i - 1) / strips
		local sw = w * (1 - k * 0.92)
		t:SetWidth(sw)
		t:SetHeight(h / strips + 1)
		t:SetPoint("TOP", f, "TOP", 0, -((i - 1) * (h / strips)))
	end
	f:Hide()
	return f
end

local function EnsureCard(i)
	local btn = _G["AZSCard" .. i]
	if not btn then return nil end
	if not B.card then B.card = {} end
	local b = B.card[i]
	if not b or b.owner ~= btn then
		b = { owner = btn }
		b.border = MakeBorder(btn, 4)
		b.arrow = MakeTriangle(btn, 26, 16, 8)
		b.arrow:SetPoint("BOTTOM", btn, "TOP", 0, 6)

		local ok = pcall(function()
			btn:HookScript("OnEnter", function() B.hover[i] = true end)
			btn:HookScript("OnLeave", function() B.hover[i] = nil end)
			btn:HookScript("OnClick", function()
				B.pick, B.pickAt = i, (GetTime and GetTime() or 0)
				local st = P.State
				if st and st.cards[i] then P.Accumulate(st.cards[i]) end
			end)
		end)
		b.hooked = ok
		B.card[i] = b
	end
	if not b.hooked then

		local ok, over = pcall(function() return btn:IsMouseOver() end)
		if ok and over then B.hover[i] = true else B.hover[i] = nil end
	end
	return b
end

local function EnsureTrayButton(name, label)
	local btn = _G[name]
	if not btn then return nil end
	if not B.tray then B.tray = {} end
	local t = B.tray[name]
	if not t or t.owner ~= btn then
		t = { owner = btn }
		t.border = MakeBorder(btn, 3)
		t.tag = btn:CreateFontString(nil, "OVERLAY")
		P.ApplyFont(t.tag, 11, "OUTLINE")
		t.tag:SetPoint("BOTTOM", btn, "TOP", 0, 6)
		t.tag:SetText("")
		t.tag:Hide()
		B.tray[name] = t
	end
	return t
end

local function CardRimFocus(i)
	local btn = _G["AZSCard" .. i]
	if not btn then return false end
	local ok, v = pcall(function() return btn.rimFocus end)
	if ok and type(v) == "number" then return v > 0.3 end
	return false
end

B.CardFocused = CardRimFocus

function B.Update()
	local now = (GetTime and GetTime() or 0)
	local st = P.State
	local cards = (st and st.cards) or {}
	local plan = st and st.plan

	local borderOn = BorderShown()
	local arrowOn = ArrowShown()
	for i = 1, 4 do
		local b = EnsureCard(i)
		if b then
			local focused = CardRimFocus(i)
			local on = borderOn and (B.hover[i] or focused or (B.pick == i and (now - B.pickAt) < 2.5))
			B.SetBorder(b.border, on and true or false)

			local rec = arrowOn and plan and plan.pickIdx == i
			if rec and b.arrow then
				PaintArrow(b.arrow)
			end
			if on or not rec then
				if b.arrow and b.arrow:IsShown() then b.arrow:Hide() end
			elseif rec then
				if b.arrow then b.arrow:Show() end
			end
		end
	end

	if #cards == 0 then
		B.SetBorder(B.tray and B.tray["AZSCardsReroll"] and B.tray["AZSCardsReroll"].border, false)
		B.SetBorder(B.tray and B.tray["AZSCardsSkip"] and B.tray["AZSCardsSkip"].border, false)
		if B.tray then
			for _, t in pairs(B.tray) do if t.tag then t.tag:Hide() end end
		end
		return
	end

	local rr = EnsureTrayButton("AZSCardsReroll", "重新抽取")
	local sk = EnsureTrayButton("AZSCardsSkip", "跳过")
	local showAdvice = plan and not plan.good

	local canReroll = true
	if P.CanReroll then
		local ok, v = pcall(P.CanReroll)
		if ok then canReroll = v and true or false end
	end
	if rr and rr.owner and rr.owner.off ~= nil then canReroll = false end

	if showAdvice and canReroll then
		B.SetBorder(rr.border, true)
		rr.tag:SetText("|cffff3333建议刷新|r")
		rr.tag:Show()
		if sk then B.SetBorder(sk.border, false); sk.tag:Hide() end
	elseif showAdvice then
		if rr then B.SetBorder(rr.border, false); rr.tag:Hide() end
		if sk then
			B.SetBorder(sk.border, true)
			sk.tag:SetText("|cffff3333建议跳过|r")
			sk.tag:Show()
		end
	else
		if rr then B.SetBorder(rr.border, false); rr.tag:Hide() end
		if sk then B.SetBorder(sk.border, false); sk.tag:Hide() end
	end
end

P.UpdateOverlay = B.Update

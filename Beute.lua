-- Beute.lua - der Beute-Betrachter des SoftGuiders (Lua 5.1): Doppelklick auf einen Gegner in der Spielwelt (ausserhalb
-- des Kampfes) zeigt in einem eigenen deutschen Fenster, was er fallen lassen kann.
--
-- Geteilt ueber den privaten Namensraum des Addons (priv.Beute), keine Globals ausser dem Fenster. Drei Teile:
--   1. Logik ohne Client: npcId (Kennung aus der GUID), parse, build (Zeilen aus einem Eintrag der Mobdaten), click
--      (Doppelklick-Zeitfenster und Kampfsperre).
--   2. Das Fenster (BackdropTemplate): eine Zeile je Gegenstand, Mausrad, Tooltip, Nachladen unbekannter Gegenstaende.
--   3. init: Ereignisse anmelden. Mit dem vollen Addon Tnny's Mob Loot (Global TnnysMobLoot_Starter) bleibt alles aus,
--      es werden weder Ereignisse noch Haken gesetzt.
-- Die Daten kommen aus Find.mobData (volle Daten von Tnny's Mob Loot oder der Auszug aus MobData.lua); hier wird nur gelesen.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local B = {}
priv.Beute = B

B.WINDOW = 0.4 -- Sekunden zwischen zwei Linksklicks auf denselben Gegner
B.MIN_KILLS = 20 -- Forever-Raten gelten ab so vielen Kills (wie bei der Gold-Suche)
B.VISIBLE = 14 -- Zeilen, die ins Fenster passen
B.ROW = 20 -- Hoehe einer Zeile
B.NAME = "SarevocSoftGuiderBeute"

-- Kennung des Gegners aus der GUID: nur Creature und Vehicle ("Creature-0-1-2-3-<npc>-<spawn>"), sonst nil.
function B.npcId(guid)
	if type(guid) ~= "string" then return nil end
	local kind, rest = guid:match("^(%a+)%-(.*)$")
	if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
	local parts = {}
	for p in rest:gmatch("[^%-]+") do parts[#parts + 1] = p end
	return tonumber(parts[5])
end

-- "id:prozent[:q],..." -> { { id, pct, quest }, ... } in der Reihenfolge des Textes
function B.parse(text)
	local out = {}
	if type(text) ~= "string" then return out end
	for part in text:gmatch("[^,]+") do
		local item, pct, flag = part:match("^(%d+):([%d%.]+):?(%a*)$")
		if item then out[#out + 1] = { id = tonumber(item), pct = tonumber(pct), quest = flag == "q" } end
	end
	return out
end

-- Forever-Raten "item:prozent:drops:kills,...": Liste und hoechste Killzahl
local function foreverRates(text)
	local rates, kills = {}, 0
	for part in text:gmatch("[^,]+") do
		local item, pct, _, k = part:match("^(%d+):([%d%.]+):(%d+):(%d+)$")
		if item then
			k = tonumber(k)
			if k > kills then kills = k end
			rates[#rates + 1] = { id = tonumber(item), pct = tonumber(pct) }
		end
	end
	return rates, kills
end

-- Hoehere Chance zuerst, bei Gleichstand die kleinere Gegenstandsnummer (stabil).
local function byChance(a, b)
	if a.pct ~= b.pct then return a.pct > b.pct end
	return a.id < b.id
end

-- Modell fuer einen Gegner: { name, lo, hi, rows, skin, source } oder nil (unbekannt).
-- rows/skin: { { id, pct, quest } }, sortiert; source "forever" (Everloot-Raten: Name passt, mindestens MIN_KILLS Kills,
-- sonst gelten die Starter-Chancen) oder "starter". starter/forever sind die Tabellen mit .npc (Find.mobData).
function B.build(id, starter, forever)
	local raw = starter and starter.npc and starter.npc[id]
	if type(raw) ~= "table" then
		-- Nur WoW Forever kennt den Gegner: Raten aus Forever allein, egal wie viele Kills (Name kann leer sein)
		local fo = forever and forever.npc and forever.npc[id]
		if type(fo) ~= "table" or type(fo[2]) ~= "string" then return nil end
		local rates, kills = foreverRates(fo[2])
		local rows = {}
		for _, r in ipairs(rates) do rows[#rows + 1] = { id = r.id, pct = r.pct, quest = false } end
		table.sort(rows, byChance)
		return { id = id, name = type(fo[1]) == "string" and fo[1] or "", lo = nil, hi = nil, rows = rows, skin = {},
			source = "forever", kills = kills }
	end
	local base = B.parse(raw[1])
	local skin = B.parse(raw[2])
	local quest, skinIds = {}, {}
	for _, r in ipairs(base) do if r.quest then quest[r.id] = true end end
	for _, r in ipairs(skin) do skinIds[r.id] = true end
	local rows, source = base, "starter"
	local f = forever and forever.npc and forever.npc[id]
	if type(f) == "table" and type(f[1]) == "string" and type(f[2]) == "string" and type(raw[4]) == "string"
		and f[1]:lower() == raw[4]:lower() then
		local rates, kills = foreverRates(f[2])
		if kills >= B.MIN_KILLS then
			rows, source = {}, "forever"
			for _, r in ipairs(rates) do
				if not skinIds[r.id] then rows[#rows + 1] = { id = r.id, pct = r.pct, quest = quest[r.id] or false } end
			end
		end
	end
	table.sort(rows, byChance)
	table.sort(skin, byChance)
	return { id = id, name = raw[4], lo = raw[5], hi = raw[6], rows = rows, skin = skin, source = source }
end

-- Stoffgegenstaende (Find.CLOTH wird von Find.beuteInit hier eingesetzt); ohne Eintrag leer
B.CLOTH = {}
B.RARE = 0.1 -- Chancen darunter werden nicht einzeln gelistet, nur gezaehlt

-- Zeilen fuer das Fenster: { kind = "item", id, pct, quest, prof } und { kind = "head", text, prof }.
-- Reihenfolge: Kuerschnern, Stoff (aus den Zeilen herausgenommen, nie doppelt), dann "Weitere Beute:" und der Rest;
-- ohne Berufsbloecke beginnt die Liste gleich mit den Drops. prof markiert die Zeilen der beiden Berufsbloecke.
function B.lines(model)
	local out, cloth, rest, skin, rare = {}, {}, {}, {}, 0
	for _, r in ipairs(model.skin) do
		if r.pct < B.RARE then rare = rare + 1 else skin[#skin + 1] = r end
	end
	for _, r in ipairs(model.rows) do
		if r.pct < B.RARE then rare = rare + 1
		elseif B.CLOTH[r.id] and not r.quest then cloth[#cloth + 1] = r
		else rest[#rest + 1] = r end
	end
	if #skin > 0 then
		out[#out + 1] = { kind = "head", text = "Kürschnern:", prof = true }
		for _, r in ipairs(skin) do out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = false, prof = true } end
	end
	if #cloth > 0 then
		out[#out + 1] = { kind = "head", text = "Stoff:", prof = true }
		for _, r in ipairs(cloth) do out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = false, prof = true } end
	end
	if #out > 0 and #rest > 0 then out[#out + 1] = { kind = "head", text = "Weitere Beute:" } end
	for _, r in ipairs(rest) do out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = r.quest } end
	if rare > 0 then
		out[#out + 1] = { kind = "note", text = "+ " .. rare .. (rare == 1 and " seltener Gegenstand" or " seltene Gegenstände") .. " unter 0.1 %" }
	end
	return out
end

function B.title(name, lo, hi)
	local t = "Beute: " .. ((name and name ~= "") and tostring(name) or "?")
	if type(lo) == "number" and type(hi) == "number" then
		t = t .. " (Stufe " .. (lo == hi and lo or (lo .. "-" .. hi)) .. ")"
	end
	return t
end

function B.chanceText(pct)
	return string.format("%.1f%%", pct)
end

function B.footer(model)
	if model.source == "forever" then
		if model.kills and model.kills < B.MIN_KILLS then
			return "Daten: Everloot (WoW Forever), erst " .. model.kills .. " Kills gemessen"
		end
		return "Daten: Everloot (WoW Forever)"
	end
	return "Daten: Klassik-Schätzung (CMaNGOS)"
end

B.NODATA = "Für diesen Gegner gibt es noch keine Beutedaten."

function B.inCombat()
	if InCombatLockdown and InCombatLockdown() then return true end
	if UnitAffectingCombat and UnitAffectingCombat("player") then return true end
	return false
end

-- Ein Linksklick auf eine Einheit: guid (oder nil), now in Sekunden, name (Name der Einheit im Client). Gibt true zurueck, wenn
-- dieser Klick der zweite war und das Fenster geoeffnet wurde. Im Kampf und bei Nicht-Gegnern wird nichts gemerkt.
function B.click(guid, now, name)
	if B.inCombat() then B.last = nil; return false end
	if not B.npcId(guid) then B.last = nil; return false end
	local last = B.last
	if last and last.guid == guid and now - last.t <= B.WINDOW then
		B.last = nil
		B.show(B.npcId(guid), name)
		return true
	end
	B.last = { guid = guid, t = now }
	return false
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Fenster

local function itemInfo(id)
	local gi = GetItemInfo or (C_Item and C_Item.GetItemInfo)
	local name, _, quality, _, _, _, _, _, _, tex
	if gi then name, _, quality, _, _, _, _, _, _, tex = gi(id) end
	if not tex then
		if C_Item and C_Item.GetItemIconByID then tex = C_Item.GetItemIconByID(id)
		elseif GetItemIcon then tex = GetItemIcon(id) end
	end
	return name, quality, tex
end

local function colorOf(quality)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

function B.refreshSoon()
	if B.pending then return end
	B.pending = true
	local function go()
		B.pending = false
		if B.win and B.win:IsShown() then B.fill() end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0.15, go) else go() end
end

local function rowEnter(self)
	if not self.itemId then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(self.itemId)
	GameTooltip:Show()
end

local function rowLeave() GameTooltip:Hide() end

function B.scroll(delta)
	local f = B.win
	if not f or not f.lines then return end
	local maxOff = math.max(0, #f.lines - B.VISIBLE)
	local off = (f.offset or 0) - delta * 3
	if off < 0 then off = 0 elseif off > maxOff then off = maxOff end
	if off ~= f.offset then f.offset = off; B.fill() end
end

function B.build_window()
	if B.win then return B.win end
	local f = CreateFrame("Frame", B.NAME, UIParent, "BackdropTemplate")
	f:SetSize(360, 52 + B.VISIBLE * B.ROW + 30)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:EnableMouseWheel(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetScript("OnMouseWheel", function(_, delta) B.scroll(delta) end)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f:SetBackdropColor(0, 0, 0, 0.9)
	end
	tinsert(UISpecialFrames, B.NAME) -- Esc schliesst
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.title:SetPoint("TOPLEFT", 12, -12)
	f.title:SetWidth(310)
	f.title:SetJustifyH("LEFT")
	if f.title.SetWordWrap then f.title:SetWordWrap(false) end
	f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	f.close:SetPoint("TOPRIGHT", 0, 0)
	f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.empty:SetPoint("TOPLEFT", 14, -44)
	f.empty:SetWidth(332)
	f.empty:SetJustifyH("LEFT")
	f.empty:Hide()
	f.foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.foot:SetPoint("BOTTOMLEFT", 14, 10)
	f.foot:SetJustifyH("LEFT")
	f.rows = {}
	for i = 1, B.VISIBLE do
		local r = CreateFrame("Button", nil, f)
		r:SetSize(332, B.ROW)
		r:SetPoint("TOPLEFT", 14, -40 - (i - 1) * B.ROW)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(B.ROW - 2, B.ROW - 2)
		r.icon:SetPoint("LEFT", 0, 0)
		r.chance = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		r.chance:SetPoint("RIGHT", 0, 0)
		r.chance:SetWidth(56)
		r.chance:SetJustifyH("RIGHT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
		r.text:SetPoint("RIGHT", r.chance, "LEFT", -4, 0)
		r.text:SetJustifyH("LEFT")
		if r.text.SetWordWrap then r.text:SetWordWrap(false) end
		r.band = r:CreateTexture(nil, "BACKGROUND")
		r.band:SetAllPoints(r)
		r.band:SetColorTexture(1, 0.82, 0, 0.10)
		r.band:Hide()
		r:SetScript("OnEnter", rowEnter)
		r:SetScript("OnLeave", rowLeave)
		f.rows[i] = r
	end
	f:SetScript("OnShow", function(self) if self.RegisterEvent then self:RegisterEvent("GET_ITEM_INFO_RECEIVED") end end)
	f:SetScript("OnHide", function(self)
		if self.UnregisterEvent then self:UnregisterEvent("GET_ITEM_INFO_RECEIVED") end
		GameTooltip:Hide()
	end)
	f:SetScript("OnEvent", function() B.refreshSoon() end)
	f:Hide()
	B.win = f
	return f
end

-- Zeilen fuellen (sichtbarer Ausschnitt ab f.offset); Gegenstaende ausserhalb des Caches zeigen "Lade ..."
function B.fill()
	local f = B.win
	if not f or not f.lines then return end
	local lines = f.lines
	local off = f.offset or 0
	for i = 1, B.VISIBLE do
		local r, l = f.rows[i], lines[off + i]
		if r.band then if l and l.prof then r.band:Show() else r.band:Hide() end end
		if not l then
			r:Hide()
			r.itemId = nil
		elseif l.kind == "note" then
			r.itemId = nil
			r.icon:Hide()
			r.chance:SetText("")
			r.text:SetText(l.text)
			r.text:SetTextColor(0.6, 0.6, 0.6)
			r:Show()
		elseif l.kind == "head" then
			r.itemId = nil
			r.icon:Hide()
			r.chance:SetText("")
			r.text:SetText("|cffffd100" .. l.text .. "|r")
			r.text:SetTextColor(1, 0.82, 0)
			r:Show()
		else
			local name, quality, tex = itemInfo(l.id)
			r.itemId = l.id
			r.icon:Show()
			r.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
			if name then
				local cr, cg, cb = colorOf(quality)
				r.text:SetText(name .. (l.quest and " (Quest)" or ""))
				r.text:SetTextColor(cr, cg, cb)
			else
				r.text:SetText("Lade ...")
				r.text:SetTextColor(0.6, 0.6, 0.6)
				if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, l.id) end
			end
			r.chance:SetText(B.chanceText(l.pct))
			r:Show()
		end
	end
end

-- Fenster fuer einen Gegner zeigen. name: Name der Einheit im Client (deutsch), sonst der Name aus den Daten.
function B.show(id, name)
	local starter, forever
	if B.getData then starter, forever = B.getData() end
	local model = starter and B.build(id, starter, forever)
	local f = B.build_window()
	f.offset = 0
	if not model then
		f.title:SetText(B.title(name or ("Nr. " .. tostring(id))))
		f.lines = {}
		f.empty:SetText(B.NODATA)
		f.empty:Show()
		f.foot:SetText("")
	else
		f.title:SetText(B.title(name or model.name, model.lo, model.hi))
		f.lines = B.lines(model)
		if #f.lines == 0 then
			f.empty:SetText(B.NODATA)
			f.empty:Show()
		else
			f.empty:Hide()
		end
		f.foot:SetText(B.footer(model))
	end
	f.model = model
	B.fill()
	f:Show()
end

function B.hide()
	if B.win and B.win:IsShown() then B.win:Hide() end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Ereignisse

-- Linksklick: nur auf die Spielwelt (Mausfokus WorldFrame, nicht auf Oberflaeche), Einheit unter der Maus.
function B.mouseDown(button)
	if button ~= "LeftButton" then return end
	local focus
	if GetMouseFoci then
		local t = GetMouseFoci()
		focus = t and t[1]
	elseif GetMouseFocus then
		focus = GetMouseFocus()
	end
	if focus and focus ~= WorldFrame then B.last = nil; return end
	local guid = UnitGUID and UnitGUID("mouseover")
	if guid and UnitIsFriend and UnitIsFriend("player", "mouseover") then guid = nil end -- Freundliche (Haendler, Wachen) nicht
	B.click(guid, GetTime(), UnitName and UnitName("mouseover") or nil)
end

-- getData: Find.mobData. Gibt false zurueck, wenn der Betrachter aus bleibt (volles Addon da, oder schon angemeldet).
function B.init(getData)
	if TnnysMobLoot_Starter ~= nil or B.ev then return false end
	B.getData = getData
	local ev = CreateFrame("Frame")
	B.ev = ev
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	local okMouse = pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_DOWN")
	ev:SetScript("OnEvent", function(_, event, ...)
		if event == "PLAYER_REGEN_DISABLED" then B.hide()
		elseif event == "GLOBAL_MOUSE_DOWN" then pcall(B.mouseDown, ...) end
	end)
	if not okMouse and WorldFrame and WorldFrame.HookScript then
		WorldFrame:HookScript("OnMouseDown", function(_, button) pcall(B.mouseDown, button) end)
	end
	return true
end

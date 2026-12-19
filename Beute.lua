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
-- Seide, die zur Schneiderei gehoert, aber nicht in Find.CLOTH steht
B.SILK = { [3182] = true, [4337] = true, [10285] = true, [14227] = true, [14256] = true }
-- Rohe Kochzutaten, die Gegner fallen lassen (nur Nummern aus den Beutetabellen von MobData.lua)
B.COOK = {
	[723] = true, [729] = true, [750] = true, [769] = true, [1015] = true, [1080] = true, [1081] = true, [2672] = true, [2673] = true, [2674] = true, [2677] = true, [2886] = true,
	[2924] = true, [3173] = true, [3667] = true, [3712] = true, [3730] = true, [3731] = true, [4603] = true, [4655] = true, [4739] = true, [5465] = true, [5467] = true, [5468] = true,
	[5469] = true, [5470] = true, [5471] = true, [5503] = true, [5504] = true, [6289] = true, [6303] = true, [6308] = true, [6317] = true, [6361] = true, [6362] = true, [7974] = true,
	[8959] = true, [12037] = true, [12184] = true, [12202] = true, [12203] = true, [12204] = true, [12205] = true, [12206] = true, [12207] = true, [12208] = true, [12223] = true, [12237] = true,
	[12622] = true, [12623] = true, [12733] = true, [13853] = true, [15924] = true, [20424] = true
}
-- Lederverarbeitungs-Material, das Gegner fallen lassen (keine Haeute-Erzeugnisse)
B.LWDROP = {
	[5784] = true, [5785] = true, [6470] = true, [6471] = true, [7392] = true, [15412] = true, [15414] = true, [15415] = true, [15416] = true
}

-- Symbole der Berufe (Spieltexturen, nur Pfade) und die Reihenfolge der Bloecke, die Materialien haben
B.ICON = {
	[197] = "Interface\\Icons\\Trade_Tailoring", [165] = "Interface\\Icons\\Trade_LeatherWorking",
	[171] = "Interface\\Icons\\Trade_Alchemy", [164] = "Interface\\Icons\\Trade_BlackSmithing",
	[202] = "Interface\\Icons\\Trade_Engineering", [333] = "Interface\\Icons\\Trade_Engraving",
	[182] = "Interface\\Icons\\Trade_Herbalism", [186] = "Interface\\Icons\\Trade_Mining",
	[393] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", [185] = "Interface\\Icons\\INV_Misc_Food_15",
	[129] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice", [356] = "Interface\\Icons\\Trade_Fishing",
}
B.BLOCKS = { { 197, "Schneiderei" }, { 165, "Lederverarbeitung" }, { 393, "Kürschnerei" }, { 185, "Kochen" }, { 129, "Erste Hilfe" } }

-- Gehoert der Gegenstand (id) zur Berufslinie line? skin: Haeute des Gegners (Satz der Nummern).
local function claims(line, id, skin)
	if line == 393 then return skin[id] == true end
	if line == 197 then return B.CLOTH[id] == true or B.SILK[id] == true end
	if line == 129 then return B.CLOTH[id] == true end
	if line == 185 then return B.COOK[id] == true end
	if line == 165 then return B.LWDROP[id] == true end
	return false
end

-- Standardbesitzer eines Gegenstands, den kein eigener Beruf nimmt
local function defaultLine(id, skin)
	if skin[id] then return 393 end
	if B.CLOTH[id] or B.SILK[id] then return 197 end
	if B.COOK[id] then return 185 end
	if B.LWDROP[id] then return 165 end
	return nil
end

-- Zeilen fuer das Fenster: { kind = "prof", line, text, own, icon }, { kind = "item", id, pct, quest, prof, own },
-- { kind = "line" } (duenne Linie), { kind = "head", text } ("Weitere Beute:") und { kind = "note", text }.
-- profs: Berufe des Charakters { { line, name } } in Reihenfolge von Find.CRAFT_LINES (nil oder leer erlaubt).
-- Erst die eigenen Berufsbloecke, dann die Bloecke der Berufe, die der Charakter nicht hat (own = false), dann die Linie,
-- dann "Weitere Beute:" mit dem Rest. Jeder Gegenstand steht einmal; Questgegenstaende nie in einem Berufsblock.
function B.lines(model, profs)
	local out, rest, rare = {}, {}, 0
	local skinAll, skinSet, pool = {}, {}, {}
	for _, r in ipairs(model.skin) do
		if r.pct < B.RARE then rare = rare + 1 else skinAll[#skinAll + 1] = r; skinSet[r.id] = true end
	end
	for _, r in ipairs(model.rows) do
		if r.pct < B.RARE then rare = rare + 1 else pool[#pool + 1] = r end
	end
	local taken = {}
	local function block(line, name, own, assignDefault)
		local items = {}
		local function add(r)
			if not taken[r.id] then taken[r.id] = true; items[#items + 1] = r end
		end
		if line == 393 then
			for _, r in ipairs(skinAll) do
				if not assignDefault or defaultLine(r.id, skinSet) == 393 then add(r) end
			end
		else
			for _, r in ipairs(pool) do
				if not r.quest and not skinSet[r.id] then
					if assignDefault then
						if defaultLine(r.id, skinSet) == line then add(r) end
					elseif claims(line, r.id, skinSet) then add(r) end
				end
			end
		end
		if #items == 0 then return end
		out[#out + 1] = { kind = "prof", line = line, text = name, own = own, icon = B.ICON[line] }
		for _, r in ipairs(items) do
			out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = false, prof = true, own = own }
		end
	end
	local have = {}
	for _, p in ipairs(profs or {}) do
		if type(p) == "table" and p.line then
			have[p.line] = true
			block(p.line, p.name or "", true, false)
		end
	end
	for _, b in ipairs(B.BLOCKS) do
		if not have[b[1]] then block(b[1], b[2], false, true) end
	end
	for _, r in ipairs(pool) do
		if not taken[r.id] then rest[#rest + 1] = r end
	end
	local nprof = #out
	if nprof > 0 and (#rest > 0 or rare > 0) then out[#out + 1] = { kind = "line" } end
	if nprof > 0 and #rest > 0 then out[#out + 1] = { kind = "head", text = "Weitere Beute:" } end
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
		-- Berufskopf: Symbol 16x16 mit 1 px goldenem Rand aus eigenen Texturen, Name rechts daneben
		r.pIcon = r:CreateTexture(nil, "ARTWORK")
		r.pIcon:SetSize(16, 16)
		r.pIcon:SetPoint("LEFT", 1, 0)
		r.pIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		r.pIcon:Hide()
		r.pEdge = {}
		for k = 1, 4 do
			local e = r:CreateTexture(nil, "BORDER")
			e:SetColorTexture(1, 0.82, 0, 1)
			if k == 1 then
				e:SetPoint("BOTTOMLEFT", r.pIcon, "TOPLEFT", -1, 0); e:SetPoint("BOTTOMRIGHT", r.pIcon, "TOPRIGHT", 1, 0); e:SetHeight(1)
			elseif k == 2 then
				e:SetPoint("TOPLEFT", r.pIcon, "BOTTOMLEFT", -1, 0); e:SetPoint("TOPRIGHT", r.pIcon, "BOTTOMRIGHT", 1, 0); e:SetHeight(1)
			elseif k == 3 then
				e:SetPoint("TOPRIGHT", r.pIcon, "TOPLEFT", 0, 0); e:SetPoint("BOTTOMRIGHT", r.pIcon, "BOTTOMLEFT", 0, 0); e:SetWidth(1)
			else
				e:SetPoint("TOPLEFT", r.pIcon, "TOPRIGHT", 0, 0); e:SetPoint("BOTTOMLEFT", r.pIcon, "BOTTOMRIGHT", 0, 0); e:SetWidth(1)
			end
			e:Hide()
			r.pEdge[k] = e
		end
		r.pname = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		r.pname:SetPoint("LEFT", r.pIcon, "RIGHT", 8, 0)
		r.pname:SetPoint("RIGHT", r, "RIGHT", -4, 0)
		r.pname:SetJustifyH("LEFT")
		if r.pname.SetWordWrap then r.pname:SetWordWrap(false) end
		r.pname:Hide()
		-- Trennlinie: 1 px, mittig in der Zeile
		r.hline = r:CreateTexture(nil, "ARTWORK")
		r.hline:SetColorTexture(1, 0.82, 0, 0.8)
		r.hline:SetPoint("LEFT", r, "LEFT", 4, 0)
		r.hline:SetPoint("RIGHT", r, "RIGHT", -4, 0)
		r.hline:SetHeight(1)
		r.hline:Hide()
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
		if r.band then if l and l.own and (l.prof or l.kind == "prof") then r.band:Show() else r.band:Hide() end end
		if r.pIcon then
			r.pIcon:Hide(); r.pname:Hide(); r.hline:Hide()
			for _, e in ipairs(r.pEdge) do e:Hide() end
		end
		if not l then
			r:Hide()
			r.itemId = nil
		elseif l.kind == "prof" then
			r.itemId = nil
			r.icon:Hide()
			r.chance:SetText("")
			r.text:SetText("")
			r.pIcon:SetTexture(l.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
			r.pIcon:Show()
			local cr, cg, cb = 0.6, 0.6, 0.6
			if l.own then cr, cg, cb = 1, 0.82, 0 end
			for _, e in ipairs(r.pEdge) do e:SetColorTexture(cr, cg, cb, 1); e:Show() end
			r.pname:SetText(l.text)
			r.pname:SetTextColor(cr, cg, cb)
			r.pname:Show()
			r:Show()
		elseif l.kind == "line" then
			r.itemId = nil
			r.icon:Hide()
			r.chance:SetText("")
			r.text:SetText("")
			r.hline:Show()
			r:Show()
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
		local profs
		if B.profs then
			local ok, v = pcall(B.profs)
			if ok and type(v) == "table" then profs = v end
		end
		f.lines = B.lines(model, profs)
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

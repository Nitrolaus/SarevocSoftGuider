-- Gold.lua - was sich zu farmen lohnt (Lua 5.1): rechnet alle Gegner der Beutedaten mit den Preisen des Auktionshauses durch
-- und zeigt die Bestenliste "Beste Beute".
--
-- Geteilt ueber den privaten Namensraum des Addons (priv.Gold), keine Globals. Drei Teile:
--   1. Rechnung: Erloes je Kill fuer jeden Gegner (compute), ueber viele Bilder verteilt (G.work), damit nichts stockt.
--      Ergebnis G.res: was auf dieser Stufe ueblich ist, die Gegner weit darueber (Melder.lua) und die Zeilen der Liste.
--   2. Fenster "Beste Beute" hinter dem Gold-Knopf und dem Knopf im Lootanzeiger: oben allein machbar, darunter im Dungeon. Ein
--      Klick fuehrt hin, ein Rechtsklick zeigt im Lootanzeiger alles, was der Gegner fallen laesst.
--   3. Anschluss ans Addon (G.init).
-- Es zaehlt nur, was sich im Auktionshaus auch verkauft (A.worth in Preise.lua). Haendlerpreise bleiben draussen: Der Client
-- kennt sie nur fuer Gegenstaende, die er schon gesehen hat, das Ergebnis hinge also am Zufall. Alle Chancen sind Schaetzungen.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local G = {}
priv.Gold = G
local A, B = priv.Preise, priv.Beute

G.UNDER, G.OVER = 12, 1 -- "ueblich" sind die Gegner von Stufe - 12 bis Stufe + 1; bis Stufe + 1 gilt einer als allein machbar
G.DEEP = 5 -- im Dungeon bis Stufe + 5
G.CHANCE = 0.5 -- Chancen darunter (Prozent) sind Glueck und kein Ziel: Sie zaehlen im Erloes je Kill, stehen aber nie in der Liste
G.LEAST = 200 -- weniger als 2 Silber je Kill lohnt sich auf keiner Stufe
G.TIMES, G.LOWEST = 3, 2 -- "lohnt sich": so viel Mal der uebliche Erloes; der Regler geht hinunter bis G.LOWEST
G.HIT = 100 -- was weniger als 1 Silber je Kill beitraegt, kommt nicht in die Liste
G.COUNT = 20 -- so viele Exemplare zaehlen beim Vergleich zweier Gegner hoechstens
G.FEW = 4 -- mit weniger Exemplaren ist ein Gegner kein Ziel zum Farmen
G.ROWS = 10 -- Zeilen je Block; so ist die Ueberschrift des zweiten beim Oeffnen schon zu sehen
G.KILLS = 20 -- Forever-Raten gelten ab so vielen Kills (wie im Beutefenster)
G.WAR = { Coldmine = true, Irondeep = true } -- Gegner im Alteractal; Polestar legt sie ins offene Land
G.NAME = "SarevocSoftGuiderGold"

-- ---------------------------------------------------------------------------------------------------------------------
-- 1. Rechnung

local clock = GetTimePreciseSec or GetTime

-- Vorsichtiger Erloes wie A.worth; hat der SoftGuider selbst keinen Preis, zaehlt der von Auctionator
function G.worth(item, link)
	local w = A.worth(item, link)
	if w then return w end
	local p = G.o.auctionator(item)
	return p and { price = p, low = p } or nil
end

-- Je Stueck nach der Gebuehr, 0 fuer alles ohne Preis und alles, was sich kaum verkauft, kaum angeboten wird oder ungewiss ist
function G.value(item)
	local w = G.worth(item)
	return w and not (w.rare or w.few or w.blind) and A.net(w.price) or 0
end

-- Merker: aendert sich mit den Preisen, der Stufe und dem Kuerschnern; nil ohne Preise
function G.key()
	local stamp = A.stamp() or (G.o.auctionator() and "a")
	if not stamp then return nil end
	local cap, skins = G.o.skinCap()
	return table.concat({ stamp, UnitLevel("player") or 1, skins and cap or 0, A.sale and 1 or 0 }, ":")
end

-- Was Polestar ueber einen Gegner weiss, soweit es hier gebraucht wird, oder false. Wer zu einer Fraktion gehoert (Wachen,
-- Haendler), ist kein Ziel. open: normaler Gegner im offenen Land
local function place(C, id)
	local r = C.Npc(id)
	if type(r) ~= "table" or r.faction then return false end
	local inst = r.instance ~= "" and r.instance or nil
	local n = type(r.spawns) == "table" and #r.spawns or 0
	return { name = r.name, lo = r.level, hi = r.levelMax or r.level, inst = inst, wing = r.wing, rare = r.rare and true or false,
		n = r.spawnCount or n, open = not (inst or r.elite or r.boss) and n > 0 }
end

-- Eine Rechnung als Coroutine. Kein pcall um pause(): In Lua 5.1 darf ein yield nicht durch einen C-Aufruf.
local function compute(C, starter, forever, key)
	local level = UnitLevel("player") or 1
	local cap, skins = G.o.skinCap()
	local count = 0
	local function pause()
		count = count + 1
		if count >= 200 or clock() >= G.till then
			count = 0
			coroutine.yield()
		end
	end
	local worth, places, kinds = {}, {}, {}
	local function value(item)
		local v = worth[item]
		if not v then v = G.value(item); worth[item] = v end
		return v
	end
	local function where(id)
		if places[id] == nil then places[id] = place(C, id) end
		return places[id]
	end

	-- Beute eines Gegners in zwei Listen, die jedes Mal wiederverwendet werden: Forever-Raten bei genug Kills und passendem
	-- Namen, sonst die Klassik-Schaetzung ohne Questgegenstaende; fuer Kuerschner dazu, was die Haut bringt. Ein einzelner Fund
	-- in Forever kann Zufall sein (weltweite Beute), er zaehlt nur so viel wie die Klassik-Schaetzung.
	local items, pcts, n, hide = {}, {}, 0, {}
	local function add(item, pct)
		n = n + 1
		items[n], pcts[n] = tonumber(item), tonumber(pct)
	end
	local function read(raw, f, hi)
		n = 0
		local kills, skin = 0, raw and type(raw[2]) == "string" and raw[2] or ""
		local old = raw and type(raw[1]) == "string" and raw[1] or ""
		if f and type(f[2]) == "string" and (not raw or tostring(f[1]):lower() == tostring(raw[4]):lower()) then
			for item, pct, got, k in f[2]:gmatch("(%d+):([%d%.]+):(%d+):(%d+)") do
				add(item, got == "1" and (("," .. old):match("," .. item .. ":([%d%.]+)") or 0) or pct)
				kills = math.max(kills, tonumber(k))
			end
		end
		if kills >= G.KILLS then
			for item in skin:gmatch("(%d+):") do hide[tonumber(item)] = true end
			for i = 1, n do if hide[items[i]] then pcts[i] = 0 end end
			for k in pairs(hide) do hide[k] = nil end
		else
			n = 0
			for item, pct, flag in old:gmatch("(%d+):([%d%.]+):?(%a*)") do
				if flag ~= "q" then add(item, pct) end
			end
		end
		if skins and hi and hi <= cap then
			for item, pct in skin:gmatch("(%d+):([%d%.]+)") do add(item, pct) end
		end
	end

	-- Alle Gegner: Erloes je Kill, der beste Gegenstand, und jeder Treffer, der in die Liste kommen koennte
	local all, range, hits = {}, {}, {}
	local function one(id, raw, f)
		local war = (raw and raw[4] or f and f[1] or ""):match("^%a+")
		if G.WAR[war] then return end
		local lo, hi = raw and raw[5], raw and raw[6]
		if type(hi) ~= "number" then
			local p = where(id)
			lo, hi = p and p.lo, p and p.hi
		end
		if type(hi) ~= "number" or hi > level + G.DEEP then return end
		read(raw, f, hi)
		local m = { id = id, v = 0, k = 0, lo = lo or hi, hi = hi }
		for i = 1, n do
			local v, pct = value(items[i]), pcts[i]
			local k = v * pct / 100
			m.v = m.v + k
			if k > m.k then m.k, m.item, m.pct, m.net = k, items[i], pct, v end
			if k >= G.HIT and pct >= G.CHANCE then hits[#hits + 1] = { k = k, item = items[i], pct = pct, net = v, mob = m } end
		end
		if hi <= level + G.OVER then
			all[#all + 1] = m
			if hi >= level - G.UNDER then range[#range + 1] = m end
		end
	end
	for id, raw in pairs(starter) do one(id, raw, forever[id]); pause() end
	for id, f in pairs(forever) do
		if not starter[id] then one(id, nil, f); pause() end
	end

	-- Was auf dieser Stufe ueblich ist: die Mitte aller normalen Gegner im offenen Land
	local usual = {}
	for _, m in ipairs(range) do
		local p = where(m.id)
		if p and p.open then usual[#usual + 1] = m.v end
		pause()
	end
	table.sort(usual)
	local res = { key = key, level = level, mid = usual[math.ceil(#usual / 2)] or 0, mobs = {}, sales = A.sale ~= nil }

	local floor = math.max(res.mid * G.LOWEST, G.LEAST)
	for _, m in ipairs(all) do
		if m.v >= floor then
			local p = where(m.id)
			if p and p.open then
				m.name, m.rare = p.name, p.rare or p.n < G.FEW
				res.mobs[m.id] = m
			end
			pause()
		end
	end

	-- Bestenliste: je Gegenstand der Gegner, bei dem Chance mal Anzahl am groessten ist
	local best = { open = {}, inst = {} }
	for _, h in ipairs(hits) do
		local p, kind = where(h.mob.id), nil
		if p and p.open then
			kind = h.mob.hi <= level + G.OVER and not p.rare and p.n >= G.FEW and "open" or nil
		elseif p and p.inst then
			if kinds[p.inst] == nil then kinds[p.inst] = (C.Instance(p.inst) or {}).kind or false end
			kind = kinds[p.inst] == "dungeon" and "inst" or nil
		end
		if kind then
			h.score = h.pct * (kind == "open" and math.min(p.n, G.COUNT) or 1)
			local b = best[kind][h.item]
			if not b or h.score > b.score or (h.score == b.score and h.mob.id < b.mob.id) then best[kind][h.item] = h end
		end
		pause()
	end
	for kind, set in pairs(best) do
		local list = {}
		for _, h in pairs(set) do list[#list + 1] = h end
		table.sort(list, function(a, b)
			if a.k ~= b.k then return a.k > b.k end
			return a.item < b.item
		end)
		local rows = {}
		for i = 1, math.min(#list, G.ROWS) do
			local h, p = list[i], where(list[i].mob.id)
			rows[i] = { item = h.item, net = h.net, pct = h.pct, k = h.k, id = h.mob.id, name = p.name, lo = h.mob.lo, hi = h.mob.hi,
				inst = p.inst, wing = p.wing, map = kind == "open" and G.o.homeMap(h.mob.id) or nil }
		end
		res[kind] = rows
	end
	G.res = res
end

-- Rechnen, falls sich etwas geaendert hat. Liefert true, solange noch nicht fertig gerechnet ist.
function G.want()
	local key = G.key()
	if not key then
		G.stop()
		G.res = nil
		return false
	end
	if G.job and G.jobKey == key then return true end
	if G.res and G.res.key == key or G.bad == key then return false end
	local starter, forever = G.o.mobData()
	local C = G.o.codex()
	if not (starter and starter.npc and C and C.Load()) then return false end -- im Kampf laedt Polestar sein Verzeichnis nicht nach
	G.jobKey = key
	G.job = coroutine.create(function() compute(C, starter.npc, forever and forever.npc or {}, key) end)
	G.driver:Show()
	return true
end

function G.stop()
	G.job = nil
	G.driver:Hide()
end

-- Ein Haeppchen von hoechstens ms Millisekunden
function G.work(ms)
	if not G.job then return end
	G.till = clock() + ms / 1000
	local ok, err = coroutine.resume(G.job)
	if ok and coroutine.status(G.job) ~= "dead" then return end
	G.stop()
	if not ok then
		G.bad = G.jobKey -- mit denselben Preisen nicht noch einmal versuchen
		G.o.say("error", "Die Gold-Rechnung ging nicht: " .. tostring(err))
	end
	if G.win and G.win:IsShown() then G.refresh() end
	if ok and G.done then G.done() end
end

-- Ab diesem Erloes je Kill (Kupfer) lohnt sich ein Gegner, times wie im Regler; nil, solange nicht gerechnet ist
function G.limit(times)
	return G.res and math.max(G.res.mid * (times or G.TIMES), G.LEAST) or nil
end

-- Der Gegner, wenn er sich lohnt: { v = Kupfer je Kill, item, pct, net, name, lo, hi, rare }
function G.mob(id, times)
	local m = G.res and G.res.mobs[id]
	return m and m.v >= G.limit(times) and m or nil
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 2. Fenster "Beste Beute"

G.ROW, G.BAND = 36, 22 -- Hoehe einer Zeile und einer Blockueberschrift
G.BLOCKS = { { "open", "Allein machbar" }, { "inst", "Im Dungeon" } }
G.X = { name = 42, net = 342, pct = 426, k = 492, who = 572 } -- Beginn der Spalten im Zeilenbereich
G.HEADS = { { 4, "Gegenstand" }, { G.X.net, "Bringt" }, { G.X.pct, "Chance" }, { G.X.k, "je Kill" }, { G.X.who, "Gegner und Ort" } }
G.NOPRICE = "Noch keine Preise. Öffne einmal das Auktionshaus und lass es offen, bis im Chat \"Auktionshaus gelesen\" steht. Oder starte den SoftGuider Preisholer, er liegt mit im Download, und danach WoW neu."
G.NOSALES = "Ohne Verkaufszahlen zählt hier nur, wovon gerade mindestens " .. A.MANY .. " Stück im Auktionshaus liegen. Genauer wird es mit dem SoftGuider Preisholer ab 1.1.0, der bringt sie mit."
G.BLIND = "Deiner Preisliste aus dem Netz fehlen noch die Verkaufszahlen. Der SoftGuider Preisholer bringt sie ab Fassung 1.1.0 beim nächsten Abruf mit. Oder öffne das Auktionshaus und lass es offen, bis im Chat \"Auktionshaus gelesen\" steht."
G.OLD = "Deine Preise stammen noch aus der vorigen Fassung, ohne Mengen. Öffne einmal das Auktionshaus und lass es offen, bis im Chat \"Auktionshaus gelesen\" steht, dann füllt sich die Liste."

-- Geld wie im Lootanzeiger, ab 1 Silber ohne Kupfer
function G.money(c)
	return B.money(c >= 100 and c - c % 100 or c)
end

-- 0.75 -> "0,75 %", 2.13 -> "2,1 %", 40.2 -> "40 %"
function G.percent(p)
	local s = (p < 1 and "%.2f" or p < 10 and "%.1f" or "%.0f"):format(p)
	if s:find(".", 1, true) then s = s:gsub("%.?0+$", "") end
	return (s:gsub("%.", ",")) .. " %"
end

-- Schrift auf f, mit Breite einzeilig und linksbuendig
local function words(f, font, point, x, y, width, str)
	local t = f:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint(point, f, point, x, y)
	if width then
		t:SetWidth(width)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
	end
	t:SetText(str or "")
	return t
end

local function newRow()
	local r = CreateFrame("Button", nil, G.win.child)
	r:SetSize(800, G.ROW)
	r.bg = r:CreateTexture(nil, "BACKGROUND")
	r.bg:SetAllPoints()
	r.bg:SetColorTexture(1, 1, 1, 0.04)
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	r.edge = r:CreateTexture(nil, "BORDER") -- 1 px Rand in der Farbe der Seltenheit
	r.edge:SetSize(29, 29)
	r.edge:SetPoint("LEFT", r, "LEFT", 5, 0)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(27, 27)
	r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.name = words(r, "GameFontNormal", "LEFT", G.X.name, 0, 292)
	r.net = words(r, "GameFontNormal", "LEFT", G.X.net, 0, 80)
	r.pct = words(r, "GameFontHighlight", "LEFT", G.X.pct, 0, 62)
	r.k = words(r, "GameFontNormal", "LEFT", G.X.k, 0, 76)
	r.who = words(r, "GameFontHighlight", "TOPLEFT", G.X.who, -5, 226)
	r.place = words(r, "GameFontNormalSmall", "TOPLEFT", G.X.who, -20, 226)
	r.place:SetTextColor(0.67, 0.67, 0.67)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink("item:" .. self.row.item)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self, button) G.click(self.row, button) end)
	return r
end

local function fillRow(r, row, odd)
	r.row = row
	r.bg:SetShown(not odd)
	local inf = B.itemInfo(row.item)
	local cr, cg, cb = 0.6, 0.6, 0.6
	if inf then cr, cg, cb = B.colorOf(inf.quality) else B.request(row.item) end
	r.edge:SetColorTexture(cr, cg, cb, 1)
	r.icon:SetTexture(inf and inf.icon or B.iconOf(row.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
	r.name:SetText(inf and inf.name or "Lade ...")
	r.name:SetTextColor(cr, cg, cb)
	r.net:SetText(G.money(row.net))
	r.pct:SetText(G.percent(row.pct))
	r.k:SetText(G.money(row.k))
	r.who:SetText(row.name)
	r.place:SetText(G.o.place(row))
	r:Show()
end

-- Linksklick: hinfuehren lassen. Rechtsklick: alles, was dieser Gegner fallen laesst (nicht neben dem vollen Tnny's Mob Loot,
-- dort bleibt der Lootanzeiger aus).
function G.click(row, button)
	if button == "RightButton" then
		if not B.ev then return end
		G.win:Hide()
		B.show(row.id, row.name)
	elseif G.o.go(row) then
		G.win:Hide()
	end
end

-- Wofuer der Weg zu einem Gegner aus der Liste gut ist, als Satz fuer die Fuehrung; nil, solange nicht gerechnet ist
function G.hint(id)
	for _, r in ipairs(G.res and G.res.open or {}) do
		local inf = r.id == id and B.itemInfo(r.item)
		if inf then return " " .. inf.name .. ": Chance " .. G.percent(r.pct) .. ", bringt " .. B.money(r.net - r.net % 100, true) .. "." end
	end
end

function G.refresh()
	local f = G.win
	local busy, res = G.want(), G.res
	local note, blind = nil, A.blind(A.store())
	if not G.key() then note = G.NOPRICE
	elseif not res then note = busy and "Rechnet ..." or InCombatLockdown() and "Rechnet nach dem Kampf ..." or "Die Rechnung ging nicht."
	elseif blind then note = blind == "netz" and G.BLIND or G.OLD
	elseif #res.open + #res.inst == 0 then note = (A.stamp() or res.mid > 0) and "Für deine Stufe bringt gerade nichts besonders viel." or G.NOPRICE
	elseif not res.sales then note = G.NOSALES end
	f.info:SetText("Stufe " .. (UnitLevel("player") or 1) .. "  -  Wert nach Gebühr" .. (res and res.sales and "  -  nur, was sich auch verkauft" or "")
		.. "  -  Chancen geschätzt  -  " .. A.state())
	f.note:SetText(note or "")
	f.credit:SetText(A.credit() or "")
	local y, n = note and 40 or 0, 0
	for i, b in ipairs(G.BLOCKS) do
		local rows = res and res[b[1]] or {}
		f.bands[i]:SetShown(#rows > 0)
		if #rows > 0 then
			f.bands[i]:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -y)
			y = y + G.BAND + 4
			for k, row in ipairs(rows) do
				n = n + 1
				if not f.rows[n] then f.rows[n] = newRow() end
				f.rows[n]:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -y)
				fillRow(f.rows[n], row, k % 2 == 1)
				y = y + G.ROW
			end
			y = y + 6
		end
	end
	for i = n + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(y, 1))
end

local function build()
	local f = B.newWindow(G.NAME, 600, "Beste Beute", 200)
	G.win = f
	words(f, GameFontNormalHuge and "GameFontNormalHuge" or "GameFontNormalLarge", "TOPLEFT", 20, -30, 780, "Was für dich gerade das meiste Gold bringt")
	f.info = words(f, "GameFontHighlightSmall", "TOPLEFT", 20, -58, 810)
	f.info:SetTextColor(0.7, 0.7, 0.7)
	for _, h in ipairs(G.HEADS) do words(f, "GameFontNormal", "TOPLEFT", 20 + h[1], -80, nil, h[2]) end
	local line = f:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.35)
	line:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -98)
	line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, -98)
	line:SetHeight(1)
	f.scroll = CreateFrame("ScrollFrame", G.NAME .. "Scroll", f, "UIPanelScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -103)
	f.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 38)
	f.child = CreateFrame("Frame", nil, f.scroll)
	f.child:SetSize(800, 1)
	f.scroll:SetScrollChild(f.child)
	f.rows, f.bands = {}, {}
	f.note = words(f.child, "GameFontNormal", "TOPLEFT", 4, -4, 790)
	f.note:SetWordWrap(true)
	f.note:SetTextColor(1, 0.6, 0.2)
	for i, b in ipairs(G.BLOCKS) do
		local band = CreateFrame("Frame", nil, f.child)
		band:SetSize(800, G.BAND)
		local bg = band:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(1, 0.82, 0, 0.15)
		words(band, "GameFontNormal", "LEFT", 8, 0, nil, b[2])
		f.bands[i] = band
	end
	local foot = "Klick auf eine Zeile: Polestar führt dich hin" .. (B.ev and "  -  Rechtsklick: alle Beute des Gegners" or "")
	words(f, "GameFontNormal", "BOTTOMLEFT", 20, 17, nil, foot):SetTextColor(0.36, 0.9, 0.36)
	f.credit = words(f, "GameFontDisableSmall", "BOTTOMRIGHT", -20, 18)
	local events = { "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_ENABLED" }
	f:SetScript("OnShow", function(self)
		for _, e in ipairs(events) do self:RegisterEvent(e) end
	end)
	f:SetScript("OnHide", function(self)
		for _, e in ipairs(events) do self:UnregisterEvent(e) end
		GameTooltip:Hide()
	end)
	-- ok false: Den Gegenstand gibt es nicht, neu zeichnen hilft dann nicht. Sonst kommen oft viele auf einmal.
	f:SetScript("OnEvent", function(_, _, _, ok)
		if ok == false or G.pending then return end
		G.pending = true
		C_Timer.After(0.15, function()
			G.pending = false
			G.changed()
		end)
	end)
	f:Hide()
end

function G.show()
	if not G.win then build() end
	G.win:Show()
	G.refresh()
	G.win.scroll:SetVerticalScroll(0)
end

function G.toggle()
	if G.win and G.win:IsShown() then G.win:Hide() else G.show() end
end

-- Neue Preise oder Namen: das offene Fenster neu zeichnen
function G.changed()
	if G.win and G.win:IsShown() then G.refresh() end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 3. Anschluss ans Addon

G.FIRST, G.EVERY = 12, 30 -- Sekunden: nach dem Einloggen bis zur ersten Rechnung, danach so oft nachsehen, ob sich etwas geaendert hat

-- o: say; mobData und codex (Beutedaten, Polestars Verzeichnis); auctionator(id) = dessen Preis, ohne id: ob es ihn gibt;
-- skinCap() = hoechste Stufe zum Kuerschnern, gelernt; homeMap(id) = Karte mit den meisten Exemplaren; place(Zeile) = Ort in
-- Worten; go(Zeile) = hinfuehren lassen, true bei Erfolg
function G.init(o)
	G.o = o
	local d = CreateFrame("Frame")
	G.driver = d
	d:Hide()
	-- Haeppchenweise rechnen; im Kampf nur, wenn das Fenster darauf wartet
	d:SetScript("OnUpdate", function()
		local open = G.win ~= nil and G.win:IsShown()
		if open or not InCombatLockdown() then G.work(open and 10 or 3) end
	end)
	local function look()
		if A.on("farmNote") then G.want() end
	end
	C_Timer.After(G.FIRST, look)
	C_Timer.NewTicker(G.EVERY, look)
end

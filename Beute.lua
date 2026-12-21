-- Beute.lua - der Beute-Betrachter des SoftGuiders (Lua 5.1): Doppelklick auf einen Gegner in der Spielwelt (ausserhalb
-- des Kampfes) zeigt in einem eigenen deutschen Fenster, was er fallen lassen kann.
--
-- Geteilt ueber den privaten Namensraum des Addons (priv.Beute), keine Globals ausser dem Fenster. Drei Teile:
--   1. Logik ohne Client: npcId (Kennung aus der GUID), parse, build (Zeilen aus einem Eintrag der Mobdaten), click
--      (Doppelklick-Zeitfenster, Kampfsperre und eine Sekunde Sperre nach dem Kampf).
--   2. Das Fenster (BackdropTemplate, Tabelle mit Spaltenkoepfen, Filtern und Suche): gepoolte Zeilen im ScrollFrame, Tooltip,
--      Nachladen unbekannter Gegenstaende.
--   3. init: Ereignisse anmelden. Mit dem vollen Addon Tnny's Mob Loot (Global TnnysMobLoot_Starter) bleibt alles aus,
--      es werden weder Ereignisse noch Haken gesetzt.
-- Die Daten kommen aus Find.mobData (volle Daten von Tnny's Mob Loot oder der Auszug aus MobData.lua); hier wird nur gelesen.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local B = {}
priv.Beute = B

B.WINDOW = 0.4 -- Sekunden zwischen zwei Linksklicks auf denselben Gegner
B.AFTER_FIGHT = 1 -- Sekunden nach dem Kampf, in denen der Doppelklick noch gesperrt bleibt (B.fightEnd setzt PLAYER_REGEN_ENABLED)
B.MIN_KILLS = 20 -- Forever-Raten gelten ab so vielen Kills (wie bei der Gold-Suche)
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
		local item, pct, d, k = part:match("^(%d+):([%d%.]+):(%d+):(%d+)$")
		if item then
			k = tonumber(k)
			if k > kills then kills = k end
			rates[#rates + 1] = { id = tonumber(item), pct = tonumber(pct), drops = tonumber(d), kills = k }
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
		for _, r in ipairs(rates) do rows[#rows + 1] = { id = r.id, pct = r.pct, quest = false, drops = r.drops, kills = r.kills } end
		table.sort(rows, byChance)
		return { id = id, name = type(fo[1]) == "string" and fo[1] or "", lo = nil, hi = nil, rows = rows, skin = {},
			source = "forever", kills = kills }
	end
	local base = B.parse(raw[1])
	local skin = B.parse(raw[2])
	local quest, skinIds = {}, {}
	for _, r in ipairs(base) do if r.quest then quest[r.id] = true end end
	for _, r in ipairs(skin) do skinIds[r.id] = true end
	local rows, source, srcKills = base, "starter", nil
	local f = forever and forever.npc and forever.npc[id]
	if type(f) == "table" and type(f[1]) == "string" and type(f[2]) == "string" and type(raw[4]) == "string"
		and f[1]:lower() == raw[4]:lower() then
		local rates, kills = foreverRates(f[2])
		if kills >= B.MIN_KILLS then
			rows, source, srcKills = {}, "forever", kills
			for _, r in ipairs(rates) do
				if not skinIds[r.id] then
					rows[#rows + 1] = { id = r.id, pct = r.pct, quest = quest[r.id] or false, drops = r.drops, kills = r.kills }
				end
			end
		end
	end
	table.sort(rows, byChance)
	table.sort(skin, byChance)
	return { id = id, name = raw[4], lo = raw[5], hi = raw[6], rows = rows, skin = skin, source = source, kills = srcKills }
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

-- Sortierschluessel einer Spalte fuer einen Gegenstand r mit Infos inf (nil, wenn die Spalte unbekannt ist)
function B.sortKey(col, r, inf)
	if col == "name" then return (inf.name or ""):lower() end
	if col == "quality" then return inf.quality or 0 end
	if col == "level" then return inf.minLevel or 0 end
	if col == "chance" then return r.pct end
	if col == "kills" then return r.pct > 0 and math.floor(100 / r.pct + 0.5) or 0 end
	if col == "value" then return (inf.price or 0) * r.pct / 100 end
	if col == "source" then return r.drops and 0 or 1 end
	return nil
end

-- Hat der Charakter Kuerschnerei (Linie 393)? profs wie bei B.lines.
function B.skinner(profs)
	for _, p in ipairs(profs or {}) do
		if type(p) == "table" and p.line == 393 then return true end
	end
	return false
end

-- Zeilen fuer das Fenster: { kind = "prof", line, text, own, icon }, { kind = "item", id, pct, quest, prof, own, drops, kills },
-- { kind = "line" } (duenne Linie), { kind = "head", text } ("Weitere Beute:") und { kind = "note", text }.
-- profs: Berufe des Charakters { { line, name } } in Reihenfolge von Find.CRAFT_LINES (nil oder leer erlaubt).
-- Erst die eigenen Berufsbloecke (Hauptberufe, dann Kochen, Erste Hilfe, Angeln wie Find.CRAFT_LINES), dann die Linie,
-- dann "Weitere Beute:" mit dem Rest; fremde Berufe bekommen keinen Block, Haeute ohne Kuerschnerei fehlen. Jeder Gegenstand steht einmal; Questgegenstaende nie in einem Berufsblock.
-- opts (optional): { sort = Spaltenschluessel, desc = bool, minQuality = Zahl, typ = Untertyp, search = Text,
-- info = function(id) -> { name, quality, subType, minLevel, price } oder nil }. Filter und Sortierung gelten in jedem Block;
-- Gegenstaende ohne Infos bestehen jeden Filter und stehen beim Sortieren hinten. Die Berufsbloecke bleiben oben.
function B.lines(model, profs, opts)
	if type(opts) ~= "table" then opts = nil end
	local out, rest, rare = {}, {}, 0
	local skinAll, skinSet, pool = {}, {}, {}
	local memo = {}
	local function info(id)
		if not opts or not opts.info then return nil end
		local v = memo[id]
		if v == nil then v = opts.info(id) or false; memo[id] = v end
		return v or nil
	end
	local needle = opts and type(opts.search) == "string" and opts.search ~= "" and opts.search:lower() or nil
	local function passes(r)
		if not opts then return true end
		local inf = info(r.id)
		if not inf then return true end
		if opts.minQuality and inf.quality and inf.quality < opts.minQuality then return false end
		if opts.typ and inf.subType ~= opts.typ then return false end
		if needle and not (inf.name or ""):lower():find(needle, 1, true) then return false end
		return true
	end
	local function order(items)
		if not opts or not opts.sort or #items < 2 then return end
		local keys = {}
		for _, r in ipairs(items) do
			local inf = info(r.id)
			if inf then keys[r.id] = B.sortKey(opts.sort, r, inf) end
		end
		local desc = opts.desc and true or false
		table.sort(items, function(a, b)
			local ka, kb = keys[a.id], keys[b.id]
			if (ka == nil) ~= (kb == nil) then return ka ~= nil end
			if ka ~= nil and ka ~= kb then
				if desc then return ka > kb end
				return ka < kb
			end
			if a.pct ~= b.pct then return a.pct > b.pct end
			return a.id < b.id
		end)
	end
	local skinner = B.skinner(profs)
	for _, r in ipairs(skinner and model.skin or {}) do
		if r.pct < B.RARE then rare = rare + 1 else skinAll[#skinAll + 1] = r; skinSet[r.id] = true end
	end
	for _, r in ipairs(model.rows) do
		if r.pct < B.RARE then rare = rare + 1 else pool[#pool + 1] = r end
	end
	local taken = {}
	local function block(line, name, own, assignDefault)
		local items = {}
		local function add(r)
			if not taken[r.id] then
				taken[r.id] = true
				if passes(r) then items[#items + 1] = r end
			end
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
		order(items)
		out[#out + 1] = { kind = "prof", line = line, text = name, own = own, icon = B.ICON[line] }
		for _, r in ipairs(items) do
			out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = false, prof = true, own = own, drops = r.drops, kills = r.kills }
		end
	end
	local have = {}
	for _, p in ipairs(profs or {}) do
		if type(p) == "table" and p.line then
			have[p.line] = true
			block(p.line, p.name or "", true, false)
		end
	end
	-- Seit 1.23.0 keine Bloecke fuer Berufe, die der Charakter nicht hat (Ju: "brauche ich ledersachen nicht zu sehen"):
	-- deren Material steht unter "Weitere Beute", Haeute ohne Kuerschnerei gar nicht (die gibt es nur beim Kuerschnen).
	for _, r in ipairs(pool) do
		if not taken[r.id] then
			if passes(r) then rest[#rest + 1] = r end
		end
	end
	order(rest)
	local nprof = #out
	if nprof > 0 and (#rest > 0 or rare > 0) then out[#out + 1] = { kind = "line" } end
	if nprof > 0 and #rest > 0 then out[#out + 1] = { kind = "head", text = "Weitere Beute:" } end
	for _, r in ipairs(rest) do out[#out + 1] = { kind = "item", id = r.id, pct = r.pct, quest = r.quest, drops = r.drops, kills = r.kills } end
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
	if B.fightEnd and now - B.fightEnd < B.AFTER_FIGHT then B.last = nil; return false end -- kurz nach dem Kampf (Pluendern)
	local id, key = B.readable(guid) and B.npcId(guid), guid
	if not id and not B.readable(guid) then -- Dungeon: Kennung verborgen, Gegner ueber den Namen suchen
		name = B.readable(name) and name or nil
		id = name and B.byName(name)
		key = name and ("name:" .. name)
		if name and not id then B.last = nil; B.notFound(name); return false end
	end
	if not id then B.last = nil; return false end
	local last = B.last
	if last and last.guid == key and now - last.t <= B.WINDOW then
		B.last = nil
		B.show(id, name)
		return true
	end
	B.last = { guid = key, t = now }
	return false
end

-- Lesbar: ein gewoehnlicher Text (im Dungeon gibt der Client verborgene Werte zurueck, die man nicht vergleichen darf)
function B.readable(v)
	if v == nil then return false end
	if issecretvalue and issecretvalue(v) then return false end
	return type(v) == "string" and v ~= ""
end

-- Namensindex: kleingeschriebener Name (englisch aus den Mobdaten, deutsch ueber Polestar) -> Liste der Kennungen.
-- Entsteht beim ersten Bedarf, ausserhalb des Kampfes.
function B.nameIndex()
	if B.names then return B.names end
	local starter = B.getData and B.getData()
	if not (starter and starter.npc) then return nil end
	local idx = {}
	local function add(n, id)
		if type(n) ~= "string" or n == "" then return end
		n = n:lower()
		local t = idx[n]
		if not t then t = {}; idx[n] = t end
		t[#t + 1] = id
	end
	local P = Polestar and Polestar.Names
	local npcName = P and P.Npc
	for id, e in pairs(starter.npc) do
		add(e[4], id)
		if npcName then
			local ok, de = pcall(npcName, id)
			if ok and de ~= e[4] then add(de, id) end
		end
	end
	B.names = idx
	return idx
end

-- Kennung zu einem Namen: bei mehreren Treffern der, dessen Stufe passt, sonst der mit der laengsten Beuteliste.
function B.byName(name)
	local idx = B.nameIndex()
	local list = idx and idx[name:lower()]
	if not list then return nil end
	if #list == 1 then return list[1] end
	local starter = B.getData()
	local lvl
	if UnitLevel then
		local ok, l = pcall(UnitLevel, "mouseover")
		if ok and type(l) == "number" and not (issecretvalue and issecretvalue(l)) and l > 0 then lvl = l end
	end
	local best, bestLen, bestFit
	for _, id in ipairs(list) do
		local e = starter.npc[id]
		local fit = lvl and e[5] and e[6] and lvl >= e[5] and lvl <= e[6] or false
		local len = type(e[1]) == "string" and #e[1] or 0
		if not best or (fit and not bestFit) or (fit == bestFit and len > bestLen) then best, bestLen, bestFit = id, len, fit end
	end
	return best
end

-- Name ohne Daten: einmal je Name eine Zeile im Chat, damit man weiss, dass der Klick ankam
function B.notFound(name)
	B.missing = B.missing or {}
	if B.missing[name] then return end
	B.missing[name] = true
	if print then print("|cff33ff99SoftGuider|r: Beute - zu \"" .. name .. "\" gibt es keine Beutedaten.") end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Fenster

-- Fenstermasse: Zeilenhoehen je Art, Spalten (x = Beginn im Zeilenbereich, w = Breite)
B.H = { item = 36, prof = 30, line = 10, head = 24, note = 24 }
B.COLS = {
	{ key = "name", label = "Gegenstand", x = 44, w = 256, left = true, defDesc = false },
	{ key = "quality", label = "Seltenheit", x = 305, w = 95, defDesc = true },
	{ key = "level", label = "Stufe", x = 405, w = 55, defDesc = true },
	{ key = "chance", label = "Chance", x = 465, w = 65, defDesc = true },
	{ key = "kills", label = "Kills", x = 535, w = 65, defDesc = true },
	{ key = "value", label = "Wert", x = 605, w = 110, defDesc = true },
	{ key = "source", label = "Quelle", x = 720, w = 78, defDesc = false },
}
B.COLBY = {}
for _, c in ipairs(B.COLS) do B.COLBY[c.key] = c end
B.QUALS = { { "Alle", 0 }, { "Weiß+", 1 }, { "Grün+", 2 }, { "Blau+", 3 }, { "Lila+", 4 } }
B.HINT = "Umschalt: vergleichen  -  Umschalt-Klick: Link  -  Strg-Klick: anprobieren"
-- Filter und Sortierung gelten nur fuer diese Sitzung
B.state = { sort = "chance", desc = true, minQuality = 1, typ = nil, search = "" }
B.requested = {}

-- Geld als "1g 2s 50c" (Farben des Spiels); plain = ohne Farbcodes; "-" bei 0
function B.money(c, plain)
	c = math.floor(tonumber(c) or 0)
	if c <= 0 then return "-" end
	local parts = {}
	local function put(n, unit, col)
		if n > 0 then parts[#parts + 1] = plain and (n .. unit) or ("|cff" .. col .. n .. unit .. "|r") end
	end
	put(math.floor(c / 10000), "g", "ffd700")
	put(math.floor(c % 10000 / 100), "s", "c7c7cf")
	put(c % 100, "c", "eda55f")
	return table.concat(parts, " ")
end

-- Wert je Kill einer Zeile als Text ("-/Kill" unter 1c)
function B.perKill(price, pct, plain)
	local v = math.floor((price or 0) * pct / 100)
	if v < 1 then return "-/Kill" end
	return B.money(v, plain) .. "/Kill"
end

function B.killsText(pct)
	if not pct or pct <= 0 then return "-" end
	return "~" .. math.floor(100 / pct + 0.5)
end

-- Infos zu einem Gegenstand oder nil, wenn der Client ihn noch nicht kennt
function B.itemInfo(id)
	local gi = GetItemInfo or (C_Item and C_Item.GetItemInfo)
	if not gi then return nil end
	local name, link, quality, _, minLevel, _, subType, _, _, tex, price = gi(id)
	if not name then return nil end
	return { name = name, link = link, quality = quality or 1, minLevel = minLevel or 0, subType = subType, icon = tex, price = price or 0 }
end

function B.iconOf(id)
	if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(id) end
	if GetItemIcon then return GetItemIcon(id) end
	return nil
end

local function colorOf(quality)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- Summe Verkaufspreis mal Chance ueber alle Gegenstaende des Modells (nur solche mit Infos), in Kupfer je Kill
function B.modelValue(model, info)
	local sum = 0
	for _, set in ipairs({ model.rows, model.skin }) do
		for _, r in ipairs(set) do
			local inf = info(r.id)
			if inf then sum = sum + (inf.price or 0) * r.pct / 100 end
		end
	end
	return sum
end

-- Die verschiedenen Untertypen der Gegenstaende des Modells, sortiert
function B.types(model, info)
	local seen, out = {}, {}
	for _, set in ipairs({ model.rows, model.skin }) do
		for _, r in ipairs(set) do
			local inf = info(r.id)
			if inf and type(inf.subType) == "string" and inf.subType ~= "" and not seen[inf.subType] then
				seen[inf.subType] = true
				out[#out + 1] = inf.subType
			end
		end
	end
	table.sort(out)
	return out
end

-- Graue Infozeile unter dem Namen
function B.infoLine(model, shown, total, value)
	local p = {}
	local zone = GetRealZoneText and GetRealZoneText()
	if type(zone) == "string" and zone ~= "" then p[#p + 1] = zone end
	if model.source == "forever" then
		p[#p + 1] = "Forever-Daten aus " .. (model.kills or 0) .. " Kills (Everloot)"
	else
		p[#p + 1] = "Klassik-Schätzung (CMaNGOS)"
	end
	if type(model.lo) == "number" and type(model.hi) == "number" then
		p[#p + 1] = "Stufe " .. (model.lo == model.hi and model.lo or (model.lo .. "-" .. model.hi))
	end
	p[#p + 1] = "Wert ~" .. B.money(value) .. "/Kill"
	p[#p + 1] = "zeige " .. shown .. " von " .. total
	return table.concat(p, "  -  ")
end

function B.request(id)
	if B.requested[id] then return end
	B.requested[id] = true
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end

function B.refreshSoon()
	if B.pending then return end
	B.pending = true
	local function go()
		B.pending = false
		if B.win and B.win:IsShown() then
			local ok, err = pcall(B.refresh)
			if not ok then B.fail(err) end
		end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0.15, go) else go() end
end

function B.fail(err)
	B.lastError = err
	print("SoftGuider: Das Beute-Fenster konnte nicht aufgebaut werden (" .. tostring(err) .. ")")
end

local function rowEnter(self)
	if not self.itemId then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink("item:" .. self.itemId)
	GameTooltip:Show()
end

local function rowLeave() GameTooltip:Hide() end

local function rowClick(self)
	if not self.itemId then return end
	if IsShiftKeyDown and IsShiftKeyDown() then
		if self.link and ChatEdit_InsertLink then ChatEdit_InsertLink(self.link) end
	elseif IsControlKeyDown and IsControlKeyDown() then
		if DressUpItemLink then DressUpItemLink(self.link or ("item:" .. self.itemId)) end
	end
end

-- Eine Zeile (Button) fuer alle Arten; wird gepoolt und in B.fill neu belegt
function B.makeRow(parent)
	local c = B.COLBY
	local r = CreateFrame("Button", nil, parent)
	r:SetSize(800, B.H.item)
	r.bg = r:CreateTexture(nil, "BACKGROUND")
	r.bg:SetAllPoints(r)
	r.bg:SetColorTexture(1, 1, 1, 0.04)
	r.band = r:CreateTexture(nil, "BACKGROUND")
	r.band:SetAllPoints(r)
	r.band:SetColorTexture(1, 0.82, 0, 0.10)
	r.hl = r:CreateTexture(nil, "HIGHLIGHT")
	r.hl:SetAllPoints(r)
	r.hl:SetColorTexture(1, 1, 1, 0.12)
	local function mk(font, x, w, top, justify)
		local t = r:CreateFontString(nil, "OVERLAY", font)
		if top then t:SetPoint("TOPLEFT", r, "TOPLEFT", x, top) else t:SetPoint("LEFT", r, "LEFT", x, 0) end
		t:SetWidth(w)
		t:SetJustifyH(justify or "CENTER")
		if t.SetWordWrap then t:SetWordWrap(false) end
		return t
	end
	-- Gegenstand: Symbol mit 1 px Rand in der Qualitaetsfarbe
	r.iconBd = r:CreateTexture(nil, "BORDER")
	r.iconBd:SetSize(34, 34)
	r.iconBd:SetPoint("LEFT", r, "LEFT", 3, 0)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(32, 32)
	r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.name = mk("GameFontNormal", c.name.x, c.name.w, -5, "LEFT")
	r.sub = mk("GameFontNormalSmall", c.name.x, c.name.w, -20, "LEFT")
	r.q = mk("GameFontNormal", c.quality.x, c.quality.w)
	r.lvl = mk("GameFontHighlight", c.level.x, c.level.w)
	r.chance = mk("GameFontHighlight", c.chance.x, c.chance.w)
	r.kills = mk("GameFontHighlight", c.kills.x, c.kills.w)
	r.val = mk("GameFontHighlight", c.value.x, c.value.w, -5)
	r.val2 = mk("GameFontNormalSmall", c.value.x, c.value.w, -20)
	r.src = mk("GameFontHighlight", c.source.x, c.source.w, -5)
	r.src2 = mk("GameFontNormalSmall", c.source.x, c.source.w, -20)
	-- Berufskopf: Symbol 24x24 mit 1 px Rand
	r.pBd = r:CreateTexture(nil, "BORDER")
	r.pBd:SetSize(26, 26)
	r.pBd:SetPoint("LEFT", r, "LEFT", 3, 0)
	r.pIcon = r:CreateTexture(nil, "ARTWORK")
	r.pIcon:SetSize(24, 24)
	r.pIcon:SetPoint("LEFT", r, "LEFT", 4, 0)
	r.pIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.pname = mk("GameFontNormalLarge", 36, 600, nil, "LEFT")
	r.text = mk("GameFontNormal", 8, 780, nil, "LEFT")
	r.hline = r:CreateTexture(nil, "ARTWORK")
	r.hline:SetColorTexture(1, 0.82, 0, 0.8)
	r.hline:SetPoint("LEFT", r, "LEFT", 4, 0)
	r.hline:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.hline:SetHeight(1)
	r:RegisterForClicks("LeftButtonUp")
	r:SetScript("OnEnter", rowEnter)
	r:SetScript("OnLeave", rowLeave)
	r:SetScript("OnClick", rowClick)
	return r
end

function B.clearRow(r)
	r.itemId, r.link = nil, false
	for _, k in ipairs({ "bg", "band", "iconBd", "icon", "pBd", "pIcon", "hline" }) do r[k]:Hide() end
	for _, k in ipairs({ "name", "sub", "q", "lvl", "chance", "kills", "val", "val2", "src", "src2", "pname", "text" }) do r[k]:SetText("") end
end

-- Zeilen aus f.lines auf die gepoolten Zeilen legen; Gegenstaende ausserhalb des Caches zeigen "Lade ..."
function B.fill()
	local f = B.win
	if not f or not f.lines then return end
	local y, shade = 0, 0
	local QM = "Interface\\Icons\\INV_Misc_QuestionMark"
	for i, l in ipairs(f.lines) do
		local r = f.pool[i]
		if not r then r = B.makeRow(f.child); f.pool[i] = r end
		local h = B.H[l.kind] or B.H.note
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -y)
		r:SetSize(800, h)
		y = y + h
		B.clearRow(r)
		r.kind = l.kind
		r:EnableMouse(l.kind == "item")
		if l.kind == "prof" then
			local cr, cg, cb = 0.6, 0.6, 0.6
			if l.own then cr, cg, cb = 1, 0.82, 0; r.band:Show() end
			r.pBd:SetColorTexture(cr, cg, cb, 1)
			r.pBd:Show()
			r.pIcon:SetTexture(l.icon or QM)
			r.pIcon:Show()
			r.pname:SetText(l.text)
			r.pname:SetTextColor(cr, cg, cb)
		elseif l.kind == "line" then
			r.hline:Show()
		elseif l.kind == "note" or l.kind == "head" then
			r.text:SetText(l.text)
			if l.kind == "head" then r.text:SetTextColor(1, 0.82, 0) else r.text:SetTextColor(0.6, 0.6, 0.6) end
		else
			local inf = f.infoFn(l.id)
			r.itemId = l.id
			r.link = inf and inf.link or false
			shade = shade + 1
			if shade % 2 == 0 then r.bg:Show() end
			if l.own and l.prof then r.band:Show() end
			r.icon:SetTexture((inf and inf.icon) or B.iconOf(l.id) or QM)
			r.icon:Show()
			r.iconBd:Show()
			if inf then
				local cr, cg, cb = colorOf(inf.quality)
				r.iconBd:SetColorTexture(cr, cg, cb, 1)
				r.name:SetText(inf.name .. (l.quest and " (Quest)" or ""))
				r.name:SetTextColor(cr, cg, cb)
				r.sub:SetText(inf.subType or "")
				r.sub:SetTextColor(cr, cg, cb)
				r.q:SetText(_G["ITEM_QUALITY" .. (inf.quality or 1) .. "_DESC"] or "")
				r.q:SetTextColor(cr, cg, cb)
				r.lvl:SetText((inf.minLevel or 0) > 0 and tostring(inf.minLevel) or "-")
				r.val:SetText(B.money(inf.price))
				r.val2:SetText(B.perKill(inf.price, l.pct))
				r.val2:SetTextColor(0.7, 0.7, 0.7)
			else
				r.iconBd:SetColorTexture(0.4, 0.4, 0.4, 1)
				r.name:SetText("Lade ...")
				r.name:SetTextColor(0.6, 0.6, 0.6)
				r.lvl:SetText("-")
				B.request(l.id)
			end
			r.chance:SetText(B.chanceText(l.pct))
			r.kills:SetText(B.killsText(l.pct))
			if l.drops then
				r.src:SetText("Forever")
				r.src2:SetText(l.drops .. "/" .. (l.kills or 0))
			else
				r.src:SetText("Schätzung")
				r.src2:SetText("Classic")
			end
			r.src2:SetTextColor(0.7, 0.7, 0.7)
		end
		r:Show()
	end
	for i = #f.lines + 1, #f.pool do
		B.clearRow(f.pool[i])
		f.pool[i].kind = nil
		f.pool[i]:Hide()
	end
	f.child:SetSize(800, math.max(y, 1))
end

function B.qualLabel(q)
	for _, o in ipairs(B.QUALS) do if o[2] == q then return o[1] end end
	return "Alle"
end

function B.updateControls(f)
	local st = B.state
	f.qBtn:SetText("Seltenheit: " .. B.qualLabel(st.minQuality))
	f.tBtn:SetText("Typ: " .. (st.typ or "Alle"))
	for _, c in ipairs(B.COLS) do
		local hb = f.heads[c.key]
		if st.sort == c.key then
			hb.arrow:Show()
			if st.desc then hb.arrow:SetTexCoord(0, 0.5625, 1, 0) else hb.arrow:SetTexCoord(0, 0.5625, 0, 1) end
		else
			hb.arrow:Hide()
		end
	end
end

-- Zeilen neu aufbauen (Filter, Sortierung, neue Gegenstandsinfos) und zeichnen; der Bildlauf bleibt stehen
function B.refresh()
	local f = B.win
	if not f then return end
	local model, st = B.cur, B.state
	f.infoCache = {}
	f.infoFn = function(id)
		local v = f.infoCache[id]
		if v == nil then v = B.itemInfo(id) or false; f.infoCache[id] = v end
		return v or nil
	end
	B.updateControls(f)
	if not model then
		f.lines, f.types = {}, {}
		f.info:SetText("")
		f.empty:SetText(B.NODATA)
		f.empty:Show()
		B.fill()
		return
	end
	-- Ohne Kuerschnerei zaehlen die Haeute nirgends mit (Typen, Zahl, Wert je Kill)
	if not B.skinner(B.profsList) and #model.skin > 0 then
		local m = {}
		for k, v in pairs(model) do m[k] = v end
		m.skin = {}
		model = m
	end
	f.types = B.types(model, f.infoFn)
	local lines = B.lines(model, B.profsList, { sort = st.sort, desc = st.desc, minQuality = st.minQuality, typ = st.typ,
		search = st.search, info = f.infoFn })
	local total, shown = #model.rows + #model.skin, 0
	for _, l in ipairs(lines) do if l.kind == "item" then shown = shown + 1 end end
	if total == 0 then
		f.empty:SetText(B.NODATA)
		f.empty:Show()
	else
		f.empty:Hide()
		if shown == 0 then table.insert(lines, 1, { kind = "note", text = "Keine Treffer für diese Filter." }) end
	end
	f.lines = lines
	f.info:SetText(B.infoLine(model, shown, total, B.modelValue(model, f.infoFn)))
	B.fill()
end

function B.sortBy(key)
	local st = B.state
	if st.sort == key then
		st.desc = not st.desc
	else
		st.sort = key
		st.desc = B.COLBY[key].defDesc
	end
	B.refresh()
end

function B.closePopup()
	local f = B.win
	if not f then return end
	if f.popup then f.popup:Hide() end
	if f.catcher then f.catcher:Hide() end
end

-- Kleine eigene Auswahlliste unter dem Knopf anchor; options = { { label, value } ... }, pick(value)
function B.openPopup(anchor, options, current, pick)
	local f = B.win
	local p = f.popup
	if p:IsShown() and p.anchor == anchor then B.closePopup(); return end
	p.anchor, p.pick, p.values = anchor, pick, {}
	for i, o in ipairs(options) do
		local b = p.btns[i]
		if not b then
			b = CreateFrame("Button", nil, p)
			b:SetHeight(20)
			b.hl = b:CreateTexture(nil, "HIGHLIGHT")
			b.hl:SetAllPoints(b)
			b.hl:SetColorTexture(1, 1, 1, 0.15)
			b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			b.text:SetPoint("LEFT", b, "LEFT", 6, 0)
			b.text:SetJustifyH("LEFT")
			b:SetScript("OnClick", function(self)
				local fn, v = p.pick, p.values[self.idx]
				B.closePopup()
				if fn then fn(v) end
			end)
			p.btns[i] = b
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", p, "TOPLEFT", 6, -6 - (i - 1) * 20)
		b:SetPoint("TOPRIGHT", p, "TOPRIGHT", -6, -6 - (i - 1) * 20)
		b.idx = i
		p.values[i] = o.value
		b.text:SetText(o.label)
		if o.value == current then b.text:SetTextColor(1, 0.82, 0) else b.text:SetTextColor(1, 1, 1) end
		b:Show()
	end
	for i = #options + 1, #p.btns do p.btns[i]:Hide() end
	p.count = #options
	p:SetSize(190, 12 + #options * 20)
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	f.catcher:Show()
	p:Show()
end

function B.qualOptions()
	local o = {}
	for _, q in ipairs(B.QUALS) do o[#o + 1] = { label = q[1], value = q[2] } end
	return o
end

function B.typeOptions(types)
	local o = { { label = "Alle", value = nil } }
	for _, t in ipairs(types or {}) do o[#o + 1] = { label = t, value = t } end
	return o
end

function B.build_window()
	if B.win then return B.win end
	local f = CreateFrame("Frame", B.NAME, UIParent, "BackdropTemplate")
	f:SetSize(860, 560)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		f:SetBackdropColor(0.04, 0.04, 0.07, 0.96)
	end
	tinsert(UISpecialFrames, B.NAME) -- Esc schliesst
	f.titleText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.titleText:SetPoint("TOP", f, "TOP", 0, -10)
	f.titleText:SetText("SoftGuider: Beute")
	f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.mob = f:CreateFontString(nil, "OVERLAY", _G.GameFontNormalHuge and "GameFontNormalHuge" or "GameFontNormalLarge")
	f.mob:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -30)
	f.mob:SetWidth(780)
	f.mob:SetJustifyH("LEFT")
	f.mob:SetTextColor(1, 0.82, 0)
	f.info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.info:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -62)
	f.info:SetWidth(810)
	f.info:SetJustifyH("LEFT")
	f.info:SetTextColor(0.6, 0.6, 0.6)
	-- Filterzeile
	f.qBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.qBtn:SetSize(170, 24)
	f.qBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -86)
	f.qBtn:SetScript("OnClick", function(self)
		B.openPopup(self, B.qualOptions(), B.state.minQuality, function(v) B.state.minQuality = v; B.refresh() end)
	end)
	f.tBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.tBtn:SetSize(210, 24)
	f.tBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 196, -86)
	f.tBtn:SetScript("OnClick", function(self)
		B.openPopup(self, B.typeOptions(f.types), B.state.typ, function(v) B.state.typ = v; B.refresh() end)
	end)
	f.search = CreateFrame("EditBox", B.NAME .. "Search", f, "InputBoxTemplate")
	f.search:SetSize(240, 22)
	f.search:SetPoint("TOPLEFT", f, "TOPLEFT", 420, -87)
	f.search:SetAutoFocus(false)
	f.search:SetTextInsets(4, 4, 0, 0)
	f.search:SetMaxLetters(60)
	f.ph = f.search:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	f.ph:SetPoint("LEFT", f.search, "LEFT", 4, 0)
	f.ph:SetText("Gegenstände suchen...")
	f.search:SetScript("OnTextChanged", function(self, user)
		local t = self:GetText() or ""
		if t == "" then f.ph:Show() else f.ph:Hide() end
		if user then B.state.search = t; B.refresh() end
	end)
	f.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	f.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	-- Spaltenkoepfe
	f.heads = {}
	for _, c in ipairs(B.COLS) do
		local hb = CreateFrame("Button", nil, f)
		hb:SetSize(c.w, 20)
		hb:SetPoint("TOPLEFT", f, "TOPLEFT", 20 + c.x, -120)
		hb.text = hb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		if c.left then hb.text:SetPoint("LEFT", hb, "LEFT", 0, 0) else hb.text:SetPoint("CENTER", hb, "CENTER", -6, 0) end
		hb.text:SetText(c.label)
		hb.text:SetTextColor(1, 0.82, 0)
		hb.arrow = hb:CreateTexture(nil, "ARTWORK")
		hb.arrow:SetSize(12, 12)
		hb.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
		hb.arrow:SetPoint("LEFT", hb.text, "RIGHT", 2, 0)
		hb.arrow:Hide()
		hb.hl = hb:CreateTexture(nil, "HIGHLIGHT")
		hb.hl:SetAllPoints(hb)
		hb.hl:SetColorTexture(1, 1, 1, 0.10)
		hb.key = c.key
		hb:SetScript("OnClick", function(self) B.sortBy(self.key) end)
		f.heads[c.key] = hb
	end
	f.headLine = f:CreateTexture(nil, "ARTWORK")
	f.headLine:SetColorTexture(1, 0.82, 0, 0.35)
	f.headLine:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -142)
	f.headLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, -142)
	f.headLine:SetHeight(1)
	-- Zeilenbereich
	f.scroll = CreateFrame("ScrollFrame", B.NAME .. "Scroll", f, "UIPanelScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -146)
	f.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 34)
	f.child = CreateFrame("Frame", nil, f.scroll)
	f.child:SetSize(800, 1)
	f.scroll:SetScrollChild(f.child)
	f.pool = {}
	f.lines = {}
	f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.empty:SetPoint("TOPLEFT", f.scroll, "TOPLEFT", 14, -14)
	f.empty:SetWidth(700)
	f.empty:SetJustifyH("LEFT")
	f.empty:Hide()
	f.foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 12)
	f.foot:SetJustifyH("LEFT")
	f.foot:SetText(B.HINT)
	-- Auswahlliste mit einem Fangfenster dahinter (Klick daneben schliesst sie)
	local lvl = f:GetFrameLevel() or 1
	f.catcher = CreateFrame("Button", nil, f)
	f.catcher:SetAllPoints(UIParent)
	f.catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	f.catcher:SetFrameLevel(lvl + 50)
	f.catcher:SetScript("OnClick", function() B.closePopup() end)
	f.catcher:Hide()
	f.popup = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.popup:SetFrameStrata("FULLSCREEN_DIALOG")
	f.popup:SetFrameLevel(lvl + 60)
	if f.popup.SetBackdrop then
		f.popup:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f.popup:SetBackdropColor(0.04, 0.04, 0.07, 1)
	end
	f.popup.btns = {}
	f.popup:Hide()
	f:SetScript("OnShow", function(self) if self.RegisterEvent then self:RegisterEvent("GET_ITEM_INFO_RECEIVED") end end)
	f:SetScript("OnHide", function(self)
		if self.UnregisterEvent then self:UnregisterEvent("GET_ITEM_INFO_RECEIVED") end
		B.closePopup()
		GameTooltip:Hide()
	end)
	f:SetScript("OnEvent", function() B.refreshSoon() end)
	f:Hide()
	B.win = f
	return f
end

-- Fenster mit einem Modell (oder nil = keine Daten) fuellen und zeigen
function B.open(f, model, id, name)
	B.cur = model
	B.requested = {}
	B.state.typ = nil
	B.profsList = nil
	if model and B.profs then
		local ok, v = pcall(B.profs)
		if ok and type(v) == "table" then B.profsList = v end
	end
	local shownName = name
	if not shownName or shownName == "" then shownName = model and model.name or nil end
	if not shownName or shownName == "" then shownName = id and ("Nr. " .. tostring(id)) or "?" end
	f.mob:SetText(shownName)
	f.search:SetText(B.state.search or "")
	f.ph:SetText("Gegenstände suchen...")
	if (B.state.search or "") == "" then f.ph:Show() else f.ph:Hide() end
	f.scroll:SetVerticalScroll(0)
	B.refresh()
	f:Show()
end

-- Fenster fuer einen Gegner zeigen. name: Name der Einheit im Client (deutsch), sonst der Name aus den Daten.
function B.show(id, name)
	local starter, forever
	if B.getData then starter, forever = B.getData() end
	local model = starter and B.build(id, starter, forever)
	local ok, f = pcall(B.build_window)
	if not ok or not f then B.fail(f); return end
	local ok2, err = pcall(B.open, f, model, id, name)
	if not ok2 then B.fail(err) end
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
	if UnitIsFriend and UnitIsFriend("player", "mouseover") then B.last = nil; return end -- Freundliche (Haendler, Wachen) nicht
	if UnitExists and not UnitExists("mouseover") then B.last = nil; return end
	local guid = UnitGUID and UnitGUID("mouseover")
	B.click(guid, GetTime(), UnitName and UnitName("mouseover") or nil)
end

-- getData: Find.mobData. Gibt false zurueck, wenn der Betrachter aus bleibt (volles Addon da, oder schon angemeldet).
function B.init(getData)
	if TnnysMobLoot_Starter ~= nil or B.ev then return false end
	B.getData = getData
	local ev = CreateFrame("Frame")
	B.ev = ev
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	local okMouse = pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_DOWN")
	ev:SetScript("OnEvent", function(_, event, ...)
		if event == "PLAYER_REGEN_DISABLED" then B.hide()
		elseif event == "PLAYER_REGEN_ENABLED" then B.fightEnd = GetTime()
		elseif event == "GLOBAL_MOUSE_DOWN" then pcall(B.mouseDown, ...) end
	end)
	if not okMouse and WorldFrame and WorldFrame.HookScript then
		WorldFrame:HookScript("OnMouseDown", function(_, button) pcall(B.mouseDown, button) end)
	end
	return true
end

-- Beute.lua - der Beute-Betrachter des SoftGuiders (Lua 5.1): Doppelklick auf einen Gegner in der Spielwelt (ausserhalb
-- des Kampfes) zeigt in einem eigenen deutschen Fenster, was er fallen lassen kann.
--
-- Geteilt ueber den privaten Namensraum des Addons (priv.Beute), keine Globals ausser dem Fenster. Vier Teile:
--   1. Logik ohne Client: npcId (Kennung aus der GUID), parse, build (Zeilen aus einem Eintrag der Mobdaten), click und
--      second (Doppelklick-Zeitfenster, Kampfsperre), looting (Ruhe beim Pluendern).
--   2. Das Fenster (BackdropTemplate, Tabelle mit Spaltenkoepfen, Filtern und Suche): gepoolte Zeilen im ScrollFrame, Tooltip,
--      Nachladen unbekannter Gegenstaende.
--   3. Dungeon: Dort verbirgt der Client Kennung und Namen der Gegner; die Beute aller Gegner des Dungeons entsteht als Text,
--      und der Client blendet nur den Text des angeklickten Gegners ein (Abschnitt "Verborgene Gegner").
--   4. init: Ereignisse anmelden. Mit dem vollen Addon Tnny's Mob Loot (Global TnnysMobLoot_Starter) bleibt alles aus,
--      es werden weder Ereignisse noch Haken gesetzt.
-- Die Daten kommen aus Find.mobData (volle Daten von Tnny's Mob Loot oder der Auszug aus MobData.lua); hier wird nur gelesen.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local B = {}
priv.Beute = B

B.WINDOW = 0.4 -- Sekunden zwischen zwei Linksklicks auf denselben Gegner, von Druck zu Druck
B.HOLD = 0.35 -- laenger gehalten ist kein Klick: Dann wird mit der linken Taste die Kamera gedreht
-- Nach dem Kampf wird gepluendert, und das geht auch mit Linksklicks. So viele Sekunden nach dem Kampfende und nach jedem
-- Pluendern (B.busy) bleibt der Doppelklick aus: auf Lebende, auf Tote. Auf Tote mit Beute immer (B.looting).
B.AFTER_FIGHT, B.AFTER_DEATH = 3, 20
B.MIN_KILLS = 20 -- Forever-Raten gelten ab so vielen Kills (wie bei der Gold-Suche)
B.NAME = "SarevocSoftGuiderBeute"
B.DRIFT = 12 -- Dungeon: so weit darf der Mauszeiger zwischen den zwei Klicks wandern (Bildpunkte je Achse)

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
	if col == "vendor" then return (inf.price or 0) * r.pct / 100 end
	if col == "ah" then return inf.market and inf.market.net and inf.market.net * r.pct / 100 or nil end -- ohne Preis immer hinten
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

-- Im Kampf und kurz nach ihm oder dem letzten Pluendern bleibt der Doppelklick aus
function B.blocked(now)
	if B.inCombat() then return true end
	return B.busy ~= nil and now - B.busy < B.AFTER_FIGHT
end

-- Gilt der Klick auf den Gegner unter der Maus seiner Beute? Ja, wenn er tot ist und noch welche hat, und eine Weile nach dem
-- Kampf und dem letzten Pluendern auch sonst: Man klickt noch einmal nach, kuerschnert, oder es war keine da. Im Dungeon ist
-- die Kennung verborgen, dort antwortet nur UnitHasLootInteraction.
function B.looting(guid, now)
	if not B.yes(UnitIsDead and UnitIsDead("mouseover")) then return false end
	if B.busy and now - B.busy < B.AFTER_DEATH then return true end
	if B.yes(UnitHasLootInteraction and UnitHasLootInteraction("mouseover")) then return true end
	if issecretvalue and issecretvalue(guid) then return false end
	return B.yes(guid and CanLootUnit and (CanLootUnit(guid)))
end

-- Der zweite Druck sitzt. Geoeffnet wird erst beim Loslassen (B.mouseUp): Wer die Taste haelt, dreht die Kamera und will kein
-- Fenster. Hat der Client schon das erste Loslassen nicht gemeldet, wartet hier niemand darauf, dann oeffnet der Druck.
function B.second(last, now, open)
	if last.up then B.wait = { t = now, open = open } else open() end
	return true
end

-- Ein Linksklick auf eine Einheit: guid (oder nil), now in Sekunden, name (Name der Einheit im Client). Gibt true zurueck, wenn
-- dieser Klick der zweite war (B.second). Im Kampf und bei Nicht-Gegnern wird nichts gemerkt.
function B.click(guid, now, name)
	local last = B.last
	B.last = nil
	if B.blocked(now) or not B.npcId(guid) then return false end
	if last and last.guid == guid and now - last.t <= B.WINDOW then
		return B.second(last, now, function() B.show(B.npcId(guid), name) end)
	end
	B.last = { guid = guid, t = now }
	return false
end

-- Ein Linksklick auf eine Einheit, deren Kennung der Client verbirgt (Dungeon). Ob es zweimal derselbe Gegner war, laesst sich
-- dort nicht vergleichen: Es zaehlen zwei Klicks kurz nacheinander an fast derselben Stelle (x, y des Mauszeigers).
function B.clickHidden(now, name, x, y)
	local last = B.last
	B.last = nil
	if B.blocked(now) then return false end
	if last and last.x and now - last.t <= B.WINDOW and math.abs(x - last.x) <= B.DRIFT and math.abs(y - last.y) <= B.DRIFT then
		return B.second(last, now, function() B.showHidden(name) end)
	end
	B.last = { x = x, y = y, t = now }
	return false
end

-- Eine Antwort des Clients als Bedingung: Verborgene Werte darf man nicht pruefen, sie zaehlen als nein.
function B.yes(v)
	if issecretvalue and issecretvalue(v) then return false end
	return v and true or false
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Fenster

-- Fenstermasse: Zeilenhoehen je Art, Spalten (x = Beginn im Zeilenbereich, w = Breite)
B.H = { item = 36, prof = 30, line = 10, head = 24, note = 24 }
B.COLS = {
	{ key = "name", label = "Gegenstand", x = 44, w = 218, left = true, defDesc = false },
	{ key = "quality", label = "Seltenheit", x = 266, w = 102, defDesc = true },
	{ key = "level", label = "Stufe", x = 370, w = 44, defDesc = true },
	{ key = "chance", label = "Chance", x = 416, w = 58, defDesc = true },
	{ key = "kills", label = "Kills", x = 476, w = 48, defDesc = true },
	{ key = "vendor", label = "Händler", x = 530, w = 96, left = true, defDesc = true },
	{ key = "ah", label = "Auktionshaus", x = 630, w = 100, left = true, defDesc = true },
	{ key = "source", label = "Quelle", x = 732, w = 68, defDesc = false },
}
B.COLBY = {}
for _, c in ipairs(B.COLS) do B.COLBY[c.key] = c end
B.QUALS = { { "Alle", 0 }, { "Weiß+", 1 }, { "Grün+", 2 }, { "Blau+", 3 }, { "Lila+", 4 } }
B.HINT = "Umschalt: vergleichen  -  Umschalt-Klick: Link  -  Strg-Klick: anprobieren"
-- Filter und Sortierung gelten nur fuer diese Sitzung
B.state = { sort = "chance", desc = true, minQuality = 1, typ = nil, search = "" }
B.requested = {}

-- Geld als "1g 2s 50c" (Farben des Spiels, dim = dieselben matt); plain = ohne Farbcodes; "-" bei 0
function B.money(c, plain, dim)
	c = math.floor(tonumber(c) or 0)
	if c <= 0 then return "-" end
	local parts = {}
	local function put(n, unit, col)
		if n > 0 then parts[#parts + 1] = plain and (n .. unit) or ("|cff" .. col .. n .. unit .. "|r") end
	end
	put(math.floor(c / 10000), "g", dim and "856f00" or "ffd700")
	put(math.floor(c % 10000 / 100), "s", dim and "67676b" or "c7c7cf")
	put(c % 100, "c", dim and "7b5531" or "eda55f")
	return table.concat(parts, " ")
end

-- Texte der beiden Preisspalten: Haendler, sein Wert je Kill, Auktionshaus, dessen Wert je Kill. Ein Haken steht hinter dem
-- besseren Erloes, der andere ist matt. In der Spalte Auktionshaus steht das guenstigste Angebot; der Wert je Kill und der
-- Vergleich rechnen mit dem, was nach der Gebuehr bleibt (inf.market aus Preise.lua). Ab 100 Gold ohne Kupfer.
B.TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14:3:0|t"
function B.priceCells(inf, pct)
	local m = inf.market
	local function text(c, good, bad)
		if c >= 1000000 then c = c - c % 100 end
		return B.money(c, false, bad) .. (good and B.TICK or "")
	end
	local function kill(c, bad, late)
		local v = math.floor(c * pct / 100)
		return (v < 1 and "-" or B.money(v, false, bad)) .. "|cff" .. (late and "ff9933" or bad and "5f5f5f" or "b2b2b2") .. "/Kill|r"
	end
	local best, price = m and m.best, inf.price or 0
	local v1, v2 = text(price, best == "vendor", best == "ah"), price > 0 and kill(price, best == "ah") or ""
	if not m then return v1, v2, "", "" end
	if m.bound then return v1, v2, "-", "gebunden" end
	if not m.ah then return v1, v2, "?", "kein Preis" end
	return v1, v2, text(m.ah, best == "ah", best == "vendor"), m.depends and "je nach Zusatz" or kill(m.net, best == "vendor", m.gone)
end

function B.killsText(pct)
	if not pct or pct <= 0 then return "-" end
	return "~" .. math.floor(100 / pct + 0.5)
end

-- Infos zu einem Gegenstand oder nil, wenn der Client ihn noch nicht kennt
function B.itemInfo(id)
	local gi = GetItemInfo or (C_Item and C_Item.GetItemInfo)
	if not gi then return nil end
	local name, link, quality, _, minLevel, _, subType, _, _, tex, price, _, _, bind = gi(id)
	if not name then return nil end
	return { name = name, link = link, quality = quality or 1, minLevel = minLevel or 0, subType = subType, icon = tex, price = price or 0,
		market = B.market and B.market(id, price or 0, bind) or nil } -- B.market setzt SarevocSoftGuider.lua (Preise.lua)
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
B.colorOf = colorOf

-- Summe Erloes mal Chance ueber alle Gegenstaende des Modells (nur solche mit Infos), in Kupfer je Kill. Es zaehlt, was mehr
-- bringt: der Haendler oder das Auktionshaus nach der Gebuehr.
function B.modelValue(model, info)
	local sum = 0
	for _, set in ipairs({ model.rows, model.skin }) do
		for _, r in ipairs(set) do
			local inf = info(r.id)
			if inf then sum = sum + (inf.market and inf.market.value or inf.price or 0) * r.pct / 100 end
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
	local state = B.priceState and B.priceState()
	if state then p[#p + 1] = state end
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
	if C_Timer and C_Timer.After then C_Timer.After(B.hid and 0.4 or 0.15, go) else go() end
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
	r.val = mk("GameFontHighlight", c.vendor.x, c.vendor.w, -5, "LEFT")
	r.val2 = mk("GameFontNormalSmall", c.vendor.x, c.vendor.w, -20, "LEFT")
	r.ah = mk("GameFontHighlight", c.ah.x, c.ah.w, -5, "LEFT")
	r.ah2 = mk("GameFontNormalSmall", c.ah.x, c.ah.w, -20, "LEFT")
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
	for _, k in ipairs({ "name", "sub", "q", "lvl", "chance", "kills", "val", "val2", "ah", "ah2", "src", "src2", "pname", "text" }) do r[k]:SetText("") end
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
				local v1, v2, a1, a2 = B.priceCells(inf, l.pct)
				r.val:SetText(v1)
				r.val2:SetText(v2)
				r.ah:SetText(a1)
				r.ah2:SetText(a2)
				r.val2:SetTextColor(0.7, 0.7, 0.7)
				r.ah2:SetTextColor(0.7, 0.7, 0.7)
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

-- Zeilen eines Modells nach Filter und Sortierung: Zeilen, Zahl der gezeigten Gegenstaende, Zahl aller Gegenstaende
function B.view(model, infoFn)
	local st = B.state
	local lines = B.lines(model, B.profsList, { sort = st.sort, desc = st.desc, minQuality = st.minQuality, typ = st.typ,
		search = st.search, info = infoFn })
	local total, shown = #model.rows + #model.skin, 0
	for _, l in ipairs(lines) do if l.kind == "item" then shown = shown + 1 end end
	if total > 0 and shown == 0 then table.insert(lines, 1, { kind = "note", text = "Keine Treffer für diese Filter." }) end
	return lines, shown, total
end

-- Ohne Kuerschnerei zaehlen die Haeute nirgends mit (Typen, Zahl, Wert je Kill)
function B.withoutSkin(model)
	if #model.skin == 0 then return model end
	local m = {}
	for k, v in pairs(model) do m[k] = v end
	m.skin = {}
	return m
end

-- Zeilen neu aufbauen (Filter, Sortierung, neue Gegenstandsinfos) und zeichnen; der Bildlauf bleibt stehen
function B.refresh()
	local f = B.win
	if not f then return end
	f.infoCache = {}
	f.infoFn = function(id)
		local v = f.infoCache[id]
		if v == nil then v = B.itemInfo(id) or false; f.infoCache[id] = v end
		return v or nil
	end
	B.updateControls(f)
	if B.hid then B.refreshHidden(); return end
	local model = B.cur
	if not model then
		f.lines, f.types = {}, {}
		f.info:SetText("")
		f.empty:SetText(B.NODATA)
		f.empty:Show()
		B.fill()
		return
	end
	if not B.skinner(B.profsList) then model = B.withoutSkin(model) end
	f.types = B.types(model, f.infoFn)
	local lines, shown, total = B.view(model, f.infoFn)
	if total == 0 then
		f.empty:SetText(B.NODATA)
		f.empty:Show()
	else
		f.empty:Hide()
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

-- Ueberschrift des Fensters (nur hier; das Addon heisst weiter SoftGuider)
B.TITLE = "Sarevoc's und Sirefan's Mob Loot Inspector"

-- Goldrahmen und Marmor des Spiels, dazu das Titelschild. Das Schild besteht aus drei Stuecken des Dialogkopfs (links,
-- Mitte, rechts): So wird nur die Mitte breiter und die Enden verzerren sich nicht. Die Farbe macht aus dem Grau ein Gold.
-- title ist die Ueberschrift, least die kleinste Breite ihres Schilds; ohne beides das des Lootanzeigers.
function B.frameArt(f, title, least)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
			edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
		f:SetBackdropColor(0.04, 0.04, 0.07, 0.96)
	end
	f.marble = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.marble:SetPoint("TOPLEFT", f, "TOPLEFT", 11, -12)
	f.marble:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 11)
	if f.marble:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", "REPEAT", "REPEAT") == false then
		f.marble:Hide() -- Bild fehlt im Spiel: der dunkle Grund darunter bleibt
	else
		if f.marble.SetHorizTile then f.marble:SetHorizTile(true); f.marble:SetVertTile(true) end
		f.marble:SetVertexColor(0.8, 0.8, 0.85)
	end
	f.titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f.titleText:SetText(title or B.TITLE)
	local w = f.titleText:GetStringWidth()
	if type(w) ~= "number" or w < (least or 100) then w = least or 360 end
	local function piece(left, right, width)
		local x = f:CreateTexture(nil, "ARTWORK")
		x:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
		x:SetTexCoord(left, right, 0, 0.63)
		x:SetSize(width, 40)
		x:SetVertexColor(1, 0.82, 0.4)
		return x
	end
	f.titleMid = piece(0.31, 0.67, w + 10)
	f.titleMid:SetPoint("TOP", f, "TOP", 0, 14)
	f.titleLeft = piece(0.21, 0.31, 30)
	f.titleLeft:SetPoint("RIGHT", f.titleMid, "LEFT", 0, 0)
	f.titleRight = piece(0.67, 0.77, 30)
	f.titleRight:SetPoint("LEFT", f.titleMid, "RIGHT", 0, 0)
	f.titleText:SetPoint("CENTER", f.titleMid, "CENTER", 0, 0)
	if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 14, 0) end -- das Schild bleibt auf dem Bildschirm
end

-- Ein leeres Fenster in diesem Kleid, auch fuer die Bestenliste (Gold.lua): verschiebbar, Esc und das rote X schliessen es
function B.newWindow(name, height, title, least)
	local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	f:SetSize(860, height)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	B.frameArt(f, title, least)
	tinsert(UISpecialFrames, name)
	f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
	return f
end

function B.build_window()
	if B.win then return B.win end
	local f = B.newWindow(B.NAME, 560)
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
	f.best = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.best:SetSize(140, 24)
	f.best:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, -86)
	f.best:SetText("Beste Beute")
	f.best:SetScript("OnClick", function() B.hide(); B.toBest() end) -- B.toBest setzt SarevocSoftGuider.lua (Gold.lua)
	f.best:SetShown(B.toBest ~= nil)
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
	f.foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 17)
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
	-- vierter Wert false: Den Gegenstand gibt es nicht. Neu zeichnen wuerde ihn nur wieder anfordern, ohne Ende.
	f:SetScript("OnEvent", function(_, _, _, ok) if ok ~= false then B.refreshSoon() end end)
	f:Hide()
	B.win = f
	return f
end

-- Gemeinsamer Anfang beider Ansichten: Berufe lesen, Typfilter zuruecksetzen, Suchfeld, Bereiche umschalten
function B.begin(f, hidden)
	B.requested = {}
	B.state.typ = nil
	B.profsList = nil
	if B.profs then
		local ok, v = pcall(B.profs)
		if ok and type(v) == "table" then B.profsList = v end
	end
	f.search:SetText(B.state.search or "")
	f.ph:SetText("Gegenstände suchen...")
	if (B.state.search or "") == "" then f.ph:Show() else f.ph:Hide() end
	if hidden then
		if not f.hbox then B.buildHidden(f) end
		f.scroll:Hide()
		f.tBtn:Hide() -- welche Typen der Gegner hat, weiss das Addon hier nicht
		f.hbox:Show()
	else
		if f.hbox then f.hbox:Hide() end
		f.tBtn:Show()
		f.scroll:Show()
		f.scroll:SetVerticalScroll(0)
	end
	f.foot:SetText(hidden and B.HINT_HIDDEN or B.HINT)
end

-- Fenster mit einem Modell (oder nil = keine Daten) fuellen und zeigen
function B.open(f, model, id, name)
	B.cur, B.hid = model, nil
	B.begin(f, false)
	local shownName = name
	if not shownName or shownName == "" then shownName = model and model.name or nil end
	if not shownName or shownName == "" then shownName = id and ("Nr. " .. tostring(id)) or "?" end
	f.mob:SetText(shownName)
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
-- Verborgene Gegner (Dungeon)
--
-- In Instanzen gibt der Client Kennung und Namen der Gegner nur als verborgene Werte heraus (issecretvalue). Ein Addon darf sie
-- anzeigen und an Funktionen des Clients weiterreichen, aber nicht vergleichen, messen oder als Bedingung benutzen. Deshalb:
--   - B.place kennt die Gegner des Dungeons (Polestar.Codex.Npc(id).instance) und baut die Beute von jedem als Text.
--   - B.learnNames sammelt zu jedem die Namen, die der Client zeigen kann.
--   - B.setGates laesst den Client den verborgenen Namen mit allen vergleichen. Heraus kommt je Gegner ein Schalter: ein
--     verborgener Text, "1" beim richtigen und "" bei allen anderen.
--   - B.piece haengt einen Text an seinen Schalter; ohne "1" bleibt er leer. Jede Zelle bekommt die Texte aller Gegner
--     hintereinander, sichtbar ist nur der eine. Welcher das ist, erfaehrt das Addon nie.
-- Verborgenes geht hier nur durch C_Intl, C_StringUtil, string.format und SetText (fuer Addons erlaubt: AllowedWhenTainted in
-- Blizzards Schnittstellenbeschreibung) - nie durch ==, #, .. oder if.
-- Die Idee, den Client vergleichen zu lassen, stammt aus Questie (siehe THIRD-PARTY-NOTICES.md); Code ist nicht uebernommen.

B.HROWS = 10 -- sichtbare Zeilen, alle gleich hoch (B.H.item); geblaettert wird zeilenweise
B.CELLS = { "icon", "name", "sub", "q", "lvl", "chance", "kills", "val", "val2", "ah", "ah2", "src", "src2", "pname", "text" }
B.HINT_HIDDEN = "Dungeon: Das Spiel verbirgt den Gegner vor Addons, deshalb gibt es hier keine Tooltips und keine Links."
B.NODATA_HIDDEN = "Für diesen Gegner gibt es noch keine Beutedaten, oder sein deutscher Name ist noch nicht bekannt."
B.NOPLACE = "Für diesen Ort kennt Polestar keine Gegner, deshalb lässt sich die Beute hier nicht zuordnen."
B.NOMATCH = "Das Spiel verbirgt hier die Gegner vor Addons, deshalb lässt sich die Beute nicht zuordnen."

local GREY, SOFT, GOLD, WHITE = "999999", "b2b2b2", "ffd100", "ffffff"

-- Schalter eines Vergleichs: "1", wenn der (verborgene) Text text gleich known ist, sonst "".
function B.gate(text, known)
	local exact = Enum.CollationStrength.Identical
	local diff = C_Intl.CompareStrings(text, known, exact) -- 0 bei gleich, sonst 1 oder -1
	local word = C_Intl.SelectPlural(diff, Enum.PluralType.Cardinal) -- 0 zaehlt als Mehrzahl ("other"), 1 und -1 als Einzahl ("one")
	return C_StringUtil.TruncateWhenZero(C_Intl.CompareStrings(word, "one", exact)) -- "one" ergibt 0 und damit "", "other" ergibt "1"
end

-- Rechnet der Client die Schalter richtig aus? Mit lesbaren Texten geprueft, denn dann ist auch das Ergebnis lesbar. Fehlen ihm
-- Funktionen oder zaehlt seine Sprache anders (Franzoesisch: 0 ist Einzahl), bleibt die Anzeige aus, statt Falsches zu zeigen.
function B.canMatch()
	local ok, yes = pcall(function()
		return B.gate("a", "a") == "1" and B.gate("a", "b") == "" and B.gate("b", "a") == "" and B.piece("1", "ffffff", "a") == "|cfffffff1a|r"
			and B.piece("", "ffffff", "a") == ""
	end)
	return ok and yes or false
end

-- Schalter aller Gegner der Liste setzen (c.gate, an bei einem der Namen in c.names); zurueck kommt der Schalter fuer "keiner
-- passt".
function B.setGates(name, list)
	local all = {}
	for i, c in ipairs(list) do
		local gates = {}
		for k, known in ipairs(c.names) do gates[k] = B.gate(name, known) end
		c.gate = B.join(gates, #c.names)
		all[i] = c.gate
	end
	return B.gate(B.join(all, #list), "") -- alle Schalter zusammen leer
end

-- Name eines Gegners im Client oder nil. Kennt der Client ihn noch nicht, holt schon diese Frage ihn vom Server; die Antwort
-- meldet kein Ereignis, man fragt spaeter noch einmal.
function B.clientName(id)
	local get = C_TooltipInfo and C_TooltipInfo.GetHyperlink
	local data = get and get(string.format("unit:Creature-0-0-0-0-%d-0000000000", id))
	local first = type(data) == "table" and type(data.lines) == "table" and data.lines[1]
	if type(first) ~= "table" then return nil end
	local text = first.leftText
	if issecretvalue and issecretvalue(text) then return nil end
	if type(text) ~= "string" or text == "" or text == UNKNOWNOBJECT or text == RETRIEVING_DATA then return nil end
	return text
end

-- Weibliche Form eines deutschen Namens: Bandit der Defias -> Banditin der Defias, Zauberer -> Zauberin, Schurke -> Schurkin,
-- Cenarischer Beschuetzer -> Cenarische Beschuetzerin. Der Client zeigt sie bei weiblichen Gegnern, Polestar kennt nur die
-- maennliche. Trifft 81 der 98 Formen im Namensspeicher des Clients; eine falsche passt auf niemanden und schadet nicht.
B.LINKS = { " der ", " des ", " von ", " vom ", " aus ", " im ", " am ", " zu " }
function B.female(name)
	local at
	for _, w in ipairs(B.LINKS) do
		local p = name:find(w, 1, true)
		if p and (not at or p < at) then at = p end
	end
	local head, tail = name, ""
	if at then head, tail = name:sub(1, at - 1), name:sub(at) end
	local before, noun = head:match("^(.* )(%S+)$")
	if not before then before, noun = "", head end
	before = before:gsub("er ", "e ")
	if noun:find("erer$") then noun = noun:sub(1, -3) elseif noun:find("e$") then noun = noun:sub(1, -2) end
	return before .. noun .. "in" .. tail
end

-- Namen, unter denen der Client die Gegner der Liste zeigen kann (c.names): der von Polestar, der des Clients (neue Gegner kennt
-- Polestar oft nur englisch) und auf Deutsch die weibliche Form. Jeder Name gehoert nur zu einem Gegner, sonst stuenden zwei
-- Texte hintereinander. true, wenn der Client alle Gegner kennt; sonst kommen Namen nach.
function B.learnNames(list)
	local taken, all = {}, true
	local function add(c, name)
		if name and not taken[name] then
			taken[name] = true
			c.names[#c.names + 1] = name
		end
	end
	for _, c in ipairs(list) do
		if not c.client then
			local ok, name = pcall(B.clientName, c.id)
			c.client = ok and name or nil
			if not c.client then all = false end
		end
		c.names = {}
		add(c, c.name)
	end
	for _, c in ipairs(list) do add(c, c.client) end
	if GetLocale and GetLocale() == "deDE" then
		for _, c in ipairs(list) do
			add(c, B.female(c.name))
			if c.client then add(c, B.female(c.client)) end
		end
	end
	return all
end

-- Text in der Farbe hex ("rrggbb") am Schalter gate. Die "1" des Schalters wird zur letzten Ziffer der Farbe.
function B.piece(gate, hex, text)
	return C_StringUtil.WrapString(gate, "|cff" .. hex:sub(1, 5), text .. "|r")
end

-- n Texte (auch verborgene) aus list aneinanderhaengen; list wird dabei hinten mit "" aufgefuellt
function B.join(list, n)
	for i = n + 1, n + 7 do list[i] = "" end
	local out = ""
	for i = 1, n, 8 do
		out = string.format("%s%s%s%s%s%s%s%s%s", out, list[i], list[i + 1], list[i + 2], list[i + 3], list[i + 4], list[i + 5],
			list[i + 6], list[i + 7])
	end
	return out
end

local function hexOf(quality)
	local r, g, b = colorOf(quality)
	return string.format("%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

local function inlineIcon(tex, size)
	return "|T" .. (tex or "Interface\\Icons\\INV_Misc_QuestionMark") .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t"
end

-- Eine Zeile aus B.lines als Zellen { [Zelle] = { farbe, text } }, gleicher Inhalt wie in B.fill; nil fuer die duenne Linie
function B.cells(l, infoFn)
	if l.kind == "line" then return nil end
	if l.kind == "prof" then return { pname = { l.own and GOLD or GREY, inlineIcon(l.icon, 24) .. "  " .. l.text } } end
	if l.kind ~= "item" then return { text = { l.kind == "head" and GOLD or GREY, l.text } } end
	local inf = infoFn(l.id)
	local c = {
		icon = { WHITE, inlineIcon((inf and inf.icon) or B.iconOf(l.id), 32) },
		chance = { WHITE, B.chanceText(l.pct) },
		kills = { WHITE, B.killsText(l.pct) },
		src = { WHITE, l.drops and "Forever" or "Schätzung" },
		src2 = { SOFT, l.drops and (l.drops .. "/" .. (l.kills or 0)) or "Classic" },
	}
	if inf then
		local hex = hexOf(inf.quality)
		c.name = { hex, inf.name .. (l.quest and " (Quest)" or "") }
		c.sub = { hex, inf.subType or "" }
		c.q = { hex, _G["ITEM_QUALITY" .. (inf.quality or 1) .. "_DESC"] or "" }
		c.lvl = { WHITE, (inf.minLevel or 0) > 0 and tostring(inf.minLevel) or "-" }
		local v1, v2, a1, a2 = B.priceCells(inf, l.pct)
		c.val, c.val2, c.ah, c.ah2 = { WHITE, v1 }, { SOFT, v2 }, { WHITE, a1 }, { SOFT, a2 }
	else
		c.name = { GREY, "Lade ..." }
		c.lvl = { WHITE, "-" }
		B.request(l.id)
	end
	return c
end

-- Alle Gegner der Beutedaten ihrem Dungeon zuordnen (B.scanned.by[Schluessel] = { Kennungen }). Mit n hoechstens so viele je
-- Aufruf. true, wenn alles zugeordnet ist; false, wenn noch etwas fehlt oder Polestars Codex (noch) nicht zu laden ist.
function B.scan(n)
	local C = Polestar and Polestar.Codex
	if not (C and C.Npc and C.Load and C.Load()) then return false end
	local s = B.scanned
	if not s then
		s = { ids = {}, at = 0, by = {} }
		local starter, forever
		if B.getData then starter, forever = B.getData() end
		local first = starter and starter.npc or {}
		for id in pairs(first) do s.ids[#s.ids + 1] = id end
		for id in pairs(forever and forever.npc or {}) do if not first[id] then s.ids[#s.ids + 1] = id end end
		B.scanned = s
	end
	local stop = n and math.min(s.at + n, #s.ids) or #s.ids
	while s.at < stop do
		s.at = s.at + 1
		local id = s.ids[s.at]
		local rec = C.Npc(id)
		local key = rec and rec.instance
		if type(key) == "string" and key ~= "" then
			s.by[key] = s.by[key] or {}
			table.insert(s.by[key], id)
		end
	end
	return s.at >= #s.ids
end

-- Bessere Beutedaten: gemessene Forever-Raten vor Schaetzung, dann die laengere Liste
local function better(a, b)
	local fa = a.source == "forever" and (a.kills or 0) >= B.MIN_KILLS
	local fb = b.source == "forever" and (b.kills or 0) >= B.MIN_KILLS
	if fa ~= fb then return fa end
	return #a.rows > #b.rows
end

-- Der Dungeon, in dem der Spieler steht: { map, list = { { id, name, model }, ... } }, je Name ein Gegner mit Beutedaten.
-- nil ausserhalb von Dungeons, ohne Polestars Codex und in Dungeons, die er nicht kennt.
function B.place()
	local P = Polestar
	local map = P and P.Compat and P.Compat.GetInstanceMapID and P.Compat.GetInstanceMapID()
	if not map then return nil end
	if B.here and B.here.map == map then return B.here end
	if not B.scan() then return nil end
	local ids
	for key, list in pairs(B.scanned.by) do
		local inst = P.Codex.Instance and P.Codex.Instance(key)
		if inst and inst.map == map then ids = list; break end
	end
	if not ids then return nil end
	local starter, forever = B.getData()
	local list, byName = {}, {}
	for _, id in ipairs(ids) do
		local rec = P.Codex.Npc(id)
		local name = rec and rec.name -- in der Sprache des Spiels, sonst englisch
		local model = B.build(id, starter, forever)
		if type(name) == "string" and name ~= "" and model and #model.rows + #model.skin > 0 then
			local old = byName[name]
			if not old then
				byName[name] = { id = id, name = name, model = model }
				list[#list + 1] = byName[name]
			elseif better(model, old.model) then
				old.id, old.model = id, model
			end
		end
	end
	local here = { map = map, list = list }
	local N = P.Names
	if not (N and N.Ready) or N.Ready() then B.here = here end -- ohne geladene Namen beim naechsten Mal neu
	return here
end

-- Kurz nach dem Betreten eines Dungeons: Zuordnung in kleinen Schritten, dann Gegner und Gegenstaende beim Client anfordern,
-- damit beim ersten Doppelklick alle Namen da sind. Kommt ein Kampf dazwischen, holt der Doppelklick den Rest nach.
function B.prepare()
	local P = Polestar
	local map = P and P.Compat and P.Compat.GetInstanceMapID and P.Compat.GetInstanceMapID()
	if not map or B.inCombat() then return end
	if not B.scan(400) then
		if B.scanned then C_Timer.After(0.05, function() pcall(B.prepare) end) end
		return
	end
	local here = B.place()
	if not here or here.asked then return end
	here.asked = true
	B.learnNames(here.list)
	local ids, seen = {}, {}
	for _, c in ipairs(here.list) do
		for _, set in ipairs({ c.model.rows, c.model.skin }) do
			for _, r in ipairs(set) do
				if r.pct >= B.RARE and not seen[r.id] then seen[r.id] = true; ids[#ids + 1] = r.id end
			end
		end
	end
	local at = 0
	local function ask()
		for _ = 1, 25 do
			at = at + 1
			if not ids[at] then return end
			if not B.itemInfo(ids[at]) and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, ids[at]) end
		end
		C_Timer.After(0.1, ask)
	end
	ask()
end

-- Zeile nur aus Texten. Alle Texte haben eine feste Groesse, denn die Laenge eines verborgenen Textes ist selbst verborgen.
function B.makeHiddenRow(parent, i)
	local c, h = B.COLBY, B.H.item
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(800, h)
	r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(i - 1) * h)
	if i % 2 == 0 then
		r.bg = r:CreateTexture(nil, "BACKGROUND")
		r.bg:SetAllPoints(r)
		r.bg:SetColorTexture(1, 1, 1, 0.04)
	end
	local function mk(key, font, x, w, top, height, justify)
		local t = r:CreateFontString(nil, "OVERLAY", font)
		t:SetPoint("TOPLEFT", r, "TOPLEFT", x, top)
		t:SetSize(w, height)
		t:SetJustifyH(justify or "CENTER")
		if t.SetJustifyV then t:SetJustifyV("MIDDLE") end
		if t.SetWordWrap then t:SetWordWrap(false) end
		r[key] = t
	end
	mk("icon", "GameFontNormal", 1, 40, 0, h)
	mk("name", "GameFontNormal", c.name.x, c.name.w, -4, 16, "LEFT")
	mk("sub", "GameFontNormalSmall", c.name.x, c.name.w, -19, 14, "LEFT")
	mk("q", "GameFontNormal", c.quality.x, c.quality.w, 0, h)
	mk("lvl", "GameFontHighlight", c.level.x, c.level.w, 0, h)
	mk("chance", "GameFontHighlight", c.chance.x, c.chance.w, 0, h)
	mk("kills", "GameFontHighlight", c.kills.x, c.kills.w, 0, h)
	mk("val", "GameFontHighlight", c.vendor.x, c.vendor.w, -4, 16, "LEFT")
	mk("val2", "GameFontNormalSmall", c.vendor.x, c.vendor.w, -19, 14, "LEFT")
	mk("ah", "GameFontHighlight", c.ah.x, c.ah.w, -4, 16, "LEFT")
	mk("ah2", "GameFontNormalSmall", c.ah.x, c.ah.w, -19, 14, "LEFT")
	r.val2:SetTextColor(0.7, 0.7, 0.7)
	r.ah2:SetTextColor(0.7, 0.7, 0.7)
	mk("src", "GameFontHighlight", c.source.x, c.source.w, -4, 16)
	mk("src2", "GameFontNormalSmall", c.source.x, c.source.w, -19, 14)
	mk("pname", "GameFontNormalLarge", 4, 640, 0, h, "LEFT")
	mk("text", "GameFontNormal", 8, 780, 0, h, "LEFT")
	return r
end

-- Zeilenbereich fuer verborgene Gegner genau ueber dem normalen (f.scroll), mit eigenem Regler (beim ersten Bedarf)
function B.buildHidden(f)
	local box = CreateFrame("Frame", nil, f)
	box:SetAllPoints(f.scroll)
	box:EnableMouseWheel(true)
	box:SetScript("OnMouseWheel", function(_, d) if B.hid then B.scrollHidden(B.hid.at - 3 * d) end end)
	f.hrows = {}
	for i = 1, B.HROWS do f.hrows[i] = B.makeHiddenRow(box, i) end
	local bar = CreateFrame("Slider", B.NAME .. "HiddenBar", box, "UIPanelScrollBarTemplate")
	-- zuerst das eigene Skript: Das der Vorlage erwartet einen ScrollFrame darueber
	bar:SetScript("OnValueChanged", function(_, v) B.scrollHidden(math.floor((v or 0) + 0.5)) end)
	bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, -16)
	bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 16)
	bar:SetWidth(16)
	bar.scrollStep = 1 -- Pfeilknoepfe: eine Zeile
	bar:SetValueStep(1)
	if bar.SetObeyStepOnDrag then bar:SetObeyStepOnDrag(true) end
	bar:SetMinMaxValues(0, 0)
	bar:SetValue(0)
	f.hbar, f.hbox = bar, box
end

-- Die sichtbaren Zeilen ab h.at + 1 zeichnen
function B.drawHidden()
	local f, h = B.win, B.hid
	local parts = {}
	for i, r in ipairs(f.hrows) do
		for _, key in ipairs(B.CELLS) do
			local n = 0
			for _, c in ipairs(h.list) do
				local row = c.cells[h.at + i]
				local cell = row and row[key]
				if cell then
					n = n + 1
					parts[n] = B.piece(c.gate, cell[1], cell[2])
				end
			end
			r[key]:SetText(B.join(parts, n))
		end
	end
end

-- Zur Zeile at blaettern (0 = oben)
function B.scrollHidden(at)
	local f, h = B.win, B.hid
	if not (f and h) or h.busy then return end
	at = math.max(0, math.min(at, h.rows - B.HROWS))
	if at == h.at then return end
	h.at = at
	f.hbar:SetValue(at)
	local ok, err = pcall(B.drawHidden)
	if not ok then B.fail(err) end
end

-- Texte aller Gegner neu aufbauen (Filter, Sortierung, neue Gegenstandsinfos) und zeichnen
function B.refreshHidden()
	local f, h = B.win, B.hid
	local skinner = B.skinner(B.profsList)
	local info, n = {}, 0
	h.rows = 0
	for _, c in ipairs(h.list) do
		local model = skinner and c.model or B.withoutSkin(c.model)
		local lines, shown, total = B.view(model, f.infoFn)
		c.cells = {}
		for _, l in ipairs(lines) do c.cells[#c.cells + 1] = B.cells(l, f.infoFn) end
		h.rows = math.max(h.rows, #c.cells)
		n = n + 1
		info[n] = B.piece(c.gate, GREY, B.infoLine(model, shown, total, B.modelValue(model, f.infoFn)))
	end
	f.info:SetText(B.join(info, n))
	f.empty:SetText(h.note or B.piece(h.none, GOLD, B.NODATA_HIDDEN))
	f.empty:Show()
	local most = math.max(0, h.rows - B.HROWS)
	h.at = math.min(h.at, most)
	h.busy = true -- der Regler meldet auch, was hier gesetzt wird; sonst bliebe ein neues Fenster an der alten Stelle stehen
	f.hbar:SetMinMaxValues(0, most)
	f.hbar:SetValue(h.at)
	h.busy = nil
	if most > 0 then f.hbar:Show() else f.hbar:Hide() end
	B.drawHidden()
end

-- Fenster fuer den verborgenen Namen fuellen und zeigen
function B.openHidden(f, name)
	local h = { at = 0, rows = 0, list = {} }
	local here, all = B.place(), true
	if not B.canMatch() then
		h.note = B.NOMATCH
	elseif not here then
		h.note = B.NOPLACE
	else
		h.list = here.list
		all = B.learnNames(h.list)
		h.none = B.setGates(name, h.list)
	end
	B.cur, B.hid = nil, h
	B.begin(f, true)
	f.mob:SetText(name)
	B.refresh()
	f:Show()
	if all then return end
	-- Fehlende Namen holt der Client gerade vom Server: gleich noch einmal vergleichen
	C_Timer.After(1, function()
		if B.hid ~= h or not f:IsShown() then return end
		local ok, err = pcall(function()
			B.learnNames(h.list)
			h.none = B.setGates(name, h.list)
			B.refresh()
		end)
		if not ok then B.fail(err) end
	end)
end

function B.showHidden(name)
	local ok, f = pcall(B.build_window)
	if not ok or not f then B.fail(f); return end
	local ok2, err = pcall(B.openHidden, f, name)
	if not ok2 then f:Hide(); B.fail(err) end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Ereignisse

-- Der Lebensbalken ueber dem Gegner gehoert zu ihm: Der Client nimmt dort den Klick an und waehlt den Gegner aus wie bei einem
-- Klick auf die Figur. Der Mausfokus kann dann der Rahmen des Balkens sein statt der Spielwelt.
local function onPlate(focus)
	local plate = C_NamePlate.GetNamePlateForUnit("mouseover")
	if not plate then return false end
	return focus == plate or (not focus:IsForbidden() and focus:GetParent() == plate)
end

function B.onWorld(focus)
	if not focus or focus == WorldFrame then return true end
	local ok, yes = pcall(onPlate, focus)
	return ok and yes
end

-- Der oberste Rahmen unter der Maus
function B.focus()
	if GetMouseFoci then
		local t = GetMouseFoci()
		return t and t[1]
	end
	return GetMouseFocus and GetMouseFocus()
end

-- Linksklick: nur auf die Spielwelt samt Lebensbalken (nicht auf Oberflaeche), Einheit unter der Maus.
function B.mouseDown(button)
	if button ~= "LeftButton" then return end
	B.wait = nil
	local focus = B.focus()
	if not B.onWorld(focus) then B.last = nil; return end
	if B.yes(UnitIsFriend and UnitIsFriend("player", "mouseover")) then B.last = nil; return end -- Freundliche (Haendler, Wachen) nicht
	local guid, now = UnitGUID and UnitGUID("mouseover"), GetTime()
	if B.looting(guid, now) then B.last = nil; return end
	local name
	if UnitName then name = UnitName("mouseover") end
	if issecretvalue and issecretvalue(guid) then
		if B.yes(UnitIsPlayer and UnitIsPlayer("mouseover")) then B.last = nil; return end
		local x, y = GetCursorPosition()
		B.clickHidden(now, name, x, y)
		return
	end
	B.click(guid, now, name)
end

-- Linke Taste losgelassen: Kurz gedrueckt war es ein Klick, sonst wurde die Kamera gedreht, und der Druck zaehlt nicht.
function B.mouseUp(button)
	if button ~= "LeftButton" then return end
	local now, wait, last = GetTime(), B.wait, B.last
	B.wait = nil
	if wait then
		if now - wait.t <= B.HOLD and not B.blocked(now) then wait.open() end
	elseif last then
		last.up = true
		if now - last.t > B.HOLD then B.last = nil end
	end
end

-- getData: Find.mobData. Gibt false zurueck, wenn der Betrachter aus bleibt (volles Addon da, oder schon angemeldet).
function B.init(getData)
	if TnnysMobLoot_Starter ~= nil or B.ev then return false end
	B.getData = getData
	local function mouse(fn, button)
		local ok, err = pcall(fn, button)
		if not ok and err ~= B.lastError then B.fail(err) end -- denselben Fehler nur einmal melden
	end
	local ev = CreateFrame("Frame")
	B.ev = ev
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	for _, name in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED" }) do pcall(ev.RegisterEvent, ev, name) end
	local okMouse = pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_DOWN")
	pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_UP") -- gaebe es das nicht, oeffnet der zweite Druck selbst (B.second)
	ev:SetScript("OnEvent", function(_, event, ...)
		if event == "PLAYER_REGEN_DISABLED" then B.hide()
		elseif event == "PLAYER_REGEN_ENABLED" or event:find("^LOOT_") then B.busy = GetTime()
		elseif event == "PLAYER_ENTERING_WORLD" then C_Timer.After(4, function() pcall(B.prepare) end)
		elseif event == "GLOBAL_MOUSE_DOWN" then mouse(B.mouseDown, ...)
		elseif event == "GLOBAL_MOUSE_UP" then mouse(B.mouseUp, ...) end
	end)
	if not okMouse and WorldFrame and WorldFrame.HookScript then
		WorldFrame:HookScript("OnMouseDown", function(_, button) mouse(B.mouseDown, button) end)
	end
	return true
end

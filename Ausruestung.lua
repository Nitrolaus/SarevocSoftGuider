-- Ausruestung.lua - die reine Logik hinter dem Ausruestungsknopf des SoftGuiders (Lua 5.1, ohne Client-Aufrufe
-- ausser dem Lesen der Teile von DurabilityFrame in readDoll).
--
-- Drei Dinge, geteilt ueber den privaten Namensraum des Addons (priv.Ausruestung), keine Globals:
--   1. merge/lit/litLabels: je Platz getragenes Teil, bestes Teil im Besitz und beste Questbelohnung
--      zusammenfuehren; welche Plaetze leuchten.
--   2. readDoll/scale: die Figur des Spiels (DurabilityFrame) Teil fuer Teil lesen, ohne sie anzufassen, und auf
--      eine kleine Flaeche umrechnen. Es wird keine Grafikdatei mitgeliefert; alles kommt zur Laufzeit vom Client.
--   3. Text: Zuwachs, Plaetze, Talentlinien und der Rechenweg als Zeichenketten.
-- Der Vergleich selbst (Zuwachs gegen das Getragene) kommt aus Bewertung.lua, mit dem echten Forever Leveling BiS aus
-- Polestar (CompareToEquipped); hier wird nur sortiert: Besitz und Belohnung eines Platzes sind beide am selben
-- Getragenen gemessen, eine Belohnung zaehlt also nur, wenn ihr delta groesser ist als das des besten Besitzstuecks.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local A = {}
priv.Ausruestung = A

local NAMES = {} -- Platznummer -> deutscher Name, aus SLOTS

-- Die Plaetze in der Reihenfolge der Tabelle: { Platznummer des Spiels, Name }.
A.SLOTS = {
	{ 1, "Kopf" }, { 2, "Hals" }, { 3, "Schulter" }, { 15, "Rücken" }, { 5, "Brust" }, { 9, "Handgelenke" },
	{ 10, "Hände" }, { 6, "Taille" }, { 7, "Beine" }, { 8, "Füße" }, { 11, "Ring 1" }, { 12, "Ring 2" },
	{ 13, "Schmuck 1" }, { 14, "Schmuck 2" }, { 16, "Waffenhand" }, { 17, "Schildhand" }, { 18, "Fernkampf" },
}
for _, s in ipairs(A.SLOTS) do NAMES[s[1]] = s[2] end

-- Farben der Figur: ab Werk wie im Spielbild, kraeftig gruen bei einem Fund. GREEN ist das Gruen der Texte, auf den kleinen
-- grauen Teilen waere es zu blass.
A.PLAIN = { 1, 1, 1 }
A.LIT = { 0.25, 1, 0.35 }
A.GREEN = { 0.42, 0.85, 0.60 }

local function num(v) return tonumber(v) or 0 end

-- Besser = groesserer Zuwachs; bei Gleichstand der groessere Prozentwert, dann die kleinere Kennung (stabil).
local function better(a, b)
	if num(a.delta) ~= num(b.delta) then return num(a.delta) > num(b.delta) end
	if num(a.pct) ~= num(b.pct) then return num(a.pct) > num(b.pct) end
	return num(a.id or a.item or a.quest) < num(b.id or b.item or b.quest)
end

local function bestPer(list)
	local best = {}
	for _, c in ipairs(list or {}) do
		local s = c.slot
		if NAMES[s] and (not best[s] or better(c, best[s])) then best[s] = c end
	end
	return best
end

-- equipped: { [platz] = { link, name, ench, enchState } }; owned, rewards und extra: Listen mit slot, delta, pct, empty, ...
-- rewards sind die Questbelohnungen, extra weitere Vorschlaege (Beute, Haendler, Handwerk).
-- others: eigene Teile, die jetzt nicht besser sind (schlechter, erst spaeter tragbar, nicht vergleichbar).
-- -> Zeilen in Tabellenreihenfolge { slot, label, equipped, owned, other, questBest, reward, alts }:
--   other = das beste davon, wenn im Besitz nichts besser ist (nur zur Ansicht),
--   questBest = beste Questbelohnung (nur, wenn ihr delta das beste Besitzstueck uebertrifft; steuert, was leuchtet),
--   reward = bester Vorschlag aus rewards und extra (gleiche Regel), alts = bis zu 3 beste Vorschlaege, bester zuerst
--   (alts[1] == reward).
A.MAX_ALTS = 3
A.MIN_CHANCE = 5

function A.better(a, b) return better(a, b) end

function A.merge(equipped, owned, rewards, extra, others)
	equipped = equipped or {}
	local sure = {} -- Belohnungen, die sich vergleichen lassen: nur sie lassen den Knopf leuchten
	for _, c in ipairs(rewards or {}) do
		if not c.effect then sure[#sure + 1] = c end
	end
	local bo, bq, bn = bestPer(owned), bestPer(sure), bestPer(others)
	local pool, seen = {}, {}
	for _, list in ipairs({ rewards or {}, extra or {} }) do
		for _, c in ipairs(list) do
			local s = c.slot
			if NAMES[s] and not (c.item and seen[c.item]) then
				if c.item then seen[c.item] = true end
				pool[s] = pool[s] or {}
				pool[s][#pool[s] + 1] = c
			end
		end
	end
	local rows = {}
	for _, s in ipairs(A.SLOTS) do
		local id = s[1]
		local o, q = bo[id], bq[id]
		if o and q and not (num(q.delta) > num(o.delta)) then q = nil end
		local alts = {}
		local list = pool[id]
		if list then
			table.sort(list, better)
			for _, c in ipairs(list) do
				if #alts >= A.MAX_ALTS then break end
				if not o or num(c.delta) > num(o.delta) then alts[#alts + 1] = c end
			end
		end
		rows[#rows + 1] = { slot = id, label = s[2], equipped = equipped[id], owned = o, other = not o and bn[id] or nil,
			questBest = q, reward = alts[1], alts = alts }
	end
	return rows
end

-- Menge der Plaetze mit Besitz- oder Questfund (reine Beute- und Haendlervorschlaege lassen die Figur nicht leuchten).
function A.lit(rows)
	local set = {}
	for _, r in ipairs(rows or {}) do
		if r.owned or r.questBest then set[r.slot] = true end
	end
	return set
end

-- "Kopf, Ring, Schmuck": die Namen ohne Ziffer, je Name einmal, in Tabellenreihenfolge.
function A.litLabels(rows)
	local out, seen = {}, {}
	for _, r in ipairs(rows or {}) do
		if r.owned or r.questBest then
			local n = r.label:gsub("%s%d+$", "")
			if not seen[n] then seen[n] = true; out[#out + 1] = n end
		end
	end
	return out
end

-- Gewinn eines Vorschlags: "+12 %", "freier Platz", "nicht vergleichbar" (Schmuck, der ueber einen Effekt wirkt) oder "Upgrade".
function A.gain(c)
	if c.empty then return "freier Platz" end
	if c.effect then return "nicht vergleichbar" end
	if c.pct then return string.format("%+.0f %%", c.pct) end
	return "Upgrade"
end

-- Unterschied zweier Teile in Prozent: unter NEAR reicht die Genauigkeit der Gewichte nicht fuer ein Urteil.
A.NEAR = 3
function A.pct(p)
	if math.abs(p) < A.NEAR then return "etwa gleich gut" end
	return string.format("%+.0f %%", p)
end

-- "Frost -13 %", wenn das zweite Urteil ({ pct, name } aus Skillung.lua) dem ersten widerspricht, sonst nil.
function A.clash(pct, second)
	if not (pct and second) then return nil end
	local p = second.pct
	if (pct >= A.NEAR and p <= -A.NEAR) or (pct <= -A.NEAR and p >= A.NEAR) then
		return second.name .. " " .. A.pct(p)
	end
	return nil
end

-- Zweite Zeile eines eigenen Teils: "Taschen +15 %", "Taschen +18 %, wenn verzaubert", "Bank -23 %", "Bank +9 %, ab Stufe 57".
-- o = { where, pct (verzaubert wie das getragene), now (wie es ist), needs, req, empty, effect, second }
function A.ownLine(o)
	local where = tostring(o.where)
	if o.effect and not o.empty then return where .. ", nicht vergleichbar" end
	local p = (o.needs or o.req) and o.pct or o.now or o.pct
	if o.empty or not p then return where .. " " .. A.gain(o) .. (o.req and ", ab Stufe " .. o.req or "") end
	local note = (o.req and "ab Stufe " .. o.req) or (o.needs and "wenn verzaubert") or A.clash(p, o.second)
	local text = A.pct(p)
	return where .. (text:find("%%") and " " or ", ") .. text .. (note and ", " .. note or "")
end

---------------------------------------------------------------------------
-- Talentlinie und Rechenweg
---------------------------------------------------------------------------

-- Die Talentlinien (Schluessel aus Bewertung.lua); gleiche Schluessel verschiedener Klassen heissen auch im Spiel gleich.
local LINES = {
	arms = "Waffen", fury = "Furor", protection = "Schutz", holy = "Heilig", retribution = "Vergeltung",
	beastmastery = "Tierherrschaft", marksmanship = "Treffsicherheit", survival = "Überleben", survivalmelee = "Überleben",
	assassination = "Meucheln", combat = "Kampf", subtlety = "Täuschung", discipline = "Disziplin", shadow = "Schatten",
	elemental = "Elementar", enhancement = "Verstärkung", restoration = "Wiederherstellung", arcane = "Arkan", fire = "Feuer",
	frost = "Frost", affliction = "Gebrechen", demonology = "Dämonologie", destruction = "Zerstörung",
	balance = "Gleichgewicht", feral = "Wilder Kampf", feral_tank = "Wilder Kampf, Bär",
}

-- guessed: noch keine Talente gelesen, gerechnet wird mit der ueblichen Linie der Klasse.
function A.line(spec, guessed)
	local name = LINES[spec] or tostring(spec)
	return guessed and name .. ", noch ohne Talente" or name
end

-- Welche der beiden Skillungen gerade gilt; nil, solange es nur eine gibt.
function A.skill(group, groups)
	if num(groups) < 2 or num(group) < 1 then return nil end
	return (group == 1 and "primäre Skillung") or (group == 2 and "sekundäre Skillung") or group .. ". Skillung"
end

-- Wertschluessel aus Bewertung.lua -> Name; ein % am Ende: der Wert steht in Prozent.
local STATS = {
	str = "Stärke", agi = "Beweglichkeit", sta = "Ausdauer", int = "Intelligenz", spi = "Willenskraft", armor = "Rüstung",
	health = "Gesundheit", mana = "Mana", dps = "Schaden pro Sekunde", ap = "Angriffskraft", rap = "Angriffskraft (Distanz)",
	sp = "Zaubermacht", heal = "Heilung", mp5 = "Mana alle 5 Sek.", hp5 = "Gesundheit alle 5 Sek.", defense = "Verteidigung",
	blockValue = "Blockwert", spellPen = "Zauberdurchschlag", spArcane = "Arkanschaden", spFire = "Feuerschaden",
	spFrost = "Frostschaden", spHoly = "Heiligschaden", spNature = "Naturschaden", spShadow = "Schattenschaden",
	crit = "Kritische Treffer%", spellCrit = "Kritische Zaubertreffer%", hit = "Trefferchance%", spellHit = "Zaubertreffer%",
	haste = "Tempo%", expertise = "Waffenkunde", armorPen = "Rüstungsdurchschlag", dodge = "Ausweichen%", parry = "Parieren%",
	block = "Blocken%",
}

-- Punkte und krumme Werte mit einer Stelle und Komma: 19.4 -> "19,4", 13 -> "13" (bei fix immer mit Stelle).
function A.points(v, fix)
	local t = string.format("%.1f", num(v))
	if not fix then t = t:gsub("%.0$", "") end
	return (t:gsub("%.", ","))
end

-- "Intelligenz 13", "Zaubertreffer 1 %"
function A.stat(key, value)
	local name, percent = (STATS[key] or tostring(key)):match("^(.-)(%%?)$")
	return name .. " " .. A.points(value) .. (percent ~= "" and " %" or "")
end

---------------------------------------------------------------------------
-- Verzauberung lesen und Vorschlagstexte
---------------------------------------------------------------------------

-- Verzauberungsnummer aus dem Link ("item:<id>:<verzauberung>:..."), 0 wenn leer.
function A.enchantId(link)
	if type(link) ~= "string" then return 0 end
	return tonumber(link:match("item:%d+:(%d*)")) or 0
end

local NOT_ENCH = { "Anlegen:", "Benutzen:", "Chance bei Treffer:", "Equip:", "Use:", "Chance on hit:", "(" }

-- lines: Liste { leftText, type, leftColor = { r, g, b } } (Zeile 1 ist der Name). -> Text der Verzauberung oder nil.
function A.enchantFromLines(lines, enchantType, enchantId)
	lines = lines or {}
	local function strip(t) return (tostring(t):gsub("^Verzaubert: ", ""):gsub("^Enchanted: ", "")) end
	if enchantType ~= nil then
		for _, l in ipairs(lines) do
			if l.type == enchantType and l.leftText and l.leftText ~= "" then return strip(l.leftText) end
		end
	end
	if (tonumber(enchantId) or 0) <= 0 then return nil end
	for i = 2, #lines do
		local l = lines[i]
		local c = l and l.leftColor
		local t = l and l.leftText
		if type(t) == "string" and t ~= "" and type(c) == "table" and num(c.r) < 0.3 and num(c.g) > 0.85 and num(c.b) < 0.3 then
			local skip = false
			for _, p in ipairs(NOT_ENCH) do
				if t:sub(1, #p) == p then skip = true; break end
			end
			if not skip then return strip(t) end
		end
	end
	return nil
end

-- Plaetze, die man verzaubern kann (Brust, Fuesse, Handgelenke, Haende, Ruecken, Waffenhand).
A.ENCHANTABLE = { [5] = true, [8] = true, [9] = true, [10] = true, [15] = true, [16] = true }

-- "ench" mit Text oder mit ihrer Nummer aus dem Verweis (id; der Text kann noch fehlen), "none" wenn der Platz sich verzaubern
-- liesse, sonst nil. kind (nur Plaetze 17 und 18):
-- "shield" oder "weapon" in der Schildhand, "scope" fuer Fernkampfwaffen mit Zielfernrohr (Bogen, Gewehr, Armbrust).
function A.enchantState(slot, text, kind, id)
	if text or (tonumber(id) or 0) > 0 then return "ench" end
	if A.ENCHANTABLE[slot] then return "none" end
	if slot == 17 and (kind == "shield" or kind == "weapon") then return "none" end
	if slot == 18 and kind == "scope" then return "none" end
	return nil
end

---------------------------------------------------------------------------
-- Ruestungsset (Lederverarbeitung) und Melder fuer fehlende Verzauberung
---------------------------------------------------------------------------

-- Plaetze, auf die ein Ruestungsset passt (Fuesse, Beine, Brust, Haende), seine Verzauberungsnummern und die Sets selbst.
A.KIT_SLOTS = { [5] = true, [7] = true, [8] = true, [10] = true }
A.KIT_IDS = { [15] = true, [16] = true, [17] = true, [18] = true, [1843] = true }
A.KIT_ITEMS = {
	[2304] = "Leichtes Rüstungsset", [2313] = "Mittleres Rüstungsset", [4265] = "Schweres Rüstungsset",
	[8173] = "Dickes Rüstungsset", [15564] = "Unverwüstliches Rüstungsset",
}
local KIT_BONUS = { [8] = true, [16] = true, [24] = true, [32] = true, [40] = true }

local function isLetterAt(text, pos)
	local b = text:byte(pos)
	return b ~= nil and ((b >= 65 and b <= 90) or (b >= 97 and b <= 122) or b >= 128)
end

-- Steht im Text ein Ruestungsbonus von genau 8, 16, 24, 32 oder 40 ("Ruestung +N", "+N Ruestung", "Armor +N", "+N Armor")?
function A.isKitText(text)
	if type(text) ~= "string" then return false end
	for _, p in ipairs({ "Rüstung %+(%d+)()", "%+(%d+) Rüstung()", "Armor %+(%d+)()", "%+(%d+) Armor()" }) do
		for n, after in text:gmatch(p) do
			if KIT_BONUS[tonumber(n)] and not (p:sub(1, 1) == "%" and isLetterAt(text, after)) then return true end
		end
	end
	return false
end

-- Ist die Verzauberung eines getragenen Teils ein Ruestungsset?
function A.isKit(slot, enchantId, text)
	if not A.KIT_SLOTS[slot] then return false end
	return (A.KIT_IDS[enchantId] or A.isKitText(text)) and true or false
end

-- Das goldene Wort vor der Verzauberung.
function A.enchantLabel(isKit)
	return isKit and "Rüstungsset:" or "Verzaubert:"
end

local TARGETS = {
	{ { "zweihand", "2h" }, "2h" }, { { "waffe", "weapon" }, "weapon" }, { { "schild", "shield" }, "shield" },
	{ { "armschiene", "bracer" }, 9 }, { { "brust", "chest" }, 5 }, { { "umhang", "cloak" }, 15 },
	{ { "stiefel", "boots" }, 8 }, { { "handschuh", "gloves" }, 10 }, { { "halskette", "necklace" }, 2 },
}

-- Kurzform von WoW Forever ("Umhang - Verteidigung", ohne "verzaubern"): gilt nur mit genau einem dieser Woerter vor " - ".
local SHORT_HEADS = { armschiene = true, brust = true, umhang = true, stiefel = true, handschuhe = true, schild = true,
	waffe = true, zweihandwaffe = true, halskette = true }

-- Name eines bekannten Rezepts -> "kit" | "ench", Ziel (Platznummer, "2h", "weapon", "shield") | nil.
-- Langform "Umhang verzaubern - ..." / "Enchant Cloak - ...", Kurzform "Umhang - ..." (so heissen sie in WoW Forever).
function A.recipeTarget(name)
	if type(name) ~= "string" then return nil end
	local low = name:gsub("Ü", "ü"):gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end) -- nur ASCII, UTF-8 bleibt heil
	if low:find("rüstungsset", 1, true) or low:find("armor kit", 1, true) then return "kit" end
	local cut = low:find(" - ", 1, true)
	local head = cut and low:sub(1, cut - 1) or low
	local long = low:find("verzaubern", 1, true) or low:sub(1, 8) == "enchant "
	if not long and not (cut and SHORT_HEADS[head]) then return nil end
	for _, t in ipairs(TARGETS) do
		for _, w in ipairs(t[1]) do
			if head:find(w, 1, true) then return "ench", t[2] end
		end
	end
	return nil
end

-- Passt ein Rezeptziel auf den Platz? kind: "shield"/"weapon" in der Schildhand, is2H: Zweihandwaffe in der Waffenhand.
function A.recipeFits(target, slot, kind, is2H)
	if type(target) == "number" then return target == slot end
	if target == "shield" then return slot == 17 and kind == "shield" end
	if target == "2h" then return slot == 16 and is2H and true or false end
	if target == "weapon" then return slot == 16 or (slot == 17 and kind == "weapon") end
	return false
end

-- Melder: laesst sich ein unverzaubertes Teil leicht verzaubern? info = { ench, kind, is2H }, recipeNames = { [id] = name },
-- bagKits = Namen der Ruestungssets in den Taschen. -> { icon = "kit" | "ench", text, tips } oder nil.
function A.missing(slot, info, recipeNames, bagKits)
	info = info or {}
	if info.ench then return nil end
	local ench, kits = {}, {}
	for _, name in pairs(recipeNames or {}) do
		local what, target = A.recipeTarget(name)
		if what == "ench" and A.recipeFits(target, slot, info.kind, info.is2H) then ench[#ench + 1] = name
		elseif what == "kit" and A.KIT_SLOTS[slot] then kits[#kits + 1] = name end
	end
	table.sort(ench)
	table.sort(kits)
	local bag = {}
	if A.KIT_SLOTS[slot] then
		for _, n in ipairs(bagKits or {}) do bag[#bag + 1] = n end
	end
	if #ench == 0 and #bag == 0 and #kits == 0 then return nil end
	local out
	if #bag > 0 then
		out = { icon = "kit", text = "Rüstungsset fehlt - " .. bag[1] .. " in der Tasche" }
	elseif #ench > 0 then
		out = { icon = "ench", text = "Verzauberung fehlt - kannst du selbst" }
	else
		out = { icon = "kit", text = "Rüstungsset fehlt - kannst du herstellen" }
	end
	local tips = {}
	local function add(list, suffix)
		for _, n in ipairs(list) do
			if #tips < 8 then tips[#tips + 1] = n .. " (" .. suffix .. ")" end
		end
	end
	add(ench, "Rezept bekannt")
	add(bag, "in der Tasche")
	add(kits, "kannst du herstellen")
	out.tips = tips
	return out
end

-- Zusammenfassung der Verzauberungen: list = { { label, state = "done" | "open" } } -> gefaerbter Text oder nil.
function A.enchSummary(list)
	local done, open = 0, {}
	for _, e in ipairs(list or {}) do
		if e.state == "done" then done = done + 1
		elseif e.state == "open" then open[#open + 1] = tostring(e.label) end
	end
	local total = done + #open
	if total == 0 then return nil end
	if #open == 0 then
		if total >= 2 then return "|cff4cff4cAlle " .. total .. " Teile sind verzaubert|r" end
		return "|cff4cff4c1 Teil verzaubert|r"
	end
	local names
	if #open == 1 then names = open[1]
	else names = table.concat(open, ", ", 1, #open - 1) .. " und " .. open[#open] end
	return "|cffffd100" .. done .. " " .. (done == 1 and "Teil" or "Teile") .. " verzaubert|r" .. ", "
		.. "|cffff9f43" .. #open .. " noch nicht: " .. names .. "|r"
end

-- Kupfer als "2g 10s", "45s", "12k", "1g" (hoechstens zwei Einheiten, die groessten).
function A.coins(copper)
	copper = math.floor(num(copper))
	local g, s, k = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. "g" end
	if s > 0 and #out < 2 then out[#out + 1] = s .. "s" end
	if k > 0 and #out < 2 then out[#out + 1] = k .. "k" end
	if #out == 0 then return "0k" end
	return table.concat(out, " ")
end

local function chanceText(c)
	local t = string.format("%.1f", num(c))
	return (t:gsub("%.0$", ""))
end

local GREYTXT = "|cffd0d0d0"

local function join(...)
	local parts = {}
	for _, v in ipairs({ ... }) do
		if v and v ~= "" then parts[#parts + 1] = tostring(v) end
	end
	return table.concat(parts, ", ")
end

-- Zweite Zeile eines Vorschlags, farbig nach Art. coinFn (optional) formt den Preis, ab Werk A.coins.
function A.sourceLine(s, coinFn)
	coinFn = coinFn or A.coins
	local kind = s.kind or (s.quest and "quest" or nil)
	if kind == "drop" then
		local t = join(s.npc, s.place)
		t = t .. " - " .. (s.chance and chanceText(s.chance) or "?") .. " %"
		return "|cffff9f43Beute:|r " .. GREYTXT .. t .. "|r"
	elseif kind == "quest" then
		return "|cffffd100Quest:|r " .. GREYTXT .. join(s.title or (s.quest and ("#" .. tostring(s.quest))), s.zone) .. "|r"
	elseif kind == "vendor" then
		local t = join(s.npc, s.place)
		if s.price and num(s.price) > 0 then t = t .. " - " .. tostring(coinFn(s.price)) end
		if s.limited then t = t .. " (begrenzt)" end
		return "|cffd8d8d8Händler:|r " .. GREYTXT .. t .. "|r"
	elseif kind == "craft" then
		return "|cff8fd3ffSelbst herstellen:|r " .. GREYTXT .. join(s.prof) .. ", Rezept bekannt|r"
	end
	return ""
end

-- Nimmt eine Quellzeile von Polestar an? -> Art ("drop", "vendor", "craft") oder nil. known(spell): Rezept bekannt?
-- item und world (siehe Erreichbar.lua, beide oder keins): dann zaehlt nur, was es in WoW Forever schon gibt.
function A.acceptSource(row, known, item, world)
	if type(row) ~= "table" or row.available == false then return nil end
	if world and not priv.Erreichbar.source(row.src or row, item or {}, world) then return nil end
	if row.type == "drop" then
		if world or num(row.chance) >= A.MIN_CHANCE then return "drop" end
	elseif row.type == "vendor" then
		return "vendor"
	elseif row.type == "craft" then
		local spell = type(row.src) == "table" and row.src.spell or nil
		if spell and type(known) == "function" and known(spell) then return "craft" end
	end
	return nil
end

---------------------------------------------------------------------------
-- Die Figur des Spiels lesen
---------------------------------------------------------------------------

-- Teilname (klein) -> Plaetze, fuer die das Teil gruen wird: der eigene zuerst, danach Plaetze ohne eigenes Teil dort, wo man
-- sie traegt: Hals und Schmuck an der Brust, Umhang an den Schultern, Ringe und Waffen an den Haenden (bis 1.38.0 ein gruenes
-- Kaestchen daneben). Schwert und Schild des Spiels (Weapon, Shield) fehlen absichtlich: Mit ihnen wuerde der Ritter kleiner.
local PARTS = {
	head = { 1 }, shoulders = { 3, 15 }, chest = { 5, 2, 13, 14 }, waist = { 6 }, legs = { 7 }, feet = { 8 }, wrists = { 9 },
	hands = { 10, 11, 12, 16, 17 }, ranged = { 18 },
}
local DEFAULT_PARTS = { "Head", "Shoulders", "Chest", "Waist", "Legs", "Feet", "Wrists", "Hands", "Ranged" }

-- Ort von Punkt `p` in einem Rechteck w x h, von links oben aus gezaehlt (y nach unten).
local function anchorXY(p, w, h)
	local x, y = 0, 0
	if p == "TOP" or p == "CENTER" or p == "BOTTOM" then x = w / 2 elseif p == "TOPRIGHT" or p == "RIGHT" or p == "BOTTOMRIGHT" then x = w end
	if p == "LEFT" or p == "CENTER" or p == "RIGHT" then y = h / 2 elseif p == "BOTTOMLEFT" or p == "BOTTOM" or p == "BOTTOMRIGHT" then y = h end
	return x, y
end

local function call(obj, method, ...)
	if type(obj) ~= "table" and type(obj) ~= "userdata" then return nil end
	local f = obj[method]
	if type(f) ~= "function" then return nil end
	local ok, a, b, c, d, e, f2, g, h = pcall(f, obj, ...)
	if not ok then return nil end
	return a, b, c, d, e, f2, g, h
end

-- Linke obere Ecke des Teils, bezogen auf die linke obere Ecke des Rahmens; y waechst nach unten. nil, wenn unlesbar.
local function offsetOf(frame, part, fw, fh, pw, ph)
	local point, rel, relPoint, ox, oy = call(part, "GetPoint", 1)
	if point and (rel == nil or rel == frame) and tonumber(ox) and tonumber(oy) then
		local rx, ry = anchorXY(relPoint or point, fw, fh)
		local px, py = anchorXY(point, pw, ph)
		return rx + ox - px, ry - oy - py
	end
	local pl, pt, fl, ft = call(part, "GetLeft"), call(part, "GetTop"), call(frame, "GetLeft"), call(frame, "GetTop")
	if tonumber(pl) and tonumber(pt) and tonumber(fl) and tonumber(ft) then return pl - fl, ft - pt end
	return nil
end

local function partOf(env, frame, name)
	local p = env["Durability" .. name]
	if p == nil then p = frame[name] end
	return p
end

-- Liest die Teile von DurabilityFrame (nur lesen, nichts umhaengen, keine Farbe setzen).
-- env: die Tabelle der Globals (ab Werk _G). -> { ok, fallback, parts, w, h }; ohne Figur ok = false, fallback = true.
-- Ein Teil: { name, slots, atlas | tex + coord, x, y, w, h } mit x, y von links oben im Rahmen.
function A.readDoll(env)
	env = env or _G
	local out = { ok = false, fallback = true, parts = {}, w = 0, h = 0 }
	local frame = env.DurabilityFrame
	if type(frame) ~= "table" and type(frame) ~= "userdata" then return out end
	local fw, fh = tonumber(call(frame, "GetWidth")) or 0, tonumber(call(frame, "GetHeight")) or 0
	local names = {}
	local list = env.INVENTORY_ALERT_STATUS_SLOTS
	if type(list) == "table" then
		for _, e in ipairs(list) do
			local n = type(e) == "table" and e.slot or e
			if type(n) == "string" then names[#names + 1] = n end
		end
	end
	if #names == 0 then names = DEFAULT_PARTS end
	local minX, minY, maxX, maxY
	for _, name in ipairs(names) do
		local slots = PARTS[name:lower()]
		local part = slots and partOf(env, frame, name)
		if part then
			local atlas = call(part, "GetAtlas")
			local tex, coord
			if type(atlas) ~= "string" or atlas == "" then
				atlas = nil
				tex = call(part, "GetTexture")
				local c = { call(part, "GetTexCoord") }
				if #c >= 4 then coord = c end
			end
			local pw, ph = tonumber(call(part, "GetWidth")) or 0, tonumber(call(part, "GetHeight")) or 0
			if (atlas or tex) and pw > 0 and ph > 0 then
				local x, y = offsetOf(frame, part, fw, fh, pw, ph)
				if x then
					out.parts[#out.parts + 1] = { name = name, slots = slots, atlas = atlas, tex = tex, coord = coord, x = x, y = y, w = pw, h = ph }
					minX, minY = math.min(minX or x, x), math.min(minY or y, y)
					maxX, maxY = math.max(maxX or (x + pw), x + pw), math.max(maxY or (y + ph), y + ph)
				end
			end
		end
	end
	if #out.parts == 0 then return out end
	for _, p in ipairs(out.parts) do p.x, p.y = p.x - minX, p.y - minY end
	out.ok, out.fallback, out.w, out.h = true, false, maxX - minX, maxY - minY
	return out
end

-- Die Figur in eine Flaeche aw x ah einpassen (Seitenverhaeltnis bleibt, mittig). -> Liste { part, x, y, w, h },
-- x und y von links oben der Flaeche; nil, wenn die Figur leer ist.
function A.scale(doll, aw, ah)
	if not (doll and doll.ok and doll.w > 0 and doll.h > 0) then return nil end
	local k = math.min(aw / doll.w, ah / doll.h)
	local ox, oy = (aw - doll.w * k) / 2, (ah - doll.h * k) / 2
	local out = {}
	for _, p in ipairs(doll.parts) do
		out[#out + 1] = { part = p, x = ox + p.x * k, y = oy + p.y * k, w = p.w * k, h = p.h * k }
	end
	return out
end

-- Ist an einem der Plaetze des Teils ein Fund?
function A.partLit(part, lit)
	for _, s in ipairs(part.slots) do
		if lit and lit[s] then return true end
	end
	return false
end

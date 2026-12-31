-- Was es in WoW Forever heute schon gibt. Polestars Codex kennt auch Beute, Haendler und Quests, die Blizzard noch
-- nicht freigegeben hat: Ungefiltert stammen die Vorschlaege auf Stufe 60 fast alle aus geschlossenen Raids.
--
-- Eingaben: Datensaetze aus Polestars Codex (Quelle, Gegenstand, Quest) und die Welt des Spielers
--   { npc = Funktion: Nummer -> NPC, side = "A" | "H" | nil, chance = kleinste brauchbare Chance in Prozent }.
-- Ergebnis: ja oder nein. Diese Datei fragt weder das Spiel noch Polestar selbst.
-- Grenze: Die drei Listen sind Handarbeit, Stand 31.12.2026, nach Blizzards Meldung "World of Warcraft: Forever Raids
-- Now Live" (offen sind Huegelgrabtiefen, Hyjalgipfel und Onyxias Hort) und Polestars Aufzeichnungen: Von 240 Quests
-- der alten Raids bekamen Spieler bisher eine einzige angeboten. Oeffnet Blizzard einen davon, muss er hier heraus.

local _, priv = ...
local E = {}
priv.Erreichbar = E

-- Was hier nicht steht, gilt als offen: Einen neuen Raid zeigt das Fenster von selbst, sobald Polestar ihn kennt.
local CLOSED = {
	["molten-core"] = true, ["blackwing-lair"] = true, zulgurub = true, ["ruins-of-ahnqiraj"] = true,
	["ahnqiraj-temple"] = true, naxxramas = true,
}

-- Azuregos, Lord Kazzak und die Smaragddrachen Ysondre, Lethon, Emeriss und Taerar
local WORLD_BOSS = { [6109] = true, [12397] = true, [14887] = true, [14888] = true, [14889] = true, [14890] = true }

-- Sie verkaufen nur, was einen Rang im Kampf gegen Spieler verlangt; den Rang nennt das Spiel einem Addon nicht.
local RANK_VENDOR = {
	[12777] = true, [12781] = true, [12782] = true, [12784] = true, [12785] = true, [12805] = true, -- Sturmwind
	[12792] = true, [12799] = true, [14581] = true, -- Orgrimmar
}

-- So viele Gegner teilen sich hoechstens die eigene Beute eines Bosses (in Scholomance sechs); mehr heisst Streubeute.
local OWN_LOOT = 6

local NEUTRAL = 4 -- Rufstufe, die gilt, solange das Spiel fuer eine Fraktion keine nennt (wie bei Polestar)

-- Haben Spieler die Beute dieses Gegners in WoW Forever schon gesehen?
local function recorded(src)
	for _, from in ipairs(src.from or {}) do
		if from == "recordings" then return true end
	end
	return false
end

local function droppers(rec)
	local n = 0
	for _, src in ipairs(rec.sources or {}) do
		if src.type == "drop" then n = n + 1 end
	end
	return n
end

-- Faellt es oft genug? Fehlt die Chance, muss es in WoW Forever belegt und eigene Beute weniger Gegner sein.
local function drops(src, rec, world)
	if src.chance then return src.chance >= world.chance end
	return recorded(src) and droppers(rec) <= OWN_LOOT
end

-- Kommt der Spieler ueber diese Quelle heute an das Teil? Zaehlt Beute, Haendler und Handwerk; Quests prueft E.quest.
function E.source(src, rec, world)
	local npc = src.npc and world.npc(src.npc) or {}
	if CLOSED[src.instance or npc.instance or ""] then return false end
	if src.type == "vendor" then return not RANK_VENDOR[src.npc] end
	if src.type ~= "drop" then return src.type == "craft" end
	local friend = world.side ~= nil and npc.faction == world.side
	return not WORLD_BOSS[src.npc] and not friend and drops(src, rec, world)
end

-- Hat das Teil wenigstens eine solche Quelle? rec = nil: Der Codex kennt es nicht.
function E.item(rec, world)
	for _, src in ipairs(rec and rec.sources or {}) do
		if E.source(src, rec, world) then return true end
	end
	return false
end

-- Bietet der Geber die Quest an? standing(Fraktion) nennt die Rufstufe des Spielers, 4 = neutral bis 8 = ehrfuerchtig.
function E.quest(q, standing)
	if q.title and q.title:find("^%s*<") then return false end -- Platzhalter der Entwickler, "<NYI> Ring of the Dawn"
	local rep = q.acceptRep
	if not rep then return true end
	local have = standing and tonumber((standing(rep.faction))) or NEUTRAL
	return q.seen == true and have >= rep.standing
end

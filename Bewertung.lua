-- Bewertung.lua - Ersatz fuer die Schnittstelle ForeverLevelingBiS_API (Fassung 2) im SoftGuider.
--
-- Abgeleitet von Polestar 0.4.5.2 (Gear/Gear.lua, Gear/Weights.lua, Gear/SpecData.lua).
-- Copyright (c) 2026 The Polestar authors
-- Lizenz: GNU General Public License, Version 3 (GPL-3.0), wie Polestar und der SoftGuider.
-- Die Gewichte stammen aus PoleSim (https://polesim.petllama.com), abgeleitet von wowsims
-- (MIT, Copyright (c) 2024 wowsims team, https://github.com/wowsims); siehe THIRD-PARTY-NOTICES.md.
--
-- Zweck: Polestar 0.5.0 bewertet Ausruestung nur ueber die Schnittstelle des Addons ForeverLevelingBiS
-- (Gear/FLB.lua) und fragt das Global ForeverLevelingBiS_API bei JEDEM Aufruf neu ab (kein Zwischenspeicher
-- ausser dem Eintrag, ob es seinen OnChanged-Haken schon gesetzt hat). Fehlt das echte Addon, legt diese
-- Datei einen Ersatz an, der mit den Gewichten und der Wertung von Polestar 0.4.5.2 antwortet, damit die
-- Zeile "Aufwertung / Abwertung" im Tooltip und die Ausruestungsfunktionen (CompareToEquipped, IsUpgrade,
-- RouteUpgrades) auch ohne ForeverLevelingBiS arbeiten. Ist das echte Addon da (Global oder geladen),
-- passiert hier nichts. Der Ersatz traegt isStandIn = true.
--
-- Die Antworten folgen der Beschreibung in Polestars Gear/FLB.lua:
--   version = 2
--   IsUpgrade(link) -> bool
--   OnChanged(func)
--   GetSpec() -> spec, setup, classFile
--   GetWeights(classFile, spec, level, setup) -> { kurzer Wertname = Zahl }, info
--   ScoreItem(link, offHand) -> Wertung | nil, true solange der Gegenstand laedt
--   GetGain(link) -> Gewinn in Wertungspunkten | nil, true solange etwas laedt
-- Jede Funktion faengt Fehler ab (pcall) und liefert dann nichts statt eines Fehlers.
--
-- Nicht uebernommen aus 0.4.5.2: die Rassenmerkmale (RACIALS), eigene Gewichtsaenderungen (Adjust.lua),
-- Pawn-Skalen, die Talent-Umrechnung Mentale Gewandtheit (die Baender enthalten die Talente schon) und die
-- Waffen- und Berufsfertigkeit in der Tragbarkeitspruefung.
--
-- Eigener Zusatz des SoftGuiders (1.37.0):
--   - Ein Teil zaehlt mit seiner Verzauberung. C_Item.GetItemStats nennt sie nicht; die Werte stehen in ENCHANTS.
--   - Angriffskraft zaehlt fuer Jaeger wie Distanzangriffskraft (die Gewichte kennen nur diese, die Teile nur jene).
--   - Als Aufwertung gilt erst ein Gewinn ab MIN_PCT.
--   - priv.Bewertung: Vergleich und Rechenweg fuer das Ausruestungsfenster (siehe ganz unten).
--   - Jede Skillung rechnet fuer ihren Zweck, solo, Dungeon oder Raid (modeOf und Skillung.lua; Raidgewichte.lua).
--   - Trefferchance zaehlt nur bis zu ihrer Grenze (1.45.0, Trefferchance.lua). Jaeger bekommen keine Wurfwaffen mehr.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end

if type(_G.ForeverLevelingBiS_API) == "table" then return end
do
	local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	if type(isLoaded) == "function" then
		local ok, loaded = pcall(isLoaded, "ForeverLevelingBiS")
		if ok and loaded then return end
	end
end

local type, pairs, ipairs, pcall, tonumber, tostring, next, select, setmetatable =
	type, pairs, ipairs, pcall, tonumber, tostring, next, select, setmetatable
local floor = math.floor
local sort = table.sort

-- Die Tabellen von Polestar 0.4.5.2 (Gear.CLASSES, WEIGHTS, WEIGHT_BANDS, ...).
local Gear = {}

---------------------------------------------------------------------------
-- Daten aus Polestar 0.4.5.2 (Weights.lua, SpecData.lua), unveraendert
---------------------------------------------------------------------------
do
-- Weights.lua (0.4.5.2)
-- Specs in talent order: Forever's talent columns left to right, the same as
-- the talent-tab (C_SpecializationInfo) index. `names` are the enUS column
-- names, matched first; the position is the fallback (other languages).
-- `default` is the usual levelling spec, used before any talent point is spent.
Gear.CLASSES = {
	WARRIOR = { bit = 1, default = "arms", specs = {
		{ key = "arms", label = "Arms", names = { "arms" } },
		{ key = "fury", label = "Fury", names = { "fury" } },
		{ key = "protection", label = "Protection (tank)", names = { "protection" } },
	} },
	PALADIN = { bit = 2, default = "retribution", canHeal = true, specs = {
		{ key = "holy", label = "Holy (healer)", names = { "holy" } },
		{ key = "protection", label = "Protection (tank)", names = { "protection" } },
		{ key = "retribution", label = "Retribution", names = { "retribution" } },
	} },
	HUNTER = { bit = 4, default = "beastmastery", specs = {
		{ key = "beastmastery", label = "Beast Mastery", names = { "beastmastery" } },
		{ key = "marksmanship", label = "Marksmanship", names = { "marksmanship" } },
		{ key = "survival", label = "Survival", names = { "survival" } },
	} },
	ROGUE = { bit = 8, default = "combat", specs = {
		{ key = "assassination", label = "Assassination", names = { "assassination" } },
		{ key = "combat", label = "Combat", names = { "combat" } },
		{ key = "subtlety", label = "Subtlety", names = { "subtlety" } },
	} },
	PRIEST = { bit = 16, default = "shadow", canHeal = true, specs = {
		{ key = "discipline", label = "Discipline", names = { "discipline" } },
		{ key = "holy", label = "Holy (healer)", names = { "holy" } },
		{ key = "shadow", label = "Shadow", names = { "shadow" } },
	} },
	SHAMAN = { bit = 64, default = "enhancement", canHeal = true, specs = {
		{ key = "elemental", label = "Elemental", names = { "elemental" } },
		{ key = "enhancement", label = "Enhancement", names = { "enhancement" } },
		{ key = "restoration", label = "Restoration (healer)", names = { "restoration" } },
	} },
	MAGE = { bit = 128, default = "frost", specs = {
		{ key = "arcane", label = "Arcane", names = { "arcane" } },
		{ key = "fire", label = "Fire", names = { "fire" } },
		{ key = "frost", label = "Frost", names = { "frost" } },
	} },
	WARLOCK = { bit = 256, default = "affliction", specs = {
		{ key = "affliction", label = "Affliction", names = { "affliction" } },
		{ key = "demonology", label = "Demonology", names = { "demonology" } },
		{ key = "destruction", label = "Destruction", names = { "destruction" } },
	} },
	DRUID = { bit = 1024, default = "feral", canHeal = true, trees = 3, specs = {
		{ key = "balance", label = "Balance", names = { "balance" } },
		{ key = "feral", label = "Feral", names = { "feral", "feralcombat" } },
		{ key = "restoration", label = "Restoration (healer)", names = { "restoration" } },
		{ key = "feral_tank", label = "Feral (Bear)", names = {} },
	} },
}

-- The game's numbers behind the formula weights (Gear.WeightsFor):
Gear.HEALTH_PER_STA = 15 -- Forever 1 December 2026 hotfix: 15 health per Stamina above 20 (was 10)
Gear.MANA_PER_INT = 15 -- each point of Intellect past the first 20
-- Intellect per 1% spell crit at level 60; at level L it takes
-- (0.2 + 0.8 (L - 1) / 59) of that (Classic's formula, as the community
-- TrinityCore server for Forever has it). Warriors and Rogues have no mana.
local INT_PER_SPELL_CRIT = { MAGE = 59.5, PRIEST = 59.2, WARLOCK = 60.6, DRUID = 60, SHAMAN = 59.5, PALADIN = 54, HUNTER = 60 }
-- Intellect per 1% spell crit for `class` at `level`; nil for a class
-- without mana.
function Gear.IntPerSpellCrit(class, level)
	local r = INT_PER_SPELL_CRIT[class]
	if not r then return nil end
	level = math.max(1, math.min(60, tonumber(level) or 1))
	return r * (0.2 + 0.8 * (level - 1) / 59)
end

Gear.WEIGHTS = {
	WARRIOR = {
		arms = { str = 1, agi = 0.6, sta = 0.5, spi = 0.1, armor = 0.02, ap = 0.5, crit = 10, hit = 9, dps = 7, rdps = 0.5,
			hp5 = 1, health = 0.05, defense = 0.2, dodge = 3, parry = 3, block = 0.3, blockValue = 0.05 },
		fury = { str = 1, agi = 0.65, sta = 0.5, spi = 0.1, armor = 0.02, ap = 0.5, crit = 11, hit = 11, dps = 6.5, rdps = 0.5,
			hp5 = 1, health = 0.05, defense = 0.2, dodge = 3, parry = 3 },
		protection = { sta = 1, str = 0.6, agi = 0.7, armor = 0.06, defense = 1.2, dodge = 12, parry = 12, block = 8, blockValue = 0.5,
			hit = 6, crit = 4, ap = 0.25, dps = 2.5, rdps = 0.3, hp5 = 1.5, health = 0.1, spi = 0.05 },
	},
	PALADIN = {
		holy = { int = 1, heal = 0.65, sp = 0.15, spHoly = 0.1, mp5 = 2.2, spi = 0.5, sta = 0.45, spellCrit = 7, str = 0.15,
			armor = 0.005, dps = 0.5, health = 0.05, mana = 0.06 },
		protection = { sta = 1, armor = 0.05, defense = 1, dodge = 10, parry = 10, block = 6, blockValue = 0.4, str = 0.5, agi = 0.5,
			int = 0.4, sp = 0.5, spHoly = 0.5, spellHit = 4, hit = 4, mp5 = 1, dps = 2, health = 0.1 },
		retribution = { str = 1, agi = 0.55, sta = 0.5, int = 0.35, spi = 0.15, armor = 0.02, ap = 0.5, crit = 9, hit = 9,
			sp = 0.3, spHoly = 0.3, mp5 = 1, dps = 7, hp5 = 0.5, health = 0.05, mana = 0.02 },
	},
	HUNTER = {
		beastmastery = { agi = 1, rap = 0.45, ap = 0.5, crit = 10, hit = 10, rdps = 6.5, sta = 0.55, int = 0.35, spi = 0.2,
			str = 0.1, armor = 0.02, mp5 = 1.2, dps = 0.5, mana = 0.02, health = 0.05 },
		marksmanship = { agi = 1, rap = 0.45, ap = 0.5, crit = 11, hit = 11, rdps = 7, sta = 0.5, int = 0.4, spi = 0.2,
			str = 0.1, armor = 0.02, mp5 = 1.2, dps = 0.5, mana = 0.02, health = 0.05 },
		survival = { agi = 1.1, rap = 0.45, ap = 0.55, crit = 11, hit = 10, rdps = 6.5, sta = 0.55, int = 0.35, spi = 0.2,
			str = 0.15, armor = 0.02, mp5 = 1, dps = 1, mana = 0.02, health = 0.05 },
	},
	ROGUE = {
		assassination = { agi = 1, str = 0.55, ap = 0.55, crit = 11, hit = 11, dps = 5.5, sta = 0.45, armor = 0.02, dodge = 2,
			rdps = 0.4, hp5 = 0.5, health = 0.05, spi = 0.05 },
		combat = { agi = 1, str = 0.55, ap = 0.55, crit = 10, hit = 12, dps = 6, sta = 0.45, armor = 0.02, dodge = 2,
			rdps = 0.4, hp5 = 0.5, health = 0.05, spi = 0.05 },
		subtlety = { agi = 1, str = 0.5, ap = 0.5, crit = 10, hit = 10, dps = 5.5, sta = 0.5, armor = 0.02, dodge = 2,
			rdps = 0.4, hp5 = 0.5, health = 0.05, spi = 0.05 },
	},
	PRIEST = {
		discipline = { int = 1, spi = 0.8, heal = 0.55, sp = 0.45, mp5 = 2, sta = 0.5, spellCrit = 6, spellHit = 3, rdps = 2.5,
			armor = 0.005, mana = 0.06, health = 0.05 },
		holy = { int = 1, spi = 0.85, heal = 0.7, sp = 0.3, mp5 = 2.2, sta = 0.45, spellCrit = 6, rdps = 2, armor = 0.005,
			mana = 0.06, health = 0.05 },
		shadow = { int = 0.85, spi = 0.9, sta = 0.65, sp = 1, spShadow = 1, spellHit = 9, spellCrit = 3, mp5 = 1.8, rdps = 3,
			heal = 0.05, armor = 0.005, mana = 0.05, health = 0.06 },
	},
	SHAMAN = {
		elemental = { int = 1, sp = 0.9, spNature = 0.9, spFire = 0.3, spFrost = 0.2, spellCrit = 8, spellHit = 8, mp5 = 2,
			spi = 0.35, sta = 0.5, str = 0.2, agi = 0.15, armor = 0.01, dps = 1.5, mana = 0.06, health = 0.05 },
		enhancement = { str = 1, agi = 0.7, ap = 0.5, crit = 9, hit = 9, dps = 7, sta = 0.5, int = 0.35, spi = 0.15, armor = 0.02,
			mp5 = 1, sp = 0.15, spNature = 0.15, block = 0.3, health = 0.05, mana = 0.02 },
		restoration = { int = 1, heal = 0.7, mp5 = 2.4, spi = 0.35, sta = 0.45, spellCrit = 6, sp = 0.1, armor = 0.005, dps = 0.5,
			mana = 0.06, health = 0.05 },
	},
	MAGE = {
		arcane = { int = 1, sp = 1.1, spArcane = 1.1, spFire = 0.4, spFrost = 0.4, spellCrit = 7, spellHit = 9, spi = 0.55,
			sta = 0.55, mp5 = 1.8, rdps = 1.5, armor = 0.005, mana = 0.07, health = 0.05 },
		fire = { int = 0.9, sp = 1.1, spFire = 1.1, spFrost = 0.2, spArcane = 0.2, spellCrit = 9, spellHit = 9, spi = 0.5,
			sta = 0.55, mp5 = 1.6, rdps = 1.5, armor = 0.005, mana = 0.06, health = 0.05 },
		frost = { int = 0.9, sp = 1.1, spFrost = 1.1, spFire = 0.2, spArcane = 0.2, spellCrit = 6, spellHit = 9, spi = 0.6,
			sta = 0.6, mp5 = 1.8, rdps = 1.5, armor = 0.005, mana = 0.06, health = 0.06 },
	},
	WARLOCK = {
		affliction = { sta = 0.8, int = 0.75, spi = 0.6, sp = 1, spShadow = 1, spFire = 0.2, spellHit = 9, spellCrit = 3,
			mp5 = 1, rdps = 2, armor = 0.005, health = 0.08, mana = 0.05 },
		demonology = { sta = 1, int = 0.75, spi = 0.55, sp = 0.85, spShadow = 0.85, spFire = 0.2, spellHit = 8, spellCrit = 3,
			mp5 = 1, rdps = 2, armor = 0.005, health = 0.1, mana = 0.05 },
		destruction = { sta = 0.7, int = 0.85, spi = 0.4, sp = 1, spShadow = 0.8, spFire = 0.6, spellHit = 9, spellCrit = 7,
			mp5 = 1, rdps = 2, armor = 0.005, health = 0.07, mana = 0.05 },
	},
	DRUID = {
		balance = { int = 1, sp = 0.9, spNature = 0.9, spArcane = 0.7, spellCrit = 6, spellHit = 8, spi = 0.5, sta = 0.5, mp5 = 2,
			heal = 0.1, armor = 0.005, mana = 0.06, health = 0.05 },
		feral = { str = 1, agi = 1, ap = 0.5, crit = 9, hit = 9, sta = 0.65, armor = 0.04, defense = 0.4, dodge = 6, int = 0.2,
			spi = 0.15, hp5 = 0.5, health = 0.07 },
		feral_tank = { sta = 1, agi = 0.65, str = 0.45, armor = 0.05, defense = 0.6, dodge = 5, ap = 0.2, crit = 3, hit = 3,
			health = 0.067 },
		restoration = { int = 1, heal = 0.7, spi = 0.65, mp5 = 2.2, sta = 0.45, spellCrit = 4, sp = 0.1, armor = 0.005,
			mana = 0.06, health = 0.05 },
	},
}

-- Armor and weapon proficiencies (Forever trainers; weapon skills a class
-- can train count as usable). Armor subclasses: 1 cloth, 2 leather, 3 mail,
-- 4 plate; `armorAt40` is the heavier type learned at level 40. Relics:
-- 7 libram, 8 idol, 9 totem. Weapon subclasses: 0/1 axe 1H/2H, 2 bow, 3 gun,
-- 4/5 mace 1H/2H, 6 polearm, 7/8 sword 1H/2H, 10 staff, 13 fist, 15 dagger,
-- 16 thrown, 18 crossbow, 19 wand. `dualWield` = the level Dual Wield is
-- trained (Spell 674 known also counts).
local function set(...)
	local t = {}
	for i = 1, select("#", ...) do t[select(i, ...)] = true end
	return t
end

Gear.PROFICIENCY = {
	WARRIOR = { armor = 3, armorAt40 = 4, shield = true, dualWield = 20, weapons = set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18) },
	PALADIN = { armor = 3, armorAt40 = 4, shield = true, relic = 7, weapons = set(0, 1, 4, 5, 6, 7, 8) },
	-- ohne 16, anders als bei Polestar: Jeder Schuss braucht Bogen, Armbrust oder Gewehr
	HUNTER = { armor = 2, armorAt40 = 3, dualWield = 20, weapons = set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18) },
	ROGUE = { armor = 2, dualWield = 10, weapons = set(0, 2, 3, 4, 7, 13, 15, 16, 18) },
	PRIEST = { armor = 1, weapons = set(4, 10, 15, 19) },
	SHAMAN = { armor = 2, armorAt40 = 3, shield = true, relic = 9, weapons = set(0, 1, 4, 5, 10, 13, 15) },
	MAGE = { armor = 1, weapons = set(7, 10, 15, 19) },
	WARLOCK = { armor = 1, weapons = set(7, 10, 15, 19) },
	DRUID = { armor = 2, relic = 8, weapons = set(4, 5, 6, 10, 13, 15) },
}
end

do
-- SpecData.lua (0.4.5.2): PoleSim-Gewichtsbaender
local L_DPS = "PoleSim WoW: Forever dungeon DPS"
local N_DPS = "Simulated for WoW: Forever 5-man dungeons (build 1.60.1.71309, Dec 1-9 2026 hotfixes) with class talents and party buffs."
local L_TANK = "PoleSim WoW: Forever dungeon tanking"
local N_TANK = "Simulated for WoW: Forever 5-man dungeon tanking (build 1.60.1.71309, Dec 1-9 2026 hotfixes) with empirical spell-damage share."
local L_HEAL = "PoleSim WoW: Forever dungeon healing"
local N_HEAL = "Simulated for WoW: Forever 5-man dungeon healing (build 1.60.1.71309, Dec 1-9 2026 hotfixes) with class talents."
local L_QUEST = "PoleSim WoW: Forever leveling"
local N_QUEST = "Simulated for WoW: Forever (build 1.60.1.71309, Dec 1-9 2026 hotfixes) with class talents and telemetry calibration."

-- Default weights: 5-man Dungeon bands (DPS, Tank, Healing).
Gear.WEIGHT_BANDS = {
	DRUID = {
		balance = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.021, sp = 1, spArcane = 0.22, spNature = 0.75, spellCrit = 0.28, spellHit = 0.59, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.037, mana = 0.0015, mp5 = 0.017, sp = 1, spArcane = 0.87, spNature = 0.1, spellCrit = 0.65, spellHit = 0.47, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.1, mana = 0.006, mp5 = 0.076, sp = 1, spArcane = 0.52, spNature = 0.48, spellCrit = 1.5, spellHit = 0.59, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.11, mana = 0.005, mp5 = 0.094, sp = 1, spArcane = 0.75, spNature = 0.24, spellCrit = 2.5, spellHit = 1.6, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.12, mana = 0.005, mp5 = 0.088, sp = 1, spArcane = 0.64, spNature = 0.37, spellCrit = 3, spellHit = 2, spi = 0.028, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.12, mana = 0.005, mp5 = 0.085, sp = 1, spArcane = 0.77, spNature = 0.25, spellCrit = 4.6, spellHit = 3.7, spi = 0.027, sta = 0.2 } },
		},
		feral = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.15, ap = 0.5, crit = 1.8, dps = 7.1, health = 0.0133, hit = 1.8, sta = 0.2, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.71, ap = 0.5, crit = 3, dps = 5.8, health = 0.0133, hit = 2.1, sta = 0.2, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.85, ap = 0.5, crit = 5, dps = 5, health = 0.0133, hit = 4.2, sta = 0.2, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.5, crit = 7.6, dps = 4.5, health = 0.0133, hit = 3.8, int = 0.037, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.97, ap = 0.45, crit = 8.9, dps = 4, health = 0.0133, hit = 4.1, int = 0.14, mp5 = 0.16, spi = 0.043, sta = 0.2, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.95, ap = 0.46, crit = 10, dps = 4, health = 0.0133, hit = 2, int = 0.086, mp5 = 0.041, sta = 0.2, str = 1 } },
		},
		feral_tank = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.12, ap = 0.14, armor = 0.047, crit = 0.51, defense = 0.06, dodge = 0.52, dps = 2, health = 0.0667, hit = 0.51, sta = 1, str = 0.28 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.17, ap = 0.15, armor = 0.053, crit = 0.98, defense = 0.11, dodge = 0.95, dps = 1.8, health = 0.0667, hit = 1.1, sta = 1, str = 0.3 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.25, ap = 0.16, armor = 0.06, crit = 1.8, defense = 0.16, dodge = 1.3, dps = 2, health = 0.0667, hit = 1.3, sta = 1, str = 0.31 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.29, ap = 0.14, armor = 0.084, crit = 2.4, defense = 0.23, dodge = 1.9, dps = 1.7, health = 0.0667, hit = 2.1, sta = 1, str = 0.28 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.34, ap = 0.15, armor = 0.089, crit = 3.2, defense = 0.28, dodge = 2.1, dps = 2, health = 0.0667, hit = 2.3, sta = 1, str = 0.31 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.4, ap = 0.17, armor = 0.093, crit = 4.4, defense = 0.32, dodge = 2.8, dps = 2.3, health = 0.0667, hit = 1.5, sta = 1, str = 0.34 } },
		},
		restoration = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.1, spi = 0.28, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.1, mana = 0.13, mp5 = 2, spellCrit = 2.1, spi = 0.58, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.3, mana = 0.14, mp5 = 2.2, spellCrit = 3.2, spi = 0.85, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.3, mana = 0.083, mp5 = 1.2, spellCrit = 3.1, spi = 1.6, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.094, mp5 = 1.4, spellCrit = 3, spi = 1.8, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.098, mp5 = 1.5, spellCrit = 3.1, spi = 1.9, sta = 0.25 } },
		},
	},
	HUNTER = {
		beastmastery = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 2, health = 0.0133, hit = 2, rap = 0.42, rdps = 3.7, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 3.3, dps = 0.15, health = 0.0133, hit = 3.3, rap = 0.42, rdps = 4, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 4.5, dps = 0.31, health = 0.0133, hit = 4.8, rap = 0.42, rdps = 3.9, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 7.7, dps = 0.33, health = 0.0133, hit = 7.8, int = 0.052, mana = 0.007, mp5 = 0.061, rap = 0.39, rdps = 3, spi = 0.021, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 10, dps = 0.3, health = 0.0133, hit = 11, int = 0.42, mana = 0.0035, mp5 = 0.045, rap = 0.38, rdps = 3.2, spi = 0.015, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_beastmastery_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 13, dps = 0.25, health = 0.0133, hit = 13, int = 0.63, mana = 0.033, mp5 = 0.48, rap = 0.38, rdps = 3, spi = 0.16, sta = 0.2 } },
		},
		marksmanship = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 2, health = 0.0133, hit = 1.9, int = 0.073, rap = 0.41, rdps = 3.4, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 3.3, health = 0.0133, hit = 3.4, int = 0.41, rap = 0.41, rdps = 4, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 5.2, health = 0.0133, hit = 5.1, int = 0.55, mana = 0.014, mp5 = 0.22, rap = 0.41, rdps = 3.8, spi = 0.07, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 8.3, health = 0.0133, hit = 8.6, int = 0.41, mana = 0.001, rap = 0.39, rdps = 3.2, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 10, dps = 0.12, health = 0.0133, hit = 9.1, int = 0.54, rap = 0.39, rdps = 3.4, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_marksmanship_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 12, dps = 0.23, health = 0.0133, hit = 12, int = 0.64, mana = 0.044, mp5 = 0.19, rap = 0.39, rdps = 3.2, spi = 0.036, sta = 0.2 } },
		},
		survival = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 2.1, health = 0.0133, hit = 2, rap = 0.42, rdps = 3.3, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 3.4, health = 0.0133, hit = 2.1, rap = 0.42, rdps = 4, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 4.5, health = 0.0133, hit = 3, rap = 0.42, rdps = 3.9, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 5.7, health = 0.0133, hit = 4, int = 0.002, rap = 0.35, rdps = 2.9, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 7.6, dps = 0.15, health = 0.0133, hit = 4, int = 0.28, mana = 0.014, mp5 = 0.18, rap = 0.35, rdps = 3, spi = 0.011, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_survival_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, crit = 9.2, dps = 0.31, health = 0.0133, hit = 6, int = 0.61, mana = 0.067, mp5 = 0.81, rap = 0.35, rdps = 3, spi = 0.024, sta = 0.2 } },
		},
	},
	MAGE = {
		arcane = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.15, rdps = 0.83, sp = 1.1, spArcane = 1, spellCrit = 0.78, spellHit = 1.3, spi = 0.003, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.89, mana = 0.037, mp5 = 0.36, rdps = 0.93, sp = 1.2, spArcane = 1, spellCrit = 1.3, spellHit = 3, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.67, mana = 0.014, mp5 = 0.048, rdps = 0.013, sp = 1.3, spArcane = 1, spellCrit = 2.8, spellHit = 2.3, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.7, mana = 0.019, mp5 = 0.035, rdps = 0.017, sp = 1, spArcane = 1, spellCrit = 3.7, spellHit = 2.9, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 1.5, mana = 0.034, mp5 = 0.14, rdps = 0.083, sp = 1.1, spArcane = 1, spellCrit = 6.3, spellHit = 1.6, spi = 0.057, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_arcane_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 1.9, mp5 = 0.068, rdps = 0.035, sp = 1, spArcane = 1, spellCrit = 7.3, spi = 0.04, sta = 0.2 } },
		},
		fire = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.33, mana = 0.013, mp5 = 0.048, rdps = 0.64, sp = 1, spFire = 1, spellCrit = 0.48, spellHit = 0.79, spi = 0.003, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.64, mana = 0.033, mp5 = 0.22, rdps = 1.5, sp = 1, spFire = 1, spellCrit = 1.3, spellHit = 2.1, spi = 0.034, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.48, mana = 0.032, mp5 = 0.28, rdps = 0.29, sp = 1, spFire = 1, spellCrit = 2.3, spellHit = 3.2, spi = 0.12, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.82, mana = 0.064, mp5 = 0.32, rdps = 0.37, sp = 1.1, spFire = 1, spellCrit = 3.8, spellHit = 5.6, spi = 0.16, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.72, mana = 0.018, mp5 = 0.31, rdps = 0.22, sp = 1.1, spFire = 1, spellCrit = 4.3, spellHit = 4.8, spi = 0.13, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_fire_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.4, mp5 = 0.11, rdps = 0.068, sp = 1.1, spFire = 1, spellCrit = 5.9, spellHit = 4, spi = 0.034, sta = 0.2 } },
		},
		frost = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.3, mana = 0.018, mp5 = 0.13, rdps = 0.4, sp = 1.1, spFrost = 1, spellCrit = 0.41, spellHit = 1.2, spi = 0.001, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.41, mana = 0.017, mp5 = 0.12, rdps = 0.19, sp = 1, spFrost = 1, spellCrit = 1, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.25, mana = 0.015, mp5 = 0.15, rdps = 0.067, sp = 1.1, spFrost = 1, spellCrit = 1.8, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 1.1, mana = 0.27, mp5 = 0.12, rdps = 0.05, sp = 1.2, spFrost = 1, spellCrit = 3.7, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.97, mp5 = 0.59, rdps = 0.035, sp = 1.4, spFrost = 1, spellCrit = 6.9, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_frost_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.72, sp = 1.5, spFrost = 1, spellCrit = 8.5, sta = 0.2 } },
		},
	},
	PALADIN = {
		holy = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.11, mp5 = 1.6, spellCrit = 1.2, spi = 0.29, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.3, mana = 0.083, mp5 = 1.2, spellCrit = 1.7, spi = 0.22, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.1, mana = 0.067, mp5 = 1, spellCrit = 2.8, spi = 0.21, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.2, mana = 0.071, mp5 = 1.1, spellCrit = 5.9, spi = 0.22, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.093, mp5 = 1.4, spellCrit = 11, spi = 0.29, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.9, mana = 0.11, mp5 = 1.8, spellCrit = 15, spi = 0.38, sta = 0.25 } },
		},
		protection = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.2, ap = 0.12, armor = 0.018, block = 0.19, blockValue = 0.096, crit = 0.5, defense = 0.1, dodge = 0.62, dps = 1.7, health = 0.0667, hit = 0.51, parry = 0.82, sp = 0.23, spHoly = 0.23, sta = 1, str = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.24, ap = 0.12, armor = 0.022, block = 0.29, blockValue = 0.36, crit = 0.87, defense = 0.18, dodge = 1, dps = 1.8, health = 0.0667, hit = 0.75, parry = 1.4, sp = 0.24, spHoly = 0.24, sta = 1, str = 0.26 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.31, ap = 0.13, armor = 0.026, block = 0.44, blockValue = 0.54, crit = 1.2, defense = 0.29, dodge = 1.6, dps = 1.8, health = 0.0667, hit = 0.99, parry = 1.9, sp = 0.28, spHoly = 0.28, sta = 1, str = 0.28 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.31, ap = 0.12, armor = 0.023, block = 1.2, blockValue = 0.73, crit = 1.8, defense = 0.33, dodge = 2.1, dps = 1.8, health = 0.0667, hit = 1.5, parry = 2.7, sp = 0.31, spHoly = 0.31, sta = 1, str = 0.28 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.34, ap = 0.13, armor = 0.025, block = 2, blockValue = 0.81, crit = 2.1, defense = 0.42, dodge = 2.8, dps = 1.8, health = 0.0667, hit = 2, int = 0.0015, parry = 3.4, sp = 0.31, spHoly = 0.31, spellCrit = 0.057, sta = 1, str = 0.29 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.38, ap = 0.15, armor = 0.027, block = 2.4, blockValue = 1, crit = 2.8, defense = 0.62, dodge = 3.3, dps = 2, health = 0.0667, hit = 2, parry = 3.9, sp = 0.36, spHoly = 0.36, sta = 1, str = 0.33 } },
		},
		retribution = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.31, ap = 0.5, crit = 2, dps = 5.3, health = 0.0133, hit = 2, sp = 0.94, spHoly = 0.94, sta = 0.2, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.31, ap = 0.5, crit = 3.5, dps = 7, health = 0.0133, hit = 4.8, sp = 1.2, spHoly = 1.2, spellCrit = 0.22, sta = 0.2, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.6, ap = 0.5, crit = 7.4, dps = 7.2, health = 0.0133, hit = 7.1, int = 0.062, mp5 = 0.39, sp = 1.2, spHoly = 1.2, spellCrit = 0.39, sta = 0.2, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.75, ap = 0.47, crit = 12, dps = 6.4, health = 0.0133, hit = 12, int = 0.83, sp = 1.4, spHoly = 1.4, spellCrit = 0.36, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.84, ap = 0.45, crit = 16, dps = 6.3, health = 0.0133, hit = 15, int = 0.98, sp = 1.4, spHoly = 1.4, spellCrit = 0.53, sta = 0.2, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.91, ap = 0.46, crit = 20, dps = 6.1, health = 0.0133, hit = 15, int = 1.2, mp5 = 0.093, sp = 1.6, spHoly = 1.6, spellCrit = 1.9, sta = 0.2, str = 1 } },
		},
	},
	PRIEST = {
		discipline = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.2, spi = 0.2, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.13, mp5 = 2, spellCrit = 2.6, spi = 0.52, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.14, mp5 = 2.1, spellCrit = 4.2, spi = 0.81, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.15, mp5 = 2.2, spellCrit = 4.6, spi = 0.84, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.7, mana = 0.16, mp5 = 2.4, spellCrit = 2.3, spi = 0.93, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_discipline_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.4, mana = 0.2, mp5 = 3, spellCrit = 5.9, spi = 1.2, sta = 0.25 } },
		},
		holy = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.2, spi = 0.2, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.3, mana = 0.14, mp5 = 2.2, spellCrit = 2.3, spi = 0.41, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.8, mana = 0.18, mp5 = 2.7, spellCrit = 4.4, spi = 0.52, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2, mana = 0.13, mp5 = 1.9, spellCrit = 3.9, spi = 0.56, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.3, mana = 0.15, mp5 = 2.2, spellCrit = 5.9, spi = 0.87, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_holy_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.9, mana = 0.12, mp5 = 1.8, spellCrit = 4.1, spi = 0.95, sta = 0.25 } },
		},
		shadow = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.17, mana = 0.025, mp5 = 0.37, rdps = 2.2, sp = 2.1, spShadow = 1, spellCrit = 0.87, spellHit = 1.9, spi = 0.005, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.07, rdps = 5, sp = 1.2, spShadow = 1, spellCrit = 1.4, spellHit = 1.8, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.074, rdps = 5.1, sp = 1, spShadow = 1, spellCrit = 2.2, spellHit = 2.6, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.099, sp = 1, spShadow = 1, spellCrit = 4.4, spellHit = 0.64, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.1, sp = 1, spShadow = 1, spellCrit = 5.4, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.13, sp = 1, spShadow = 1, spellCrit = 7.3, sta = 0.2 } },
		},
	},
	ROGUE = {
		assassination = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.64, crit = 2, dps = 6.4, health = 0.0133, hit = 1.5, sta = 0.2, str = 0.65 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.69, crit = 3.3, dps = 6.4, health = 0.0133, hit = 3.6, sta = 0.2, str = 0.7 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.77, crit = 4.4, dps = 6.4, health = 0.0133, hit = 5, sta = 0.2, str = 0.74 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.68, crit = 7.3, dps = 4.7, health = 0.0133, hit = 6.4, sta = 0.2, str = 0.72 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.67, crit = 8.9, dps = 4.9, health = 0.0133, hit = 8.1, sta = 0.2, str = 0.7 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_assassination_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.64, crit = 10, dps = 4.5, health = 0.0133, hit = 9.4, sta = 0.2, str = 0.62 } },
		},
		combat = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.68, crit = 2, dps = 7.1, health = 0.0133, hit = 1.8, sta = 0.2, str = 0.67 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.69, crit = 3.3, dps = 7.9, health = 0.0133, hit = 2.8, sta = 0.2, str = 0.7 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.71, crit = 4.7, dps = 7.3, health = 0.0133, hit = 4, sta = 0.2, str = 0.72 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.69, crit = 6.4, dps = 6.2, health = 0.0133, hit = 6.2, sta = 0.2, str = 0.69 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.65, crit = 8.2, dps = 6.1, health = 0.0133, hit = 6.4, sta = 0.2, str = 0.63 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_combat_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.68, crit = 10, dps = 5.9, health = 0.0133, hit = 7.9, sta = 0.2, str = 0.68 } },
		},
		subtlety = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.67, crit = 2.1, dps = 6.6, health = 0.0133, hit = 1.9, sta = 0.2, str = 0.66 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.71, crit = 3.4, dps = 6.8, health = 0.0133, hit = 3.3, sta = 0.2, str = 0.72 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.74, crit = 4.2, dps = 7, health = 0.0133, hit = 3.6, sta = 0.2, str = 0.74 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.75, crit = 5.8, dps = 7.6, health = 0.0133, hit = 5.5, sta = 0.2, str = 0.76 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.74, crit = 7.2, dps = 7.8, health = 0.0133, hit = 6.1, sta = 0.2, str = 0.73 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_subtlety_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 1, ap = 0.74, crit = 9.3, dps = 7.8, health = 0.0133, hit = 7.7, sta = 0.2, str = 0.74 } },
		},
	},
	SHAMAN = {
		elemental = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.069, ap = 0.13, crit = 0.5, dps = 1.6, health = 0.0133, hit = 0.4, int = 0.15, mana = 0.014, mp5 = 0.2, sp = 1, spNature = 0.77, spellCrit = 0.72, spellHit = 1.8, sta = 0.2, str = 0.26 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.057, ap = 0.094, crit = 0.55, dps = 1.3, health = 0.0133, hit = 0.6, int = 0.5, mana = 0.035, mp5 = 0.36, sp = 1, spNature = 0.7, spellCrit = 1.1, spellHit = 2.3, spi = 0.035, sta = 0.2, str = 0.19 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.011, ap = 0.018, crit = 0.11, dps = 0.22, health = 0.0133, hit = 0.18, int = 0.21, mana = 0.014, mp5 = 0.12, sp = 1, spNature = 0.82, spellCrit = 1.5, spellHit = 3.8, sta = 0.2, str = 0.036 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.005, ap = 0.016, crit = 0.058, dps = 0.21, health = 0.0133, hit = 0.11, int = 0.25, mana = 0.021, mp5 = 0.25, sp = 1, spNature = 0.87, spellCrit = 4, spellHit = 2.8, sta = 0.2, str = 0.032 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.007, ap = 0.01, crit = 0.14, dps = 0.14, health = 0.0133, int = 0.21, mana = 0.0095, mp5 = 0.12, sp = 1, spNature = 0.88, spellCrit = 5.5, spi = 0.04, sta = 0.2, str = 0.019 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { ap = 0.008, crit = 0.04, dps = 0.084, health = 0.0133, int = 0.15, sp = 1, spNature = 0.87, spellCrit = 7, sta = 0.2, str = 0.015 } },
		},
		enhancement = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.21, ap = 0.5, crit = 2.1, dps = 7, health = 0.0133, hit = 3, int = 0.2, sp = 0.9, spNature = 0.58, spellCrit = 0.85, spellHit = 2.7, sta = 0.2, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.31, ap = 0.5, crit = 3.3, dps = 7, health = 0.0133, hit = 3.7, int = 0.64, sp = 0.85, spNature = 0.38, spellCrit = 1.4, spellHit = 2.7, sta = 0.2, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.62, ap = 0.5, crit = 5.1, dps = 6.6, health = 0.0133, hit = 6.6, int = 0.76, sp = 0.49, spNature = 0.19, spellCrit = 1.4, spellHit = 3.4, sta = 0.2, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.81, ap = 0.5, crit = 9.4, dps = 6.7, health = 0.0133, hit = 9.5, int = 0.91, sp = 1, spNature = 0.68, spellCrit = 3, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.73, ap = 0.5, crit = 10, dps = 6.6, health = 0.0133, hit = 13, int = 1, sp = 1, spNature = 0.77, spellCrit = 5.6, sta = 0.2, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.98, ap = 0.5, crit = 10, dps = 7, health = 0.0133, hit = 14, int = 0.95, sp = 1.1, spNature = 0.73, spellCrit = 7.6, sta = 0.2, str = 1 } },
		},
		restoration = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.1, mp5 = 1.5, spellCrit = 1.1, spi = 0.21, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 2.4, spi = 0.55, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2, mana = 0.12, mp5 = 1.8, spellCrit = 4.1, spi = 0.65, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.1, mana = 0.13, mp5 = 2, spellCrit = 5.1, spi = 0.7, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.6, mana = 0.17, mp5 = 2.4, spellCrit = 7.9, spi = 0.9, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_restoration_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.1, mana = 0.2, mp5 = 2.9, spellCrit = 11, spi = 1.1, sta = 0.25 } },
		},
	},
	WARLOCK = {
		affliction = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.078, rdps = 3.2, sp = 1.2, spShadow = 1, spellCrit = 0.93, spellHit = 0.4, spi = 0.02, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.16, mana = 0.001, mp5 = 0.036, rdps = 3.4, sp = 1.2, spShadow = 1, spellCrit = 2.1, spellHit = 0.58, spi = 0.15, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.18, mana = 0.01, mp5 = 0.13, rdps = 2.3, sp = 1.2, spShadow = 1, spellCrit = 2.6, spellHit = 1, spi = 0.15, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.12, mana = 0.007, mp5 = 0.11, sp = 1.1, spShadow = 1, spellCrit = 2.3, spellHit = 1.4, spi = 0.15, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.055, mp5 = 0.14, sp = 1, spShadow = 1, spellCrit = 3.9, spellHit = 1.4, spi = 0.064, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_affliction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.11, mp5 = 0.05, rdps = 0.1, sp = 1, spShadow = 1, spellCrit = 3.7, spellHit = 0.87, spi = 0.076, sta = 0.2 } },
		},
		demonology = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.086, mp5 = 0.17, rdps = 0.58, sp = 1, spFire = 0.32, spShadow = 0.71, spellCrit = 0.57, spellHit = 0.37, spi = 0.14, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.024, rdps = 0.19, sp = 1, spFire = 0.44, spShadow = 0.54, spellCrit = 0.93, spellHit = 0.75, spi = 0.028, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.067, mp5 = 0.04, rdps = 0.059, sp = 1, spFire = 0.63, spShadow = 0.39, spellCrit = 1.4, spellHit = 2.2, spi = 0.064, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.049, rdps = 0.099, sp = 1, spFire = 0.56, spShadow = 0.44, spellCrit = 1.8, spellHit = 2.8, spi = 0.13, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.067, rdps = 0.026, sp = 1, spFire = 0.41, spShadow = 0.59, spellCrit = 2.6, spellHit = 1.2, spi = 0.096, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_demonology_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.17, sp = 1, spFire = 0.41, spShadow = 0.61, spellCrit = 3.7, spellHit = 1.1, spi = 0.11, sta = 0.2 } },
		},
		destruction = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.041, rdps = 0.11, sp = 1, spFire = 0.28, spShadow = 0.73, spellCrit = 0.53, spellHit = 0.36, sta = 0.2 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.14, mana = 0.0065, mp5 = 0.071, rdps = 0.21, sp = 1, spFire = 0.36, spShadow = 0.64, spellCrit = 1.1, spellHit = 0.6, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.23, mana = 0.008, mp5 = 0.028, rdps = 0.54, sp = 1, spFire = 0.29, spShadow = 0.72, spellCrit = 2.4, spellHit = 1.3, spi = 0.051, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.28, mana = 0.014, mp5 = 0.14, rdps = 0.14, sp = 1, spFire = 0.79, spShadow = 0.22, spellCrit = 2.6, spellHit = 1.7, spi = 0.34, sta = 0.2 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.42, mana = 0.028, mp5 = 0.4, rdps = 0.15, sp = 1, spFire = 0.66, spShadow = 0.42, spellCrit = 4, spellHit = 2.1, spi = 0.19, sta = 0.2 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_destruction_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { health = 0.0133, int = 0.048, sp = 1, spFire = 0.64, spShadow = 0.36, spellCrit = 7.4, spellHit = 2.1, sta = 0.2 } },
		},
	},
	WARRIOR = {
		arms = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.29, ap = 0.5, crit = 1.8, dps = 5.2, health = 0.0133, hit = 1.9, sta = 0.2, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.44, ap = 0.5, crit = 4, dps = 6.4, health = 0.0133, hit = 4.1, sta = 0.2, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.53, ap = 0.5, crit = 5.7, dps = 6.4, health = 0.0133, hit = 5.6, sta = 0.2, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.6, ap = 0.5, crit = 8.8, dps = 6.9, health = 0.0133, hit = 7.1, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.62, ap = 0.5, crit = 11, dps = 7, health = 0.0133, hit = 9.9, sta = 0.2, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_arms_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.65, ap = 0.5, crit = 13, dps = 6.6, health = 0.0133, hit = 12, sta = 0.2, str = 1 } },
		},
		fury = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.26, ap = 0.5, crit = 1.7, dps = 5.3, health = 0.0133, hit = 1.9, sta = 0.2, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.4, ap = 0.5, crit = 3.4, dps = 4.5, health = 0.0133, hit = 3.7, sta = 0.2, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.39, ap = 0.5, crit = 4.6, dps = 4.4, health = 0.0133, hit = 5.6, sta = 0.2, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.54, ap = 0.5, crit = 7.9, dps = 3.5, health = 0.0133, hit = 6.1, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.57, ap = 0.5, crit = 9.8, dps = 3.4, health = 0.0133, hit = 8.4, sta = 0.2, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_fury_dungeon_dps", label = L_DPS, note = N_DPS,
				weights = { agi = 0.6, ap = 0.5, crit = 11, dps = 3.3, health = 0.0133, hit = 9, sta = 0.2, str = 1 } },
		},
		protection = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.26, ap = 0.18, armor = 0.019, block = 0.68, blockValue = 0.23, crit = 0.63, defense = 0.11, dodge = 0.95, dps = 1.6, health = 0.0667, hit = 0.69, parry = 1.2, sta = 1, str = 0.38 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.33, ap = 0.21, armor = 0.025, block = 0.61, blockValue = 1.2, crit = 1, defense = 0.21, dodge = 1.6, dps = 1.4, health = 0.0667, hit = 1.2, parry = 1.9, sta = 1, str = 0.52 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.35, ap = 0.21, armor = 0.028, block = 0.66, blockValue = 1.3, crit = 1.5, defense = 0.32, dodge = 2.1, dps = 1.4, health = 0.0667, hit = 1.7, parry = 2.5, sta = 1, str = 0.5 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.39, ap = 0.15, armor = 0.024, block = 0.99, blockValue = 1.6, crit = 2.1, defense = 0.4, dodge = 2.7, dps = 0.97, health = 0.0667, hit = 2.3, parry = 3.3, sta = 1, str = 0.37 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.39, ap = 0.15, armor = 0.026, block = 1.2, blockValue = 1.7, crit = 2.8, defense = 0.47, dodge = 3.3, dps = 1, health = 0.0667, hit = 2.8, parry = 3.8, sta = 1, str = 0.39 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_protection_dungeon_tank", label = L_TANK, note = N_TANK,
				weights = { agi = 0.45, ap = 0.16, armor = 0.028, block = 1.4, blockValue = 2, crit = 3.5, defense = 0.64, dodge = 4.3, dps = 1.1, health = 0.0667, hit = 4, parry = 5, sta = 1, str = 0.43 } },
		},
	},
}

-- Questing weights: solo leveling bands.
Gear.QUESTING_BANDS = {
	DRUID = {
		balance = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.025, health = 0.0267, int = 0.15, mana = 0.024, mp5 = 0.5, sp = 1, spArcane = 0.2, spNature = 0.8, spellCrit = 0.34, spellHit = 0.71, spi = 0.054, sta = 0.4 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.011, health = 0.0133, int = 0.036, mp5 = 0.23, sp = 1, spArcane = 0.9, spNature = 0.085, spellCrit = 0.79, spi = 0.15, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.004, health = 0.0057, int = 0.16, mana = 0.011, mp5 = 0.38, sp = 1, spArcane = 0.63, spNature = 0.29, spellCrit = 1.3, spi = 0.13, sta = 0.086 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.011, health = 0.0073, int = 0.15, mana = 0.006, mp5 = 0.58, sp = 1, spArcane = 0.66, spNature = 0.36, spellCrit = 2.3, spi = 0.17, sta = 0.11 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.01, health = 0.0087, int = 0.1, mana = 0.0035, mp5 = 0.56, sp = 1, spArcane = 0.58, spNature = 0.42, spellCrit = 2.8, spi = 0.24, sta = 0.13 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_balance", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.014, health = 0.01, int = 0.15, mana = 0.007, mp5 = 0.76, sp = 1, spArcane = 0.64, spNature = 0.37, spellCrit = 3.9, spi = 0.33, sta = 0.15 } },
		},
		feral = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.24, ap = 0.5, armor = 0.05, crit = 1.6, dodge = 0.57, dps = 7.1, health = 0.026, hit = 2.1, int = 0.28, mp5 = 0.56, spi = 0.64, sta = 0.39, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.78, ap = 0.5, armor = 0.019, crit = 2.9, dodge = 0.73, dps = 5.9, hit = 2.2, int = 0.036, mp5 = 0.12, spi = 0.43, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.94, ap = 0.5, armor = 0.017, crit = 5, dodge = 0.8, dps = 5.3, hit = 3.2, int = 0.017, mp5 = 0.15, spi = 0.4, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1.2, ap = 0.5, armor = 0.027, crit = 7.2, dodge = 1.7, dps = 4.9, health = 0.0407, hit = 4.4, mp5 = 0.86, spi = 0.52, sta = 0.61, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1.2, ap = 0.45, armor = 0.034, crit = 9.5, dodge = 2.3, dps = 4.3, health = 0.0633, hit = 4.9, mp5 = 0.79, spi = 0.47, sta = 0.95, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_feral", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1.3, ap = 0.46, armor = 0.053, crit = 12, dodge = 4.4, dps = 4, health = 0.1, hit = 0.88, mp5 = 1.2, spi = 0.77, sta = 1.5, str = 1 } },
		},
		feral_tank = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.24, ap = 0.5, armor = 0.053, crit = 1.7, defense = 0.072, dodge = 0.57, dps = 6.8, health = 0.0313, hit = 2.2, int = 0.11, mp5 = 0.37, spi = 0.42, sta = 0.47, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.27, ap = 0.5, armor = 0.033, crit = 3, defense = 0.065, dodge = 0.5, dps = 6.1, hit = 3.4, int = 0.057, mp5 = 0.098, spi = 0.29, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.47, ap = 0.5, armor = 0.031, crit = 5.4, defense = 0.078, dodge = 0.6, dps = 6.2, hit = 5, int = 0.003, mp5 = 0.13, spi = 0.25, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.64, ap = 0.5, armor = 0.03, crit = 8.6, defense = 0.074, dodge = 0.43, dps = 6.2, health = 0.0025, hit = 7.8, int = 0.018, mp5 = 0.13, spi = 0.23, sta = 0.037, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.66, ap = 0.5, armor = 0.028, crit = 11, defense = 0.064, dodge = 0.49, dps = 6.2, health = 0.006, hit = 9.7, int = 0.043, mp5 = 0.15, spi = 0.16, sta = 0.09, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_bear", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.68, ap = 0.5, armor = 0.024, crit = 13, dodge = 0.32, dps = 6.2, health = 0.0025, hit = 1.8, int = 0.028, mp5 = 0.16, spi = 0.16, sta = 0.037, str = 1 } },
		},
		restoration = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.013, health = 0.0173, int = 0.071, mana = 0.008, mp5 = 0.073, sp = 1, spArcane = 0.17, spNature = 0.84, spellCrit = 0.33, spellHit = 0.72, spi = 0.074, sta = 0.26 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.01, health = 0.0147, int = 0.12, mana = 0.0095, mp5 = 0.44, sp = 1, spArcane = 0.98, spNature = 0.017, spellCrit = 0.64, spellHit = 1.7, spi = 0.18, sta = 0.22 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.009, health = 0.014, int = 0.28, mana = 0.017, mp5 = 0.54, sp = 1, spArcane = 0.98, spNature = 0.019, spellCrit = 1.2, spellHit = 2.6, spi = 0.27, sta = 0.21 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.01, health = 0.012, int = 0.26, mana = 0.018, mp5 = 0.62, sp = 1, spArcane = 0.98, spNature = 0.018, spellCrit = 1.5, spellHit = 3.4, spi = 0.32, sta = 0.18 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.013, health = 0.0113, int = 0.18, mana = 0.011, mp5 = 0.58, sp = 1, spArcane = 0.98, spNature = 0.018, spellCrit = 2.1, spellHit = 4.4, spi = 0.31, sta = 0.17 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_restoration", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.012, health = 0.0087, int = 0.25, mana = 0.016, mp5 = 0.88, sp = 1, spArcane = 0.81, spNature = 0.18, spellCrit = 2.4, spellHit = 5.8, spi = 0.45, sta = 0.13 } },
		},
	},
	HUNTER = {
		beastmastery = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.004, armor = 0.001, crit = 2, dps = 0.059, health = 0.0001, hit = 2.4, int = 0.41, mana = 0.027, mp5 = 1.5, rap = 0.41, rdps = 3.6, spi = 0.58, sta = 0.001 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.004, armor = 0.0015, crit = 3.5, dps = 0.24, health = 0.0002, hit = 4.3, int = 0.24, mana = 0.019, mp5 = 2.3, rap = 0.41, rdps = 4, spi = 0.65, sta = 0.0025 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.002, armor = 0.001, crit = 4.8, dps = 0.23, hit = 5.5, int = 0.17, mana = 0.011, mp5 = 2.6, rap = 0.41, rdps = 4.1, spi = 1.1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.002, armor = 0.001, crit = 7.5, dps = 0.2, hit = 7.6, int = 0.11, mana = 0.009, mp5 = 3, rap = 0.4, rdps = 3.8, spi = 1.3 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.002, armor = 0.001, crit = 9.8, dps = 0.26, hit = 9.6, int = 0.55, mana = 0.011, mp5 = 2.6, rap = 0.39, rdps = 3.7, spi = 1.1, sta = 0.0005 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_beastmastery", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.002, armor = 0.001, crit = 12, dps = 0.22, health = 0.0001, hit = 11, int = 0.51, mana = 0.01, mp5 = 2.6, rap = 0.38, rdps = 3.6, spi = 1.1, sta = 0.001 } },
		},
		marksmanship = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.005, armor = 0.001, crit = 2, dps = 0.066, hit = 2.3, int = 0.58, mana = 0.03, mp5 = 1.6, rap = 0.41, rdps = 3.5, spi = 0.63 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.0085, armor = 0.001, crit = 3.9, dps = 0.12, hit = 5, int = 0.61, mana = 0.018, mp5 = 2.5, rap = 0.39, rdps = 3.6, spi = 0.69 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.013, armor = 0.001, crit = 5.8, dps = 0.18, hit = 6.6, int = 0.57, mana = 0.012, mp5 = 2.8, rap = 0.39, rdps = 3.6, spi = 1.1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.019, armor = 0.001, crit = 8.1, dps = 0.28, hit = 8.5, int = 0.54, mana = 0.005, mp5 = 2.9, rap = 0.38, rdps = 3.4, spi = 1.3 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.019, armor = 0.001, crit = 10, dps = 0.5, hit = 11, int = 0.57, mana = 0.017, mp5 = 3.1, rap = 0.38, rdps = 3.1, spi = 1.4 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_marksmanship", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.009, armor = 0.001, crit = 12, dps = 0.61, health = 0.0002, hit = 13, int = 0.52, mana = 0.009, mp5 = 3.3, rap = 0.38, rdps = 3, spi = 1.5, sta = 0.003 } },
		},
		survival = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.0055, armor = 0.001, crit = 2, dps = 0.075, hit = 2.4, int = 0.45, mana = 0.034, mp5 = 1.7, rap = 0.41, rdps = 3.5, spi = 0.66, sta = 0.0005 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.0055, armor = 0.001, crit = 3.4, dps = 0.071, hit = 1.1, int = 0.16, mana = 0.017, mp5 = 2.3, rap = 0.41, rdps = 4, spi = 0.65 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.008, armor = 0.001, crit = 5.1, dps = 0.11, hit = 1, int = 0.094, mana = 0.007, mp5 = 2.3, rap = 0.4, rdps = 3.9, spi = 0.69 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.012, armor = 0.001, crit = 6.4, dps = 0.17, hit = 1, int = 0.11, mana = 0.004, mp5 = 2, rap = 0.34, rdps = 3.2, spi = 0.61 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.0075, armor = 0.001, crit = 7.4, dps = 0.23, health = 0.0001, hit = 1.2, int = 0.047, mana = 0.004, mp5 = 1.6, rap = 0.35, rdps = 3.4, spi = 0.48, sta = 0.002 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/hunter_survival", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.002, armor = 0.001, crit = 8.5, dps = 0.27, health = 0.0005, hit = 1.4, int = 0.075, mana = 0.01, mp5 = 1.9, rap = 0.35, rdps = 3.3, spi = 0.56, sta = 0.007 } },
		},
	},
	MAGE = {
		arcane = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.0005, health = 0.0013, int = 0.13, mana = 0.004, mp5 = 1.1, rdps = 0.7, sp = 1.4, spArcane = 1, spellCrit = 0.71, spellHit = 0.6, spi = 0.42, sta = 0.019 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0133, int = 0.32, mp5 = 0.88, rdps = 0.32, sp = 1.1, spArcane = 1, spellCrit = 0.93, spellHit = 0.74, spi = 0.36, sta = 0.2 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.009, health = 0.0287, int = 0.52, mana = 0.015, mp5 = 1.3, rdps = 0.077, sp = 1, spArcane = 1, spellCrit = 2.1, spi = 0.67, sta = 0.43 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.008, health = 0.0273, int = 0.59, mana = 0.023, mp5 = 1.5, rdps = 0.083, sp = 1, spArcane = 1, spellCrit = 3.4, spi = 0.74, sta = 0.41 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.015, health = 0.0273, int = 0.71, mana = 0.026, mp5 = 1.6, rdps = 0.23, sp = 1, spArcane = 1, spellCrit = 5.1, spi = 0.76, sta = 0.41 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_arcane", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.02, health = 0.024, int = 0.72, mana = 0.024, mp5 = 1.5, rdps = 0.34, sp = 1, spArcane = 1, spellCrit = 6.4, spi = 0.75, sta = 0.36 } },
		},
		fire = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.005, health = 0.0051, int = 0.084, mana = 0.0035, mp5 = 0.49, rdps = 0.78, sp = 1, spFire = 1, spellCrit = 0.42, spellHit = 0.68, spi = 0.17, sta = 0.077 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.02, health = 0.0347, mana = 0.0085, mp5 = 0.38, rdps = 0.77, sp = 1, spFire = 1, spellCrit = 1, spellHit = 0.55, spi = 0.19, sta = 0.52 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.036, health = 0.0527, mp5 = 0.34, rdps = 0.42, sp = 1, spFire = 1, spellCrit = 2.2, spellHit = 0.87, spi = 0.17, sta = 0.79 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.035, health = 0.0667, int = 0.2, mana = 0.012, mp5 = 0.67, rdps = 0.45, sp = 1.1, spFire = 1, spellCrit = 2.8, spellHit = 1.5, spi = 0.23, sta = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.031, health = 0.062, int = 0.29, mana = 0.017, mp5 = 0.78, rdps = 0.53, sp = 1.1, spFire = 1, spellCrit = 3.5, spellHit = 0.99, spi = 0.26, sta = 0.93 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_fire", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.044, health = 0.08, int = 0.086, mana = 0.005, mp5 = 0.63, rdps = 0.24, sp = 1.1, spFire = 1, spellCrit = 4.3, spi = 0.37, sta = 1.2 } },
		},
		frost = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.004, health = 0.0127, int = 0.037, mp5 = 0.32, rdps = 0.8, sp = 1.1, spFrost = 1, spellCrit = 0.45, spellHit = 0.48, spi = 0.13, sta = 0.19 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.011, health = 0.0147, int = 0.028, mp5 = 0.34, rdps = 0.56, sp = 1, spFrost = 1, spellCrit = 0.99, spi = 0.16, sta = 0.22 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.016, health = 0.032, int = 0.12, mana = 0.004, mp5 = 0.79, rdps = 1.2, sp = 1, spFrost = 1, spellCrit = 2.1, spi = 0.27, sta = 0.48 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.009, health = 0.0087, int = 0.33, mana = 0.018, mp5 = 1.4, rdps = 0.92, sp = 1, spFrost = 1, spellCrit = 3.8, spi = 0.6, sta = 0.13 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.009, health = 0.0073, int = 0.37, mana = 0.02, mp5 = 1.8, rdps = 0.63, sp = 1.1, spFrost = 1, spellCrit = 5.1, spi = 0.58, sta = 0.11 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/mage_frost", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.018, health = 0.0043, int = 0.3, mana = 0.013, mp5 = 2.1, rdps = 0.4, sp = 1.2, spFrost = 1, spellCrit = 6.1, spi = 0.99, sta = 0.064 } },
		},
	},
	PALADIN = {
		holy = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.47, ap = 0.5, armor = 0.025, crit = 2.2, dps = 7, health = 0.038, hit = 2.8, sp = 1.1, spHoly = 1.1, spellCrit = 0.051, spi = 0.2, sta = 0.57, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.6, ap = 0.5, armor = 0.036, crit = 3.5, dps = 7.1, health = 0.0547, hit = 4.3, int = 0.11, mp5 = 0.34, sp = 1.3, spHoly = 1.3, spellCrit = 0.18, spi = 0.43, sta = 0.82, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.69, ap = 0.5, armor = 0.043, crit = 5.1, dps = 7, health = 0.0653, hit = 6.2, int = 0.039, mp5 = 0.59, sp = 1.5, spHoly = 1.5, spellCrit = 0.4, spi = 0.57, sta = 0.98, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.59, ap = 0.5, armor = 0.012, crit = 7.8, dps = 6.8, health = 0.018, hit = 8.7, int = 0.13, mp5 = 2.7, sp = 1.9, spHoly = 1.9, spellCrit = 0.79, spi = 1.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.7, ap = 0.5, crit = 9.8, dps = 7, health = 0.0387, hit = 10, int = 0.32, mp5 = 2.5, sp = 2, spHoly = 2, spellCrit = 1.4, spi = 1, sta = 0.58, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_holy", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.7, ap = 0.5, armor = 0.022, crit = 12, dps = 6.7, health = 0.0273, hit = 12, int = 0.4, mp5 = 2.7, sp = 1.9, spHoly = 1.9, spellCrit = 2, spi = 1.1, sta = 0.41, str = 1 } },
		},
		protection = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.42, ap = 0.5, armor = 0.018, block = 0.29, blockValue = 0.16, crit = 1.9, defense = 0.12, dps = 7.1, health = 0.0333, hit = 2.3, int = 0.011, mp5 = 0.028, sp = 1.1, spHoly = 1.1, spellCrit = 0.023, spi = 0.18, sta = 0.5, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.53, ap = 0.48, armor = 0.027, block = 0.59, blockValue = 0.66, crit = 3.2, defense = 0.26, dps = 6.9, health = 0.0253, hit = 3.6, sp = 1.5, spHoly = 1.5, spellCrit = 0.33, spi = 0.51, sta = 0.38, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.53, ap = 0.48, armor = 0.022, block = 0.62, blockValue = 0.68, crit = 4.6, defense = 0.24, dps = 6.7, health = 0.0273, hit = 2.7, mp5 = 0.97, sp = 1.6, spHoly = 1.6, spellCrit = 0.35, spi = 0.42, sta = 0.41, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.5, ap = 0.49, armor = 0.005, block = 4.9, crit = 6.8, defense = 0.19, dps = 6.8, health = 0.0133, hit = 3.7, int = 0.65, mp5 = 1.9, sp = 1.8, spHoly = 1.8, spellCrit = 0.53, spi = 0.66, sta = 0.2, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.56, ap = 0.55, block = 7.8, crit = 9, defense = 0.27, dps = 7.8, health = 0.0193, hit = 6, int = 0.69, mp5 = 1.7, sp = 2, spHoly = 2, spellCrit = 1.3, spi = 0.72, sta = 0.29, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.55, ap = 0.58, block = 9.9, crit = 11, defense = 0.44, dps = 8, health = 0.014, hit = 7.8, int = 1.3, mp5 = 2.3, sp = 2, spHoly = 2, spellCrit = 2, spi = 0.85, sta = 0.21, str = 1 } },
		},
		retribution = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.46, ap = 0.5, armor = 0.029, crit = 2.2, dps = 7.1, health = 0.0407, hit = 2.9, int = 0.031, mp5 = 0.058, sp = 1, spHoly = 1, spellCrit = 0.066, spi = 0.21, sta = 0.61, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.56, ap = 0.5, armor = 0.035, crit = 3.1, dps = 7, health = 0.0667, hit = 4.6, sp = 1, spHoly = 1, spellCrit = 0.15, spi = 0.24, sta = 1, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.65, ap = 0.5, armor = 0.037, crit = 5.5, dps = 6.7, health = 0.0647, hit = 6.7, int = 0.063, mp5 = 0.87, sp = 1, spHoly = 1, spellCrit = 0.26, spi = 0.47, sta = 0.97, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.76, ap = 0.46, armor = 0.026, crit = 8.7, dps = 6.3, health = 0.05, hit = 9.1, int = 0.62, mp5 = 0.95, sp = 1.2, spHoly = 1.2, spellCrit = 0.23, spi = 0.72, sta = 0.75, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.88, ap = 0.46, armor = 0.037, crit = 11, dps = 6.4, health = 0.0667, hit = 12, int = 0.84, mp5 = 0.93, sp = 1.1, spHoly = 1.1, spellCrit = 0.5, spi = 0.49, sta = 1, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_retribution", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1.1, ap = 0.46, armor = 0.04, crit = 15, dps = 6.1, health = 0.038, hit = 7.6, int = 0.65, sp = 1.2, spHoly = 1.2, spellCrit = 0.71, spi = 0.71, sta = 0.57, str = 1 } },
		},
	},
	PRIEST = {
		discipline = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.013, health = 0.0413, int = 0.059, mp5 = 0.16, rdps = 7.7, sp = 1, spShadow = 1, spellCrit = 0.89, spellHit = 1, spi = 0.077, sta = 0.62 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.016, health = 0.03, rdps = 7.7, sp = 1, spShadow = 1, spellCrit = 1.7, spellHit = 1.7, spi = 0.14, sta = 0.45 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.004, health = 0.022, int = 0.16, mp5 = 1.2, rdps = 6.4, sp = 1, spShadow = 1, spellCrit = 2.4, spellHit = 3.7, spi = 0.75, sta = 0.33 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.007, health = 0.02, int = 0.21, mana = 0.008, mp5 = 1.3, rdps = 4.3, sp = 1, spHoly = 0.29, spShadow = 0.72, spellCrit = 2.7, spellHit = 4.2, spi = 0.8, sta = 0.3 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.008, health = 0.022, int = 0.26, mana = 0.015, mp5 = 1.4, rdps = 4.8, sp = 1, spHoly = 0.26, spShadow = 0.73, spellCrit = 3.7, spellHit = 5.3, spi = 0.8, sta = 0.33 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_discipline", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.01, health = 0.024, int = 0.28, mp5 = 1.5, rdps = 5.9, sp = 1, spHoly = 0.24, spShadow = 0.75, spellCrit = 4.8, spellHit = 6.3, spi = 0.97, sta = 0.36 } },
		},
		holy = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.012, health = 0.042, int = 0.045, mp5 = 0.16, rdps = 7.7, sp = 1, spShadow = 1, spellCrit = 0.9, spellHit = 1, spi = 0.1, sta = 0.63 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.021, health = 0.0413, int = 0.15, mana = 0.0055, mp5 = 1.2, rdps = 8.8, sp = 1, spShadow = 1, spellCrit = 1.8, spellHit = 1.9, spi = 0.41, sta = 0.62 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.032, health = 0.0553, int = 0.49, mana = 0.031, mp5 = 1.9, rdps = 8.5, sp = 1, spShadow = 1, spellCrit = 2.6, spellHit = 4.6, spi = 0.58, sta = 0.83 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.042, health = 0.058, int = 0.39, mana = 0.015, mp5 = 1.6, rdps = 9.8, sp = 1, spShadow = 1, spellCrit = 3.8, spellHit = 5.8, spi = 0.74, sta = 0.87 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.043, health = 0.0533, int = 0.4, mana = 0.03, mp5 = 2, rdps = 9.9, sp = 1, spShadow = 1, spellCrit = 5.3, spellHit = 7.6, spi = 0.94, sta = 0.8 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_holy", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.049, health = 0.0473, int = 0.56, mana = 0.034, mp5 = 2.1, rdps = 10, sp = 1, spShadow = 1, spellCrit = 6.7, spellHit = 9.4, spi = 1.1, sta = 0.71 } },
		},
		shadow = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.011, health = 0.0413, int = 0.086, mp5 = 0.17, rdps = 8.5, sp = 1, spShadow = 1, spellCrit = 0.93, spellHit = 0.96, spi = 0.075, sta = 0.62 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.02, health = 0.032, int = 0.05, mana = 0.0015, mp5 = 0.2, rdps = 7.2, sp = 1, spShadow = 1, spellCrit = 1.6, spellHit = 1.7, spi = 0.24, sta = 0.48 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.011, health = 0.024, int = 0.12, mana = 0.004, mp5 = 0.61, rdps = 5.8, sp = 1, spShadow = 1, spellCrit = 2.2, spellHit = 3.9, spi = 0.42, sta = 0.36 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.014, health = 0.0087, int = 0.35, mana = 0.021, mp5 = 1.7, rdps = 0.097, sp = 1, spShadow = 1, spellCrit = 4.6, spi = 0.78, sta = 0.13 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.004, health = 0.0065, int = 0.29, mana = 0.014, mp5 = 1.7, rdps = 0.062, sp = 1, spShadow = 1, spellCrit = 5.5, spellHit = 0.17, spi = 0.89, sta = 0.098 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_shadow", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.001, health = 0.0055, int = 0.29, mana = 0.011, mp5 = 2.1, rdps = 0.003, sp = 1, spShadow = 1, spellCrit = 7.9, spi = 1.3, sta = 0.082 } },
		},
	},
	ROGUE = {
		assassination = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.59, armor = 0.0075, crit = 1.7, dodge = 0.24, dps = 6.2, health = 0.0063, hit = 1.6, spi = 0.18, sta = 0.095, str = 0.59 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.55, armor = 0.017, crit = 2.5, dodge = 0.88, dps = 5.4, health = 0.0207, hit = 2.8, spi = 0.46, sta = 0.31, str = 0.55 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.52, armor = 0.024, crit = 3.1, dodge = 1.6, dps = 4.5, health = 0.0327, hit = 3.6, spi = 0.45, sta = 0.49, str = 0.52 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.47, armor = 0.028, crit = 4.6, dodge = 2.2, dps = 3.5, health = 0.034, hit = 4.9, spi = 0.52, sta = 0.51, str = 0.47 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.45, armor = 0.032, crit = 5.8, dodge = 3, dps = 3.5, health = 0.0427, hit = 5.5, spi = 0.37, sta = 0.64, str = 0.46 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_assassination", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.45, armor = 0.029, crit = 7.2, dodge = 3.5, dps = 3.5, health = 0.0287, hit = 6.8, spi = 0.68, sta = 0.43, str = 0.45 } },
		},
		combat = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.62, armor = 0.0035, crit = 1.7, dodge = 0.15, dps = 7, health = 0.0032, hit = 1.4, spi = 0.12, sta = 0.048, str = 0.61 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.61, armor = 0.0085, crit = 2.8, dodge = 0.48, dps = 6.9, health = 0.0067, hit = 2.2, spi = 0.29, sta = 0.1, str = 0.61 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.65, armor = 0.005, crit = 4.2, dodge = 0.45, dps = 6.5, health = 0.0024, hit = 3.1, spi = 0.23, sta = 0.036, str = 0.64 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.63, armor = 0.009, crit = 5.6, dodge = 0.8, dps = 5.4, health = 0.006, hit = 4.1, spi = 0.39, sta = 0.09, str = 0.63 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.58, armor = 0.014, crit = 6.9, dodge = 1.5, dps = 5.2, health = 0.0127, hit = 4.9, spi = 0.32, sta = 0.19, str = 0.58 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_combat", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.55, armor = 0.017, crit = 7.8, dodge = 2.3, dps = 4.7, health = 0.0173, hit = 5.3, spi = 0.41, sta = 0.26, str = 0.55 } },
		},
		subtlety = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.58, armor = 0.0065, crit = 1.7, dodge = 0.23, dps = 6.1, health = 0.006, hit = 1.6, spi = 0.18, sta = 0.09, str = 0.59 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.6, armor = 0.013, crit = 2.5, dodge = 0.65, dps = 6.4, health = 0.016, hit = 2.9, spi = 0.34, sta = 0.24, str = 0.6 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.61, armor = 0.019, crit = 3.2, dodge = 1.1, dps = 6.1, health = 0.0207, hit = 3.3, spi = 0.33, sta = 0.31, str = 0.6 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.57, armor = 0.019, crit = 4.4, dodge = 1.8, dps = 5.6, health = 0.024, hit = 3.9, spi = 0.33, sta = 0.36, str = 0.56 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.57, armor = 0.017, crit = 5.9, dodge = 2, dps = 5.7, health = 0.0213, hit = 4.7, spi = 0.28, sta = 0.32, str = 0.57 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/rogue_subtlety", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1, ap = 0.55, armor = 0.021, crit = 6.5, dodge = 2.6, dps = 5.6, health = 0.0213, hit = 5.5, spi = 0.4, sta = 0.32, str = 0.55 } },
		},
	},
	SHAMAN = {
		elemental = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.013, ap = 0.022, armor = 0.0025, crit = 0.068, dps = 0.32, health = 0.0035, hit = 0.073, int = 0.086, mana = 0.0075, mp5 = 0.72, sp = 1, spNature = 0.91, spellCrit = 0.34, spellHit = 0.93, spi = 0.23, sta = 0.053, str = 0.044 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.034, ap = 0.03, armor = 0.0065, crit = 0.16, dps = 0.43, health = 0.0167, hit = 0.18, int = 0.068, mana = 0.0045, mp5 = 0.67, sp = 1, spNature = 0.89, spellCrit = 0.7, spellHit = 1.9, spi = 0.22, sta = 0.25, str = 0.06 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.024, ap = 0.022, armor = 0.004, crit = 0.12, dps = 0.3, health = 0.003, hit = 0.18, int = 0.21, mana = 0.014, mp5 = 0.93, sp = 1, spNature = 0.87, spellCrit = 1.2, spellHit = 3.3, spi = 0.31, sta = 0.045, str = 0.044 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.022, ap = 0.017, armor = 0.004, crit = 0.12, dps = 0.24, health = 0.0049, hit = 0.045, int = 0.32, mana = 0.018, mp5 = 1.6, sp = 1, spNature = 0.89, spellCrit = 3.6, spi = 0.47, sta = 0.073, str = 0.035 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.026, ap = 0.007, armor = 0.009, crit = 0.061, dps = 0.1, health = 0.018, int = 0.17, mana = 0.008, mp5 = 1.1, sp = 1, spNature = 0.9, spellCrit = 4.9, spi = 0.57, sta = 0.27, str = 0.014 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_elemental", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.035, ap = 0.006, armor = 0.012, crit = 0.049, dps = 0.078, health = 0.028, int = 0.27, mp5 = 1.1, sp = 1, spNature = 0.9, spellCrit = 5.8, spi = 0.53, sta = 0.42, str = 0.011 } },
		},
		enhancement = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.22, ap = 0.5, armor = 0.0005, crit = 1.9, dps = 7.1, health = 0.0006, hit = 2.3, int = 0.81, mp5 = 2.9, sp = 1.2, spNature = 1, spellCrit = 0.55, spellHit = 1.6, spi = 0.87, sta = 0.0095, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.43, ap = 0.5, armor = 0.041, crit = 3, dps = 7, health = 0.0467, hit = 3.6, int = 0.78, mp5 = 1.8, sp = 1.2, spNature = 0.92, spellCrit = 1, spellHit = 2.7, spi = 0.66, sta = 0.7, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.73, ap = 0.5, armor = 0.027, crit = 5.1, dps = 6.8, health = 0.0173, hit = 5.1, int = 0.65, mp5 = 0.88, sp = 0.84, spNature = 0.54, spellCrit = 1.2, spellHit = 4.2, spi = 1.4, sta = 0.26, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.61, ap = 0.5, armor = 0.008, crit = 8, dps = 6.7, health = 0.008, hit = 9.6, int = 1.1, mp5 = 3.9, sp = 0.99, spNature = 0.72, spellCrit = 2, spi = 1.6, sta = 0.12, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.81, ap = 0.5, armor = 0.022, crit = 10, dps = 6.8, health = 0.0233, hit = 12, int = 1.1, mp5 = 3.1, sp = 1.1, spNature = 0.84, spellCrit = 4.1, spi = 1.6, sta = 0.35, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_enhancement", label = L_QUEST, note = N_QUEST,
				weights = { agi = 1.3, ap = 0.5, armor = 0.061, crit = 15, dps = 7.1, health = 0.0573, hit = 14, int = 1.1, mp5 = 3.6, sp = 1.3, spNature = 0.89, spellCrit = 6.5, spi = 2, sta = 0.86, str = 1 } },
		},
		restoration = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.38, ap = 0.5, armor = 0.071, crit = 2, dps = 7.4, health = 0.24, hit = 0.51, int = 0.79, mp5 = 5.9, sp = 10, spNature = 9.7, spellCrit = 2.9, spi = 2.1, sta = 3.6, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.57, ap = 0.5, armor = 0.07, crit = 2.6, dps = 7, health = 0.1267, int = 1.1, mp5 = 3.1, sp = 4.1, spNature = 3.6, spellCrit = 4.2, spi = 1.5, sta = 1.9, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.42, ap = 0.5, armor = 0.056, crit = 2.8, dps = 7.1, health = 0.1, int = 1.8, mp5 = 3.9, sp = 2.8, spNature = 2.3, spellCrit = 4.1, spi = 1.6, sta = 1.5, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.53, ap = 0.5, armor = 0.06, crit = 3.9, dps = 6.9, health = 0.066, int = 1.1, mp5 = 3.2, sp = 2.1, spNature = 1.6, spellCrit = 5, spi = 1.8, sta = 0.99, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.52, ap = 0.5, armor = 0.061, crit = 4.8, dps = 7, health = 0.0413, int = 1.6, mp5 = 4.2, sp = 2, spNature = 1.5, spellCrit = 7.1, spi = 1.9, sta = 0.62, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_restoration", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.62, ap = 0.5, armor = 0.069, crit = 5.5, dps = 7, health = 0.0667, int = 1.7, mp5 = 5, sp = 2, spNature = 1.5, spellCrit = 9.2, spi = 2.3, sta = 1, str = 1 } },
		},
	},
	WARLOCK = {
		affliction = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.0045, health = 0.0273, int = 0.26, mana = 0.022, mp5 = 0.2, rdps = 3.2, sp = 1.2, spShadow = 1, spellCrit = 1.4, spellHit = 0.44, spi = 0.078, sta = 0.41 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0087, int = 0.11, mana = 0.0015, mp5 = 0.072, rdps = 3.1, sp = 1.2, spShadow = 1, spellCrit = 2.2, spellHit = 0.43, spi = 0.049, sta = 0.13 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0133, int = 0.13, mp5 = 0.29, rdps = 3.3, sp = 1.2, spShadow = 1, spellCrit = 3, spellHit = 0.54, spi = 0.11, sta = 0.2 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0049, int = 0.089, mana = 0.001, mp5 = 0.3, rdps = 0.36, sp = 1.1, spShadow = 1, spellCrit = 2.9, spellHit = 0.35, spi = 0.17, sta = 0.074 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0049, int = 0.078, mp5 = 0.2, rdps = 0.39, sp = 1.1, spShadow = 1, spellCrit = 4.2, spi = 0.096, sta = 0.073 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_affliction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0067, int = 0.069, mp5 = 0.24, rdps = 0.38, sp = 1.1, spShadow = 1, spellCrit = 5, spellHit = 0.4, spi = 0.12, sta = 0.1 } },
		},
		demonology = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.004, health = 0.0107, int = 0.099, mana = 0.0065, mp5 = 0.07, rdps = 0.19, sp = 1, spFire = 0.24, spShadow = 0.73, spellCrit = 0.77, spellHit = 0.26, spi = 0.034, sta = 0.16 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.014, health = 0.026, int = 0.18, mana = 0.0045, mp5 = 0.25, rdps = 0.32, sp = 1, spFire = 0.45, spShadow = 0.54, spellCrit = 1.1, spellHit = 1, spi = 0.1, sta = 0.39 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.017, health = 0.0227, int = 0.27, mana = 0.009, mp5 = 0.73, rdps = 0.55, sp = 1, spFire = 0.54, spShadow = 0.47, spellCrit = 1.8, spellHit = 2.5, spi = 0.27, sta = 0.34 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.021, health = 0.0407, int = 0.2, mana = 0.006, mp5 = 1.1, rdps = 0.43, sp = 1, spFire = 0.34, spShadow = 0.66, spellCrit = 2.1, spellHit = 3.8, spi = 0.37, sta = 0.61 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.016, health = 0.03, int = 0.14, mana = 0.0015, mp5 = 0.9, rdps = 0.35, sp = 1, spFire = 0.29, spShadow = 0.7, spellCrit = 3.2, spellHit = 0.76, spi = 0.29, sta = 0.45 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_demonology", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.015, health = 0.0247, int = 0.053, mp5 = 0.9, rdps = 0.28, sp = 1, spFire = 0.24, spShadow = 0.74, spellCrit = 4.3, spellHit = 0.84, spi = 0.31, sta = 0.37 } },
		},
		destruction = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { armor = 0.0045, health = 0.008, int = 0.057, rdps = 0.43, sp = 1, spFire = 0.29, spShadow = 0.74, spellCrit = 0.85, spellHit = 0.28, sta = 0.12 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0035, int = 0.1, mana = 0.0095, mp5 = 0.26, rdps = 0.26, sp = 1, spFire = 0.23, spShadow = 0.74, spellCrit = 1.1, spellHit = 0.15, spi = 0.15, sta = 0.052 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0061, mp5 = 0.64, rdps = 0.22, sp = 1, spFire = 0.56, spShadow = 0.41, spellCrit = 2.3, spellHit = 0.32, spi = 0.3, sta = 0.092 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.008, int = 0.12, mana = 0.005, mp5 = 0.67, rdps = 0.38, sp = 1, spFire = 0.82, spShadow = 0.18, spellCrit = 2.8, spellHit = 0.28, spi = 0.3 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0167, int = 0.17, mana = 0.005, mp5 = 0.68, rdps = 0.42, sp = 1, spFire = 0.69, spShadow = 0.32, spellCrit = 3.6, spellHit = 0.27, spi = 0.29, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warlock_destruction", label = L_QUEST, note = N_QUEST,
				weights = { health = 0.0233, int = 0.15, mana = 0.012, mp5 = 0.96, rdps = 0.28, sp = 1, spFire = 0.61, spShadow = 0.35, spellCrit = 4.3, spellHit = 0.35, spi = 0.36, sta = 0.35 } },
		},
	},
	WARRIOR = {
		arms = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.4, ap = 0.5, armor = 0.018, crit = 2, dodge = 0.44, dps = 6.1, health = 0.0127, hit = 2.1, parry = 1, spi = 0.98, sta = 0.19, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.51, ap = 0.5, armor = 0.026, crit = 3.2, dodge = 0.79, dps = 6, health = 0.05, hit = 3.3, parry = 1.8, spi = 0.84, sta = 0.75, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.43, ap = 0.5, armor = 0.027, crit = 4.6, dodge = 1.3, dps = 6.7, health = 0.048, hit = 7, parry = 2.8, spi = 0.8, sta = 0.72, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.6, ap = 0.5, armor = 0.022, crit = 6.8, dodge = 1.1, dps = 6.3, health = 0.0453, hit = 7, parry = 2.7, spi = 0.78, sta = 0.68, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.65, ap = 0.5, armor = 0.021, crit = 8.9, dodge = 1.4, dps = 6.8, health = 0.06, hit = 9.6, parry = 3.5, spi = 0.33, sta = 0.9, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_arms", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.63, ap = 0.5, armor = 0.024, crit = 10, dodge = 1.7, dps = 6.4, health = 0.0653, hit = 11, parry = 3.7, spi = 0.1, sta = 0.98, str = 1 } },
		},
		fury = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.38, ap = 0.5, armor = 0.019, crit = 1.7, dodge = 0.45, dps = 5.9, health = 0.014, hit = 2.1, parry = 1, spi = 0.92, sta = 0.21, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.46, ap = 0.5, armor = 0.019, crit = 2.9, dodge = 0.66, dps = 4.5, health = 0.0307, hit = 3.5, parry = 1.2, spi = 1, sta = 0.46, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.47, ap = 0.5, armor = 0.019, crit = 4.3, dodge = 0.6, dps = 4.2, health = 0.0167, hit = 4.5, parry = 1.4, spi = 0.75, sta = 0.25, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.58, ap = 0.5, armor = 0.008, crit = 7.2, dodge = 0.15, dps = 3.4, health = 0.0093, hit = 5.4, parry = 0.8, spi = 0.36, sta = 0.14, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.56, ap = 0.5, armor = 0.013, crit = 8.6, dodge = 0.58, dps = 3.2, health = 0.02, hit = 7.3, parry = 1.4, spi = 0.48, sta = 0.3, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_fury", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.58, ap = 0.5, armor = 0.016, crit = 9.9, dodge = 0.94, dps = 3.1, health = 0.0267, hit = 8.3, parry = 1.7, spi = 0.61, sta = 0.4, str = 1 } },
		},
		protection = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.3, ap = 0.5, armor = 0.0085, block = 0.22, blockValue = 0.54, crit = 1.5, defense = 0.046, dodge = 0.23, dps = 4.6, health = 0.0018, hit = 1.6, parry = 0.56, spi = 0.71, sta = 0.027, str = 1 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.28, ap = 0.49, armor = 0.002, block = 0.13, blockValue = 0.4, crit = 2.3, defense = 0.029, dodge = 0.23, dps = 3.2, health = 0.0031, hit = 2.5, parry = 0.61, spi = 0.077, sta = 0.046, str = 1 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.3, ap = 0.49, armor = 0.002, block = 0.11, blockValue = 0.35, crit = 3.2, defense = 0.042, dodge = 0.24, dps = 3.3, health = 0.0026, hit = 3.6, parry = 0.89, spi = 0.034, sta = 0.039, str = 1 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.44, ap = 0.47, armor = 0.001, block = 0.21, blockValue = 0.95, crit = 6, defense = 0.025, dodge = 0.26, dps = 3.1, health = 0.0043, hit = 7, parry = 1.1, spi = 0.076, sta = 0.065, str = 1 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.44, ap = 0.47, armor = 0.001, block = 0.15, blockValue = 0.93, crit = 7.6, dodge = 0.15, dps = 3.1, health = 0.0027, hit = 8.5, parry = 0.92, spi = 0.1, sta = 0.04, str = 1 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/warrior_protection", label = L_QUEST, note = N_QUEST,
				weights = { agi = 0.48, ap = 0.47, armor = 0.001, block = 0.28, blockValue = 1, crit = 9.5, defense = 0.033, dps = 3.2, health = 0.0039, hit = 11, parry = 1.3, spi = 0.14, sta = 0.058, str = 1 } },
		},
	},
}

-- Healing weights: off-spec dungeon healing bands (primary healers alias WEIGHT_BANDS).
Gear.HEALING_BANDS = {
	DRUID = {
		balance = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.1, spi = 0.28, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.7, mana = 0.11, mp5 = 1.7, spellCrit = 1.4, spi = 0.3, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.1, mp5 = 1.5, spellCrit = 0.86, spi = 0.27, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.3, mana = 0.083, mp5 = 1.2, spellCrit = 2.1, spi = 1.2, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.097, mp5 = 1.5, spellCrit = 3.8, spi = 1.6, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_balance_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.12, mp5 = 1.8, spellCrit = 3.6, spi = 2, sta = 0.25 } },
		},
		feral = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.1, spi = 0.28, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.14, mp5 = 2.1, spellCrit = 2, spi = 0.38, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.8, mana = 0.16, mp5 = 2.5, spellCrit = 3.2, spi = 0.43, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.4, mana = 0.13, mp5 = 2, spellCrit = 5.5, spi = 1.9, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.13, mp5 = 1.9, spellCrit = 5.7, spi = 1.8, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_feral_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.4, mana = 0.13, mp5 = 1.9, spellCrit = 3, spi = 1.9, sta = 0.25 } },
		},
		feral_tank = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.1, spi = 0.28, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.14, mp5 = 2.1, spellCrit = 2, spi = 0.38, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.8, mana = 0.16, mp5 = 2.5, spellCrit = 3.2, spi = 0.43, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.13, mp5 = 2, spellCrit = 5.6, spi = 1.9, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.13, mp5 = 1.9, spellCrit = 5.8, spi = 1.9, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/druid_bear_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.13, mp5 = 1.9, spellCrit = 4.9, spi = 1.9, sta = 0.25 } },
		},
		restoration = Gear.WEIGHT_BANDS.DRUID.restoration,
	},
	PALADIN = {
		holy = Gear.WEIGHT_BANDS.PALADIN.holy,
		protection = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.11, mp5 = 1.6, spellCrit = 1.2, spi = 0.29, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.092, mp5 = 1.4, spellCrit = 1.8, spi = 0.22, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.084, mp5 = 1.3, spellCrit = 2.6, spi = 0.029, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.088, mp5 = 1.3, spellCrit = 3.6, spi = 0.02, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.9, mana = 0.11, mp5 = 1.6, spellCrit = 5.4, spi = 0.045, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_protection_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.12, mp5 = 1.8, spellCrit = 7.2, spi = 0.078, sta = 0.25 } },
		},
		retribution = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.11, mp5 = 1.6, spellCrit = 1.2, spi = 0.29, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.092, mp5 = 1.4, spellCrit = 1.8, spi = 0.22, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.4, mana = 0.088, mp5 = 1.3, spellCrit = 2.5, spi = 0.051, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.5, mana = 0.092, mp5 = 1.4, spellCrit = 3.5, spi = 0.043, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 5.3, spi = 0.062, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/paladin_retribution_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.12, mp5 = 1.8, spellCrit = 7.2, spi = 0.078, sta = 0.25 } },
		},
	},
	PRIEST = {
		discipline = Gear.WEIGHT_BANDS.PRIEST.discipline,
		holy = Gear.WEIGHT_BANDS.PRIEST.holy,
		shadow = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.8, mana = 0.11, mp5 = 1.7, spellCrit = 1.2, spi = 0.2, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.2, mana = 0.14, mp5 = 2.1, spellCrit = 2.6, spi = 0.34, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.4, mana = 0.15, mp5 = 2.2, spellCrit = 4.2, spi = 0.84, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.9, mana = 0.19, mp5 = 2.8, spellCrit = 5.1, spi = 0.45, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.1, mana = 0.19, mp5 = 2.8, spellCrit = 7, spi = 0.77, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/priest_shadow_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.5, mana = 0.15, mp5 = 2.2, spellCrit = 4.2, spi = 0.88, sta = 0.25 } },
		},
	},
	SHAMAN = {
		elemental = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.1, mp5 = 1.5, spellCrit = 1.1, spi = 0.22, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2, mana = 0.12, mp5 = 1.9, spellCrit = 2.2, spi = 0.29, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.3, mana = 0.15, mp5 = 2.2, spellCrit = 3.5, spi = 0.34, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.6, mana = 0.16, mp5 = 2.4, spellCrit = 5.4, spi = 0.35, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.1, mana = 0.19, mp5 = 2.9, spellCrit = 8.9, spi = 1.1, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_elemental_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.9, mana = 0.23, mp5 = 3.4, spellCrit = 12, spi = 1.3, sta = 0.25 } },
		},
		enhancement = {
			{ upTo = 19, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 1.6, mana = 0.1, mp5 = 1.5, spellCrit = 1.1, spi = 0.22, sta = 0.25 } },
			{ upTo = 29, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2, mana = 0.12, mp5 = 1.8, spellCrit = 2.1, spi = 0.27, sta = 0.25 } },
			{ upTo = 39, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 2.8, mana = 0.15, mp5 = 2.3, spellCrit = 3.7, spi = 0.34, sta = 0.25 } },
			{ upTo = 49, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.1, mana = 0.17, mp5 = 2.5, spellCrit = 5.6, spi = 0.36, sta = 0.25 } },
			{ upTo = 59, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 3.9, mana = 0.21, mp5 = 3.2, spellCrit = 8.6, spi = 0.54, sta = 0.25 } },
			{ upTo = 60, includesTalents = true, source = "polesim:forever/shaman_enhancement_dungeon_heal", label = L_HEAL, note = N_HEAL,
				weights = { heal = 1, health = 0.0167, int = 4.6, mana = 0.26, mp5 = 3.8, spellCrit = 12, spi = 0.69, sta = 0.25 } },
		},
		restoration = Gear.WEIGHT_BANDS.SHAMAN.restoration,
	},
}
end

local CLASSES, WEIGHTS, PROFICIENCY = Gear.CLASSES, Gear.WEIGHTS, Gear.PROFICIENCY

---------------------------------------------------------------------------
-- Zugriff auf den Client (alles in pcall, geheime Werte lesen als unbekannt)
---------------------------------------------------------------------------

local function readable(v)
	if v ~= nil and issecretvalue and issecretvalue(v) then return nil end
	return v
end

local function call(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, ...)
end

local function now()
	if type(GetTime) == "function" then
		local ok, t = pcall(GetTime)
		if ok and type(t) == "number" then return t end
	end
	return 0
end

local Client = {}

-- -> Klassendatei ("MAGE"), Klassennummer
function Client.PlayerClass()
	local ok, _, class, classID = call(UnitClass, "player")
	if not ok then return nil end
	class = readable(class)
	return type(class) == "string" and class or nil, readable(classID)
end

function Client.PlayerLevel()
	local ok, v = call(UnitLevel, "player")
	v = ok and tonumber(readable(v))
	return v and v >= 1 and v or 1
end

function Client.InventoryLink(slot)
	local ok, l = call(GetInventoryItemLink, "player", slot)
	l = ok and readable(l)
	return type(l) == "string" and l or nil
end

-- { ITEM_MOD_STRENGTH_SHORT = 5, ... } | nil
function Client.ItemStats(link)
	local f = (C_Item and C_Item.GetItemStats) or GetItemStats
	local ok, t = call(f, link)
	if ok and type(t) == "table" then return t end
	return nil
end

-- -> Ausruestungsplatz (INVTYPE_...), Klasse, Unterklasse; kommt auch fuer Gegenstaende, die nicht im Speicher sind
function Client.ItemInstant(link)
	local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	local ok, id, _, _, equipLoc, _, classID, subclassID = call(f, link)
	if ok and id then return readable(equipLoc), readable(classID), readable(subclassID) end
	return nil
end

-- -> Name, Qualitaet, Mindeststufe; nil, solange der Gegenstand nicht im Speicher ist
function Client.ItemInfo(link)
	local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	local ok, name, _, quality, _, minLevel = call(f, link)
	if ok and name then return name, readable(quality), tonumber(readable(minLevel)) end
	return nil
end

-- Text der dauerhaften Verzauberung eines Links aus seinem Tooltip | nil
function Client.EnchantText(link)
	local want = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent
	local ok, data = call(C_TooltipInfo and C_TooltipInfo.GetHyperlink, link)
	local lines = ok and want and type(data) == "table" and data.lines
	if type(lines) ~= "table" then return nil end
	for _, l in ipairs(lines) do
		if type(l) == "table" and readable(l.type) == want then
			local text = readable(l.leftText)
			if type(text) == "string" and text ~= "" then return text end
		end
	end
	return nil
end

function Client.RequestLoad(id)
	if C_Item and C_Item.RequestLoadItemDataByID then call(C_Item.RequestLoadItemDataByID, id) end
end

-- Polestars Gegenstandsdatenbank (Polestar.ItemDB), wenn Polestar sie hat und sie geladen ist.
function Client.Record(id)
	local P = _G.Polestar
	local DB = type(P) == "table" and P.ItemDB or nil
	if type(DB) ~= "table" or type(DB.Get) ~= "function" then return nil end
	if type(DB.IsLoaded) == "function" then
		local ok, loaded = pcall(DB.IsLoaded)
		if not (ok and loaded) then return nil end
	end
	local ok, rec = pcall(DB.Get, id)
	if ok and type(rec) == "table" and type(rec.stats) == "table" then return rec end
	return nil
end

function Client.KnowsSpell(spellID)
	if IsPlayerSpell then
		local ok, v = call(IsPlayerSpell, spellID)
		if ok and v then return true end
	end
	if IsSpellKnown then
		local ok, v = call(IsSpellKnown, spellID)
		if ok and v then return true end
	end
	return false
end

function Client.BagSlots(bag)
	local ok, n = call(C_Container and C_Container.GetContainerNumSlots, bag)
	return ok and tonumber(n) or 0
end

function Client.BagLink(bag, slot)
	local ok, l = call(C_Container and C_Container.GetContainerItemLink, bag, slot)
	l = ok and readable(l)
	return type(l) == "string" and l or nil
end

---------------------------------------------------------------------------
-- Talente lesen (aus Polestar 0.4.5.2: Gear.lua Client.*, Core/Compat.lua TalentConfigs)
---------------------------------------------------------------------------

-- Die Konfigurationen, die die Talente halten koennen, die vertrauenswuerdigste zuerst.
function Client.TalentConfigs()
	local out, groupConfig = {}, nil
	local S = C_SpecializationInfo
	if S and S.GetActiveSpecGroup and S.GetCombatConfigIDForSpecGroup then
		local ok, g = pcall(S.GetActiveSpecGroup)
		g = ok and readable(g) or nil
		if type(g) == "number" then
			local ok2, c = pcall(S.GetCombatConfigIDForSpecGroup, g)
			c = ok2 and readable(c) or nil
			if type(c) == "number" then groupConfig, out[1] = c, c end
		end
	end
	local CT = C_ClassTalents
	if CT and CT.GetActiveConfigID then
		local ok, c = pcall(CT.GetActiveConfigID)
		c = ok and readable(c) or nil
		if type(c) == "number" and c ~= groupConfig then out[#out + 1] = c end
	end
	return out
end

function Client.TalentsLoaded()
	local S = C_SpecializationInfo
	if not (S and S.IsInitialized) then return nil end
	local ok, v = pcall(S.IsInitialized)
	v = ok and readable(v)
	if type(v) ~= "boolean" then return nil end
	return v
end

function Client.NumSpecs(classID)
	local S = C_SpecializationInfo
	if classID and S and S.GetNumSpecializationsForClassID then
		local ok, n = pcall(S.GetNumSpecializationsForClassID, classID)
		if ok and type(n) == "number" and n > 0 then return n end
	end
	return nil
end

-- -> Reitername, ausgegebene Punkte
function Client.SpecInfo(index)
	local S = C_SpecializationInfo
	if not (S and S.GetSpecializationInfo) then return nil end
	local ok, _, name, _, _, _, _, points = pcall(S.GetSpecializationInfo, index)
	if not ok then return nil end
	return readable(name), readable(points)
end

function Client.PrimarySpec(classID)
	local S = C_SpecializationInfo
	if not (classID and S and S.IsSpecSelectionEnabled and S.GetSpecialization) then return nil end
	local ok, enabled = pcall(S.IsSpecSelectionEnabled, classID)
	if not (ok and readable(enabled)) then return nil end
	local ok2, index = pcall(S.GetSpecialization)
	index = ok2 and readable(index)
	if type(index) == "number" and index > 0 then return index end
	return nil
end

-- Der Baum einer Konfiguration und seine Spalten (Spezialisierungen) von links nach rechts.
local function treeColumns(config)
	local T = C_Traits
	if not (T and T.GetConfigInfo) then return nil end
	local ok, info = pcall(T.GetConfigInfo, config)
	local tree = ok and type(info) == "table" and type(info.treeIDs) == "table" and readable(info.treeIDs[1]) or nil
	if type(tree) ~= "number" then return nil end
	local cols = {}
	if T.GetGroupDisplayInfoByTreeID then
		local ok2, shown = pcall(T.GetGroupDisplayInfoByTreeID, tree)
		if ok2 and type(shown) == "table" then
			for i, d in ipairs(shown) do
				local id = type(d) == "table" and readable(d.groupID) or nil
				if id ~= nil then
					local order = readable(d.orderIndex)
					cols[#cols + 1] = { id = id, name = readable(d.displayName), order = type(order) == "number" and order or i, seq = i }
				end
			end
			sort(cols, function(a, b)
				if a.order ~= b.order then return a.order < b.order end
				return a.seq < b.seq
			end)
		end
	end
	return tree, cols
end

-- In welche Spalte eine Stelle faellt: die n - 1 breitesten Luecken zwischen den Knoten trennen sie.
local function columnOfX(xs, n)
	sort(xs)
	local gaps = {}
	for i = 2, #xs do
		if xs[i] > xs[i - 1] then gaps[#gaps + 1] = { at = (xs[i] + xs[i - 1]) / 2, size = xs[i] - xs[i - 1] } end
	end
	sort(gaps, function(a, b) return a.size > b.size end)
	local cuts = {}
	for i = 1, math.min(n - 1, #gaps) do cuts[i] = gaps[i].at end
	return function(x)
		local col = 1
		for _, cut in ipairs(cuts) do
			if x > cut then col = col + 1 end
		end
		return col
	end
end

-- Punkte je Spalte aus den gekauften Raengen der Knoten. -> { { name, points }, ... } | nil
function Client.TalentRanks(config, want)
	local T = C_Traits
	if not (T and T.GetTreeNodes and T.GetNodeInfo) then return nil end
	local tree, cols = treeColumns(config)
	if not tree then return nil end
	local ok, ids = pcall(T.GetTreeNodes, tree)
	if not (ok and type(ids) == "table" and ids[1]) then return nil end
	local colOf = {}
	for i, c in ipairs(cols) do colOf[c.id] = i end
	local n = #cols > 0 and #cols or want or 3
	local points, xs, loose = {}, {}, {}
	for i = 1, n do points[i] = 0 end
	for _, id in ipairs(ids) do
		local ok2, info = pcall(T.GetNodeInfo, config, id)
		local nodeID = ok2 and type(info) == "table" and readable(info.ID) or nil
		if nodeID and nodeID ~= 0 then
			local shown = readable(info.isVisible) ~= false
			local x = readable(info.posX)
			if type(x) ~= "number" or not shown then x = nil end
			if x then xs[#xs + 1] = x end
			local rank = readable(info.ranksPurchased)
			if type(rank) ~= "number" then rank = readable(info.activeRank) end
			if type(rank) == "number" and rank > 0 then
				local col
				if type(info.groupIDs) == "table" then
					for _, g in ipairs(info.groupIDs) do
						g = readable(g)
						col = g ~= nil and colOf[g] or nil
						if col then break end
					end
				end
				if col then
					points[col] = points[col] + rank
				elseif x then
					loose[#loose + 1] = { x = x, rank = rank }
				end
			end
		end
	end
	if loose[1] then
		local at = columnOfX(xs, n)
		for _, l in ipairs(loose) do
			local col = at(l.x)
			points[col] = points[col] + l.rank
		end
	end
	local out = {}
	for i = 1, n do out[i] = { name = cols[i] and cols[i].name, points = points[i] } end
	return out
end

-- Punkte je Spalte, wie der Talentrahmen sie in den Kopf schreibt. -> { { name, points }, ... } | nil
function Client.TreeColumns(config)
	local T = C_Traits
	if not (T and T.GetGroupCurrencyInfo) then return nil end
	local tree, cols = treeColumns(config)
	if not (tree and cols[1]) then return nil end
	local ids = {}
	for i, c in ipairs(cols) do ids[i] = c.id end
	local ok, groups = pcall(T.GetGroupCurrencyInfo, config, ids)
	local spent = {}
	if ok and type(groups) == "table" then
		for _, g in ipairs(groups) do
			local c = type(g) == "table" and type(g.currencyInfos) == "table" and g.currencyInfos[1]
			if type(c) == "table" then
				local id = readable(g.traitNodeGroupID)
				if id ~= nil then spent[id] = readable(c.spent) end
			end
		end
	end
	local out = {}
	for i, c in ipairs(cols) do
		local points = spent[c.id]
		out[i] = { name = c.name, points = type(points) == "number" and points or 0 }
	end
	return out
end

local function normalized(name)
	if type(name) ~= "string" then return nil end
	return (name:lower():gsub("[^%a]", ""))
end

local function specKeyOf(meta, name, index)
	local n = normalized(name)
	if n then
		for _, spec in ipairs(meta.specs) do
			for _, alias in ipairs(spec.names) do
				if n == alias then return spec.key end
			end
		end
	end
	local trees = meta.trees or #meta.specs
	return index and index <= trees and meta.specs[index] and meta.specs[index].key or nil
end

-- Die Spezialisierung, deren Spalte die meisten Punkte hat: erst nach dem Namen (enUS), sonst nach der Stelle.
local function mostPoints(meta, list)
	local best, bestPoints = nil, 0
	for i, col in ipairs(list) do
		if type(col.points) == "number" and col.points > bestPoints then
			local key = specKeyOf(meta, col.name, i)
			if key then best, bestPoints = key, col.points end
		end
	end
	return best
end

-- Die Linie mit den meisten Punkten einer Talentkonfiguration, auch einer, die gerade ruht -> Schluessel | nil
local function specIn(meta, config)
	return mostPoints(meta, Client.TalentRanks(config, meta.trees or #meta.specs) or {})
		or mostPoints(meta, Client.TreeColumns(config) or {})
end

-- Ab dieser Stufe hat ein Charakter Talentpunkte; liefert der Client dann keine Konfiguration, sind sie nur noch nicht geladen.
local TALENT_LEVEL = 10

-- Die Spezialisierung mit den meisten Talentpunkten, auf allen Wegen, die der Client kennt, in der Reihenfolge, in der
-- Polestar sie traut; ohne gelesene Punkte die uebliche Levelspezialisierung der Klasse.
-- -> Schluessel, aus Talenten gelesen?, noch nicht lesbar?
local function detectSpec(class, classID, level)
	local meta = CLASSES[class]
	if not meta then return nil, false, false end
	local configs = Client.TalentConfigs()
	local loaded = Client.TalentsLoaded()
	local key
	for _, config in ipairs(configs) do key = key or specIn(meta, config) end
	if not key then
		local tabs = {}
		for i = 1, Client.NumSpecs(classID) or meta.trees or #meta.specs do
			local name, points = Client.SpecInfo(i)
			tabs[i] = { name = name, points = points }
		end
		key = mostPoints(meta, tabs)
	end
	if not key then
		local primary = Client.PrimarySpec(classID)
		key = primary and specKeyOf(meta, (Client.SpecInfo(primary)), primary) or nil
	end
	if key then return key, true, false end
	return meta.default, false, loaded == false or (#configs == 0 and (level or 1) >= TALENT_LEVEL)
end

---------------------------------------------------------------------------
-- Gegenstaende (aus Polestar 0.4.5.2: Gear.lua "Item facts")
---------------------------------------------------------------------------

local EQUIP_LOC = {
	INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5,
	INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10,
	INVTYPE_FINGER = 11, INVTYPE_TRINKET = 12, INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14, INVTYPE_RANGED = 15,
	INVTYPE_CLOAK = 16, INVTYPE_2HWEAPON = 17, INVTYPE_BAG = 18, INVTYPE_TABARD = 19, INVTYPE_ROBE = 20,
	INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22, INVTYPE_HOLDABLE = 23, INVTYPE_AMMO = 24,
	INVTYPE_THROWN = 25, INVTYPE_RANGEDRIGHT = 26, INVTYPE_QUIVER = 27, INVTYPE_RELIC = 28,
}

-- Platztyp -> Ausruestungsplatz (Hemd, Wappenrock, Tasche, Munition, Koecher zaehlen nicht).
local SLOTS_OF = {
	[1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [5] = { 5 }, [20] = { 5 }, [6] = { 6 }, [7] = { 7 }, [8] = { 8 },
	[9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 13, 14 }, [16] = { 15 },
	[13] = { 16, 17 }, [21] = { 16 }, [17] = { 16 }, [22] = { 17 }, [14] = { 17 }, [23] = { 17 },
	[15] = { 18 }, [25] = { 18 }, [26] = { 18 }, [28] = { 18 },
}

local EQUIPPED_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local MAIN, OFF = 16, 17
local RANGED_INV = { [15] = true, [25] = true, [26] = true }
local MELEE_INV = { [13] = true, [17] = true, [21] = true, [22] = true }
local OFFHAND_INV = { [14] = true, [22] = true, [23] = true }
local ANY_ARMOR_INV = { [2] = true, [11] = true, [12] = true, [16] = true, [23] = true }
local OFFHAND_DPS = 0.5 -- Nebenhandwaffen treffen mit halbem Schaden (Gewichte ohne ohDps)
local DUAL_WIELD_SPELL = 674

-- C_Item.GetItemStats-Schluessel -> Wertschluessel. Unbekannte werden ignoriert.
local CLIENT_STATS = {
	ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
	ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi", RESISTANCE0_NAME = "armor",
	ITEM_MOD_HEALTH_SHORT = "health", ITEM_MOD_MANA_SHORT = "mana",
	ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps",
	ITEM_MOD_ATTACK_POWER_SHORT = "ap", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
	ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "sp",
	ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal",
	ITEM_MOD_MANA_REGENERATION_SHORT = "mp5", ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
	ITEM_MOD_HEALTH_REGEN_SHORT = "hp5", ITEM_MOD_HEALTH_REGENERATION_SHORT = "hp5",
	ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "defense",
	ITEM_MOD_BLOCK_VALUE_SHORT = "blockValue",
	ITEM_MOD_SPELL_PENETRATION_SHORT = "spellPen",
}

-- Mehrere Schreibweisen je Zauberschule: Forevers gemeldeter Schluessel gewinnt (#5334 bei Polestar).
local SCHOOL_DAMAGE_KEY_PRIORITY = {}
local SCHOOL_DAMAGE_SUFFIXES = { "_SPELL_DAMAGE_DONE_SHORT", "_DAMAGE_SHORT", "_DAMAGE_DONE_SHORT" }
for school, stat in pairs({
	ARCANE = "spArcane", FIRE = "spFire", FROST = "spFrost",
	HOLY = "spHoly", NATURE = "spNature", SHADOW = "spShadow",
}) do
	for priority, suffix in ipairs(SCHOOL_DAMAGE_SUFFIXES) do
		local key = "ITEM_MOD_" .. school .. suffix
		CLIENT_STATS[key] = stat
		SCHOOL_DAMAGE_KEY_PRIORITY[key] = priority
	end
end

-- Kampfwertungen: Punkte je 1 % laut gametables/combatratings.txt (bei jeder Stufe gleich). Forever vereint
-- Treffer und Kritisch: eine einfache Wertung zaehlt fuer Nahkampf, Fernkampf und Zauber.
-- Schluessel -> { Wertschluessel, Punkte je 1 % }
local RATINGS = {
	ITEM_MOD_CRIT_RATING_SHORT = { { "crit", "spellCrit" }, 14 },
	ITEM_MOD_CRIT_MELEE_RATING_SHORT = { { "crit" }, 14 },
	ITEM_MOD_CRIT_RANGED_RATING_SHORT = { { "crit" }, 14 },
	ITEM_MOD_CRIT_SPELL_RATING_SHORT = { { "spellCrit" }, 14 },
	ITEM_MOD_HIT_RATING_SHORT = { { "hit", "spellHit" }, 10 },
	ITEM_MOD_HIT_MELEE_RATING_SHORT = { { "hit" }, 10 },
	ITEM_MOD_HIT_RANGED_RATING_SHORT = { { "hit" }, 10 },
	ITEM_MOD_HIT_SPELL_RATING_SHORT = { { "spellHit" }, 10 },
	ITEM_MOD_HASTE_RATING_SHORT = { { "haste" }, 10 },
	ITEM_MOD_EXPERTISE_RATING_SHORT = { { "expertise" }, 10 },
	ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = { { "armorPen" }, 10 },
	ITEM_MOD_DODGE_RATING_SHORT = { { "dodge" }, 12 },
	ITEM_MOD_PARRY_RATING_SHORT = { { "parry" }, 15 },
	ITEM_MOD_BLOCK_RATING_SHORT = { { "block" }, 5 },
}

-- Werte, die der Client immer meldet, wenn er den Gegenstand kennt; den Rest (Anlegeboni) fuellt die Datenbank auf.
local BASE_STATS = { str = true, agi = true, sta = true, int = true, spi = true, armor = true, dps = true, health = true, mana = true }

local function itemID(link)
	if type(link) ~= "string" then return nil end
	return tonumber(link:match("item:(%d+)"))
end

-- Wonach der Client gefragt wird: Link wie er ist, Zahl und "123" als "item:123".
local function itemKey(link)
	if type(link) == "number" then
		if link ~= link or link <= 0 then return nil end
		return "item:" .. floor(link)
	end
	if type(link) ~= "string" or link == "" then return nil end
	if link:match("^%d+$") then return "item:" .. link end
	return link
end

local function clientStats(link)
	local t = Client.ItemStats(link)
	if not t or next(t) == nil then return nil end
	local out
	local schoolPriorities
	for k, v in pairs(t) do
		if type(v) == "number" and readable(v) then
			local key, rating = CLIENT_STATS[k], RATINGS[k]
			if key then
				out = out or {}
				local priority = SCHOOL_DAMAGE_KEY_PRIORITY[k]
				if priority then
					schoolPriorities = schoolPriorities or {}
					if priority > (schoolPriorities[key] or 0) then
						out[key], schoolPriorities[key] = v, priority
					end
				else
					out[key] = (out[key] or 0) + v
				end
			elseif rating then
				out = out or {}
				for _, to in ipairs(rating[1]) do out[to] = (out[to] or 0) + v / rating[2] end
			end
		end
	end
	-- Gemeinsame Zaubermacht zaehlt fuer Schaden und Heilung.
	local combined = t.ITEM_MOD_SPELL_POWER_SHORT
	if type(combined) == "number" and readable(combined) then
		out = out or {}
		out.sp = (out.sp or 0) + combined
		out.heal = (out.heal or 0) + combined
	end
	return out
end

---------------------------------------------------------------------------
-- Verzauberungen (eigener Zusatz)
---------------------------------------------------------------------------

-- Nummer der dauerhaften Verzauberung -> Werte ("|nummer:wert=zahl wert=zahl|"); wdmg = Waffenschaden. Leer: kein fester Wert
-- (Ausloeser, Tempo, Widerstand, Beruf). Erzeugt mit tools\verzauberungen.py aus den Tabellen des Spiels, nicht von Hand aendern.
-- <verzauberungen>
local ENCHANTS = "|1:ap=88|15:armor=8 sta=1|24:int=2|30:wdmg=1|32:wdmg=2|33:wdmg=3|34:|36:|37:|41:sta=2|43:|44:|63:|65:|66:sta=3|"
	.. "76:agi=3|241:wdmg=2|242:sta=3|243:spi=3|246:int=3|247:agi=3|248:str=3|249:|250:wdmg=1|254:sta=4|255:spi=3|256:|"
	.. "463:|464:|663:wdmg=5|664:wdmg=7|684:str=15|723:int=5|744:armor=20|783:armor=10|803:|804:|805:wdmg=4|823:str=4|"
	.. "843:int=4|844:|845:|846:|847:str=1 agi=1 sta=1 int=1 spi=1|848:armor=30|849:agi=3|850:sta=6|851:spi=5|852:sta=5|"
	.. "853:|854:|856:str=5|857:int=6|863:block=2|865:|866:str=2 agi=2 sta=2 int=2 spi=2|883:agi=15|884:armor=60|903:|"
	.. "904:agi=5|905:int=5|906:|907:spi=7|908:sta=8|909:|910:|911:|912:|913:int=8|923:defense=7|924:defense=3|"
	.. "925:defense=5|926:|927:str=7|928:str=3 agi=3 sta=3 int=3 spi=3|929:sta=7|930:|931:|943:wdmg=3|963:wdmg=7|1023:|"
	.. "1125:int=22|1149:spi=20|1341:|1436:|1483:mana=150|1503:health=150|1504:armor=125|1505:|1506:str=8|1507:sta=8|"
	.. "1508:agi=8|1509:int=8|1510:spi=8|1523:mana=85|1524:health=75|1525:armor=110|1526:str=10|1527:sta=10|1528:agi=10|"
	.. "1529:int=10|1530:spi=10|1532:armor=110 str=10 sta=10|1543:int=10 spi=10 mana=100|1704:|1883:int=7|1884:spi=9|"
	.. "1885:str=9|1886:sta=9|1887:agi=7|1888:|1889:armor=70|1890:spi=9|1891:str=4 agi=4 sta=4 int=4 spi=4|1892:sta=10|"
	.. "1893:int=10|1894:|1896:wdmg=9|1897:wdmg=5|1898:|1899:|1900:|1901:int=9|1903:spi=9|1904:int=9|2443:spFrost=15|"
	.. "2463:|2483:|2484:|2485:|2486:|2487:|2488:|2503:defense=3|2504:sp=30 heal=30|2505:heal=55 sp=19|2523:hit=3|2543:|"
	.. "2544:sp=8 heal=8|2545:dodge=1|2563:str=15|2564:agi=15|2565:mp5=4|2566:heal=24 sp=8|2567:spi=22|2568:int=22|"
	.. "2583:sta=10 blockValue=15 defense=7|2584:sta=10 defense=7 heal=24|2585:ap=28 dodge=1|2586:rap=24 hit=1 sta=10|"
	.. "2587:sp=13 heal=13 int=15|2588:sp=18 heal=18 spellHit=1|2589:sp=18 heal=18 sta=10|2590:sta=10 mp5=4 heal=24|"
	.. "2591:sta=10 int=10 heal=24|2603:|2604:heal=33|2605:sp=18 heal=18|2606:ap=30 rap=30|2613:|2614:spShadow=20|"
	.. "2615:spFrost=20|2616:spFire=20|2617:heal=35 sp=12|2618:agi=9|2619:|2620:|2621:|2622:dodge=1|2646:agi=25|2681:|"
	.. "2682:|2683:|2715:heal=31 mp5=5|2716:sta=16 armor=100|2717:crit=1 ap=26 rap=26|2721:sp=15 heal=15 spellCrit=1|"
	.. "7123:|7124:|7210:|7223:|7325:sp=9 heal=9|7326:heal=18|7328:ap=15 rap=15|7563:|7564:|7603:sp=30 heal=55|"
	.. "7613:sta=20 int=10 heal=22|7614:sta=20 spellHit=1 hit=1 heal=12 sp=12|7615:sta=20 str=10 agi=10|"
	.. "7616:sta=20 str=10 defense=7|7617:sta=20 agi=10 hit=1 spellHit=1|7618:sta=20 defense=7 sp=12 heal=12|"
	.. "7619:sta=20 str=10 sp=12 heal=12|7620:sta=20 int=10 heal=22|7621:sta=20 int=10 sp=12 heal=12|"
	.. "7622:sta=20 int=10 heal=22|7623:sta=20 int=10 sp=12 heal=12|7624:sta=20 agi=10 defense=7|"
	.. "7625:sta=20 agi=10 hit=1 spellHit=1|7626:sta=20 str=10 sp=12 heal=12|7627:sta=20 hit=1 spellHit=1 sp=12 heal=12|"
	.. "7628:sta=20 int=10 heal=22|7629:sta=20 defense=7 block=2|7630:sta=20 hit=1 spellHit=1 sp=12 heal=12|"
	.. "7631:sta=20 hit=1 spellHit=1 defense=7|7632:sta=20 str=10 agi=10|7633:sta=20 defense=7 blockValue=15|"
	.. "7634:sta=20 int=10 sp=12 heal=12|7635:sta=20 agi=10 str=10|7645:str=4 agi=4 sta=4 int=4 spi=4|7646:spHoly=20|"
	.. "7647:spArcane=20|7648:sp=10 heal=10|7649:|7655:sp=12 heal=12|7656:agi=9|7657:wdmg=10|7659:int=9|7660:spi=12|"
	.. "7661:int=6 spi=5|7662:sp=65 heal=65|7663:sta=12|7664:crit=1 spellCrit=1|7665:sp=16 heal=16|7667:agi=5|"
	.. "7882:heal=31 mp5=5|7883:sp=15 heal=15 spellCrit=1 crit=1|7884:crit=1 ap=26 rap=26 spellCrit=1|"
	.. "7885:sta=16 defense=7|7919:|7920:|7921:|7940:|7941:|7942:|7943:|7944:wdmg=10|8057:hit=3|8203:spi=4|8204:agi=4|"
	.. "8205:wdmg=6|8206:agi=10|8207:str=10|8208:heal=8 sp=3|8209:heal=16 sp=6|8210:|8211:sp=55 heal=55|"
	.. "8212:heal=100 sp=34|8213:spNature=20|8214:defense=9|8215:str=25|8216:|8217:|8218:sp=6 heal=6|8219:heal=11 sp=4|"
	.. "8220:|8481:armor=16 sta=2|8482:armor=16 sp=2 heal=2|8483:armor=16 ap=4|8484:armor=24 sta=3|"
	.. "8485:armor=24 sp=4 heal=4|8486:armor=24 ap=6|8487:armor=32 sta=4|8488:armor=32 ap=8|8489:armor=32 sp=5 heal=5|"
	.. "8490:armor=40 sta=5|8491:armor=40 ap=10|8492:armor=40 sp=6 heal=6|8691:ap=60|8692:sp=35 heal=35|8693:sta=30|"
	.. "8694:heal=66 sp=22|8695:|8719:defense=4 sta=10|8720:crit=2 spellCrit=2|8721:|8726:|8734:int=3|8737:|"
-- </verzauberungen>

-- Woerter in Verzauberungstexten -> Werte; mit % steht der Wert in Prozent. Nur fuer Nummern, die der Tabelle fehlen.
local ENCH_WORDS = {
	["stärke"] = "str", strength = "str", ["beweglichkeit"] = "agi", agility = "agi", ausdauer = "sta", stamina = "sta",
	intelligenz = "int", intellect = "int", willenskraft = "spi", spirit = "spi", ["alle werte"] = "str agi sta int spi",
	["all stats"] = "str agi sta int spi", ["rüstung"] = "armor", armor = "armor", mana = "mana", gp = "health", hp = "health",
	gesundheit = "health", health = "health", zaubermacht = "sp heal", ["spell power"] = "sp heal", zauberschaden = "sp",
	schadenszauber = "sp", ["spell damage"] = "sp", ["damage spells"] = "sp", heilzauber = "heal", heilung = "heal",
	heilkraft = "heal", ["healing spells"] = "heal", healing = "heal", ["healing power"] = "heal", angriffskraft = "ap rap",
	["attack power"] = "ap rap", distanzangriffskraft = "rap", ["ranged attack power"] = "rap", waffenschaden = "wdmg",
	["weapon damage"] = "wdmg", schaden = "wdmg", damage = "wdmg", verteidigung = "defense", defense = "defense",
	blockwert = "blockValue", ["block value"] = "blockValue", arkanschaden = "spArcane", ["arcane damage"] = "spArcane",
	feuerschaden = "spFire", ["fire damage"] = "spFire", frostschaden = "spFrost", ["frost damage"] = "spFrost",
	naturschaden = "spNature", ["nature damage"] = "spNature", schattenschaden = "spShadow", ["shadow damage"] = "spShadow",
	heiligschaden = "spHoly", ["holy damage"] = "spHoly", manaregeneration = "mp5", ["mana regen"] = "mp5",
	["treffer%"] = "hit spellHit", ["trefferchance%"] = "hit spellHit", ["hit%"] = "hit spellHit",
	["zaubertrefferchance%"] = "spellHit", ["spell hit%"] = "spellHit",
	["kritische trefferchance%"] = "crit spellCrit", ["kritische treffer%"] = "crit spellCrit",
	["kritischer trefferwert%"] = "crit spellCrit", ["critical rating%"] = "crit spellCrit",
	["critical strike%"] = "crit spellCrit", ["critical strike chance%"] = "crit spellCrit", ["crit%"] = "crit spellCrit",
	["kritische zaubertreffer%"] = "spellCrit", ["spell critical strike%"] = "spellCrit",
	["ausweichen%"] = "dodge", ["dodge%"] = "dodge", ["parieren%"] = "parry", ["parry%"] = "parry",
	["blockchance%"] = "block", ["blocken%"] = "block", ["block chance%"] = "block", ["blocking%"] = "block",
}

-- Werte aus dem Text einer Verzauberung ("Zaubermacht +5 und Rüstung +32", "+6 Spell Power"); {} ohne zaehlbaren Wert.
local function statsOfText(text)
	local out = {}
	local t = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("!", "")
	-- klein schreiben, aber nur ASCII und Umlaute: string.lower kann je nach Spracheinstellung UTF-8 zerlegen
	t = t:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end):gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü")
	t = t:gsub("^verzaubert: ", ""):gsub("^enchanted: ", "")
	t = t:match("%(([^%)]*%d[^%)]*)%)") or t -- "Zielfernrohr (+5 Schaden)"
	t = t:gsub("mana %a+ 5 se[kc]%.?", "manaregeneration"):gsub("(mana ?reg%a+ %d+) %a+ 5 se[kc]%.?", "%1")
	t = t:gsub("(%a)zauberschaden", "%1schaden")
	for _, both in ipairs({ "heilung und zauberschaden", "zauberschaden und %-?heilung", "healing and spell damage", "spell damage and healing" }) do
		t = t:gsub(both, "zaubermacht")
	end
	t = t:gsub("(%a+) spell damage", "%1 damage")
	t = t:gsub("%s+und%s+", "|"):gsub("%s+and%s+", "|"):gsub("%s*[/,&]%s*", "|")
	for part in t:gmatch("[^|]+") do
		local name, value, percent = part:match("^%s*([^%d%+]-)%s*%+?(%d+)%s*(%%?)%s*$")
		if not name or name == "" then value, percent, name = part:match("^%s*%+?(%d+)%s*(%%?)%s*([^%d%+]-)%s*$") end
		local keys = name and ENCH_WORDS[name .. percent]
		if keys then
			for k in keys:gmatch("%S+") do out[k] = (out[k] or 0) + tonumber(value) end
		end
	end
	return out
end

-- Distanzangriffskraft gewichten nur Jaeger, ihre Teile tragen aber "Angriffskraft", die fuer Nah- und Fernkampf gilt.
local function rangedToo(stats)
	if (stats.ap or 0) > (stats.rap or 0) then stats.rap = stats.ap end
	return stats
end

-- Die dauerhafte Verzauberung eines Links -> { id, stats, counts, read } | nil (keine); counts: hat sie einen zaehlbaren Wert?
-- read: aus dem Text gelesen, weil die Tabelle die Nummer nicht kennt (dafuer muss das Teil geladen sein).
local function enchantOf(link)
	local id = tonumber(link:match("item:%d+:(%d+)"))
	if not id or id == 0 then return nil end
	local body = ENCHANTS:match("|" .. id .. ":([^|]*)|")
	local stats = {}
	if body then
		for k, v in body:gmatch("(%w+)=([%d%.]+)") do stats[k] = tonumber(v) end
	else
		stats = statsOfText(Client.EnchantText(link) or "")
	end
	return { id = id, stats = rangedToo(stats), counts = next(stats) ~= nil, read = not body }
end

-- Hat der Link eigene Werte (Zufallsanhaengsel im 7. Feld oder Bonusnummern ab dem 13.)? Die kennt nur das Spiel.
local function ownStats(link)
	local n = 0
	for field in ((link:match("item:([%-%d:]+)") or "") .. ":"):gmatch("([^:]*):") do
		n = n + 1
		if (n == 7 or n == 13) and (tonumber(field) or 0) ~= 0 then return true end
		if n >= 13 then return false end
	end
	return false
end

-- Hiebtempo in Sekunden, wenn die Datenbank keins nennt: Fernkampf, Zweihand, Einhand.
local function speedOf(info)
	if info.speed and info.speed > 0 then return info.speed / 1000 end
	return (RANGED_INV[info.inv] and 2.8) or (info.inv == 17 and 3.3) or 2.6
end

-- Die Werte eines Teils ohne Verzauberung plus die einer Verzauberung.
local function withEnchant(info, ench)
	if not (ench and ench.counts) then return info.base end
	local out = {}
	for k, v in pairs(info.base) do out[k] = v end
	for k, v in pairs(ench.stats) do
		if k == "wdmg" then k, v = "dps", v / speedOf(info) end
		out[k] = (out[k] or 0) + v
	end
	return out
end

local waiting = false -- eine Antwort wartet auf Gegenstandsdaten: beim Eintreffen wird OnChanged gemeldet

-- -> info | nil (kein Ausruestungsstueck), pending
-- info = { id, link, inv, req, quality, class, subclass, allow, unique, speed, base, ench, stats }
-- base = Werte ohne Verzauberung, ench = enchantOf, stats = beides zusammen
local function buildInfo(link)
	local id = itemID(link)
	if not id then return nil end
	local equipLoc, class, subclass = Client.ItemInstant(link)
	local rec = Client.Record(id)
	local inv = (rec and rec.inv) or EQUIP_LOC[equipLoc or ""]
	if not (inv and SLOTS_OF[inv]) then return nil end
	local name, quality, minLevel = Client.ItemInfo(link)
	local ench = enchantOf(link)
	if not name and (not rec or ownStats(link) or (ench and ench.read)) then
		-- noch nicht im Speicher: laden lassen und spaeter nochmal fragen (die Datenbank kennt kein Anhaengsel)
		Client.RequestLoad(id)
		return nil, true
	end
	local cstats = clientStats(link)
	local stats = {}
	if cstats then
		for k, v in pairs(cstats) do stats[k] = v end
		if rec then
			for k, v in pairs(rec.stats) do
				if not BASE_STATS[k] and stats[k] == nil then stats[k] = v end
			end
		end
	elseif rec then
		for k, v in pairs(rec.stats) do stats[k] = v end
	end
	local info = {
		id = id, link = link, inv = inv, quality = (rec and rec.quality) or quality,
		req = minLevel or (rec and rec.req) or 0,
		class = (rec and rec.class) or class, subclass = (rec and rec.subclass) or subclass,
		allow = rec and tonumber(rec.allow) or 0, unique = rec and rec.unique or false,
		speed = rec and tonumber(rec.speed) or nil, base = rangedToo(stats), ench = ench,
	}
	info.stats = withEnchant(info, info.ench)
	return info
end

local CACHE_CAP = 400
local infoCache, infoCount = {}, 0

local function itemInfo(link)
	local hit = infoCache[link]
	if hit ~= nil then return hit or nil end
	local info, pending = buildInfo(link)
	if pending then
		waiting = true
		return nil, true
	end
	if infoCount >= CACHE_CAP then
		infoCache, infoCount = {}, 0
	end
	infoCache[link] = info or false
	infoCount = infoCount + 1
	return info
end

---------------------------------------------------------------------------
-- Gewichte (aus Polestar 0.4.5.2: Gear.lua WeightsFor und Verwandtes)
---------------------------------------------------------------------------

-- Nahkampf-DPS fuer Spezialisierungen, deren Gewichte sie weglassen: alle Zauberer und Druiden. Feral gewichtet
-- Waffen-DPS wie die anderen Nahkaempfer, 14 Angriffskraft je DPS.
local MELEE_DPS = 0.01
local AP_PER_DPS = 14
local withMelee = setmetatable({}, { __mode = "k" })

local function withMeleeDps(w, class, key)
	if not w or w.dps ~= nil then return w end
	local c = withMelee[w]
	if not c then
		c = {}
		for k, v in pairs(w) do c[k] = v end
		c.dps = (class == "DRUID" and (key == "feral" or key == "feral_tank") and w.ap) and AP_PER_DPS * w.ap or MELEE_DPS
		withMelee[w] = c
	end
	return c
end

-- Die Formelgewichte (Leben, Mana) auf dem Band der Stufe: Leben aus Ausdauer, Mana aus Intelligenz.
local withFormula = setmetatable({}, { __mode = "k" })

local function withFormulaStats(w, class, level)
	if not w then return w end
	local byLevel = withFormula[w]
	if not byLevel then
		byLevel = {}
		withFormula[w] = byLevel
	end
	local c = byLevel[level]
	if c then return c end
	c = {}
	for k, v in pairs(w) do c[k] = v end
	if (c.sta or 0) > 0 then c.health = c.sta / Gear.HEALTH_PER_STA end
	local perCrit = Gear.IntPerSpellCrit(class, level)
	if perCrit and (c.int or 0) > 0 then c.mana = math.max(0, c.int - (c.spellCrit or 0) / perCrit) / Gear.MANA_PER_INT end
	byLevel[level] = c
	return c
end

-- Raidgewichte.lua fehlt nach einem Update, bis WoW einmal ganz neu gestartet ist
local BANDS = { questing = Gear.QUESTING_BANDS, healing = Gear.HEALING_BANDS, dungeon = Gear.WEIGHT_BANDS,
	raid = priv.Raidgewichte and priv.Raidgewichte.BANDS }

local function bandsFor(class, key, mode)
	local bands = BANDS[mode] and BANDS[mode][class] and BANDS[mode][class][key]
	return bands or mode ~= "dungeon" and bandsFor(class, key, "dungeon") or nil
end

-- Die Gewichte einer Spezialisierung auf Stufe und Modus (dungeon ab Werk, questing, healing, raid): das erste Band,
-- dessen upTo die Stufe deckt (nach dem Ende das letzte), sonst die Tabelle von Hand; mit Formelgewichten und
-- einem Nahkampf-DPS-Gewicht, wo die Spezialisierung keins hat. -> Gewichte, Band { source, note, upTo }
local function weightsFor(class, key, level, mode)
	level = tonumber(level) or 60
	if not mode or (mode == "raid" and level < priv.Raidgewichte.LEVEL) then mode = "dungeon" end
	local authored = WEIGHTS[class] and WEIGHTS[class][key]
	local bands = bandsFor(class, key, mode)
	if bands then
		local pick = bands[#bands]
		for i = 1, #bands do
			if level <= bands[i].upTo then
				pick = bands[i]
				break
			end
		end
		return withMeleeDps(withFormulaStats(pick.weights, class, level), class, key), pick
	end
	local w = authored
	return withMeleeDps(withFormulaStats(w, class, level), class, key), w and { source = "polestar", upTo = 60 } or nil
end

-- Der Modus der Gewichte: wofuer die aktive Skillung da ist (Skillung.lua). Ohne skills: eine fremde Klasse.
local function modeOf(class, level, skills)
	local S = priv.Skillung -- fehlt nach einem Update, bis WoW einmal ganz neu gestartet ist
	return S and S.purpose(class, CLASSES[class].canHeal, level, skills, skills and skills.active) or "dungeon"
end

-- Spielerdaten und Spezialisierung, einmal gelesen und bei Talent- und Stufenereignissen verworfen.
local specCache

local function player()
	local class, classID = Client.PlayerClass()
	return class, classID, Client.PlayerLevel()
end

local function currentSpec(class, classID, level)
	local c = specCache
	if c and c.class == class and (not c.pending or now() - c.at < 3) then return c.key end
	local key, read, pending = detectSpec(class, classID, level)
	local S = priv.Skillung
	specCache = { class = class, key = key, read = read, pending = pending, at = now(),
		skills = S and S.read(key, function(config) return specIn(CLASSES[class], config) end) }
	return key
end

---------------------------------------------------------------------------
-- Wertung (aus Polestar 0.4.5.2: Gear.lua scoreWith, usability, compare)
---------------------------------------------------------------------------

local SCHOOLS = { spArcane = true, spFire = true, spFrost = true, spHoly = true, spNature = true, spShadow = true }

-- Der Schaden einer Spezialisierung verteilt sich auf ihre Zauberschulen: Bonusschaden mehrerer Schulen zaehlt
-- hoechstens wie der groesste einzelne Bonus zum Zaubermachtgewicht (+34 Feuer und +34 Schatten ist nicht mehr als +34).
local function schoolCap(w, top)
	local wTop = w.sp or 0
	for k in pairs(SCHOOLS) do
		local x = w[k] or 0
		if x > wTop then wTop = x end
	end
	return wTop * top
end

-- stats: andere Werte als die eigenen (mit fremder Verzauberung, ein einzelner Wert fuer den Rechenweg).
local function scoreWith(info, w, asOffhand, stats)
	local s, school, top = 0, 0, 0
	for k, v in pairs(stats or info.stats) do
		if k == "dps" then
			if RANGED_INV[info.inv] then
				s = s + (w.rdps or 0) * v
			elseif MELEE_INV[info.inv] then
				s = s + (asOffhand and (w.ohDps or (w.dps or 0) * OFFHAND_DPS) or (w.dps or 0)) * v
			end
		elseif SCHOOLS[k] then
			school = school + (w[k] or 0) * v
			if v > top then top = v end
		else
			s = s + (w[k] or 0) * v
		end
	end
	if school > 0 then
		local cap = schoolCap(w, top)
		if school > cap then school = cap end
	end
	return s + school
end

local function hasBit(mask, b)
	return floor(mask / b) % 2 == 1
end

local function canDualWield(class, level)
	local prof = PROFICIENCY[class]
	if prof and prof.dualWield and level >= prof.dualWield then return true end
	return Client.KnowsSpell(DUAL_WIELD_SPELL)
end

-- Ein Schutzkrieger in der Gruppe behaelt den Schild, auch wenn er Beidhaendig kann (#5928 bei Polestar).
local function wantsDualWield(class, level, specKey, mode)
	if not canDualWield(class, level) then return false end
	if class == "WARRIOR" and specKey == "protection" and mode ~= "questing" then return false end
	return true
end

-- -> tragbar, Grund, Mindeststufe (die Stufe, ab der er getragen werden kann)
local function usability(info, class, level)
	local prof, meta = PROFICIENCY[class], CLASSES[class]
	local minLevel = info.req or 0
	if not (prof and meta) then return true, nil, minLevel end
	if info.allow and info.allow > 0 and not hasBit(info.allow, meta.bit) then return false, "class", minLevel end
	local sub = info.subclass
	if info.class == 4 and sub and not ANY_ARMOR_INV[info.inv] then
		if sub >= 1 and sub <= 4 then
			if sub > prof.armor then
				if not (prof.armorAt40 and sub <= prof.armorAt40) then return false, "armor", minLevel end
				if minLevel < 40 then minLevel = 40 end
			end
		elseif sub == 6 then
			if not prof.shield then return false, "armor", minLevel end
		elseif sub == 7 or sub == 8 or sub == 9 then
			if prof.relic ~= sub then return false, "armor", minLevel end
		end
	elseif info.class == 2 and sub then
		if sub == 20 then return false, "weapon", minLevel end
		if sub == 14 then return false, nil, minLevel end
		if not prof.weapons[sub] then return false, "weapon", minLevel end
		if info.inv == 22 and not canDualWield(class, level) then return false, "dualwield", minLevel end
	end
	return true, nil, minLevel
end

-- Was gerade getragen wird: Link und Info je Platz (false, wenn leer); pending, wenn ein getragenes Stueck noch laedt.
local function wornItems()
	local link, info, pending = {}, {}, false
	for i = 1, #EQUIPPED_SLOTS do
		local slot = EQUIPPED_SLOTS[i]
		local l = Client.InventoryLink(slot)
		local inf, pend
		if l then inf, pend = itemInfo(l) end
		if pend then pending = true end
		link[slot], info[slot] = l or false, inf or false
	end
	return link, info, pending
end

-- Links alles Getragenen in einer Zeichenkette: aendert sie sich ohne Platzwechsel, wurde etwas verzaubert.
local function wornMark()
	local out = {}
	for i = 1, #EQUIPPED_SLOTS do out[i] = Client.InventoryLink(EQUIPPED_SLOTS[i]) or "-" end
	return table.concat(out, " ")
end

-- Trefferchance.lua fehlt nach einem Update, bis WoW einmal ganz neu gestartet ist: solange ohne Grenze
local HIT = priv.Trefferchance or { start = function() end, correct = function() return 0 end }

-- Gewichte (Linie, Modus) und die Wertung des Getragenen damit -> { w, spec, mode, score = { [platz] = punkte }, hit }
local function setOf(c, w, spec, mode, eqInfo)
	local score = {}
	for i = 1, #EQUIPPED_SLOTS do
		local slot = EQUIPPED_SLOTS[i]
		score[slot] = eqInfo[slot] and scoreWith(eqInfo[slot], w, slot == OFF) or 0
	end
	return { w = w, spec = spec, mode = mode, score = score, hit = HIT.start(c.class, spec, c.level, mode, eqInfo) }
end

-- t = { Punkte, Angaben des besten, Punkte, Angaben des zweitbesten }
local function keepBest(t, info, s)
	if t[1] == nil or s > t[1] then
		t[3], t[4] = t[1], t[2]
		t[1], t[2] = s, info
	elseif t[3] == nil or s > t[3] then
		t[3], t[4] = s, info
	end
end

-- Bestes Einhand-Hauptstueck und beste Nebenhandwaffe in den Taschen (jetzt tragbar), um sie einem Einhandstueck
-- zuzugesellen, wenn ein Zweihaender getragen wird.
local function bagPartners(w, class, level, specKey, mode)
	local main, off = {}, {}
	local dw = wantsDualWield(class, level, specKey, mode)
	for b = 0, 4 do
		for s = 1, Client.BagSlots(b) do
			local link = Client.BagLink(b, s)
			local info = link and itemInfo(link)
			if info then
				local ok, _, minLevel = usability(info, class, level)
				local inv = info.inv
				if ok and minLevel <= level then
					if inv == 13 or inv == 21 then keepBest(main, info, scoreWith(info, w, false)) end
					if (OFFHAND_INV[inv] and (inv ~= 22 or dw)) or (inv == 13 and dw) then
						keepBest(off, info, scoreWith(info, w, true))
					end
				end
			end
		end
	end
	return main, off
end

-- -> Punkte, Werte (0, nil ohne passendes Teil)
local function bagBest(t, exceptLink)
	local points, info = t[1], t[2]
	if info and info.link == exceptLink then points, info = t[3], t[4] end
	return points or 0, info and info.stats
end

-- Alles zum aktuellen Charakter, was Wertung und Vergleich brauchen. -> Tabelle | nil
local function context()
	local class, classID, level = player()
	if not (class and CLASSES[class]) then return nil end
	local key = currentSpec(class, classID, level)
	if not key then return nil end
	local skills = specCache.skills
	local mode = modeOf(class, level, skills)
	local w, pick = weightsFor(class, key, level, mode)
	if not w then return nil end
	return { class = class, classID = classID, level = level, spec = key, mode = mode, skills = skills,
		w = w, pick = pick }
end

-- Teile, die dieselben Verzauberungen nehmen: Robe wie Brust, die Einhandwaffen untereinander. Zielfernrohre passen nur auf
-- Bogen, Gewehr und Armbrust, eine Waffenverzauberung auch auf eine Zweihandwaffe (umgekehrt nicht sicher).
local ENCH_KIND = { [20] = 5, [13] = "hand", [21] = "hand", [22] = "hand", [17] = "both", [15] = "ranged", [25] = "ranged", [26] = "ranged" }
local SCOPED = { [2] = true, [3] = true, [18] = true }

-- Kann das neue Teil die Verzauberung des getragenen tragen?
local function takes(worn, info)
	local a, b = ENCH_KIND[worn.inv] or worn.inv, ENCH_KIND[info.inv] or info.inv
	if a == "ranged" and b == "ranged" then return SCOPED[worn.subclass] and SCOPED[info.subclass] or false end
	return a == b or (a == "hand" and b == "both")
end

-- Die Werte, mit denen das neue Teil auf dem Platz zaehlt: seine eigenen oder, wenn `plan` gilt und es mehr bringt, die mit der
-- Verzauberung des Teils, das es ersetzt. -> Punkte, Werte, geliehen?
local function planned(info, w, off, worn, plan)
	local s = scoreWith(info, w, off)
	if plan and worn and worn.ench and worn.ench.counts and takes(worn, info) then
		local stats = withEnchant(info, worn.ench)
		local t = scoreWith(info, w, off, stats)
		if t > s then return t, stats, true end
	end
	return s, info.stats, false
end

-- Vergleich eines Gegenstands mit dem Getragenen, wie compare() in 0.4.5.2: Ringe und Schmuck ersetzen den
-- schwaecheren (ein einzigartiger nur seine eigene Kopie), ein Zweihaender wiegt gegen Haupt- plus Nebenhand,
-- ein Einhandstueck gegen einen getragenen Zweihaender mit dem besten passenden Stueck aus den Taschen,
-- Beidhaendige probieren ein Einhandstueck auch in der Nebenhand.
-- st = { c = context(), link, info } (wornItems), set = setOf(...); plan: siehe planned; only: nur dieser Platz.
-- -> { delta, old, new, pct, empty, slot, equipped, capped, cap } | nil. capped steckt in new und delta: Um so viel
-- zaehlt der Wechsel anders, weil Trefferchance eine Grenze hat (cap, siehe Trefferchance.lua).
local function measure(key, info, st, set, plan, only)
	local c, w = st.c, set.w
	local eqLink, eqInfo, eqScore = st.link, st.info, set.score
	local inv = info.inv
	local slots = SLOTS_OF[inv]
	for i = 1, #slots do
		local slot = slots[i]
		local worn = eqLink[slot]
		if worn and (worn == key or (key:match("^item:%d+$") and eqInfo[slot] and eqInfo[slot].id == info.id)) then
			return { delta = 0, old = eqScore[slot], new = eqScore[slot], empty = false, slot = slot, equipped = true }
		end
	end
	local best
	-- Das Teil kommt auf slot; es gehen die auf gone (sonst das auf slot) und also. partners: Die andere Hand wird
	-- frei, das beste Gegenstueck aus den Taschen kommt dazu.
	local function option(slot, gone, also, partners)
		if only and slot ~= only then return end
		gone = gone or slot
		local own, stats = planned(info, w, slot == OFF, eqInfo[slot], plan)
		local more, moreStats = bagBest(partners or {}, key)
		local capped, cap = HIT.correct(set.hit, w, { gone, also }, { stats, moreStats })
		local old, new = eqScore[gone] + (also and eqScore[also] or 0), own + more + capped
		if best == nil or new - old > best.delta then
			best = { delta = new - old, old = old, new = new, slot = slot, capped = capped, cap = cap,
				empty = not (eqLink[gone] or also and eqLink[also]) }
		end
	end
	if inv == 11 or inv == 12 then
		local a, b = slots[1], slots[2]
		local ia, ib = eqInfo[a], eqInfo[b]
		if only then
			option(only)
		elseif info.unique and ia and ia.id == info.id then
			option(a)
		elseif info.unique and ib and ib.id == info.id then
			option(b)
		else
			-- der schwaechere geht; ein leerer Platz ist der schwaechste
			option((not eqLink[a] and a) or (not eqLink[b] and b) or (eqScore[b] < eqScore[a] and b or a))
		end
	elseif inv == 17 then
		option(MAIN, MAIN, OFF)
	elseif inv == 13 or inv == 21 or OFFHAND_INV[inv] then
		local main = eqInfo[MAIN]
		local twoHander = main and main.inv == 17
		local dual = wantsDualWield(c.class, c.level, set.spec, set.mode)
		if twoHander and not set.partners then
			set.partners = { bagPartners(w, c.class, c.level, set.spec, set.mode) }
		end
		if inv == 13 or inv == 21 then option(MAIN, MAIN, nil, twoHander and set.partners[2]) end
		if (OFFHAND_INV[inv] and (inv ~= 22 or dual)) or (inv == 13 and dual) then
			if twoHander then option(OFF, MAIN, nil, set.partners[1]) else option(OFF) end
		end
	else
		option(slots[1])
	end
	if best and best.old > 0 and not best.empty then best.pct = best.delta / best.old * 100 end
	return best
end

-- Der Vergleich fuer die Schnittstelle: das Teil, wie es ist, gegen das Getragene, wie es ist.
-- -> { delta, old, pct, empty, slot, equipped, minLevel } | nil (jetzt nicht tragbar, kein Ausruestungsstueck), pending
local function compare(link)
	local key = itemKey(link)
	if not key then return nil end
	local c = context()
	if not c then return nil end
	local info, pending = itemInfo(key)
	if pending then return nil, true end
	if not info then return nil end
	local usable, _, minLevel = usability(info, c.class, c.level)
	if not usable then return nil end
	local st, wait = { c = c }, nil
	st.link, st.info, wait = wornItems()
	if wait then return nil, true end
	local r = measure(key, info, st, setOf(c, c.w, c.spec, c.mode, st.info))
	if not r then return nil end
	r.minLevel = minLevel
	-- Ein Gegenstand fuer eine hoehere Stufe laesst sich jetzt nicht tragen: kein Gewinn (Polestar rechnet "ab Stufe N" selbst).
	if minLevel > c.level and not r.equipped then return nil end
	return r
end

-- Der kleinste Gewinn, der als einer gilt: in Punkten (Polestars FLB_GAIN, Gewinne stehen mit einer Nachkommastelle) und gegen
-- ein getragenes Teil in Prozent. Die Gewichte haben zwei gueltige Stellen, darunter ist es kein Unterschied mehr.
local MIN_GAIN, MIN_PCT = 0.05, 3

local function isBetter(r)
	return not r.equipped and r.delta >= MIN_GAIN and not (r.pct and r.pct < MIN_PCT)
end

---------------------------------------------------------------------------
-- Namen nach aussen: Polestar-Wertschluessel -> kurze Namen der Schnittstelle (Umkehr von NAMES in Polestars FLB.lua)
---------------------------------------------------------------------------

local TO_API = {
	str = "str", agi = "agi", sta = "sta", int = "int", spi = "spi", armor = "armor", ap = "atkpwr", rap = "rgdatkpwr",
	spArcane = "arcsplpwr", spFire = "firsplpwr", spFrost = "frosplpwr", spHoly = "holsplpwr", spNature = "natsplpwr",
	spShadow = "shasplpwr", mp5 = "manargn", hp5 = "healthrgn", dps = "dps", ohDps = "ohDps", rdps = "rangedDps",
	defense = "defrtng", dodge = "dodgePct", parry = "parryPct", block = "blockPct", blockValue = "block",
	sp = "spldmg", heal = "splheal",
}

-- Spezialisierungen, deren Kritisch und Treffer die der Zauber sind (Polestars FLB.lua SPELLS).
local SPELL_SPECS = {
	PALADIN = { holy = true },
	PRIEST = { discipline = true, holy = true, shadow = true },
	SHAMAN = { elemental = true, restoration = true },
	MAGE = { arcane = true, fire = true, frost = true },
	WARLOCK = { affliction = true, demonology = true, destruction = true },
	DRUID = { balance = true, restoration = true },
}

-- Namen der Schnittstelle, die Polestar's Spezialisierung anders schreibt: Baer ist Feral_tank, Nahkampf-Survival Survival.
local SPEC_ALIAS = { bear = "feral_tank", survivalmelee = "survival" }

local function toApiWeights(w, class, spec)
	local out = {}
	for k, v in pairs(w) do
		local name = TO_API[k]
		if name and type(v) == "number" and v ~= 0 then out[name] = v end
	end
	local spells = SPELL_SPECS[class] and SPELL_SPECS[class][spec] or false
	local crit = spells and (w.spellCrit or w.crit) or (w.crit or w.spellCrit)
	local hit = spells and (w.spellHit or w.hit) or (w.hit or w.spellHit)
	if crit and crit ~= 0 then out.critPct = crit end
	if hit and hit ~= 0 then out.hitPct = hit end
	if w.expertise and w.expertise ~= 0 then out.exprtng = w.expertise / 10 end -- je Punkt Wertung; Polestar zaehlt je 1 % (10 Punkte)
	return out
end

---------------------------------------------------------------------------
-- Die Schnittstelle
---------------------------------------------------------------------------

local API = { version = 2, isStandIn = true, standInFor = "ForeverLevelingBiS", derivedFrom = "Polestar 0.4.5.2 (GPL-3.0)" }

local listeners = {}
local queued = false

-- Alle Zuhoerer rufen, hoechstens einmal je Frame, wie es das echte Addon meldet: Antworten koennen sich geaendert haben.
local function fire()
	if queued then return end
	queued = true
	local function run()
		queued = false
		for i = 1, #listeners do pcall(listeners[i]) end
	end
	if C_Timer and type(C_Timer.After) == "function" and pcall(C_Timer.After, 0, run) then return end
	run()
end

-- Fehler werden verschluckt: der Aufrufer bekommt dann nichts (nil) statt eines Fehlers.
local function unwrap(ok, a, b, c)
	if ok then return a, b, c end
	return nil
end

function API.OnChanged(func)
	if type(func) ~= "function" then return end
	for i = 1, #listeners do
		if listeners[i] == func then return end
	end
	listeners[#listeners + 1] = func
end

-- -> Spezialisierung, Waffenaufstellung (immer nil), Klassendatei
function API.GetSpec()
	return unwrap(pcall(function()
		local class, classID, level = player()
		if not (class and CLASSES[class]) then return nil end
		local key = currentSpec(class, classID, level)
		if not key then return nil end
		if key == "feral_tank" then key = "bear" end
		return key, nil, class
	end))
end

-- -> { kurzer Name = Gewicht }, info { source, profile, fromLevel, toLevel }
function API.GetWeights(classFile, spec, level, setup)
	return unwrap(pcall(function()
		if type(classFile) ~= "string" or not CLASSES[classFile] then return nil end
		local pClass, pClassID, pLevel = player()
		if type(spec) ~= "string" then
			spec = (pClass == classFile and currentSpec(pClass, pClassID, pLevel)) or CLASSES[classFile].default
			if spec == "feral_tank" then spec = "bear" end
		end
		local key = SPEC_ALIAS[spec] or spec
		local own = pClass == classFile and context()
		level = tonumber(level) or pLevel
		local w, pick = weightsFor(classFile, key, level, own and own.mode or modeOf(classFile, level))
		if not w then return nil end
		local out = toApiWeights(w, classFile, key)
		if next(out) == nil then return nil end
		return out, { source = (pick and pick.label) or "Polestar 0.4.5.2", profile = false, toLevel = pick and pick.upTo or nil }
	end))
end

-- -> Wertung | nil (kein Ausruestungsstueck), true solange der Gegenstand laedt. Was man nicht traegt, zaehlt mit der
-- Grenze der Trefferchance: Polestar sucht zu einem Gewinn die zwei Wertungen, deren Unterschied er ist.
function API.ScoreItem(link, offHand)
	return unwrap(pcall(function()
		local key = itemKey(link)
		if not key then return nil end
		local c = context()
		if not c then return nil end
		local info, pending = itemInfo(key)
		if pending then return nil, true end
		if not info then return nil end
		local r = compare(link)
		return scoreWith(info, c.w, offHand and true or false) + (r and r.capped or 0)
	end))
end

-- -> Gewinn in Wertungspunkten (0 fuer einen getragenen Gegenstand) | nil (jetzt nicht tragbar, kein Ausruestungsstueck),
-- true solange der Gegenstand oder das Getragene laedt
function API.GetGain(link)
	return unwrap(pcall(function()
		local r, pending = compare(link)
		if pending then return nil, true end
		if not r then return nil end
		return r.delta
	end))
end

-- Ob der Gegenstand einen Pfeil in der Tasche verdient (isBetter).
function API.IsUpgrade(link)
	local ok, r = pcall(compare, link)
	return ok and r and isBetter(r) or false
end

---------------------------------------------------------------------------
-- Fuer das Ausruestungsfenster (priv.Bewertung; fehlt, wenn das echte ForeverLevelingBiS da ist)
---------------------------------------------------------------------------

local B = { MIN_PCT = MIN_PCT, Changed = fire, HitText = HIT.text } -- Changed: neuer Zweck; HitText: Satz zu capped
priv.Bewertung = B

-- Womit das zweite Urteil rechnet -> Talentlinie, Modus
local function secondOf(c) return priv.Skillung.second(c, CLASSES[c.class].canHeal) end

-- Wonach gerechnet wird, in einem Wort: Linie und Zweck, beide auch vom zweiten Urteil. Ein anderes heisst: Alle
-- Ergebnisse von vorher gelten nicht mehr.
local function lineOf(c)
	local spec, mode = secondOf(c)
	return c.spec .. " " .. c.mode .. ", " .. spec .. " " .. mode
end

function B.Line()
	return unwrap(pcall(function()
		local c = context()
		return c and lineOf(c) or nil
	end))
end

-- Der Stand fuer viele Vergleiche hintereinander: { c, line, group, groups, link, info, main, second, other, guessed }
-- | nil, true solange etwas laedt. main = Gewichte der aktiven Skillung (Nummer group von groups), second = die fuer
-- das zweite Urteil, other = der Stand aus dessen Sicht, guessed: ohne gelesene Talente, mit der ueblichen Linie
function B.State()
	return unwrap(pcall(function()
		local c = context()
		if not c then return nil end
		local st, wait = { c = c, line = lineOf(c), guessed = not specCache.read }, nil
		st.group, st.groups = c.skills.active, c.skills.count
		st.link, st.info, wait = wornItems()
		if wait then
			waiting = true
			return nil, true
		end
		st.main = setOf(c, c.w, c.spec, c.mode, st.info)
		local spec, mode = secondOf(c)
		st.second = setOf(c, (weightsFor(c.class, spec, c.level, mode)), spec, mode, st.info)
		st.other = priv.Skillung.other(st)
		return st
	end))
end

-- Schmuck oder Relikt, das nur ueber einen Effekt wirkt (Benutzen, Chance) oder gegen ein solches antritt: Der Effekt
-- laesst sich nicht in Punkte fassen, also auch nicht vergleichen. Auf dem leeren Platz gilt das nur fuer Schmuck.
local function onlyEffect(r, inv)
	if r.equipped or (inv ~= 12 and inv ~= 28) then return false end
	if r.empty then return inv == 12 and r.new == 0 end
	return r.old == 0 or r.new == 0
end

-- Vergleich mit dem Stand. plan: Das Teil zaehlt, als truege es die Verzauberung des getragenen; ahead: so viele Stufen ueber der
-- eigenen sind erlaubt; only: nur dieser Platz. -> wie measure, dazu { minLevel, better, effect } |
-- nil (nicht tragbar), true solange es laedt. effect: siehe onlyEffect.
function B.Compare(st, link, plan, ahead, only)
	return unwrap(pcall(function()
		local key = itemKey(link)
		if not (st and key) then return nil end
		local info, pending = itemInfo(key)
		if pending then return nil, true end
		if not info then return nil end
		local usable, _, minLevel = usability(info, st.c.class, st.c.level)
		if not usable or minLevel > st.c.level + (ahead or 0) then return nil end
		local r = measure(key, info, st, st.main, plan, only)
		if not r then return nil end
		-- Ein Relikt ist auch ohne Werte besser als ein leerer Platz. Schmuck nicht: Was dort ohne Werte in der Tasche
		-- liegt, ist oft nur ein Reisegeraet oder gehoert zu einer Quest.
		r.minLevel, r.better = minLevel, isBetter(r) or (r.empty and info.inv == 28)
		r.effect = onlyEffect(r, info.inv)
		return r
	end))
end

-- Derselbe Vergleich mit den Gewichten des zweiten Urteils (st.second) -> Prozent | nil
function B.Second(st, link, plan, slot)
	return unwrap(pcall(function()
		local key = itemKey(link)
		local info = st and key and itemInfo(key)
		local r = info and measure(key, info, st, st.second, plan, slot)
		return r and r.pct or nil
	end))
end

-- Kennzeichen des Getragenen: Ein anderer Wert heisst, dass ein Teil oder eine Verzauberung neu ist (die Talentlinie prueft B.Line).
function B.Mark() return wornMark() end

-- Der Rechenweg eines Teils auf seinem Platz -> { parts = { { key, value, points }, ... }, sum, ench, borrowed } | nil;
-- groesster Beitrag zuerst. ench = Verzauberung, die mitzaehlt oder nicht zaehlen kann ({ id, counts }), borrowed: die des
-- getragenen Teils (plan).
function B.Explain(st, link, slot, plan)
	return unwrap(pcall(function()
		local key = itemKey(link)
		local info = st and key and itemInfo(key)
		if not info then return nil end
		local w, off = st.main.w, slot == OFF
		local worn = st.info[slot]
		local sum, stats, borrowed = planned(info, w, off, worn, plan)
		local out = { parts = {}, sum = sum, borrowed = borrowed, ench = borrowed and worn.ench or info.ench }
		for k, v in pairs(stats) do
			local points = scoreWith(info, w, off, { [k] = v })
			if points >= MIN_GAIN then out.parts[#out.parts + 1] = { key = k, value = v, points = points } end
		end
		sort(out.parts, function(a, b)
			if a.points ~= b.points then return a.points > b.points end
			return a.key < b.key
		end)
		return out
	end))
end

---------------------------------------------------------------------------
-- Ereignisse: Antworten verwerfen und OnChanged melden
---------------------------------------------------------------------------

local lastMark

-- Nach einem Talentereignis wird noch zweimal nachgelesen: Beim Wechsel der Skillung liefert der Client die Talente der
-- anderen vielleicht erst danach, und die zuerst gelesene Linie bliebe sonst stehen. An den Linien haengt der Zweck.
local LOOK = { 1.5, 5 }
local looks = 0

local function look()
	local old = specCache -- was zuletzt gemeldet war; context() laese hier vielleicht schon das Neue
	specCache = nil
	local c = old and context()
	if not c then return end
	if c.spec ~= old.key or c.mode ~= modeOf(c.class, c.level, old.skills) then fire() end
end

local function lookLater()
	looks = looks + 1
	local mine = looks
	for _, s in ipairs(LOOK) do
		pcall(function() C_Timer.After(s, function() if looks == mine then pcall(look) end end) end)
	end
end

local function onEvent(_, event)
	if event == "UNIT_INVENTORY_CHANGED" then
		-- kommt auch fuer Haltbarkeit und Munition; nur eine neue Verzauberung am selben Platz hat kein eigenes Ereignis
		local mark = wornMark()
		if mark == lastMark then return end
		lastMark = mark
		fire()
		return
	end
	if event == "GET_ITEM_INFO_RECEIVED" then
		-- nur melden, wenn eine Antwort auf Gegenstandsdaten wartete (sonst jagt jede Ladung eine Neuberechnung)
		if not waiting then return end
		waiting = false
		fire()
		return
	end
	if event == "PLAYER_EQUIPMENT_CHANGED" then
		lastMark = wornMark()
	else
		specCache = nil
		lookLater()
	end
	fire()
end

if type(CreateFrame) == "function" then
	local ok, frame = pcall(CreateFrame, "Frame")
	if ok and type(frame) == "table" and frame.RegisterEvent and frame.SetScript then
		for _, ev in ipairs({
			"PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED",
			"ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE",
		}) do
			pcall(frame.RegisterEvent, frame, ev)
		end
		pcall(frame.RegisterUnitEvent, frame, "UNIT_INVENTORY_CHANGED", "player")
		pcall(frame.SetScript, frame, "OnEvent", onEvent)
	end
end

_G.ForeverLevelingBiS_API = API

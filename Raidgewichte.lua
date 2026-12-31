-- Raidgewichte.lua (ab 1.45.0): was ein Wert im Raid zaehlt, je Klasse und Talentlinie auf Stufe 60, und wie viel
-- Trefferchance die Talente einer Linie geben. Erzeugt von tools/raidgewichte.py, nicht von Hand aendern.
--
-- Quelle: PoleSim (https://polesim.petllama.com), abgeleitet von wowsims (MIT, Copyright (c) 2024 wowsims team);
-- Zahlen unveraendert. PoleSim rechnet einen Kampf gegen einen Boss der Stufe 63 ueber 150 Sekunden, mit den ueblichen
-- Staerkungen eines Raids.
-- Ausgang: priv.Raidgewichte = { LEVEL, BANDS (Form wie WEIGHT_BANDS in Bewertung.lua), TALENT_HIT }.
-- Grenze: Das Tempo der Waffen fehlt, die Wertung kennt es nicht; so ist es auch bei Dungeon und solo.
-- Lizenz: GPLv3, siehe LICENSE; Hinweise zu PoleSim und wowsims in THIRD-PARTY-NOTICES.md.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end

local LEVEL = 60 -- darunter gibt es keine
local LABEL = "PoleSim WoW: Forever raid"

local function band(source, weights)
	return { {
		upTo = LEVEL, includesTalents = true, source = "polesim:forever/" .. source, label = LABEL,
		weights = weights,
	} }
end

priv.Raidgewichte = {
	LEVEL = LEVEL,
	BANDS = {
		DRUID = {
			balance = band("druid_balance_raid_dps", {
				health = 0.013, int = 0.1, mana = 0.003, mp5 = 0.047, sp = 1, spArcane = 0.64, spNature = 0.36,
				spellCrit = 5, spellHit = 5.5, spi = 0.018, sta = 0.2,
			}),
			feral = band("druid_feral_raid_dps", {
				agi = 1.1, ap = 0.46, crit = 14, dps = 3.8, health = 0.013, hit = 4.3, sta = 0.2, str = 1,
			}),
			feral_tank = band("druid_bear_raid_tank", {
				agi = 0.33, ap = 0.098, armor = 0.075, crit = 2.7, defense = 0.41, dodge = 3.5, dps = 1.4,
				health = 0.067, hit = 2.3, sta = 1, str = 0.2,
			}),
			restoration = band("druid_restoration_raid_heal", {
				haste = 4.4, heal = 1, health = 0.017, int = 1.5, mana = 0.098, mp5 = 4.7, spellCrit = 4.3,
				spi = 3.5, sta = 0.25,
			}),
		},
		HUNTER = {
			beastmastery = band("hunter_beastmastery_raid_dps", {
				agi = 1, ap = 0.006, crit = 14, dps = 0.5, health = 0.013, hit = 12, int = 0.4, mana = 0.003,
				mp5 = 0.065, rap = 0.37, rdps = 3.5, spi = 0.023, sta = 0.2,
			}),
			marksmanship = band("hunter_marksmanship_raid_dps", {
				agi = 1, ap = 0.004, crit = 13, dps = 0.46, health = 0.013, hit = 11, int = 0.61, mana = 0.014,
				mp5 = 0.49, rap = 0.37, rdps = 3.5, spi = 0.12, sta = 0.2,
			}),
			survival = band("hunter_survival_raid_dps", {
				agi = 1, ap = 0.01, crit = 9.7, dps = 0.38, health = 0.013, hit = 11, int = 0.4, mana = 0.028,
				mp5 = 0.71, rap = 0.34, rdps = 3.4, sta = 0.2,
			}),
		},
		MAGE = {
			arcane = band("mage_arcane_raid_dps", {
				health = 0.013, int = 1, mp5 = 0.73, sp = 1.1, spArcane = 1, spellCrit = 7.9, spellHit = 14,
				spi = 0.37, sta = 0.2,
			}),
			fire = band("mage_fire_raid_dps", {
				health = 0.013, int = 0.096, mp5 = 0.025, sp = 1, spFire = 1, spellCrit = 5.6, spellHit = 8.8,
				spi = 0.015, sta = 0.2,
			}),
			frost = band("mage_frost_raid_dps", {
				health = 0.013, int = 0.12, sp = 1.3, spFrost = 1, spellCrit = 6.7, spellHit = 11, sta = 0.2,
			}),
		},
		PALADIN = {
			holy = band("paladin_holy_raid_heal", {
				haste = 6.9, heal = 1, health = 0.017, int = 1, mana = 0.052, mp5 = 2.5, spellCrit = 14,
				spi = 0.66, sta = 0.25,
			}),
			protection = band("paladin_protection_raid_tank", {
				agi = 0.33, ap = 0.047, armor = 0.026, block = 1.2, blockValue = 0.6, crit = 1.2, defense = 0.72,
				dodge = 3.8, dps = 0.64, health = 0.067, hit = 1.7, parry = 4.2, sp = 0.21, spHoly = 0.21,
				spellCrit = 0.24, sta = 1, str = 0.12,
			}),
			retribution = band("paladin_retribution_raid_dps", {
				agi = 1, ap = 0.46, crit = 22, dps = 6.1, health = 0.013, hit = 17, int = 0.71, sp = 1.1,
				spHoly = 1.1, spellCrit = 0.79, sta = 0.2, str = 1,
			}),
		},
		PRIEST = {
			discipline = band("priest_discipline_raid_heal", {
				haste = 6.1, heal = 1, health = 0.017, int = 0.99, mana = 0.054, mp5 = 2.6, spellCrit = 4.9,
				spi = 1.1, sta = 0.25,
			}),
			holy = band("priest_holy_raid_heal", {
				haste = 3.3, heal = 1, health = 0.017, int = 0.67, mana = 0.038, mp5 = 1.8, spellCrit = 3.8,
				spi = 1, sta = 0.25,
			}),
			shadow = band("priest_shadow_raid_dps", {
				health = 0.013, int = 0.15, sp = 1, spShadow = 1, spellCrit = 8.6, spellHit = 7.1, sta = 0.2,
			}),
		},
		ROGUE = {
			assassination = band("rogue_assassination_raid_dps", {
				agi = 1, ap = 0.59, crit = 13, dps = 4.1, health = 0.013, hit = 8.5, ohDps = 2.2, sta = 0.2,
				str = 0.59,
			}),
			combat = band("rogue_combat_raid_dps", {
				agi = 1, ap = 0.57, crit = 13, dps = 4.7, health = 0.013, hit = 7.4, ohDps = 2.4, sta = 0.2,
				str = 0.57,
			}),
			subtlety = band("rogue_subtlety_raid_dps", {
				agi = 1, ap = 0.6, crit = 12, dps = 6.1, health = 0.013, hit = 10, ohDps = 1.6, sta = 0.2,
				str = 0.6,
			}),
		},
		SHAMAN = {
			elemental = band("shaman_elemental_raid_dps", {
				agi = 0, health = 0.013, int = 0.24, sp = 1, spNature = 0.97, spellCrit = 6.5, spellHit = 9.5,
				spi = 0.068, sta = 0.2,
			}),
			enhancement = band("shaman_enhancement_raid_dps", {
				agi = 1.1, ap = 0.5, crit = 16, dps = 7, health = 0.013, hit = 18, int = 0.86, sp = 0.77,
				spNature = 0.73, spellCrit = 5.8, spellHit = 7, sta = 0.2, str = 1,
			}),
			restoration = band("shaman_restoration_raid_heal", {
				haste = 5.6, heal = 1, health = 0.017, int = 1.5, mana = 0.085, mp5 = 3.9, spellCrit = 10,
				spi = 1.5, sta = 0.25,
			}),
		},
		WARLOCK = {
			affliction = band("warlock_affliction_raid_dps", {
				health = 0.013, int = 0.088, mp5 = 0.17, sp = 1, spShadow = 1, spellCrit = 5.4, spellHit = 3.9,
				spi = 0.091, sta = 0.2,
			}),
			demonology = band("warlock_demonology_raid_dps", {
				health = 0.013, int = 0.066, sp = 1, spFire = 0.45, spShadow = 0.55, spellCrit = 4.1,
				spellHit = 5.2, spi = 0.03, sta = 0.2,
			}),
			destruction = band("warlock_destruction_raid_dps", {
				health = 0.013, int = 0.078, sp = 1, spFire = 0.64, spShadow = 0.36, spellCrit = 4.5,
				spellHit = 6.1, spi = 0.11, sta = 0.2,
			}),
		},
		WARRIOR = {
			arms = band("warrior_arms_raid_dps", {
				agi = 0.68, ap = 0.5, crit = 14, dps = 6.7, health = 0.013, hit = 15, sta = 0.2, str = 1,
			}),
			fury = band("warrior_fury_raid_dps", {
				agi = 0.71, ap = 0.5, crit = 15, dps = 2.9, health = 0.013, hit = 11, ohDps = 1.9, sta = 0.2,
				str = 1,
			}),
			protection = band("warrior_protection_raid_tank", {
				agi = 0.39, ap = 0.099, armor = 0.03, blockValue = 1, crit = 2.5, defense = 0.66, dodge = 4.8,
				dps = 0.39, health = 0.067, hit = 3, parry = 4.8, sta = 1, str = 0.25,
			}),
		},
	},
	-- Je Linie die Stufen { bis Stufe, Prozent mit Waffen, Prozent mit Zaubern }; wer fehlt, hat keine.
	TALENT_HIT = {
		DRUID = {
			balance = { { 19, 0, 0 }, { 60, 4, 4 } },
			feral = { { 49, 0, 0 }, { 59, 2, 2 }, { 60, 4, 4 } },
			feral_tank = { { 49, 0, 0 }, { 60, 4, 4 } },
		},
		HUNTER = {
			survival = { { 19, 0, 0 }, { 60, 3, 3 } },
		},
		MAGE = {
			arcane = { { 29, 0, 2 }, { 49, 0, 4 }, { 60, 0, 6 } },
			fire = { { 49, 0, 2 }, { 60, 0, 4 } },
			frost = { { 60, 0, 6 } },
		},
		PALADIN = {
			protection = { { 29, 0, 0 }, { 60, 3, 3 } },
			retribution = { { 49, 0, 0 }, { 59, 2, 2 }, { 60, 3, 3 } },
		},
		PRIEST = {
			shadow = { { 39, 0, 0 }, { 60, 0, 5 } },
		},
		ROGUE = {
			assassination = { { 39, 0, 0 }, { 49, 1, 1 }, { 60, 3, 3 } },
			combat = { { 19, 0, 0 }, { 60, 3, 3 } },
			subtlety = { { 29, 0, 0 }, { 39, 2, 2 }, { 60, 3, 3 } },
		},
		SHAMAN = {
			elemental = { { 39, 0, 0 }, { 60, 5, 5 } },
			restoration = { { 60, 5, 5 } },
		},
		WARLOCK = {
			affliction = { { 59, 4, 4 }, { 60, 5, 5 } },
			demonology = { { 49, 4, 4 }, { 60, 5, 5 } },
			destruction = { { 49, 4, 4 }, { 60, 5, 5 } },
		},
	},
}

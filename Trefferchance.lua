-- Trefferchance.lua (ab 1.45.0): Trefferchance zaehlt nur bis zu einer Grenze.
--
-- Wer nie mehr danebentrifft, hat von weiterer Trefferchance nichts. Die Gewichte wissen das nicht: Sie sagen, was ein
-- Prozent bringt, solange es noch zaehlt. Ohne die Grenze riete der SoftGuider, immer mehr davon zu sammeln.
--
-- Eingang (aus Bewertung.lua): Klasse, Talentlinie, Stufe und Zweck, was getragen wird, was geht und was kommt.
-- Ausgang: die Punkte, um die ein Vergleich deshalb anders ausgeht, und der Satz dazu fuer den Tooltip.
-- Grenzen und Rechnung nach PoleSim (Bands.lua und Score.lua aus PoleSimGear, GPL-3.0).
-- Grenze: Trefferchance aus Talenten ist die der Talente, mit denen PoleSim rechnet, nicht die eigene.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local T = {}
priv.Trefferchance = T

-- Ab wie viel Prozent nichts mehr danebengeht, mit Waffen und mit Zaubern: gegen Gegner der eigenen Stufe, gegen die
-- zwei Stufen hoeheren im Dungeon, gegen einen Boss im Raid. Wer heilt, verfehlt nie.
local LIMIT = {
	questing = { hit = 5, spellHit = 4 },
	dungeon = { hit = 6, spellHit = 6 },
	raid = { hit = 8, spellHit = 17 },
}
local KINDS = { "hit", "spellHit" }

-- Mit zwei Waffen verfehlen gewoehnliche Schlaege oefter als Faehigkeiten: Fuer sie zaehlt auch mehr noch etwas.
local TWO_WEAPONS = { fury = true, assassination = true, combat = true, subtlety = true }
local BEYOND = 0.35

-- Was die Talente der Linie auf dieser Stufe geben -> { hit = Prozent, spellHit = Prozent }
local function fromTalents(class, spec, level)
	local all = priv.Raidgewichte and priv.Raidgewichte.TALENT_HIT[class]
	local steps = all and all[spec] or {}
	for _, step in ipairs(steps) do
		if level <= step[1] then return { hit = step[2], spellHit = step[3] } end
	end
	return { hit = 0, spellHit = 0 }
end

-- Der Stand vor jedem Wechsel. worn = { [Platz] = Angaben zum Teil | false }
-- -> { worn, hit = { sum, limit, beyond }, spellHit = { ... } } | nil, wo es keine Grenze gibt
function T.start(class, spec, level, mode, worn)
	local limit = LIMIT[mode]
	if not limit then return nil end
	local sum = fromTalents(class, spec, level)
	for _, info in pairs(worn) do
		for _, kind in ipairs(KINDS) do sum[kind] = sum[kind] + (info and info.stats[kind] or 0) end
	end
	return {
		worn = worn,
		hit = { sum = sum.hit, limit = limit.hit, beyond = TWO_WEAPONS[spec] and BEYOND or 0 },
		spellHit = { sum = sum.spellHit, limit = limit.spellHit, beyond = 0 },
	}
end

-- So viel von x Prozent zaehlt
local function counted(x, state)
	return x <= state.limit and x or state.limit + (x - state.limit) * state.beyond
end

-- Um wie viele Punkte ein Wechsel anders zaehlt als nach den Gewichten w allein: weniger, wenn neue Trefferchance ueber
-- der Grenze liegt, mehr, wenn mit dem alten Teil nur ueberzaehlige geht. state aus T.start, gone = Plaetze, deren
-- Teile gehen, new = Werte der Teile, die kommen. -> Punkte, die Art, an der es liegt (aus state; nil: keine Aenderung)
function T.correct(state, w, gone, new)
	local points, cap, most = 0, nil, 0
	for _, kind in ipairs(state and KINDS or {}) do
		local own, weight, change = state[kind], w[kind] or 0, 0
		for _, stats in ipairs(new) do change = change + (stats[kind] or 0) end
		for _, slot in ipairs(gone) do
			local info = state.worn[slot]
			change = change - (info and info.stats[kind] or 0)
		end
		local extra = (counted(own.sum + change, own) - counted(own.sum, own) - change) * weight
		points = points + extra
		if math.abs(extra) > most then most, cap = math.abs(extra), own end
	end
	return points, cap
end

-- Der Satz dazu fuer den Rechenweg: points und cap aus T.correct
function T.text(points, cap)
	if points > 0 then return "Trefferchance über " .. cap.limit .. " % fehlt nicht" end
	if cap.beyond > 0 then return "Trefferchance über " .. cap.limit .. " % zählt nur zu einem Drittel" end
	return "Trefferchance zählt nur bis " .. cap.limit .. " %"
end

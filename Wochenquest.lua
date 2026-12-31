-- Wochenquest.lua (ab 1.47.0): Pix Xizzix in Beutebucht vergibt auf Stufe 60 jede Woche eine von vier Quests, je drei
-- Gegenstaende von Bossen aus verschiedenen Dungeons. Wie weit ist sie, und welcher Weg fuehrt zu ihr?
--
-- Eingaben: Polestars Questdatenbank, Questlog und Taschen. Ergebnisse: Find.weekState, gezeigt in Ziele.lua;
-- Find.words.weekly -> Fuehrung "Wochenquest aus Beutebucht".
--
-- Grenze: Welche der vier Quests diese Woche dran ist, zeigt das Spiel erst beim Questgeber. Bis dahin gelten alle
-- vier.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find = priv.Find

local IDS = { 96075, 96076, 96087, 96088 } -- in Polestars Daten die Quests mit rotation "pix-weekly"
Find.WEEK_TITLE = "Wochenquest aus Beutebucht"

-- Wo es den Gegenstand gibt: der Dungeon, sonst das Gebiet, sonst der Name des Gegners
local function placeOf(ns, item)
	local row = ns.Lookup.Sources("item", item, true)[1]
	if not row then return "Fundort unbekannt" end
	local inst = row.instance and ns.Codex.Instance(row.instance)
	return inst and inst.name or row.zone or row.label or "Fundort unbekannt"
end

-- Die angenommene Quest: was da ist und wo das Fehlende liegt (missing = { { name, n }, ... })
local function running(ns, q, giver)
	local have, missing, byName = 0, {}, {}
	for _, o in ipairs(q.objectives) do
		if (ns.Compat.GetItemCount(o.id) or 0) >= (o.count or 1) then
			have = have + 1
		else
			local name = placeOf(ns, o.id)
			if not byName[name] then
				byName[name] = { name = name, n = 0 }
				missing[#missing + 1] = byName[name]
			end
			byName[name].n = byName[name].n + 1
		end
	end
	return { giver = giver, quest = q, have = have, all = #q.objectives, missing = missing,
		ready = ns.Compat.IsQuestReadyForTurnIn(q.id) or #missing == 0 }
end

-- Der Stand dieser Woche; nil, wenn Polestar die Quests nicht kennt. giver ist der Halt des Questgebers.
--   { giver }  noch nicht angenommen      { giver, done = true }  diese Woche erledigt
--   { giver, quest, have, all, missing, ready }  im Questlog
function Find.weekState(ns)
	local C, K, T = ns.Codex, ns.Compat, Find.tools
	local quests = {}
	for _, id in ipairs(IDS) do quests[#quests + 1] = C.Quest(id) end
	local giver = quests[1] and T.giverAnywhere(quests[1], C, ns.Lookup, ns.Lookup.PlayerInfo())
	if not giver then return nil end
	giver.quests = quests
	for _, q in ipairs(quests) do
		if K.IsQuestCompleted(q.id) then return { giver = giver, done = true } end
		if T.inLog(q.id, K) then return running(ns, q, giver) end
	end
	return { giver = giver }
end

-- Beim Questgeber: vier Annahmen, von denen eine genuegt (either)
local function offer(giver)
	local goals = {}
	for i, q in ipairs(giver.quests) do
		goals[i] = Find.acceptGoal(giver, q)
		goals[i].either = true
	end
	return { title = giver.name, goals = goals, note = "Jede Woche gibt es hier eine von diesen vier Quests." }
end

function Find.words.weekly(ns)
	local w = Find.weekState(ns)
	if not w or w.done then return nil, "noguide" end
	local step
	if w.quest then
		local D = ns.Dungeons
		step = Find.tools.logStep(w.quest, ns.Lookup, nil, "Schon im Questlog.",
			{ inLog = true, inside = D and D.InsideEntrance })
	else
		step = offer(w.giver)
	end
	if not step then return nil, "noguide" end
	return { title = Find.WEEK_TITLE, steps = { step } }
end

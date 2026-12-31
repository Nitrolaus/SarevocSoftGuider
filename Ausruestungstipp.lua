-- Tooltip im Fenster "Ausruestung": das Teil, die Vorschlaege des Platzes mit Gewinn und Fundort und der Rechenweg. Ein
-- Klick auf einen Quest-Vorschlag fuehrt Polestar dorthin.
--
-- Eingaben: die Felder der Zelle (link, alts, missTips, calc, siehe Ausruestungszeile.lua). Schreibt nur in den
-- GameTooltip.

local _, priv = ...
local Find = priv.Find

-- Rechenweg eines Teils fuer den Tooltip: Zeilen { links, rechts | nil, r, g, b }; leer, wenn Polestar vergleicht.
-- q = { link, slot, ench = Text der getragenen Verzauberung, plan = mit ihr gerechnet, worn = das getragene Teil
-- selbst, twin = fuer die andere Sicht (state.other) }
function Find.ausrCalc(q)
	local A, V = Find.A, Find.V
	local state = V and q and V.State()
	if state and q.twin then state = state.other end
	local x = state and V.Explain(state, q.link, q.slot, q.plan)
	if not x then return {} end
	local out = { { "Rechnung (" .. Find.S.what(state.c.spec, state.c.mode) .. ")", "Punkte", 1, 0.82, 0 } }
	local function add(left, right, r, g, b) out[#out + 1] = { left, right, r or 0.75, g or 0.75, b or 0.75 } end
	local function diff(left, pct)
		if pct >= A.NEAR then add(left, A.pct(pct), 0.3, 1, 0.3)
		elseif pct <= -A.NEAR then add(left, A.pct(pct), 1, 0.5, 0.4)
		else add(left, A.pct(pct), 1, 1, 1) end
	end
	for i = 1, math.min(#x.parts, 8) do add(A.stat(x.parts[i].key, x.parts[i].value), A.points(x.parts[i].points, true)) end
	if #x.parts == 0 then add("Keine Werte, die sich in Punkte fassen lassen (nur ein Effekt)")
	else add("Zusammen", A.points(x.sum, true), 1, 1, 1) end
	local text = q.ench and " (" .. q.ench .. ")" or ""
	if x.borrowed then add("Mit deiner Verzauberung" .. text .. " gerechnet")
	elseif x.ench and x.ench.counts then add("Verzauberung" .. (q.worn and text or "") .. " ist eingerechnet") end
	local wornEnch = state.info[q.slot] and state.info[q.slot].ench
	if wornEnch and not wornEnch.counts then add("Deine Verzauberung" .. text .. " hat keinen festen Wert und zählt nicht mit") end
	if q.worn then return out end
	local now = V.Compare(state, q.link, false, Find.AUSR_AHEAD, q.slot)
	local plan = V.Compare(state, q.link, true, Find.AUSR_AHEAD, q.slot)
	if not (now and plan) or now.equipped then return out end
	local r = q.plan and plan or now
	local more = r.new - r.capped - x.sum
	if more > 0.05 then add("Dazu das beste Gegenstück aus den Taschen", A.points(more, true)) end
	if r.cap then add(V.HitText(r.capped, r.cap), A.points(r.capped, true)) end
	if r.empty then return out end
	add("Getragen", A.points(r.old, true), 1, 1, 1)
	if r.effect then
		add("Ein Effekt (Benutzen, Chance) lässt sich nicht in Punkte fassen")
	elseif now.pct then
		if plan.pct - now.pct >= 0.5 then
			diff("So wie es ist", now.pct)
			diff("Verzaubert wie dein Teil", plan.pct)
		else
			diff("Gegen dein Teil", now.pct)
		end
		local second = V.Second(state, q.link, q.plan, q.slot)
		if second then diff(Find.S.what(state.second.spec, state.second.mode), second) end
	end
	return out
end

-- row: Zeile aus A.merge, aus der die angeklickte Textzeile stammt
function Find.ausrRowClick(row)
	local r = row and row.reward
	if not (r and r.kind == "quest" and r.quest) then return end
	local ns = Find.ready()
	if not ns then return end
	local gid, err = Find.open(ns, "quest", r.quest)
	if not gid then Find.fail(err, "Quest-Führung") end
end

-- Tooltip einer Zelle: das Teil; bei der Vorschlagszelle danach alle Vorschlaege des Platzes mit Gewinn und Fundort; darunter
-- der Rechenweg. Eine Zelle ohne Verweis (leerer Platz, noch nichts gerechnet) hat keinen.
function Find.ausrHover(self)
	local A = Find.A
	local alts = self.alts
	if not self.link then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local shown = pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
	if not shown then GameTooltip:ClearLines() end
	if alts and #alts > 0 then
		if shown then GameTooltip:AddLine(" ") end
		GameTooltip:AddLine("Vorschläge für " .. tostring(self.label), 1, 0.82, 0)
		for _, a in ipairs(alts) do
			local note = A.clash(a.pct, a.second)
			GameTooltip:AddDoubleLine(Find.itemText(a.item), A.gain(a) .. (note and ", " .. note or ""), 1, 1, 1, 0.3, 1, 0.3)
			GameTooltip:AddLine(A.sourceLine(a), 1, 1, 1)
		end
	end
	if self.missTips and #self.missTips > 0 then
		if shown then GameTooltip:AddLine(" ") end
		GameTooltip:AddLine("Leicht zu machen:", 1, 0.82, 0)
		for _, t in ipairs(self.missTips) do GameTooltip:AddLine(t, 1, 1, 1) end
	end
	local okC, calc = pcall(Find.ausrCalc, self.calc)
	if okC and #calc > 0 then
		GameTooltip:AddLine(" ")
		for _, l in ipairs(calc) do
			if l[2] then GameTooltip:AddDoubleLine(l[1], l[2], l[3], l[4], l[5], l[3], l[4], l[5])
			else GameTooltip:AddLine(l[1], l[3], l[4], l[5]) end
		end
	end
	GameTooltip:Show()
end

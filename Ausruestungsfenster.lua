-- Das Fenster "Ausruestung": je Platz das Getragene und daneben zwei Sichten, jede mit dem besten Teil, das man hat,
-- und dem besten Vorschlag. Links steht immer, was gerade gilt, etwa Frost im Raid, rechts die andere, etwa Arkan
-- solo. Nach einem Wechsel der Skillung oder des Zwecks tauschen sie die Seiten; bis 1.49.0 blieb jede auf ihrer, und
-- der Wechsel war kaum zu sehen. Wie eine Zeile aussieht, steht in Ausruestungszeile.lua.
--
-- Eingaben: das letzte Ergebnis der Rechnung (Find.ausr), Getragenes und Verzauberungen frisch aus dem Spiel. Wie die
-- Sichten heissen und der Knopf fuer den Zweck kommen aus Skillung.lua. Hier wird nicht gerechnet; fehlt ein Ergebnis,
-- fordert das Fenster eins an (Find.ausrRequest).

local _, priv = ...
local Find = priv.Find

local WIDTH, TOP = 1290, 62 -- Breite; so weit unter der Oberkante beginnen die Zeilen
-- Hinweis ueber der linken und ueber der rechten Sicht
local NOTE, REST = "aktiv, gilt für Taschenpfeile und Tooltips", "gerade nicht aktiv"
local COUNTED = "Gerechnet samt Verzauberung. Vorschläge zählen, als wären sie verzaubert wie dein Teil."
local EMPTY = { own = { text = "" }, get = { text = "" } }

---------------------------------------------------------------- Bauen

local function frame()
	local f = CreateFrame("Frame", "SarevocSoftGuiderAusruestung", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(WIDTH, TOP + #Find.A.SLOTS * Find.AUSR_ROW + 60)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, "SarevocSoftGuiderAusruestung") -- Esc schliesst
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Ausrüstung")
	return f
end

local function text(parent, font, point, x, y)
	local fs = parent:CreateFontString(nil, "OVERLAY", font)
	fs:SetPoint(point, x, y)
	fs:SetJustifyH("LEFT")
	return fs
end

-- Balken ueber einer Sicht, 1 = links, 2 = rechts: der Zweck, dazu der Hinweis, ob sie gerade gilt
local BAR = { { 0.42, 0.25, 0.09 }, { 0.09, 0.24, 0.34 } }
local INK = { { 1, 0.62, 0.26 }, { 0.43, 0.78, 1 } }
local function head(f, k)
	local h = CreateFrame("Frame", nil, f)
	h:SetPoint("TOPLEFT", 14 + Find.AUSR_X[k + 2] - 8, -42)
	h:SetSize(Find.AUSR_W[k + 2] + 12, 18)
	local bar = h:CreateTexture(nil, "BACKGROUND")
	bar:SetAllPoints()
	bar:SetColorTexture(BAR[k][1], BAR[k][2], BAR[k][3], 0.9)
	h.title = text(h, "GameFontHighlightSmall", "LEFT", 8, 0)
	h.title:SetTextColor(INK[k][1], INK[k][2], INK[k][3])
	h.note = text(h, "GameFontHighlightSmall", "RIGHT", -8, 0)
	h.note:SetTextColor(0.85, 0.85, 0.85) -- das uebliche Grau ist auf dem Balken kaum zu lesen
	return h
end

function Find.ausrBuild()
	if Find.ausrWin then return Find.ausrWin end
	local f = frame()
	f.info = text(f, "GameFontDisableSmall", "TOPLEFT", 14, -27)
	f.ench = text(f, "GameFontDisableSmall", "TOPLEFT", 14, -27) -- was verzaubert ist, rechts neben f.info
	f.ench:SetWordWrap(false)
	for i, name in ipairs({ "Platz", "Getragen" }) do
		text(f, "GameFontNormalSmall", "TOPLEFT", 14 + Find.AUSR_X[i], -46):SetText(name)
	end
	f.heads = { head(f, 1), head(f, 2) }
	f.rows = {}
	for i = 1, #Find.A.SLOTS do f.rows[i] = Find.ausrRow(f, -TOP - (i - 1) * Find.AUSR_ROW) end
	f.status = text(f, "GameFontNormalSmall", "BOTTOMLEFT", 14, 28)
	f.bank = text(f, "GameFontNormalSmall", "BOTTOMLEFT", 14, 12)
	for _, fs in ipairs({ f.status, f.bank }) do fs:SetWidth(900) end -- rechts daneben steht der Knopf aus Skillung.lua
	if Find.V then Find.S.attach(f, function() Find.V.Changed(); Find.ausrFill() end) end
	f:SetScript("OnShow", function()
		local st = Find.ausr
		if not st.rows or GetTime() - st.stamp > Find.AUSR_WAIT then Find.ausrRequest(0) end
	end)
	f:Hide()
	Find.ausrWin = f
	return f
end

---------------------------------------------------------------- Fuellen
-- state = B.State() aus Bewertung.lua; nil: Polestar vergleicht, und es gibt nur eine Sicht.

-- Laedt das Spiel noch Teile, die im offenen Fenster stehen (wait), fuellt es sich jede halbe Sekunde neu, bis alle da sind.
-- Nach 20 Versuchen in Folge bleibt es, wie es ist: Dann kennt das Spiel den Gegenstand nicht.
function Find.ausrAwait(wait)
	local st = Find.ausr
	if not wait then st.tries = nil; return end
	if st.loadTimer or (st.tries or 0) >= 20 then return end
	st.tries, st.loadTimer = (st.tries or 0) + 1, true
	C_Timer.After(0.5, function()
		st.loadTimer = nil
		pcall(Find.ausrFill)
	end)
end

-- Die Ueberschriften der Sichten; ohne state gibt es nur die linke.
local function showHeads(f, state)
	local main, twin = f.heads[1], f.heads[2]
	if not state then
		main.title:SetText("Im Besitz und Vorschläge")
		main.note:SetText("")
		twin:Hide()
		return
	end
	main.title:SetText(Find.S.title(state))
	main.note:SetText(NOTE)
	twin.title:SetText(Find.S.title(state.other))
	twin.note:SetText(REST)
	twin:Show()
end

-- Die Zeilen; das Getragene kommt jedes Mal frisch aus dem Spiel, damit eine neue Verzauberung sofort erscheint.
-- -> Plaetze fuer die Zusammenfassung der Verzauberungen, true solange das Spiel noch Teile laedt
local function showRows(f, state, level)
	local st, eq, bagKits = Find.ausr, Find.ausrEquipped(), Find.ausrBagKits()
	local done = st.rows and not st.noGear -- sonst ist nichts verglichen
	local counted, wait = {}, false
	for i, d in ipairs(st.rows or Find.A.merge(eq, {}, {})) do
		local e = eq[d.slot]
		local worn = Find.ausrWorn(d.slot, e, bagKits)
		local main = Find.ausrSide(done and d, e, level)
		local twin = state and Find.ausrSide(done and d.twin, e, level, true) or EMPTY
		Find.ausrShowRow(f.rows[i], d.label, worn, { main, twin })
		wait = wait or worn.wait or main.wait or twin.wait
		local mark = worn.ench and "done" or worn.open and "open"
		if mark then counted[#counted + 1] = { label = d.label, state = mark } end
	end
	return counted, wait
end

-- Zeile unter dem Titel: wer, bis wohin gesucht wird, was verzaubert ist
local function showInfo(f, state, level, counted)
	local A, okC, class = Find.A, pcall(UnitClass, "player")
	local line = ""
	if state then
		local skill = A.skill(state.group, state.groups)
		line = " (|cffffffff" .. A.line(state.c.spec, state.guessed) .. (skill and ", " .. skill or "") .. "|r)"
	end
	f.info:SetText("Stufe " .. level .. " - " .. tostring(okC and class or "?") .. line .. " - Vorschläge bis Stufe "
		.. (level + Find.AUSR_AHEAD) .. " - Beute ab " .. A.MIN_CHANCE .. " % Chance (? = noch nicht bekannt)")
	local x = 14 + f.info:GetStringWidth() + 24
	f.ench:ClearAllPoints()
	f.ench:SetPoint("TOPLEFT", x, -27)
	f.ench:SetWidth(math.max(50, WIDTH - 16 - x))
	f.ench:SetText(A.enchSummary(counted) or "")
end

local function showFooter(f, state)
	local st, msg = Find.ausr, nil
	if st.running or (not st.rows and st.dirty) then
		msg = "Rechnet " .. (InCombatLockdown() and "nach dem Kampf" or "im Hintergrund") .. " ..."
	elseif st.noGear then msg = "Polestars Ausrüstungsdaten fehlen - Besitz und Belohnungen lassen sich nicht vergleichen."
	elseif st.pending then msg = Find.PENDING_HINT:gsub("^%s*%((.*)%)$", "%1")
	elseif state then msg = "|cff9a9a9a" .. COUNTED .. "|r" end
	f.status:SetText(msg or "")
	local seen = st.rows == nil or st.bankSeen
	f.bank:SetText(seen and "" or "Bank noch nicht gesehen - einmal die Bank öffnen.")
end

-- Alles fuellen: mit dem letzten Ergebnis, bis es eins gibt nur mit den getragenen Teilen.
function Find.ausrFill()
	local f = Find.ausrWin
	if not (f and f:IsShown()) then return end
	if Find.ausrTurn() then return end -- fuellt selbst
	local level = UnitLevel("player") or 1
	local state = Find.V and Find.V.State() or nil
	showHeads(f, state)
	local counted, wait = showRows(f, state, level)
	Find.ausrAwait(wait)
	showInfo(f, state, level, counted)
	showFooter(f, state)
	if state then Find.S.show(f, state.c) end
end

function Find.ausrOpen()
	local f = Find.ausrBuild()
	if f:IsShown() then f:Hide(); return end
	-- Bei hoher UI-Skalierung oder auf 16:10 ist der Bildschirm schmaler als das Fenster: Dann wird es kleiner.
	f:SetScale(math.min(1, UIParent:GetWidth() / (f:GetWidth() + 20), UIParent:GetHeight() / (f:GetHeight() + 20)))
	Find.ausr.tries = nil
	f:Show()
	Find.ausrFill()
end

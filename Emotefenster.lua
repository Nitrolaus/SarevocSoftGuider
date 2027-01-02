-- Emotefenster.lua (ab 1.52.0): die Liste, in der der Spieler anhakt, welche Emotes und Texte er auf der Leiste am Chat
-- haben will. Links stehen die Emotes in drei Gruppen, rechts die Texte; ein Rechtsklick auf einen Text oeffnet das
-- Fenster zum Aendern (Textfenster.lua). Jeder Haken gilt sofort, im Kampf gleich danach. Was zur Wahl steht und was
-- ein Haken bewirkt, steht in Emotes.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T, E = X.kanal, X.texte, X.emotes -- Chat.lua, Texte.lua, Emotes.lua

-- Alles steht in Zeilen der Hoehe LINE, die nullte beginnt bei TOP. COLUMN: Breite einer Spalte mit Emotes, TEXTS: die
-- der Spalte mit den Texten, ROWS: so viele Texte sind zugleich zu sehen, weitere holt das Mausrad.
local LINE, TOP, COLUMN, TEXTS, ROWS = 20, -48, 150, 250, 20
local WIDTH, HEIGHT, FOOT, TEXTS_X = 732, 522, -494, 474
-- Wo die Gruppen aus Emotes.lua stehen: linker Rand, Zeile der Ueberschrift, Eintraege je Spalte.
local SPOTS = { { x = 8, line = 0, each = 15 }, { x = 316, line = 0, each = 21 }, { x = 8, line = 17, each = 4 } }
local TICK = 20 -- das Bild mit dem gruenen Haken

---------------------------------------------------------------- Bauteile

local function heading(w, x, line, text)
	local fs = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	fs:SetPoint("TOPLEFT", w, "TOPLEFT", x + 2, TOP - 4 - line * LINE)
	fs:SetText(text)
	return fs
end

-- Eine Zeile mit Haken, Bild und Name. click(Maustaste) laeuft beim Klick, hint() fuellt den Hinweis unter der Maus.
local function entry(w, x, line, width, click, hint)
	local r = CreateFrame("Button", nil, w)
	r:SetSize(width, LINE)
	r:SetPoint("TOPLEFT", w, "TOPLEFT", x, TOP - line * LINE)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	local box = r:CreateTexture(nil, "BACKGROUND")
	box:SetSize(14, 14)
	box:SetPoint("LEFT", r, "LEFT", 4, 0)
	box:SetColorTexture(0.3, 0.3, 0.3, 1)
	r.tick = r:CreateTexture(nil, "OVERLAY")
	r.tick:SetSize(18, 18)
	r.tick:SetPoint("CENTER", box, "CENTER", 1, 1)
	T.paint(r.tick, TICK)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(18, 18)
	r.icon:SetPoint("LEFT", r, "LEFT", 24, 0)
	r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	r.text:SetPoint("LEFT", r, "LEFT", 47, 0)
	r.text:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.text:SetJustifyH("LEFT")
	r.text:SetWordWrap(false)
	local function tip()
		GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
		hint()
		GameTooltip:Show()
	end
	r:SetScript("OnEnter", tip)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(_, which)
		click(which)
		if w:IsShown() then tip() end -- was der naechste Klick tut, hat sich geaendert
	end)
	return r
end

local function mark(r, on)
	local c = on and 1 or 0.7
	r.tick:SetShown(on)
	r.text:SetTextColor(c, c, c)
end

-- Die letzte Zeile des Hinweises: was ein Klick tut.
local function action(on)
	if not on and E.full() then
		GameTooltip:AddLine("Die Leiste ist voll. Nimm erst einen anderen Haken weg.", 1, 0.5, 0.25, true)
	else
		GameTooltip:AddLine(on and "Klick: von der Leiste nehmen." or "Klick: auf die Leiste setzen.", 0.7, 0.7, 0.7,
			true)
	end
end

---------------------------------------------------------------- Inhalt

-- Die Texte ab w.first, darunter die Zeile fuer einen neuen.
local function fillTexts(w, texts)
	local count = math.min(#texts, ROWS)
	w.first = math.max(0, math.min(w.first, #texts - ROWS))
	for n, r in ipairs(w.texts) do
		r.place = texts[w.first + n]
		r:SetShown(r.place ~= nil)
		if r.place then
			T.paint(r.icon, (T.get(r.place)))
			r.text:SetText((T.sends(r.place)))
			mark(r, not T.hidden(r.place))
		end
	end
	w.title:SetText(#texts <= ROWS and "Texte"
		or ("Texte %d bis %d von %d (Mausrad)"):format(w.first + 1, w.first + count, #texts))
	w.new:SetPoint("TOPLEFT", w, "TOPLEFT", TEXTS_X, TOP - (count + 1) * LINE)
end

function E.fill()
	local w = E.win
	local on, texts = E.state()
	for _, r in ipairs(w.emotes) do
		r.place = on[r.token]
		T.paint(r.icon, r.place and (T.get(r.place)) or r.picture)
		mark(r, r.place ~= nil)
	end
	fillTexts(w, texts)
	if T.due then
		w.note:SetText("Im Kampf gesperrt. Die Leiste ändert sich gleich danach.")
		w.note:SetTextColor(1, 0.82, 0)
	else
		w.note:SetText(("Ein Haken setzt den Knopf auf die Leiste, ein Rechtsklick auf einen Text ändert ihn. "
			.. "Belegt: %d von %d."):format(math.min(#T.shown(), T.BUTTONS), T.BUTTONS))
		w.note:SetTextColor(0.7, 0.7, 0.7)
	end
end

---------------------------------------------------------------- Aufbau

-- Die Emotes einer Gruppe, spaltenweise von oben nach unten. Was dieser Client nicht kennt, fehlt.
local function buildGroup(w, group, spot)
	heading(w, spot.x, spot.line, group.title)
	local n = 0
	for _, e in ipairs(group.list) do
		local token, icon, name = e[1], e[2], e[3]
		if E.command(token) then
			local r
			local x, line = spot.x + math.floor(n / spot.each) * COLUMN, spot.line + 1 + n % spot.each
			r = entry(w, x, line, COLUMN, function(which)
				if which == "LeftButton" then E.toggle(token, icon) elseif r.place then T.open(r.place) end
			end, function()
				GameTooltip:AddLine(name, 1, 0.82, 0)
				GameTooltip:AddLine(E.command(token), 1, 1, 1)
				GameTooltip:AddLine(group.hint, 0.65, 0.85, 1, true)
				action(r.place ~= nil)
				if r.place then GameTooltip:AddLine("Rechtsklick: Bild ändern.", 0.7, 0.7, 0.7, true) end
			end)
			r.token, r.picture = token, icon
			r.text:SetText(name)
			w.emotes[#w.emotes + 1] = r
			n = n + 1
		end
	end
end

local function textTip(i)
	local german, english, meaning = T.sends(i)
	GameTooltip:AddLine(german, 1, 1, 1, true)
	if english ~= german then
		GameTooltip:AddLine("Englisch: " .. english, 0.65, 0.85, 1, true)
	elseif meaning then
		GameTooltip:AddLine("Heißt: " .. meaning, 0.65, 0.85, 1, true)
	end
	action(not T.hidden(i))
	GameTooltip:AddLine("Rechtsklick: Bild und Text ändern.", 0.7, 0.7, 0.7, true)
end

local function buildTexts(w)
	w.title = heading(w, TEXTS_X, 0, "")
	for n = 1, ROWS do
		local r
		r = entry(w, TEXTS_X, n, TEXTS, function(which)
			if which == "LeftButton" then E.toggleText(r.place) else T.open(r.place) end
		end, function() textTip(r.place) end)
		w.texts[n] = r
	end
	w.new = K.row(w, TOP, "Eigener Text ...", function()
		local i = E.newText()
		if i then T.open(i) end
	end, 47)
	w.new:SetWidth(TEXTS)
	w:EnableMouseWheel(true)
	w:SetScript("OnMouseWheel", function(_, up)
		w.first = w.first - up * 3
		E.fill()
	end)
end

-- Eine der Zeilen am unteren Rand.
local function foot(w, x, width, text, fn)
	local r = K.row(w, FOOT, text, fn, 2)
	r:SetWidth(width)
	r:SetPoint("TOPLEFT", w, "TOPLEFT", x, FOOT)
	return r
end

function E.buildWin()
	local w = K.window("SarevocSoftGuiderEmoteFenster", WIDTH)
	w:SetHeight(HEIGHT)
	w.emotes, w.texts, w.first = {}, {}, 0
	local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -8)
	title:SetText("Emotes und Texte für die Leiste am Chat")
	w.note = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	w.note:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -27)
	for i, group in ipairs(E.GROUPS) do buildGroup(w, group, SPOTS[i]) end
	buildTexts(w)
	w.more = foot(w, SPOTS[1].x, 2 * COLUMN, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = foot(w, TEXTS_X, TEXTS, "Schließen", function() w:Hide() end)
	E.win = w
end

-- Neben die Leiste, auf die Seite mit mehr Platz: So ist zu sehen, was sich darauf aendert. Reicht er nicht ganz, haelt
-- der Client das Fenster am Rand des Bildschirms (K.window); gab es die Leiste noch nie, in die Mitte.
function E.placeWin()
	local w, bar, gap = E.win, T.bar, 20
	local left, right = bar and bar:GetLeft(), bar and bar:GetRight()
	w:ClearAllPoints()
	if not left then
		w:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	elseif left > UIParent:GetWidth() - right then
		w:SetPoint("RIGHT", UIParent, "LEFT", left - gap, 0)
	else
		w:SetPoint("LEFT", UIParent, "LEFT", right + gap, 0)
	end
end

-- Oeffnet die Liste; noch einmal schliesst sie.
function E.open()
	if not E.win then E.buildWin() end
	local w = E.win
	if w:IsShown() then w:Hide(); return end
	T.close()
	E.placeWin()
	E.fill()
	w:Show()
end
X.openEmotes = E.open

function X.emoteRefresh()
	if E.win and E.win:IsShown() then E.fill() end
end

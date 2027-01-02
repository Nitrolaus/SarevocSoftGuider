-- Textfenster.lua (ab 1.51.0): das Fenster, in dem der Spieler Bild und Text der Emote- und Textknoepfe festlegt, den
-- Text auf Deutsch und auf Englisch. Es oeffnet sich mit Rechtsklick auf die Leiste oder aus den Einstellungen. Jede
-- Aenderung gilt sofort, im Kampf gleich danach. Plaetze und Befehle stehen in Texte.lua, die Leiste in Textleiste.lua;
-- welche Knoepfe es gibt, hakt der Spieler in der Liste an (Emotefenster.lua).
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T = X.kanal, X.texte -- Chat.lua, Texte.lua

-- Von oben nach unten: der Titel, die Knoepfe der Leiste in keiner bis drei Reihen, dann w.body mit Textfeldern und
-- Bildern, das mit den Reihen rueckt, und am unteren Rand die Zeilen zum Anklicken. CELL: Kante eines Felds.
local WIDTH, TITLE, CELL, BODY, LINE = 320, 26, 25, 300, 20
local GREY, GOLD, RED = { r = 0.7, g = 0.7, b = 0.7 }, { r = 1, g = 0.82, b = 0 }, { r = 1, g = 0.3, b = 0.3 }

---------------------------------------------------------------- Bauteile

-- Ein anklickbares Bild; das gewaehlte steht auf Gold. name() liefert den Text unter der Maus.
local function picture(parent, click, name)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(CELL, CELL)
	b.mark = b:CreateTexture(nil, "BACKGROUND")
	b.mark:SetAllPoints()
	b.mark:SetColorTexture(0.94, 0.78, 0.27, 0.45)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(T.SIZE, T.SIZE)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnClick", click)
	b:SetScript("OnEnter", function()
		GameTooltip:SetOwner(b, "ANCHOR_TOP")
		GameTooltip:AddLine(name(), 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

-- Setzt ein Bild in seine Spalte und Zeile, beide ab 0 gezaehlt; y ist die Oberkante der ersten Zeile.
local function put(b, col, line, y)
	b:SetPoint("TOPLEFT", b:GetParent(), "TOPLEFT", 10 + col * CELL, y - line * CELL)
end

local function label(parent, font, y, text)
	local fs = parent:CreateFontString(nil, "OVERLAY", font)
	fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
	fs:SetWidth(300)
	fs:SetJustifyH("LEFT")
	fs:SetText(text)
	return fs
end

-- Ein Textfeld mit Ueberschrift; typed(text) laeuft, wenn der Spieler darin schreibt.
local function field(parent, y, title, typed)
	label(parent, "GameFontHighlight", y, title)
	local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	e:SetSize(292, 20)
	e:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, y - 16)
	e:SetAutoFocus(false)
	e:SetMaxBytes(255) -- 254 Byte: 255 fasst eine Nachricht, eines bleibt fuer das Leerzeichen in T.line
	e:SetScript("OnTextChanged", function(_, byHand)
		if byHand then typed(strtrim(e:GetText())) end
	end)
	e:SetScript("OnEnterPressed", function() e:ClearFocus() end)
	return e
end

-- Eine Zeile zum Anklicken, die n-te von unten.
local function row(n, text, fn)
	local b = CreateFrame("Button", nil, T.win)
	b:SetSize(WIDTH - 8, LINE)
	b:SetPoint("BOTTOMLEFT", T.win, "BOTTOMLEFT", 4, 4 + n * LINE)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	fs:SetPoint("LEFT", b, "LEFT", 6, 0)
	fs:SetText(text)
	b:SetScript("OnClick", fn)
	return b
end

---------------------------------------------------------------- Inhalt

-- Der erste Befehl eines Platzes, den das Spiel nicht kennt, als Zeile mit aehnlichen Emotes.
local function unknown(...)
	for _, text in ipairs({ ... }) do
		local word = text:match("^/%S*")
		local kind, near
		if word then kind, near = T.command(word) end
		if word and not kind then
			return word .. " kennt das Spiel nicht." .. (near ~= "" and " Es gibt: " .. near or "")
		end
	end
end

-- Warum ein Platz mit Text keinen Knopf hat, sonst nichts.
local function missing(i)
	if T.hidden(i) then return "Abgewählt: In der Liste fehlt der Haken, deshalb gibt es keinen Knopf." end
	local last = T.shown()[T.BUTTONS]
	if last and i > last then return "Die Leiste ist voll. Dieser Knopf passt nicht mehr darauf." end
end

-- Der Hinweis unter den Textfeldern und seine Farbe.
function T.note()
	if T.due then return "Im Kampf gesperrt. Der Knopf ändert sich gleich danach.", GOLD end
	local german, english = T.sends(T.slot)
	if german == "" then return "Leer: Für diesen Platz gibt es keinen Knopf.", GREY end
	local wrong, gone = unknown(german, english), missing(T.slot)
	if wrong then return wrong, RED end
	if gone then return gone, GOLD end
	local _, text = T.get(T.slot)
	if text == "" then return "Ohne deutschen Text geht immer der englische hinaus.", GREY end
	local now = T.english() and english or german
	if now:find("^/") then return T.where(now) end
	return "Geht in den Kanal, der gerade eingestellt ist.", GREY
end

-- Zeigt die Knoepfe der Leiste, angeordnet wie dort: die ersten zwoelf in der untersten Reihe. Liefert die Zahl der
-- Reihen.
local function fillSlots(w)
	local places = T.shown()
	local rows = math.ceil(math.min(#places, T.BUTTONS) / T.ROW)
	for k, b in ipairs(w.slots) do
		b.place = places[k]
		b:SetShown(b.place ~= nil)
		if b.place then
			put(b, (k - 1) % T.ROW, rows - math.ceil(k / T.ROW), -TITLE)
			T.paint(b.icon, (T.get(b.place)))
			b.mark:SetShown(b.place == T.slot)
		end
	end
	return rows
end

function T.fill()
	local w, free, rows = T.win, T.spot() ~= nil, fillSlots(T.win)
	local icon, _, english = T.get(T.slot)
	w.body:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -TITLE - rows * CELL)
	for i, b in ipairs(w.icons) do b.mark:SetShown(i == icon) end
	if not w.english:HasFocus() then w.english:SetText(english) end -- geht und kommt ab Werk mit dem deutschen Text
	local note, c = T.note()
	w.note:SetText(note)
	w.note:SetTextColor(c.r, c.g, c.b)
	w.home:SetShown(free)
	w:SetHeight(TITLE + rows * CELL + BODY + (free and 6 or 5) * LINE + 8)
end

-- Waehlt den Platz, den das Fenster bearbeitet.
function T.pick(i)
	T.slot = i
	local _, text, english = T.get(i)
	T.win.text:SetText(text)
	T.win.english:SetText(english)
	T.fill()
end

---------------------------------------------------------------- Aufbau

-- Unter der Maus steht der Text auf Deutsch, soweit bekannt.
local function buildSlots(w)
	w.slots = {}
	for k = 1, T.BUTTONS do
		local b
		b = picture(w, function() T.pick(b.place) end, function()
			local german, _, meaning = T.sends(b.place)
			return meaning or german
		end)
		w.slots[k] = b
	end
end

local function buildIcons(w, y)
	w.icons = {}
	for i, name in ipairs(T.NAMES) do
		local b = picture(w.body, function()
			local _, text, _, own = T.get(T.slot)
			T.set(T.slot, i, text, own)
		end, function() return name end)
		put(b, (i - 1) % T.ROW, math.floor((i - 1) / T.ROW), y)
		T.paint(b.icon, i)
		w.icons[i] = b
	end
end

local function buildRows(w)
	w.home = row(5, "Leiste wieder an den Chat setzen", T.home)
	w.clear = row(4, "Diesen Platz leeren", function()
		T.set(T.slot, (T.get(T.slot)), "", "")
		T.pick(T.slot)
	end)
	w.reset = row(3, "Diesen Platz wie ab Werk", function()
		T.set(T.slot, T.FACTORY[T.slot][1], T.FACTORY[T.slot][2])
		T.pick(T.slot)
	end)
	w.choose = row(2, "Emotes und Texte auswählen ...", function() X.openEmotes() end)
	w.choose:SetShown(X.openEmotes ~= nil) -- nach einem Update ohne Neustart kennt der Client die Datei noch nicht
	w.more = row(1, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = row(0, "Schließen", function() w:Hide() end)
end

function T.buildWin()
	local w = K.window("SarevocSoftGuiderTexteFenster", WIDTH)
	T.win = w
	label(w, "GameFontNormal", -8, "Emote- und Textknöpfe")
	buildSlots(w)
	w.body = CreateFrame("Frame", nil, w)
	w.body:SetSize(WIDTH, BODY)
	w.text = field(w.body, -8, "Deutsch, oder ein Emote wie /winken:", function(text)
		local icon, _, _, own = T.get(T.slot)
		T.set(T.slot, icon, text, own)
	end)
	w.english = field(w.body, -50, "Englisch (leer: wie Deutsch):", function(english)
		local icon, text = T.get(T.slot)
		T.set(T.slot, icon, text, english)
	end)
	w.note = label(w.body, "GameFontHighlightSmall", -91, "")
	w.note:SetMaxLines(2) -- darunter fangen die Bilder an
	buildIcons(w, -121)
	buildRows(w)
end

-- Ueber oder unter die Leiste, wo mehr Platz ist. Reicht er auf einem niedrigen Bildschirm fuer beides nicht, daneben;
-- gab es die Leiste noch nie, in die Mitte. Gerechnet wird mit der Hoehe aus T.fill.
function T.placeWin()
	local w, bar, gap = T.win, T.bar, 4
	w:ClearAllPoints()
	if not (bar and bar:GetTop()) then
		w:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		return
	end
	local over, under = UIParent:GetHeight() - bar:GetTop(), bar:GetBottom()
	if math.max(over, under) >= w:GetHeight() + gap then
		if under > over then
			w:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -gap)
		else
			w:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, gap)
		end
	elseif bar:GetLeft() > UIParent:GetWidth() - bar:GetRight() then
		w:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -gap, 0)
	else
		w:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", gap, 0)
	end
end

-- Von den Fenstern am Chat - Kanaele, dieses und die Liste - ist immer nur eines offen. Die Liste steht hinten: Ihre
-- Datei fehlt nach einem Update ohne Neustart.
function T.close()
	for _, part in ipairs({ K, T, X.emotes }) do
		if part.win then part.win:Hide() end
	end
end

-- Oeffnet das Fenster fuer einen Platz, sonst fuer den zuletzt bearbeiteten; noch einmal schliesst es.
function T.open(i)
	if not T.win then T.buildWin() end
	local w = T.win
	if w:IsShown() and (not i or i == T.slot) then w:Hide(); return end
	GameTooltip:Hide()
	T.close()
	local last = T.slot and T.sends(T.slot) ~= "" and T.slot -- sonst ist er inzwischen leer
	w:Show()
	T.pick(i or last or T.shown()[1] or 1)
	T.placeWin()
end
X.openTexts = T.open

-- Textfenster.lua (ab 1.51.0): das Fenster, in dem der Spieler Bild und Text der Emote- und Textknoepfe festlegt, den
-- Text auf Deutsch und auf Englisch. Es oeffnet sich mit Rechtsklick auf die Leiste oder aus den Einstellungen. Jede
-- Aenderung gilt sofort, im Kampf gleich danach. Plaetze und Befehle stehen in Texte.lua, die Leiste in Textleiste.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T = X.kanal, X.texte -- Chat.lua, Texte.lua

-- Masse von oben nach unten; die Zeilen zum Anklicken stehen am unteren Rand.
local WIDTH, HEIGHT, LINE = 320, 420, 20
local GREY, GOLD, RED = { r = 0.7, g = 0.7, b = 0.7 }, { r = 1, g = 0.82, b = 0 }, { r = 1, g = 0.3, b = 0.3 }

---------------------------------------------------------------- Bauteile

-- Anklickbare Bilder in Reihen zu cols; das gewaehlte steht auf Gold. p = { from, to: Nummern der Bilder in list, cols,
-- cell, size: Kante von Feld und Bild, x, y: Ecke der ersten Reihe, click(i), name(i): Text unter der Maus }.
local function pictures(list, p)
	for i = p.from, p.to do
		local b = CreateFrame("Button", nil, T.win)
		list[i] = b
		local col, line = (i - p.from) % p.cols, math.floor((i - p.from) / p.cols)
		b:SetSize(p.cell, p.cell)
		b:SetPoint("TOPLEFT", T.win, "TOPLEFT", p.x + col * p.cell, p.y - line * p.cell)
		b.mark = b:CreateTexture(nil, "BACKGROUND")
		b.mark:SetAllPoints()
		b.mark:SetColorTexture(0.94, 0.78, 0.27, 0.45)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.12)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(p.size, p.size)
		b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:SetScript("OnClick", function() p.click(i) end)
		b:SetScript("OnEnter", function()
			GameTooltip:SetOwner(b, "ANCHOR_TOP")
			GameTooltip:AddLine(p.name(i), 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
end

local function label(font, y, text)
	local fs = T.win:CreateFontString(nil, "OVERLAY", font)
	fs:SetPoint("TOPLEFT", T.win, "TOPLEFT", 10, y)
	fs:SetWidth(300)
	fs:SetJustifyH("LEFT")
	fs:SetText(text)
	return fs
end

-- Ein Textfeld mit Ueberschrift; typed(text) laeuft, wenn der Spieler darin schreibt.
local function field(y, title, typed)
	label("GameFontHighlight", y, title)
	local e = CreateFrame("EditBox", nil, T.win, "InputBoxTemplate")
	e:SetSize(292, 20)
	e:SetPoint("TOPLEFT", T.win, "TOPLEFT", 16, y - 16)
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

-- Der Hinweis unter den Textfeldern und seine Farbe.
function T.note()
	if T.due then return "Im Kampf gesperrt. Der Knopf ändert sich gleich danach.", GOLD end
	local german, english = T.sends(T.slot)
	if german == "" then return "Leer: Für diesen Platz gibt es keinen Knopf.", GREY end
	local wrong = unknown(german, english)
	if wrong then return wrong, RED end
	local _, text = T.get(T.slot)
	if text == "" then return "Ohne deutschen Text geht immer der englische hinaus.", GREY end
	local now = T.english() and english or german
	if now:find("^/") then return T.where(now) end
	return "Geht in den Kanal, der gerade eingestellt ist.", GREY
end

function T.fill()
	local w, free = T.win, T.spot() ~= nil
	local icon, _, english = T.get(T.slot)
	for i, b in ipairs(w.slots) do
		T.paint(b.icon, (T.get(i)))
		b.icon:SetAlpha(T.sends(i) == "" and 0.25 or 1)
		b.mark:SetShown(i == T.slot)
	end
	for i, b in ipairs(w.icons) do b.mark:SetShown(i == icon) end
	if not w.english:HasFocus() then w.english:SetText(english) end -- geht und kommt ab Werk mit dem deutschen Text
	local note, c = T.note()
	w.note:SetText(note)
	w.note:SetTextColor(c.r, c.g, c.b)
	w.home:SetShown(free)
	w:SetHeight(free and HEIGHT + LINE or HEIGHT)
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

-- Die Plaetze, angeordnet wie auf der Leiste. Unter der Maus steht der Text auf Deutsch, soweit bekannt.
local function buildSlots(w)
	w.slots = {}
	for _, r in ipairs({ { 1, T.ROW, -51 }, { T.ROW + 1, T.MAX, -26 } }) do
		pictures(w.slots, { from = r[1], to = r[2], cols = T.ROW, cell = 25, size = T.SIZE, x = 10, y = r[3],
			click = T.pick, name = function(i)
				local german, _, meaning = T.sends(i)
				return german ~= "" and (meaning or german) or "Freier Platz"
			end })
	end
end

local function buildIcons(w)
	w.icons = {}
	pictures(w.icons, { from = 1, to = #T.NAMES, cols = 9, cell = 33, size = 28, x = 11, y = -197,
		click = function(i)
			local _, text, _, own = T.get(T.slot)
			T.set(T.slot, i, text, own)
		end, name = function(i) return T.NAMES[i] end })
	for i, b in ipairs(w.icons) do T.paint(b.icon, i) end
end

local function buildRows(w)
	w.home = row(4, "Leiste wieder an den Chat setzen", T.home)
	w.clear = row(3, "Diesen Platz leeren", function()
		T.set(T.slot, (T.get(T.slot)), "", "")
		T.pick(T.slot)
	end)
	w.reset = row(2, "Diesen Platz wie ab Werk", function()
		T.set(T.slot, T.FACTORY[T.slot][1], T.FACTORY[T.slot][2])
		T.pick(T.slot)
	end)
	w.more = row(1, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = row(0, "Schließen", function() w:Hide() end)
end

function T.buildWin()
	local w = K.window("SarevocSoftGuiderTexteFenster", WIDTH)
	T.win = w
	label("GameFontNormal", -8, "Emote- und Textknöpfe")
	buildSlots(w)
	w.text = field(-84, "Deutsch, oder ein Emote wie /winken:", function(text)
		local icon, _, _, own = T.get(T.slot)
		T.set(T.slot, icon, text, own)
	end)
	w.english = field(-126, "Englisch (leer: wie Deutsch):", function(english)
		local icon, text = T.get(T.slot)
		T.set(T.slot, icon, text, english)
	end)
	w.note = label("GameFontHighlightSmall", -167, "")
	w.note:SetMaxLines(2) -- darunter fangen die Bilder an
	buildIcons(w)
	buildRows(w)
end

-- Neben die Leiste, auf die Seite mit mehr Platz; gab es sie noch nie, in die Mitte.
function T.placeWin()
	local w, top = T.win, T.bar and T.bar:GetTop()
	w:ClearAllPoints()
	if not top then
		w:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	elseif top > UIParent:GetHeight() / 2 then
		w:SetPoint("TOPRIGHT", T.bar, "BOTTOMRIGHT", 0, -4)
	else
		w:SetPoint("BOTTOMRIGHT", T.bar, "TOPRIGHT", 0, 4)
	end
end

-- Oeffnet das Fenster fuer einen Platz, sonst fuer den zuletzt bearbeiteten; noch einmal schliesst es.
function T.open(i)
	if not T.win then T.buildWin() end
	local w = T.win
	if w:IsShown() and (not i or i == T.slot) then w:Hide(); return end
	GameTooltip:Hide()
	if K.win then K.win:Hide() end
	T.placeWin()
	w:Show()
	T.pick(i or T.slot or 1)
end
X.openTexts = T.open

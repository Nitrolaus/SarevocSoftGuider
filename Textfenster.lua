-- Textfenster.lua (ab 1.51.0, vorher in Texte.lua): das Fenster, in dem der Spieler Bild und Text der Emote- und Textknoepfe
-- festlegt. Es oeffnet sich mit Rechtsklick auf einen Knopf oder aus den Einstellungen. Plaetze und Befehle stehen in
-- Texte.lua, die Leiste in Textleiste.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T = X.kanal, X.texte -- Chat.lua, Texte.lua

-- n Bilder in Reihen zu cols, jedes anklickbar; das gewaehlte steht auf Gold.
local function pictures(n, cols, cell, size, x, y, click, name)
	local list = {}
	for i = 1, n do
		local b = CreateFrame("Button", nil, T.win)
		list[i] = b
		b:SetSize(cell, cell)
		b:SetPoint("TOPLEFT", T.win, "TOPLEFT", x + (i - 1) % cols * cell, y - math.floor((i - 1) / cols) * cell)
		b.mark = b:CreateTexture(nil, "BACKGROUND")
		b.mark:SetAllPoints()
		b.mark:SetColorTexture(0.94, 0.78, 0.27, 0.45)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.12)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(size, size)
		b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:SetScript("OnClick", function() click(i) end)
		b:SetScript("OnEnter", function()
			GameTooltip:SetOwner(b, "ANCHOR_TOP")
			GameTooltip:AddLine(name(i), 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return list
end

-- Der Hinweis unter dem Textfeld.
function T.note()
	local _, text = T.get(T.slot)
	local word = text:match("^/%S*")
	if T.due then return "Im Kampf gesperrt. Der Knopf ändert sich gleich danach.", { r = 1, g = 0.82, b = 0 } end
	if text == "" then return "Leer: Für diesen Platz gibt es keinen Knopf.", { r = 0.7, g = 0.7, b = 0.7 } end
	if not word then return "Geht in den Kanal, der gerade eingestellt ist.", { r = 0.7, g = 0.7, b = 0.7 } end
	local kind, near = T.command(word)
	if kind then return T.where(text) end
	return word .. " kennt das Spiel nicht." .. (near ~= "" and " Es gibt: " .. near or ""),
		{ r = 1, g = 0.3, b = 0.3 }
end

function T.fill()
	local w, icon = T.win, T.get(T.slot)
	for i, b in ipairs(w.slots) do
		local n, text = T.get(i)
		T.paint(b.icon, n)
		b.icon:SetAlpha(text == "" and 0.25 or 1)
		b.mark:SetShown(i == T.slot)
	end
	for i, b in ipairs(w.icons) do b.mark:SetShown(i == icon) end
	local note, c = T.note()
	w.note:SetText(note)
	w.note:SetTextColor(c.r, c.g, c.b)
end

-- Waehlt den Platz, den das Fenster bearbeitet.
function T.pick(i)
	T.slot = i
	local _, text = T.get(i)
	T.win.text:SetText(text)
	T.fill()
end

function T.buildWin()
	local w = K.window("SarevocSoftGuiderTexteFenster", 320)
	T.win = w
	w:SetHeight(369)

	local function label(font, y, text)
		local fs = w:CreateFontString(nil, "OVERLAY", font)
		fs:SetPoint("TOPLEFT", w, "TOPLEFT", 10, y)
		fs:SetWidth(300)
		fs:SetJustifyH("LEFT")
		fs:SetText(text)
		return fs
	end
	label("GameFontNormal", -8, "Emote- und Textknöpfe")
	w.slots = pictures(T.MAX, T.MAX, 25, 22, 10, -26, T.pick, function(i)
		local _, text = T.get(i)
		return text ~= "" and text or "Freier Platz"
	end)

	label("GameFontHighlight", -60, "Text oder Emote, etwa /winken:")
	local e = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
	w.text = e
	e:SetSize(292, 20)
	e:SetPoint("TOPLEFT", w, "TOPLEFT", 16, -76)
	e:SetAutoFocus(false)
	e:SetMaxBytes(255) -- 254 Byte: 255 fasst eine Nachricht, eines bleibt fuer das Leerzeichen in T.show
	e:SetScript("OnTextChanged", function(_, typed)
		if typed then T.set(T.slot, (T.get(T.slot)), strtrim(e:GetText())) end
	end)
	e:SetScript("OnEnterPressed", function() e:ClearFocus() end)
	w.note = label("GameFontHighlightSmall", -100, "")
	w.note:SetMaxLines(2) -- darunter fangen die Bilder an

	w.icons = pictures(#T.NAMES, 8, 37, 30, 12, -130, function(i)
		local _, text = T.get(T.slot)
		T.set(T.slot, i, text)
	end, function(i) return T.NAMES[i] end)
	for i, b in ipairs(w.icons) do T.paint(b.icon, i) end

	local function row(n, text, fn)
		local b = CreateFrame("Button", nil, w)
		b:SetSize(312, 20)
		b:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 4, 4 + n * 20)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.12)
		local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		fs:SetPoint("LEFT", b, "LEFT", 6, 0)
		fs:SetText(text)
		b:SetScript("OnClick", fn)
		return b
	end
	w.clear = row(3, "Diesen Platz leeren", function()
		T.set(T.slot, (T.get(T.slot)), "")
		T.pick(T.slot)
	end)
	w.reset = row(2, "Diesen Platz wie ab Werk", function()
		T.set(T.slot, T.FACTORY[T.slot][1], T.FACTORY[T.slot][2])
		T.pick(T.slot)
	end)
	w.more = row(1, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = row(0, "Schließen", function() w:Hide() end)
end

-- Oeffnet das Fenster fuer einen Platz, sonst fuer den zuletzt bearbeiteten; noch einmal schliesst es.
function T.open(i)
	if not T.win then T.buildWin() end
	local w = T.win
	if w:IsShown() and (not i or i == T.slot) then w:Hide(); return end
	GameTooltip:Hide()
	if K.win then K.win:Hide() end
	w:ClearAllPoints()
	local top = T.bar and T.bar:GetTop()
	if not top then
		w:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	elseif top > UIParent:GetHeight() / 2 then
		w:SetPoint("TOPRIGHT", T.bar, "BOTTOMRIGHT", 0, -4)
	else
		w:SetPoint("BOTTOMRIGHT", T.bar, "TOPRIGHT", 0, 4)
	end
	w:Show()
	T.pick(i or T.slot or 1)
end
X.openTexts = T.open

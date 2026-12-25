-- Texte.lua (ab 1.38.0): Emote- und Textknoepfe am Chatfenster, rechts neben den Reitern. Jeder Knopf ist nur ein Bild; unter
-- der Maus steht, was ein Klick sendet und wohin. Bild und Text legt der Spieler fest (Rechtsklick oder Einstellungen).
--
-- Im Bosskampf sperrt der Client Nachrichten, die ein Addon sendet. Deshalb ist jeder Knopf ein SecureActionButton mit einer
-- Makrozeile, und gesendet wird vom Spiel selbst. Ein Text ohne Schraegstrich geht dabei in den Kanal des Eingabefelds, also
-- in den, den die Kanalknoepfe hervorheben (Chat.lua). Bauen, zeigen, verschieben und neu belegen geht nur ausserhalb des
-- Kampfes; was darin geaendert wird, gilt danach.
-- Die Bilder sind selbst gezeichnet (tools\bilder.py). Ein- und ausgeschaltet wird ueber ns.Menu.showText (Hauptdatei,
-- S().textBar); aller Zustand liegt in der Tabelle T.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
local K = X.kanal -- Chat.lua
-- SIZE: Kantenlaenge eines Bilds, GAP: Abstand, MAX: Zahl der Plaetze.
local T = { SIZE = 22, GAP = 3, MAX = 12 }
X.texte = T

-- Bilder.tga: 512 x 256 Punkte, darin von links oben 8 Bilder je Reihe zu 48 x 48. Gemerkt wird die Nummer eines Bilds, neue
-- kommen deshalb nur hinten dazu.
T.FILE = "Interface\\AddOns\\SarevocSoftGuider\\Bilder.tga"
T.NAMES = { "Lächeln", "Lachen", "Zwinkern", "Kuss", "Weinen", "Wütend", "Staunen", "Schlafen",
	"Winken", "Daumen hoch", "Klatschen", "Herz", "Musik", "Jubel", "Zauberhut", "Pfeil",
	"Sprechblase", "Frage", "Ausruf", "Haken", "Kreuz", "Uhr", "Krug", "Stern",
	"Schwerter", "Schild", "Heilung", "Mana", "Totenkopf", "Münzen", "Brot", "Portal" }

-- Ab Werk: Bild und Text je Platz.
T.FACTORY = {
	{ 9, "/winken" }, { 12, "/danken" }, { 2, "/lachen" }, { 13, "/tanzen" }, { 14, "/jubeln" }, { 15, "/verbeugen" },
	{ 17, "Hallo zusammen!" }, { 20, "Bin bereit." }, { 28, "Brauche kurz Mana." }, { 22, "Bin gleich wieder da." },
	{ 24, "Glückwunsch!" }, { 10, "Danke für die Gruppe, bis bald!" },
}

local ev = CreateFrame("Frame")

-- Merker, fuer das Konto: SarevocSoftGuiderDB.texte[Platz] = { icon, text }, nur wo er von ab Werk abweicht. Ein leerer Text
-- heisst: Der Platz ist frei, und sein Knopf fehlt.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.texte
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.texte = d end
	return d
end

local function inFight() return InCombatLockdown() and true or false end

function T.get(i)
	local e, f = db()[i], T.FACTORY[i]
	if type(e) ~= "table" then return f[1], f[2] end
	return T.NAMES[e.icon] and e.icon or f[1], type(e.text) == "string" and e.text or f[2]
end

function T.set(i, icon, text)
	local f = T.FACTORY[i]
	db()[i] = (icon ~= f[1] or text ~= f[2]) and { icon = icon, text = text } or nil
	T.refresh()
end

function T.paint(t, n)
	local x, y = (n - 1) % 8 * 48, math.floor((n - 1) / 8) * 48
	t:SetTexture(T.FILE)
	t:SetTexCoord(x / 512, (x + 48) / 512, y / 256, (y + 48) / 256)
end

---------------------------------------------------------------- Befehle

-- Kanalarten, die ein Befehl am Anfang waehlt, und die Zeile dazu unter der Maus.
T.KINDS = { "SAY", "YELL", "PARTY", "RAID", "INSTANCE_CHAT", "RAID_WARNING", "GUILD", "OFFICER", "EMOTE", "WHISPER",
	"SMART_WHISPER", "REPLY", "CHANNEL", "GUILD_DISCORD", "VOICE_TEXT" }
T.TO = { SAY = "Sagen", YELL = "Schreien", PARTY = "In die Gruppe", RAID = "In den Schlachtzug",
	INSTANCE_CHAT = "In die Instanzgruppe", RAID_WARNING = "Warnung an den Schlachtzug", GUILD = "In die Gilde",
	OFFICER = "An die Offiziere", EMOTE = "Emote", WHISPER = "Flüstern", CHANNEL = "In einen Kanal",
	GUILD_DISCORD = "In den Discord der Gilde", VOICE_TEXT = "In den Sprachchat", CMD = "Befehl" }

local function slash(name, cmd)
	local i = 1
	local s = _G["SLASH_" .. name .. i]
	while s do
		if strupper(s) == cmd then return true end
		i = i + 1
		s = _G["SLASH_" .. name .. i]
	end
	return false
end

-- Emotes des Spiels: ob eines genau cmd heisst, sonst die ersten vier, die so anfangen. Zu manchen gibt es nur noch den
-- Befehl; ohne TOKEN kennt das Spiel sie nicht.
function T.emotes(cmd)
	local near = {}
	for i = 1, MAXEMOTEINDEX do
		local j = 1
		local s = _G["EMOTE" .. i .. "_TOKEN"] and _G["EMOTE" .. i .. "_CMD" .. j]
		local first = s
		while s do
			if strupper(s) == cmd then return true end
			j = j + 1
			s = _G["EMOTE" .. i .. "_CMD" .. j]
		end
		if first and #cmd > 1 and strupper(first):sub(1, #cmd) == cmd then near[#near + 1] = first end
	end
	table.sort(near)
	return false, table.concat(near, ", ", 1, math.min(4, #near))
end

-- Was hinter einem Befehl steckt: eine Kanalart (bei /2 mit der Nummer), CMD fuer alles andere, nil fuer unbekannt, dann mit
-- aehnlichen Emotes. Die Verzeichnisse des Clients werden dabei nur gelesen: Fuellt ein Addon sie, sperrt der Client im
-- Bosskampf auch getippte Befehle.
function T.command(word)
	local no = word:match("^/(%d+)$")
	if no then return "CHANNEL", tonumber(no) end
	local cmd = strupper(word)
	if IsSecureCmd(cmd) then return "CMD" end
	for _, kind in ipairs(T.KINDS) do
		if slash(kind, cmd) then return (kind == "SMART_WHISPER" or kind == "REPLY") and "WHISPER" or kind end
	end
	if hash_SlashCmdList[cmd] then return "CMD" end
	for name in pairs(SlashCmdList) do
		if slash(name, cmd) then return "CMD" end
	end
	local known, near = T.emotes(cmd)
	return known and "EMOTE" or nil, near
end

-- Wohin ein Text geht, als Zeile mit ihrer Farbe.
function T.where(text)
	local word, kind, no = text:match("^/%S*"), nil, nil
	if word then
		kind, no = T.command(word)
		if not kind then return "Unbekannter Befehl", { r = 1, g = 0.3, b = 0.3 } end
	else
		local box = K.box()
		kind, no = K.current(box)
		local name = kind == "WHISPER" and K.plain(box:GetTellTarget())
		if name then return "An " .. name, ChatTypeInfo.WHISPER end
	end
	if no then
		for _, e in ipairs(K.all()) do
			if e.no == no then return "In " .. e.name, K.color(e) end
		end
		return "In Kanal " .. no, ChatTypeInfo.CHANNEL
	end
	return T.TO[kind] or "In den eingestellten Kanal", ChatTypeInfo[kind or "SAY"] or { r = 1, g = 0.82, b = 0 }
end

---------------------------------------------------------------- Klick

-- Das Spiel nimmt den Kanal immer aus dem Feld des ersten Chatfensters. Schreibt der Spieler gerade in einem anderen, bekommt
-- jenes ihn fuer diesen einen Klick geliehen. Ebenso, wenn es Gruppe oder Gilde nicht mehr gibt: Dann gilt Sagen, wie beim
-- Oeffnen des Felds. Einen verborgenen Namen (Bosskampf) darf ein Addon nicht weitergeben; die Nachricht geht dann an
-- niemanden statt an den Falschen.
function T.before(_, which)
	if which ~= "LeftButton" then return end
	local box, first, plain = K.box(), DEFAULT_CHAT_FRAME.editBox, K.plain
	local kind = plain(box:GetChatType())
	if K.current(box) == "SAY" then kind = "SAY" end
	if box == first and (not kind or kind == first:GetChatType()) then return end
	local lend, old = { chatType = kind or "WHISPER" }, {}
	if kind == "CHANNEL" then lend.channelTarget = box:GetChannelTarget() end
	if lend.chatType:find("WHISPER") then lend.tellTarget = plain(box:GetTellTarget()) or "" end
	for name, value in pairs(lend) do
		old[name] = plain(first:GetAttribute(name))
		first:SetAttribute(name, value)
	end
	C_Timer.After(0, function()
		for name in pairs(lend) do first:SetAttribute(name, old[name]) end
	end)
end

function T.tip(b)
	local text = strtrim(b:GetAttribute("*macrotext1")) -- was der Knopf wirklich sendet, auch wenn im Kampf Neues wartet
	local line, c = T.where(text)
	local over = K.up and K.bar:IsShown() and K.bar or T.bar -- die Kanalknoepfe koennen darueber stehen
	GameTooltip:SetOwner(b, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("BOTTOMRIGHT", over, "TOPRIGHT", 0, 4)
	GameTooltip:AddLine(line, c.r, c.g, c.b)
	GameTooltip:AddLine(text, 1, 1, 1, true)
	GameTooltip:AddLine("Klick: senden. Rechtsklick: ändern.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

---------------------------------------------------------------- Leiste

local function button(i)
	local b = CreateFrame("Button", nil, T.bar, "SecureActionButtonTemplate")
	b:SetSize(T.SIZE, T.SIZE)
	b:SetHitRectInsets(-T.GAP / 2, -T.GAP / 2, -T.GAP / 2, -T.GAP / 2) -- zwischen den Bildern faellt kein Klick in die Welt
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetAttribute("useOnKeyDown", false) -- sonst wartet der Client auf das Druecken und der Klick verpufft
	b:SetAttribute("*type1", "macro") -- der Stern: auch mit Umschalt, Strg und Alt
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.glow = b:CreateTexture(nil, "HIGHLIGHT")
	b.glow:SetAllPoints()
	b.glow:SetBlendMode("ADD")
	b.glow:SetAlpha(0.45)
	b:SetScript("OnMouseDown", function() b.icon:SetVertexColor(0.65, 0.65, 0.65) end)
	b:SetScript("OnMouseUp", function() b.icon:SetVertexColor(1, 1, 1) end)
	b:SetScript("OnEnter", T.tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("PreClick", T.before)
	b:SetScript("PostClick", function(_, which)
		if which == "RightButton" then T.open(i) end
	end)
	return b
end

function T.build()
	T.bar, T.buttons = CreateFrame("Frame", "SarevocSoftGuiderTexte", UIParent), {}
	T.bar:SetFrameStrata("MEDIUM")
	T.bar:SetFrameLevel(K.LEVEL)
	for i = 1, T.MAX do T.buttons[i] = button(i) end
	hooksecurefunc("FCFDock_CalculateTabSize", T.soon) -- laeuft, wenn sich an den Reitern etwas aendert
	ChatFrame1:HookScript("OnSizeChanged", T.soon)
	EventRegistry:RegisterCallback("EditMode.Exit", T.soon, T)
end

-- In der Zeile der Reiter, buendig mit dem rechten Rand des Chats; reichen die Reiter bis hierher, eine Zeile hoeher. Woran
-- gesicherte Knoepfe haengen, das sperrt der Client im Kampf mit. Die Leiste haengt deshalb nicht am Chatfenster, sondern
-- steht an der Stelle, die hier ausgemessen wird. T.high ist ihre Oberkante ueber dem Chat, fuer die Kanalknoepfe.
function T.place(list)
	local bar, bg, step = T.bar, ChatFrame1Background, T.SIZE + T.GAP
	local x, y = bg:GetRight(), math.max(bg:GetTop() or 0, ChatFrame1EditBox:GetTop() or 0)
	if not x then return end
	local per = math.max(1, math.floor((bg:GetWidth() + T.GAP) / step)) -- so viele passen in eine Reihe
	local width, height = math.min(#list, per) * step - T.GAP, math.ceil(#list / per) * step - T.GAP
	local up = K.tabsEnd() > x - width and 2 + K.TABS or 2
	bar:SetSize(width, height)
	bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y + up)
	for i, b in ipairs(list) do
		b:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) % per * step, -math.floor((i - 1) / per) * step)
	end
	return up + height
end

function T.show(on)
	local list, high = {}, nil
	for i, b in ipairs(T.buttons) do
		local icon, text = T.get(i)
		if text ~= "" then
			list[#list + 1] = b
			-- Zeilen mit # oder - am Anfang haelt das Spiel in einem Makro fuer Anmerkungen; ein Leerzeichen davor hilft
			b:SetAttribute("*macrotext1", (text:gsub("^[#-]", " %0")))
			T.paint(b.icon, icon)
			T.paint(b.glow, icon)
		end
		b:SetShown(text ~= "")
	end
	on = on and #list > 0
	if on then high = T.place(list) end
	T.bar:SetShown(on)
	if high ~= T.high then
		T.high = high
		X.chanRefresh() -- stehen die Kanalknoepfe auch oben, ruecken sie darueber
	end
end

function T.refresh()
	local on = X.showText and X.showText() and not (X.originalActive and X.originalActive()) and true or false
	T.due = inFight() or nil
	if not T.due then
		if on and not T.bar then T.build() end
		if T.bar then T.show(on) end
	end
	if T.win and T.win:IsShown() then T.fill() end
end
X.textRefresh = T.refresh

-- Viele Ereignisse kommen im Schwung, etwa beim Einloggen; einmal kurz danach reicht.
function T.soon()
	if T.wait then return end
	T.wait = true
	C_Timer.After(0.1, function()
		T.wait = nil
		T.refresh()
	end)
end

---------------------------------------------------------------- Fenster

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

for _, name in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED",
	"DISPLAY_SIZE_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED" }) do
	ev:RegisterEvent(name)
end
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		T.refresh()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if T.due then T.refresh() end
	else
		T.soon()
	end
end)

-- Textleiste.lua (ab 1.51.0): die Leiste mit den Emote- und Textknoepfen, bis zu drei Reihen kleiner Bilder, ab Werk
-- zwei. Unter der Maus steht, was ein Klick sendet und wohin. Vor der obersten Reihe sitzen zwei weitere Felder: der
-- Griff, an dem sich die Leiste verschieben laesst, und die Flagge, die zwischen deutschen und englischen Texten
-- umschaltet. Die Knoepfe stehen in der Reihenfolge ihrer Plaetze (Texte.lua), ohne Luecken, die ersten zwoelf unten.
--
-- Ab Werk steht die Leiste am Chatfenster, rechts neben den Reitern, und geht mit ihm mit. Einmal am Griff gezogen,
-- bleibt sie, wo der Spieler sie hinstellt; zurueck an den Chat geht es im Fenster (Textfenster.lua).
--
-- Die Knoepfe sind gesichert. Bauen, zeigen, verschieben und neu belegen geht deshalb nur ausserhalb des Kampfes; was
-- darin geaendert wird, gilt danach. Nur die Sprache wechselt auch im Kampf: Jeder Knopf traegt beide Texte bei sich,
-- und die Flagge tauscht sie in gesichertem Code des Spiels aus (SWITCH). Ein- und ausgeschaltet wird die Leiste ueber
-- ns.Menu.showText (Hauptdatei, S().textBar). Was die Knoepfe senden, steht in Texte.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T = X.kanal, X.texte -- Chat.lua, Texte.lua

local ev = CreateFrame("Frame")

local function inFight() return InCombatLockdown() and true or false end

-- Der Platz, an den der Spieler die Leiste gezogen hat; nichts, solange sie am Chat steht.
function T.spot()
	local d = T.store("textLeiste")
	if type(d.x) == "number" and type(d.y) == "number" then return d.x, d.y end
end

---------------------------------------------------------------- Hinweise

-- Der Hinweis steht ueber der Leiste. Hat sie der Spieler in die obere Haelfte des Bildschirms gezogen, steht er
-- darunter.
local function tipAt(f)
	local free = T.spot() ~= nil
	GameTooltip:SetOwner(f, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	if free and (T.bar:GetTop() or 0) > UIParent:GetHeight() / 2 then
		GameTooltip:SetPoint("TOPRIGHT", T.bar, "BOTTOMRIGHT", 0, -4)
	else
		local channels = not free and K.up and K.bar:IsShown() -- dann stehen die Kanalknoepfe darueber
		GameTooltip:SetPoint("BOTTOMRIGHT", channels and K.bar or T.bar, "TOPRIGHT", 0, 4)
	end
end

function T.tip(b)
	local raw = b:GetAttribute("*macrotext1") -- was der Knopf wirklich sendet, auch wenn im Kampf Neues wartet
	local text = strtrim(raw)
	local line, c = T.where(text)
	tipAt(b)
	GameTooltip:AddLine(line, c.r, c.g, c.b)
	GameTooltip:AddLine(text, 1, 1, 1, true)
	if b.meaning and raw == b:GetAttribute("english") then
		GameTooltip:AddLine("Heißt: " .. b.meaning, 0.65, 0.85, 1, true)
	end
	GameTooltip:AddLine("Klick: senden. Rechtsklick: ändern.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

local function gripTip()
	tipAt(T.grip)
	GameTooltip:AddLine("Leiste verschieben", 1, 0.82, 0)
	GameTooltip:AddLine("Linke Maustaste halten und ziehen. Alle Knöpfe gehen mit, die Stelle bleibt gespeichert.",
		1, 1, 1, true)
	if inFight() then GameTooltip:AddLine("Im Kampf ist das gesperrt.", 1, 0.5, 0.25, true) end
	GameTooltip:AddLine("Rechtsklick: Bilder und Texte festlegen"
		.. (T.spot() and " oder die Leiste wieder an den Chat setzen." or "."), 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

local function flagTip()
	local now, other = "Deutsch", "Englisch"
	if T.english() then now, other = other, now end
	tipAt(T.flag)
	GameTooltip:AddLine("Die Textknöpfe senden " .. now, 1, 0.82, 0)
	GameTooltip:AddLine("Klick: auf " .. other .. " umschalten.", 1, 1, 1, true)
	GameTooltip:AddLine("Emotes bleiben gleich. Rechtsklick: Bilder und Texte festlegen.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

---------------------------------------------------------------- Felder

-- Ein Feld der Leiste: ein Bild, das unter der Maus leuchtet und beim Druecken dunkler wird.
local function tile(template)
	local b = CreateFrame("Button", nil, T.bar, template)
	b:SetSize(T.SIZE, T.SIZE)
	local half = -T.GAP / 2 -- zwischen den Bildern faellt kein Klick in die Welt
	b:SetHitRectInsets(half, half, half, half)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.glow = b:CreateTexture(nil, "HIGHLIGHT")
	b.glow:SetAllPoints()
	b.glow:SetBlendMode("ADD")
	b.glow:SetAlpha(0.45)
	b:SetScript("OnMouseDown", function() b.icon:SetVertexColor(0.65, 0.65, 0.65) end)
	b:SetScript("OnMouseUp", function() b.icon:SetVertexColor(1, 1, 1) end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

-- b.place, der Platz zu diesem Knopf, wechselt mit der Auswahl (T.show).
local function button()
	local b = tile("SecureActionButtonTemplate")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetAttribute("useOnKeyDown", false) -- sonst wartet der Client auf das Druecken und der Klick verpufft
	b:SetAttribute("*type1", "macro") -- der Stern: auch mit Umschalt, Strg und Alt
	b:SetScript("OnEnter", T.tip)
	b:SetScript("PreClick", T.before)
	b:SetScript("PostClick", function(_, which)
		if which == "RightButton" then T.open(b.place) end
	end)
	return b
end

---------------------------------------------------------------- Griff

local GRIP = "Interface\\AddOns\\SarevocSoftGuider\\Griff.tga" -- gezeichnet von tools/griffbild.py
local GRIP_USED = 0.75 -- so viel des Blatts nimmt das Bild ein, von links oben

local function dragStart()
	if inFight() then gripTip(); return end -- der Hinweis sagt, warum nichts passiert
	T.dragging = true
	GameTooltip:Hide()
	T.bar:StartMoving()
end

-- Gemerkt wird die rechte untere Ecke: Kommen Knoepfe dazu oder fallen weg, bleibt die untere Reihe stehen.
function T.dragStop()
	if not T.dragging then return end
	T.dragging = nil
	T.bar:StopMovingOrSizing()
	T.bar:SetUserPlaced(false) -- den Platz merkt sich der SoftGuider, nicht der Client
	local d = T.store("textLeiste")
	d.x, d.y = T.bar:GetRight() or d.x, T.bar:GetBottom() or d.y
	T.refresh()
end

-- Zurueck an den Chat.
function T.home()
	local d = T.store("textLeiste")
	d.x, d.y = nil, nil
	T.refresh()
end

local function buildGrip()
	local grip = tile()
	for _, t in ipairs({ grip.icon, grip.glow }) do
		t:SetTexture(GRIP)
		t:SetTexCoord(0, GRIP_USED, 0, GRIP_USED)
	end
	grip:RegisterForDrag("LeftButton")
	grip:RegisterForClicks("RightButtonUp")
	grip:SetScript("OnEnter", gripTip)
	grip:SetScript("OnDragStart", dragStart)
	grip:SetScript("OnDragStop", T.dragStop)
	grip:SetScript("OnHide", T.dragStop) -- verschwindet die Oberflaeche beim Ziehen, kaeme OnDragStop nicht mehr
	grip:SetScript("OnClick", function() T.open() end)
	return grip
end

---------------------------------------------------------------- Flagge

-- Laeuft gesichert im Client und darf deshalb auch im Kampf an die Knoepfe: wechselt die Sprache und legt jedem den
-- passenden Text ein. Tabellen und eigene Funktionen sind in so einem Schnipsel nicht erlaubt.
local SWITCH = [[
	if button ~= "LeftButton" then return end
	local english = not self:GetAttribute("en")
	self:SetAttribute("en", english)
	for i = 1, self:GetAttribute("places") do
		local b = self:GetFrameRef("place" .. i)
		b:SetAttribute("*macrotext1", b:GetAttribute(english and "english" or "german"))
	end
]]

local function paintFlag()
	local n = T.english() and T.FLAGS.english or T.FLAGS.german
	T.paint(T.flag.icon, n)
	T.paint(T.flag.glow, n)
end

-- Nach dem Klick: merkt sich, was SWITCH eingestellt hat, und zeigt es.
local function switched(flag, which)
	if which == "RightButton" then T.open(); return end
	T.store("textLeiste").en = flag:GetAttribute("en") or nil
	paintFlag()
	flagTip()
	if T.win and T.win:IsShown() then T.fill() end
end

local function buildFlag()
	local flag = tile("SecureHandlerClickTemplate")
	flag:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	flag:SetAttribute("_onclick", SWITCH)
	flag:SetAttribute("places", #T.buttons)
	for i, b in ipairs(T.buttons) do flag:SetFrameRef("place" .. i, b) end
	flag:SetScript("OnEnter", flagTip)
	flag:SetScript("PostClick", switched)
	return flag
end

---------------------------------------------------------------- Platz

-- Stellt eine Reihe rechtsbuendig auf, bottom ueber dem unteren Rand der Leiste. Was nicht in cols Spalten passt,
-- bricht um, von links gefuellt. Liefert ihre Breite und ihre Oberkante.
local function lay(list, cols, bottom)
	local step = T.SIZE + T.GAP
	local width, top = math.min(#list, cols) * step - T.GAP, bottom + math.ceil(#list / cols) * step - T.GAP
	for i, f in ipairs(list) do
		local x, y = (i - 1) % cols * step - width, top - math.floor((i - 1) / cols) * step
		f:SetPoint("TOPLEFT", T.bar, "BOTTOMRIGHT", x, y)
	end
	return width, top
end

-- Stellt die Leiste auf, rows von unten nach oben: an ihren gemerkten Platz, sonst ueber den Chat, buendig mit dessen
-- rechtem Rand und eine Zeile hoeher, wenn die Reiter bis zu ihr reichen. Woran gesicherte Knoepfe haengen, das sperrt
-- der Client im Kampf mit. Die Leiste haengt deshalb nicht am Chatfenster, sondern steht an der Stelle, die hier
-- ausgemessen wird. Liefert fuer die Kanalknoepfe ihre Oberkante ueber dem Chat, sonst nichts.
function T.place(rows)
	local bar, bg, cols, up = T.bar, ChatFrame1Background, T.ROW, 0
	local x, y = T.spot()
	local free = x ~= nil
	if not free then
		x, y = bg:GetRight(), math.max(bg:GetTop() or 0, ChatFrame1EditBox:GetTop() or 0)
		if not x then return end
		cols = math.max(1, math.floor((bg:GetWidth() + T.GAP) / (T.SIZE + T.GAP))) -- so viele passen ueber den Chat
	end
	local widest, edge, lowest = 0, -T.GAP, nil
	for n, list in ipairs(rows) do
		local width
		-- Griff und Flagge duerfen links ueberstehen
		width, edge = lay(list, n == #rows and cols + 2 or cols, edge + T.GAP)
		widest, lowest = math.max(widest, width), lowest or width
	end
	if not free then up = K.tabsEnd() > x - lowest and 2 + K.TABS or 2 end
	bar:SetSize(widest, edge)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y + up)
	return not free and up + edge or nil
end

---------------------------------------------------------------- Aufbau und Auffrischen

function T.build()
	T.bar, T.buttons = CreateFrame("Frame", "SarevocSoftGuiderTexte", UIParent), {}
	T.bar:SetFrameStrata("MEDIUM")
	T.bar:SetFrameLevel(K.LEVEL)
	T.bar:SetMovable(true)
	T.bar:SetClampedToScreen(true)
	for k = 1, T.BUTTONS do T.buttons[k] = button() end
	T.grip, T.flag = buildGrip(), buildFlag()
	hooksecurefunc("FCFDock_CalculateTabSize", T.soon) -- laeuft, wenn sich an den Reitern etwas aendert
	ChatFrame1:HookScript("OnSizeChanged", T.soon)
	EventRegistry:RegisterCallback("EditMode.Exit", T.soon, T)
end

-- Gibt einem Knopf Bild, Texte und Bedeutung seines Platzes.
local function assign(b)
	local icon = T.get(b.place)
	local german, english, meaning = T.sends(b.place)
	b.meaning = meaning
	b:SetAttribute("german", T.line(german))
	b:SetAttribute("english", T.line(english))
	b:SetAttribute("*macrotext1", T.line(T.english() and english or german))
	T.paint(b.icon, icon)
	T.paint(b.glow, icon)
end

-- T.high ist die Oberkante der Leiste ueber dem Chat; danach richten sich die Kanalknoepfe (Chat.lua).
function T.show(on)
	local places, rows, edge = T.shown(), { {} }, nil
	for k, b in ipairs(T.buttons) do
		b.place = places[k]
		if b.place then
			if #rows[#rows] == T.ROW then rows[#rows + 1] = {} end
			table.insert(rows[#rows], b)
			assign(b)
		end
		b:SetShown(b.place ~= nil)
	end
	table.insert(rows[#rows], 1, T.grip)
	table.insert(rows[#rows], 2, T.flag)
	T.flag:SetAttribute("en", T.english())
	paintFlag()
	on = on and #places > 0 -- ohne einen einzigen Knopf gibt es auch fuer Griff und Flagge nichts zu tun
	if on then edge = T.place(rows) end
	T.bar:SetShown(on)
	if edge ~= T.high then
		T.high = edge
		X.chanRefresh()
	end
end

function T.refresh()
	if T.dragging then return end -- T.dragStop holt es nach
	local on = X.showText and X.showText() and not (X.originalActive and X.originalActive()) and true or false
	T.due = inFight() or nil
	if not T.due then
		if on and not T.bar then T.build() end
		if T.bar then T.show(on) end
	end
	if T.win and T.win:IsShown() then
		T.fill()
		T.placeWin()
	end
	if X.emoteRefresh then X.emoteRefresh() end -- die Liste zum Anhaken (Emotefenster.lua)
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

for _, name in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED" }) do
	ev:RegisterEvent(name)
end
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		T.refresh()
	elseif event == "PLAYER_REGEN_DISABLED" then
		T.dragStop() -- gleich danach sperrt der Client
	elseif event == "PLAYER_REGEN_ENABLED" then
		if T.due then T.refresh() end
	else
		T.soon()
	end
end)

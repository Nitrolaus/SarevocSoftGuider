-- Textleiste.lua (ab 1.51.0, vorher in Texte.lua): die Leiste mit den Emote- und Textknoepfen am Chatfenster, rechts neben den
-- Reitern. Jeder Knopf ist nur ein Bild; unter der Maus steht, was ein Klick sendet und wohin.
--
-- Die Knoepfe sind gesichert. Bauen, zeigen, verschieben und neu belegen geht deshalb nur ausserhalb des Kampfes; was darin
-- geaendert wird, gilt danach. Ein- und ausgeschaltet wird ueber ns.Menu.showText (Hauptdatei, S().textBar). Was die Knoepfe
-- senden, steht in Texte.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local K, T = X.kanal, X.texte -- Chat.lua, Texte.lua

local ev = CreateFrame("Frame")

local function inFight() return InCombatLockdown() and true or false end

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

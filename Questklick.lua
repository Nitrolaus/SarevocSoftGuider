-- Questklick.lua (ab 1.42.0): Ein Doppelklick auf eine Quest in Questies Liste schreibt sie als Link in den Kanal,
-- in den auch die naechste getippte Nachricht ginge. Ein einfacher Klick tut weiter, was in Questie eingestellt ist.
--
-- Eingang sind die Klicks auf Questies Zeilen und auf den gesicherten Knopf, den Questie ausserhalb des Kampfes
-- darueberlegt. Ausgang ist eine Chatnachricht. Das Eingabefeld des Spiels wird dafuer nur gelesen: Oeffnet oder
-- beschreibt es ein Addon, sperrt der Client im Bosskampf auch getippte Nachrichten (siehe Chat.lua).
--
-- Ab Werk oeffnet schon der erste Klick die Karte. Damit sie bei einem Doppelklick nicht aufblitzt, bleibt sie
-- Q.HOLD Sekunden unsichtbar, und an der Maus liegt so lange ein eigener gesicherter Knopf (Q.catch). Er nimmt den
-- zweiten Klick auch dann an, wenn die Karte Questies Liste verdeckt, und drueckt ihren Schliessknopf. Schloesse ein
-- Addon sie selbst, gaelte sie dem Spiel als veraendert und liesse sich im Kampf womoeglich nicht mehr oeffnen.
-- Grenze: Oeffnet man die Karte danach von Hand, zeigt sie noch die Beschreibung dieser Quest.
-- Ein- und ausgeschaltet wird ueber ns.Menu.showQuest (Hauptdatei, S().questChat); aller Zustand liegt in Q.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
local K = X.kanal -- Chat.lua
-- WINDOW: so lange nach dem ersten Klick zaehlt der Druck auf die Taste als zweiter. HOLD: so lange bleibt die Karte
-- unsichtbar. PAUSE: so lange geht dieselbe Quest kein zweites Mal hinaus. SIZE: Kantenlaenge von Q.catch.
local Q = { WINDOW = 0.4, HOLD = 0.2, PAUSE = 1, SIZE = 26, known = {} }
X.questklick = Q

local TAG = "|cff4aa3ffSoftGuider|r: "

local function active()
	return X.showQuest and X.showQuest() and not (X.originalActive and X.originalActive())
end

---------------------------------------------------------------- Nachricht

-- Ob es den nummerierten Kanal hier gerade gibt: Der Handelskanal etwa ruht ausserhalb der Staedte.
local function reachable(no)
	for _, e in ipairs(K.all()) do
		if e.no == no then return not e.away end
	end
	return false
end

-- Sendet wie das Eingabefeld des Spiels, in denselben Kanal und in derselben Sprache. Rueckgabe: nil, oder der Grund,
-- warum nichts hinausging.
function Q.send(text)
	if C_ChatInfo.InChatMessagingLockdown() then
		return "Im Bosskampf nimmt das Spiel keine Nachricht von einem Addon an."
	end
	local box, target = K.box(), nil
	local kind = K.plain(box:GetChatType())
	if K.current(box) == "SAY" then kind = "SAY" end -- Gruppe oder Gilde gibt es nicht mehr
	if kind == "CHANNEL" then
		target = box:GetChannelTarget()
		if not reachable(target) then return "Den eingestellten Kanal gibt es hier gerade nicht." end
	elseif kind == "WHISPER" or kind == "BN_WHISPER" then
		target = K.plain(box:GetTellTarget())
		if target and kind == "BN_WHISPER" then target = BNet_GetBNetIDAccount(target) end
		if not target then return "Zum Flüstern fehlt ein Name." end
	end
	if kind == "BN_WHISPER" then
		C_BattleNet.SendWhisper(target, text)
	else
		C_ChatInfo.SendChatMessage(text, kind, box.languageID, target)
	end
end

local function post(quest)
	local now = GetTime()
	if Q.sent == quest.Id and now - Q.at < Q.PAUSE then return end -- wer viermal klickt, meint es einmal
	Q.sent, Q.at = quest.Id, now
	local why = Q.send(Q.data.GetQuestLink(quest))
	if why then print(TAG .. why) end
end

---------------------------------------------------------------- Karte

-- Q.open gehoert zu einem ersten Klick, der die Karte geoeffnet hat: { quest, alpha }, solange Q.catch daliegt.
local function reveal(open)
	if open.alpha then WorldMapFrame:SetAlpha(open.alpha) end
	open.alpha = nil
end

local function finish(open)
	reveal(open)
	Q.open = nil
	Q.catch:Hide()
end

-- Ruft fn nach sec Sekunden, sofern es dann noch um denselben Klick geht. Liegt die Taste auf dem Knopf, ist der
-- zweite Klick unterwegs, und fn wartet, bis er da ist oder daneben losgelassen wurde.
local function later(sec, open, fn)
	C_Timer.After(sec, function()
		if Q.open ~= open then return end
		if Q.down and IsMouseButtonDown("LeftButton") then return later(0.05, open, fn) end
		fn(open)
	end)
end

local function buildCatch()
	local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	b:SetSize(Q.SIZE, Q.SIZE)
	b:SetFrameStrata("TOOLTIP") -- ueber der Karte
	b:RegisterForClicks("LeftButtonUp")
	b:SetAttribute("useOnKeyDown", false) -- sonst wartet der Client auf das Druecken und der Klick verpufft
	b:SetAttribute("type", "click")
	b:SetAttribute("clickbutton", WorldMapFrameCloseButton)
	b:SetScript("OnMouseDown", function() Q.down = true end)
	b:SetScript("PreClick", function()
		Q.first = nil
		if active() then post(Q.open.quest) end
	end)
	b:SetScript("PostClick", function() finish(Q.open) end)
	return b
end

-- Der erste Klick hat gerade die Karte geoeffnet. Das kann lange dauern, deshalb laufen die Fristen erst ab dem
-- naechsten Bild.
local function cover(quest)
	if InCombatLockdown() then return end
	if Q.open then finish(Q.open) end -- die Karte ging inzwischen zu und wieder auf; gemerkt wird sie nur sichtbar
	Q.catch = Q.catch or buildCatch()
	local open = { quest = quest, alpha = WorldMapFrame:GetAlpha() }
	local x, y = GetCursorPosition()
	local k = UIParent:GetEffectiveScale()
	Q.open, Q.down = open, nil
	C_Timer.After(0, function()
		later(Q.HOLD, open, reveal)
		later(Q.WINDOW, open, finish)
	end)
	Q.catch:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k, y / k)
	Q.catch:Show()
	WorldMapFrame:SetAlpha(0)
end

---------------------------------------------------------------- Klicks

local function mapShown() return WorldMapFrame and WorldMapFrame:IsShown() end

-- Merkt sich beim Druecken, welche Quest unter der Maus liegt und ob die Karte schon offen ist. Nach dem Klick kann
-- beides anders sein: Er oeffnet die Karte oder nimmt, je nach Einstellung in Questie, die Quest aus der Liste.
local function pressed(line)
	Q.press = { quest = line.onClickMode == "quest" and line.Quest or nil, map = mapShown(), at = GetTime() }
end

-- Nach dem Klick auf eine Zeile oder auf Questies Knopf darueber.
local function clicked(_, button)
	local press, first = Q.press, Q.first
	Q.press, Q.first = nil, nil
	if button ~= "LeftButton" or not (press and press.quest) or IsModifierKeyDown() or not active() then return end
	-- Ohne first.at ist seit dem ersten Klick noch kein neues Bild erschienen.
	if first and first.id == press.quest.Id and not (first.at and press.at - first.at > Q.WINDOW) then
		return post(press.quest)
	end
	first = { id = press.quest.Id }
	Q.first = first
	C_Timer.After(0, function() first.at = GetTime() end)
	if mapShown() and not press.map then cover(press.quest) end
end

-- Questie meldet mit Attach die Zeile, auf der die Maus steht. Zeilen und Knopf entstehen erst nach und nach; jede
-- bekommt ihre Lauscher, wenn die Maus sie zum ersten Mal erreicht.
local function hovered(line)
	Q.line = line
	if not Q.known[line] then
		Q.known[line] = true
		line:HookScript("OnMouseDown", pressed)
		line:HookScript("PostClick", clicked)
	end
	local over = Questie_QuestLogButton
	if over and not Q.known[over] then
		Q.known[over] = true
		over:HookScript("OnMouseDown", function() pressed(Q.line) end)
		over:HookScript("PostClick", clicked)
	end
end

-- Fehlt Questie oder kennt seine Fassung diese Stellen nicht, bleibt alles, wie es ist.
local function install()
	if not (QuestieLoader and QuestieLoader.ImportModule) then return end
	local button = QuestieLoader:ImportModule("TrackerQuestLogButton")
	Q.data = QuestieLoader:ImportModule("TrackerData")
	if button.Attach and Q.data.GetQuestLink then hooksecurefunc(button, "Attach", hovered) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		install()
	elseif Q.open then
		finish(Q.open) -- gleich ist der Knopf gesperrt, dann bliebe er liegen
	end
end)

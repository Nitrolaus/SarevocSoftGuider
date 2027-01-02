-- Texte.lua (ab 1.38.0): was die Emote- und Textknoepfe am Chatfenster senden. Hier stehen die Plaetze mit Bild und Text, das
-- Erkennen der Befehle und der geliehene Kanal beim Klick. Die Leiste selbst baut Textleiste.lua, das Fenster zum Aendern
-- Textfenster.lua; alle drei teilen sich die Tabelle T (ns.Menu.texte).
--
-- Im Bosskampf sperrt der Client Nachrichten, die ein Addon sendet. Deshalb ist jeder Knopf ein SecureActionButton mit einer
-- Makrozeile, und gesendet wird vom Spiel selbst. Ein Text ohne Schraegstrich geht dabei in den Kanal des Eingabefelds, also
-- in den, den die Kanalknoepfe hervorheben (Chat.lua).
-- Die Bilder sind selbst gezeichnet (tools\bilder.py).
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

-- Merker, fuer das Konto: SarevocSoftGuiderDB.texte[Platz] = { icon, text }, nur wo er von ab Werk abweicht. Ein leerer Text
-- heisst: Der Platz ist frei, und sein Knopf fehlt.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.texte
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.texte = d end
	return d
end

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

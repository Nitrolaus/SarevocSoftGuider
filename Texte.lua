-- Texte.lua (ab 1.38.0): was die Emote- und Textknoepfe am Chatfenster senden. Hier stehen die Plaetze mit Bild und
-- Text in beiden Sprachen, das Erkennen der Befehle und der geliehene Kanal beim Klick. Die Leiste selbst baut
-- Textleiste.lua, das Fenster zum Aendern Textfenster.lua; alle drei teilen sich die Tabelle T (ns.Menu.texte). Was
-- davon auf der Leiste steht, hakt der Spieler in einer Liste an (Emotes.lua, Emotefenster.lua).
--
-- Im Bosskampf sperrt der Client Nachrichten, die ein Addon sendet. Deshalb ist jeder Knopf ein SecureActionButton
-- mit einer Makrozeile, und gesendet wird vom Spiel selbst. Ein Text ohne Schraegstrich geht dabei in den Kanal des
-- Eingabefelds, also in den, den die Kanalknoepfe hervorheben (Chat.lua).
-- Die Bilder sind selbst gezeichnet (tools\bilder.py).
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
local K = X.kanal -- Chat.lua
-- SIZE: Kantenlaenge eines Bilds, GAP: Abstand, ROW: Knoepfe je Reihe, BUTTONS: so viele fasst die Leiste, MAX: Zahl
-- der Plaetze. Ein abgewaehlter Text behaelt seinen Platz, deshalb gibt es mehr Plaetze als Knoepfe.
local T = { SIZE = 22, GAP = 3, ROW = 12, BUTTONS = 36, MAX = 60 }
X.texte = T

-- Bilder.tga: 512 x 512 Punkte, darin von links oben 8 Bilder je Reihe zu 48 x 48. Gemerkt wird die Nummer eines
-- Bilds, neue kommen deshalb nur hinten dazu. Die zwei Flaggen liegen auf den letzten Feldern des Blatts und stehen
-- nicht zur Wahl.
T.FILE = "Interface\\AddOns\\SarevocSoftGuider\\Bilder.tga"
T.NAMES = { "Lächeln", "Lachen", "Zwinkern", "Kuss", "Weinen", "Wütend", "Staunen", "Schlafen",
	"Winken", "Daumen hoch", "Klatschen", "Herz", "Musik", "Jubel", "Zauberhut", "Pfeil",
	"Sprechblase", "Frage", "Ausruf", "Haken", "Kreuz", "Uhr", "Krug", "Stern",
	"Schwerter", "Schild", "Heilung", "Mana", "Totenkopf", "Münzen", "Brot", "Portal",
	"Stopp", "Pokal", "Sonne", "Mond", "Haus", "Geschenk", "Herzaugen", "Clown",
	"Nicken", "Kopfschütteln", "Huhn", "Lokomotive", "Wolke", "Pfeifen", "Seufzen", "Gähnen",
	"Langeweile", "Rettungsring", "Pflaster", "Leerer Trank", "Sanduhr", "Zielscheibe", "Flamme", "Stiefel",
	"Salut", "Bizeps", "Zeigehand", "Löwe", "Gefaltete Hände", "Knien", "Hocker", "Keule",
	"Schüchtern", "Achselzucken", "Zunge", "Weiße Fahne", "Krone", "Umarmen", "Strahlen", "Bedauern",
	"Stirnklatschen", "Glühbirne", "Abklatschen" }
T.FLAGS = { german = 79, english = 80 }
T.BUBBLE = 17 -- das Bild eines neuen Texts, bis der Spieler ein anderes waehlt

-- Ab Werk je Platz: Bild, deutscher Text, englischer Text. Emotes uebersetzt das Spiel selbst. Der letzte davon
-- bittet um einfaches Englisch und hat deshalb keinen deutschen Text; sein vierter Wert sagt, was der englische
-- heisst. Die uebrigen Plaetze sind frei.
T.FACTORY = {
	{ 9, "/winken" }, { 12, "/danken" }, { 2, "/lachen" }, { 13, "/tanzen" }, { 14, "/jubeln" }, { 15, "/verbeugen" },
	{ 17, "Hallo zusammen!", "Hi everyone!" },
	{ 20, "Bin bereit.", "I'm ready." },
	{ 28, "Mana knapp.", "Low on mana." },
	{ 22, "Bin gleich wieder da.", "Be right back." },
	{ 24, "Glückwunsch!", "Congrats!" },
	{ 10, "Danke für die Gruppe, bis bald!", "Thanks for the group, see you!" },
	{ 11, "/klatschen" }, { 3, "/zwinkern" }, { 5, "/weinen" },
	{ 33, "Wartet bitte kurz.", "Please wait a moment." },
	{ 27, "Brauche bitte Heilung.", "Need a heal, please." },
	{ 19, "Achtung, da kommen noch welche!", "Careful, adds incoming!" },
	{ 7, "Sorry, mein Fehler.", "Sorry, my bad." },
	{ 34, "Gut gemacht!", "Well done!" },
	{ 31, "Wer möchte Wasser oder Brot?", "Anyone need water or food?" },
	{ 1, "Ja, gerne.", "Yes, sure." },
	{ 21, "Nein, danke.", "No, thanks." },
	{ 18, "", "My English is not great, simple words please.",
		"Mein Englisch ist nicht so gut, bitte einfache Worte." },
}
for i = #T.FACTORY + 1, T.MAX do T.FACTORY[i] = { T.BUBBLE, "" } end

-- Merker, fuer das Konto, in SarevocSoftGuiderDB[key]:
-- texte[Platz] = { icon, text, en, off }, nur wo ein Platz von ab Werk abweicht. text ist der deutsche Text. en, der
--   englische, fehlt, solange der Spieler keinen eigenen schreibt. Sind beide leer, ist der Platz frei. off ist wahr,
--   solange der Spieler ihn abgewaehlt hat: Bild und Text bleiben, der Knopf fehlt.
-- textLeiste = { x, y, en }: x und y sind die rechte untere Ecke der frei gestellten Leiste; ohne sie steht sie am
--   Chat. en ist wahr, solange die Knoepfe Englisch senden.
function T.store(key)
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB[key]
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB[key] = d end
	return d
end

-- Das Englische ab Werk, solange es zum deutschen Text passt: Zu einem eigenen Text waere es falsch.
local function translation(i, text)
	local f = T.FACTORY[i]
	return (f[2] == "" or text == f[2]) and f[3] or ""
end

-- Bild, deutscher und englischer Text eines Platzes, dazu der englische noch einmal, wenn der Spieler ihn selbst
-- schrieb.
function T.get(i)
	local e, f = T.store("texte")[i], T.FACTORY[i]
	if type(e) ~= "table" then return f[1], f[2], f[3] or "" end
	local text = type(e.text) == "string" and e.text or f[2]
	local own = type(e.en) == "string" and e.en or nil
	return T.NAMES[e.icon] and e.icon or f[1], text, own or translation(i, text), own
end

-- Ohne en richtet sich der englische Text nach dem deutschen. Ein abgewaehlter Platz bleibt es, auch wenn sich sein
-- Text aendert.
function T.set(i, icon, text, en)
	local f, off = T.FACTORY[i], T.hidden(i) or nil
	if en == translation(i, text) then en = nil end
	local factory = icon == f[1] and text == f[2] and not en and not off
	T.store("texte")[i] = not factory and { icon = icon, text = text, en = en, off = off } or nil
	T.refresh()
end

-- Was ein Platz auf Deutsch und was er auf Englisch sendet; fehlt ein Text, gilt der andere fuer beides. Dazu die
-- deutsche Bedeutung des englischen Texts, soweit bekannt.
function T.sends(i)
	local _, text, en = T.get(i)
	local f = T.FACTORY[i]
	if en == "" then return text, text end
	if text == "" then return en, en, en == f[3] and f[4] or nil end
	return text, en, text ~= en and text or nil
end

-- Ob der Spieler einen Platz abgewaehlt hat. Ein leerer zaehlt nicht: Was dort neu hinkommt, bekommt einen Knopf.
function T.hidden(i)
	local e = T.store("texte")[i]
	return type(e) == "table" and e.off == true and T.sends(i) ~= ""
end

function T.hide(i, off)
	local d = T.store("texte")
	local e = type(d[i]) == "table" and d[i] or {}
	e.off = off or nil
	d[i] = next(e) ~= nil and e or nil
	T.refresh()
end

-- Die Plaetze mit Knopf, in der Reihenfolge der Leiste. Sind es mehr als T.BUTTONS, fehlen die letzten.
function T.shown()
	local list = {}
	for i = 1, T.MAX do
		if T.sends(i) ~= "" and not T.hidden(i) then list[#list + 1] = i end
	end
	return list
end

-- Der erste freie Platz, nichts, wenn alle belegt sind.
function T.free()
	for i = 1, T.MAX do
		if T.sends(i) == "" then return i end
	end
end

function T.english() return T.store("textLeiste").en == true end

-- Zeilen mit # oder - am Anfang haelt das Spiel in einem Makro fuer Anmerkungen; ein Leerzeichen davor hilft.
function T.line(text) return (text:gsub("^[#-]", " %0")) end

function T.paint(t, n)
	local x, y = (n - 1) % 8 * 48, math.floor((n - 1) / 8) * 48
	t:SetTexture(T.FILE)
	t:SetTexCoord(x / 512, (x + 48) / 512, y / 512, (y + 48) / 512)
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

-- Was hinter einem Befehl steckt: eine Kanalart (bei /2 mit der Nummer), CMD fuer alles andere, nil fuer unbekannt,
-- dann mit aehnlichen Emotes. Die Verzeichnisse des Clients werden dabei nur gelesen: Fuellt ein Addon sie, sperrt
-- der Client im Bosskampf auch getippte Befehle.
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

-- Das Spiel nimmt den Kanal immer aus dem Feld des ersten Chatfensters. Schreibt der Spieler gerade in einem
-- anderen, bekommt jenes ihn fuer diesen einen Klick geliehen. Ebenso, wenn es Gruppe oder Gilde nicht mehr gibt:
-- Dann gilt Sagen, wie beim Oeffnen des Felds. Einen verborgenen Namen (Bosskampf) darf ein Addon nicht
-- weitergeben; die Nachricht geht dann an niemanden statt an den Falschen.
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

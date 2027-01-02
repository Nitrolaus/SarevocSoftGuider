-- Emotes.lua (ab 1.52.0): die Auswahl, aus der sich der Spieler Emotes und Texte fuer die Leiste am Chat anhakt.
-- Hier stehen die Emotes, die zur Wahl stehen, und was ein Haken bewirkt. Das Fenster dazu baut Emotefenster.lua, die
-- Plaetze mit Bild und Text gehoeren Texte.lua.
--
-- Die Liste nennt nur die Kennung eines Emotes. Seinen Befehl kennt der Client in der eigenen Sprache, etwa
-- EMOTE102_TOKEN = "WAVE" und EMOTE102_CMD1 = "/winken". Ob die Figur spricht oder sich bewegt, stammt aus den Daten
-- des Clients 1.60.1.71619 (EmotesText, Emotes, EmotesTextSound); als Stimme zaehlt nur, was alle Voelker haben.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
local X = ns.Menu
local T = X.texte -- Texte.lua

local E = {}
X.emotes = E

-- Je Gruppe die Ueberschrift, die Zeile unter der Maus und die Emotes: Kennung, Nummer des Bilds, Name.
E.GROUPS = {
	{ title = "Mit Stimme", hint = "Deine Figur spricht dazu.", list = {
		{ "HELLO", 35, "Hallo" }, { "BYE", 36, "Tschüss" }, { "THANK", 12, "Danken" },
		{ "WELCOME", 37, "Willkommen" }, { "CONGRATULATE", 38, "Gratulieren" }, { "CHEER", 14, "Jubeln" },
		{ "LAUGH", 2, "Lachen" }, { "CRY", 5, "Weinen" }, { "KISS", 4, "Küssen" }, { "FLIRT", 39, "Flirten" },
		{ "JOKE", 40, "Witz erzählen" }, { "NOD", 41, "Nicken" }, { "NO", 42, "Nein" },
		{ "WHISTLE", 46, "Pfeifen" }, { "YAWN", 48, "Gähnen" }, { "SIGH", 47, "Seufzen" },
		{ "BORED", 49, "Langeweile" }, { "CHICKEN", 43, "Huhn" }, { "TRAIN", 44, "Zug" },
		{ "RASP", 45, "Pups" }, { "HELPME", 50, "Hilfe rufen" }, { "HEALME", 51, "Heilt mich" },
		{ "OOM", 52, "Kein Mana" }, { "WAIT", 53, "Warten" }, { "FOLLOW", 16, "Folgt mir" },
		{ "INCOMING", 29, "Feinde kommen" }, { "CHARGE", 25, "Sturmangriff" },
		{ "ATTACKMYTARGET", 54, "Ziel angreifen" }, { "OPENFIRE", 55, "Feuer frei" }, { "FLEE", 56, "Fliehen" },
	} },
	{ title = "Mit Bewegung", hint = "Deine Figur bewegt sich dazu.", list = {
		{ "WAVE", 9, "Winken" }, { "BOW", 15, "Verbeugen" }, { "DANCE", 13, "Tanzen" },
		{ "CLAP", 11, "Klatschen" }, { "SALUTE", 57, "Salutieren" }, { "POINT", 59, "Zeigen" },
		{ "FLEX", 58, "Muskeln zeigen" }, { "ROAR", 60, "Brüllen" }, { "SHY", 65, "Schüchtern" },
		{ "SHRUG", 66, "Achselzucken" }, { "RUDE", 67, "Unhöflich" }, { "ANGRY", 6, "Wütend" },
		{ "BEG", 30, "Betteln" }, { "PRAY", 61, "Beten" }, { "KNEEL", 62, "Knien" }, { "SIT", 63, "Sitzen" },
		{ "SLEEP", 8, "Schlafen" }, { "EAT", 64, "Essen" }, { "DRINK", 23, "Trinken" },
		{ "SURRENDER", 68, "Ergeben" }, { "VICTORY", 69, "Sieg" },
	} },
	{ title = "Nur Text im Chat", hint = "Erscheint nur als Zeile im Chat.", list = {
		{ "WINK", 3, "Zwinkern" }, { "SMILE", 71, "Lächeln" }, { "HUG", 70, "Umarmen" },
		{ "HIGHFIVE", 75, "Abklatschen" }, { "APOLOGIZE", 72, "Entschuldigen" }, { "READY", 26, "Bereit" },
		{ "IDEA", 74, "Idee" }, { "FACEPALM", 73, "Stirn klatschen" },
	} },
}

local listed = {}
for _, group in ipairs(E.GROUPS) do
	for _, e in ipairs(group.list) do listed[e[1]] = true end
end

---------------------------------------------------------------- Befehle des Clients

local tokens, first -- Befehl in Grossbuchstaben -> Kennung, Kennung -> ihr erster Befehl

-- Nennen zwei Emotes denselben Befehl, gilt wie im Client das spaetere.
local function readCommands()
	tokens, first = {}, {}
	for i = 1, MAXEMOTEINDEX do
		local token, j = _G["EMOTE" .. i .. "_TOKEN"], 1
		local cmd = token and _G["EMOTE" .. i .. "_CMD1"]
		while cmd do
			tokens[strupper(cmd)] = token
			first[token] = first[token] or cmd
			j = j + 1
			cmd = _G["EMOTE" .. i .. "_CMD" .. j]
		end
	end
end

-- Die Kennung des Emotes, wenn text genau sein Befehl ist.
local function tokenOf(text)
	if not tokens then readCommands() end
	return tokens[strupper(text)]
end

-- Die Kennung des Emotes auf einem Platz. Nichts, wenn dort ein Text steht, auch wenn es nur der englische ist.
local function emoteAt(i)
	local german, english = T.sends(i)
	return german == english and tokenOf(german) or nil
end

-- Der Befehl eines Emotes, nichts, wenn dieser Client es nicht hat.
function E.command(token)
	if not tokens then readCommands() end
	return first[token]
end

---------------------------------------------------------------- Stand

-- Was das Fenster zeigt: on[Kennung] = Platz eines Emotes, das auf der Leiste steht; texts: die Plaetze mit allem
-- anderen, auch die abgewaehlten.
function E.state()
	local on, texts = {}, {}
	for i = 1, T.MAX do
		local token = emoteAt(i)
		if token and listed[token] then
			if not T.hidden(i) then on[token] = on[token] or i end
		elseif T.sends(i) ~= "" then
			texts[#texts + 1] = i
		end
	end
	return on, texts
end

-- Ob kein weiterer Knopf mehr auf die Leiste passt.
function E.full() return #T.shown() >= T.BUTTONS end

---------------------------------------------------------------- Haken

-- Der Platz, den ein Emote ab Werk hat, solange er frei ist: Wer den Haken wegnimmt und wieder setzt, findet es an der
-- alten Stelle.
local function home(token)
	for i, f in ipairs(T.FACTORY) do
		if tokenOf(f[2]) == token and T.sends(i) == "" then return i end
	end
end

-- Nimmt ein Emote von der Leiste, falls es dort steht; sein Platz wird frei. Liefert sonst falsch und den Platz, auf
-- dem es abgewaehlt wartet.
local function remove(token)
	local gone, waiting = false, nil
	for i = 1, T.MAX do
		if emoteAt(i) == token then
			if T.hidden(i) then
				waiting = waiting or i
			else
				T.set(i, T.FACTORY[i][1], "", "")
				gone = true
			end
		end
	end
	return gone, waiting
end

-- Setzt oder nimmt den Haken eines Emotes; icon ist das Bild, mit dem es auf die Leiste kommt. Ist sie voll, bleibt
-- alles, wie es ist.
function E.toggle(token, icon)
	local gone, waiting = remove(token)
	if gone or E.full() then return end
	if waiting then T.hide(waiting, false); return end
	local i = home(token) or T.free()
	if i then T.set(i, icon, E.command(token)) end
end

-- Setzt oder nimmt den Haken eines Texts. Ohne Haken behaelt er Platz, Bild und Wortlaut.
function E.toggleText(i)
	local off = T.hidden(i)
	if not (off and E.full()) then T.hide(i, not off) end
end

-- Macht einen Platz fuer einen neuen Text bereit, nichts, wenn keiner mehr passt.
function E.newText()
	local i = not E.full() and T.free()
	if i then T.set(i, T.BUBBLE, "", "") end
	return i or nil
end

-- Dungeonlauf.lua (ab 1.48.0): haelt die Ortung am Laufen, solange der Spieler in einem Dungeon ist.
--
-- Hier kommen die Teile zusammen: Laufrichtung.lua und Verfolgung.lua lesen das Spiel ab, Ortung.lua rechnet,
-- Dungeonkarte.lua nennt das Stockwerk. Gerechnet wird hoechstens BUDGET Millisekunden je Bild.
-- Eingaben: L.enter beim Betreten, L.frame in jedem Bild, L.leave beim Verlassen.
-- Ergebnis: L.where nennt Ort, Blick und Stockwerk. Fehler gehen an den Aufrufer weiter, der den Besuch dann beendet.
-- Gespeichert: SarevocSoftGuiderDB.dungeonLens, die gelernten Grenzwinkel je Fensterform, und dungeonLog, die
-- Mitschrift des letzten Besuchs. In ihr laesst sich nachrechnen, was war, wenn der Pfeil einmal falsch zeigt.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local O, V, R, K = priv.Ortung, priv.Verfolgung, priv.Laufrichtung, priv.Dungeonkarte
local L = {}
priv.Dungeonlauf = L

local BUDGET = 1 -- Millisekunden Rechenzeit je Bild
local LOOK_AGAIN = 1 -- Sekunden, bis Fenstergroesse und Sichtfeld wieder geprueft werden
local FLOOR_EVERY = 0.5 -- Sekunden zwischen zwei Fragen nach dem Stockwerk
local NOTE_EVERY, NOTES = 3, 400 -- Sekunden zwischen zwei Zeilen der Mitschrift und wie viele hoechstens bleiben

local run -- der laufende Besuch
local deadline = 0

local function spent()
	return debugprofilestop() > deadline
end

local function store(name)
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	if type(SarevocSoftGuiderDB[name]) ~= "table" then SarevocSoftGuiderDB[name] = {} end
	return SarevocSoftGuiderDB[name]
end

-- Gelernte Grenzwinkel dieser Fensterform oder nil; Unbrauchbares aus der Datei zaehlt nicht.
local function lens(form)
	local known = store("dungeonLens")[form]
	if type(known) ~= "table" then return nil end
	if type(known.edge) ~= "number" or type(known.back) ~= "number" or type(known.count) ~= "number" then return nil end
	return known
end

---------------------------------------------------------------- Mitschrift

local function note(now)
	local t, log = run.t, run.log
	log[#log + 1] = ("%.1f;%.1f;%.1f;%.1f;%.3f;%s;%.1f;%d;%d"):format(now, t.north + t.stepsNorth - t.baseNorth,
		t.west + t.stepsWest - t.baseWest, t.height, t.yaw, tostring(run.floor), now - t.at, t.good, t.bad)
	if #log > NOTES then table.remove(log, 1) end
end

local function summary(done, now)
	local v, t, log = done.v, done.t, done.log
	log.instance, log.seconds, log.first = done.map.instance, now - done.since, done.first
	log.reads, log.rounds, log.foreign, log.lag, log.worst = v.reads, v.rounds, v.foreign, v.lag, done.worst
	log.refused = 0
	for _ in pairs(v.refused) do log.refused = log.refused + 1 end
	if t then
		log.form, log.good, log.bad = done.form, t.good, t.bad
		log.edge, log.back, log.count = t.lens.edge, t.lens.back, t.lens.count
	end
end

---------------------------------------------------------------- Anfang und Ende

-- Beginnt einen Besuch. Ergebnis: die Karte oder nil, wenn die Daten diese Instanz nicht kennen.
function L.enter(instance)
	L.leave()
	local map = K.open(instance)
	if not map then return nil end
	R.listen()
	R.forget()
	local new = { map = map, since = GetTime(), checkAt = 0, floorAt = 0, noteAt = 0, worst = 0, log = {} }
	new.area = { homes = K.homes(map) }
	function new.area.plausible(north, west, height) return K.plausible(map, north, west, height) end
	new.eye = { north = new.area.homes[1][1], west = new.area.homes[1][2] }
	store("dungeonLog")
	SarevocSoftGuiderDB.dungeonLog = new.log
	new.v = V.begin(priv.Dungeondaten.NODES, new.eye, function(node, x, y, now, zoom)
		if new.t then O.read(new.t, node, x, y, now, zoom) end
	end)
	run = new
	return map
end

function L.leave()
	local done = run
	if not done then return end
	run = nil
	V.stop(done.v)
	summary(done, GetTime())
end

---------------------------------------------------------------- Takt

-- Legt die Ortung an, sobald das Spiel eine Marke zeigt, und neu, wenn sich das Fenster aendert.
local function prepare(now)
	if now < run.checkAt then return end
	local window, form = V.window()
	if not window then return end
	run.checkAt = now + LOOK_AGAIN
	local old = run.window
	if old and form == run.form and old.x == window.x and old.y == window.y then return end
	run.window, run.form = window, form
	run.t = O.new(window, lens(form), run.area)
	store("dungeonLens")[form] = run.t.lens
end

local function calculate(now)
	local started = debugprofilestop()
	deadline = started + BUDGET
	O.step(run.t, now, spent)
	run.worst = math.max(run.worst, debugprofilestop() - started)
end

local function locate(now)
	local north, west = O.where(run.t)
	if not north then return end
	run.first = run.first or now - run.since
	if now >= run.floorAt then
		run.floorAt = now + FLOOR_EVERY
		run.floor = K.floor(run.map, north, west, GetSubZoneText(), run.floor)
	end
	if now >= run.noteAt then
		run.noteAt = now + NOTE_EVERY
		note(now)
	end
end

-- wanted: Der Ort wird gebraucht, weil der Pfeil zu sehen ist. Sonst schaltet dieses Addon nichts um.
function L.frame(elapsed, wanted)
	if not run then return end
	local now = GetTime()
	prepare(now)
	local t, eye = run.t, run.eye
	if t then
		O.move(t, elapsed, R.heading((O.view(t))))
		local north, west = O.where(t)
		if north then eye.north, eye.west, eye.yaw = north, west, O.view(t) end
	end
	V.step(run.v, now, wanted, not t or O.due(t, now))
	if t then
		calculate(now)
		locate(now)
	end
end

---------------------------------------------------------------- Auskunft

-- Nord, West, Gier der Kamera, Stockwerk (oder nil) und wie viele Sekunden die letzte Bestaetigung her ist.
-- nil, solange der Ort unbekannt ist.
function L.where()
	local north, west = nil, nil
	if run and run.t then north, west = O.where(run.t) end
	if not north then return nil end
	return north, west, O.view(run.t), run.floor, GetTime() - run.t.at
end

-- Fehlt der Ort, weil in Blickrichtung kein Flugpunkt liegt? Dann hilft es, die Kamera zu drehen.
function L.blind()
	return run ~= nil and run.t ~= nil and run.t.blind == true
end

-- Liest gerade ein anderes Addon die Flugpunkte durch?
function L.shared()
	return run ~= nil and V.shared(run.v, GetTime())
end

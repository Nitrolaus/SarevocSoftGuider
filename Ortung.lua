-- Ortung.lua (ab 1.48.0): fuehrt Buch, wo die Figur im Dungeon steht und wohin die Kamera schaut.
--
-- Eingaben: je Bild Tempo und Laufrichtung der Figur (O.move), dazu Ablesungen von Zielmarken (O.read). Das Spiel fragt
-- diese Datei nie selbst, das tun Laufrichtung.lua und Verfolgung.lua.
-- Ergebnis: O.where nennt den Ort der Fuesse in Yards im Koordinatensystem der Instanz, O.view die Blickrichtung,
-- O.due, ob eine neue Runde Ablesungen gebraucht wird.
--
-- Ablauf: Liegen genug frische Ablesungen vor, rechnet Standort.lua die Lage der Kamera aus, verteilt auf mehrere
-- Bilder. Dazwischen zaehlt der Schrittzaehler weiter, und jede einzelne Ablesung stellt den Blick nach.
-- Erster Ort: Ohne Vorwissen passt zu wenigen Marken manchmal auch eine Lage weit daneben. Deshalb braucht er mehr
-- Ablesungen, sie muessen genauer passen, und sie muessen den Ort auch festlegen.
-- Zweifel: Den ersten Ort und jeden Sprung (Blinzeln, Teleport) glaubt sie erst, wenn die naechste Rechnung ihn
-- bestaetigt; scheitert sie, ist er widerlegt.
-- Wand: Draengt sie die Kamera heran, nennt das Spiel trotzdem den vollen Abstand. Dann gilt die Stelle auf dem
-- Sehstrahl, die zum erwarteten Ort passt.
-- Grenzen: Waehrend sich die Kamera dreht, gelingt keine neue Rechnung; so lange zaehlt der Schrittzaehler allein.
-- Liegt in Blickrichtung kein einziger Flugpunkt, etwa zum Meer hin, oder legen die Marken den Ort nicht fest, bleibt
-- ein noch unbekannter Ort unbekannt (t.blind).
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local S, W = priv.Standort, priv.Zielmarke
local O = {}
priv.Ortung = O

local cos, sin, sqrt = math.cos, math.sin, math.sqrt
local NORTH, WEST, HEIGHT, YAW, TILT, EDGE, BACK = 1, 2, 3, 4, 5, 6, 7 -- Werte einer Lage, siehe Standort.lua

local ENOUGH, PLENTY = 10, 14 -- so viele verschiedene Flugpunkte braucht eine Rechnung mindestens und hoechstens
local FIRST, MOST = 12, 24 -- dasselbe fuer den ersten Ort; eine eigene Runde hat 14, davon duerfen zwei ausfallen
local GATHER = 0.7 -- Sekunden, die er mindestens sammelt: Andere Addons schalten etwa zwanzig Flugpunkte reihum
local FRESH, PATIENT = 1, 2 -- Sekunden; aelter darf eine Ablesung nicht sein, PATIENT gilt fuer den ersten Ort
local CLOSE, SPOILED = 0.3, 0.1 -- mittlere Abweichung in Einheiten; Anteil der Ablesungen, die danebenliegen duerfen
local SHARP = 0.25 -- Einheiten; so genau muessen ohne Vorwissen vier von fuenf Ablesungen passen, und keine daneben
local SURE = 25 -- Yards je Einheit; so genau muessen sie dann den Ort der Kamera festlegen
local AGAIN = 0.5 -- Sekunden zwischen zwei Rechnungen, solange Ablesungen von selbst kommen
local DUE_MOVING, DUE_STANDING = 1.5, 10 -- Sekunden, bis eigens dafuer eine Runde abgelesen werden soll
local WALKED = 0.5 -- Yards; so weit gelaufen, dann lohnt nach dem Anhalten sofort eine neue Rechnung
local LOST = 1.5 -- Sekunden ohne bestaetigten Ort, dann darf eine Rechnung ringsum suchen, und hoechstens so oft
local FASTEST = 12 -- Yards je Sekunde, mit Sprint
local SLACK = 2 -- Yards, um die Rechnung und Schrittzaehler auch im Stehen auseinanderliegen duerfen
local DOUBT = 4 -- Sekunden, in denen ein zweifelhafter Ort bestaetigt werden muss
local STALE = 6 -- Sekunden; danach taugt der Schrittzaehler nicht mehr als Vergleich
local WORSE = 1 -- Yards, um die ein Ort mit geschobener Kamera schlechter zur letzten Hoehe passen darf
local LEARN = 8 -- so viele Rechnungen lang werden die Grenzwinkel des Fensters mitgelernt
local GIVE_UP = 40 -- so viele Fehlschlaege hintereinander, dann werden sie neu gelernt
local GLANCES, MISSED = 24, 3 -- Blickrichtungen ringsum; ab so vielen Einheiten passt eine einzelne Marke nicht
local INSIDE = 2 -- Einheiten; naeher am Rand klebt die Marke an ihm
local LEVEL = 0.2 -- Neigung eines flachen Blicks; von dort findet die Rechnung zu jeder Marke im Bild
local VIEW_HOLD = { [YAW] = 1, [TILT] = 1 } -- steht die Marke im Bild, sind Gier und Neigung bestimmt
local EDGE_HOLD = { [YAW] = 1, [TILT] = 0.05 } -- am Bildrand nur eines von beiden, dann gilt die letzte Neigung
local PLACE_HOLD = { [HEIGHT] = 30 } -- haelt die Hoehe, solange kein Ziel vor der Kamera liegt; sonst fast ohne Wirkung
local LENS_HOLD = { [HEIGHT] = 30, [EDGE] = 0.05, [BACK] = 0.05 }
local NEW_LENS_HOLD = { [EDGE] = 0.05, [BACK] = 0.05 } -- in einer Suche ringsum muss die Hoehe frei sein

-- window: Zielmarke.window; lens: { edge, back, count } aus frueheren Sitzungen oder nil; area: was ueber den Dungeon
-- bekannt ist, homes = { { Nord, West, Hoehe }, ... } als Anfang einer Suche ohne Vorwissen und
-- plausible(north, west, height), ob die Figur dort stehen kann.
function O.new(window, lens, area)
	lens = lens or { edge = window.edge, back = window.back, count = 0 }
	return { window = window, lens = lens, area = area, list = {}, stepsNorth = 0, stepsWest = 0,
		failed = 0, good = 0, bad = 0, searches = 0 }
end

---------------------------------------------------------------- Ort und Blick

-- Der Ort der Fuesse: der letzte gerechnete und was seither gelaufen wurde. nil, solange keiner bekannt ist.
function O.where(t)
	if not t.at then return nil end
	return t.north + t.stepsNorth - t.baseNorth, t.west + t.stepsWest - t.baseWest, t.height
end

-- Gier der Kamera (0 = Norden, linksherum) und wann sie zuletzt gemessen wurde.
function O.view(t)
	return t.yaw, t.viewAt
end

-- Schrittzaehler. heading: wohin die Figur laeuft, nil wenn sie steht; speed: ihr Tempo in Yards je Sekunde. Solange
-- der Blick unbekannt ist, zaehlt heading ab der Blickrichtung, als schaute die Kamera nach Norden.
function O.move(t, elapsed, heading, speed)
	t.moving = heading ~= nil
	if not heading then return end
	local way = speed * elapsed
	t.stepsNorth, t.stepsWest = t.stepsNorth + way * cos(heading), t.stepsWest + way * sin(heading)
end

-- Dreht einen Weg um yaw.
local function turned(north, west, yaw)
	return north * cos(yaw) - west * sin(yaw), north * sin(yaw) + west * cos(yaw)
end

local function apart(north, west, otherNorth, otherWest)
	return sqrt((north - otherNorth) ^ 2 + (west - otherWest) ^ 2)
end

local function unsure(t)
	return not t.at or t.doubt or t.failed > 0
end

-- Soll eigens eine neue Runde abgelesen werden? Im Stehen selten: Jede laesst das Spiel zehnmal das Ziel wechseln.
function O.due(t, now)
	if unsure(t) then return true end
	if t.moving then return now - t.at >= DUE_MOVING end
	return now - t.at >= DUE_STANDING or apart(t.stepsNorth, t.stepsWest, t.baseNorth, t.baseWest) > WALKED
end

-- Die Lage der Kamera, wenn sie hinter der Figur am bekannten Ort steht und dorthin schaut.
local function pose(t, yaw, tilt, zoom)
	local north, west, height = O.where(t)
	return S.behind({ 0, 0, 0, yaw, tilt, t.lens.edge, t.lens.back }, north, west, height, zoom)
end

-- Sucht ringsum die Blickrichtung, bei der die Marke am ehesten dort stuende, wo sie abgelesen wurde.
local function around(t, job, tilt, zoom)
	local best, least
	for i = 0, GLANCES - 1 do
		local place = pose(t, t.yaw + 2 * math.pi * i / GLANCES, tilt, zoom)
		local off = S.fit(job, place)
		if not least or off < least then best, least = place, off end
	end
	return best
end

-- Stellt den Blick nach einer einzigen Marke nach; der Ort gilt dabei als bekannt. Passt keine Blickrichtung, war die
-- Marke noch unterwegs und zaehlt nicht.
local function look(t, reading)
	local zoom, edge = reading.zoom, t.window
	local inside = math.abs(reading.x) < edge.x - INSIDE and math.abs(reading.y) < edge.y - INSIDE
	local job = { window = t.window, readings = { reading }, free = S.VIEW, rounds = 8 }
	job.hold = inside and VIEW_HOLD or EDGE_HOLD
	local place = S.refine(job, pose(t, t.yaw, t.tilt, zoom))
	if S.fit(job, place) > MISSED then place = S.refine(job, around(t, job, t.tilt, zoom)) end
	if S.fit(job, place) > MISSED then
		job.hold = VIEW_HOLD
		place = S.refine(job, around(t, job, LEVEL, zoom))
		if S.fit(job, place) > MISSED then return end
	end
	t.yaw, t.viewAt = place[YAW], reading.at
	if inside then t.tilt = place[TILT] end
end

-- node: { Kontinent, Seite, Nord, West, Hoehe } aus Dungeondaten.lua; x, y: Ort seiner Marke ab Bildmitte; zoom:
-- Abstand der Kamera, den das Spiel nennt.
function O.read(t, node, x, y, now, zoom)
	local last = t.list[#t.list]
	if last and math.abs(zoom - last.zoom) > 0.1 then t.list = {} end -- anderer Abstand, andere Kamera
	for i, r in ipairs(t.list) do
		if r.node == node then table.remove(t.list, i) break end
	end
	local reading = { node = node, north = node[3], west = node[4], height = node[5], x = x, y = y, at = now,
		zoom = zoom, stepsNorth = t.stepsNorth, stepsWest = t.stepsWest }
	if #t.list == 0 then t.from = now end
	t.list[#t.list + 1] = reading
	if t.at then look(t, reading) end
end

---------------------------------------------------------------- Rechnung

-- Die juengsten Ablesungen, dazu, wie weit die Figur seither gelaufen ist.
local function fresh(t, last, most, age)
	local out = {}
	for i = #t.list, 1, -1 do
		local r = t.list[i]
		if last.at - r.at > age or #out == most then break end
		out[#out + 1] = { north = r.north, west = r.west, height = r.height, x = r.x, y = r.y, from = r,
			wayNorth = last.stepsNorth - r.stepsNorth, wayWest = last.stepsWest - r.stepsWest }
	end
	return out
end

-- Bezieht die Ablesungen auf den Augenblick der letzten: Wer laeuft, dem ruecken die Ziele entgegen. yaw: um wie viel
-- die gezaehlten Schritte dafuer noch zu drehen sind.
local function shift(readings, yaw)
	for _, r in ipairs(readings) do
		local north, west = turned(r.wayNorth, r.wayWest, yaw)
		r.north, r.west = r.from.north + north, r.from.west + west
	end
end

-- Passt die Lage zu den Ablesungen? job.blank: ohne Vorwissen, dann gilt der strenge Massstab.
local function fits(job, place)
	local off, bad, most = S.fit(job, place)
	if job.blank then return most < SHARP and bad == 0 end
	return off < CLOSE and bad <= #job.readings * SPOILED
end

local function learn(lens, place)
	lens.count = lens.count + 1
	lens.edge = lens.edge + (place[EDGE] - lens.edge) / lens.count
	lens.back = lens.back + (place[BACK] - lens.back) / lens.count
end

-- Von wo eine Suche ringsum ausgeht: vom letzten Ort, danach reihum von den Anfaengen des Dungeons.
local function origin(t, start)
	local tried = t.searches
	t.searches = tried + 1
	if start then
		if tried % 2 == 0 then return start end
		tried = (tried - 1) / 2
	end
	local home = t.area.homes[tried % #t.area.homes + 1]
	return { home[1], home[2], home[3], 0, 0, t.lens.edge, t.lens.back }
end

-- Sucht zuerst nahe beim letzten Ort. Passt dort nichts und ist er schon laenger unbestaetigt, dann ringsum. War auch
-- der Blick unbekannt, zeigt erst das grobe Ergebnis, wohin die Figur inzwischen gelaufen ist.
local function locate(t, job, start, at)
	job.hold = PLACE_HOLD
	local place = start and S.refine(job, start)
	if place and fits(job, place) then return place end
	if t.at and (at - t.at < LOST or t.searchedAt and at - t.searchedAt < LOST) then return nil end
	t.searchedAt, job.hold, job.blank = at, nil, true
	if t.lens.count == 0 then job.free, job.hold = S.LENS, NEW_LENS_HOLD end
	place = S.search(job, origin(t, start))
	if not t.yaw then shift(job.readings, place[YAW]) end
	place = S.refine(job, place)
	t.blind = S.ahead(job, place) == 0 or S.spread(job, place) > SURE
	return not t.blind and place or nil
end

-- Eine Rechnung von Anfang bis Ende; laeuft als Coroutine. last: die juengste Ablesung. Ergebnis: Lage oder nil.
local function calculate(t, job, start, last)
	local place = locate(t, job, start, last.at)
	if not place then return nil end
	job.learning = t.lens.count < LEARN and S.ahead(job, place) > 0
	if job.learning then
		job.free, job.hold = S.LENS, LENS_HOLD
		place = S.refine(job, place)
	end
	return fits(job, place) and t.area.plausible(S.feet(place, last.zoom)) and place or nil
end

---------------------------------------------------------------- Annehmen oder zweifeln

-- Der Ort auf dem Sehstrahl, der dem erwarteten am naechsten kommt, wenn eine Wand die Kamera herandraengt.
local function pushed(place, zoom, north, west)
	local level = (north - place[NORTH]) * cos(place[YAW]) + (west - place[WEST]) * sin(place[YAW])
	local real = level / cos(place[TILT])
	if real < 0 or real > zoom then return nil end
	return S.feet(place, real)
end

local function settle(t, north, west, height, last)
	t.north, t.west, t.height, t.at, t.doubt, t.blind = north, west, height, last.at, nil, nil
	t.baseNorth, t.baseWest, t.searches = last.stepsNorth, last.stepsWest, 0
end

-- Vergleicht einen gerechneten Ort mit dem letzten sicheren. Ergebnis: der Ort, der gilt, oder nil bei Zweifel.
-- Liegt der erwartete Ort auf dem Sehstrahl vor der gerechneten Stelle, steht wohl die Kamera naeher, als das Spiel
-- sagt. Dagegen spricht nur die Hoehe: Dann ist die Figur wirklich dort, etwa nach einem Blinzeln.
local function compare(t, place, last, north, west, height)
	local since = t.at and last.at - t.at
	if not since or since >= STALE then return nil end
	local hopedNorth, hopedWest = t.north + last.stepsNorth - t.baseNorth, t.west + last.stepsWest - t.baseWest
	local off, climbed = apart(north, west, hopedNorth, hopedWest), math.abs(height - t.height)
	if off > SLACK then
		local n, w, h = pushed(place, last.zoom, hopedNorth, hopedWest)
		if n and apart(n, w, hopedNorth, hopedWest) < off / 2 and math.abs(h - t.height) < climbed + WORSE then
			return n, w, h
		end
	end
	if math.max(off, climbed) > SLACK + FASTEST * since then return nil end
	return north, west, height
end

-- Der Blick steht fest. War er bis eben unbekannt, sind die Schritte seit der letzten Ablesung noch zu drehen.
local function face(t, yaw, last)
	if not t.yaw then
		local north, west = turned(t.stepsNorth - last.stepsNorth, t.stepsWest - last.stepsWest, yaw)
		t.stepsNorth, t.stepsWest, t.list = last.stepsNorth + north, last.stepsWest + west, {}
	end
	t.yaw, t.viewAt = yaw, last.at
end

-- Uebernimmt die Lage einer Rechnung. last ist ihre juengste Ablesung: Fuer deren Augenblick gilt der Ort. Gelernt wird
-- erst am bestaetigten Ort: An einem falschen waeren auch die Grenzwinkel falsch, und danach gelaenge keine Rechnung.
local function take(t, job, place, last)
	t.tilt = place[TILT]
	local north, west, height = S.feet(place, last.zoom)
	local n, w, h = compare(t, place, last, north, west, height)
	local doubt = t.doubt
	if not n and doubt and last.at - doubt.at < DOUBT
		and apart(north, west, doubt.north, doubt.west) <= SLACK + FASTEST * (last.at - doubt.at) then
		n, w, h = north, west, height
		face(t, place[YAW], last)
	end
	if not n then
		t.doubt = { north = north, west = west, at = last.at, place = place, blank = job.blank }
		return
	end
	settle(t, n, w, h, last)
	if job.learning then learn(t.lens, place) end
end

---------------------------------------------------------------- Takt

local function finish(t, job, place, last)
	if place then
		t.good, t.failed = t.good + 1, 0
		return take(t, job, place, last)
	end
	t.bad, t.failed, t.doubt, t.missed = t.bad + 1, t.failed + 1, nil, job.readings
	if t.failed >= GIVE_UP then t.failed, t.lens.count = 1, 0 end
end

-- Ist eine Rechnung noetig, und liegen genug Ablesungen dafuer vor?
local function ready(t, now)
	if t.at or t.doubt then return #t.list >= ENOUGH and (unsure(t) or now - t.at >= AGAIN) end
	return #t.list >= FIRST and (#t.list >= MOST or now - t.from >= GATHER)
end

-- Von wo die Rechnung ausgeht: vom zweifelhaften Ort, sonst vom letzten samt der Schritte seither; nil ohne beides.
local function expected(t, last)
	if t.doubt then return t.doubt.place end
	if not t.at then return nil end
	local north, west = t.north + last.stepsNorth - t.baseNorth, t.west + last.stepsWest - t.baseWest
	return S.behind({ 0, 0, 0, t.yaw, t.tilt, t.lens.edge, t.lens.back }, north, west, t.height, last.zoom)
end

-- Beginnt eine Rechnung; sie laeuft als Coroutine weiter, bis sie fertig ist.
local function begin(t, now, spent)
	if not ready(t, now) then return end
	local last = t.list[#t.list]
	local start = expected(t, last)
	local readings = fresh(t, last, start and PLENTY or MOST, start and FRESH or PATIENT)
	if #readings < (start and ENOUGH or FIRST) then return end
	if t.yaw then shift(readings, 0) elseif start then shift(readings, start[YAW]) end
	W.learn(t.window, readings)
	local job = { window = t.window, readings = readings, blank = not t.at or t.doubt and t.doubt.blank }
	job.pause = function() if spent() then coroutine.yield() end end
	t.run = coroutine.create(function() finish(t, job, calculate(t, job, start, last), last) end)
	t.list = {}
end

-- In jedem Bild aufzurufen. spent() sagt, ob die Rechenzeit dieses Bildes verbraucht ist. Ein Fehler in der Rechnung
-- geht an den Aufrufer weiter.
function O.step(t, now, spent)
	if not t.run then begin(t, now, spent) end
	if not t.run then return end
	local ok, err = coroutine.resume(t.run)
	if coroutine.status(t.run) == "dead" then t.run = nil end
	if not ok then error(err, 0) end
end

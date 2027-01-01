-- Verfolgung.lua (ab 1.48.0): liest im Dungeon die Zielmarke des Spiels ab.
--
-- Zu einem verfolgten Flugpunkt zeichnet das Spiel auch im Dungeon eine Marke. Ortung.lua braucht kurz hintereinander
-- die Marken von etwa zehn verschiedenen Flugpunkten und dazwischen eine, die im Bild steht. Dafuer gibt es zwei Wege:
--   mitlesen: Schaltet ein anderes Addon die Flugpunkte durch (Dungeon Maps, Forever Dungeon Routes), wird bei jedem
--     Wechsel abgelesen, wo die Marke des vorigen steht. Selbst geschaltet wird dann nichts.
--   selbst schalten: in kurzen Runden, nur wenn eine gebraucht wird. Was der Spieler verfolgt, ist gemerkt und kommt am
--     Ende zurueck; die Marke des Spiels bleibt so lange unsichtbar.
-- Ergebnis: v.report(Flugpunkt, x, y, now, zoom) je Ablesung, x und y ab Bildmitte. Die Einheit ist bei jeder
-- Aufloesung und Skalierung gleich: HIGH davon sind die Hoehe des Fensters.
-- Selbst geschaltet wird nie im Kampf, bei offener Weltkarte, bei gezeigtem Tooltip oder waehrend jemand auf die
-- Oberflaeche klickt: Jeder Wechsel laesst das Spiel Questliste und Karte neu aufbauen, und ein Klick ginge verloren.
-- Quelle fuer die Regeln beim Schalten: Forever Dungeon Routes von Checkov23 (GPL-3.0), hier neu geschrieben.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local W, F = priv.Zielmarke, priv.Flugpunktwahl
local V = {}
priv.Verfolgung = V

local TAXI = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode or 2
local TYPE = Enum and Enum.SuperTrackingType or {}
local MARKER = { Occluded = 0.6, InRange = 1 } -- so deutlich zeichnet Blizzard seine Marke in diesen Zustaenden

local HIGH = 1152 -- Einheiten; so haelt die Marke 12 davon Abstand zum Rand, siehe Zielmarke.lua
local FRAMES = 2 -- so viele Bilder braucht die Marke bis zum neuen Ziel
local MOVED = 4 -- Einheiten, an denen man ihren Sprung erkennt
local LAG, SETTLE = 0.05, 0.12 -- Sekunden bis zum Sprung, solange nicht gemessen; danach ist sie sicher dort
local DRIFT, NOISE = 40, 0.5 -- schneller wandert die Marke nur, wenn die Kamera dreht: Einheiten je Sekunde, Rauschen
local STILL = 0.1 -- Sekunden; so lange soll die Kamera ruhen, bevor eine Runde beginnt
local OTHERS = 4 -- Sekunden Ruhe nach einem fremden Wechsel oder einer Wahl des Spielers
local REST = 0.8 -- Sekunden Pause zwischen zwei Runden
local AIM, OUTSIDE = 0.15, math.rad(33) -- so oft wird geprueft, ob die Marke im Bild bleibt; weiter draussen nicht mehr
local AFTER = 2 -- Sekunden nach dem Ende, dann noch einmal nachsehen, ob ein anderes Addon einen Flugpunkt hinterliess

local live -- die laufende Verfolgung; der Mithoerer lebt laenger als sie
local listening = false

local function plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

---------------------------------------------------------------- Ablesen

-- Fenster, wie Zielmarke.lua es braucht, und ein Name fuer seine Form. nil, wenn das Spiel sein Sichtfeld verschweigt.
-- Nach der Groesse der Marke wird es nicht gefragt: Bis 1.50.1 hing jede Rechnung daran, und im Spiel gelang keine.
function V.window()
	local fov = tonumber(plain(GetCVar("cameraFov")))
	if not fov then return nil end
	local aspect = WorldFrame:GetWidth() / WorldFrame:GetHeight()
	return W.window(HIGH * aspect, HIGH, fov, HIGH / 96), ("%.3f:%.0f"):format(aspect, fov)
end

-- Ort der Marke ab Bildmitte oder nil.
local function marker()
	local nav = C_Navigation.GetFrame()
	if not nav or not plain(C_Navigation.HasValidScreenPosition()) then return nil end
	local x, y = nav:GetCenter()
	x, y = plain(x), plain(y)
	if not x or not y then return nil end
	local scale, midX, midY = nav:GetEffectiveScale() / WorldFrame:GetEffectiveScale(), WorldFrame:GetCenter()
	local unit = HIGH / WorldFrame:GetHeight()
	return (x * scale - midX) * unit, (y * scale - midY) * unit
end

local function read(v, now)
	local node, zoom = v.nodes[v.pin], plain(GetCameraZoom())
	if not node or not zoom or plain(C_SuperTrack.GetHighestPrioritySuperTrackingType()) ~= TYPE.MapPin then return end
	local x, y = marker()
	if x then
		v.reads = v.reads + 1
		v.report(node, x, y, now, zoom)
	end
end

-- Kommt nach jedem Wechsel, auch nach eigenen. Bei einem fremden steht die Marke noch beim vorigen Flugpunkt.
local function switched(v, kind, id)
	local now = GetTime()
	if v.pin and not v.own and v.frames >= FRAMES then read(v, now) end
	v.pin, v.frames, v.since = kind == TAXI and id or nil, 0, now
	if v.own then return end
	v.foreignAt, v.foreign = now, v.foreign + 1
	v.round, v.mine, v.asked = nil, nil, nil
end

-- Merkt sich je Bild, wo die Marke steht und ob sie ruht, also auch die Kamera.
local function watch(v, now)
	local x, y = marker()
	local moved = x and v.x and math.abs(x - v.x) + math.abs(y - v.y)
	v.steady = moved and moved <= DRIFT * (now - v.seenAt) + NOISE
	if not v.steady then v.turnedAt = now end
	v.x, v.y, v.seenAt = x, y, now
end

---------------------------------------------------------------- Merken und zurueckgeben

-- Was das Spiel gerade verfolgt.
local function tracked()
	local st = C_SuperTrack
	local pinType, pin = st.GetSuperTrackedMapPin()
	local contentType, content = st.GetSuperTrackedContent()
	local quest, waypoint = plain(st.GetSuperTrackedQuestID()), plain(st.IsSuperTrackingUserWaypoint())
	return { quest = quest ~= 0 and quest or nil, waypoint = waypoint or nil,
		pinType = plain(pinType), pin = plain(pin), contentType = plain(contentType), content = plain(content),
		vignette = plain(st.GetSuperTrackedVignette()) }
end

-- Gibt zurueck, was der Spieler verfolgt hat, ausser einer abgegebenen Quest oder einem geloeschten Wegpunkt.
local function giveBack(saved)
	local st = C_SuperTrack
	st.ClearSuperTrackedMapPin()
	if saved.pin then
		st.SetSuperTrackedMapPin(saved.pinType, saved.pin)
	elseif saved.waypoint and C_Map.HasUserWaypoint() then
		st.SetSuperTrackedUserWaypoint(true)
	elseif saved.content then
		st.SetSuperTrackedContent(saved.contentType, saved.content)
	elseif saved.vignette then
		st.SetSuperTrackedVignette(saved.vignette)
	elseif saved.quest and C_QuestLog.GetLogIndexForQuestID(saved.quest) then
		st.SetSuperTrackedQuestID(saved.quest)
	end
end

local function showMarker(shown)
	if not SuperTrackedFrame or not SuperTrackedFrame.SetTargetAlphaForState then return end
	for state, alpha in pairs(MARKER) do
		SuperTrackedFrame:SetTargetAlphaForState(Enum.NavigationState[state], shown and alpha or 0)
	end
end

---------------------------------------------------------------- Selbst schalten

local function pressing()
	if not IsMouseButtonDown() then return false end
	for _, frame in ipairs(GetMouseFoci()) do
		if frame ~= WorldFrame then return true end
	end
	return false
end

-- Darf gerade geschaltet werden?
local function free(v, now)
	return now - v.foreignAt > OTHERS and not InCombatLockdown() and not (WorldMapFrame and WorldMapFrame:IsShown())
		and not GameTooltip:IsShown() and not pressing()
end

-- Hoert auf, selbst zu schalten. Auch das Zurueckgeben ist ein Wechsel und wartet, bis einer erlaubt ist.
local function release(v, now)
	if not v.saved or not free(v, now) then return end
	v.own = true
	giveBack(v.saved)
	v.own = false
	showMarker(true)
	v.saved, v.round, v.mine, v.pin = nil, nil, nil, nil
end

local function track(v, id)
	v.fromX, v.fromY = v.x, v.y
	v.calm = v.steady -- nur bei ruhender Kamera ist ein Sprung sicher der zum neuen Ziel
	v.own, v.asked = true, true
	C_SuperTrack.SetSuperTrackedMapPin(TAXI, id)
	v.own = false
end

-- Ist die Marke beim neuen Ziel? Meist sieht man den Sprung, nur zwei Marken am selben Rand liegen gleich. Wie lange er
-- auf sich warten laesst, zeigt sich bei ruhender Kamera; dreht sie sich, wandert auch die alte Marke.
local function arrived(v, now)
	local waited = now - v.since
	if v.frames < FRAMES then return false end
	if waited > SETTLE or not v.x or not v.fromX then return waited > SETTLE end
	if math.abs(v.x - v.fromX) + math.abs(v.y - v.fromY) <= MOVED then return false end
	if v.calm then v.lag, v.calm = math.max(waited, v.lag + (waited - v.lag) / 5), false end
	return waited >= v.lag
end

local function holds(id)
	local kind, pin = C_SuperTrack.GetSuperTrackedMapPin()
	return plain(kind) == TAXI and plain(pin) == id
end

-- Verfolgt das Spiel etwas, das beim Merken nicht verfolgt wurde, hat es der Spieler gewaehlt. Ein Flugpunkt zaehlt
-- nicht, der kommt von hier oder von einem anderen Addon.
local function chosen(v)
	local is = tracked()
	if is.pinType == TAXI then is.pinType, is.pin = nil, nil end
	for key, value in pairs(is) do
		if value ~= v.saved[key] then return true end
	end
	return false
end

-- Nach einem eigenen Wechsel: Nimmt das Spiel den Flugpunkt nicht an, kommt er nicht wieder an die Reihe. Hat der
-- Spieler gerade etwas anderes gewaehlt, liegt es nicht am Flugpunkt.
local function confirm(v)
	v.asked = false
	if holds(v.pin) then
		v.mine = v.pin
	elseif not chosen(v) then
		v.refused[v.pin], v.pin, v.mine = true, nil, nil
	end
end

-- Waehlt der Spieler etwas anderes oder beendet er die Verfolgung, gilt das sofort: Zurueckzugeben ist dann nichts
-- mehr, und OTHERS Sekunden lang wird nicht geschaltet.
local function respect(v, now)
	if not v.saved then return end
	local taxi = plain(C_SuperTrack.GetSuperTrackedMapPin()) == TAXI
	if (taxi or not v.mine) and not chosen(v) then return end
	if taxi then C_SuperTrack.ClearSuperTrackedMapPin() end -- er stuende sonst vor der Wahl des Spielers
	v.saved, v.round, v.mine, v.pin, v.restUntil = nil, nil, nil, nil, now + OTHERS
	showMarker(true)
end

local function start(v)
	v.saved = v.saved or tracked()
	showMarker(false)
	v.round, v.index, v.rounds = F.round(v.nodes, v.refused, v.eye), 0, v.rounds + 1
end

-- Der naechste Flugpunkt der Runde; der vorige ist abgelesen.
local function advance(v, now)
	if v.index == #v.round or not free(v, now) then
		v.round, v.restUntil, v.aimAt = nil, now + REST, now
		return
	end
	v.index = v.index + 1
	track(v, v.round[v.index])
end

-- Haelt zwischen den Runden einen Flugpunkt verfolgt, der im Bild liegt: An ihm haengt die Blickrichtung.
local function aim(v, now)
	if not v.mine or not v.eye.yaw or now < v.aimAt or not free(v, now) then return end
	v.aimAt = now + AIM
	if F.turn(v.nodes[v.mine], v.eye) < OUTSIDE then return end
	local id = F.anchor(v.nodes, v.refused, v.eye)
	if id and id ~= v.mine then track(v, id) end
end

---------------------------------------------------------------- Anfang, Takt, Ende

local function listen()
	if listening then return end
	listening = true
	hooksecurefunc(C_SuperTrack, "SetSuperTrackedMapPin", function(kind, id)
		if live then switched(live, plain(kind), plain(id)) end
	end)
end

-- nodes: Flugpunkte aus Dungeondaten.lua; eye = { north, west, yaw }, ungefaehrer Ort und Gier der Kamera, vom Aufrufer
-- aktuell gehalten; report: nimmt jede Ablesung entgegen.
function V.begin(nodes, eye, report)
	listen()
	local now = GetTime()
	live = { nodes = nodes, eye = eye, report = report, refused = {}, frames = 0, since = now, seenAt = now,
		turnedAt = now, foreignAt = now, restUntil = 0, aimAt = 0, lag = LAG, reads = 0, rounds = 0, foreign = 0 }
	return live
end

-- In jedem Bild aufzurufen. wanted: Der Ort wird gebraucht, sonst wird nichts geschaltet; due: Eine Runde ist faellig.
function V.step(v, now, wanted, due)
	v.frames = v.frames + 1
	watch(v, now)
	if v.asked then
		if not arrived(v, now) then return end
		confirm(v)
	end
	respect(v, now)
	if v.pin and (v.mine or now - v.since > SETTLE) then read(v, now) end
	if not wanted then return release(v, now) end
	if v.round then return advance(v, now) end
	local still = not v.mine or now - v.turnedAt > STILL
	if due and still and now >= v.restUntil and free(v, now) then return start(v) end
	aim(v, now)
end

-- Schaltet gerade ein anderes Addon?
function V.shared(v, now)
	return v.foreign > 0 and now - v.foreignAt <= OTHERS
end

-- Beim Verlassen und beim Ausschalten durch den Spieler. Anders als release gibt sie sofort zurueck, auch im Kampf: Es
-- ist ein einziger Wechsel, und danach schaut hier niemand mehr nach.
-- Dungeon Maps gibt beim Verlassen zurueck, was es vorfand. War das ein Flugpunkt von hier, bliebe er sonst verfolgt.
function V.stop(v)
	live = nil
	local saved = v.saved
	if not saved then return end
	giveBack(saved)
	showMarker(true)
	C_Timer.After(AFTER, function()
		local kind, id = C_SuperTrack.GetSuperTrackedMapPin()
		if not live and plain(kind) == TAXI and v.nodes[plain(id)] and id ~= saved.pin then giveBack(saved) end
	end)
end

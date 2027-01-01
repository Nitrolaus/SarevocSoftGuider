-- Laufrichtung.lua (ab 1.48.0): liest an den Bewegungstasten ab, wohin die Figur laeuft.
--
-- In Dungeons nennt das Spiel weder Ort noch Blickrichtung. Seine Tastenbelegung ruft aber Funktionen wie
-- MoveForwardStart auf, und die darf ein Addon mithoeren (hooksecurefunc aendert daran nichts).
-- Eingabe: Gier der Kamera in Bogenmass, 0 = Norden, linksherum. Ergebnis: Laufrichtung im selben Mass oder nil im
-- Stehen, dazu das Tempo in Yards je Sekunde. Ohne bekannte Gier zaehlt die Richtung ab der Blickrichtung der Kamera.
-- Annahme: Die Figur schaut, wohin die Kamera schaut. Haelt jemand nur die linke Maustaste, dreht sich allein die
-- Kamera; dann gilt die Richtung von davor, bis die Kamera wieder hinter der Figur steht.
-- Grenze: Folgen und Klickbewegung druecken keine Taste. Bewegt sich die Figur ohne Taste, gilt vorwaerts.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local R = {}
priv.Laufrichtung = R

local KEYS = { MoveForward = "forward", MoveBackward = "back", StrafeLeft = "left", StrafeRight = "right",
	TurnLeft = "turnLeft", TurnRight = "turnRight", MoveAndSteer = "steer" }
local RUN, BACKWARD = 7, 4.5 -- Yards je Sekunde
local BEHIND = math.rad(3) -- so genau steht die Kamera wieder hinter der Figur

local held = {} -- gedrueckte Tasten nach den Namen in KEYS, dazu auto fuer automatisches Laufen
local listening = false
local run = RUN -- das zuletzt genannte Tempo vorwaerts; im Kampf verschweigt es das Spiel
local moving, facing, before -- lief sie eben noch; Blick der Figur, solange nur die Kamera dreht; letzte Gier

local function plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

local function listen(name, fn)
	if type(_G[name]) == "function" then hooksecurefunc(name, fn) end
end

-- Hoert ab jetzt die Bewegungstasten mit. Mehrfacher Aufruf schadet nicht.
function R.listen()
	if listening then return end
	listening = true
	for name, key in pairs(KEYS) do
		listen(name .. "Start", function()
			held[key] = true
			if key == "forward" or key == "back" then held.auto = nil end -- beendet das automatische Laufen
		end)
		listen(name .. "Stop", function() held[key] = nil end)
	end
	listen("ToggleAutoRun", function() held.auto = not held.auto or nil end)
	listen("StartAutoRun", function() held.auto = true end)
	listen("StopAutoRun", function() held.auto = nil end)
end

-- Nach einem Ladebildschirm: Losgelassene Tasten hat waehrenddessen niemand gemeldet.
function R.forget()
	held, moving, facing, before = {}, nil, nil, nil
end

-- Schritte nach vorn und nach links, je -1, 0 oder 1. Drehtasten laufen seitwaerts, solange die rechte Maustaste haelt.
local function steps(left, right)
	local ahead = (held.forward or held.auto or held.steer or left and right) and 1 or 0
	if held.back then ahead = ahead - 1 end
	local side = (held.left or right and held.turnLeft) and 1 or 0
	if held.right or right and held.turnRight then side = side - 1 end
	return ahead, side
end

-- Merkt sich den Blick der Figur, solange nur die Kamera um sie herum gedreht wird.
local function look(yaw, left, right)
	if left and not right then
		facing = facing or before or yaw
	elseif facing then
		local off = math.abs((yaw - facing + math.pi) % (2 * math.pi) - math.pi)
		if right or held.turnLeft or held.turnRight or off < BEHIND then facing = nil end
	end
	before = yaw
end

-- In jedem Bild aufzurufen. yaw darf nil sein, solange der Blick unbekannt ist.
function R.heading(yaw)
	local left, right = IsMouseButtonDown("LeftButton"), IsMouseButtonDown("RightButton")
	if yaw then look(yaw, left, right) end
	local ahead, side = steps(left, right)
	local walks = plain(IsPlayerMoving())
	if walks == nil then walks = ahead ~= 0 or side ~= 0 end
	if moving and not walks then held.auto = nil end
	moving = walks
	if not walks then return nil end
	local speed = plain(GetUnitSpeed("player"))
	if speed and speed > 0 then
		if ahead >= 0 then run = speed end
	else
		speed = ahead < 0 and run * BACKWARD / RUN or run
	end
	return (facing or yaw or 0) + (ahead == 0 and side == 0 and 0 or math.atan2(side, ahead)), speed
end

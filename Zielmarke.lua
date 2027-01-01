-- Zielmarke.lua (ab 1.48.0): wo das Spiel die Zielmarke eines verfolgten Ziels auf den Bildschirm setzt.
--
-- Wozu: In Dungeons nennt das Spiel einem Addon keinen Standort. Die Marke zeichnet es dort aber weiter, und aus ihrem
-- Ort rechnet Standort.lua zurueck. Dafuer muss man auch wissen, wo sie steht, wenn das Ziel nicht im Bild liegt.
-- Eingaben: Fenster (W.window) und Richtung zum Ziel im Kamerabild als Einheitsvektor, dazu die Neigung der Kamera.
-- Ergebnis: Ort der Marke ab Bildmitte, nach rechts und nach oben, in den Einheiten des Fensters.
--
-- Das Gesetz ist gemessen, Blizzard beschreibt es nirgends: 4.812 Ablesungen aus Gnomeregan (31.12.2026, Fenster von
-- 2167 x 1149 Einheiten, Sichtfeld 90) trifft es in der Mitte auf 0,3 Einheiten und 99 von 100 auf 1,3. Dreht man
-- sich vom Ziel weg, wandert die Marke so:
--   bis w.edge     auf dem Ziel, am Rand gestaucht
--   bis w.blend    hinueber auf eine Seitenbahn, die mit der Drehung zum unteren Rand sinkt
--   bis w.back     am linken oder rechten Rand auf dieser Bahn
--   ab w.corner    am unteren Rand, genau hinter der Kamera in der Mitte; davor der Uebergang um die Ecke
-- Am Rand haelt ihre Mitte ueberall denselben Abstand, in beiden vermessenen Fenstern ein 96stel der Hoehe. Auf eine
-- viertel Einheit kommt es an, sonst passt keine Lage; deshalb liest W.learn ihn an den Ablesungen nach.
-- Grenze: w.edge und w.back haengen von der Form des Fensters ab. Der Anfangswert ist geraten, Standort.lua lernt
-- beide.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local W = {}
priv.Zielmarke = W

local sin, cos, asin, sqrt, atan2 = math.sin, math.cos, math.asin, math.sqrt, math.atan2
local abs, min, max, pi, rad = math.abs, math.min, math.max, math.pi, math.rad

local BLEND, CORNER = rad(20), rad(5) -- Breite der beiden Uebergaenge
local START = rad(0.19) -- so weit vor w.edge beginnt die Bahn
local BACK = rad(104.08)
local EDGE_PART = 14 / 15 -- so viel des halben waagerechten Sichtfelds ist w.edge im gemessenen Fenster
local SAME, SHARED = 0.2, 3 -- Einheiten; so viele Marken muessen gleich weit vom Rand stehen
local STRIP = 1 / 12 -- Teil der halben Hoehe; weiter innen klebt keine Marke am Rand

-- Setzt die beiden Grenzwinkel und was an ihnen haengt.
function W.turn(w, edge, back)
	w.edge, w.blend, w.start = edge, edge + BLEND, edge - START
	w.back, w.corner = back, back + CORNER
end

-- Setzt den Abstand, den die Mitte der Marke zum Rand haelt.
local function rim(w, half)
	w.x, w.y, w.half = w.x + w.half - half, w.y + w.half - half, half
	w.top = w.y - 2 * half
end

-- width, height: Fenster; fov: die CVar cameraFov; half: Abstand der Marke zum Rand.
function W.window(width, height, fov, half)
	local w = { f = height / 2 / math.tan(rad(fov) * 0.3), x = width / 2, y = height / 2, half = 0 }
	rim(w, half)
	W.turn(w, math.atan(width / 2 / w.f) * EDGE_PART, BACK)
	return w
end

-- Liest an Ablesungen { x, y } nach, wie weit vom Rand die Marke haelt: Weiter aussen steht nie eine, und fast immer
-- kleben mehrere genau dort. Sind es zu wenige, bleibt der bisherige Abstand.
function W.learn(w, readings)
	local gaps, least = {}, math.huge
	for i, r in ipairs(readings) do
		gaps[i] = min(w.x + w.half - abs(r.x), w.y + w.half - abs(r.y))
		least = min(least, gaps[i])
	end
	local sum, count = 0, 0
	for _, gap in ipairs(gaps) do
		if gap < least + SAME then sum, count = sum + gap, count + 1 end
	end
	if count >= SHARED and least < (w.y + w.half) * STRIP then rim(w, sum / count) end
end

-- Lochkamera fuer Ziele rechts der Mitte: am oberen und unteren Rand zur Mitte hin gestaucht, dann seitlich begrenzt.
local function pinhole(w, right, up, ahead)
	ahead = max(ahead, 1e-6)
	local x, y = w.f * right / ahead, w.f * up / ahead
	if abs(y) > w.y then
		x, y = x * (w.y + w.half) / (abs(y) + w.half), y > 0 and w.y or -w.y
	end
	return min(x, w.x), y
end

-- Wo ein Ziel derselben Hoehe stuende, wenn es gerade am Anfang der Seitenbahn laege. rise: Sinus des Hoehenwinkels.
local function railTop(w, rise, sinTilt, cosTilt)
	local level = sqrt(max(0, 1 - rise * rise))
	local s, c = sin(w.start), cos(w.start)
	local reach = sqrt(c * c + cosTilt * cosTilt * s * s) * level
	local part = max(-1, min(1, -sinTilt * rise * s / max(reach, 1e-9)))
	local turn = asin(part) + atan2(cosTilt * s, c)
	local ahead = cosTilt * level * cos(turn) - sinTilt * rise
	if ahead <= 0 then return w.top end
	return max(-w.top, min(w.top, w.f * (sinTilt * level * cos(turn) + cosTilt * rise) / ahead))
end

-- Ort der Marke fuer die Richtung (right, up, ahead); rise: Sinus des Hoehenwinkels in der Welt.
function W.place(w, right, up, ahead, rise, sinTilt, cosTilt)
	local side = right >= 0 and 1 or -1
	right = abs(right)
	local turn = atan2(right, ahead)
	if turn <= w.edge then
		local x, y = pinhole(w, right, up, ahead)
		return side * x, y
	end
	local top = railTop(w, rise, sinTilt, cosTilt)
	local rail = top + (-w.y - top) * min(1, (turn - w.edge) / (w.corner - w.edge))
	if turn < w.blend then
		local part = (turn - w.edge) / BLEND
		local x, y = pinhole(w, right, up, ahead)
		return side * (x + part * (w.x - x)), y + part * (rail - y)
	end
	if turn <= w.back then return side * w.x, rail end
	local part = min(1, (turn - w.back) / CORNER)
	local x = w.x * (pi - turn) / (pi - w.back)
	local y = rail + part * (-w.y - rail)
	return side * (w.x + part * (x - w.x)), rail + part * (y - rail)
end

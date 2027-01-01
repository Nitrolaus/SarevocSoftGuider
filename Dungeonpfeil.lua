-- Dungeonpfeil.lua (ab 1.48.0): der Pfeil, den der Spieler im Dungeon sieht.
--
-- Er sieht aus wie Polestars Pfeil draussen und steht an derselben Stelle: Gezeichnet wird mit Polestars Funktionen aus
-- Nav/Arrow.lua; Stil, Groesse, Platz und Deckkraft kommen aus Polestars Einstellungen. Wer ihn zieht, verschiebt
-- beide. Polestars eigener Pfeil ist im Dungeon unsichtbar, die zwei stehen sich also nie im Weg.
-- Eingabe: view, die Anzeige, die Dungeonbesuch.lua pflegt:
--   bearing, yaw, dist, arrived: Richtung zum Ziel und Blick der Kamera im Bogenmass, Yards, angekommen oder nicht.
--     Ohne bearing steht dort ein blasser Ring, und head sagt, woran es liegt.
--   head, label, here: Text anstelle der Entfernung, Name des Ziels, kleine Zeile mit den Koordinaten
--   strength: Deckkraft des Zifferblatts; fresh: Es gibt neue Angaben, also neu zeichnen
-- Ergebnis: Klicks und Tooltip gehen an handlers = { click, menu, tip }.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local P = {}
priv.Dungeonpfeil = P

local TURNED = math.rad(0.3) -- so weit muss er sich drehen, bevor neu gezeichnet wird
local TOP = -140 -- Einheiten; dort steht Polestars Pfeil, solange ihn niemand verschoben hat
local GREY = 0.75 -- Helligkeit des Textes, solange es keine Richtung gibt
local NEEDED = { "BuildDial", "ReadLook", "PaintDial", "PulseDial", "TurnStep", "WIDTH", "HEIGHT", "DIAL" }

local frame, dial, look
local pointing, speed -- gezeigte Richtung in der Welt und wie schnell sie gerade schwenkt; nil ohne Richtung
local drawn = 0 -- zuletzt gezeichneter Winkel
local rested = 0 -- Sekunden am Ziel, fuer Polestars Bewegung des Rings

-- Hat diese Fassung von Polestar alles, was der Pfeil braucht?
function P.possible()
	local A = Polestar and Polestar.Nav and Polestar.Nav.arrow
	if not A or not Polestar.DragWindow then return false end
	for _, name in ipairs(NEEDED) do
		if not A[name] then return false end
	end
	return true
end

-- Wer Polestars Pfeil abschaltet oder Polestar versteckt, sieht auch diesen nicht. Dass Polestar sein Fenster im
-- Dungeon von selbst wegraeumt, zaehlt dabei nicht.
function P.allowed()
	local get = Polestar.Get
	if not get("nav.arrow") or Polestar.ArrowHidden() then return false end
	return not (get("nav.hideArrowWithGuide") and get("ui.shown") == false)
end

---------------------------------------------------------------- Platz, Groesse, Deckkraft

local function setting(path, low, high)
	return math.min(math.max(tonumber(Polestar.Get(path)) or 1, low), high)
end

local function place()
	local pos = Polestar.Get("nav.arrowPos")
	frame:ClearAllPoints()
	if type(pos) == "table" and type(pos.point) == "string" then
		frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, tonumber(pos.x) or 0, tonumber(pos.y) or 0)
	else
		frame:SetPoint("TOP", UIParent, "TOP", 0, TOP)
	end
	frame:SetScale(setting("nav.arrowScale", 0.5, 2))
end

-- Nur das Zifferblatt nimmt die Maus an: Am Text vorbei soll man im Kampf die Welt anklicken koennen.
local function grab()
	local A = Polestar.Nav.arrow
	local side, text = (A.WIDTH - A.DIAL) / 2, A.HEIGHT - A.DIAL
	frame:SetHitRectInsets(side, side, look.above and text or 0, look.above and 0 or text)
end

local function restyle()
	Polestar.Nav.arrow.ReadLook(look)
	place()
	grab()
end

local function fade()
	local alpha = setting("nav.arrowAlpha", 0.1, 1)
	if InCombatLockdown() then alpha = alpha * setting("nav.arrowCombatAlpha", 0, 1) end
	frame:SetAlpha(alpha)
	frame:EnableMouse(alpha > 0) -- unsichtbar faengt er keine Klicks ab
end

---------------------------------------------------------------- Aufbau

local function dropped(self)
	local point, _, relPoint, x, y = self:GetPoint(1)
	if point then Polestar.Set("nav.arrowPos", { point = point, relPoint = relPoint, x = x, y = y }) end
end

local function build(handlers)
	local A = Polestar.Nav.arrow
	frame = CreateFrame("Frame", "SarevocSoftGuiderDungeonpfeil", UIParent)
	frame:SetSize(A.WIDTH, A.HEIGHT)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	dial, look = A.BuildDial(frame), {}
	Polestar.DragWindow(frame, frame, { locked = function() return Polestar.DragLocked() end, onStop = dropped })
	frame:HookScript("OnMouseUp", function(self, button)
		if button == "RightButton" then return handlers.menu(self) end
		if button == "LeftButton" and not Polestar.DragMoved(self) then handlers.click() end
	end)
	frame:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		handlers.tip(GameTooltip)
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", GameTooltip_Hide)
	Polestar.On("SETTING_CHANGED", restyle)
	restyle()
end

---------------------------------------------------------------- Zeichnen

-- Ohne Richtung: Polestars Ring, aber weder "Angekommen" noch der Haken darin.
local function waiting(head)
	dial.distText:SetText(head)
	dial.distText:SetTextColor(GREY, GREY, GREY)
	dial.skinCheck:Hide()
end

local function paint(view, angle)
	fade()
	local state = angle and not view.arrived and "travel" or "arrived"
	Polestar.Nav.arrow.PaintDial(dial, look, Polestar.Get("nav.arrowStyle"), state, angle, view.dist, view.label)
	dial.dial:SetAlpha(view.strength)
	if not angle then waiting(view.head) end
	dial.etaText:SetText(view.here)
	dial.etaText:Show()
end

-- Schwenkt wie Polestars Pfeil weich auf ein neues Ziel, folgt der Kamera aber sofort. Ergebnis: Winkel ab geradeaus.
local function turn(view, elapsed)
	if not view.bearing then
		pointing = nil
		return nil
	end
	if pointing then
		pointing, speed = Polestar.Nav.arrow.TurnStep(pointing, speed, view.bearing, elapsed, look.turnRate)
	else
		pointing, speed = view.bearing, 0
	end
	return Polestar.Nav.WrapAngle(pointing - view.yaw)
end

-- In jedem Bild aufzurufen, solange der Pfeil zu sehen ist.
function P.draw(view, elapsed)
	local angle = turn(view, elapsed)
	if view.fresh or angle and math.abs(Polestar.Nav.WrapAngle(angle - drawn)) > TURNED then
		view.fresh, drawn = false, angle or drawn
		paint(view, angle)
	end
	rested = view.arrived and rested + elapsed or 0
	if view.arrived and look.pulse then Polestar.Nav.arrow.PulseDial(dial, rested) end
end

function P.show(shown, handlers)
	if shown and not frame then build(handlers) end
	if frame then frame:SetShown(shown) end
end

-- Litemodus.lua (ab 1.46.1): sagt im Chat, warum die Sterne auf dem Boden fehlen, wenn Polestar im Lite-Modus laeuft.
-- Polestar stellt beim ersten Start zwei Modi zur Wahl. Im Lite-Modus zeichnet es keine Bodenspur, und in der Auswahl
-- steht davon nichts. Die Linie auf der Minimap laeuft weiter: Das sieht nach einem Fehler aus.
--
-- Der Hinweis kommt hoechstens einmal, bis die Oberflaeche neu laedt: kurz nach dem Einloggen, oder sobald jemand in
-- den Lite-Modus wechselt und dort bleibt. Ein /reload allein loest ihn nicht aus, und wer die Spur in Polestar
-- abgeschaltet hat, bekommt ihn nie. Umgestellt wird nichts, die Wahl gehoert dem Spieler.
-- applyLook stellt je Profil einmal den vollen Modus ein (Stand 8); der Hinweis gilt dem, der danach auf Lite geht.
-- Lizenz: GPLv3, siehe LICENSE.

local TEXT = "|cff4aa3ffSoftGuider|r: Polestar läuft im Lite-Modus, darin fehlen die Sterne auf dem Boden. "
	.. "/polestar full schaltet sie ein."
local AFTER_LOGIN = 15 -- Sekunden; bis dahin hat applyLook die Spur eingeschaltet, und der Chat ist zur Ruhe gekommen
local AFTER_SWITCH = 5 -- wer im Begruessungsfenster nur beide Modi vergleicht, ist bis dahin zurueck

local said = false

local function tell()
	if said or not Polestar.LiteMode() or not Polestar.Get("nav.worldTrail") then return end
	said = true
	print(TEXT)
end

-- Kennt Polestar nach einem Update keinen Lite-Modus mehr, gibt es auch nichts zu sagen.
if Polestar and Polestar.LiteMode and Polestar.On then
	Polestar.On("MODE_CHANGED", function() C_Timer.After(AFTER_SWITCH, tell) end)
	local login = CreateFrame("Frame")
	login:RegisterEvent("PLAYER_ENTERING_WORLD")
	login:SetScript("OnEvent", function(self, event, first)
		self:UnregisterEvent(event)
		if first then C_Timer.After(AFTER_LOGIN, tell) end
	end)
end

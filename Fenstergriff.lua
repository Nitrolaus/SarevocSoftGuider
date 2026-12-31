-- Fenstergriff.lua (ab 1.46.0): der Griff rechts neben "Nächstes Gebiet". An ihm laesst sich Polestars Fenster samt der
-- Knopfleiste verschieben. Polestars eigene Griffe sind seine oberen Zeilen und der Fuss; dass man dort ziehen kann,
-- sieht man nicht, und im durchsichtigen Stil sind sie ab Werk nur unter der Maus zu sehen.
--
-- Eingang ist Polestars Fenster; die Hauptdatei ruft Find.gripBuild, sobald es da ist. Bewegt und gespeichert wird mit
-- Polestars eigenen Funktionen, genau wie an seinen Griffen: Die Stelle steht danach in seinen Einstellungen (ui.pos),
-- angedockte Knoepfe gehen mit, und "Fenster sperren" gilt auch hier.
--
-- Immer zu sehen heisst dreierlei: Der Griff gehoert dem Fenster und nicht der Leiste, denn die laesst sich abschalten.
-- Er wird nicht mit dem Fenster durchsichtig. Und am Bildschirmrand rueckt er ins Bild, auch wenn die Leiste darunter
-- hinausragt. Versteckt Polestar sein Fenster selbst, etwa im Dungeon, geht er mit.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find = priv.Find

local TAG = "|cff4aa3ffSoftGuider|r: "
-- X und Y ab der unteren linken Ecke des Fensters. Die Leiste daneben ist 318 breit, das Fenster nach unserer
-- Einrichtung 346: Der Griff fuellt genau den freien Streifen.
local SIZE, X, Y = 24, 322, -2
local PICTURE = "Interface\\AddOns\\SarevocSoftGuider\\Griff.tga" -- gezeichnet von tools/griffbild.py
local USED = 0.75 -- so viel des Blatts nimmt das Bild ein, von links oben

local function locked() return Polestar.Get("ui.locked") and true or false end

local function showTip(grip)
	GameTooltip:SetOwner(grip, "ANCHOR_RIGHT")
	GameTooltip:AddLine("Fenster verschieben")
	GameTooltip:AddLine("Linke Maustaste halten und ziehen. Die Knöpfe gehen mit, die Stelle bleibt gespeichert.",
		1, 1, 1, true)
	if locked() then
		GameTooltip:AddLine("Das Fenster ist gesperrt. Klick oben im Fenster auf die drei Punkte und nimm den Haken "
			.. "bei \"Fenster sperren\" weg.", 1, 0.5, 0.25, true)
	end
	GameTooltip:Show()
end

function Find.gripBuild(window)
	if Find.grip then return end
	local guide = Polestar.UI and Polestar.UI.GuideFrame
	if not (Polestar.DragWindow and guide and guide.DragStart and guide.DragStop) then
		print(TAG .. "Den Griff zum Verschieben gibt es gerade nicht, Polestar hat sich geändert. "
			.. "Zieh das Fenster so lange an der Zeile mit seinem Namen.")
		return
	end
	local grip = CreateFrame("Button", "SarevocSoftGuiderGriff", window)
	Find.grip = grip
	grip:SetSize(SIZE, SIZE)
	grip:SetPoint("TOPLEFT", window, "BOTTOMLEFT", X, Y)
	grip:SetClampedToScreen(true)
	grip:SetIgnoreParentAlpha(true)
	local picture = grip:CreateTexture(nil, "ARTWORK")
	picture:SetTexture(PICTURE)
	picture:SetTexCoord(0, USED, 0, USED)
	picture:SetAllPoints()
	grip:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	grip:SetScript("OnEnter", showTip)
	grip:SetScript("OnLeave", GameTooltip_Hide)
	Polestar.DragWindow(grip, window, {
		locked = locked,
		onStart = function()
			GameTooltip:Hide()
			guide.DragStart()
		end,
		onStop = function() guide.DragStop() end,
	})
end

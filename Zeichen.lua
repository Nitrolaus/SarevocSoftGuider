-- Zeichen.lua (1.33.0): eine eigene kleine Leiste fuer Zielmarkierungen und Pings. Oben die acht Zeichen des Spiels und
-- "Alle Zeichen entfernen", darunter die vier Pings. Zu sehen sind nur die Symbole, ohne Kachel und ohne Rahmen.
--
-- Zeichen und Pings darf im Client nur ein eigener Klick ausloesen (SetRaidTarget und C_Ping.SendMacroPing sind fuer
-- Addons gesperrt). Jeder Knopf ist deshalb ein SecureActionButton: Zeichen ueber type "raidtarget", Pings ueber die
-- Makrozeile /ping. Das geht auch im Kampf; bauen, zeigen, verbergen und verschieben geht nur ausserhalb.
-- Alle Symbole kommen zur Laufzeit vom Client, es liegt keine Grafikdatei bei. Ein- und ausgeschaltet wird ueber
-- ns.Menu.showMarks (Hauptdatei, S().markBar); aller Zustand liegt in der Tabelle Z.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
-- CELL: Klickflaeche je Knopf, ICON: Symbol darin, GRIP: Breite des Griffs, AIM: Sekunden fuer den Klick in die Welt.
local Z = { CELL = 28, ICON = 22, GRIP = 12, AIM = 8 }
X.zeichen = Z

-- Nummern des Spiels von links nach rechts: 8 = Totenschaedel bis 1 = Stern.
Z.MARKS = { 8, 7, 6, 5, 4, 3, 2, 1 }
-- no: Nummer in /ping (gilt in jeder Sprache des Clients); kit: Teil des Symbolnamens; text: Name im Client;
-- bind: der Tastenbefehl des Spiels fuer denselben Ping.
Z.PINGS = {
	{ no = 2, kit = "Warning", text = "PING_TYPE_WARNING", bind = "PINGWARNING" },
	{ no = 1, kit = "Attack", text = "PING_TYPE_ATTACK", bind = "PINGATTACK" },
	{ no = 4, kit = "Assist", text = "PING_TYPE_ASSIST", bind = "PINGASSIST" },
	{ no = 3, kit = "OnMyWay", text = "PING_TYPE_ON_MY_WAY", bind = "PINGONMYWAY" },
}

local ev = CreateFrame("Frame")
Z.ev = ev

-- Platz der Leiste, fuer das Konto: SarevocSoftGuiderDB.zeichen = { x, y }, linke obere Ecke ab links unten.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.zeichen
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.zeichen = d end
	return d
end

local function inFight() return InCombatLockdown() and true or false end

---------------------------------------------------------------- Zeile unter der Leiste

-- Kurzer Hinweis unter den Pings; ohne Text wird er geleert, mit secs verschwindet er von selbst.
function Z.say(text, secs)
	local n = (Z.sayNo or 0) + 1
	Z.sayNo = n
	Z.note:SetText(text or "")
	if text and secs then
		C_Timer.After(secs, function()
			if Z.sayNo == n then Z.note:SetText("") end
		end)
	end
end

---------------------------------------------------------------- Ping ohne Ziel

-- Ohne Ziel pingt der naechste Linksklick in die Welt, auf die Stelle oder den Gegner unter der Maus. Dafuer liegt die
-- linke Maustaste hoechstens Z.AIM Sekunden auf dem Ping-Befehl des Spiels. Das ist eine Ueberschreibung nur fuer diese
-- Zeit (SetOverrideBinding), an der Tastaturbelegung aendert sich nichts. Tasten lassen sich nur ausserhalb des Kampfes
-- umlegen; PLAYER_REGEN_DISABLED kommt, bevor der Client sperrt, und raeumt sie rechtzeitig weg.
function Z.aimStop()
	if not Z.aim or inFight() then return end
	Z.aim = nil
	ev:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	ev:UnregisterEvent("GLOBAL_MOUSE_UP")
	ClearOverrideBindings(ev)
	Z.say()
end

function Z.aimStart(p)
	if inFight() then Z.say("Im Kampf braucht ein Ping ein Ziel.", 3); return end
	Z.aimStop()
	local a = {}
	Z.aim = a
	SetOverrideBinding(ev, true, "BUTTON1", p.bind)
	SetOverrideBindingClick(ev, true, "ESCAPE", Z.esc:GetName(), "LeftButton")
	ev:RegisterEvent("GLOBAL_MOUSE_DOWN")
	ev:RegisterEvent("GLOBAL_MOUSE_UP")
	Z.say(Z.pingName(p) .. ": jetzt in die Welt klicken (Esc bricht ab)")
	C_Timer.After(Z.AIM, function()
		if Z.aim == a then Z.aimStop() end
	end)
end

-- Der Klick ist vorbei, wenn die Taste nach dem Umlegen gedrueckt und wieder losgelassen wurde. Das Loslassen des
-- Klicks auf den Ping-Knopf selbst zaehlt nicht: Sein Druecken lag vor dem Umlegen.
local function mouse(event, which)
	local a = Z.aim
	if not a or which ~= "LeftButton" then return end
	if event == "GLOBAL_MOUSE_DOWN" then a.down = true; return end
	if a.down then
		C_Timer.After(0, function()
			if Z.aim == a then Z.aimStop() end
		end)
	end
end

---------------------------------------------------------------- Griff und Platz

function Z.place()
	local d = db()
	Z.bar:ClearAllPoints()
	if type(d.x) == "number" and type(d.y) == "number" then
		Z.bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.x, d.y)
	else
		Z.bar:SetPoint("CENTER", UIParent, "CENTER", 0, 130)
	end
end

function Z.dragStop()
	if not Z.dragging then return end
	Z.dragging = nil
	Z.bar:StopMovingOrSizing()
	Z.bar:SetUserPlaced(false) -- den Platz merkt sich der SoftGuider, nicht der Client
	local d = db()
	d.x, d.y = Z.bar:GetLeft() or d.x, Z.bar:GetTop() or d.y
	Z.place()
end

-- Der Griff ist nur zu sehen, solange die Maus auf der Leiste ist.
function Z.hover(on)
	Z.over = on
	if on then Z.grip:SetAlpha(1); return end
	C_Timer.After(0.6, function()
		if not Z.over and not Z.dragging then Z.grip:SetAlpha(0) end
	end)
end

---------------------------------------------------------------- Knoepfe

function Z.markName(i) return _G["RAID_TARGET_" .. i] or ("Zeichen " .. i) end
function Z.pingName(p) return _G[p.text] or p.kit end

local function tip(f, title, text, raid)
	f:SetScript("OnEnter", function(self)
		Z.hover(true)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(title)
		GameTooltip:AddLine(text, 1, 1, 1, true)
		if raid and IsInRaid() then
			GameTooltip:AddLine("Im Schlachtzug markieren nur Leiter und Assistenten.", 0.7, 0.7, 0.7, true)
		end
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function()
		Z.hover(false)
		GameTooltip:Hide()
	end)
end

-- Ein Knopf an Spalte und Reihe. paint malt das Symbol; darueber liegt es ein zweites Mal additiv und leuchtet nur
-- unter der Maus. Gedrueckt wird das Symbol dunkler (nur Farbe, das ist auch im Kampf erlaubt).
local function button(col, row, size, paint, attrs)
	local b = CreateFrame("Button", nil, Z.bar, "SecureActionButtonTemplate")
	b:SetSize(Z.CELL, Z.CELL)
	b:SetPoint("TOPLEFT", Z.bar, "TOPLEFT", Z.GRIP + (col - 1) * Z.CELL, -(row - 1) * Z.CELL)
	b:RegisterForClicks("LeftButtonUp")
	b:SetAttribute("useOnKeyDown", false) -- sonst wartet der Client auf das Druecken und der Klick verpufft
	for k, v in pairs(attrs) do b:SetAttribute(k, v) end
	local function texture(layer)
		local t = b:CreateTexture(nil, layer)
		t:SetSize(size, size)
		t:SetPoint("CENTER")
		paint(t)
		return t
	end
	b.icon = texture("ARTWORK")
	local glow = texture("HIGHLIGHT")
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0.45)
	b:SetScript("OnMouseDown", function(self) self.icon:SetVertexColor(0.65, 0.65, 0.65) end)
	b:SetScript("OnMouseUp", function(self) self.icon:SetVertexColor(1, 1, 1) end)
	Z.buttons[#Z.buttons + 1] = b
	return b
end

-- Nach dem Klick (der gesicherte Teil ist da schon gelaufen): ohne Ziel sagen, was fehlt, oder den Klick in die Welt
-- vorbereiten.
local function noTarget() Z.say("Wähl zuerst ein Ziel.", 3) end

function Z.build()
	if Z.bar then return end
	local bar = CreateFrame("Frame", "SarevocSoftGuiderZeichen", UIParent)
	Z.bar, Z.buttons = bar, {}
	bar:SetSize(Z.GRIP + (#Z.MARKS + 1) * Z.CELL, 2 * Z.CELL)
	bar:SetFrameStrata("MEDIUM")
	bar:SetMovable(true)
	bar:SetClampedToScreen(true)
	Z.place()

	Z.note = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	Z.note:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", Z.GRIP + 3, -2)

	-- nimmt Esc entgegen, solange der Klick in die Welt aussteht
	Z.esc = CreateFrame("Button", "SarevocSoftGuiderZeichenEsc", UIParent)
	Z.esc:SetScript("OnClick", function() Z.aimStop() end)

	local grip = CreateFrame("Frame", nil, bar)
	Z.grip = grip
	grip:SetSize(Z.GRIP, 2 * Z.CELL)
	grip:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	for i = 0, 7 do
		for _, c in ipairs({ { "BACKGROUND", 4, 0, 0, 0 }, { "ARTWORK", 2, 0.94, 0.78, 0.27 } }) do
			local t = grip:CreateTexture(nil, c[1])
			t:SetSize(c[2], c[2])
			t:SetPoint("CENTER", grip, "CENTER", (i % 2) * 4 - 2, 6 - math.floor(i / 2) * 4)
			t:SetColorTexture(c[3], c[4], c[5], 1)
		end
	end
	grip:SetAlpha(0)
	grip:EnableMouse(true)
	grip:RegisterForDrag("LeftButton")
	grip:SetScript("OnDragStart", function()
		if inFight() then Z.say("Im Kampf lässt sich die Leiste nicht verschieben.", 3); return end
		Z.dragging = true
		GameTooltip:Hide()
		bar:StartMoving()
	end)
	grip:SetScript("OnDragStop", Z.dragStop)
	tip(grip, "Leiste verschieben",
		"Mit der linken Maustaste ziehen, nicht im Kampf. Ein- und ausschalten: im Menü am Minimap-Knopf oder in den Einstellungen.")

	for col, i in ipairs(Z.MARKS) do
		local b = button(col, 1, Z.ICON, function(t) t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i) end,
			{ type = "raidtarget", action = "toggle", marker = i })
		tip(b, Z.markName(i), "Klick: auf dein Ziel setzen. Noch ein Klick nimmt es wieder weg.", true)
		b:SetScript("PostClick", function()
			if not UnitExists("target") then noTarget() end
		end)
	end
	-- Dieses Symbol hat im Client einen breiten durchsichtigen Rand, deshalb groesser gezeichnet.
	local off = button(#Z.MARKS + 1, 1, Z.ICON * 1.35, function(t) t:SetAtlas("GM-raidMarker-remove") end,
		{ type = "raidtarget", action = "clear-all" })
	tip(off, "Alle Zeichen entfernen", "Klick: nimmt alle gesetzten Zeichen weg.", true)

	for col, p in ipairs(Z.PINGS) do
		local b = button(col, 2, Z.ICON, function(t) t:SetAtlas("Ping_Marker_Icon_" .. p.kit) end,
			{ type = "macro", macrotext = "/ping [@target,exists] " .. p.no })
		tip(b, "Ping: " .. Z.pingName(p),
			"Klick: pingt dein Ziel an. Ohne Ziel klickst du danach auf eine Stelle oder einen Gegner in der Welt; im Kampf geht es nur mit Ziel.")
		b:SetScript("PostClick", function()
			if not UnitExists("target") then Z.aimStart(p) end
		end)
	end
end

---------------------------------------------------------------- An und aus

-- Zeigt oder verbirgt die Leiste nach der Einstellung; im Kampf erst danach.
function Z.refresh()
	if inFight() then Z.due = true; return end
	Z.due = nil
	local on = X.showMarks and X.showMarks() and not (X.originalActive and X.originalActive()) and true or false
	if on then Z.build() end
	if not Z.bar then return end
	if not on then Z.dragStop(); Z.aimStop() end
	Z.bar:SetShown(on)
end
X.marksRefresh = Z.refresh

ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, which)
	if event == "PLAYER_LOGIN" then
		Z.refresh()
	elseif event == "PLAYER_REGEN_DISABLED" then
		Z.dragStop()
		Z.aimStop()
	elseif event == "PLAYER_REGEN_ENABLED" then
		Z.aimStop()
		if Z.due then Z.refresh() end
	else
		mouse(event, which)
	end
end)

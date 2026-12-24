-- Zeichen.lua (1.33.0): eine eigene kleine Leiste fuer Zielmarkierungen und Pings. Oben die acht Zeichen des Spiels und
-- "Alle Zeichen entfernen", darunter die vier Pings. Zu sehen sind nur die Symbole, ohne Kachel und ohne Rahmen.
--
-- Zeichen und Pings darf im Client nur ein eigener Klick ausloesen (SetRaidTarget und C_Ping.SendMacroPing sind fuer
-- Addons gesperrt). Jeder Knopf ist deshalb ein SecureActionButton: Zeichen ueber type "raidtarget", Pings ueber die
-- Makrozeile /ping. Das geht auch im Kampf; bauen, zeigen, verbergen und verschieben geht nur ausserhalb.
-- Ausserdem steht ein gesetztes Zeichen gross ueber dem Gegner statt klein an seinem Lebensbalken (Z.lift).
-- Alle Symbole kommen zur Laufzeit vom Client, es liegt keine Grafikdatei bei. Ein- und ausgeschaltet wird ueber
-- ns.Menu.showMarks (Hauptdatei, S().markBar); aller Zustand liegt in der Tabelle Z.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
-- CELL: Klickflaeche je Knopf, ICON: Symbol darin, GRIP: Breite des Griffs, AIM: Sekunden fuer den Klick in die Welt,
-- FADE: hoechste Transparenz in Prozent (ein Rest bleibt immer zu sehen), HEAD: Groesse des Zeichens ueber dem Gegner,
-- GAP: sein Abstand zum Balken, wenn das Spiel keinen Namen zeigt (so hoch, als stuende er da).
local Z = { CELL = 28, ICON = 22, GRIP = 12, AIM = 8, FADE = 80, HEAD = 36, GAP = 19 }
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

-- Merker der Leiste, fuer das Konto: SarevocSoftGuiderDB.zeichen = { x, y, fade, head }; x und y sind die linke obere Ecke
-- ab links unten, fade ist die Transparenz der Symbole in Prozent (fehlt = 0), head = false laesst das Zeichen am
-- Lebensbalken des Gegners.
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

-- Der Griff ist nur zu sehen, solange die Maus auf der Leiste ist oder ihr Fenster offen steht.
function Z.hover(on)
	Z.over = on
	if on then Z.grip:SetAlpha(1); return end
	C_Timer.After(0.6, function()
		if not Z.over and not Z.dragging and not (Z.win and Z.win:IsShown()) then Z.grip:SetAlpha(0) end
	end)
end

---------------------------------------------------------------- Zeichen ueber dem Gegner

-- Sind die Lebensbalken ueber Gegnern an, haengt der Client das Zeichen klein links an den Balken. Versetzt wird hier
-- nur dieses Bild: mittig ueber den Balken und ueber die Zeile mit den eigenen Schwaechungszaubern (leer ist sie 1 hoch,
-- dann steht es direkt ueber dem Namen). Welches Zeichen es ist und ob es zu sehen ist, regelt weiter der Client, davon
-- wird nichts gelesen. Die Rahmen der Plaketten kommen aus einem Vorrat und werden wiederverwendet; Z.plates merkt sich
-- je Rahmen, woran sein Bild haengt. Das gilt nur, solange die Leiste an ist, und ist im Fenster abschaltbar.
Z.plates = setmetatable({}, { __mode = "k" })

function Z.headOn() return Z.on and db().head ~= false or false end

-- Die Zauberzeile haengt am Namen. Den zeigt das Spiel nicht ueber jedem Gegner, etwa nicht ueber gelben, die gerade
-- nicht das Ziel sind; ein leeres Textfeld hat keine Flaeche, und was daran haengt, wird nicht gezeichnet. Ohne Namen
-- haengt das Zeichen deshalb am Balken selbst. In den Stilen mit dem Namen im Balken haengt die Zeile schon dort.
function Z.row(uf)
	local o, c = NamePlateSetupOptions, NamePlateConstants
	if o and c and c.NAME_ANCHOR_STYLES and o.unitNameAnchorStyle == c.NAME_ANCHOR_STYLES.InsideHealthBar then return true end
	return uf.name and uf.name:IsShown()
end

function Z.lift(uf)
	local rt, auras, bars = uf.RaidTargetFrame, uf.AurasFrame, uf.HealthBarsContainer
	local icon, list = rt and rt.RaidTargetIcon, auras and auras.DebuffListFrame
	if not (icon and bars) then return end -- anderer Aufbau nach einem Update des Spiels: nichts anfassen
	local at, was = Z.headOn() and (list and Z.row(uf) and "row" or "bar"), Z.plates[uf] or false
	Z.plates[uf] = at
	if at == was then return end
	icon:ClearAllPoints()
	if not at then icon:SetAllPoints(rt); return end
	icon:SetSize(Z.HEAD, Z.HEAD)
	icon:SetPoint("LEFT", bars, "CENTER", -Z.HEAD / 2, 0)
	if at == "row" then
		icon:SetPoint("BOTTOM", list, "TOP", 0, 2)
	else
		icon:SetPoint("BOTTOM", bars, "TOP", 0, Z.GAP)
	end
end

-- Zeigt oder verbirgt der Client einen Namen (neues Ziel, Kampf, Einstellungen), wechselt der Halt gleich mit.
if CompactUnitFrame_UpdateName then
	hooksecurefunc("CompactUnitFrame_UpdateName", function(uf)
		if Z.plates[uf] then Z.lift(uf) end
	end)
end

function Z.liftAll()
	for uf in pairs(Z.plates) do Z.lift(uf) end
end

-- Eine Plakette ist da. Ihren Inhalt haengt der Client beim selben Ereignis ein; fehlt er noch, einen Augenblick spaeter.
function Z.plate(unit, again)
	local p = C_NamePlate.GetNamePlateForUnit(unit)
	if p and p.UnitFrame then
		Z.lift(p.UnitFrame)
	elseif p and not again then
		C_Timer.After(0, function() Z.plate(unit, true) end)
	end
end

---------------------------------------------------------------- Transparenz und Fenster am Griff

function Z.fade()
	local v = db().fade
	return type(v) == "number" and math.max(0, math.min(Z.FADE, v)) or 0
end

-- Helligkeit und Transparenz eines Symbols. Beides steht in einem Aufruf, weil SetVertexColor auch die Durchsicht setzt.
-- Betroffen ist nur das Bild, deshalb geht das auch im Kampf. Das Leuchten unter der Maus bleibt, wie es ist.
function Z.tint(b, pressed)
	local c = pressed and 0.65 or 1
	b.icon:SetVertexColor(c, c, c, 1 - Z.fade() / 100)
end

function Z.setFade(v)
	v = math.floor(v / 5 + 0.5) * 5
	db().fade = v > 0 and v or nil
	for _, b in ipairs(Z.buttons) do Z.tint(b) end
	Z.win.value:SetText(v .. " %")
end

-- Der Haken im Fenster: golden an, grau aus, wie im Menue am Minimap-Knopf.
function Z.paintHead()
	if Z.headOn() then Z.win.box:SetColorTexture(0.94, 0.78, 0.27, 1)
	else Z.win.box:SetColorTexture(0.3, 0.3, 0.3, 1) end
end

-- Das Fenster zum Rechtsklick auf den Griff, im Stil des Menues am Minimap-Knopf. Es haengt an der Leiste, nicht
-- umgekehrt, und ist deshalb nicht gesichert: Es laesst sich auch im Kampf oeffnen und schliessen.
function Z.buildWin()
	local w = CreateFrame("Frame", "SarevocSoftGuiderZeichenFenster", UIParent)
	Z.win = w
	w:SetSize(230, 137)
	w:SetFrameStrata("DIALOG")
	w:SetClampedToScreen(true)
	w:EnableMouse(true)
	local bg = w:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 0.9)
	local edge = X.minimap.edge
	edge(w, "TOPLEFT", "TOPRIGHT", nil, 1)
	edge(w, "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	edge(w, "TOPLEFT", "BOTTOMLEFT", 1, nil)
	edge(w, "TOPRIGHT", "BOTTOMRIGHT", 1, nil)

	local function text(font, p, x, y, str)
		local fs = w:CreateFontString(nil, "OVERLAY", font)
		fs:SetPoint(p, w, p, x, y)
		fs:SetText(str)
		return fs
	end
	text("GameFontNormal", "TOPLEFT", 10, -8, "Zeichen und Pings")
	text("GameFontHighlight", "TOPLEFT", 10, -28, "Transparenz der Symbole")
	w.value = text("GameFontHighlight", "TOPRIGHT", -10, -28, "")

	local s = CreateFrame("Slider", nil, w)
	w.slider = s
	s:SetOrientation("HORIZONTAL")
	s:SetSize(210, 16)
	s:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -46)
	local rail = s:CreateTexture(nil, "BACKGROUND")
	rail:SetColorTexture(0.35, 0.35, 0.35, 1)
	rail:SetSize(210, 4)
	rail:SetPoint("CENTER", s, "CENTER", 0, 0)
	s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
	local thumb = s:GetThumbTexture()
	thumb:SetSize(8, 16)
	thumb:SetVertexColor(0.94, 0.78, 0.27, 1)
	s:SetMinMaxValues(0, Z.FADE)
	s:SetValueStep(5)
	s:SetObeyStepOnDrag(true)
	s:SetScript("OnValueChanged", function(_, v) Z.setFade(v) end)
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(self:GetValue() + delta * 5) end)

	local function row(y, str, fn, x)
		local b = CreateFrame("Button", nil, w)
		b:SetSize(222, 20)
		b:SetPoint("TOPLEFT", w, "TOPLEFT", 4, y)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.12)
		local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		fs:SetPoint("LEFT", b, "LEFT", x or 6, 0)
		fs:SetText(str)
		b:SetScript("OnClick", fn)
		return b
	end
	w.head = row(-70, "Zeichen groß über dem Gegner", function()
		local d = db()
		if d.head == false then d.head = nil else d.head = false end
		Z.liftAll()
		Z.paintHead()
	end, 26)
	w.box = w.head:CreateTexture(nil, "ARTWORK")
	w.box:SetSize(12, 12)
	w.box:SetPoint("LEFT", w.head, "LEFT", 6, 0)
	w.more = row(-91, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = row(-112, "Schließen", function() w:Hide() end)
	w:SetScript("OnHide", function() Z.hover(Z.over) end)
	if UISpecialFrames then table.insert(UISpecialFrames, "SarevocSoftGuiderZeichenFenster") end -- Esc schliesst
	w:Hide()
end

function Z.toggleWin()
	if not Z.win then Z.buildWin() end
	local w = Z.win
	if w:IsShown() then w:Hide(); return end
	GameTooltip:Hide()
	w:ClearAllPoints()
	if (Z.bar:GetTop() or 0) > UIParent:GetHeight() / 2 then
		w:SetPoint("TOPLEFT", Z.bar, "BOTTOMLEFT", 0, -18) -- dazwischen bleibt Platz fuer die Hinweiszeile
	else
		w:SetPoint("BOTTOMLEFT", Z.bar, "TOPLEFT", 0, 4)
	end
	w.slider:SetValue(Z.fade())
	w.value:SetText(Z.fade() .. " %")
	Z.paintHead()
	w:Show()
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
	b:SetScript("OnMouseDown", function(self) Z.tint(self, true) end)
	b:SetScript("OnMouseUp", function(self) Z.tint(self) end)
	Z.tint(b)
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
	grip:SetScript("OnMouseUp", function(_, which)
		if which == "RightButton" then Z.toggleWin() end
	end)
	tip(grip, "Leiste verschieben",
		"Linke Maustaste: ziehen, nicht im Kampf. Rechtsklick: Einstellungen der Leiste, etwa die Transparenz der Symbole.")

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
	local on = X.showMarks and X.showMarks() and not (X.originalActive and X.originalActive()) and true or false
	Z.on = on
	Z.liftAll() -- die Zeichen ueber den Gegnern sind nicht gesperrt, sie warten nicht auf das Ende des Kampfes
	if inFight() then Z.due = true; return end
	Z.due = nil
	if on then Z.build() end
	if not Z.bar then return end
	if not on then
		Z.dragStop()
		Z.aimStop()
		if Z.win then Z.win:Hide() end
	end
	Z.bar:SetShown(on)
end
X.marksRefresh = Z.refresh

ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
if C_NamePlate and C_NamePlate.GetNamePlateForUnit then ev:RegisterEvent("NAME_PLATE_UNIT_ADDED") end
ev:SetScript("OnEvent", function(_, event, which)
	if event == "PLAYER_LOGIN" then
		Z.refresh()
	elseif event == "PLAYER_REGEN_DISABLED" then
		Z.dragStop()
		Z.aimStop()
	elseif event == "PLAYER_REGEN_ENABLED" then
		Z.aimStop()
		if Z.due then Z.refresh() end
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		Z.plate(which)
	else
		mouse(event, which)
	end
end)

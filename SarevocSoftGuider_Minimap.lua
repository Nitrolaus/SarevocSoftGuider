-- SarevocSoftGuider_Minimap.lua (1.8.0): Knopf am Minimap-Rand (ziehbar) mit Klickmenue.
-- Jede Aktion ruft eine Funktion aus ns.Menu, die die Hauptdatei am Dateiende bereitstellt (dieselben Wege wie die
-- Knoepfe der Knopfleiste). Zustaende werden nur ueber diese Funktionen gelesen. Aller Zustand liegt in der Tabelle M.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
local M = { MENUW = 250, HINTW = 340, ROWH = 20, SEPH = 9, menus = {} }
X.minimap = M

local GOLD = { 0.94, 0.78, 0.27 }
local TAG = "|cff4aa3ffSoftGuider|r: "

-- Konto-DB wie die Hauptdatei: SarevocSoftGuiderDB.minimap = { angle, hide }, fehlende Felder werden gefuellt.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.minimap
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.minimap = d end
	if type(d.angle) ~= "number" then d.angle = 200 end
	if d.hide == nil then d.hide = false end
	return d
end

-- Ruft eine Funktion aus ns.Menu; ein Fehler bleibt im pcall und kommt als Chatzeile.
local function call(name, ...)
	local f = X[name]
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if not ok then print(TAG .. "Menü ging nicht: " .. tostring(a)); return nil end
	return a, b
end

---------------------------------------------------------------- Platz und Ziehen

function M.place()
	local b = M.btn
	if not b then return end
	local d = db()
	local a = math.rad(d.angle)
	local c, s = math.cos(a), math.sin(a)
	local r = Minimap:GetWidth() / 2 + 10
	local x, y = c * r, s * r
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local m = math.max(math.abs(c), math.abs(s))
		if m > 0 then x, y = c / m * r, s / m * r end
	end
	b:ClearAllPoints()
	b:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function M.dragUpdate()
	local cx, cy = GetCursorPosition()
	local sc = UIParent:GetEffectiveScale()
	local mx, my = Minimap:GetCenter()
	local dx, dy = cx / sc - mx, cy / sc - my
	local ang = math.deg(math.atan2(dy, dx))
	if ang < 0 then ang = ang + 360 end
	db().angle = ang
	M.place()
end

---------------------------------------------------------------- Menue

local function modeIs(want)
	local m, dg = call("mode")
	if want == "auto" then return m == nil and not dg end
	return m == want and not dg
end

-- kind: head (Ueberschrift), sep (Trenner), note (Text ohne Klick), row (Aktion), check (Haken mit get).
-- fn: Name der Funktion in ns.Menu, arg: Argument dazu; close: Menue nach der Aktion schliessen.
-- textFn: wechselnder Text, auf Stufe 60 etwa "Meine Ziele ..." (Stufe60.lua).
M.items = {
	{ kind = "head", text = "SoftGuider" },
	{ kind = "row", text = "Gebiet pr\195\188fen", fn = "checkZone", close = true },
	{ kind = "row", text = "N\195\164chstes Gebiet ...", fn = "nextZone", close = true,
		textFn = function() return call("zoneText") or "N\195\164chstes Gebiet ..." end },
	{ kind = "row", text = "Abgeben (Abgaberunde)", fn = "handIn", close = true },
	{ kind = "row", text = "Flugmeister ...", fn = "flight", owner = true, close = true },
	{ kind = "row", text = "Neu laden und Gebiet pr\195\188fen", fn = "reload" },
	{ kind = "sep" },
	{ kind = "head", text = "Spielweise" },
	{ kind = "check", text = "Automatik", get = function() return modeIs("auto") end, fn = "auto" },
	{ kind = "check", text = "Solo spielen", get = function() return modeIs("solo") end, fn = "solo" },
	{ kind = "check", text = "Gruppe", get = function() return modeIs("group") end, fn = "group" },
	{ kind = "row", text = "Dungeon ...", fn = "openDungeons", close = true },
	{ kind = "sep" },
	{ kind = "head", text = "Schnellsuche" },
	{ kind = "row", text = "Bestes Gebiet zum Leveln", fn = "runSearch", arg = "leveln", close = true },
	{ kind = "row", text = "Ausr\195\188stungs-Upgrade", fn = "runSearch", arg = "gear", close = true },
	{ kind = "row", text = "Klassenquests", fn = "runSearch", arg = "klasse", close = true },
	{ kind = "row", text = "N\195\164chstes Gasthaus", fn = "runSearch", arg = "gasthaus", close = true },
	{ kind = "row", text = "Zu einem Gruppenmitglied", fn = "runSearch", arg = "gruppe", close = true },
	{ kind = "sep" },
	{ kind = "check", text = "Knopfleiste anzeigen", get = function() return call("showBar") and true or false end, fn = "toggleBar" },
	{ kind = "check", text = "Zeichen und Pings anzeigen", get = function() return call("showMarks") and true or false end, fn = "toggleMarks" },
	{ kind = "check", text = "Pfeil im Dungeon", get = function() return call("showArrow") and true or false end,
		fn = "toggleArrow" },
	{ kind = "check", text = "Kanalkn\195\182pfe am Chatfenster", get = function() return call("showChan") and true or false end, fn = "toggleChan" },
	{ kind = "check", text = "Emote- und Textkn\195\182pfe am Chat", get = function() return call("showText") and true or false end, fn = "toggleText" },
	{ kind = "row", text = "Einstellungen ...", fn = "openSettings", close = true },
	{ kind = "row", text = "Schlie\195\159en", close = true },
}

-- Ist die private Fassung JuPolestar aktiv, bleibt der SoftGuider aus: nur der Hinweis.
M.hintItems = {
	{ kind = "note", text = "JuPolestar ist aktiv, der SoftGuider bleibt aus." },
	{ kind = "row", text = "Schlie\195\159en", close = true },
}

function M.sync()
	local m = M.menu
	if not m then return end
	for _, r in ipairs(m.rows) do
		if r.item.kind == "check" then
			r.on = r.item.get() and true or false
			if r.on then r.box:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
			else r.box:SetColorTexture(0.3, 0.3, 0.3, 1) end
		end
		if r.item.textFn then r.txt:SetText(r.item.textFn()) end
	end
end

function M.hideMenu()
	for _, m in pairs(M.menus) do m:Hide() end
end

function M.onRow(r)
	local it = r.item
	if it.fn then
		if it.owner then
			M.hideMenu()
			call(it.fn, M.btn)
		else
			call(it.fn, it.arg)
		end
	end
	if it.close then M.hideMenu() end
	M.sync()
end

function M.edge(m, p1, p2, w, h)
	local t = m:CreateTexture(nil, "BORDER")
	t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
	t:SetPoint(p1, m, p1, 0, 0)
	t:SetPoint(p2, m, p2, 0, 0)
	if w then t:SetWidth(w) end
	if h then t:SetHeight(h) end
	return t
end

function M.buildMenu(key, items, name, width)
	if M.menus[key] then return M.menus[key] end
	local m = CreateFrame("Frame", name, UIParent)
	M.menus[key] = m
	m.rows = {}
	m:SetFrameStrata("DIALOG")
	m:SetWidth(width)
	m:SetClampedToScreen(true)
	m:EnableMouse(true)
	m.bg = m:CreateTexture(nil, "BACKGROUND")
	m.bg:SetAllPoints()
	m.bg:SetColorTexture(0, 0, 0, 0.9)
	M.edge(m, "TOPLEFT", "TOPRIGHT", nil, 1)
	M.edge(m, "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	M.edge(m, "TOPLEFT", "BOTTOMLEFT", 1, nil)
	M.edge(m, "TOPRIGHT", "BOTTOMRIGHT", 1, nil)
	local y = -4
	for _, it in ipairs(items) do
		if it.kind == "sep" then
			local t = m:CreateTexture(nil, "ARTWORK")
			t:SetColorTexture(0.3, 0.3, 0.3, 1)
			t:SetPoint("TOPLEFT", m, "TOPLEFT", 8, y - 4)
			t:SetPoint("TOPRIGHT", m, "TOPRIGHT", -8, y - 4)
			t:SetHeight(1)
			y = y - M.SEPH
		elseif it.kind == "head" or it.kind == "note" then
			local fs = m:CreateFontString(nil, "OVERLAY", it.kind == "head" and "GameFontNormal" or "GameFontHighlight")
			fs:SetPoint("TOPLEFT", m, "TOPLEFT", 8, y - 3)
			fs:SetText(it.text)
			if it.kind == "head" then fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end
			y = y - M.ROWH
		else
			local r = { item = it }
			local b = CreateFrame("Button", nil, m)
			r.btn = b
			b:SetHeight(M.ROWH)
			b:SetPoint("TOPLEFT", m, "TOPLEFT", 2, y)
			b:SetPoint("TOPRIGHT", m, "TOPRIGHT", -2, y)
			b.hl = b:CreateTexture(nil, "BACKGROUND")
			b.hl:SetAllPoints()
			b.hl:SetColorTexture(1, 1, 1, 0.12)
			b.hl:Hide()
			local x = 8
			if it.kind == "check" then
				r.box = b:CreateTexture(nil, "ARTWORK")
				r.box:SetSize(12, 12)
				r.box:SetPoint("LEFT", b, "LEFT", 8, 0)
				r.box:SetColorTexture(0.3, 0.3, 0.3, 1)
				x = 28
			end
			r.txt = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			r.txt:SetPoint("LEFT", b, "LEFT", x, 0)
			r.txt:SetText(it.text)
			b:SetScript("OnEnter", function(self) self.hl:Show() end)
			b:SetScript("OnLeave", function(self) self.hl:Hide() end)
			b:SetScript("OnClick", function() M.onRow(r) end)
			m.rows[#m.rows + 1] = r
			y = y - M.ROWH
		end
	end
	m:SetHeight(-y + 4)
	m:SetScript("OnShow", function() M.sync() end)
	if UISpecialFrames then table.insert(UISpecialFrames, name) end
	m:Hide()
	return m
end

function M.openMenu()
	M.hideMenu()
	local hint = call("originalActive")
	local m
	if hint then
		m = M.buildMenu("hint", M.hintItems, "SarevocSoftGuiderMinimapHint", M.HINTW)
	else
		m = M.buildMenu("main", M.items, "SarevocSoftGuiderMinimapMenu", M.MENUW)
	end
	M.menu = m
	M.rows = m.rows
	local b = M.btn
	local bx, by = b:GetCenter()
	local ux, uy = UIParent:GetCenter()
	local right, upper = bx > ux, by > uy
	m:ClearAllPoints()
	if upper then
		if right then m:SetPoint("TOPRIGHT", b, "BOTTOMLEFT", 0, 0) else m:SetPoint("TOPLEFT", b, "BOTTOMRIGHT", 0, 0) end
	else
		if right then m:SetPoint("BOTTOMRIGHT", b, "TOPLEFT", 0, 0) else m:SetPoint("BOTTOMLEFT", b, "TOPRIGHT", 0, 0) end
	end
	M.sync()
	m:Show()
end

function M.toggleMenu()
	if M.menu and M.menu:IsShown() then M.hideMenu() else M.openMenu() end
end

---------------------------------------------------------------- Knopf

function M.build()
	if M.btn then return end
	local d = db()
	local b = CreateFrame("Button", "SarevocSoftGuiderMinimapButton", Minimap)
	M.btn = b
	b:SetSize(31, 31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("AnyUp")
	b:RegisterForDrag("LeftButton")
	b:SetMovable(true)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	b.bg:SetSize(20, 20)
	b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(17, 17)
	b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -6)
	b.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
	b.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	b.border:SetSize(53, 53)
	b.border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	b:SetScript("OnClick", function()
		if M.dragging or (M.dragEnd and GetTime() - M.dragEnd < 0.2) then return end
		M.toggleMenu()
	end)
	b:SetScript("OnDragStart", function(self)
		M.dragging = true
		GameTooltip:Hide()
		M.hideMenu()
		self:SetScript("OnUpdate", M.dragUpdate)
	end)
	b:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		M.dragging = false
		M.dragEnd = GetTime()
	end)
	b:SetScript("OnEnter", function(self)
		if M.dragging then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Sarevoc's SoftGuider", 1, 1, 1)
		GameTooltip:AddLine("Klick: Men\195\188", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("Ziehen: am Rand verschieben", 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	M.place()
	b:SetShown(not d.hide)
end

-- Schaltet den Knopf aus oder ein (/softguider minimap); gibt zurueck, ob er jetzt verborgen ist.
function X.toggleButton()
	local d = db()
	d.hide = not d.hide
	if M.btn then M.btn:SetShown(not d.hide) end
	if d.hide then M.hideMenu() end
	return d.hide
end

local ev = CreateFrame("Frame")
M.ev = ev
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then M.build() end
end)

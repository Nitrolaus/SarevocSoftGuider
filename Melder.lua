-- Melder.lua - zwei Meldungen am oberen Bildrand (Lua 5.1), beide rechnet Gold.lua:
--   1. Wertvolle Beute: was im Beutefenster liegt und viel einbringt; beim Auswuerfeln schon, bevor man passt.
--   2. Lohnende Gegner: wer viel mehr bringt als auf dieser Stufe ueblich, sobald man an ihm vorbeikommt.
-- Jede hat eine Karte (M.loot, M.farm), die ihre Eintraege nacheinander zeigt. Beide haengen an M.anchor und lassen alle Klicks
-- durch, damit sie nie die Kamera sperren. Nur solange das kleine Fenster mit den Einstellungen offen ist (X.openNotes, von der
-- Einstellungsseite), stehen zwei Muster da, die sich verschieben lassen.
-- Geteilt ueber die Tabelle X (Find.Menu in SarevocSoftGuider.lua), keine Globals. Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
if type(ns) ~= "table" then ns = {} end
ns.Menu = ns.Menu or {}
local X = ns.Menu
local A, B, G = ns.Preise, ns.Beute, ns.Gold
local M = {}
X.melder = M

M.IN, M.HOLD, M.OUT = 0.2, 7, 0.8 -- Sekunden: einblenden, stehen, ausblenden
M.SHORT = 4 -- so lange steht eine Karte, wenn schon die naechste wartet
M.AGAIN = 300 -- denselben Gegenstand hoechstens alle 5 Minuten als Karte, dazwischen nur im Chat
M.MISS = 900 -- einen Gegner erst wieder melden, wenn man seiner Art 15 Minuten nicht begegnet ist
M.NEAR, M.LOOK = 60, 1.5 -- Meter bis zu einem Platz, an dem er steht; so oft (Sekunden) nachsehen
M.MOST = 3 -- so viele Gegner warten hoechstens
M.LOOT = { 1000, 2500, 5000, 10000, 20000, 50000, 100000, 200000, 500000 } -- Grenzen fuer Beute in Kupfer
M.FARM = { 2, 3, 4, 5, 8 } -- Grenzen fuer Gegner: das Wievielfache des ueblichen Erloeses
M.COIN = "Interface\\Icons\\INV_Misc_Coin_01"

-- Merker, fuer das Konto: SarevocSoftGuiderDB.melder = { x, y, loot, farm }; x und y sind die Mitte und die Oberkante, von der
-- Mitte des oberen Bildrands aus, loot und farm die Grenzen. Fehlt etwas, gilt es wie ab Werk.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.melder
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.melder = d end
	return d
end

function M.limit() return db().loot or 10000 end
function M.times() return db().farm or G.TIMES end

-- Geheime Werte (in Dungeons) sind hier so gut wie keine
local function plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 1. Karten. wait = was noch kommt, now = was dasteht, left = so lange noch (Sekunden). Ein Wurf (roll) bleibt in wait, bis er
-- entschieden ist; stehen mehrere an, wechseln sie sich ab.

function M.next(c)
	local again = c.wait[1] == c.now and c.wait[2] -- der Wurf, der gerade dastand, laesst Neuem den Vortritt
	local e = table.remove(c.wait, again and 2 or 1)
	if e and e.roll then c.wait[#c.wait + 1] = e end
	c.now = nil
	c:Hide()
	if not e then return end
	c.left, c.alpha = c.wait[1] and M.SHORT or M.HOLD, 0
	c:SetAlpha(0)
	c.fill(e) -- geht das schief, bleibt die Karte zu, und die naechste Meldung faengt neu an
	c.now = e
	c:Show()
end

function M.push(c, e)
	c.wait[#c.wait + 1] = e
	if c.sample then return end
	if c.now then c.left = math.min(c.left, M.SHORT) else M.next(c) end
end

function M.tick(c, dt)
	if c.sample then return end
	local e = c.now
	if e.roll and GetTime() > e.ends then M.drop(e.roll) end
	c.left = c.left - dt
	-- Unter der Maus bleibt sie stehen, ebenso ein offener Wurf, solange nichts anderes wartet
	if c.over or e.roll and #c.wait == 1 and c.wait[1] == e then c.left = math.max(c.left, 1) end
	c.alpha = math.max(0, math.min(1, c.alpha + (c.left > 0 and dt / M.IN or -dt / M.OUT)))
	c:SetAlpha(c.alpha)
	if c.left <= 0 and c.alpha == 0 then M.next(c) end
end

-- Ein Wurf ist entschieden (ohne id: alle): nicht mehr anbieten; steht er gerade da, blendet er aus
function M.drop(id)
	local c = M.loot
	if not c then return end
	for i = #c.wait, 1, -1 do
		local e = c.wait[i]
		if e.roll and (not id or e.roll == id) then table.remove(c.wait, i) end
	end
	if c.now and c.now.roll and (not id or c.now.roll == id) then c.left = 0 end
end

-- Schrift auf f, Mitte in der Hoehe y unter der Oberkante
local function words(f, point, x, y, size, width)
	local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	t.path = GameFontNormal:GetFont()
	t:SetFont(t.path, size, "")
	t:SetPoint(point, f, "TOP" .. point, x, -y)
	if width then
		t:SetWidth(width)
		t:SetJustifyH(point)
		t:SetWordWrap(false)
	end
	return t
end

local function put(t, str, c)
	t:SetTextColor(c[1], c[2], c[3])
	t:SetText(str)
end

-- Bild mit farbigem Rand
local function picture(f, x, y, size, edge)
	local rim = f:CreateTexture(nil, "BORDER")
	rim:SetSize(size, size)
	rim:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", rim, "TOPLEFT", edge, -edge)
	icon:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", -edge, edge)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return icon, rim
end

local function card(height, y)
	local c = CreateFrame("Frame", nil, M.anchor)
	c:SetSize(400, height)
	c:SetPoint("TOPLEFT", M.anchor, "TOPLEFT", 0, -y)
	c.wait = {}
	c:EnableMouse(true)
	c:SetMouseClickEnabled(false)
	c:RegisterForDrag("LeftButton")
	c:SetScript("OnUpdate", M.tick)
	c:SetScript("OnEnter", M.enter)
	c:SetScript("OnLeave", M.leave)
	c:SetScript("OnHide", M.leave)
	c:SetScript("OnDragStart", function() M.moving = true; M.anchor:StartMoving() end)
	c:SetScript("OnDragStop", M.moved)
	c:Hide()
	return c
end

function M.enter(c)
	if c.sample then return end
	c.over = true
	local e = c.now
	GameTooltip:SetOwner(c, "ANCHOR_BOTTOM")
	GameTooltip:SetHyperlink(e.link or "item:" .. e.item)
	GameTooltip:AddLine("Verschieben und einstellen: Einstellungen des SoftGuiders, \"Meldungen\"", 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

function M.leave(c)
	if not c.over then return end
	c.over = nil
	GameTooltip:Hide()
end

function M.build()
	if M.anchor then return end
	local f = CreateFrame("Frame", "SarevocSoftGuiderMelder", UIParent)
	M.anchor = f
	f:SetSize(400, 164)
	f:SetFrameStrata("HIGH")
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:SetClampRectInsets(0, 0, 11, 0) -- das Titelschild bleibt auf dem Bildschirm

	-- Beute: der Goldrahmen des Lootanzeigers, verkleinert
	local c = card(100, 0)
	M.loot, c.fill = c, M.fillLoot
	c.art = CreateFrame("Frame", nil, c, "BackdropTemplate")
	c.art:SetFrameLevel(c:GetFrameLevel())
	c.art:SetScale(0.77)
	c.art:SetAllPoints(c)
	B.frameArt(c.art, "Wertvolle Beute", 200)
	local t = CreateFrame("Frame", nil, c)
	t:SetFrameLevel(c:GetFrameLevel() + 2)
	t:SetAllPoints(c)
	c.icon, c.rim = picture(t, 22, 30, 52, 2)
	c.name = words(t, "LEFT", 90, 39, 17.5, 288)
	c.how = words(t, "LEFT", 90, 60, 12, 180)
	c.tip = words(t, "LEFT", 90, 79, 13, 180)
	c.price = words(t, "RIGHT", -20, 66, 23)

	-- Gegner: schmal, dunkel, mit goldenem Rand
	c = card(54, 110)
	M.farm, c.fill = c, M.fillFarm
	local box = CreateFrame("Frame", nil, c, "BackdropTemplate")
	box:SetFrameLevel(c:GetFrameLevel())
	box:SetAllPoints(c)
	box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
		insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	box:SetBackdropColor(0.05, 0.05, 0.07, 0.94)
	box:SetBackdropBorderColor(0.94, 0.78, 0.27, 1)
	t = CreateFrame("Frame", nil, c)
	t:SetFrameLevel(c:GetFrameLevel() + 2)
	t:SetAllPoints(c)
	c.icon, c.rim = picture(t, 9, 9, 36, 2)
	c.name = words(t, "LEFT", 56, 19, 15.5, 262)
	c.how = words(t, "LEFT", 56, 38, 12, 262)
	c.price = words(t, "RIGHT", -14, 20, 19)
	c.per = words(t, "RIGHT", -14, 39, 11)
	put(c.per, "je Kill", { 0.8, 0.8, 0.8 })
	M.place()
end

function M.place()
	local d = db()
	M.anchor:ClearAllPoints()
	-- Darueber stehen die Fehlertexte, der Gebietsname und die Warnungen des Spiels
	M.anchor:SetPoint("TOP", UIParent, "TOP", d.x or 0, -(d.y or math.max(190, 0.22 * UIParent:GetHeight())))
end

function M.moved()
	local f, d = M.anchor, db()
	M.moving = nil
	f:StopMovingOrSizing()
	f:SetUserPlaced(false) -- den Platz merkt sich das Addon selbst, fuer alle Charaktere
	d.x = math.floor(f:GetCenter() - UIParent:GetWidth() / 2 + 0.5)
	d.y = math.floor(UIParent:GetHeight() - f:GetTop() + 0.5)
	M.place()
	M.putWin()
end

-- Name in der Farbe der Seltenheit; was nicht in die Zeile passt, wird kleiner
local function title(t, str, size, small, r, g, b)
	t:SetFont(t.path, size, "")
	t:SetTextColor(r, g, b)
	t:SetText(str)
	if t:GetUnboundedStringWidth() > t:GetWidth() then t:SetFont(t.path, small, "") end
end

function M.fillLoot(e)
	local c = M.loot
	local r, g, b = B.colorOf(e.q)
	c.art.titleText:SetText(e.roll and "Würfeln lohnt sich" or "Wertvolle Beute")
	c.icon:SetTexture(e.icon)
	c.rim:SetColorTexture(r, g, b, 1)
	title(c.name, (e.count > 1 and e.count .. "x " or "") .. e.name, 17.5, 14, r, g, b)
	put(c.how, e.how, { 0.8, 0.8, 0.8 })
	put(c.tip, e.tip, e.good and A.GREEN or A.GOLD)
	c.price:SetText(G.money(e.v))
end

function M.fillFarm(e)
	local c = M.farm
	local inf = B.itemInfo(e.item)
	local r, g, b = 0.6, 0.6, 0.6
	if inf then r, g, b = B.colorOf(inf.quality) else B.request(e.item) end
	c.icon:SetTexture(inf and inf.icon or B.iconOf(e.item) or M.COIN)
	c.rim:SetColorTexture(r, g, b, 1)
	title(c.name, e.name .. " lohnt sich", 15.5, 13, 1, 0.82, 0)
	put(c.how, ("%s  |cff%02x%02x%02x%s|r  %s"):format(G.percent(e.pct), r * 255, g * 255, b * 255, inf and inf.name or "Lade ...", G.money(e.net)),
		{ 0.8, 0.8, 0.8 })
	c.price:SetText(G.money(e.v))
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 2. Beute

M.done = {} -- schon gemeldet: "<Quelle>:<Link>" -> Zeit; ohne Quelle nur, solange das Beutefenster offen ist
M.shown = {} -- Gegenstand -> Zeit seiner letzten Karte

-- Ein Eintrag fuer die Karte, oder nil, wenn es nicht genug einbringt. Beim Aufheben Gebundenes kommt nie ins Auktionshaus.
function M.worth(link, name, icon, count, quality)
	local item = tonumber(link:match("item:(%d+)"))
	local w = item and G.worth(item, link)
	if not w then return nil end
	local _, _, _, _, _, _, _, _, _, _, vendor, _, _, bind = (GetItemInfo or C_Item.GetItemInfo)(link)
	if bind == 1 or bind == 4 then return nil end
	count, vendor = math.max(count or 1, 1), vendor or 0
	local e = { item = item, link = link, name = name or "?", icon = icon, count = count, q = quality, v = A.net(w.price * count) }
	e.how = w.usual and "Üblicher Erlös, nach Gebühr" or "Auktionshaus, nach Gebühr"
	e.tip, e.good = "Besser ins Auktionshaus", true
	if vendor * count >= e.v then
		e.v, e.how, e.tip = vendor * count, "Beim Händler", "Besser zum Händler"
	elseif w.rare or w.few or w.blind then
		e.tip, e.good = w.rare and "Verkauft sich selten" or w.few and "Gerade kaum im Angebot" or "Verkauf ungewiss", nil
	end
	return e.v >= M.limit() and e or nil
end

function M.tell(e)
	G.o.say("important", (e.roll and "Würfeln lohnt sich: " or "Wertvolle Beute: ") .. (e.count > 1 and e.count .. "x " or "") .. e.link .. (e.good and " bringt " or " bringt vielleicht ")
		.. G.money(e.v) .. (e.how == "Beim Händler" and " beim Händler" or " im Auktionshaus, nach der Gebühr")
		.. (e.good and "." or ". " .. e.tip .. "."))
end

-- Das Beutefenster: LOOT_READY kommt zuerst, und wer schnell pluendert, hat es bei LOOT_OPENED schon leer
function M.open()
	if not A.on("lootNote") then return end
	for slot = 1, GetNumLootItems() do
		local link = plain(GetLootSlotLink(slot))
		local icon, name, count, _, quality, locked = GetLootSlotInfo(slot)
		local e = link and not locked and M.worth(link, name, icon, count, quality) -- gesperrt: wird noch ausgewuerfelt
		local from = plain(GetLootSourceInfo and GetLootSourceInfo(slot))
		local key = (from or "?") .. ":" .. (link or "")
		if e and not M.done[key] then
			local now = GetTime()
			M.done[key] = now
			M.tell(e)
			if now - (M.shown[e.item] or -M.AGAIN) >= M.AGAIN then
				M.shown[e.item] = now
				M.build()
				M.push(M.loot, e)
			end
		end
	end
end

function M.closed()
	for key, at in pairs(M.done) do
		if key:sub(1, 1) == "?" or GetTime() - at > 600 then M.done[key] = nil end
	end
end

function M.roll(id, ms)
	if not A.on("lootNote") then return end
	local link = plain(GetLootRollItemLink(id))
	local icon, name, count, quality, bound = GetLootRollItemInfo(id)
	local e = link and not bound and M.worth(link, name, icon, count, quality)
	if not e then return end
	e.roll, e.ends = id, GetTime() + (ms or 60000) / 1000 + 1
	M.tell(e)
	if not e.good then e.how = e.tip end -- der Vorbehalt bleibt stehen, eine Zeile hoeher
	e.tip, e.good = "Wird gerade ausgewürfelt", nil
	M.build()
	M.push(M.loot, e)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 3. Gegner

M.met = {} -- Gegner -> Zeit der letzten Begegnung

function M.quiet()
	return not A.on("farmNote") or B.yes(IsInInstance()) or B.yes(UnitOnTaxi("player")) or B.yes(UnitIsDeadOrGhost("player"))
end

function M.meet(e)
	local now, last = GetTime(), M.met[e.id]
	M.met[e.id] = now
	if last and now - last < M.MISS then return end
	M.build()
	local c = M.farm
	M.push(c, e)
	table.sort(c.wait, function(a, b) return a.v > b.v end)
	c.wait[M.MOST + 1] = nil
	G.o.say("all", e.name .. " lohnt sich: im Schnitt " .. G.money(e.v) .. " je Kill.")
end

-- Ein Gegner in Sicht: Lebensbalken, Maus oder Ziel
function M.see(unit)
	local id = B.npcId(plain(UnitGUID(unit)))
	local e = id and G.mob(id, M.times())
	if e and not M.quiet() and B.yes(UnitCanAttack("player", unit)) and not B.yes(UnitIsDead(unit)) and not B.yes(UnitIsTapDenied(unit)) then
		M.meet(e)
	end
end

-- Nach einer neuen Rechnung: wer steht schon da?
function M.around()
	for i = 1, 40 do M.see("nameplate" .. i) end
end

-- Wo die lohnenden Gegner dieses Gebiets stehen: { { e, Kontinent, x, y }, ... }. Seltene und Einzelgaenger (e.rare) stehen kaum
-- einmal da, sie zaehlen nur, wenn man sie sieht.
function M.spots(P, map)
	local key = map .. ":" .. G.res.key .. ":" .. M.times()
	if M.spotKey == key then return M.spotList end
	local list = {}
	for id, e in pairs(G.res.mobs) do
		if not e.rare and G.mob(id, M.times()) then
			for _, s in ipairs(P.Codex.Npc(id).spawns) do
				if s.map == map then
					local land, x, y = P.Compat.MapToWorld(map, s.x, s.y, s.f)
					if land then list[#list + 1] = { e, land, x, y } end
				end
			end
		end
	end
	M.spotKey, M.spotList = key, list
	return list
end

function M.near()
	local P = Polestar
	if not (G.res and P and P.Compat and P.Codex) or M.quiet() then return end
	local map = P.Compat.GetUnitZone("player")
	local land, x, y = P.Compat.GetPlayerWorldPosition()
	if not (map and land) then return end
	for _, s in ipairs(M.spots(P, map)) do
		if s[2] == land and (s[3] - x) ^ 2 + (s[4] - y) ^ 2 <= M.NEAR ^ 2 then M.meet(s[1]) end
	end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 4. Einstellungen: ein kleines Fenster, dazu die beiden Karten als Muster

-- Zwei Muster mit den eingestellten Grenzen; ist eine Meldung aus, ist ihr Muster blass
function M.samples()
	local loot, farm = M.loot, M.farm
	loot.art.titleText:SetText("Wertvolle Beute")
	loot.icon:SetTexture(M.COIN)
	loot.rim:SetColorTexture(1, 0.82, 0, 1)
	title(loot.name, "Muster", 17.5, 14, 1, 0.82, 0)
	put(loot.how, "Gemeldet wird ab", { 0.8, 0.8, 0.8 })
	put(loot.tip, "Ziehen verschiebt beide", A.GREEN)
	loot.price:SetText(G.money(M.limit()))
	loot:SetAlpha(A.on("lootNote") and 1 or 0.35)
	farm.icon:SetTexture(M.COIN)
	farm.rim:SetColorTexture(1, 0.82, 0, 1)
	title(farm.name, "Muster lohnt sich", 15.5, 13, 1, 0.82, 0)
	put(farm.how, "Gemeldet wird ab", { 0.8, 0.8, 0.8 })
	local least = G.limit(M.times())
	farm.price:SetText(least and G.money(least) or M.times() .. "x")
	farm:SetAlpha(A.on("farmNote") and 1 or 0.35)
end

function M.sample(on)
	if M.moving then M.moved() end -- mitten im Ziehen geschlossen: sonst klebt es an der Maus
	for _, c in ipairs({ M.loot, M.farm }) do
		M.leave(c)
		c.sample = on
		c:SetMouseClickEnabled(on)
		if on then c.now = nil; c:Show() else M.next(c) end
	end
	if on then M.samples() end
end

-- Stelle des Reglers zu einem Wert: die letzte Stufe, die nicht darueber liegt
local function step(list, v)
	local at = 1
	for i, s in ipairs(list) do if s <= v then at = i end end
	return at
end

function M.fillWin()
	local w = M.win
	for _, r in ipairs(w.checks) do
		if A.on(r.key) then r.box:SetColorTexture(0.94, 0.78, 0.27, 1) else r.box:SetColorTexture(0.3, 0.3, 0.3, 1) end
	end
	w.lootText:SetText("ab " .. G.money(M.limit()))
	local least = G.limit(M.times())
	w.farmText:SetText(M.times() .. "x üblich" .. (least and ", ab " .. G.money(least) or ""))
	M.samples()
end

function M.buildWin()
	local K = X.kanal
	local w = K.window("SarevocSoftGuiderMelderFenster", 270)
	M.win = w
	w:SetHeight(214)
	w.checks = {}
	local function text(font, point, x, y, str)
		local t = w:CreateFontString(nil, "OVERLAY", font)
		t:SetPoint(point, w, point, x, y)
		t:SetText(str)
		return t
	end
	local function check(y, key, str)
		local b = K.row(w, y, str, function() X.setOn(key, not A.on(key)) end, 26)
		b.key = key
		b.box = b:CreateTexture(nil, "ARTWORK")
		b.box:SetSize(12, 12)
		b.box:SetPoint("LEFT", b, "LEFT", 6, 0)
		w.checks[#w.checks + 1] = b
	end
	local function track(y, list, key, get)
		local s = K.track(w, 250, 1, #list, 1, function(v)
			local new = list[math.floor(v + 0.5)]
			if new == get() then return end
			db()[key] = new
			M.fillWin()
		end)
		s:SetPoint("TOPLEFT", w, "TOPLEFT", 10, y)
		s:SetValue(step(list, get()))
		return s
	end
	text("GameFontNormal", "TOPLEFT", 10, -8, "Meldungen am oberen Bildrand")
	check(-26, "lootNote", "Wertvolle Beute")
	w.lootText = text("GameFontHighlight", "TOPRIGHT", -10, -30, "")
	check(-76, "farmNote", "Lohnende Gegner")
	w.farmText = text("GameFontHighlight", "TOPRIGHT", -10, -80, "")
	w.lootTrack = track(-50, M.LOOT, "loot", M.limit)
	w.farmTrack = track(-100, M.FARM, "farm", M.times)
	local hint = text("GameFontHighlightSmall", "TOPLEFT", 10, -126, "Zieh eines der beiden Muster dorthin, wo die Meldungen erscheinen sollen.")
	hint:SetWidth(250)
	hint:SetJustifyH("LEFT")
	w.more = K.row(w, -166, "Alle Einstellungen ...", function() w:Hide(); X.openSettings() end)
	w.close = K.row(w, -188, "Schließen", function() w:Hide() end)
	w:SetScript("OnShow", function() M.sample(true) end) -- auch, wenn die Oberflaeche kurz ausgeblendet war (Alt+Z)
	w:SetScript("OnHide", function() M.sample(false) end)
end

-- Unter die Muster, oder darueber, wenn dort kein Platz ist
function M.putWin()
	local w, f = M.win, M.anchor
	if not w then return end
	w:ClearAllPoints()
	if f:GetBottom() > w:GetHeight() + 10 then w:SetPoint("TOP", f, "BOTTOM", 0, -8) else w:SetPoint("BOTTOM", f, "TOP", 0, 20) end
end

function M.toggleWin()
	M.build()
	if not M.win then M.buildWin() end
	if M.win:IsShown() then M.win:Hide(); return end
	M.putWin()
	M.win:Show()
	M.fillWin()
end
X.openNotes = M.toggleWin
-- Nach jeder Aenderung an den Einstellungen, hier wie dort
X.notesRefresh = function()
	if M.win and M.win:IsShown() then M.fillWin() end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 5. Ereignisse

M.EVENTS = {
	LOOT_READY = function() M.open() end,
	LOOT_OPENED = function() M.open() end,
	LOOT_CLOSED = function() M.closed() end,
	START_LOOT_ROLL = function(id, ms) M.roll(id, ms) end,
	CANCEL_LOOT_ROLL = function(id) M.drop(id) end,
	CANCEL_ALL_LOOT_ROLLS = function() M.drop() end,
	NAME_PLATE_UNIT_ADDED = function(unit) M.see(unit) end,
	UPDATE_MOUSEOVER_UNIT = function() M.see("mouseover") end,
	PLAYER_TARGET_CHANGED = function() M.see("target") end,
	-- Der Name eines Gegenstands ist da, auf den eine Karte wartet
	GET_ITEM_INFO_RECEIVED = function(id)
		local c = M.farm
		if c and c.now and c.now.item == id then c.fill(c.now) end
	end,
}

-- Ein Fehler hier darf weder das Pluendern noch den Kampf stoeren; derselbe wird nur einmal gemeldet
local function guard(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and M.err ~= err then
		M.err = err
		G.o.say("error", "Der Melder hatte einen Fehler: " .. tostring(err))
	end
end

-- Los geht es, sobald Gold.lua angeschlossen ist (Find.goldInit)
function M.start()
	local ev = CreateFrame("Frame")
	M.ev = ev
	for name in pairs(M.EVENTS) do pcall(ev.RegisterEvent, ev, name) end
	ev:SetScript("OnEvent", function(_, event, ...) guard(M.EVENTS[event], ...) end)
	G.done = function() guard(M.around) end
	C_Timer.NewTicker(M.LOOK, function() guard(M.near) end)
end
X.startNotes = M.start

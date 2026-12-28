-- Chat.lua (ab 1.36.0): Kanalknoepfe am Chatfenster. Ein Klick auf /s, /p, /g und so weiter stellt das Eingabefeld des Spiels
-- auf diesen Kanal und oeffnet es. Jeder Knopf hat die Farbe seines Kanals; hervorgehoben ist der, in den die naechste
-- Nachricht geht. Beim Betreten einer Gruppe wechselt der Kanal einmal von selbst zu ihr und beim Verlassen zurueck.
--
-- Im Bosskampf sperrt der Client Nachrichten, an denen ein Addon beteiligt war. Dafuer reicht es, dass ein Addon das Feld
-- oeffnet oder Text hineinschreibt, und das wirkt bis zum Neuladen nach. Deshalb geschieht hier beides nie: Die Knoepfe
-- lassen die linke Maustaste durch, und der Klick trifft das Eingabefeld selbst (K.reach). Von hier kommt nur der Kanal;
-- den liest das Feld aus Attributen, und die sind der vorgesehene Weg vom Addon zum gesicherten Teil des Clients.
-- Ein- und ausgeschaltet wird ueber ns.Menu.showChan (Hauptdatei, S().chanBar); aller Zustand liegt in der Tabelle K.
-- Lizenz: GPLv3, siehe LICENSE.

local _, ns = ...
ns = ns or {}
ns.Menu = ns.Menu or {}

local X = ns.Menu
-- W, H: Groesse eines Knopfs, GAP: Abstand, LEVEL: Ebene der Leiste (ueber den Reitern des Chats), TABS: Hoehe der Reiter.
local K = { W = 26, H = 20, GAP = 3, LEVEL = 20, TABS = 28 }
X.kanal = K

-- key: Kanalart des Spiels, cmd: Aufschrift, text: Name im Client, off: ab Werk nicht dabei.
K.KINDS = {
	{ key = "SAY", cmd = "/s", text = "SAY_MESSAGE" },
	{ key = "PARTY", cmd = "/p", text = "PARTY_MESSAGE" },
	{ key = "RAID", cmd = "/ra", text = "RAID_MESSAGE" },
	{ key = "GUILD", cmd = "/g", text = "GUILD_MESSAGE" },
	{ key = "WHISPER", cmd = "/w", text = "WHISPER_MESSAGE" },
	{ key = "YELL", cmd = "/y", text = "YELL_MESSAGE", off = true },
}

-- Leisten des Spiels, die unter dem Chatfenster liegen koennen. Die Knoepfe duerfen keine davon verdecken.
K.OTHERS = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight", "MultiBar5",
	"MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar", "MultiCastActionBarFrame" }

local ev = CreateFrame("Frame")

-- Merker, fuer das Konto: SarevocSoftGuiderDB.kanal = { place, show, hit, miss, fade, auto }. place = "up" ist oben rechts
-- (fehlt = unten links), show merkt je Knopf nur die Abweichung von ab Werk, hit und miss siehe K.reach, fade siehe K.fade,
-- auto = false schaltet den Wechsel mit der Gruppe ab.
local function db()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local d = SarevocSoftGuiderDB.kanal
	if type(d) ~= "table" then d = {}; SarevocSoftGuiderDB.kanal = d end
	return d
end

local function inFight() return InCombatLockdown() and true or false end

-- Im Bosskampf gibt der Client manches nur als verborgenen Wert heraus, etwa den Namen eines Fluesternden. Ein Addon darf
-- damit nicht vergleichen; hier gilt so ein Wert als unbekannt.
local function plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end
K.plain = plain

---------------------------------------------------------------- Welche Knoepfe

-- Nummerierte Kanaele. Die Nummern wechseln je Charakter, gemerkt wird deshalb die Kennung des Spiels (1 Allgemein,
-- 2 Handel, 22 und 23 Verteidigung), bei eigenen Kanaelen der Name. away: den Kanal gibt es hier gerade nicht.
local function addChannels(list, ...)
	for i = 1, select("#", ...), 3 do
		local no, name, away = select(i, ...)
		local info = C_ChatInfo.GetChannelInfoFromIdentifier(name)
		local zone = info and info.zoneChannelID or 0
		if C_ChatInfo.IsChannelRegional(no) then away = away or not C_ChatInfo.IsRegionalServiceAvailable() end
		list[#list + 1] = { no = no, cmd = "/" .. no, name = no .. ". " .. ChatFrameUtil.ResolveChannelName(name), away = away,
			key = zone > 0 and "z" .. zone or "n:" .. name, off = zone == 22 or zone == 23 }
	end
end

function K.all()
	local list = {}
	for _, e in ipairs(K.KINDS) do list[#list + 1] = e end
	addChannels(list, GetChannelList())
	return list
end

function K.wanted(e)
	local v = db().show
	v = v and v[e.key]
	if v == nil then return not e.off end
	return v
end

function K.name(e) return e.name or _G[e.text] or e.cmd end
function K.color(e) return ChatTypeInfo[e.no and "CHANNEL" .. e.no or e.key] or ChatTypeInfo.CHANNEL end

-- An wen /w geht: an den, der zuletzt gefluestert hat, sonst an den, dem zuletzt gefluestert wurde, sonst an den, der
-- schon im Feld steht. Dritter Wert wahr: Der Client haelt den Namen gerade verborgen.
function K.tell()
	local ok, name, kind = pcall(ChatFrameUtil.GetLastTellTarget)
	if ok and not name then ok, name, kind = pcall(ChatFrameUtil.GetLastToldTarget) end
	if ok and not name then
		local box = K.box()
		kind = plain(box:GetChatType())
		name = (kind == "WHISPER" or kind == "BN_WHISPER") and box:GetTellTarget() or nil
	end
	if not ok or (name and not plain(name)) then return nil, nil, true end
	return name, kind
end

-- Warum ein Kanal gerade nicht geht; nil, wenn er geht.
function K.why(e)
	if e.no then return e.away and "Diesen Kanal gibt es hier gerade nicht." or nil end
	if e.key == "PARTY" and not IsInGroup() then return "Du bist in keiner Gruppe." end
	if e.key == "RAID" and not IsInRaid() then return "Du bist in keinem Schlachtzug." end
	if e.key == "GUILD" and not IsInGuild() then return "Du bist in keiner Gilde." end
	if e.key == "WHISPER" then
		local name, _, hidden = K.tell()
		if hidden then
			return "Im Bosskampf verbirgt das Spiel den Namen. Antworten geht mit der Taste " .. (GetBindingKey("REPLY") or "R") .. "."
		end
		if not name then return "Dich hat noch niemand angeflüstert." end
	end
end

---------------------------------------------------------------- Eingabefeld

-- Dasselbe Feld, das auch Enter oeffnet.
function K.box() return ChatFrameUtil.ChooseBoxForSend() end

-- Wohin die naechste Nachricht geht: Kanalart und bei nummerierten Kanaelen die Nummer. Gibt es Gruppe oder Gilde nicht
-- mehr, nimmt das Spiel beim Oeffnen Sagen.
function K.current(box)
	local t = plain(box:GetChatType())
	if t == "CHANNEL" then return t, box:GetChannelTarget() end
	if t == "INSTANCE_CHAT" then t = IsInRaid() and "RAID" or "PARTY" end
	if t == "BN_WHISPER" then t = "WHISPER" end
	if (t == "PARTY" and not IsInGroup()) or (t == "RAID" and not IsInRaid()) or (t == "GUILD" and not IsInGuild()) then
		t = "SAY"
	end
	return t
end

-- Stellt den Kanal ein. Von selbst merkt ihn sich das Spiel erst mit der ersten Nachricht; damit der Knopf auch nach Esc
-- gilt, wird er hier gleich gemerkt. Nur Schreien gilt wie im Spiel fuer eine Nachricht, und die eigenen Fenster einzelner
-- Fluestergespraeche behalten ihr Gespraech. Ohne box ist es das Feld, das auch Enter oeffnet.
function K.set(e, box)
	local t = e.key
	box = box or K.box()
	if e.no then
		t = "CHANNEL"
		box:SetChannelTarget(e.no)
	elseif t == "WHISPER" then
		local name, kind = K.tell()
		t = kind
		box:SetTellTarget(name)
	end
	box:SetChatType(t)
	-- Steht im Feld noch der verborgene Name eines Fluesternden, duerfte die Kopfzeile von hier aus nicht rechnen.
	if issecretvalue and issecretvalue(box:GetTellTarget()) then box:SetTellTarget(nil) end
	-- UpdateHeader macht in Instanzgruppen aus Gruppe von selbst den Instanzchat
	if not pcall(box.UpdateHeader, box) then K.paint() end
	t = plain(box:GetChatType())
	if t and ChatTypeInfo[t].sticky == 1 and not box.chatFrame.isTemporary then box:SetStickyType(t) end
end

---------------------------------------------------------------- Gruppe

K.GROUP = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

-- Merkt, wenn der Spieler eine Gruppe betritt oder verlaesst. Auch der erste Blick nach dem Einloggen oder Neuladen zaehlt:
-- Das Spiel faengt dann immer bei Sagen an.
function K.group()
	local now = IsInGroup() and true or false
	if now ~= K.grouped then K.swap = now and "in" or "out" end
	K.grouped = now
end

-- Der Wechsel dazu, einmal: beim Betreten in den Kanal der Gruppe, beim Verlassen von dort zurueck auf Sagen. Danach gilt,
-- was der Spieler waehlt; wer beim Verlassen in der Gilde oder bei jemandem schreibt, bleibt dort. Solange ein Feld offen
-- ist, wartet der Wechsel, sonst ginge ein angefangener Satz an die Falschen; K.paint holt ihn nach.
function K.join()
	local to, boxes = K.swap, {}
	if not to or ChatFrameUtil.GetActiveWindow() then return end
	K.swap = nil
	if db().auto == false then return end
	if to == "in" then
		boxes[ChatFrame1EditBox], boxes[K.box()] = true, true
	else
		for _, name in ipairs(CHAT_FRAMES) do
			local box = _G[name] and _G[name].editBox
			if box and K.GROUP[plain(box:GetStickyType())] then boxes[box] = true end
		end
	end
	for box in pairs(boxes) do
		if not box.chatFrame.isTemporary then
			K.set(K.KINDS[to == "out" and 1 or IsInRaid() and 3 or 2], box)
		end
	end
end

---------------------------------------------------------------- Klick

-- Bereitet den Klick vor, solange die Maus auf dem Knopf p steht. Sein Linksklick faellt durch ihn hindurch, und darunter
-- wird das Eingabefeld so weit klickbar, dass es bis hierher reicht: Das Spiel oeffnet es dann selbst. Ist das Feld gerade
-- ganz verborgen (Chatstil "Klassisch"), liegt die Maustaste stattdessen so lange auf dem Tastenbefehl "Chat oeffnen"; das
-- geht nur ausserhalb des Kampfes. Diesen Weg nimmt der Knopf auch, wenn der erste ein Mal nicht zum Ziel gefuehrt hat
-- (miss) und noch nie (hit). Geht ein Kanal nicht, faengt der Boden unter den Knoepfen den Klick ab.
function K.reach(p)
	K.back()
	if p.why then return end
	local box, d = K.box(), db()
	if (not box:IsShown() or (d.miss and not d.hit)) and not inFight() then
		K.keyed = true
		K.floor:Hide()
		SetOverrideBinding(ev, true, "BUTTON1", "OPENCHAT")
	elseif box:IsShown() then
		local s = box:GetEffectiveScale()
		local l, b, w, h = p:GetScaledRect()
		local x, y, bw, bh = box:GetScaledRect()
		if not (l and x) then return end
		local il, ir, it, ib = box:GetHitRectInsets()
		K.wide = { box, il, ir, it, ib }
		box:SetHitRectInsets(math.min(il, (l - x) / s), math.min(ir, (x + bw - l - w) / s),
			math.min(it, (y + bh - b - h) / s), math.min(ib, (b - y) / s))
	end
end

-- Nimmt beides wieder weg.
function K.back()
	local w = K.wide
	if w then
		K.wide = nil
		w[1]:SetHitRectInsets(w[2], w[3], w[4], w[5])
	end
	if K.keyed and not inFight() then
		K.keyed = nil
		ClearOverrideBindings(ev)
		K.floor:Show()
	end
end

-- Stand vor dem naechsten Klick: ob das Feld schon offen ist und ob er es ueber die Klickflaeche oeffnen soll.
function K.note() K.had, K.byBox = K.box():HasFocus(), K.wide ~= nil end

function K.enter(p)
	K.over = p
	K.paint() -- frisch, und bereitet den Klick vor
	K.note()
	K.tip(p)
	ev:RegisterEvent("GLOBAL_MOUSE_DOWN")
	ev:RegisterEvent("GLOBAL_MOUSE_UP")
end

function K.leave(p)
	if K.over ~= p then return end
	K.over = nil
	K.back()
	GameTooltip:Hide()
	ev:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	if not K.down then ev:UnregisterEvent("GLOBAL_MOUSE_UP") end
end

-- Der Klick ist vorbei. Das Feld hat ihn wie jeden Klick in seinen Text genommen: Der Cursor kommt zurueck ans Ende. Steht
-- es nicht offen, gilt der Kanal trotzdem, und der Hinweis nennt die Taste.
function K.finish(down)
	local box = down.box
	if box:HasFocus() then
		if down.byBox and not down.had then db().hit = true end
		local text = plain(box:GetText())
		if text and text ~= "" then
			box:ClearHighlightText()
			box:SetCursorPosition(#text)
		end
	elseif K.over == down.p then
		if down.byBox then db().miss = true end
		K.reach(down.p)
		K.tip(down.p, "Der Kanal steht. Drück Enter zum Schreiben.")
	end
	K.note()
end

local function mouse(event, which)
	if which ~= "LeftButton" then return end
	local p, down = K.over, K.down
	if event == "GLOBAL_MOUSE_DOWN" then
		if not p or not p.e or K.why(p.e) then return end -- frisch gefragt: Die Gruppe kann seit dem Malen weg sein
		K.down = { p = p, box = K.box(), had = K.had, byBox = K.byBox }
		GameTooltip:Hide()
		K.set(p.e)
	elseif down then
		K.down = nil
		if not p then ev:UnregisterEvent("GLOBAL_MOUSE_UP") end
		C_Timer.After(0, function() K.finish(down) end)
	end
end

---------------------------------------------------------------- Aussehen

function K.tip(p, hint)
	local e, c = p.e, K.color(p.e)
	local text = "Klick: in diesen Kanal schreiben."
	if e.key == "WHISPER" and not p.why then
		text = "Klick: " .. K.tell() .. " antworten."
	elseif e.key == "YELL" then
		text = "Klick: eine Nachricht schreien. Danach gilt wieder der Kanal davor."
	end
	GameTooltip:SetOwner(p, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	if K.up then
		GameTooltip:SetPoint("BOTTOMRIGHT", K.bar, "TOPRIGHT", 0, 4)
	else
		GameTooltip:SetPoint("TOPLEFT", K.bar, "TOPRIGHT", 8, 0)
	end
	GameTooltip:AddLine(K.name(e), c.r, c.g, c.b)
	if hint or p.why then
		GameTooltip:AddLine(hint or p.why, 1, 0.82, 0, true)
	else
		GameTooltip:AddLine(text, 1, 1, 1, true)
	end
	GameTooltip:AddLine("Rechtsklick: Knöpfe, Platz und Hintergrund einstellen.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

-- Transparenz des Hintergrunds in Prozent, 0 bis 100. Ab Werk ist nur die Schrift zu sehen.
function K.fade()
	local v = db().fade
	return type(v) == "number" and math.max(0, math.min(100, v)) or 100
end

function K.setFade(v)
	v = math.floor(v / 5 + 0.5) * 5
	db().fade = v < 100 and v or nil
	K.win.value:SetText(v .. " %")
	K.paint()
end

-- now: Kanal der naechsten Nachricht. why: geht gerade nicht, blass und fast grau. Durchsichtig wird nur der Hintergrund;
-- die Schrift bleibt voll da und traegt einen dunklen Rand, damit sie ueber jedem Boden lesbar ist. Den Kanal der naechsten
-- Nachricht zeigt eine volle Farbflaeche mit dunkler Schrift oder, wenn von ihr zu wenig uebrig ist, ein Strich darunter.
function K.dress(p, c, now, why)
	local r, g, b, left = c.r, c.g, c.b, 1 - K.fade() / 100
	if why then
		local grey = (r + g + b) / 3 * 0.65
		r, g, b = r * 0.35 + grey, g * 0.35 + grey, b * 0.35 + grey
	end
	local low, high, a = now and 0.62 or 0.12, now and 0.95 or 0.38, (now and 1 or 0.85) * left
	p.bg:SetGradient("VERTICAL", CreateColor(r * low, g * low, b * low, a), CreateColor(r * high, g * high, b * high, a))
	for _, t in ipairs(p.edges) do t:SetColorTexture(r, g, b, (now and 1 or 0.8) * left) end
	local dark, up = now and left > 0.65, now and 0.35 or 0
	p.line:SetColorTexture(r, g, b, 1)
	p.line:SetShown(now and not dark)
	p.text:SetFont(p.font, p.size, dark and "" or "OUTLINE")
	if dark then p.text:SetTextColor(0.05, 0.05, 0.08) else p.text:SetTextColor(r + (1 - r) * up, g + (1 - g) * up, b + (1 - b) * up) end
	p.text:SetShadowColor(0, 0, 0, dark and 0 or 1)
	p:SetAlpha(why and 0.45 or 1)
end

-- Solange geschrieben wird, hebt das Spiel das Feld in die Schicht DIALOG und dort bei jedem Klick ganz nach vorn. Die
-- Leiste steht dann eine Schicht darueber; sonst laege das vergroesserte Feld ueber dem Knopf, und die Maus verloere ihn.
function K.layer()
	local box = ChatFrameUtil.GetActiveWindow()
	local strata = box and box:IsShown() and "FULLSCREEN" or "MEDIUM"
	K.bar:SetFrameStrata(strata)
	for _, p in ipairs(K.plates) do p:SetFrameStrata(strata) end
end

-- Laeuft nach jeder Aenderung am Eingabefeld mit, ob vom Knopf, von der Tastatur oder vom Spiel.
function K.paint()
	if not K.on then return end
	local key, no = K.current(K.box())
	for _, p in ipairs(K.plates) do
		local e = p.e
		if e then
			p.why = K.why(e)
			p.now = not p.why and (e.no and key == "CHANNEL" and no == e.no or not e.no and key == e.key) or false
			K.dress(p, K.color(e), p.now, p.why)
		end
	end
	K.layer()
	if K.over then K.reach(K.over) end
	if K.swap and not ChatFrameUtil.GetActiveWindow() then K.soon() end -- das Feld ist gerade zugegangen
end

---------------------------------------------------------------- Platz

function K.covered()
	local l, b, w, h = K.bar:GetScaledRect()
	if not l then return false end
	if b < 0 then return true end
	local list = {}
	for _, name in ipairs(K.OTHERS) do list[#list + 1] = _G[name] end
	local caps = MainActionBar and MainActionBar.EndCaps
	list[#list + 1] = caps and caps.LeftEndCap -- der Greif links an der Leiste
	for _, f in ipairs(list) do
		if f:IsVisible() then
			local x, y, fw, fh = f:GetScaledRect()
			if x and x < l + w and l < x + fw and y < b + h and b < y + fh then return true end
		end
	end
	return false
end

-- Rechter Rand der Reiter ueber dem Chat.
function K.tabsEnd()
	local x = 0
	for _, f in ipairs(FCFDock_GetChatFrames(GENERAL_CHAT_DOCK)) do
		local tab = _G[f:GetName() .. "Tab"]
		if tab and tab:IsShown() then x = math.max(x, plain(tab:GetRight()) or 0) end
	end
	return x
end

-- Unten links unter dem Eingabefeld oder oben rechts neben den Reitern. Ist unten kein Platz (Bildschirmrand oder eine
-- Aktionsleiste), steht die Leiste oben; reichen die Reiter bis zu ihr, eine Zeile hoeher. Neben den Reitern haben die
-- Emote- und Textknoepfe Vorrang (Texte.lua), dann steht sie ueber ihnen. Manche Addons setzen das Feld ueber den Chat,
-- dann zaehlt der Rand des Chatfensters.
function K.place()
	local bar, box, bg = K.bar, ChatFrame1EditBox, ChatFrame1Background
	local up = db().place == "up"
	if not up then
		local low = (box:GetBottom() or 0) > (bg:GetBottom() or 0) and bg or box
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", low, "BOTTOMLEFT", low == box and 3 or 0, 0)
		up = K.covered()
	end
	K.up = up
	if up then
		local high = (box:GetTop() or 0) > (bg:GetTop() or 0) and box or bg
		local taken = X.texte and X.texte.high
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMRIGHT", high, "TOPRIGHT", 0, taken and taken + K.GAP or 2)
		if not taken and K.tabsEnd() > (bar:GetLeft() or 0) then
			bar:ClearAllPoints()
			bar:SetPoint("BOTTOMRIGHT", high, "TOPRIGHT", 0, 2 + K.TABS)
		end
	end
	if K.win and K.win:IsShown() then K.placeWin() end
end

---------------------------------------------------------------- Fenster zum Rechtsklick

-- Eine Zeile des Fensters; die Zeilen werden wiederverwendet, weil die Zahl der Kanaele wechselt.
local function winRow(i)
	local w = K.win
	local r = w.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, w)
	w.rows[i] = r
	r:SetSize(242, 20)
	r:SetPoint("TOPLEFT", w, "TOPLEFT", 4, -4 - (i - 1) * 20)
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	r.box = r:CreateTexture(nil, "ARTWORK")
	r.box:SetSize(12, 12)
	r.box:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	r.text:SetJustifyH("LEFT")
	r.text:SetWordWrap(false) -- lange Kanalnamen enden am Fensterrand
	r:SetScript("OnClick", function(self) self.fn() end)
	return r
end

-- Ein Regler von low bis high, zum Ziehen und mit dem Mausrad; auch fuer Zeichen.lua und Melder.lua. fn bekommt den Wert.
function K.track(w, width, low, high, step, fn)
	local s = CreateFrame("Slider", nil, w)
	s:SetOrientation("HORIZONTAL")
	s:SetSize(width, 16)
	local rail = s:CreateTexture(nil, "BACKGROUND")
	rail:SetColorTexture(0.35, 0.35, 0.35, 1)
	rail:SetSize(width, 4)
	rail:SetPoint("CENTER", s, "CENTER", 0, 0)
	s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
	local thumb = s:GetThumbTexture()
	thumb:SetSize(8, 16)
	thumb:SetVertexColor(0.94, 0.78, 0.27, 1)
	s:SetMinMaxValues(low, high)
	s:SetValueStep(step)
	s:SetObeyStepOnDrag(true)
	s:SetScript("OnValueChanged", function(_, v) fn(v) end)
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(self:GetValue() + delta * step) end)
	return s
end

-- Eine Zeile zum Anklicken in einem Fenster aus K.window, y unter der Oberkante, Text ab x; auch fuer Zeichen.lua und Melder.lua.
function K.row(w, y, text, fn, x)
	local r = CreateFrame("Button", nil, w)
	r:SetSize(w:GetWidth() - 8, 20)
	r:SetPoint("TOPLEFT", w, "TOPLEFT", 4, y)
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.12)
	local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	t:SetPoint("LEFT", r, "LEFT", x or 6, 0)
	t:SetText(text)
	r:SetScript("OnClick", fn)
	return r
end

function K.fillWin()
	local w, n = K.win, 0
	-- on: Haken golden oder grau, nil: kein Haken; ohne fn ist die Zeile eine Ueberschrift
	local function row(text, on, fn)
		n = n + 1
		local r = winRow(n)
		r.fn = fn
		r:EnableMouse(fn ~= nil)
		r.box:SetShown(on ~= nil)
		if on then r.box:SetColorTexture(0.94, 0.78, 0.27, 1) else r.box:SetColorTexture(0.3, 0.3, 0.3, 1) end
		r.text:ClearAllPoints()
		r.text:SetPoint("LEFT", r, "LEFT", on == nil and 6 or 26, 0)
		r.text:SetPoint("RIGHT", r, "RIGHT", -4, 0)
		r.text:SetFontObject(fn and GameFontHighlight or GameFontNormal)
		r.text:SetText(text)
		r:Show()
	end
	row("Kanalknöpfe am Chatfenster")
	for _, e in ipairs(K.all()) do
		local c = K.color(e)
		row(("|cff%02x%02x%02x%s|r  %s"):format(c.r * 255, c.g * 255, c.b * 255, e.cmd, K.name(e)), K.wanted(e),
			function() K.toggle(e) end)
	end
	local up = db().place == "up"
	row("Platz")
	row(K.up and not up and "Unten links (kein Platz)" or "Unten links am Eingabefeld", not up, function() K.move(nil) end)
	row("Oben rechts neben den Reitern", up, function() K.move("up") end)
	row("Mit der Gruppe wechseln")
	local auto = db().auto ~= false
	row("Beitritt: /p, Verlassen: /s", auto, function()
		if auto then db().auto = false else db().auto = nil end
		K.fillWin()
	end)
	row("Transparenz des Hintergrunds")
	w.value:ClearAllPoints()
	w.value:SetPoint("TOPRIGHT", w, "TOPRIGHT", -10, -8 - (n - 1) * 20)
	n = n + 1
	winRow(n):Hide() -- hier liegt der Regler
	w.slider:ClearAllPoints()
	w.slider:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -6 - (n - 1) * 20)
	w.slider:SetValue(K.fade())
	w.value:SetText(K.fade() .. " %")
	row("Alle Einstellungen ...", nil, function() w:Hide(); X.openSettings() end)
	row("Schließen", nil, function() w:Hide() end)
	for i = n + 1, #w.rows do w.rows[i]:Hide() end
	w:SetHeight(n * 20 + 8)
end

function K.toggle(e)
	local on = K.wanted(e)
	if on then
		local n = 0
		for _, o in ipairs(K.all()) do
			if K.wanted(o) then n = n + 1 end
		end
		if n < 2 then return end -- einer bleibt, sonst kaeme man an dieses Fenster nicht mehr heran
	end
	local d = db()
	d.show = d.show or {}
	if on == not e.off then d.show[e.key] = not on else d.show[e.key] = nil end
	K.refresh()
end

function K.move(place)
	db().place = place
	K.refresh()
end

function K.placeWin()
	local w, side = K.win, K.up and "RIGHT" or "LEFT"
	w:ClearAllPoints()
	if (K.bar:GetTop() or 0) > UIParent:GetHeight() / 2 then
		w:SetPoint("TOP" .. side, K.bar, "BOTTOM" .. side, 0, -4)
	else
		w:SetPoint("BOTTOM" .. side, K.bar, "TOP" .. side, 0, 4)
	end
end

-- Schwarzes Fenster mit goldenem Rand, noch leer und verborgen; auch fuer Texte.lua.
function K.window(name, width)
	local w = CreateFrame("Frame", name, UIParent)
	w:SetWidth(width)
	w:SetFrameStrata("FULLSCREEN_DIALOG") -- auch ueber dem offenen Eingabefeld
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
	if UISpecialFrames then table.insert(UISpecialFrames, name) end -- Esc schliesst
	w:Hide()
	return w
end

function K.toggleWin()
	if not K.win then
		K.win = K.window("SarevocSoftGuiderKanalFenster", 250)
		K.win.rows = {}
		K.win.slider = K.track(K.win, 230, 0, 100, 5, K.setFade)
		K.win.value = K.win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	end
	if K.win:IsShown() then K.win:Hide(); return end
	if X.texte and X.texte.win then X.texte.win:Hide() end
	GameTooltip:Hide()
	K.fillWin()
	K.placeWin()
	K.win:Show()
end

---------------------------------------------------------------- Aufbau

local function newPlate()
	local p = CreateFrame("Frame", nil, K.bar)
	K.plates[#K.plates + 1] = p
	p:SetSize(K.W, K.H)
	p:SetFrameLevel(K.LEVEL + 1)
	p:EnableMouse(true)
	p:SetPassThroughButtons("LeftButton") -- im Kampf gesperrt, deshalb entstehen Knoepfe nur ausserhalb
	p.bg = p:CreateTexture(nil, "BACKGROUND")
	p.bg:SetAllPoints()
	p.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
	p.edges = {}
	for _, s in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
		{ "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
		local t = p:CreateTexture(nil, "BORDER")
		t:SetPoint(s[1], p, s[1], 0, 0)
		t:SetPoint(s[2], p, s[2], 0, 0)
		if s[3] then t:SetWidth(s[3]) end
		if s[4] then t:SetHeight(s[4]) end
		p.edges[#p.edges + 1] = t
	end
	local glow = p:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetColorTexture(1, 1, 1, 0.18)
	p.text = p:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
	p.text:SetPoint("CENTER", p, "CENTER", 0, 0)
	p.text:SetShadowOffset(1, -1)
	p.font, p.size = p.text:GetFont()
	p.line = p:CreateTexture(nil, "ARTWORK")
	p.line:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 3, 0)
	p.line:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -3, 0)
	p.line:SetHeight(2)
	p:SetScript("OnEnter", K.enter)
	p:SetScript("OnLeave", K.leave)
	p:SetScript("OnHide", K.leave)
	p:SetScript("OnMouseUp", function(_, which)
		if which == "RightButton" then K.toggleWin() end
	end)
end

-- Neue Chatfenster bringen eigene Eingabefelder mit; jedes wird einmal beobachtet.
local function watch()
	for _, name in ipairs(CHAT_FRAMES) do
		local box = _G[name] and _G[name].editBox
		if box and not K.seen[box] then
			K.seen[box] = true
			hooksecurefunc(box, "UpdateHeader", K.paint)
			box:HookScript("OnHide", K.paint) -- im Chatstil "Klassisch" verschwindet das Feld ohne neue Kopfzeile
		end
	end
end

local function build()
	K.plates, K.seen = {}, {}
	K.bar = CreateFrame("Frame", "SarevocSoftGuiderKanaele", UIParent)
	K.bar:SetFrameLevel(K.LEVEL)
	-- Der Boden liegt unter Knoepfen und Eingabefeld: Ein Klick, den keins von beiden nimmt, geht nicht in die Welt.
	K.floor = CreateFrame("Frame", nil, UIParent)
	K.floor:SetFrameStrata("BACKGROUND")
	K.floor:SetAllPoints(K.bar)
	K.floor:EnableMouse(true)
	hooksecurefunc("FCFDock_CalculateTabSize", K.soon) -- laeuft, wenn sich an den Reitern etwas aendert
	ChatFrame1:HookScript("OnSizeChanged", K.soon)
	EventRegistry:RegisterCallback("EditMode.Exit", K.soon, K)
end

function K.refresh()
	K.on = X.showChan and X.showChan() and not (X.originalActive and X.originalActive()) and true or false
	K.group()
	if not K.on then
		K.swap = nil
		if K.bar then K.bar:Hide(); K.floor:Hide() end
		if K.win then K.win:Hide() end
		return
	end
	if not K.bar then build() end
	watch()
	local list = {}
	for _, e in ipairs(K.all()) do
		if K.wanted(e) then list[#list + 1] = e end
	end
	K.due = nil
	while #K.plates < #list do
		if inFight() then K.due = true; break end
		newPlate()
	end
	local n, step = math.min(#list, #K.plates), K.W + K.GAP
	local per = math.max(1, math.floor((ChatFrame1EditBox:GetWidth() - 3 + K.GAP) / step)) -- so viele passen in eine Reihe
	for i, p in ipairs(K.plates) do
		p.e = list[i]
		if p.e then
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", K.bar, "TOPLEFT", (i - 1) % per * step, -math.floor((i - 1) / per) * (K.H + K.GAP))
			p.text:SetText(p.e.cmd)
		end
		p:SetShown(p.e ~= nil)
	end
	K.bar:SetSize(math.max(1, math.min(n, per) * step - K.GAP), math.max(1, math.ceil(n / per) * (K.H + K.GAP) - K.GAP))
	K.bar:SetShown(n > 0)
	K.floor:SetShown(n > 0) -- K.paint nimmt ihn wieder weg, wo ein Klick die Tastenbelegung treffen soll
	K.place()
	K.join()
	K.paint()
	if K.win and K.win:IsShown() then K.fillWin() end
end
X.chanRefresh = K.refresh

-- Viele Ereignisse kommen im Schwung, etwa beim Einloggen; einmal kurz danach reicht.
function K.soon()
	if K.wait then return end
	K.wait = true
	C_Timer.After(0.1, function()
		K.wait = nil
		K.refresh()
	end)
end

for _, name in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"CHANNEL_UI_UPDATE", "CHAT_MSG_CHANNEL_NOTICE", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE",
	"CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER", "UPDATE_CHAT_COLOR", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED",
	"EDIT_MODE_LAYOUTS_UPDATED" }) do
	ev:RegisterEvent(name)
end
ev:SetScript("OnEvent", function(_, event, which)
	if event == "GLOBAL_MOUSE_DOWN" or event == "GLOBAL_MOUSE_UP" then
		mouse(event, which)
	elseif event == "PLAYER_LOGIN" then
		K.refresh()
	elseif event == "PLAYER_REGEN_DISABLED" then
		if K.keyed then K.back() end -- kommt, bevor der Client die Tastenbelegung sperrt
	elseif event == "PLAYER_REGEN_ENABLED" then
		if K.due then K.refresh() end
	else
		K.soon()
	end
end)

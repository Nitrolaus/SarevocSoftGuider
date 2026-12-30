-- Nachschub.lua (ab 1.43.0): bringt die Preislisten des Preisholers ins Spiel, beim Einloggen und waehrend des
-- Spielens.
--
-- Der Preisholer, ein kleines Programm fuer den PC, legt die Angebote stuendlich als eigenes Addon daneben
-- (SarevocSoftGuider_Preise mit der Globalen SarevocSoftGuider_Netzpreise). Das liest der Client nur beim Einloggen
-- und bei /reload. Was erst auf Zuruf geladen wird (LoadOnDemand), liest er dagegen in diesem Augenblick von der
-- Platte. Deshalb legt der Preisholer ab 1.3.0 auch Faecher an, SarevocSoftGuider_Preise1, 2, 3 ...: winzige Addons,
-- die nur dieselbe Preisdatei auffuehren. Wie viele, steht in der TOC des SoftGuiders (X-Preisfaecher).
--
-- Ein Fach geht bis zum naechsten /reload nur einmal. Geladen wird deshalb erst, wenn nach dem Termin in der letzten
-- Liste (A.web.due) eine neuere da sein muss, und kommt keine, werden die Abstaende groesser.
--
-- Eingang: die geladene Liste. Ausgang: Preise und Verkaufszahlen in Preise.lua (A.pull, A.sales) und je Liste eine
-- Zeile im Chat. Grenzen: nie im Kampf und nie, waehrend das Auktionshaus gelesen wird. Neue Faecher kennt der Client
-- erst, wenn WoW ganz neu gestartet wurde. Sind alle verbraucht, bleibt der Hinweis auf /reload (N.hint).
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local A = priv.Preise
-- MOST: mehr Faecher legt der Preisholer nie an. LATE: so lange nach dem Einloggen kommen die Zeilen im Chat, sonst
-- gehen sie zwischen denen des Spiels unter. TICK: so oft wird nachgesehen. SOON: War der Termin beim Einloggen schon
-- vorbei, holt der Preisholer vielleicht gerade. AGAIN: Kam nichts, sieht er selbst nach 15 Minuten wieder nach,
-- danach stuendlich. Alles in Sekunden. free = Faecher, die sich noch laden lassen; misses = vergebliche Blicke in
-- Folge.
local N = { NAME = "SarevocSoftGuider_Preise", MOST = 20, LATE = 7, TICK = 30, SOON = 90, AGAIN = { 960, 3600 },
	free = {}, misses = 0 }
priv.Nachschub = N

---------------------------------------------------------------- Auskunft

function N.left() return #N.free > 0 end

-- Liegt eine neuere Liste als seen bereit, die nur noch /reload holt? Nicht, solange sie von selbst kommt, und nicht,
-- wenn der letzte Blick nichts Neues fand.
function N.hint(seen, now)
	return A.web ~= nil and not A.web.stale and not N.left() and A.newer(seen, now)
end

-- Ein Satz fuer /softguider ah: wie die naechste Liste ins Spiel kommt; leer, wenn keine in Sicht ist
function N.outlook(now)
	local h = A.store()
	if N.hint(h and h.full or 0, now) then return " Neuere Preise liegen bereit, /reload holt sie." end
	if not (A.web and N.left() and A.web.due > now) then return "" end
	return " Die nächste Liste kommt gegen " .. date("%H:%M", A.web.due + A.WAIT) .. " Uhr von selbst."
end

---------------------------------------------------------------- eine Liste uebernehmen

-- Was eine geladene Preisdatei hinterlassen hat, oder nil. Der lange Text wird danach nicht mehr gebraucht.
local function collect()
	local web = SarevocSoftGuider_Netzpreise
	SarevocSoftGuider_Netzpreise = nil
	return type(web) == "table" and web or nil
end

-- Rueckgabe: die Zeile fuer den Chat oder nil, und ob die Liste neu war. Sind die eigenen Preise neuer, bleiben sie;
-- das wird gesagt, sonst saehe es aus, als kaeme nichts an.
local function accept(web)
	local n, why = A.pull(web)
	A.webWhy = why
	if not n and why ~= "old" then return nil, false end
	A.sale = A.sales(web.sale) -- sie stehen nur in der Liste und gelten auch neben eigenen Preisen
	local now, h = time(), A.store()
	A.web = type(web.due) == "number" and { ts = web.ts, due = web.due, stale = web.due <= now } or nil
	local fresh = n ~= nil or web.ts > math.max(h.net or 0, h.seen or 0)
	if not fresh then return nil, false end
	h.seen = web.ts
	local stand = "Stand " .. A.stand(web.ts, now)
	local text = n and "Preise aus dem Netz übernommen: " .. A.dots(n) .. " Gegenstände, " .. stand
		or "Neue Preisliste ist da, " .. stand .. ". Deine eigenen Preise " .. A.when(h.full, now) ..
			" sind neuer und bleiben"
	return text .. (text:sub(-1) == "." and "" or "."), true -- ein Datum endet schon mit Punkt
end

-- text, wenn er heute noch nicht dran war
local function daily(db, key, text)
	local day = tonumber(date("%y%j", time()))
	if type(db.ahTold) ~= "table" then db.ahTold = {} end
	if db.ahTold[key] == day then return nil end
	db.ahTold[key] = day
	return text
end

-- Warum Listen hier nur mit /reload ankommen, sofern sich das aendern laesst
local function advice(db, web)
	local gain = "dann kommen neue Preise beim Spielen von selbst an."
	if web.von == nil then
		return daily(db, "old", "Dein Preisholer ist veraltet. Starte den aus dem neuen Download, " .. gain)
	end
	if web.due and not C_AddOns.DoesAddOnExist(N.NAME .. 1) then
		return daily(db, "restart", "Starte WoW einmal ganz neu, " .. gain)
	end
	return nil
end

---------------------------------------------------------------- waehrend des Spielens

-- Liegt der Termin der letzten Liste noch vor uns?
local function open(now) return A.web ~= nil and A.web.due > now end

-- Nach dem zweiten vergeblichen Blick in Folge, hoechstens einmal am Tag
local function complain(h, now)
	local text = daily(A.acct(), "quiet", "Vom Preisholer kommt gerade nichts Neues, die Preise sind " ..
		A.when(h.full, now) .. ". Läuft er noch?")
	if text then A.tell(text) end
end

-- Das naechste Fach laden. Sein Inhalt ist dieselbe Datei, die beim Einloggen gelesen wurde, nur so, wie sie jetzt ist.
local function look()
	local now, h = time(), A.store()
	if now < N.wait or A.run or InCombatLockdown() or not A.on("ahNet") then return end
	if not A.newer(h and h.full or 0, now) then return end
	N.misses = N.misses + 1 -- zaehlt auch, wenn unten ein Fehler abbricht
	N.wait = now + (N.AGAIN[N.misses] or N.AGAIN[#N.AGAIN])
	if not C_AddOns.LoadAddOn(table.remove(N.free, 1)) then
		N.misses, N.wait = N.misses - 1, now -- an der Liste lag es nicht: gleich das naechste Fach
		return
	end
	local web, text, fresh = collect(), nil, false
	if web then text, fresh = accept(web) end
	if open(now) then N.wait = now end -- wann es weitergeht, sagt dann der neue Termin
	if fresh or open(now) then N.misses = 0 end
	if A.web then A.web.stale = not open(now) end
	if fresh then
		A.tell(text)
		if A.changed then A.changed() end
	elseif N.misses == 2 then
		complain(h, now)
	end
end

-- Faecher, die der Client kennt und noch laden kann
local function slots()
	local C, who = C_AddOns, UnitGUID("player")
	for i = 1, N.MOST do
		local name = N.NAME .. i
		if not C.DoesAddOnExist(name) then return end
		if C.IsAddOnLoadable(name, who, true) and not C.IsAddOnLoaded(name) then N.free[#N.free + 1] = name end
	end
end

local function start()
	slots()
	if not (A.web and N.left()) then return end
	N.wait = time() + N.SOON
	local ticker
	ticker = C_Timer.NewTicker(N.TICK, function()
		local ok, err = pcall(look)
		if not ok then A.note(err) end
		if not N.left() then ticker:Cancel() end
	end)
end

---------------------------------------------------------------- Einloggen

-- Dem Preisholer sagen, welches Haus gebraucht wird (er liest es aus den gespeicherten Daten), und seine Liste
-- uebernehmen
function N.load()
	local db = A.acct()
	if type(db) ~= "table" then return end
	db.ahHome = A.home()
	if not A.on("ahNet") then return end
	local web = collect()
	if not web then return end
	local lines = {}
	lines[1] = accept(web)
	if A.webWhy ~= "bad" then lines[#lines + 1] = advice(db, web) end
	C_Timer.After(N.LATE, function() for _, l in ipairs(lines) do A.tell(l) end end)
	start()
end

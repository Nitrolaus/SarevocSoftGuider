-- Preise.lua - Haendler oder Auktionshaus (Lua 5.1): merkt sich die Preise des Auktionshauses und sagt am Gegenstand,
-- wo er mehr bringt.
--
-- Geteilt ueber den privaten Namensraum des Addons (priv.Preise), keine Globals. Fuenf Teile:
--   1. Rechnung ohne Client: Gebuehr, Vergleich mit dem Haendler, Alter eines Preises in Worten, Zeilen fuer den Tooltip.
--   2. Speicher: SarevocSoftGuiderDB.ah[<Haus>], ein Haus je Regelwerk und Fraktion (A.store).
--   3. Netz: Liste eines kleinen PC-Programms (Ordner preisholer) beim Einloggen uebernehmen (A.load, A.pull).
--   4. Lesen: Ist das Auktionshaus offen, wird die ganze Angebotsliste einmal geholt, hoechstens alle 15 Minuten. Sucht,
--      kauft oder verkauft der Spieler selbst, haelt das Lesen an; Blizzards Liste zeigt immer nur seine eigene Suche.
--   5. Tooltip: ein Block unter dem Gegenstand, dafuer faellt die Zeile "Verkaufspreis" des Spiels weg.
-- Das Beutefenster (Beute.lua) fragt A.market, die Bestenliste (Gold.lua) und die Beutemeldung (Melder.lua) A.worth. Ein Preis
-- ist immer der des guenstigsten Angebots, das beim letzten Lesen im Auktionshaus stand; was wirklich gezahlt wird, weiss nur
-- die Liste aus dem Netz (A.sale).
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local A = {}
priv.Preise = A

A.FEE = 0.05 -- Anteil, den das Auktionshaus beim Verkauf behaelt; die Kaution kommt beim Verkauf zurueck und zaehlt nicht
A.KEEP = 60 * 86400 -- Preise, die so lange nicht mehr gesehen wurden, fallen beim naechsten vollen Lesen weg

A.WHITE = { 1, 1, 1 }
A.PALE = { 0.67, 0.67, 0.67 } -- die schlechtere Wahl
A.GREY = { 0.6, 0.6, 0.6 }
A.GREEN = { 0.36, 0.9, 0.36 }
A.GOLD = { 1, 0.82, 0 }
A.ORANGE = { 1, 0.6, 0.2 }

-- Einstellung an? (ahRead: beim Oeffnen lesen, ahNet: Liste aus dem Netz uebernehmen, ahTip: Zeilen im Tooltip); ohne A.S gilt
-- alles als an
function A.on(key) return not A.S or A.S(key) ~= false end

-- Verborgene Werte (Kampf, Dungeon) darf man weder vergleichen noch rechnen: Zahl oder nil
function A.num(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return type(v) == "number" and v or nil
end

function A.yes(v)
	if issecretvalue and issecretvalue(v) then return false end
	return v == true
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 1. Rechnung

-- Was vom Verkaufspreis nach der Gebuehr bleibt
function A.net(price) return math.floor(price * (1 - A.FEE) + 0.0001) end

-- 8412 -> "8.412"
function A.dots(n)
	local s = tostring(math.floor(n))
	local r
	repeat s, r = s:gsub("^(%d+)(%d%d%d)", "%1.%2") until r == 0
	return s
end

-- "von heute, 18:42", "von gestern, 18:42", "vom 21.12." (im anderen Jahr mit Jahreszahl)
function A.when(seen, now)
	local d, n = date("*t", seen), date("*t", now)
	if d.year == n.year and d.yday == n.yday then return "von heute, " .. date("%H:%M", seen) end
	local noon = time({ year = n.year, month = n.month, day = n.day, hour = 12 })
	local y = date("*t", noon - 86400)
	if d.year == y.year and d.yday == y.yday then return "von gestern, " .. date("%H:%M", seen) end
	return "vom " .. d.day .. "." .. d.month .. "." .. (d.year ~= n.year and d.year or "")
end

-- Dasselbe nach "Stand": "heute, 18:42", "gestern, 18:42", "am 21.12."
function A.stand(seen, now) return (A.when(seen, now):gsub("^von ", ""):gsub("^vom ", "am ")) end

-- Vergleich fuer count Stueck; vendor ist der Haendlerpreis fuer alle zusammen. Liefert Urteil und Vorsprung in Kupfer:
-- "ah", "vendor", "same" oder "depends" (Gegenstand mit Zufallswerten: je nach Zusatz lohnt sich das eine oder das andere)
function A.verdict(vendor, rec, count)
	local low, high = A.net(rec.low * count), A.net(rec.high * count)
	if low > vendor then return "ah", low - vendor end
	if high > vendor then return "depends", high - vendor end
	if vendor > low then return "vendor", vendor - low end
	return "same", 0
end

-- Zeilen fuer den Tooltip: { { l = links, r = rechts, c = Farbe links }, ... } oder nil. it = { vendor (alle Stueck
-- zusammen), count, bound, quality, rec (A.lookup), read (Haus schon einmal gelesen) }
function A.lines(it, now)
	local money = priv.Beute.money
	local out = {}
	local function put(c, l, r) out[#out + 1] = { l = l, r = r, c = c } end
	local many = it.count > 1 and ("Für " .. it.count .. " Stück") or nil
	local rec, vendor = it.rec, it.vendor
	if it.bound then
		if vendor <= 0 then return nil end
		put(A.WHITE, "Händler", money(vendor))
		put(A.GOLD, "Nur zum Händler, weil gebunden")
		if many then put(A.GREY, many) end
		return out
	end
	if not rec then
		-- Graues ohne Angebot: Dort sagt die Zeile des Spiels schon alles
		if vendor <= 0 or it.quality == 0 then return nil end
		put(A.WHITE, "Händler", money(vendor))
		put(A.GREY, it.read and "Im Auktionshaus noch nie gesehen" or "Auktionshaus einmal öffnen, dann steht hier sein Preis")
		if many then put(A.GREY, many) end
		return out
	end
	local what, plus = A.verdict(vendor, rec, it.count)
	local low, high = A.net(rec.low * it.count), A.net(rec.high * it.count)
	local badV, badA = what == "ah", what == "vendor"
	if vendor > 0 then
		put(badV and A.PALE or A.WHITE, "Händler", money(vendor, false, badV))
	else
		put(A.PALE, "Händler", "kauft es nicht")
	end
	put(badA and A.PALE or A.WHITE, "Auktionshaus, nach Gebühr",
		money(low, false, badA) .. (high > low and (" bis " .. money(high, false, badA)) or ""))
	if what == "ah" then
		put(A.GREEN, "Besser ins Auktionshaus", vendor > 0 and ((high > low and "ab +" or "+") .. money(plus)) or nil)
	elseif what == "vendor" then
		put(A.GOLD, "Besser zum Händler", "+" .. money(plus))
	elseif what == "depends" then
		put(A.ORANGE, "Kommt auf den Zusatz an, sieh im Auktionshaus nach")
	else
		put(A.GOLD, "Gleich viel, beim Händler sofort")
	end
	if rec.gone then
		put(A.ORANGE, "Gerade kein Angebot, letzter Preis " .. A.when(rec.seen, now))
		if many then put(A.GREY, many) end
	else
		put(A.GREY, (many and (many .. "  -  ") or "") .. "Preis " .. A.when(rec.seen, now))
	end
	if A.newer(rec.seen, now) then put(A.GREY, "Neuere Preise liegen bereit: /reload") end
	return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 2. Speicher

-- Regelwerk dieses Realms: "normal", "pvp", "rp", "pvprp", "hc"; nil, wenn der Client es nicht sagt
function A.rules()
	local is = C_GameRules and C_GameRules.IsGameRuleActive
	local G = Enum and Enum.GameRule
	if not (is and G) then return nil end
	local rules, known = "", false
	for _, k in ipairs({ { "PvPRuleset", "pvp" }, { "RPRuleset", "rp" }, { "HardcoreRuleset", "hc" } }) do
		if G[k[1]] then
			known = true
			local ok, on = pcall(is, G[k[1]])
			if ok and A.yes(on) then rules = rules .. k[2] end
		end
	end
	if rules ~= "" then return rules end
	return known and "normal" or nil
end

-- Schluessel des Auktionshauses: Alle Charaktere desselben Regelwerks und derselben Fraktion teilen sich eines. Kennt der
-- Client die Regelwerke nicht, gilt der Name des Realms.
function A.house()
	local rules = A.rules() or GetRealmName and GetRealmName() or "?"
	local faction = UnitFactionGroup and UnitFactionGroup("player") or "?"
	return tostring(rules) .. "-" .. tostring(faction)
end

-- Ein Haus: full = Zeit des letzten vollen Lesens, n = Zahl der Gegenstaende dabei, last = letzte Aenderung,
-- p[id] = niedrigster Preis je Stueck, v[id] = { [Fassung] = Preis } nur bei Zufallswerten oder mehreren Fassungen (aus dem
-- Netz als Text, siehe A.versions), t[id] = zuletzt gesehen, nur wenn das nicht full ist, q[id] = true: weniger als A.MANY
-- Stueck im Angebot (nur bei selbst Gelesenem bekannt), log = die letzten Laeufe, net = Zeit der letzten Liste aus dem Netz,
-- from = "netz", wenn full von ihr kommt. create legt es an, sonst nil.
function A.store(create)
	local db = A.acct and A.acct()
	if type(db) ~= "table" then return nil end
	if type(db.ah) ~= "table" then
		if not create then return nil end
		db.ah = {}
	end
	A.key = A.key or A.house()
	local h = db.ah[A.key]
	if type(h) ~= "table" then
		if not create then return nil end
		h = {}
		db.ah[A.key] = h
	end
	if A.checked ~= h then
		for _, k in ipairs({ "p", "v", "t", "q", "log" }) do if type(h[k]) ~= "table" then h[k] = {} end end
		A.checked = h
	end
	return h
end

-- Fassung eines Gegenstands (Stufe und Zusatz), so wie das Auktionshaus sie auseinanderhaelt
function A.version(key) return (key.itemLevel or 0) .. ":" .. (key.itemSuffix or 0) end

-- Preise je Fassung als Tabelle. Aus dem Netz stehen sie als Text da ("12718=5000,12719=6100", vorn die Bonuskennung des
-- Zusatzes) und werden erst zerlegt, wenn jemand fragt; ihre Fassungen heissen "b12718".
function A.versions(h, id)
	local v = h.v[id]
	if type(v) == "string" then
		local set = {}
		for b, p in v:gmatch("(%d+)=(%d+)") do set["b" .. b] = tonumber(p) end
		h.v[id], v = set, set
	end
	return v
end

-- Bonuskennungen aus einem Gegenstandslink, als Fassungen "b<Kennung>": Feld 13 nennt ihre Zahl, danach folgen sie
function A.bonus(link)
	local out, f = {}, {}
	local body = type(link) == "string" and link:match("item:([%-%d:]+)")
	if not body then return out end
	for part in (body .. ":"):gmatch("([^:]*):") do f[#f + 1] = part end
	for i = 14, 13 + (tonumber(f[13]) or 0) do out[#out + 1] = "b" .. (f[i] or "") end
	return out
end

-- Preis je Stueck: { low, high, seen, gone, exact } oder nil. low und high unterscheiden sich nur, wenn es mehrere
-- Fassungen gibt und weder version noch link eine davon nennt. gone: beim letzten vollen Lesen war kein Angebot mehr da.
function A.lookup(id, version, link)
	local h = A.store()
	local low = h and h.p[id]
	if not low then return nil end
	local seen = h.t[id] or h.full or 0
	local rec = { low = low, high = low, seen = seen, gone = h.full ~= nil and seen < h.full }
	local v = A.versions(h, id)
	if v then
		local one = version and v[version]
		if not one then
			for _, b in ipairs(A.bonus(link)) do one = one or v[b] end
		end
		if one then
			rec.low, rec.high, rec.exact = one, one, true
		else
			for _, p in pairs(v) do if p > rec.high then rec.high = p end end
		end
	end
	return rec
end

-- Was ein Gegenstand vorsichtig gerechnet bringt, je Stueck und vor der Gebuehr: { price, low, usual, rare, few, blind } oder nil ohne
-- Preis. price ist das guenstigste Angebot (low), aber hoechstens das, was wirklich gezahlt wird (A.sale; dann usual = true).
-- Der Durchschnitt gilt fuer alle Fassungen zusammen, eine einzelne darf deshalb das Dreifache wert sein. rare: verkauft sich
-- kaum oder nie. Ohne Verkaufszahlen zaehlt allein das Angebot; few heisst dann: gerade kaum oder gar nicht angeboten, da
-- stehen auch Mondpreise, die nie jemand zahlt. blind: siehe A.blind.
A.MANY = 20
function A.worth(id, link)
	local h = A.store()
	local low = h and h.p[id]
	if not low then return nil end
	local many = h.v[id] ~= nil
	if many and link then low = A.lookup(id, nil, link).low end
	local w = { price = low, low = low }
	if A.sale then
		local avg = A.sale[id] or 0
		w.rare = avg <= 0
		avg = math.abs(avg) * (many and 3 or 1)
		if avg > 0 and avg < low then w.price, w.usual = avg, true end
	else
		w.few = h.q[id] or h.full ~= nil and (h.t[id] or h.full) < h.full
		w.blind = A.blind(h)
	end
	return w
end

-- Nennt die letzte volle Liste weder Verkaeufe noch Mengen, ist gar nicht zu sagen, ob das je einer kauft. So ist es mit dem
-- Preisholer vor 1.1.0 ("netz") und mit dem, was der SoftGuider vor 1.41.0 selbst gelesen hat ("alt"); sonst nil.
function A.blind(h)
	if A.sale or not (h and h.full) or h.many then return nil end
	return h.from or "alt"
end

-- Fuer das Beutefenster, je Stueck: value = besserer Erloes in Kupfer, best = "ah", "vendor" oder nil (kein
-- Vergleich moeglich), ah = Preis im Auktionshaus, net = davon nach der Gebuehr, bound, gone, depends.
-- bind ist die Bindungsart aus GetItemInfo (1 beim Aufheben, 4 Questgegenstand).
function A.market(id, vendor, bind)
	vendor = vendor or 0
	local m = { value = vendor }
	if bind == 1 or bind == 4 then
		m.bound, m.best = true, vendor > 0 and "vendor" or nil
		return m
	end
	local rec = A.lookup(id)
	if not rec then return m end
	local what = A.verdict(vendor, rec, 1)
	m.ah, m.net, m.gone, m.depends = rec.low, A.net(rec.low), rec.gone, what == "depends"
	if what == "ah" then m.best = "ah" elseif what ~= "depends" and vendor > 0 then m.best = "vendor" end
	m.value = math.max(vendor, m.net)
	return m
end

-- Stand des Hauses in Worten, fuer die Infozeile der Bestenliste
function A.state(now)
	local h = A.store()
	now = now or time()
	if h and h.full then return "AH-Preise " .. A.when(h.full, now) .. (A.newer(h.full, now) and ", neuere nach /reload" or "") end
	if h and h.last then return "AH-Preise teilweise " .. A.when(h.last, now) end
	return "noch keine AH-Preise"
end

-- Quellenangabe, solange Preise oder Verkaufszahlen aus dem Netz im Spiel sind
function A.credit()
	local h = A.store()
	return (A.sale or h and h.from == "netz") and A.CREDIT or nil
end

-- Merker fuer Rechnungen, die Preise benutzen: aendert sich mit jedem vollen Lesen; nil ohne Preise
function A.stamp()
	local h = A.store()
	return h and (h.full or h.last) or nil
end

-- Gelesenes ablegen. run = { low = { [id] = Preis }, ver = { [id] = { [Fassung] = Preis } }, sum = { [id] = Stueckzahl } }.
-- complete: Es war die ganze Liste, was darin fehlt, wird gerade nicht angeboten. Sonst nur ein Teil: ergaenzen, nichts folgern.
-- now ist die Zeit des Lesens; bei einer Liste aus dem Netz (run.from) liegt sie zurueck, und was seither selbst gesehen wurde,
-- bleibt stehen.
function A.save(run, complete, now)
	local h = A.store(true)
	if not h then return end
	if complete then
		for id in pairs(h.p) do
			if not run.low[id] and not h.t[id] then h.t[id] = h.full or now end
		end
		for id, t in pairs(h.t) do
			if now - t > A.KEEP then h.p[id], h.v[id], h.t[id] = nil, nil, nil end
		end
		h.full, h.n, h.from, h.q, h.many = now, 0, run.from, {}, not run.from or nil
	end
	h.last = math.max(h.last or 0, now)
	for id, low in pairs(run.low) do
		local ver = run.ver[id]
		local few = (run.sum[id] or A.MANY) < A.MANY or nil
		if complete then
			if (h.t[id] or 0) <= now then h.p[id], h.v[id], h.t[id] = low, ver, nil end
			h.n = h.n + 1
			h.q[id] = few
		else
			local old = A.versions(h, id)
			if old then
				-- Eine Suche nach "des Adlers" zeigt nur diese Fassung; die anderen behalten ihren Preis
				if ver then for k, p in pairs(ver) do old[k] = p end else old[run.one[id]] = low end
				for _, p in pairs(old) do if p < low then low = p end end
			else
				h.v[id], h.q[id] = ver, few
			end
			h.p[id], h.t[id] = low, now
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 3. Netz (seit 1.40.0). Ein Addon kommt nicht selbst ins Netz: Der Preisholer, ein kleines Programm fuer den PC, holt die
-- Angebote stuendlich und legt sie als eigenes Addon daneben (SarevocSoftGuider_Preise mit der Globalen
-- SarevocSoftGuider_Netzpreise). Der Client liest sie beim Einloggen und bei /reload. Eine Liste gilt wie ein volles Lesen zu
-- der Zeit, zu der Blizzard sie veroeffentlicht hat. Die Daten kommen von Umbral Market; dass die Quelle auf der
-- Einstellungsseite und in der Beschreibung steht, ist die Bedingung dafuer.

A.CREDIT = "Data by Umbral Market - https://umbralmarket.com/forever"
A.REGIONS = { "us", "kr", "eu", "tw", "cn" } -- GetCurrentRegion
A.SETS = { normal = "B", pvp = "A", rp = "D", pvprp = "E" } -- Regelwerk -> Haus in der Liste

-- Haus dieses Charakters in den Worten der Liste; was der Client nicht sagt, fehlt. "-": dafuer gibt es keine Liste
function A.home()
	local region, rules = GetCurrentRegion and GetCurrentRegion(), A.rules()
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	return { region = region and A.REGIONS[region], set = rules and (A.SETS[rules] or "-"),
		faction = type(faction) == "string" and faction:lower() or nil }
end

-- Hat der Preisholer inzwischen einen neueren Stand als seen? Ins Spiel kommt der erst mit /reload. In der Liste steht, wann er die
-- naechste holt (due, seit Preisholer 1.2.0); danach folgen sie im selben Abstand, immer in ganzen Stunden, weil Blizzard zur
-- vollen Stunde veroeffentlicht.
A.WAIT = 60 -- so lange braucht er hoechstens zum Holen und Schreiben (Sekunden)
function A.newer(seen, now)
	local w = A.web
	local late = w and now - A.WAIT - w.due or -1
	if late < 0 then return false end
	local step = math.max(1, math.floor((w.due - w.ts) / 3600)) * 3600
	return w.ts + step * (1 + math.floor(late / step)) > seen
end

-- Liste uebernehmen: Zahl der Gegenstaende, oder nil und der Grund ("other": anderes Haus, "old": schon bekannt oder aelter als
-- das letzte volle Lesen, "bad": unbrauchbar). Zeile: id:Preis oder id:Preis:Bonuskennung=Preis,...
function A.pull(web)
	if type(web.data) ~= "string" or type(web.ts) ~= "number" then return nil, "bad" end
	for k, v in pairs(A.home()) do if web[k] ~= v then return nil, "other" end end
	local h = A.store(true)
	if not h then return nil, "bad" end
	local at = math.min(web.ts, time()) -- geht die Uhr des PCs nach, laege die Liste sonst in der Zukunft
	if h.net == web.ts or at <= (h.full or 0) then return nil, "old" end
	local run, n = A.newRun(), 0
	for id, low, ver in web.data:gmatch("(%d+):(%d+):?([%d=,]*)") do
		id = tonumber(id)
		run.low[id], n = tonumber(low), n + 1
		if ver ~= "" then run.ver[id] = ver end
	end
	if n < A.FEWEST or n > A.MOST then return nil, "bad" end
	run.from = "netz"
	A.save(run, true, at)
	h.net, h.few = web.ts, nil
	return n
end

-- Verkaufszahlen der Liste (Feld sale, seit Preisholer 1.1.0), je Zeile id:Durchschnittserloes:Verkaeufe je Tag in Zehnteln,
-- als { [id] = Erloes }; negativ, wenn sich der Gegenstand seltener als alle drei Tage verkauft. nil ohne brauchbare Zahlen.
A.SELLS = 3
function A.sales(text)
	local out, n = {}, 0
	for id, avg, rate in (type(text) == "string" and text or ""):gmatch("(%d+):(%d+):(%d+)") do
		out[tonumber(id)] = tonumber(avg) * (tonumber(rate) >= A.SELLS and 1 or -1)
		n = n + 1
	end
	return n >= A.FEWEST and out or nil
end

-- Beim Einloggen: dem Preisholer sagen, welches Haus gebraucht wird (er liest es aus den gespeicherten Daten), und seine Liste
-- uebernehmen
function A.load()
	local db = A.acct()
	if type(db) ~= "table" then return end
	db.ahHome = A.home()
	local web = SarevocSoftGuider_Netzpreise
	if type(web) ~= "table" or not A.on("ahNet") then return end
	SarevocSoftGuider_Netzpreise = nil -- der lange Text wird danach nicht mehr gebraucht
	local n, why = A.pull(web)
	A.webWhy = why
	if n or why == "old" then
		A.sale = A.sales(web.sale) -- sie stehen nur in der Liste und gelten auch neben eigenen Preisen
		-- War der Termin beim Einloggen schon vorbei, laeuft der Preisholer gerade nicht: Dann braechte /reload nichts Neues
		if type(web.due) == "number" and web.due > time() then A.web = { ts = web.ts, due = web.due } end
	end
	if n then
		local msg = "Preise aus dem Netz übernommen: " .. A.dots(n) .. " Gegenstände, Stand " .. A.stand(web.ts, time())
		C_Timer.After(A.LATE, function() A.tell(msg .. (msg:sub(-1) == "." and "" or ".")) end)
	end
end

A.MOST = 60000 -- mehr hat kein Auktionshaus; uebergrosse Tabellen kann der Client womoeglich nicht wieder laden
A.LATE = 7 -- die Meldung kommt so lange nach dem Einloggen, sonst geht sie zwischen denen des Spiels unter (Sekunden)

-- ---------------------------------------------------------------------------------------------------------------------
-- 4. Lesen

A.EVERY = 900 -- die ganze Liste hoechstens alle 15 Minuten (Sekunden), ausser es fehlen noch die Mengen
A.START = 1 -- so lange nach dem Oeffnen warten: Dann laufen Blizzards eigene Abfragen
A.CALM = 3 -- Ruhe nach einer Nachricht des Spielers (Kauf, Verkauf, Preisabfrage)
A.SEARCH = 6 -- Ruhe nach seiner eigenen Suche
A.READY = 5 -- so lange auf "bereit" warten, dann trotzdem senden: Das Zeichen des Clients haengt manchmal minutenlang
A.ANSWER = 12 -- so lange auf eine Antwort warten, dann noch einmal fragen
A.TRIES = 3 -- so oft ohne Antwort, dann aufgeben
A.REST = 60 -- Pause nach einem Lauf, den der Server nicht beantwortet hat
A.STARTS = 8 -- so viele Anlaeufe je Besuch
A.FEWEST = 50 -- weniger Gegenstaende sind keine volle Liste, sondern ein Fehler
A.CAPITAL = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
A.LIST = { "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_BROWSE_FAILURE" }
A.EVENTS = { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", A.LIST[1], A.LIST[2], A.LIST[3],
	"AUCTION_HOUSE_THROTTLED_MESSAGE_SENT", "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" }
A.sent = 0 -- eigene Nachrichten, deren Versand der Client noch nicht gemeldet hat

-- Leere Sammlung fuer einen Lauf: low = niedrigster Preis, one = erste Fassung, ver = Preise je Fassung (ab der zweiten; mit
-- Zufallswerten schon ab der ersten, sonst hielte die naechste Suche nach einer anderen Fassung sie fuer denselben Gegenstand),
-- sum = Stueckzahl ueber alle Fassungen
function A.newRun() return { low = {}, one = {}, ver = {}, sum = {}, n = 0 } end

-- Angebote ab Stelle from uebernehmen (Haustiere und Leerzeilen nicht)
function A.take(run, rows, from)
	for i = from or 1, #rows do
		local r = rows[i]
		local key = type(r) == "table" and r.itemKey
		local id = key and A.num(key.itemID)
		local price, amount = A.num(r and r.minPrice), A.num(r and r.totalQuantity)
		if id and price and price > 0 and (amount or 1) > 0 and (key.battlePetSpeciesID or 0) == 0 then
			local low, one, ver = run.low[id], run.one[id], A.version(key)
			run.sum[id] = (run.sum[id] or 0) + (amount or 1)
			if not low then
				run.low[id], run.one[id] = price, ver
				if (key.itemSuffix or 0) ~= 0 then run.ver[id] = { [ver] = price } end
			else
				local set = run.ver[id]
				if not set and ver ~= one then
					set = { [one] = low }
					run.ver[id] = set
				end
				if set and (not set[ver] or price < set[ver]) then set[ver] = price end
				if price < low then run.low[id] = price end
			end
		end
	end
end

-- Das Schwarzmeer-Auktionshaus (neutral) hat eigene Preise und 15 % Gebuehr, es wird nie gelesen. Seine Kaution ist ein
-- Vielfaches der eigenen Haeuser (Leinenstoff, 200 Stueck: 25 statt 5 % vom Haendlerpreis); sagt der Client nichts, gelten
-- nur die Hauptstaedte als eigenes Haus.
function A.neutral()
	local AH = C_AuctionHouse
	if AH and AH.CalculateCommodityDeposit then
		local ok, d = pcall(AH.CalculateCommodityDeposit, 2589, 1, 200)
		d = ok and A.num(d)
		if d and d > 0 then return d >= 0.15 * 13 * 200 end
	end
	local ok, map = pcall(function() return C_Map.GetBestMapForUnit("player") end)
	return not (ok and A.CAPITAL[A.num(map) or 0])
end

-- Blizzards Ergebnisliste zeigt alles, was der Client an Angeboten bekommt. Ab dem ersten eigenen Abruf hoert sie weg, bis
-- der Spieler selbst sucht oder das Fenster zugeht - sonst staenden dort ploetzlich alle Angebote statt seiner Suche.
function A.mute(on)
	if (A.muted or false) == on then return end
	local f = AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
	if type(f) ~= "table" or not f.RegisterEvent then return end
	for _, e in ipairs(A.LIST) do if on then f:UnregisterEvent(e) else f:RegisterEvent(e) end end
	A.muted = on
end

-- Kauft oder verkauft der Spieler gerade etwas? Dann gehoert die Leitung ihm. Ebenso auf der Seite eines anderen Addons, dort
-- zeigt Blizzards Fenster keinen eigenen Teil: Solche Seiten stellen nur ein, wenn die Leitung frei ist, und waehrend des
-- Lesens ist sie das fast nie (gemessen am 28.12.2026: 58 Abrufe in 202 Sekunden).
function A.busy()
	local f = AuctionHouseFrame
	if type(f) ~= "table" then return false end
	for _, k in ipairs({ "ItemSellFrame", "CommoditiesSellFrame" }) do
		local s = f[k]
		if type(s) == "table" and s.GetItem and s.IsVisible and s:IsVisible() and s:GetItem() then return true end
	end
	local M = AuctionHouseFrameDisplayMode
	if not (M and f.GetDisplayMode) then return false end
	local mode = f:GetDisplayMode()
	return type(mode) ~= "table" or #mode == 0 or mode == M.ItemBuy or mode == M.CommoditiesBuy
end

-- Darf ein neuer Lauf beginnen?
function A.due(now)
	if not A.on("ahRead") or A.starts >= A.STARTS then return false end
	if now - A.openedAt < A.START or now < (A.calm or 0) then return false end
	if A.pending and now - A.pending < A.ANSWER then return false end
	if A.away == nil then A.away = A.neutral() end
	if A.away then return false end
	local h = A.store()
	if h and h.full and time() - h.full < A.EVERY and not A.blind(h) then return false end
	-- Eine eigene, noch unvollstaendige Liste koennte er sonst nicht mehr weiterblaettern
	if A.listed and not C_AuctionHouse.HasFullBrowseResults() then return false end
	return not A.busy()
end

function A.begin(now)
	A.starts = A.starts + 1
	A.run = A.newRun()
	A.run.want, A.run.since, A.run.at, A.run.tries, A.run.asked = "first", now, now, 0, 0
end

function A.send(now)
	local run, AH = A.run, C_AuctionHouse
	A.mine, A.sent = true, A.sent + 1
	run.sent, run.asked = now, run.asked + 1
	local ok, err
	if run.want == "first" then
		A.mute(true)
		A.hooked = false
		ok, err = pcall(AH.SendBrowseQuery, { searchString = "", sorts = {}, filters = {}, itemClassFilters = {} })
		-- Ohne Nachhaken merkt niemand die naechste Suche des Spielers: Dann hoert Blizzards Liste gleich nach dem Lauf wieder zu
		A.deaf = not A.hooked
	else
		ok, err = pcall(AH.RequestMoreBrowseResults)
	end
	A.mine = false
	if not ok then A.finish(false, "Fehler: " .. tostring(err)) end
end

-- Takt, solange das Auktionshaus offen ist
function A.tick(now)
	if not A.open then return end
	local run = A.run
	if not run then
		if A.due(now) then A.begin(now) end
		return
	end
	if run.sent then
		if now - run.sent < A.ANSWER then return end
		run.tries, run.sent, run.since = run.tries + 1, nil, now
		if run.tries >= A.TRIES then A.giveUp("keine Antwort", now) end
		return
	end
	if now < (A.calm or 0) or A.busy() then run.since = now; return end
	if not C_AuctionHouse.IsThrottledMessageSystemReady() and now - run.since < A.READY then return end
	A.send(now)
end

-- Der Client hat Angebote bekommen: added = die neuen, oder nil, wenn er die Liste neu aufgebaut hat
function A.answer(added, now)
	local run, AH = A.run, C_AuctionHouse
	A.pending = nil
	if run then
		if not run.sent then return end
		if run.want == "first" or type(added) ~= "table" then
			local rows = AH.GetBrowseResults()
			local full = AH.HasFullBrowseResults()
			-- Beim Nachladen ist das nur eine Auffrischung der bekannten Zeilen: weiter auf die neuen warten
			if run.want == "more" and #rows <= run.n and not full then return end
			A.take(run, rows, run.n + 1)
			run.n = math.max(run.n, #rows)
		else
			A.take(run, added)
			run.n = run.n + #added
		end
		run.want, run.sent, run.since, run.tries = "more", nil, now, 0
		A.sent = 0
		if AH.HasFullBrowseResults() then A.finish(true) end
		return
	end
	-- Suche des Spielers: Ihre Preise sind die neuesten, die es gibt
	if A.listed and not A.muted and A.on("ahRead") then
		local away = A.away
		if away == nil then away = A.neutral() end -- noch vor unserem ersten Takt
		if away then return end
		local own = A.newRun()
		A.take(own, type(added) == "table" and added or AH.GetBrowseResults())
		if next(own.low) then A.save(own, false, time()) end
	end
end

-- Datenbankfehler oder verworfene Nachricht: kurz warten und noch einmal
function A.failure(now)
	A.pending = nil
	local run = A.run
	if not run or not run.sent then return end
	run.tries, run.sent, run.since = run.tries + 1, nil, now
	A.calm = math.max(A.calm or 0, now + A.CALM)
	if run.tries >= A.TRIES then A.giveUp("abgelehnt", now) end
end

-- Der Server antwortet nicht: Gelesenes behalten und ihn eine Weile in Ruhe lassen
function A.giveUp(why, now)
	A.finish(false, why)
	A.calm = now + A.REST
end

-- Lauf beenden und Gelesenes behalten; why steht nur im Protokoll
function A.finish(complete, why)
	local run = A.run
	A.run = nil
	if not run then return end
	if A.deaf then A.mute(false) end
	local h, n = A.store(true), 0
	for _ in pairs(run.low) do n = n + 1 end
	-- Viel weniger als beim letzten Mal ist eher ein Aussetzer des Servers: Fuer diesen Besuch ist Schluss. Bleibt es bei drei
	-- Besuchen in Folge so, ist es der neue Stand.
	if complete and h then
		if n < A.FEWEST then
			complete, why = false, "zu wenig"
		elseif h.n and n < h.n * 0.3 and (h.few or 0) < 2 then
			complete, why, h.few = false, "zu wenig", (h.few or 0) + 1
		else
			h.few = nil
		end
		if not complete then A.starts = A.STARTS end
	end
	if n > 0 then A.save(run, complete, time()) end
	if h then
		table.insert(h.log, 1, { t = time(), s = math.floor((GetTime() - run.at) * 10 + 0.5) / 10, asked = run.asked, rows = run.n,
			n = n, how = complete and "ganz" or why or "?" })
		h.log[11] = nil
	end
	if complete then
		A.part = nil
		A.tell("Auktionshaus gelesen: Preise für " .. A.dots(n) .. " Gegenstände.")
		if A.changed then A.changed() end
	else
		A.part = math.max(A.part or 0, n)
	end
end

function A.tell(msg) if A.say then A.say("important", msg) end end

-- Der Spieler (oder ein anderes Addon) sucht selbst: Lauf beenden, bevor die Antwort kommt, und Blizzards Liste zuhoeren
-- lassen. Haengt als Nachhaken an den drei Suchfunktionen des Clients.
function A.foreign()
	A.hooked = true
	if A.mine then return end
	local now = GetTime()
	A.early = now -- Blizzards Fenster kann seine Favoriten abrufen, bevor wir vom Oeffnen erfahren (A.opened)
	if not A.open then return end
	A.mute(false)
	A.pending, A.listed, A.calm = now, true, now + A.SEARCH
	if A.run then A.finish(false, "eigene Suche") end
end

function A.opened(now)
	if A.open then return end
	A.open, A.openedAt, A.starts, A.sent = true, now, 0, 0
	A.pending, A.calm, A.away, A.part, A.run = nil, nil, nil, nil, nil
	A.listed = false
	if A.early and now - A.early < A.START then A.pending, A.listed = A.early, true end
	if A.frame then A.frame:Show() end
end

function A.closed()
	if not A.open then return end
	if A.run then A.finish(false, "geschlossen") end
	A.open = false
	A.mute(false)
	if A.frame then A.frame:Hide() end
	if A.part and A.part > 0 then
		A.tell("Auktionshaus erst teilweise gelesen (" .. A.dots(A.part) .. " Gegenstände). Beim nächsten Öffnen versuche ich es wieder.")
	end
	A.part = nil
end

function A.event(event, arg)
	local now = GetTime()
	if event == "AUCTION_HOUSE_SHOW" then A.opened(now)
	elseif event == "AUCTION_HOUSE_CLOSED" then A.closed()
	elseif not A.open then return
	elseif event == A.LIST[1] then A.answer(nil, now)
	elseif event == A.LIST[2] then A.answer(arg, now)
	elseif event == A.LIST[3] then A.failure(now)
	elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" then
		if A.sent > 0 then
			A.sent = A.sent - 1
		elseif now - A.openedAt >= A.START then
			A.calm = math.max(A.calm or 0, now + A.CALM)
		end
	elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
		if A.sent > 0 then A.sent = A.sent - 1; A.failure(now) end
	end
end

-- Ein Fehler im Lesen darf das Auktionshaus nicht stoeren: aufhoeren und Blizzards Liste freigeben
function A.guard(fn, ...)
	local ok, err = pcall(fn, ...)
	if ok then return end
	A.run, A.starts = nil, A.STARTS
	A.note(err)
	pcall(A.mute, false)
end

-- Letzten Fehler merken, auch in den gespeicherten Daten
function A.note(err)
	A.lastError = tostring(err)
	local ok, h = pcall(A.store, true)
	if ok and h then h.err = A.lastError end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 5. Tooltip

-- Hier hilft der Vergleich nicht: Ware beim Haendler, Aktionsleiste, Makros
A.SKIP = { GetMerchantItem = true, GetMerchantCostItem = true, GetBuybackItem = true, GetAction = true, GetMacroItem = true,
	GetPetAction = true, GetToyByItemID = true }
A.WORN = 23 -- Plaetze der Ausruestung und der Taschen selbst; erst dahinter kommt das Bankfach

-- Gebunden heisst: Das Auktionshaus nimmt es nicht. Nach Kennung der Tooltip-Zeile und nach ihrem Text.
A.BONDING = { Quest = true, Account = true, BnetAccount = true, Soulbound = true, BindToAccount = true, BindToBnetAccount = true,
	BindOnPickup = true, AccountUntilEquipped = true, BindToAccountUntilEquipped = true }
A.BONDTEXT = { "ITEM_SOULBOUND", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_QUEST", "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND",
	"ITEM_BIND_TO_ACCOUNT", "ITEM_BIND_TO_BNETACCOUNT", "ITEM_ACCOUNTBOUND_UNTIL_EQUIP", "ITEM_BIND_TO_ACCOUNT_UNTIL_EQUIP" }

function A.boundLine(data)
	if not A.bonds then
		A.bonds, A.bondText = {}, {}
		for name, v in pairs(Enum and Enum.TooltipDataItemBinding or {}) do if A.BONDING[name] then A.bonds[v] = true end end
		for _, g in ipairs(A.BONDTEXT) do if type(_G[g]) == "string" then A.bondText[_G[g]] = true end end
	end
	local kind = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemBinding
	for _, l in ipairs(data.lines or {}) do
		if kind and l.type == kind and A.bonds[A.num(l.bonding) or -1] then return true end
		local t = l.leftText
		if not (issecretvalue and issecretvalue(t)) and type(t) == "string" and A.bondText[t] then return true end
	end
	return false
end

-- Fassung des Gegenstands in der Tasche (nur dort kennt der Client den Schluessel des Auktionshauses)
function A.versionAt(bag, slot)
	local ok, key = pcall(function() return C_AuctionHouse.GetItemKeyFromItem(ItemLocation:CreateFromBagAndSlot(bag, slot)) end)
	return ok and type(key) == "table" and A.version(key) or nil
end

-- Link des gezeigten Gegenstands, bestimmt wie in Blizzards TooltipUtil: Daran haengt der Zusatz ("des Adlers")
function A.link(data)
	local ok, link = pcall(function()
		return data.guid and C_Item.GetItemLinkByGUID(data.guid) or data.hyperlink
	end)
	if not ok or (issecretvalue and issecretvalue(link)) then return nil end
	return link
end

-- Was zeigt der Tooltip, wie viel davon, und ist es gebunden? price = Verkaufspreis aus der Zeile des Spiels, falls er schon
-- bekannt ist (bei einem beschaedigten Teil weniger als der Preis aus GetItemInfo). nil = kein Block.
function A.about(info, data, price)
	local id = A.num(data.id)
	local get, a = info.getterName, info.getterArgs or {}
	if not id or A.SKIP[get or ""] then return nil end
	local it, inBag = { count = 1 }, get == "GetBagItem"
	if inBag then
		local c = C_Container and C_Container.GetContainerItemInfo(a[1], a[2])
		if type(c) == "table" then
			it.count = A.num(c.stackCount) or 1
			it.bound = A.yes(c.isBound)
			it.worthless = A.yes(c.hasNoValue)
		end
	elseif get == "GetLootItem" then
		local _, _, n, currency = GetLootSlotInfo(a[1])
		if A.num(currency) then return nil end
		it.count = A.num(n) or 1
	elseif get == "GetLootRollItem" then
		local _, _, n = GetLootRollItemInfo(a[1])
		it.count = A.num(n) or 1
	elseif get == "GetInventoryItem" then
		if a[1] ~= "player" or (A.num(a[2]) or 0) <= A.WORN then return nil end
		it.count = A.num(GetInventoryItemCount(a[1], a[2])) or 1
	end
	it.count = math.max(1, it.count)
	local gi = GetItemInfo or (C_Item and C_Item.GetItemInfo)
	local name, _, quality, _, _, _, _, _, _, _, sell, class, _, bind = gi(id)
	if not name then return nil end
	it.quality = quality or 1
	it.bound = it.bound or bind == 1 or bind == 4 or A.boundLine(data)
	it.vendor = it.worthless and 0 or (sell or 0) * it.count
	if it.count == 1 and price and price > 0 then it.vendor = price end
	local h = A.store()
	it.read = h and h.full ~= nil or false
	if not it.bound then
		local many = h and h.v[id] -- nur bei mehreren Fassungen lohnt die Frage, welche das ist
		it.rec = A.lookup(id, many and inBag and A.versionAt(a[1], a[2]) or nil, many and A.link(data) or nil)
	end
	-- Klasse 12 sind die Questgegenstaende. Manche davon sind trotzdem Handelsware (Boeses Fledermausauge, Schwarzer Diamant),
	-- erkennbar an ihrem Preis; zu allen anderen gibt es nichts zu sagen.
	if class == 12 and not it.rec then return nil end
	return it
end

A.cache = setmetatable({}, { __mode = "k" }) -- Zeilen je Datensatz des Tooltips, false = kein Block

function A.block(tip, data, price)
	if type(data) ~= "table" or (tip ~= GameTooltip and tip ~= ItemRefTooltip) or not A.on("ahTip") then return nil end
	local hit = A.cache[data]
	if hit == nil then
		local info = tip:GetProcessingTooltipInfo()
		local it = type(info) == "table" and A.about(info, data, price)
		hit = it and A.lines(it, time()) or false
		A.cache[data] = hit
	end
	return hit or nil
end

-- Vor der Zeile "Verkaufspreis" des Spiels: true laesst sie weg, wenn unser Block den Haendlerpreis schon nennt
function A.onSell(tip, line)
	if tip ~= GameTooltip and tip ~= ItemRefTooltip then return nil end
	local info = tip:GetProcessingTooltipInfo()
	local data = type(info) == "table" and info.tooltipData
	if not data or data.type ~= Enum.TooltipDataType.Item then return nil end
	return A.block(tip, data, A.num(line.price)) and true or nil
end

A.RULE = { width = 200, height = 10, margin = { right = 2, top = -2, bottom = -2 }, texCoords = { left = 0, right = 1, top = 0, bottom = 1 } }

function A.onItem(tip, data)
	local lines = A.block(tip, data)
	if not lines then return end
	tip:AddLine(" ")
	if tip.AddTexture then pcall(tip.AddTexture, tip, "Interface\\Common\\UI-TooltipDivider-Transparent", A.RULE) end
	for _, l in ipairs(lines) do
		local c = l.c
		if l.r then tip:AddDoubleLine(l.l, l.r, c[1], c[2], c[3], c[1], c[2], c[3]) else tip:AddLine(l.l, c[1], c[2], c[3]) end
	end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Start. o = { acct = function -> SarevocSoftGuiderDB, S = function(key) -> Einstellung, say = function(level, msg),
-- changed = function (nach jedem vollen Lesen) }

function A.init(o)
	if A.ready or not (C_AuctionHouse and C_AuctionHouse.SendBrowseQuery) then return end
	A.ready = true
	A.acct, A.S, A.say, A.changed = o.acct, o.S, o.say, o.changed
	local fine, bad = pcall(A.load)
	if not fine then A.note(bad) end
	local P, T = TooltipDataProcessor, Enum and Enum.TooltipDataType
	if P and P.AddTooltipPostCall and T and T.Item then
		P.AddTooltipPostCall(T.Item, function(tip, data)
			local ok, err = pcall(A.onItem, tip, data)
			if not ok then A.note(err) end
		end)
		local L = Enum.TooltipDataLineType
		if P.AddLinePreCall and L and L.SellPrice then
			P.AddLinePreCall(L.SellPrice, function(tip, line)
				local ok, hide = pcall(A.onSell, tip, line)
				if not ok then A.note(hide) end
				return ok and hide or nil
			end)
		end
	end
	for _, fn in ipairs({ "SendBrowseQuery", "SearchForFavorites", "SearchForItemKeys" }) do
		if C_AuctionHouse[fn] then hooksecurefunc(C_AuctionHouse, fn, function() A.guard(A.foreign) end) end
	end
	local f = CreateFrame("Frame")
	A.frame = f
	f:Hide()
	for _, e in ipairs(A.EVENTS) do pcall(f.RegisterEvent, f, e) end
	f:SetScript("OnEvent", function(_, event, arg) A.guard(A.event, event, arg) end)
	local wait = 0
	f:SetScript("OnUpdate", function(_, dt)
		wait = wait + dt
		if wait < 0.2 then return end
		wait = 0
		A.guard(A.tick, GetTime())
	end)
end

-- /softguider ah: Stand der Preise in einem Satz
function A.report()
	local h = A.store()
	if not h or not next(h.p) then return "Noch keine Preise aus dem Auktionshaus. Öffne es einmal und lass es offen, bis im Chat \"Auktionshaus gelesen\" steht." end
	local n = 0
	for _ in pairs(h.p) do n = n + 1 end
	local s = "Auktionshaus: Preise für " .. A.dots(n) .. " Gegenstände, " ..
		(h.full and ((h.from and "aus dem Netz, Stand " or "zuletzt ganz gelesen ") .. A.stand(h.full, time())) or "bisher nur teilweise gelesen")
	if s:sub(-1) ~= "." then s = s .. "." end -- ein Datum endet schon mit Punkt
	if A.newer(h.full or 0, time()) then s = s .. " Neuere Preise liegen bereit, /reload holt sie." end
	if h.from then s = s .. " " .. A.CREDIT .. "." end
	if A.webWhy == "other" then s = s .. " Die Liste aus dem Netz gehört zu einem anderen Auktionshaus." end
	local l = h.log[1]
	if l then
		s = s .. " Letzter Lauf: " .. tostring(l.s):gsub("%.", ",") .. " s, " .. l.asked .. (l.asked == 1 and " Abruf (" or " Abrufe (") .. tostring(l.how) .. ")."
	end
	return s
end

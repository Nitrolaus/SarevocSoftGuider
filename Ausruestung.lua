-- Ausruestung.lua - die reine Logik hinter dem Ausruestungsknopf des SoftGuiders (Lua 5.1, ohne Client-Aufrufe
-- ausser dem Lesen der Teile von DurabilityFrame in readDoll).
--
-- Drei Dinge, geteilt ueber den privaten Namensraum des Addons (priv.Ausruestung), keine Globals:
--   1. merge/lit/litLabels/dotNeeded: je Platz getragenes Teil, bestes besseres Teil im Besitz und beste
--      Questbelohnung zusammenfuehren; welche Plaetze leuchten.
--   2. readDoll/scale: die Figur des Spiels (DurabilityFrame) Teil fuer Teil lesen, ohne sie anzufassen, und auf
--      eine kleine Flaeche umrechnen. Es wird keine Grafikdatei mitgeliefert; alles kommt zur Laufzeit vom Client.
--   3. Text: Zuwachs und Plaetze als Zeichenketten.
-- Der Vergleich selbst (Zuwachs gegen das Getragene) kommt aus Polestar (CompareToEquipped); hier wird nur sortiert:
-- Besitz und Belohnung eines Platzes sind beide am selben Getragenen gemessen, eine Belohnung zaehlt also nur, wenn
-- ihr delta groesser ist als das des besten Besitzstuecks.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local A = {}
priv.Ausruestung = A

local NAMES = {} -- Platznummer -> deutscher Name, aus SLOTS

-- Die Plaetze in der Reihenfolge der Tabelle: { Platznummer des Spiels, Name }.
A.SLOTS = {
	{ 1, "Kopf" }, { 2, "Hals" }, { 3, "Schulter" }, { 15, "Rücken" }, { 5, "Brust" }, { 9, "Handgelenke" },
	{ 10, "Hände" }, { 6, "Taille" }, { 7, "Beine" }, { 8, "Füße" }, { 11, "Ring 1" }, { 12, "Ring 2" },
	{ 13, "Schmuck 1" }, { 14, "Schmuck 2" }, { 16, "Waffenhand" }, { 17, "Schildhand" }, { 18, "Fernkampf" },
}
for _, s in ipairs(A.SLOTS) do NAMES[s[1]] = s[2] end

-- Farben der Figur: grau ab Werk, gruen bei einem Fund.
A.GREY = { 0.5, 0.5, 0.5 }
A.GREEN = { 0.42, 0.85, 0.60 }

local function num(v) return tonumber(v) or 0 end

-- Besser = groesserer Zuwachs; bei Gleichstand der groessere Prozentwert, dann die kleinere Kennung (stabil).
local function better(a, b)
	if num(a.delta) ~= num(b.delta) then return num(a.delta) > num(b.delta) end
	if num(a.pct) ~= num(b.pct) then return num(a.pct) > num(b.pct) end
	return num(a.id or a.item or a.quest) < num(b.id or b.item or b.quest)
end

local function bestPer(list)
	local best = {}
	for _, c in ipairs(list or {}) do
		local s = c.slot
		if NAMES[s] and (not best[s] or better(c, best[s])) then best[s] = c end
	end
	return best
end

-- equipped: { [platz] = { link, name } }; owned und rewards: Listen mit slot, delta, pct, empty, ...
-- -> Zeilen in Tabellenreihenfolge { slot, label, equipped, owned, reward }.
function A.merge(equipped, owned, rewards)
	equipped = equipped or {}
	local bo, br = bestPer(owned), bestPer(rewards)
	local rows = {}
	for _, s in ipairs(A.SLOTS) do
		local id = s[1]
		local o, r = bo[id], br[id]
		if o and r and not (num(r.delta) > num(o.delta)) then r = nil end
		rows[#rows + 1] = { slot = id, label = s[2], equipped = equipped[id], owned = o, reward = r }
	end
	return rows
end

-- Menge der Plaetze mit Besitz- oder Belohnungsfund.
function A.lit(rows)
	local set = {}
	for _, r in ipairs(rows or {}) do
		if r.owned or r.reward then set[r.slot] = true end
	end
	return set
end

-- "Kopf, Ring, Schmuck": die Namen ohne Ziffer, je Name einmal, in Tabellenreihenfolge.
function A.litLabels(rows)
	local out, seen = {}, {}
	for _, r in ipairs(rows or {}) do
		if r.owned or r.reward then
			local n = r.label:gsub("%s%d+$", "")
			if not seen[n] then seen[n] = true; out[#out + 1] = n end
		end
	end
	return out
end

-- Leuchtet ein Plaetzchen ohne Figurenteil? Dann gibt es den gruenen Punkt. covered = { [platz] = true } der
-- Plaetze, die ein gelesenes Figurenteil haben (leer oder nil, wenn die Figur nicht gelesen werden konnte).
function A.dotNeeded(lit, covered)
	covered = covered or {}
	for s in pairs(lit or {}) do
		if not covered[s] then return true end
	end
	return false
end

-- "+12 %", "freier Platz" oder "Upgrade".
function A.gain(c)
	if c.empty then return "freier Platz" end
	if c.pct then return string.format("+%.0f %%", c.pct) end
	return "Upgrade"
end

---------------------------------------------------------------------------
-- Die Figur des Spiels lesen
---------------------------------------------------------------------------

-- Teilname (klein) -> Plaetze, die das Teil darstellt.
local PARTS = {
	head = { 1 }, shoulder = { 3 }, shoulders = { 3 }, chest = { 5 }, waist = { 6 }, legs = { 7 }, feet = { 8 },
	wrist = { 9 }, wrists = { 9 }, hands = { 10 }, mainhand = { 16 }, secondaryhand = { 17 }, offhand = { 17 },
	ranged = { 18 },
}
local DEFAULT_PARTS = { "Head", "Shoulder", "Chest", "Waist", "Legs", "Feet", "Wrists", "Hands", "MainHand", "SecondaryHand", "Ranged" }

-- Ort von Punkt `p` in einem Rechteck w x h, von links oben aus gezaehlt (y nach unten).
local function anchorXY(p, w, h)
	local x, y = 0, 0
	if p == "TOP" or p == "CENTER" or p == "BOTTOM" then x = w / 2 elseif p == "TOPRIGHT" or p == "RIGHT" or p == "BOTTOMRIGHT" then x = w end
	if p == "LEFT" or p == "CENTER" or p == "RIGHT" then y = h / 2 elseif p == "BOTTOMLEFT" or p == "BOTTOM" or p == "BOTTOMRIGHT" then y = h end
	return x, y
end

local function call(obj, method, ...)
	if type(obj) ~= "table" and type(obj) ~= "userdata" then return nil end
	local f = obj[method]
	if type(f) ~= "function" then return nil end
	local ok, a, b, c, d, e, f2, g, h = pcall(f, obj, ...)
	if not ok then return nil end
	return a, b, c, d, e, f2, g, h
end

-- Linke obere Ecke des Teils, bezogen auf die linke obere Ecke des Rahmens; y waechst nach unten. nil, wenn unlesbar.
local function offsetOf(frame, part, fw, fh, pw, ph)
	local point, rel, relPoint, ox, oy = call(part, "GetPoint", 1)
	if point and (rel == nil or rel == frame) and tonumber(ox) and tonumber(oy) then
		local rx, ry = anchorXY(relPoint or point, fw, fh)
		local px, py = anchorXY(point, pw, ph)
		return rx + ox - px, ry - oy - py
	end
	local pl, pt, fl, ft = call(part, "GetLeft"), call(part, "GetTop"), call(frame, "GetLeft"), call(frame, "GetTop")
	if tonumber(pl) and tonumber(pt) and tonumber(fl) and tonumber(ft) then return pl - fl, ft - pt end
	return nil
end

local function partOf(env, frame, name)
	local p = env["Durability" .. name]
	if p == nil then p = frame[name] end
	return p
end

-- Liest die Teile von DurabilityFrame (nur lesen, nichts umhaengen, keine Farbe setzen).
-- env: die Tabelle der Globals (ab Werk _G). -> { ok, fallback, parts, w, h }; ohne Figur ok = false, fallback = true.
-- Ein Teil: { name, slots, atlas | tex + coord, x, y, w, h } mit x, y von links oben im Rahmen.
function A.readDoll(env)
	env = env or _G
	local out = { ok = false, fallback = true, parts = {}, w = 0, h = 0 }
	local frame = env.DurabilityFrame
	if type(frame) ~= "table" and type(frame) ~= "userdata" then return out end
	local fw, fh = tonumber(call(frame, "GetWidth")) or 0, tonumber(call(frame, "GetHeight")) or 0
	local names = {}
	local list = env.INVENTORY_ALERT_STATUS_SLOTS
	if type(list) == "table" then
		for _, e in ipairs(list) do
			local n = type(e) == "table" and e.slot or e
			if type(n) == "string" then names[#names + 1] = n end
		end
	end
	if #names == 0 then names = DEFAULT_PARTS end
	local minX, minY, maxX, maxY
	for _, name in ipairs(names) do
		local slots = PARTS[name:lower()]
		local part = slots and partOf(env, frame, name)
		if part then
			local atlas = call(part, "GetAtlas")
			local tex, coord
			if type(atlas) ~= "string" or atlas == "" then
				atlas = nil
				tex = call(part, "GetTexture")
				local c = { call(part, "GetTexCoord") }
				if #c >= 4 then coord = c end
			end
			local pw, ph = tonumber(call(part, "GetWidth")) or 0, tonumber(call(part, "GetHeight")) or 0
			if (atlas or tex) and pw > 0 and ph > 0 then
				local x, y = offsetOf(frame, part, fw, fh, pw, ph)
				if x then
					out.parts[#out.parts + 1] = { name = name, slots = slots, atlas = atlas, tex = tex, coord = coord, x = x, y = y, w = pw, h = ph }
					minX, minY = math.min(minX or x, x), math.min(minY or y, y)
					maxX, maxY = math.max(maxX or (x + pw), x + pw), math.max(maxY or (y + ph), y + ph)
				end
			end
		end
	end
	if #out.parts == 0 then return out end
	for _, p in ipairs(out.parts) do p.x, p.y = p.x - minX, p.y - minY end
	out.ok, out.fallback, out.w, out.h = true, false, maxX - minX, maxY - minY
	return out
end

-- Die Figur in eine Flaeche aw x ah einpassen (Seitenverhaeltnis bleibt, mittig). -> Liste { part, x, y, w, h },
-- x und y von links oben der Flaeche; nil, wenn die Figur leer ist.
function A.scale(doll, aw, ah)
	if not (doll and doll.ok and doll.w > 0 and doll.h > 0) then return nil end
	local k = math.min(aw / doll.w, ah / doll.h)
	local ox, oy = (aw - doll.w * k) / 2, (ah - doll.h * k) / 2
	local out = {}
	for _, p in ipairs(doll.parts) do
		out[#out + 1] = { part = p, x = ox + p.x * k, y = oy + p.y * k, w = p.w * k, h = p.h * k }
	end
	return out
end

-- Plaetze, die die gelesene Figur abdeckt.
function A.covered(doll)
	local set = {}
	if doll and doll.ok then
		for _, p in ipairs(doll.parts) do
			for _, s in ipairs(p.slots) do set[s] = true end
		end
	end
	return set
end

-- Ist an einem der Plaetze des Teils ein Fund?
function A.partLit(part, lit)
	for _, s in ipairs(part.slots) do
		if lit and lit[s] then return true end
	end
	return false
end

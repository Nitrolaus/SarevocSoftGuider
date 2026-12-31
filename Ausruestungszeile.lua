-- Eine Zeile im Fenster "Ausruestung": der Platz, das Getragene mit seiner Verzauberung und zwei Sichten nebeneinander,
-- etwa Raid und solo, mit je zwei Textzeilen: oben das beste Teil, das man hat, unten der beste Vorschlag mit Fundort.
--
-- Eingaben: Zeilen aus A.merge (Ausruestung.lua) und das Getragene aus Find.ausrEquipped. Find.ausrWorn und
-- Find.ausrSide bilden nur Texte und Verweise, gezeichnet wird in Find.ausrRow und Find.ausrShowRow. Tooltip und Klick
-- stehen in Ausruestungstipp.lua.

local _, priv = ...
local Find = priv.Find

-- Linke Kante und Breite der Spalten: Platz ("Handgelenke" braucht 70), Getragen, linke und rechte Sicht
Find.AUSR_X = { 6, 82, 322, 800 }
Find.AUSR_W = { 74, 232, 462, 456 }
Find.AUSR_ROW = 34

local GREY, DIM, WHITE, GREEN = "|cff808080", "|cff9a9a9a", "|cffffffff", "|cff40d060"

---------------------------------------------------------------- Texte

-- Der Name aus dem Spiel; nil, solange es den Gegenstand noch laedt
local function gameName(item)
	local ok, name = pcall(GetItemInfo, item)
	return ok and name or nil
end

-- Das Getragene e auf einem Platz -> { t1, t2, link, calc, ench, label, miss, open, wait }: t1 und t2 sind die beiden
-- Textzeilen, ench und label stehen golden statt t2 (Find.ausrEnchShow), miss ist der Melder aus A.missing, open: noch
-- nicht verzaubert, wait: Das Spiel laedt das Teil noch, solange steht Polestars Name da (Find.ausrAwait).
function Find.ausrWorn(slot, e, bagKits)
	if not e then return { t1 = GREY .. "leer|r", t2 = "" } end
	local c = { t1 = e.name or e.link, t2 = "", link = e.link, wait = e.name and true or nil }
	c.calc = { link = e.link, slot = slot, ench = e.ench, worn = true }
	if e.ench or e.enchState == "ench" then
		c.ench = e.ench or "ja" -- solange ihr Text fehlt
		c.label = Find.A.enchantLabel(e.kit)
		return c
	end
	local names = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.recipeNames or {}
	c.miss = Find.A.missing(slot, e, names, bagKits or {})
	c.open = (c.miss or e.enchState == "none") and true or nil
	if e.enchState == "none" and not c.miss then c.t2 = "|cffff2020nicht verzaubert|r" end -- rot, Jus Wunsch
	return c
end

local FROM = { Taschen = "aus der Tasche", Bank = "aus der Bank" }

-- Obere Zeile einer Sicht zum eigenen Teil o. Was sich jetzt nicht lohnt, steht grau da, damit man sieht, dass es
-- verglichen wurde.
local function ownText(o, link, better)
	local A = Find.A
	local p = (o.needs or o.req) and o.pct or o.now or o.pct
	local gain = (o.empty or o.effect or not p) and A.gain(o) or A.pct(p)
	local from = (gain:find("%%") and " " or ", ") .. FROM[o.where]
	if better then
		return WHITE .. "Anziehen:|r " .. Find.itemText(link, Find.itemName(o.id)) .. " " .. GREEN .. gain .. "|r"
			.. DIM .. from .. (o.needs and ", wenn verzaubert" or "") .. "|r"
	end
	local item = " [" .. (gameName(link) or Find.itemName(o.id)) .. "] " .. gain
	if o.effect then return GREY .. "Im Besitz:" .. item .. from .. "|r" end
	if o.req and (o.empty or p and p >= A.NEAR) then
		return GREY .. "Ab Stufe " .. o.req .. ":" .. item .. from .. "|r"
	end
	return GREY .. "nichts Besseres im Besitz:" .. item .. "|r"
end

-- Untere Zeile einer Sicht: der Vorschlag r mit Gewinn und Fundort
local function getText(r, level)
	local later = r.req and r.req > level and DIM .. " (ab Stufe " .. r.req .. ")|r" or ""
	local gain = (r.effect and DIM or GREEN) .. Find.A.gain(r) .. "|r"
	return WHITE .. "Holen:|r " .. Find.itemText(r.item) .. later .. " " .. gain .. " " .. Find.A.sourceLine(r)
end

-- Eine Sicht auf einen Platz -> { own, get, wait }: own und get = { text, link, calc, alts, row } fuer die beiden
-- Textzeilen, calc siehe Find.ausrCalc. view: Zeile aus A.merge, nil, solange nichts verglichen ist; e: das Getragene;
-- twin: gerechnet mit dem Stand der anderen Sicht (state.other).
function Find.ausrSide(view, e, level, twin)
	if not view then return { own = { text = GREY .. "-|r" }, get = { text = "" } } end
	local o, r = view.owned or view.other, view.reward
	local nothing = e and "nichts Besseres im Besitz" or "nichts im Besitz"
	local out = { own = { text = GREY .. nothing .. "|r" }, get = { text = "" } }
	local function calc(link, plan)
		return { link = link, slot = view.slot, ench = e and e.ench, plan = plan, twin = twin }
	end
	if o then
		local link = o.link or "item:" .. o.id
		local plan = (o.needs or o.req) and true or false -- gerechnet, als truege es die Verzauberung des getragenen
		out.own = { text = ownText(o, link, o == view.owned), link = link, calc = calc(link, plan) }
		out.wait = not gameName(link)
	end
	if r then
		local link = "item:" .. r.item
		out.get = { text = getText(r, level), link = link, calc = calc(link, true), alts = view.alts, row = view }
		out.wait = out.wait or not gameName(r.item)
	end
	return out
end

---------------------------------------------------------------- Zeichnen

-- Ein Bildpunkt des Bildschirms in Einheiten des Rahmens (fuer die fette Schrift); ohne Angaben 1, begrenzt auf 0.3 bis 1.
function Find.ausrPixel(frame)
	local px = 1
	local okP, _, h = pcall(GetPhysicalScreenSize)
	local okE, e = pcall(function() return frame:GetEffectiveScale() end)
	if okP and type(h) == "number" and h > 0 and okE and type(e) == "number" and e > 0 then px = 768 / (h * e) end
	if px < 0.3 then px = 0.3 elseif px > 1 then px = 1 end
	return px
end

-- Verzauberung in der Spalte "Getragen": "Verzaubert:" (bei einem Ruestungsset "Ruestungsset:", per label) golden und fett
-- (zweimal gezeichnet, um einen Bildpunkt versetzt), dahinter der Text in Gruen. Ohne Text und ohne miss bleibt alles aus.
-- miss ({ icon, text, tips } aus A.missing): statt dessen Symbol und roter fetter Melder in Zeile 2, die Tipps im Tooltip.
function Find.ausrEnchShow(cell, text, label, miss)
	local px = Find.ausrPixel(cell)
	cell.labBold:ClearAllPoints()
	cell.labBold:SetPoint("TOPLEFT", cell.lab, "TOPLEFT", px, 0)
	local lab = label or "Verzaubert:"
	cell.lab:SetText(lab)
	cell.labBold:SetText(lab)
	cell.val:SetText(text and ("|cff4cff4c" .. text .. "|r") or "")
	for _, fs in ipairs({ cell.lab, cell.labBold, cell.val }) do
		if text then fs:Show() else fs:Hide() end
	end
	cell.missTips = nil
	if not cell.miss then return end
	cell.missBold:ClearAllPoints()
	cell.missBold:SetPoint("TOPLEFT", cell.miss, "TOPLEFT", px, 0)
	if miss and not text then
		cell.missIcon:SetTexture(miss.icon == "kit" and "Interface\\Icons\\Trade_LeatherWorking" or "Interface\\Icons\\Trade_Engraving")
		cell.miss:SetText(miss.text)
		cell.missBold:SetText(miss.text)
		cell.missIcon:Show(); cell.miss:Show(); cell.missBold:Show()
		cell.missTips = miss.tips
	else
		cell.missIcon:Hide(); cell.miss:Hide(); cell.missBold:Hide()
	end
end

local function text(parent, font, width)
	local fs = parent:CreateFontString(nil, "OVERLAY", font)
	if width then fs:SetWidth(width) end
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	return fs
end

local function button(row, column, y, height)
	local b = CreateFrame("Button", nil, row)
	b:SetSize(Find.AUSR_W[column], height)
	b:SetPoint("TOPLEFT", Find.AUSR_X[column], y)
	b:SetScript("OnEnter", Find.ausrHover)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

-- Zelle "Getragen": zwei Textzeilen, statt der zweiten die Verzauberung oder der rote Melder
local function wornCell(row)
	local c, width = button(row, 2, 0, Find.AUSR_ROW), Find.AUSR_W[2]
	c.t1 = text(c, "GameFontHighlightSmall", width)
	c.t1:SetPoint("TOPLEFT", 0, -3)
	c.t2 = text(c, "GameFontHighlightSmall", width)
	c.t2:SetPoint("TOPLEFT", 0, -17)
	c.lab, c.labBold = text(c, "GameFontNormalSmall"), text(c, "GameFontNormalSmall")
	c.lab:SetPoint("TOPLEFT", 0, -17)
	for _, fs in ipairs({ c.lab, c.labBold }) do fs:SetTextColor(1, 0.82, 0) end
	c.val = text(c, "GameFontHighlightSmall")
	c.val:SetPoint("TOPLEFT", c.lab, "TOPRIGHT", 4, 0)
	c.val:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -17)
	c.missIcon = c:CreateTexture(nil, "OVERLAY")
	c.missIcon:SetSize(14, 14)
	c.missIcon:SetPoint("TOPLEFT", 0, -16)
	c.miss, c.missBold = text(c, "GameFontNormalSmall", width - 20), text(c, "GameFontNormalSmall", width - 20)
	c.miss:SetPoint("TOPLEFT", 18, -17)
	for _, fs in ipairs({ c.miss, c.missBold }) do fs:SetTextColor(1, 0.125, 0.125) end -- rot wie "nicht verzaubert"
	return c
end

-- Eine der beiden Textzeilen einer Sicht; ein Klick auf eine Quest fuehrt dorthin.
local function sideLine(row, column, y)
	local b = button(row, column, y, Find.AUSR_ROW / 2)
	b.text = text(b, "GameFontHighlightSmall", Find.AUSR_W[column])
	b.text:SetPoint("LEFT")
	b:SetScript("OnClick", function(self) Find.ausrRowClick(self.data) end)
	return b
end

-- Eine leere Zeile im Fenster f, y unter seiner Oberkante
function Find.ausrRow(f, y)
	local X, W, height = Find.AUSR_X, Find.AUSR_W, Find.AUSR_ROW
	local r = CreateFrame("Frame", nil, f)
	r:SetSize(X[4] + W[4], height)
	r:SetPoint("TOPLEFT", 14, y)
	r.slotText = text(r, "GameFontNormalSmall", W[1])
	r.slotText:SetPoint("LEFT", X[1], 0)
	r.worn = wornCell(r)
	r.side = {}
	for k = 1, 2 do r.side[k] = { own = sideLine(r, k + 2, -1), get = sideLine(r, k + 2, 1 - height / 2) } end
	r.rule = r:CreateTexture(nil, "ARTWORK") -- duenne Linie unter der Zeile
	r.rule:SetColorTexture(1, 1, 1, 0.13)
	r.rule:SetPoint("BOTTOMLEFT")
	r.rule:SetPoint("BOTTOMRIGHT")
	return r
end

-- Fuellt eine Zeile: worn aus Find.ausrWorn, sides = die Sichten links und rechts aus Find.ausrSide
function Find.ausrShowRow(r, label, worn, sides)
	r.rule:SetHeight(Find.ausrPixel(r)) -- genau ein Bildpunkt, sonst wirken die Linien verschieden dick
	r.slotText:SetText(label)
	local w = r.worn
	w.t1:SetText(worn.t1)
	w.t2:SetText(worn.t2)
	Find.ausrEnchShow(w, worn.ench, worn.label, worn.miss)
	w.link, w.calc = worn.link, worn.calc
	for k, side in ipairs(sides) do
		for name, line in pairs(r.side[k]) do
			local c = side[name]
			line.text:SetText(c.text)
			line.link, line.calc, line.alts, line.data, line.label = c.link, c.calc, c.alts, c.row, label
		end
	end
end

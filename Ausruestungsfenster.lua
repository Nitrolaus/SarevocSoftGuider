-- Das Fenster "Ausruestung": je Platz Getragenes mit Verzauberung, Besitz, Vorschlag mit Fundort und Gewinn.
--
-- Eingaben: das letzte Ergebnis der Rechnung (Find.ausr), Getragenes und Verzauberungen frisch aus dem Spiel. Tooltip und
-- Klick stehen in Ausruestungstipp.lua, der Knopf fuer den Zweck in Skillung.lua, die Texte in Ausruestung.lua.
-- Hier wird nicht gerechnet; fehlt ein Ergebnis, fordert das Fenster eins an (Find.ausrRequest).

local _, priv = ...
local Find = priv.Find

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

-- Zeile der Tabelle: nur Text und Verweise. Je Zelle zwei Zeilen (1, 2), dazu Verweis und die Angaben fuer den Rechenweg
-- (eqCalc, owCalc, rwCalc, siehe Find.ausrCalc); rw zusaetzlich Gewinn. wait: Das Spiel laedt eines der Teile noch, solange steht
-- Polestars Name da (siehe Find.ausrAwait).
function Find.ausrCells(row, level, bagKits)
	local A = Find.A
	local grey = "|cff808080"
	local c = { eq1 = grey .. "leer|r", eq2 = "", ow1 = grey .. "-|r", ow2 = "", rw1 = grey .. "-|r", rw2 = "", gain = "" }
	local e = row.equipped
	local ench = e and e.ench
	local function loaded(item)
		local okN, name = pcall(GetItemInfo, item)
		if not (okN and name) then c.wait = true; return nil end
		return name
	end
	if e then
		c.eq1, c.eqLink, c.wait = e.name or e.link, e.link, e.name and true or nil
		c.eqCalc = { link = e.link, slot = row.slot, ench = ench, worn = true }
		if e.ench or e.enchState == "ench" then
			c.eqEnch = e.ench or "ja" -- golden und fett ueber Find.ausrEnchShow, nicht in eq2; "ja", solange ihr Text fehlt
			c.eqLabel = A.enchantLabel(e.kit)
		else
			c.eqMiss = A.missing(row.slot, e, SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.recipeNames or {}, bagKits or {})
			if not c.eqMiss and e.enchState == "none" then c.eq2 = "|cffff2020nicht verzaubert|r" end -- rot, Jus Wunsch
			if c.eqMiss or e.enchState == "none" then c.enchOpen = true end -- zaehlt in der Zusammenfassung als "noch nicht"
		end
	end
	local o, r = row.owned or row.other, row.reward
	if o then
		local link = o.link or "item:" .. o.id
		local name = loaded(link)
		c.owLink, c.ow2 = link, A.ownLine(o)
		c.owCalc = { link = link, slot = row.slot, ench = ench, plan = (o.needs or o.req) and true or false }
		if o == row.owned then
			c.ow1 = Find.itemText(link, Find.itemName(o.id))
		else
			-- nicht besser: grau, damit man sieht, dass es verglichen wurde
			c.ow1, c.ow2 = grey .. "[" .. tostring(name or Find.itemName(o.id)) .. "]|r", grey .. c.ow2 .. "|r"
		end
	end
	if r then
		loaded(r.item)
		c.rw1, c.rwLink = Find.itemText(r.item), "item:" .. r.item
		if r.req and level and r.req > level then c.rw1 = c.rw1 .. " |cff9a9a9a(ab Stufe " .. r.req .. ")|r" end
		c.rw2 = A.sourceLine(r)
		local note = A.clash(r.pct, r.second)
		c.gain = A.gain(r) .. (note and "\n|cffff9f43" .. note .. "|r" or "")
		c.rwCalc = { link = c.rwLink, slot = row.slot, ench = ench, plan = true }
	end
	return c
end

Find.AUSR_X = { 6, 82, 364, 570, 966 } -- linke Kante der fuenf Spalten; "Handgelenke" braucht 70
Find.AUSR_W = { 74, 278, 200, 390, 120 }
Find.AUSR_ROW = 34

function Find.ausrBuild()
	if Find.ausrWin then return Find.ausrWin end
	local RH = Find.AUSR_ROW
	local f = CreateFrame("Frame", "SarevocSoftGuiderAusruestung", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(1120, 60 + #Find.A.SLOTS * RH + 62)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, "SarevocSoftGuiderAusruestung") -- Esc schliesst
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Ausrüstung")
	f.info = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.info:SetPoint("TOPLEFT", 14, -27)
	f.info:SetWidth(1090)
	f.info:SetJustifyH("LEFT")
	f.ench = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") -- Zusammenfassung der Verzauberungen, rechts neben f.info
	f.ench:SetPoint("TOPLEFT", 14, -27)
	f.ench:SetJustifyH("LEFT")
	if f.ench.SetWordWrap then f.ench:SetWordWrap(false) end
	f.ench:Hide()
	local heads = { "Platz", "Getragen und Verzauberung", "Im Besitz", "Vorschlag und Fundort", "Gewinn" }
	for i, h in ipairs(heads) do
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("TOPLEFT", 14 + Find.AUSR_X[i], -44)
		fs:SetWidth(Find.AUSR_W[i])
		fs:SetJustifyH(i == 5 and "RIGHT" or "LEFT")
		fs:SetText(h)
	end
	f.rows = {}
	for i = 1, #Find.A.SLOTS do
		local r = CreateFrame("Button", nil, f)
		r:SetSize(1092, RH)
		r:SetPoint("TOPLEFT", 14, -60 - (i - 1) * RH)
		r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		r:SetScript("OnClick", function(self) Find.ausrRowClick(self.data) end)
		r.slotText = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		r.slotText:SetPoint("LEFT", Find.AUSR_X[1], 0)
		r.slotText:SetWidth(Find.AUSR_W[1])
		r.slotText:SetJustifyH("LEFT")
		r.gain = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.gain:SetPoint("LEFT", Find.AUSR_X[5], 0)
		r.gain:SetWidth(Find.AUSR_W[5])
		r.gain:SetJustifyH("RIGHT")
		r.cell = {}
		for k = 1, 3 do
			local c = CreateFrame("Button", nil, r)
			c:SetSize(Find.AUSR_W[k + 1], RH)
			c:SetPoint("LEFT", Find.AUSR_X[k + 1], 0)
			c.t1 = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			c.t1:SetPoint("TOPLEFT", 0, -3)
			c.t1:SetWidth(Find.AUSR_W[k + 1])
			c.t1:SetJustifyH("LEFT")
			c.t2 = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			c.t2:SetPoint("TOPLEFT", 0, -17)
			c.t2:SetWidth(Find.AUSR_W[k + 1])
			c.t2:SetJustifyH("LEFT")
			if c.t1.SetWordWrap then c.t1:SetWordWrap(false); c.t2:SetWordWrap(false) end
			if k == 1 then
				c.lab = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.lab:SetPoint("TOPLEFT", 0, -17)
				c.labBold = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.labBold:SetPoint("TOPLEFT", c.lab, "TOPLEFT", 1, 0)
				for _, fs in ipairs({ c.lab, c.labBold }) do
					fs:SetText("Verzaubert:")
					fs:SetTextColor(1, 0.82, 0)
				end
				c.val = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				c.val:SetPoint("TOPLEFT", c.lab, "TOPRIGHT", 4, 0)
				c.val:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -17)
				c.val:SetJustifyH("LEFT")
				if c.val.SetWordWrap then c.val:SetWordWrap(false) end
				c.lab:Hide(); c.labBold:Hide(); c.val:Hide()
				c.missIcon = c:CreateTexture(nil, "OVERLAY")
				c.missIcon:SetSize(14, 14)
				c.missIcon:SetPoint("TOPLEFT", 0, -16)
				c.miss = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.miss:SetPoint("TOPLEFT", 18, -17)
				c.missBold = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.missBold:SetPoint("TOPLEFT", c.miss, "TOPLEFT", 1, 0)
				for _, fs in ipairs({ c.miss, c.missBold }) do
					fs:SetWidth(Find.AUSR_W[k + 1] - 20)
					fs:SetJustifyH("LEFT")
					fs:SetTextColor(1, 0.125, 0.125) -- rot wie "nicht verzaubert", Jus Wunsch
					if fs.SetWordWrap then fs:SetWordWrap(false) end
					fs:Hide()
				end
				c.missIcon:Hide()
			end
			c:SetScript("OnEnter", Find.ausrHover)
			c:SetScript("OnLeave", GameTooltip_Hide)
			c:SetScript("OnClick", function(self) Find.ausrRowClick(self:GetParent().data) end)
			r.cell[k] = c
		end
		f.rows[i] = r
	end
	f.status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.status:SetPoint("BOTTOMLEFT", 14, 28)
	f.status:SetWidth(900) -- rechts daneben steht der Knopf aus Skillung.lua
	f.status:SetJustifyH("LEFT")
	f.bank = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.bank:SetPoint("BOTTOMLEFT", 14, 12)
	f.bank:SetWidth(900)
	f.bank:SetJustifyH("LEFT")
	if Find.V then Find.S.attach(f, function() Find.V.Changed(); Find.ausrFill() end) end
	f:SetScript("OnShow", function()
		local st = Find.ausr
		if not st.rows or GetTime() - st.stamp > Find.AUSR_WAIT then Find.ausrRequest(0) end
	end)
	f:Hide()
	Find.ausrWin = f
	return f
end

-- Laedt das Spiel noch Teile, die im offenen Fenster stehen (wait), fuellt es sich jede halbe Sekunde neu, bis alle da sind.
-- Nach 20 Versuchen in Folge bleibt es, wie es ist: Dann kennt das Spiel den Gegenstand nicht.
function Find.ausrAwait(wait)
	local st = Find.ausr
	if not wait then st.tries = nil; return end
	if st.loadTimer or (st.tries or 0) >= 20 then return end
	st.tries, st.loadTimer = (st.tries or 0) + 1, true
	C_Timer.After(0.5, function()
		st.loadTimer = nil
		pcall(Find.ausrFill)
	end)
end

-- Tabelle fuellen: mit dem letzten Ergebnis, bis es eins gibt nur mit den getragenen Teilen. Die Spalte "Getragen" kommt
-- bei jedem Fuellen frisch aus dem Spiel, damit eine neue Verzauberung sofort erscheint.
function Find.ausrFill()
	local f = Find.ausrWin
	if not (f and f:IsShown()) then return end
	if Find.ausrTurn() then return end -- fuellt selbst
	local st = Find.ausr
	local eq = Find.ausrEquipped()
	local bagKits = Find.ausrBagKits()
	local rows = st.rows or Find.A.merge(eq, {}, {})
	local level = UnitLevel("player") or 1
	local okC, class = pcall(UnitClass, "player")
	local state = Find.V and Find.V.State() or nil
	local line, skill = nil, nil
	if state then line, skill = Find.A.line(state.c.spec, state.guessed), Find.A.skill(state.group, state.groups) end
	f.info:SetText("Stufe " .. level .. " - " .. tostring(okC and class or "?")
		.. (line and " (|cffffffff" .. line .. (skill and ", " .. skill or "") .. "|r)" or "") .. " - Vorschläge bis Stufe "
		.. (level + Find.AUSR_AHEAD) .. " - Beute ab " .. Find.A.MIN_CHANCE .. " % Chance")
	local counted, wait = {}, false
	for i, r in ipairs(f.rows) do
		local d = rows[i]
		r.data = d
		if d then
			d.equipped = eq[d.slot]
			local c = Find.ausrCells(d, level, bagKits)
			wait = wait or c.wait
			if c.eqEnch then counted[#counted + 1] = { label = d.label, state = "done" }
			elseif c.enchOpen then counted[#counted + 1] = { label = d.label, state = "open" } end
			r.slotText:SetText(d.label)
			local t1, t2 = { c.eq1, c.ow1, c.rw1 }, { c.eq2, c.ow2, c.rw2 }
			local links, calcs = { c.eqLink, c.owLink, c.rwLink }, { c.eqCalc, c.owCalc, c.rwCalc }
			for k = 1, 3 do
				local cell = r.cell[k]
				cell.t1:SetText(t1[k])
				cell.t2:SetText(t2[k])
				if cell.lab then Find.ausrEnchShow(cell, c.eqEnch, c.eqLabel, c.eqMiss) end
				cell.link, cell.calc = links[k], calcs[k]
				cell.alts = k == 3 and d.alts or nil
				cell.label = d.label
			end
			r.gain:SetText(c.gain)
			r:Show()
		else
			r:Hide()
		end
	end
	Find.ausrAwait(wait)
	if state then Find.S.show(f, state.c) end
	local sum = Find.A.enchSummary(counted)
	if sum then
		local okW, w = pcall(f.info.GetStringWidth, f.info)
		local x = 14 + (okW and tonumber(w) or 0) + 24
		f.ench:ClearAllPoints()
		f.ench:SetPoint("TOPLEFT", x, -27)
		f.ench:SetWidth(math.max(50, 1104 - x))
		f.ench:SetText(sum)
		f.ench:Show()
	else
		f.ench:SetText("")
		f.ench:Hide()
	end
	local msg
	if st.running or (not st.rows and st.dirty) then
		msg = "Rechnet " .. (InCombatLockdown() and "nach dem Kampf" or "im Hintergrund") .. (line and " für " .. line or "") .. " ..."
	elseif st.noGear then msg = "Polestars Ausrüstungsdaten fehlen - Besitz und Belohnungen lassen sich nicht vergleichen."
	elseif st.pending then msg = Find.PENDING_HINT:gsub("^%s*%((.*)%)$", "%1")
	elseif state then msg = "|cff9a9a9a" .. Find.S.status(state) .. "|r" end
	f.status:SetText(msg or "")
	local seen = st.rows == nil or st.bankSeen
	f.bank:SetText(seen and "" or "Bank noch nicht gesehen - einmal die Bank öffnen.")
end

function Find.ausrOpen()
	local f = Find.ausrBuild()
	if f:IsShown() then f:Hide(); return end
	Find.ausr.tries = nil
	f:Show()
	Find.ausrFill()
end

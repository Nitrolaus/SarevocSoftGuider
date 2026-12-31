-- Das Zielfenster: eine Seite mit Zeilen, je Haken, Titel, Untertext und rechts Balken oder Wort und Knopf. Es zeigt
-- nur an.
--
-- Eingaben: fertige Texte und Funktionen in einer Seite (Find.goalShow). Woher die Zeilen kommen und was ein Klick tut,
-- bestimmt der Aufrufer; hier wird nicht gerechnet und nichts gespeichert.
--
-- Ergebnis: ein Fenster von immer 580 x 268 Einheiten. Fuenf Zeilen sind zu sehen, das Mausrad blaettert.
--
-- Grenzen: Texte, die nicht passen, schneidet das Spiel ab; die ganzen Zeilentexte stehen im Tooltip. Meldungen ueber
-- gescheiterte Rueckrufe gehen an Find.tools.say, das die Hauptdatei stellt.

local _, priv = ...
local Find = priv.Find

local NAME = "SarevocSoftGuiderZiele"
local WIDTH, HEIGHT = 580, 268 -- feste Vorgabe: immer gleich gross
local ROWS, ROW_W, ROW_H, STEP = 5, 550, 38, 40
local COL, TEXT_X, TEXT_W = 170, 32, 340 -- rechte Spalte; Beginn und Breite der Zeilentexte
local COUNT_W = 190

local win, page, tip -- tip: die Zeile, deren Tooltip offen ist
local first = 0 -- so viele Zeilen sind nach oben weggeblaettert

local function call(fn)
	local title = page.title -- der Rueckruf darf eine andere Seite zeigen
	local ok, err = pcall(fn)
	if not ok then Find.tools.say("error", title .. " ging nicht: " .. tostring(err)) end
end

local function text(parent, font, width)
	local fs = parent:CreateFontString(nil, "OVERLAY", font)
	fs:SetWidth(width)
	fs:SetWordWrap(false)
	fs:SetJustifyH("LEFT")
	return fs
end

local function button(parent, width)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width, 22)
	return b
end

---------------------------------------------------------------- Zeile

local function showTip(row)
	tip = row
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(row.data.title)
	GameTooltip:AddLine(row.data.sub, 1, 1, 1, true)
	GameTooltip:Show()
end

local function hideTip(row)
	if tip ~= row then return end
	tip = nil
	GameTooltip:Hide()
end

local function makeBar(row)
	local bar = CreateFrame("Frame", nil, row)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.08, 0.08, 0.08, 0.9)
	bar.fill = bar:CreateTexture(nil, "ARTWORK")
	bar.fill:SetPoint("TOPLEFT")
	bar.fill:SetPoint("BOTTOMLEFT")
	bar.text = text(bar, "GameFontHighlightSmall", COL)
	bar.text:SetPoint("CENTER")
	bar.text:SetJustifyH("CENTER")
	return bar
end

local function makeRow(f, i)
	local r = CreateFrame("Frame", nil, f)
	r:SetSize(ROW_W, ROW_H)
	r:SetPoint("TOPLEFT", 14, -30 - (i - 1) * STEP)
	r:SetMouseMotionEnabled(true) -- nur Zeigen: Klicks bleiben beim Fenster, es laesst sich auch hier ziehen
	r:SetScript("OnEnter", showTip)
	r:SetScript("OnLeave", hideTip)
	r:SetScript("OnHide", hideTip)
	r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
	r.check:SetSize(26, 26)
	r.check:SetPoint("LEFT")
	r.check:SetScript("OnClick", function(self)
		self:SetChecked(r.data.on and true or false) -- ob es geklappt hat, sagt erst die naechste Seite
		if r.data.go then call(r.data.go) end
	end)
	r.title = text(r, "GameFontNormal", TEXT_W)
	r.title:SetPoint("TOPLEFT", TEXT_X, -5)
	r.sub = text(r, "GameFontHighlightSmall", TEXT_W)
	r.sub:SetPoint("TOPLEFT", TEXT_X, -21)
	r.bar = makeBar(r)
	r.mark = text(r, "GameFontNormal", COL)
	r.mark:SetPoint("RIGHT")
	r.mark:SetJustifyH("CENTER")
	r.more = button(r, COL)
	r.more:SetPoint("RIGHT")
	r.more:SetScript("OnClick", function() call(r.data.more.run) end)
	return r
end

local function fillBar(bar, data, width)
	bar:ClearAllPoints()
	bar:SetPoint("LEFT", ROW_W - COL, 0)
	bar:SetSize(width, 16)
	local part = math.max(0, math.min(1, data.part))
	bar.fill:SetShown(part > 0)
	bar.fill:SetWidth(math.max(1, width * part))
	bar.fill:SetColorTexture(data.color[1], data.color[2], data.color[3], 1)
	bar.text:SetWidth(width - 4)
	bar.text:SetText(data.text)
end

local function fillRight(r)
	local bar, mark, more = r.data.bar, r.data.mark, r.data.more
	r.mark:SetShown(mark ~= nil)
	if mark then
		r.mark:SetText(mark.text)
		r.mark:SetTextColor(mark.color[1], mark.color[2], mark.color[3])
	end
	r.bar:SetShown(bar ~= nil)
	r.more:SetShown(more ~= nil)
	if bar then fillBar(r.bar, bar, more and 100 or COL) end
	if not more then return end
	local width = bar and 64 or 120
	r.more:SetWidth(width)
	r.more:SetText(more.text)
	local label = r.more:GetFontString()
	label:SetWidth(width - 8) -- zu lange Schrift wird gekuerzt statt ueberzustehen
	label:SetWordWrap(false)
end

local function fillRow(r, data)
	r.data = data
	r:SetShown(data ~= nil)
	if not data then return end
	r.check:SetChecked(data.on and true or false)
	r.check:SetEnabled(data.go ~= nil)
	r.title:SetText(data.title)
	r.sub:SetText(data.sub)
	fillRight(r)
	if tip == r then showTip(r) end
end

---------------------------------------------------------------- Fenster

local function makeFoot(f)
	f.back = button(f, 80)
	f.back:SetPoint("BOTTOMLEFT", 12, 8)
	f.back:SetText("Zurück")
	f.back:SetScript("OnClick", function() call(page.back) end)
	f.hint = text(f, "GameFontNormalSmall", WIDTH - 28)
	f.count = text(f, "GameFontDisableSmall", COUNT_W)
	f.count:SetPoint("RIGHT", f, "BOTTOMRIGHT", -14, 19)
	f.count:SetJustifyH("RIGHT")
end

local function fillFoot(f)
	local total = #page.rows
	local x = page.back and 100 or 14
	f.back:SetShown(page.back ~= nil)
	f.count:SetShown(total > ROWS)
	f.count:SetText(string.format("%d-%d von %d, Mausrad blättert", first + 1, first + ROWS, total))
	f.hint:SetPoint("LEFT", f, "BOTTOMLEFT", x, 19)
	f.hint:SetWidth(WIDTH - x - 14 - (total > ROWS and COUNT_W + 8 or 0))
	f.hint:SetText(page.hint or "")
end

local function fill()
	first = math.max(0, math.min(first, #page.rows - ROWS))
	win.title:SetText(page.title)
	for i = 1, ROWS do fillRow(win.rows[i], page.rows[first + i]) end
	win.empty:SetShown(#page.rows == 0)
	win.empty:SetText(page.empty or "")
	fillFoot(win)
end

local function frame()
	local f = CreateFrame("Frame", NAME, UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(WIDTH, HEIGHT)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, NAME) -- Esc schliesst
	return f
end

local function build()
	if win then return end
	local f = frame()
	f.title = text(f, "GameFontHighlight", 500)
	f.title:SetPoint("TOP", 0, -5)
	f.title:SetJustifyH("CENTER")
	f.rows = {}
	for i = 1, ROWS do f.rows[i] = makeRow(f, i) end
	f.empty = text(f, "GameFontNormal", 520)
	f.empty:SetPoint("CENTER")
	f.empty:SetJustifyH("CENTER")
	makeFoot(f)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta)
		first = first - delta
		fill()
	end)
	f:Hide()
	win = f
end

-- Zeigt eine Seite. Dieselbe Seite (gleicher Titel) neu gefuellt bleibt, wo sie hingeblaettert war.
--   Seite: title, rows, dazu nach Bedarf hint (Fusszeile), empty (Text ohne Zeilen), back (Funktion hinter "Zurück")
--   Zeile: title, sub, on (Haken gesetzt), go (Klick auf den Haken; ohne ist er grau), rechts eines davon:
--     bar = { part = 0..1, text, color = { r, g, b } }, mark = { text, color },
--     more = { text, run } (Knopf, auch neben bar)
function Find.goalShow(new)
	build()
	if page and page.title ~= new.title then first = 0 end
	page = new
	fill()
	win:Show()
end

function Find.goalHide()
	if win then win:Hide() end
end

function Find.goalOpen()
	if win and win:IsShown() then return page end
	return nil
end

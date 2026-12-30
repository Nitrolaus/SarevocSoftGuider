-- Skillung.lua (ab 1.44.0): wofuer jede Skillung da ist - solo, also zum Questen und Farmen, oder fuer den Dungeon.
--
-- Dasselbe Teil ist solo oft etwas anderes wert als im Dungeon: Allein kommt es auch darauf an, wie schnell Mana und
-- Gesundheit zwischen den Kaempfen zurueckkommen, in der Gruppe auf das, was man dort beitraegt. Bis 1.43.0 rechnete
-- der SoftGuider jede Skillung fuer den Dungeon.
--
-- Eingang: die Skillungen des Spielers (S.read) und seine Wahl am Knopf im Fenster "Ausruestung".
-- Ausgang: der Modus der Gewichte ("questing", "dungeon", "healing", siehe Bewertung.lua) und die Texte dazu.
-- Gespeichert wird je Charakter nur, was selbst gewaehlt ist: SarevocSoftGuiderCharDB.purpose = { [Nummer] = Modus }.
-- Grenze: Eigene Gewichte fuer Raids gibt es nicht, dort gelten die fuer Dungeons.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
local A = priv.Ausruestung
local S = {}
priv.Skillung = S

---------------------------------------------------------------- Lesen

-- Eine Zahl vom Spiel; nil, wenn es die Frage nicht kennt oder die Antwort verbirgt
local function number(ask, ...)
	local ok, v = pcall(ask, ...)
	if not ok or (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then return nil end
	return v
end

-- Die Skillungen des Spielers. spec = Talentlinie der aktiven, specIn(config) = die einer Talentkonfiguration; so liest
-- auch Blizzards Talentfenster die ruhende. -> { active = Nummer, count = Anzahl, [Nummer] = Talentlinie | nil }
function S.read(spec, specIn)
	local C = C_SpecializationInfo or {}
	local active = number(C.GetActiveSpecGroup)
	local count = active and number(GetNumSpecGroups) or 1 -- ohne die Nummer der aktiven zaehlt nur diese eine
	active = active or 1
	local skills = { active = active, count = count, [active] = spec }
	if count > 1 then
		local config = number(C.GetCombatConfigIDForSpecGroup, 3 - active)
		skills[3 - active] = config and specIn(config) or nil
	end
	return skills
end

---------------------------------------------------------------- Zweck

-- Linien zum Schuetzen und Heilen: Mit ihnen ist man selten allein unterwegs.
local GROUP = { protection = true, holy = true, discipline = true, restoration = true }

-- Was fuer die Skillung mit dieser Nummer selbst gewaehlt ist, sonst nil
local function chosen(n)
	local db = SarevocSoftGuiderCharDB
	local own = type(db) == "table" and type(db.purpose) == "table" and db.purpose[n]
	return (own == "questing" or own == "dungeon") and own or nil
end

-- Welche Skillung ohne eigene Wahl die zum Solospielen ist: von zweien die erste, die nicht schuetzt oder heilt. Wer
-- nur eine hat, macht alles mit ihr; da bleibt es beim Dungeon.
local function soloOne(skills)
	if skills.count < 2 then return nil end
	return (not GROUP[skills[1]] and 1) or (not GROUP[skills[2]] and 2) or nil
end

-- Polestar kannte den Zweck bis 0.4.5 je Klasse. Was dort noch steht, gilt weiter; heals: Die Klasse kann heilen.
local function polestar(class, heals)
	local ok, mode = pcall(function() return PolestarDB.settings.gear.mode[class] end)
	return ok and (mode == "questing" or (mode == "healing" and heals)) and mode or nil
end

-- Wofuer die Skillung mit der Nummer n da ist: die eigene Wahl, sonst Polestars alte Einstellung, sonst die Regel oben.
-- Ohne skills geht es um eine fremde Klasse, von der es keine Wahl gibt. -> Modus der Gewichte
function S.purpose(class, heals, skills, n)
	if not skills then return polestar(class, heals) or "dungeon" end
	return chosen(n) or polestar(class, heals) or (n == soloOne(skills) and "questing") or "dungeon"
end

local function opposite(mode) return mode == "questing" and "dungeon" or "questing" end

-- Womit das zweite Urteil rechnet: mit der anderen Skillung und ihrem Zweck. Ist sie nicht lesbar oder hat sie dieselbe
-- Linie, dann mit dieser Linie fuer den anderen Zweck. -> Talentlinie, Modus
function S.second(spec, mode, other, otherMode)
	if other and other ~= spec then return other, otherMode end
	return spec, opposite(mode)
end

---------------------------------------------------------------- Texte (state = B.State() aus Bewertung.lua)

local WHERE = { questing = "solo", dungeon = "im Dungeon", healing = "als Heiler" }

-- "Arkan solo", "Frost im Dungeon"
function S.what(spec, mode) return A.line(spec) .. " " .. WHERE[mode] end

-- Kurzer Name des zweiten Urteils: die andere Linie oder, bei derselben, der andere Zweck. "Wiederherstellung -13 %"
-- passt nicht in die Spalte "Gewinn".
local function short(state)
	local s = state.second
	if s.spec == state.c.spec then return WHERE[s.mode] end
	return s.spec == "restoration" and "Wiederh." or A.line(s.spec)
end

-- Das zweite Urteil zu einem Teil mit seinem Namen -> { pct, name } | nil
function S.verdict(state, pct)
	return pct and { pct = pct, name = short(state) } or nil
end

-- Was hinter dem kurzen Namen steckt
local function legend(state)
	local s, what = state.second, nil
	if s.spec ~= state.c.spec then
		what = "deine " .. A.skill(3 - state.group, state.groups) .. " " .. WHERE[s.mode]
	else
		what = s.mode == "questing" and "beim Questen und Farmen ohne Gruppe" or "in der Gruppe"
	end
	return "\"" .. short(state) .. "\" = " .. what .. "."
end

-- Fusszeile des Fensters
function S.status(state)
	return "Gerechnet für " .. S.what(state.c.spec, state.c.mode) .. ", samt Verzauberung. Vorschläge zählen, als wären"
		.. " sie verzaubert wie dein Teil. " .. legend(state)
end

---------------------------------------------------------------- Knopf im Fenster (now = state.c: Linie und Zweck jetzt)

local SOLO = "solo, also fürs Questen und Farmen ohne Gruppe"

local function tip(self)
	local spec, mode = self.now.spec, self.now.mode
	local solo = mode == "questing"
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	GameTooltip:AddLine("Wofür ist diese Skillung?", 1, 0.82, 0)
	GameTooltip:AddLine("Gerechnet wird für " .. A.line(spec) .. " " .. (solo and SOLO or WHERE[mode])
		.. ". Ein Klick stellt um auf " .. (solo and "Dungeon" or SOLO) .. ".", 1, 1, 1, true)
	GameTooltip:AddLine("Das gilt auch für die Pfeile in den Taschen und die Werte in den Tooltips. Der SoftGuider"
		.. " merkt es sich für diese Skillung auf diesem Charakter.", 1, 1, 1, true)
	GameTooltip:AddLine("Für Raids gelten dieselben Gewichte wie für Dungeons.", 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

-- Ab jetzt rechnet die aktive Skillung fuer das andere.
local function flip(now)
	local db = SarevocSoftGuiderCharDB
	if type(db.purpose) ~= "table" then db.purpose = {} end
	db.purpose[now.skills.active] = opposite(now.mode)
end

-- Legt den Knopf in das Fenster, noch unsichtbar. changed() rechnet mit dem neuen Zweck neu und fuellt das Fenster.
function S.attach(win, changed)
	local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	b:SetSize(180, 22)
	b:SetPoint("BOTTOMRIGHT", -12, 10)
	b:SetScript("OnClick", function(self)
		flip(self.now)
		changed()
		tip(self)
	end)
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:Hide()
	win.purpose = b
end

-- Bei jedem Fuellen des Fensters: was ein Klick jetzt taete
function S.show(win, now)
	local b = win.purpose
	b.now = now
	b:SetText(now.mode == "questing" and "Für Dungeons rechnen" or "Fürs Solospielen rechnen")
	b:Show()
end

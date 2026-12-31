-- Skillung.lua (ab 1.44.0): wofuer jede Skillung da ist - solo, also zum Questen und Farmen, fuer Dungeons oder Raids.
--
-- Dasselbe Teil ist solo oft etwas anderes wert als im Dungeon: Allein kommt es auch darauf an, wie schnell Mana und
-- Gesundheit zwischen den Kaempfen zurueckkommen, in der Gruppe auf das, was man dort beitraegt. Bis 1.43.0 rechnete
-- der SoftGuider jede Skillung fuer den Dungeon.
--
-- Eingang: die Skillungen des Spielers (S.read) und seine Wahl am Knopf im Fenster "Ausruestung".
-- Ausgang: der Modus der Gewichte ("questing", "dungeon", "raid", "healing", siehe Bewertung.lua) und die Texte dazu.
-- Gespeichert wird je Charakter nur, was selbst gewaehlt ist: SarevocSoftGuiderCharDB.purpose = { [Nummer] = Modus }.
-- Grenze: Eigene Gewichte fuer Raids gibt es erst ab Stufe 60 (Raidgewichte.lua), darunter gelten die fuer Dungeons.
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

local RAID = priv.Raidgewichte -- fehlt nach einem Update, bis WoW einmal ganz neu gestartet ist

-- Der Zweck in der Gruppe: der Raid, sobald es dort fuer die Linie eigene Gewichte gibt, sonst der Dungeon
local function groupMode(class, spec, level)
	local bands = RAID and level >= RAID.LEVEL and RAID.BANDS[class]
	return bands and bands[spec] and "raid" or "dungeon"
end

-- Was fuer die Skillung mit dieser Nummer selbst gewaehlt ist, sonst nil. group: der Zweck in der Gruppe; wo es noch
-- keinen Raid gibt, meint eine Wahl fuer den Raid den Dungeon.
local function chosen(n, group)
	local db = SarevocSoftGuiderCharDB
	local own = type(db) == "table" and type(db.purpose) == "table" and db.purpose[n]
	if own == "raid" then return group end
	return (own == "questing" or own == "dungeon") and own or nil
end

-- Welche Skillung ohne eigene Wahl die zum Solospielen ist: von zweien die erste, die nicht schuetzt oder heilt. Wer
-- nur eine hat, macht alles mit ihr; da bleibt es bei der Gruppe.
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
function S.purpose(class, heals, level, skills, n)
	if not skills then return polestar(class, heals) or "dungeon" end
	local group = groupMode(class, skills[n], level)
	return chosen(n, group) or polestar(class, heals) or (n == soloOne(skills) and "questing") or group
end

-- Womit das zweite Urteil rechnet: mit der anderen Skillung und ihrem Zweck. Ist sie nicht lesbar oder hat sie dieselbe
-- Linie, dann mit dieser Linie fuer den anderen Zweck: solo oder Gruppe. c = { class, level, spec, mode, skills } wie
-- context() in Bewertung.lua -> Talentlinie, Modus
function S.second(c, heals)
	local n = 3 - c.skills.active
	local other = c.skills[n]
	if other and other ~= c.spec then return other, S.purpose(c.class, heals, c.level, c.skills, n) end
	return c.spec, c.mode == "questing" and groupMode(c.class, c.spec, c.level) or "questing"
end

-- Der Stand (B.State in Bewertung.lua) aus Sicht des zweiten Urteils: Linie, Zweck und Gewichte beider sind vertauscht.
function S.other(st)
	local c, s = {}, st.second
	for k, v in pairs(st.c) do c[k] = v end
	c.spec, c.mode, c.w = s.spec, s.mode, s.w
	local group = s.spec ~= st.c.spec and 3 - st.group or st.group
	return { c = c, line = st.line, guessed = st.guessed, group = group, groups = st.groups,
		link = st.link, info = st.info, main = s, second = st.main }
end

---------------------------------------------------------------- Texte (state = B.State() aus Bewertung.lua)

local WHERE = { questing = "solo", dungeon = "im Dungeon", raid = "im Raid", healing = "als Heiler" }

-- "Arkan solo", "Frost im Raid"
function S.what(spec, mode) return A.line(spec) .. " " .. WHERE[mode] end

-- Das zweite Urteil zu einem Teil mit seinem Namen, der anderen Linie oder, bei derselben, dem anderen Zweck
-- -> { pct, name } | nil
function S.verdict(state, pct)
	local s = state.second
	return pct and { pct = pct, name = s.spec == state.c.spec and WHERE[s.mode] or A.line(s.spec) } or nil
end

---------------------------------------------------------------- Die beiden Sichten im Fenster (state und state.other)

local HEAD = { questing = "Fürs Solospielen", dungeon = "Für Dungeons", raid = "Für den Raid", healing = "Als Heiler" }

-- Ueberschrift einer Sicht: der Zweck; gehoert die andere zu einer anderen Talentlinie, dann mit der Linie
function S.title(state)
	local c = state.c
	return state.second.spec == c.spec and HEAD[c.mode] or S.what(c.spec, c.mode)
end

-- Steht die andere Sicht links? Solo steht immer rechts, sonst die primaere Skillung links. So bleibt jede Sicht auf
-- ihrer Seite, gleich welche Skillung gerade aktiv ist.
function S.otherLeft(state)
	local solo = state.c.mode == "questing"
	if solo ~= (state.other.c.mode == "questing") then return solo end
	return state.other.group < state.group
end

---------------------------------------------------------------- Knopf im Fenster (now = state.c: Linie und Zweck jetzt)

local SOLO = "solo, also fürs Questen und Farmen ohne Gruppe"
local CLICK = { questing = "Umstellen auf Solo", dungeon = "Umstellen auf Dungeon", raid = "Umstellen auf Raid" }

-- Was ein Klick einstellt: reihum solo, Dungeon und, wo es ihn gibt, Raid
local function following(now)
	if now.mode == "questing" then return "dungeon" end
	return now.mode == "dungeon" and groupMode(now.class, now.spec, now.level) == "raid" and "raid" or "questing"
end

local function tip(self)
	local spec, mode, new = self.now.spec, self.now.mode, following(self.now)
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	GameTooltip:AddLine("Wofür ist diese Skillung?", 1, 0.82, 0)
	GameTooltip:AddLine("Gerechnet wird für " .. A.line(spec) .. " " .. (mode == "questing" and SOLO or WHERE[mode])
		.. ". Ein Klick stellt um auf " .. (new == "questing" and SOLO or new == "raid" and "Raid" or "Dungeon") .. ".",
		1, 1, 1, true)
	GameTooltip:AddLine("Danach richten sich die Pfeile in den Taschen, die Werte in den Tooltips und der Ritter am"
		.. " Knopf. Der SoftGuider merkt es sich für diese Skillung auf diesem Charakter.", 1, 1, 1, true)
	if RAID and self.now.level < RAID.LEVEL then
		GameTooltip:AddLine("Eigene Gewichte für Raids gibt es ab Stufe " .. RAID.LEVEL .. ".", 0.6, 0.6, 0.6, true)
	end
	GameTooltip:Show()
end

-- Ab jetzt rechnet die aktive Skillung fuer das Naechste.
local function flip(now)
	local db = SarevocSoftGuiderCharDB
	if type(db.purpose) ~= "table" then db.purpose = {} end
	db.purpose[now.skills.active] = following(now)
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
	b:SetText(CLICK[following(now)])
	b:Show()
end

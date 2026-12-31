"""Schreibt Raidgewichte.lua: was ein Wert im Raid zaehlt und wie viel Trefferchance die Talente einer Linie geben.

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\lua-test\\.venv\\Scripts\\python.exe -I -X utf8 tools\\raidgewichte.py --quelle <Weights.lua>

Die Quelle ist die Datei Weights.lua aus dem Addon PoleSimGear (https://github.com/petllama/polesim-gear). Sie wird nur
als Text gelesen, nie ausgefuehrt. Uebernommen wird je Talentlinie das Band fuer Raids auf Stufe 60, mit PoleSims
Zahlen. Weg bleibt, was Bewertung.lua nicht rechnen kann: das Tempo der Waffen samt PoleSims Bezugswerten und reiner
Zauberschaden (spDmg), den die Gegenstaende bei uns als Zaubermacht melden. Bei Heilern bleibt auch sp weg: Dort steht
dieselbe Heilung schon unter heal."""
import argparse
import os
import re

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(WURZEL, "Raidgewichte.lua")
BREITE = 116  # Zeichen je Zeile, ein Tabulator zaehlt vier

# Klasse und Linie wie in Bewertung.lua -> (Linie bei PoleSim, Art); nur der Baer heisst dort anders
LINIEN = {
    "DRUID": {"balance": ("balance", "dps"), "feral": ("feral", "dps"), "feral_tank": ("bear", "tank"),
              "restoration": ("restoration", "heal")},
    "HUNTER": {"beastmastery": ("beastmastery", "dps"), "marksmanship": ("marksmanship", "dps"),
               "survival": ("survival", "dps")},
    "MAGE": {"arcane": ("arcane", "dps"), "fire": ("fire", "dps"), "frost": ("frost", "dps")},
    "PALADIN": {"holy": ("holy", "heal"), "protection": ("protection", "tank"),
                "retribution": ("retribution", "dps")},
    "PRIEST": {"discipline": ("discipline", "heal"), "holy": ("holy", "heal"), "shadow": ("shadow", "dps")},
    "ROGUE": {"assassination": ("assassination", "dps"), "combat": ("combat", "dps"),
              "subtlety": ("subtlety", "dps")},
    "SHAMAN": {"elemental": ("elemental", "dps"), "enhancement": ("enhancement", "dps"),
               "restoration": ("restoration", "heal")},
    "WARLOCK": {"affliction": ("affliction", "dps"), "demonology": ("demonology", "dps"),
                "destruction": ("destruction", "dps")},
    "WARRIOR": {"arms": ("arms", "dps"), "fury": ("fury", "dps"), "protection": ("protection", "tank")},
}
WEG = {"_mhSpeed", "_ohSpeed", "_rSpeed", "speed", "ohSpeed", "rspeed", "spDmg"}

KOPF = """\
-- Raidgewichte.lua (ab 1.45.0): was ein Wert im Raid zaehlt, je Klasse und Talentlinie auf Stufe 60, und wie viel
-- Trefferchance die Talente einer Linie geben. Erzeugt von tools/raidgewichte.py, nicht von Hand aendern.
--
-- Quelle: PoleSim (https://polesim.petllama.com), abgeleitet von wowsims (MIT, Copyright (c) 2024 wowsims team);
-- Zahlen unveraendert. PoleSim rechnet einen Kampf gegen einen Boss der Stufe 63 ueber 150 Sekunden, mit den ueblichen
-- Staerkungen eines Raids.
-- Ausgang: priv.Raidgewichte = { LEVEL, BANDS (Form wie WEIGHT_BANDS in Bewertung.lua), TALENT_HIT }.
-- Grenze: Das Tempo der Waffen fehlt, die Wertung kennt es nicht; so ist es auch bei Dungeon und solo.
-- Lizenz: GPLv3, siehe LICENSE; Hinweise zu PoleSim und wowsims in THIRD-PARTY-NOTICES.md.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
"""


def baender(datei):
    """Jedes Band der Quelle als { klasse, linie, art, bis, werte, treffer }."""
    klassen = {k.lower() for k in LINIEN}
    klasse = linie = art = None
    with open(datei, encoding="utf-8") as quelle:
        for zeile in quelle:
            text = zeile.strip()
            tiefe = len(zeile) - len(zeile.lstrip("\t"))
            kopf = re.match(r"^(?:ns\.DATA\.specs\.)?(\w+) = \{", text)
            if kopf and tiefe <= 1 and kopf[1] in klassen:
                klasse = kopf[1]
            elif kopf and re.fullmatch(r"(dungeon|raid)_(dps|tank|heal)", kopf[1]):
                art = kopf[1]
            elif kopf and tiefe == 2:
                linie, art = kopf[1], "questing"
            band = re.match(r"^\{ upTo = (\d+), (.*?)w = \{ (.*?) \}", text)
            if band:
                treffer = dict(re.findall(r"\b(hitTal|spellHitTal) = (\d+)", band[2]))
                yield {"klasse": klasse, "linie": linie, "art": art, "bis": int(band[1]),
                       "werte": [teil.split(" = ") for teil in band[3].split(", ")],
                       "treffer": (int(treffer.get("hitTal", 0)), int(treffer.get("spellHitTal", 0)))}


def umbrechen(teile, einzug):
    """Teile mit Komma getrennt auf Zeilen mit diesem Einzug verteilt."""
    zeilen, jetzt = [], ""
    for teil in teile:
        if jetzt and einzug * 4 + len(jetzt) + len(teil) + 2 > BREITE:
            zeilen.append("\t" * einzug + jetzt.rstrip())
            jetzt = ""
        jetzt += teil + ", "
    return "\n".join(zeilen + ["\t" * einzug + jetzt.rstrip(", ")])


def gewichte(alle, klasse, linie):
    fremd, art = LINIEN[klasse][linie]
    treffer = [b for b in alle if (b["klasse"], b["linie"], b["art"]) == (klasse.lower(), fremd, "raid_" + art)]
    if len(treffer) != 1 or treffer[0]["bis"] != 60:
        raise SystemExit("%s/%s: ein Raid-Band bis Stufe 60 erwartet, gefunden: %s" % (klasse, linie, treffer))
    weg = WEG | ({"sp"} if art == "heal" else set())
    teile = ["%s = %s" % (name, wert) for name, wert in treffer[0]["werte"] if name not in weg]
    name = "%s_%s_raid_%s" % (klasse.lower(), fremd, art)
    return '\t\t\t%s = band("%s", {\n%s,\n\t\t\t}),' % (linie, name, umbrechen(teile, 4))


def talente(alle, klasse, linie):
    """Die Stufen der Trefferchance aus Talenten, gleiche Nachbarn zusammengefasst; None ohne solche Talente."""
    fremd = LINIEN[klasse][linie][0]
    stufen = []
    for b in alle:
        if (b["klasse"], b["linie"], b["art"]) != (klasse.lower(), fremd, "questing"):
            continue
        if stufen and stufen[-1][1] == b["treffer"]:
            stufen[-1][0] = b["bis"]
        else:
            stufen.append([b["bis"], b["treffer"]])
    if not any(any(treffer) for _, treffer in stufen):
        return None
    return "%s = { %s }" % (linie, ", ".join("{ %d, %d, %d }" % (bis, *treffer) for bis, treffer in stufen))


def inhalt(alle):
    out = [KOPF, "local LEVEL = 60 -- darunter gibt es keine", 'local LABEL = "PoleSim WoW: Forever raid"', "",
           "local function band(source, weights)", "\treturn { {",
           '\t\tupTo = LEVEL, includesTalents = true, source = "polesim:forever/" .. source, label = LABEL,',
           "\t\tweights = weights,", "\t} }", "end", "",
           "priv.Raidgewichte = {", "\tLEVEL = LEVEL,", "\tBANDS = {"]
    for klasse in sorted(LINIEN):
        out.append("\t\t%s = {" % klasse)
        out += [gewichte(alle, klasse, linie) for linie in sorted(LINIEN[klasse])]
        out.append("\t\t},")
    out += ["\t},",
            "\t-- Je Linie die Stufen { bis Stufe, Prozent mit Waffen, Prozent mit Zaubern }; wer fehlt, hat keine.",
            "\tTALENT_HIT = {"]
    for klasse in sorted(LINIEN):
        zeilen = [t for t in (talente(alle, klasse, linie) for linie in sorted(LINIEN[klasse])) if t]
        if zeilen:
            out += ["\t\t%s = {" % klasse] + ["\t\t\t%s," % z for z in zeilen] + ["\t\t},"]
    return "\n".join(out + ["\t},", "}", ""])


def main():
    fragen = argparse.ArgumentParser(description="Raidgewichte.lua aus PoleSims Weights.lua erzeugen")
    fragen.add_argument("--quelle", required=True, help="Weights.lua aus dem Addon PoleSimGear")
    fragen.add_argument("--ziel", default=ZIEL)
    wahl = fragen.parse_args()
    alle = list(baender(wahl.quelle))
    with open(wahl.ziel, "w", encoding="utf-8", newline="\n") as ziel:
        ziel.write(inhalt(alle))
    print("%d Baender gelesen, %s geschrieben" % (len(alle), wahl.ziel))


if __name__ == "__main__":
    main()

"""Schreibt die Tabelle der Verzauberungswerte in Bewertung.lua (zwischen den Marken <verzauberungen> und </verzauberungen>).

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\lua-test\\.venv\\Scripts\\python.exe -I -X utf8 tools\\verzauberungen.py --quelle <Ordner> [--liste]

Der Ordner enthaelt zwei Tabellen des Spiels als CSV, geladen von wago.tools (Fassung des eigenen Clients einsetzen):
    SpellItemEnchantment.csv  https://wago.tools/db2/SpellItemEnchantment/csv?build=1.60.1.71619&locale=deDE
    SpellEffect.csv           https://wago.tools/db2/SpellEffect/csv?build=1.60.1.71619
--liste zeigt jede Verzauberung mit Namen, Werten und dem, was nicht zaehlt, und schreibt nichts.

Uebernommen wird jede dauerhafte Verzauberung, die ein Zauber setzen kann (SpellEffect 53). Gezaehlt werden feste Werte, die
Bewertung.lua kennt: Eigenschaften, Ruestung, Waffenschaden (wdmg), Angriffskraft, Zaubermacht und Schulschaden, Heilung, Mana
und Gesundheit samt Regeneration, Treffer, Kritisch, Ausweichen, Parieren, Blocken, Verteidigung. Ausloeser, Tempo, Widerstand
und Berufe haben keinen Platz in der Wertung; so eine Verzauberung steht mit leerem Eintrag in der Tabelle."""
import argparse
import collections
import csv
import os
import re
import sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(WURZEL, "Bewertung.lua")
ANFANG, ENDE = "-- <verzauberungen>\n", "-- </verzauberungen>\n"

# Gegenstandswert (EffectArg bei Effect 5) -> Wertschluessel
MOD = {0: ("mana",), 1: ("health",), 3: ("agi",), 4: ("str",), 5: ("int",), 6: ("spi",), 7: ("sta",), 12: ("defense",),
       38: ("ap",), 39: ("rap",), 41: ("heal",), 42: ("sp",), 43: ("mp5",), 45: ("sp", "heal"), 48: ("blockValue",),
       84: ("spHoly",), 85: ("spFire",), 86: ("spNature",), 87: ("spFrost",), 88: ("spShadow",), 89: ("spArcane",)}
STAT = {0: "str", 1: "agi", 2: "sta", 3: "int", 4: "spi"}
SCHULE = {2: "spHoly", 4: "spFire", 8: "spNature", 16: "spFrost", 32: "spShadow", 64: "spArcane"}
# Aura -> Wertschluessel, ohne Blick auf MiscValue
AURA = {135: ("heal",), 99: ("ap",), 124: ("rap",), 34: ("health",), 230: ("health",), 250: ("health",), 84: ("hp5",),
        161: ("hp5",), 52: ("crit",), 57: ("spellCrit",), 290: ("crit", "spellCrit"), 54: ("hit",), 55: ("spellHit",),
        49: ("dodge",), 47: ("parry",), 51: ("block",), 158: ("blockValue",), 274: ("blockValue",)}


def aura_werte(aura, misc, v):
    """-> Liste (Schluessel, Wert) oder None, wenn die Aura keinen zaehlbaren Wert gibt."""
    if aura == 29:
        return [(s, v) for s in STAT.values()] if misc == -1 else [(STAT[misc], v)] if misc in STAT else None
    if aura == 13:
        if misc == 1:
            return [("wdmg", v)]
        if misc & 126 == 126:
            return [("sp", v)]
        return [(SCHULE[misc], v)] if misc in SCHULE else None
    if aura in (35, 132) and misc == 0:
        return [("mana", v)]
    if aura == 85 and misc == 0:
        return [("mp5", v)]
    if aura in (30, 98) and misc == 95:
        return [("defense", v)]
    if (aura == 22 and misc & 1) or (aura == 674 and misc == 1):
        return [("armor", v)]
    return [(k, v) for k in AURA[aura]] if aura in AURA else None


def werte(zeile, wirkungen):
    summe, fremd = collections.OrderedDict(), []

    def dazu(paare, was):
        gueltig = [p for p in paare or [] if p[1]]
        for k, v in gueltig:
            summe[k] = summe.get(k, 0) + v
        if not gueltig:
            fremd.append(was)

    for n in range(3):
        art, punkte, arg = (int(zeile["Effect_%d" % n]), float(zeile["EffectPointsMin_%d" % n]), int(zeile["EffectArg_%d" % n]))
        if art == 5:
            dazu([(k, punkte) for k in MOD.get(arg, ())], "Gegenstandswert %d %+g" % (arg, punkte))
        elif art == 4:
            dazu([("armor", punkte)] if arg == 0 else None, "Widerstand %d %+g" % (arg, punkte))
        elif art == 2:
            dazu([("wdmg", punkte)], "Waffenschaden")
        elif art == 3:
            for w in wirkungen.get(arg, []):
                aura, v, misc = int(w["EffectAura"]), float(w["EffectBasePointsF"]), int(w["EffectMiscValue_0"])
                dazu(aura_werte(aura, misc, v), "Aura %d (%d) %+g" % (aura, misc, v))
        elif art:
            fremd.append("Wirkung %d (%d)" % (art, arg))
    return summe, fremd


def laden(ordner):
    csv.field_size_limit(10 ** 9)

    def tabelle(name):
        with open(os.path.join(ordner, name), encoding="utf-8", newline="") as f:
            return list(csv.DictReader(f))

    wirkungen, setzbar = collections.defaultdict(list), set()
    for r in tabelle("SpellEffect.csv"):
        wirkungen[int(r["SpellID"])].append(r)
        if r["Effect"] == "53":
            setzbar.add(int(r["EffectMiscValue_0"]))
    zeilen = {int(r["ID"]): r for r in tabelle("SpellItemEnchantment.csv")}
    return [(i, zeilen[i], *werte(zeilen[i], wirkungen)) for i in sorted(setzbar) if i in zeilen]


def zahl(v):
    return "%d" % v if v == int(v) else ("%.4f" % v).rstrip("0")


def block(alle):
    """Der Lua-Text zwischen den Marken: eine Zeichenkette, auf Zeilen von hoechstens etwa 120 Zeichen verteilt."""
    teile = ["%d:%s|" % (i, " ".join("%s=%s" % (k, zahl(v)) for k, v in w.items())) for i, _, w, _ in alle]
    zeilen, jetzt = [], "|"
    for t in teile:
        if len(jetzt) + len(t) > 112:
            zeilen.append(jetzt)
            jetzt = ""
        jetzt += t
    zeilen.append(jetzt)
    return "local ENCHANTS = " + "\n\t.. ".join('"%s"' % z for z in zeilen) + "\n"


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--quelle", required=True)
    p.add_argument("--liste", action="store_true")
    a = p.parse_args()
    alle = laden(a.quelle)
    if a.liste:
        for i, z, w, fremd in alle:
            print("%5d | %-50s | %s%s" % (i, z["Name_lang"][:50], " ".join("%s=%s" % (k, zahl(v)) for k, v in w.items()),
                                          "  ohne: " + "; ".join(fremd) if fremd else ""))
        return 0
    with open(ZIEL, encoding="utf-8", newline="") as f:
        text = f.read()
    m = re.search(re.escape(ANFANG) + ".*?" + re.escape(ENDE), text, re.S)
    if not m:
        print("Marken in Bewertung.lua nicht gefunden")
        return 1
    neu = text[:m.start()] + ANFANG + block(alle) + ENDE + text[m.end():]
    with open(ZIEL, "w", encoding="utf-8", newline="") as f:
        f.write(neu)
    print("%d Verzauberungen, davon %d mit Werten%s" % (len(alle), sum(1 for x in alle if x[2]), "" if neu != text else " (unveraendert)"))
    return 0


if __name__ == "__main__":
    sys.exit(main())

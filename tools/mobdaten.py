"""Erzeugt MobData.lua: Auszug aus den Daten von Tnny's Mob Loot fuer die Leder-, Stoff- und Gold-Suche und den Beute-Betrachter.

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\lua-test\\.venv\\Scripts\\python.exe -I tools\\mobdaten.py [--quelle <Ordner von TnnysMobLoot>]

Liest StarterData.lua und ForeverData.lua (nur lesen) und schreibt MobData.lua in die Wurzel des Projekts.
Was uebernommen wird, richtet sich danach, was SarevocSoftGuider.lua und Beute.lua je lesen:

Starter (npc[id] = { drops, haeut, weltdrops, name, vonStufe, bisStufe, karte }):
  - gelesen werden [1] drops (vollstaendig, mit den Teilen ":q" fuer Questgegenstaende - der Betrachter zeigt sie,
    die Suchen ueberspringen sie selbst), [2] haeut, [4] name, [5] vonStufe, [6] bisStufe.
    [3] (1 = Weltdrop-Merker, nur im vollen Addon angezeigt) steht als 0, [7] (Karte, nur fuer dessen Fundortzeile) entfaellt:
    weder die Suchen noch der Betrachter lesen sie.
  - Eintrag bleibt, wenn bisStufe eine Zahl ist und drops oder haeut ein nichtleerer String ist.
Forever (npc[id] = { name, "item:prozent:drops:kills,..." }):
  - alle Eintraege mit Name und Ratenstring, unveraendert; ob sie gelten (Name passt, mindestens 20 Kills), entscheidet
    der Leser (Find.npcValue, Beute.lua)."""
import argparse
import os
import sys

from lupa import lua51

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QUELLE = r"C:\Spiele\World of Warcraft\_forever_\Interface\AddOns\TnnysMobLoot"
CHUNK = 1500

KOPF = """-- Auszug aus Tnny's Mob Loot 1.12.0-data20261216 (Tony Perez, GPL-3.0), nur fuer die Leder-, Stoff- und Gold-Suche und den Beute-Betrachter
-- von Sarevoc's PoleStar SoftGuider. Wird nur gebraucht, wenn Tnny's Mob Loot fehlt (siehe erste Zeile).
-- Quellen der Daten:
--   Klassik-Schaetzungen (Starter): CMaNGOS classic-db (https://github.com/cmangos/classic-db), GPL-3.0
--   Forever-Dropraten: Everloot contributors (everloot.app), CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/
-- Geaendert: nur die Felder, die die Suchen und der Betrachter lesen (ohne Weltdrop-Merker und Karte).
-- Erzeugt mit tools\\mobdaten.py, nicht von Hand aendern.
"""


def lua_str(b):
    s = b.decode("utf-8")
    out = []
    for ch in s:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ord(ch) < 32 or ord(ch) == 127:
            out.append("\\%03d" % ord(ch))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def lua_val(v):
    if v is None:
        return "nil"
    if isinstance(v, bytes):
        return lua_str(v)
    if isinstance(v, float) and v == int(v):
        return str(int(v))
    return repr(v)


def laden(pfad, name):
    L = lua51.LuaRuntime(encoding=None, unpack_returned_tuples=True)
    with open(pfad, "rb") as f:
        code = f.read()
    L.execute(code)
    t = L.globals()[name.encode()]
    npc = t[b"npc"]
    out = {}
    for k in npc:
        e = npc[k]
        out[int(k)] = [e[i] for i in range(1, 8)]
    return out



def starter_eintrag(e):
    e = list(e) + [None] * (7 - len(e))
    drops, haeut, name, lo, hi = e[0], e[1], e[3], e[4], e[5]
    if not isinstance(hi, (int, float)):
        return None
    d_ok = isinstance(drops, bytes) and drops != b""
    h_ok = isinstance(haeut, bytes) and haeut != b""
    if not (d_ok or h_ok):
        return None
    return [drops if isinstance(drops, bytes) else b"", haeut if isinstance(haeut, bytes) else b"", 0, name, lo, hi]


def schreibe(zeilen, tabelle, eintraege):
    ids = sorted(eintraege)
    for i in range(0, len(ids), CHUNK):
        zeilen.append("do local function f()")
        for k in ids[i:i + CHUNK]:
            zeilen.append("%s[%d]={%s}" % (tabelle, k, ",".join(lua_val(x) for x in eintraege[k])))
        zeilen.append("end f() end")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--quelle", default=QUELLE)
    ap.add_argument("--ziel", default=os.path.join(WURZEL, "MobData.lua"))
    a = ap.parse_args()
    starter = laden(os.path.join(a.quelle, "StarterData.lua"), "TnnysMobLoot_Starter")
    forever = laden(os.path.join(a.quelle, "ForeverData.lua"), "TnnysMobLoot_Forever")
    s_out = {}
    for k, e in starter.items():
        r = starter_eintrag(e)
        if r is not None:
            s_out[k] = r
    f_out = {}
    for k, fe in forever.items():
        if len(fe) >= 2 and isinstance(fe[0], bytes) and isinstance(fe[1], bytes):
            f_out[k] = [fe[0], fe[1]]
    z = ["if TnnysMobLoot_Starter then return end"]
    z.extend(KOPF.rstrip("\n").split("\n"))
    z.append("SarevocSoftGuider_MobData = { starter = { npc = {} }, forever = { npc = {} } }")
    z.append("local S = SarevocSoftGuider_MobData.starter.npc")
    schreibe(z, "S", s_out)
    z.append("local F = SarevocSoftGuider_MobData.forever.npc")
    schreibe(z, "F", f_out)
    text = "\n".join(z) + "\n"
    with open(a.ziel, "wb") as f:
        f.write(text.encode("utf-8"))
    print("Starter: %d von %d Eintraegen, Forever: %d von %d, %s: %d Bytes"
          % (len(s_out), len(starter), len(f_out), len(forever), a.ziel, len(text.encode("utf-8"))))


if __name__ == "__main__":
    sys.exit(main())

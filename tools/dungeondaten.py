"""Schreibt Dungeondaten.lua: was der Pfeil im Dungeon ueber die Dungeons wissen muss.

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\lua-test\\.venv\\Scripts\\python.exe -I -X utf8 tools\\dungeondaten.py --quelle <Ordner Data>

Die Quelle ist der Ordner Data des Addons Forever Dungeon Routes (https://github.com/Checkov23/ForeverDungeonRoutes,
GPL-3.0). Seine Dateien werden nur als Text gelesen, nie ausgefuehrt (luatabelle.py). Uebernommen werden Fakten: Orte
der Bosse, Orte der Questziele, Verlauf der Gaenge, Masse und Namen der Stockwerke, Raumnamen und Flugpunkte. Nicht
uebernommen werden Kartenbilder, Hinweistexte und die Kaesten der Raeume.

Die Quelle nennt Orte als Anteil der Karte (0 bis 1). Hier werden daraus Yards im Koordinatensystem der Instanz:
Nord waechst nach Norden, West nach Westen."""
import argparse
import os
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HIER)  # mit -I sucht Python nicht neben dem Skript
import luatabelle  # noqa: E402

WURZEL = os.path.dirname(HIER)
ZIEL = os.path.join(WURZEL, "Dungeondaten.lua")
BREITE = 116  # Zeichen je Zeile, ein Tabulator zaehlt vier
EIGENE_KARTE = 1000000  # ab hier zaehlt die Vorlage eigene Bilder; dafuer gibt es keine ueblichen Prozentangaben

KOPF = """\
-- Dungeondaten.lua (ab 1.48.0): was der Pfeil im Dungeon ueber die Dungeons wissen muss.
-- Automatisch erzeugt von tools/dungeondaten.py, nicht von Hand aendern.
--
-- Quelle: Forever Dungeon Routes von Checkov23 (https://github.com/Checkov23/ForeverDungeonRoutes, GPL-3.0). Die Orte
-- der Questziele stammen dort aus der Weltdatenbank CMaNGOS classic-db (GPL-3.0), Masse und Namen der Stockwerke,
-- Raumnamen und Flugpunkte aus Blizzards Tabellen. Hier umgerechnet und gerundet.
-- Ausgang: priv.Dungeondaten. Orte sind Yards im Koordinatensystem der Instanz, erst Nord, dann West.
--   NODES[Flugpunkt] = { Kontinent, Seite (1 Allianz, 2 Horde, 3 beide), Nord, West, Hoehe }
--   INSTANCES[Instanz] = { Dungeon, ... }: Fluegel derselben Instanz stehen nebeneinander
--   DUNGEONS[Dungeon] = { name, floors, bosses = { { Name, Stockwerk, Nord, West, selten }, ... }, quests }
--     quests[Quest] = { { Art, Anzahl, n, of, Gegenstand, Orte }, ... }: das n-te von "of" Zielen dieser Art,
--     Orte[Stockwerk] = { Nord, West, Nord, West, ... }
--   FLOORS[Stockwerk] = { name, map = { Nord von, West von, Nord bis, West bis }, ways = { { Nord, West, ... }, ... } }
--     map: Blizzards Karte aus dem heutigen WoW, auf ihr gelten die Prozentangaben; fehlt bei den neuen Dungeons
--     ways: Wege, nur bei mehreren Stockwerken
--   ROOMS[Instanz][Raumname] = Stockwerk: nur Namen, die es dort auf genau einem Stockwerk gibt
-- Grenze: Hoehen fehlen. In den neuen Dungeons von WoW Forever sind die Orte der Bosse ungefaehr, und Questziele ohne
-- bekannten Ort fehlen ganz.
-- Lizenz: GPLv3, siehe LICENSE; Hinweise zu den Quellen in THIRD-PARTY-NOTICES.md.

local _, priv = ...
if type(priv) ~= "table" then priv = {} end
"""

# Bosse und seltene Gegner, fuer die der Quelle der deutsche Name fehlt: So heissen sie im deutschen Spiel.
NAMEN = {
    "Azshir the Sleepless": "Azshir der Schlaflose",
    "Bannok Grimaxe": "Bannok Grimmaxt",
    "Blind Hunter": "Blinder Jäger",
    "Bruegal Ironknuckle": "Bruegal Eisenfaust",
    "Crystal Fang": "Kristallfangzahn",
    "Dark Iron Ambassador": "Botschafter der Dunkeleisenzwerge",
    "Deathsworn Captain": "Todeshöriger Captain",
    "Deviate Faerie Dragon": "Deviatfeendrache",
    "Dustwraith": "Karaburan",
    "Earthcaller Halmgar": "Erdenrufer Halmgar",
    "Fallen Champion": "Gestürzter Held",
    "Ghok Bashguud": "Ghok Haudrauf",
    "Goraluk Anvilcrack": "Goraluk Hammerbruch",
    "Ironspine": "Eisenrücken",
    "Jed Runewatcher": "Jed Runenblick",
    "Meshlok the Harvester": "Meshlok der Ernter",
    "Panzor the Invincible": "Panzor der Unbesiegbare",
    "Razorfen Spearhide": "Speerbalg von Razorfen",
    "Sandarr Dunereaver": "Sandarr der Wüstenräuber",
    "Scarlet Commander Mograine": "Scharlachroter Kommandant Mograine",
    "Sneed's Shredder": "Sneeds Schredder",
    "Solakar Flamewreath": "Solakar Feuerkrone",
    "Spirestone Battle Lord, Spirestone Lord Magus": "Kampflord der Felsspitzoger, Maguslord der Felsspitzoger",
    "Spirestone Butcher": "Metzger der Felsspitzoger",
    "Warder Stilgiss & Verek": "Wärter Stilgiss und Verek",
}


class Ebenen:
    """Rechnet Anteile der Karte in Yards um."""

    def __init__(self, tabelle):
        self.tabelle = tabelle

    def welt(self, ebene, u, v):
        e = self.tabelle[ebene]
        if "frame" in e:  # gegen Norden gedrehte Karte: u = a*nord + b*west + c, v = d*nord + e*west + f
            a, b, c, d, f, g = luatabelle.liste(e["frame"])
            teiler = a * f - b * d
            return ((u - c) * f - (v - g) * b) / teiler, ((v - g) * a - (u - c) * d) / teiler
        nord1, west1, nord2, west2 = luatabelle.liste(e["world"])
        return nord2 - v * (nord2 - nord1), west2 - u * (west2 - west1)

    def yards(self, ebene, flach):
        """Flache Liste u, v, u, v -> gerundete Yards Nord, West, doppelte Nachbarn weg."""
        aus = []
        for i in range(0, len(flach), 2):
            ort = [round(k) for k in self.welt(ebene, flach[i], flach[i + 1])]
            if aus[-2:] != ort:
                aus += ort
        return aus

    def name(self, ebene):
        return deutsch(self.tabelle[ebene])


def deutsch(eintrag):
    return eintrag.get("nameDE") or NAMEN.get(eintrag["name"], eintrag["name"])


def routen(eintrag):
    """Ein Dungeon hat eine Route oder eine Liste davon."""
    return [eintrag] if "stops" in eintrag else luatabelle.liste(eintrag)


def bosse(route, ebenen):
    """Alle Halte je einmal: englischer Name -> { Name, Stockwerk, Nord, West, selten }."""
    aus = {}
    for r in routen(route):
        for halt in luatabelle.liste(r["stops"]):
            ort = ebenen.yards(halt["floor"], [halt["x"], halt["y"]])
            aus.setdefault(halt["name"], (deutsch(halt), halt["floor"], *ort, halt["kind"] == "rare"))
    return aus


def gaenge(route, ebenen):
    """Stockwerk -> Linienzuege in Yards."""
    aus = {}
    for r in routen(route):
        for weg in luatabelle.liste(r["paths"]):
            linie = ebenen.yards(weg["floor"], luatabelle.liste(weg["pts"]))
            if len(linie) >= 4 and linie not in aus.setdefault(weg["floor"], []):
                aus[weg["floor"]].append(linie)
    return aus


def questziele(ziele, halte, ebenen):
    """Die Ziele einer Quest, deren Ort bekannt ist. Bosse stehen in der Quelle nur mit Namen."""
    aus = []
    for ziel in luatabelle.liste(ziele):
        orte = {e: ebenen.yards(e, luatabelle.liste(p)) for e, p in ziel.get("pts", {}).items()}
        for name in luatabelle.liste(ziel.get("stops", {})):
            _, ebene, nord, west, _ = halte[name]
            orte.setdefault(ebene, []).extend([nord, west])
        if orte:
            aus.append((ziel[1], ziel[2], ziel["n"], ziel["of"], ziel.get("id", 0), orte))
    return aus


def raeume(dungeons, tabelle):
    """Instanz -> { Raumname: Stockwerk } fuer Instanzen mit mehreren Stockwerken."""
    ebenen, namen = {}, {}
    for d in dungeons:
        ebenen.setdefault(d["instanceID"], set()).update(luatabelle.liste(d["floors"]))
        for raum in luatabelle.liste(tabelle.get(d["key"], {})):
            auf = {kasten[1] for kasten in luatabelle.liste(raum["boxes"])}
            namen.setdefault(d["instanceID"], {}).setdefault(deutsch(raum), set()).update(auf)
    aus = {i: {n: min(auf) for n, auf in je.items() if len(auf) == 1}
           for i, je in namen.items() if len(ebenen[i]) > 1}
    return {i: je for i, je in aus.items() if je}


# ---------------------------------------------------------------- Schreiben

def text(wert):
    return '"%s"' % wert.replace("\\", "\\\\").replace('"', '\\"')


def umbrechen(teile, einzug):
    """Teile mit Komma getrennt auf Zeilen mit diesem Einzug verteilt."""
    zeilen, jetzt = [], ""
    for teil in teile:
        if jetzt and einzug * 4 + len(jetzt) + len(teil) + 2 > BREITE:
            zeilen.append("\t" * einzug + jetzt.rstrip())
            jetzt = ""
        jetzt += teil + ", "
    return zeilen + ["\t" * einzug + jetzt.rstrip(", ") + ","]


def zahlenliste(zahlen, einzug, davor):
    """`davor { 1, 2, 3 },` in einer Zeile oder umbrochen."""
    kurz = "%s{ %s }," % (davor, ", ".join(map(str, zahlen)))
    if einzug * 4 + len(kurz) <= BREITE:
        return ["\t" * einzug + kurz]
    return ["\t" * einzug + davor + "{"] + umbrechen([str(z) for z in zahlen], einzug + 1) + ["\t" * einzug + "},"]


class Orte:
    """Gemeinsame Orte mehrerer Questziele stehen einmal in einer Liste und werden dort mit P[n] genannt."""

    def __init__(self):
        self.nummern = {}

    def verweis(self, orte):
        schluessel = tuple((e, tuple(p)) for e, p in sorted(orte.items()))
        return self.nummern.setdefault(schluessel, len(self.nummern) + 1)

    def zeilen(self):
        aus = ["local P = {"]
        for orte in self.nummern:  # in der Reihenfolge der Nummern, die Liste zaehlt also von selbst richtig
            aus.append("\t{")
            for ebene, zahlen in orte:
                aus += zahlenliste(zahlen, 2, "[%d] = " % ebene)
            aus.append("\t},")
        return aus + ["}", ""]


def dungeonzeilen(d, halte, quests, ebenen, orte):
    aus = ["\t\t%s = {" % d["key"],
           "\t\t\tname = %s, floors = { %s }," % (text(deutsch(d)), ", ".join(map(str, luatabelle.liste(d["floors"])))),
           "\t\t\tbosses = {"]
    for name, ebene, nord, west, selten in halte.values():
        aus.append("\t\t\t\t{ %s, %d, %d, %d%s }," % (text(name), ebene, nord, west, ", true" if selten else ""))
    aus += ["\t\t\t},", "\t\t\tquests = {"]
    for quest, ziele in sorted(quests.items()):
        bekannt = questziele(ziele, halte, ebenen)
        teile = ['{ "%s", %d, %d, %d, %d, P[%d] }' % (*z[:5], orte.verweis(z[5])) for z in bekannt]
        if len(teile) == 1:
            aus.append("\t\t\t\t[%d] = { %s }," % (quest, teile[0]))
        elif teile:
            aus += ["\t\t\t\t[%d] = {" % quest] + umbrechen(teile, 5) + ["\t\t\t\t},"]
    return aus + ["\t\t\t},", "\t\t},"]


def ebenenzeilen(nummer, ebenen, linien):
    kopf = "\t\t[%d] = { name = %s," % (nummer, text(ebenen.name(nummer)))
    if nummer < EIGENE_KARTE:
        kopf += " map = { %s }," % ", ".join("%g" % k for k in luatabelle.liste(ebenen.tabelle[nummer]["world"]))
    if not linien:
        return [kopf.rstrip(",") + " },"]
    aus = [kopf, "\t\t\tways = {"]
    for linie in linien:
        aus += zahlenliste(linie, 4, "")
    return aus + ["\t\t\t},", "\t\t},"]


def flugzeilen(tabelle):
    teile = ["[%d] = { %d, %d, %g, %g, %g }" % (n, *(round(k, 1) for k in luatabelle.liste(p)))
             for n, p in sorted(tabelle.items())]
    return umbrechen(teile, 2)


def inhalt(q):
    ebenen = Ebenen(q["ebenen"])
    orte, je_dungeon, linien, instanzen = Orte(), [], {}, {}
    for d in q["dungeons"]:
        route = q["routen"][d["key"]]
        halte = bosse(route, ebenen)
        je_dungeon += dungeonzeilen(d, halte, q["quests"].get(d["key"], {}), ebenen, orte)
        linien.update(gaenge(route, ebenen))
        instanzen.setdefault(d["instanceID"], []).append(d)
    aus = [KOPF] + orte.zeilen() + ["priv.Dungeondaten = {", "\tNODES = {"] + flugzeilen(q["flug"]) + ["\t},"]
    aus.append("\tINSTANCES = {")
    aus += umbrechen(["[%d] = { %s }" % (i, ", ".join(text(d["key"]) for d in ds))
                      for i, ds in sorted(instanzen.items())], 2)
    aus += ["\t},", "\tDUNGEONS = {"] + je_dungeon + ["\t},", "\tFLOORS = {"]
    for ds in instanzen.values():
        alle = [e for d in ds for e in luatabelle.liste(d["floors"])]
        for e in alle:
            aus += ebenenzeilen(e, ebenen, linien.get(e) if len(alle) > 1 else None)
    aus += ["\t},", "\tROOMS = {"]
    for instanz, namen in sorted(raeume(q["dungeons"], q["raeume"]).items()):
        aus += ["\t\t[%d] = {" % instanz]
        aus += umbrechen(["[%s] = %d" % (text(n), e) for n, e in sorted(namen.items())], 3) + ["\t\t},"]
    return "\n".join(aus + ["\t},", "}", ""])


def lies(ordner):
    def datei(name):
        return luatabelle.lies(os.path.join(ordner, name + ".lua"))["DR"]
    bilder = datei("Pictures")
    return {
        "dungeons": luatabelle.liste(datei("Dungeons")["Dungeons"]),
        "ebenen": {**datei("Floors")["Floors"], **bilder["Floors"]},
        "raeume": {**datei("Rooms")["Rooms"], **bilder["Rooms"]},
        "routen": datei("DefaultRoutes")["DefaultRoutes"],
        "quests": datei("Quests")["QuestData"],
        "flug": datei("TaxiNodes")["TaxiNodes"],
    }


def main():
    fragen = argparse.ArgumentParser(description="Dungeondaten.lua aus Forever Dungeon Routes erzeugen")
    fragen.add_argument("--quelle", required=True, help="Ordner Data des Addons Forever Dungeon Routes")
    fragen.add_argument("--ziel", default=ZIEL)
    wahl = fragen.parse_args()
    aus = inhalt(lies(wahl.quelle))
    with open(wahl.ziel, "w", encoding="utf-8", newline="\n") as datei:
        datei.write(aus)
    print("%s: %d Zeilen, %d Bytes" % (wahl.ziel, aus.count("\n"), len(aus.encode("utf-8"))))


if __name__ == "__main__":
    main()

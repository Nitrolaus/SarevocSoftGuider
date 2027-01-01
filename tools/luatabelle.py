"""Liest Tabellen aus Lua-Dateien, ohne etwas auszufuehren.

Zweck: Fremde Datendateien sind nicht vertrauenswuerdiger Code. Dieses Modul liest sie als Text und baut daraus
Python-Werte. Verstanden wird nur, was Daten brauchen: Zuweisungen (`A.B = { ... }`, `A.B[3] = { ... }`,
`local P = { ... }`), Verweise auf schon Gelesenes (`P[3]`, `A.B.name[5]`), `x or y` und `local _, A = ...`. Alles
andere, etwa Funktionen oder Rechnungen, ist ein Fehler und bricht ab.

Ergebnis: ein dict je Datei. Eine Lua-Tabelle wird zum dict, ihre namenlosen Eintraege bekommen die Schluessel 1, 2, 3.
Dieselbe Tabelle hinter zwei Verweisen bleibt dasselbe dict.
"""
import re

ZEICHEN = re.compile(r"""
    (?P<leer>\s+|--\[\[.*?\]\]|--[^\n]*)
  | (?P<text>"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')
  | (?P<zahl>-?0[xX][0-9a-fA-F]+|-?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)
  | (?P<name>[A-Za-z_]\w*)
  | (?P<zeichen>\.\.\.|[{}\[\]=,;.])
""", re.S | re.X)
FLUCHT = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "'": "'", "\\": "\\", "\n": "\n"}
FEST = {"true": True, "false": False, "nil": None}


class LuaFehler(ValueError):
    """Die Datei enthaelt etwas, das keine reine Datentabelle ist."""


def _text(roh):
    def einer(m):
        if m.group(1):
            return chr(int(m.group(1)))
        if m.group(2) not in FLUCHT:
            raise LuaFehler(f"unbekannte Flucht \\{m.group(2)}")
        return FLUCHT[m.group(2)]
    return re.sub(r"\\(?:(\d{1,3})|(.))", einer, roh[1:-1], flags=re.S)


def _zahl(roh):
    if "x" in roh.lower():
        return int(roh, 16)
    return float(roh) if re.search(r"[.eE]", roh) else int(roh)


def _zerlege(quelle):
    ort, teile = 0, []
    while ort < len(quelle):
        m = ZEICHEN.match(quelle, ort)
        if not m:
            zeile = quelle.count("\n", 0, ort) + 1
            raise LuaFehler(f"Zeile {zeile}: {quelle[ort:ort + 30]!r} gehoert nicht in eine Datentabelle")
        if m.lastgroup != "leer":
            teile.append((m.lastgroup, m.group(), ort))
        ort = m.end()
    teile.append(("ende", "", ort))
    return teile


class _Leser:
    def __init__(self, quelle):
        self.quelle, self.teile, self.i, self.werte = quelle, _zerlege(quelle), 0, {}

    def fehler(self, erwartet):
        _, wert, ort = self.teile[self.i]
        zeile = self.quelle.count("\n", 0, ort) + 1
        raise LuaFehler(f"Zeile {zeile}: {erwartet} erwartet, {wert!r} gefunden")

    def ist(self, *werte):
        return self.teile[self.i][0] in ("zeichen", "name") and self.teile[self.i][1] in werte

    def nimm(self, *werte):
        if not self.ist(*werte):
            return False
        self.i += 1
        return True

    def muss(self, wert):
        if not self.nimm(wert):
            self.fehler(repr(wert))

    def name(self):
        art, wert, _ = self.teile[self.i]
        if art != "name":
            self.fehler("ein Name")
        self.i += 1
        return wert

    def pfad(self):
        """Name samt .feld und [schluessel] -> Liste der Schluessel."""
        weg = [self.name()]
        while self.ist(".", "["):
            if self.nimm("."):
                weg.append(self.name())
            else:
                self.muss("[")
                weg.append(self.wert())
                self.muss("]")
        return weg

    def hole(self, weg):
        ort = self.werte
        for schritt in weg:
            if not isinstance(ort, dict) or schritt not in ort:
                return None
            ort = ort[schritt]
        return ort

    def setze(self, weg, wert):
        ort = self.werte
        for schritt in weg[:-1]:
            ort = ort.setdefault(schritt, {})
            if not isinstance(ort, dict):
                self.fehler("eine Tabelle links vom Gleichheitszeichen")
        ort[weg[-1]] = wert

    def wert(self):
        ergebnis = self.einzelwert()
        while self.nimm("or"):
            ersatz = self.einzelwert()
            if ergebnis is None or ergebnis is False:
                ergebnis = ersatz
        return ergebnis

    def einzelwert(self):
        art, roh, _ = self.teile[self.i]
        if art == "text":
            self.i += 1
            return _text(roh)
        if art == "zahl":
            self.i += 1
            return _zahl(roh)
        if roh in FEST and art == "name":
            self.i += 1
            return FEST[roh]
        if art == "name":
            return self.hole(self.pfad())
        if self.ist("{"):
            return self.tabelle()
        return self.fehler("ein Wert")

    def tabelle(self):
        self.muss("{")
        aus, naechste = {}, 1
        while not self.nimm("}"):
            benannt = self.teile[self.i][0] == "name" and self.teile[self.i + 1][1] == "="
            if self.ist("["):
                self.muss("[")
                schluessel = self.wert()
                self.muss("]")
                self.muss("=")
            elif benannt:
                schluessel = self.name()
                self.muss("=")
            else:
                schluessel, naechste = naechste, naechste + 1
            aus[schluessel] = self.wert()
            if not self.nimm(",", ";") and not self.ist("}"):
                self.fehler("',' oder '}'")
        return aus

    def anweisung(self):
        lokal = self.nimm("local")
        ziele = [self.pfad()]
        while self.nimm(","):
            ziele.append(self.pfad())
        self.muss("=")
        if self.nimm("..."):  # local _, DR = ...: der private Behaelter des Addons
            for ziel in ziele:
                self.setze(ziel, {})
            return
        if len(ziele) > 1 or (lokal and len(ziele[0]) > 1):
            self.fehler("eine einfache Zuweisung")
        self.setze(ziele[0], self.wert())

    def alles(self):
        while self.teile[self.i][0] != "ende":
            if not self.nimm(";"):
                self.anweisung()
        return self.werte


def lies_text(quelle):
    return _Leser(quelle).alles()


def lies(pfad):
    with open(pfad, encoding="utf-8-sig") as datei:
        quelle = datei.read()
    try:
        return lies_text(quelle)
    except LuaFehler as fehler:
        raise LuaFehler(f"{pfad}: {fehler}") from None


def liste(tabelle):
    """Die namenlosen Eintraege 1..n einer Tabelle als Liste."""
    aus = []
    while len(aus) + 1 in tabelle:
        aus.append(tabelle[len(aus) + 1])
    return aus

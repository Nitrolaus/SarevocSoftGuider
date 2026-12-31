"""Zeichnet Bilder.tga: die 32 Bilder der Textknoepfe am Chatfenster (Texte.lua).

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\office\\.venv\\Scripts\\python.exe -I -X utf8 tools\\bilder.py [--ansicht <Datei.png>]

Alles hier ist selbst gezeichnet, aus Kreisen, Linien und Kurven; nichts stammt aus einer Schrift oder einer fremden Datei.
Das Blatt ist 512 x 256 gross, 8 Bilder nebeneinander, 4 Reihen, jedes 48 x 48 (die uebrige Flaeche bleibt leer). Die Reihenfolge
in BILDER ist die Nummer, die Texte.lua speichert: Neue Bilder kommen hinten an, umsortiert wird nie.
--ansicht schreibt dazu eine vergroesserte Ansicht mit Namen."""
import argparse
import math
import os

from PIL import Image, ImageDraw

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(WURZEL, "Bilder.tga")
ZELLE, SPALTEN, BLATT = 48, 8, (512, 256)
FEIN = 12                  # Ueberabtastung
E = 64.0                   # Zeichenmass: jedes Bild ist 64 Einheiten breit und hoch
FELD = (ZELLE - 2) * FEIN  # das Zeichenfeld; aussen bleibt in der Zelle ein Pixel frei, sonst schiene das Nachbarbild durch
LUFT = 3 * FEIN            # Platz um das Zeichenfeld fuer das, was darueber hinausragt
K = FELD / E               # Pixel je Einheit beim Zeichnen
RAND = (30, 18, 24)        # dunkler Rand um jede Form
STRICH = (66, 32, 22)      # Augen, Muender und Linien in Gesichtern

HAUT = ((255, 218, 166), (236, 156, 96))
GELB = ((255, 232, 104), (245, 160, 28))
GOLD = ((255, 236, 128), (222, 142, 24))
ROT = ((255, 116, 96), (198, 26, 36))
GRUEN = ((170, 250, 130), (30, 158, 62))
BLAU = ((140, 218, 255), (28, 98, 224))
STAHL = ((246, 250, 255), (150, 168, 196))
WEISS = ((255, 255, 255), (204, 222, 244))


# ---------------------------------------------------------------- Formen: Listen von Punkten in Einheiten

def dreh(p, grad, x=32, y=32):
    s, c = math.sin(math.radians(grad)), math.cos(math.radians(grad))
    return [(x + (a - x) * c - (b - y) * s, y + (a - x) * s + (b - y) * c) for a, b in p]


def lege(p, dx=0, dy=0, mal=1.0, x=32, y=32):
    return [(x + (a - x) * mal + dx, y + (b - y) * mal + dy) for a, b in p]


def bogen(cx, cy, r, von, bis, ry=None, n=40):
    """Punkte auf einem Bogen; 0 Grad ist rechts, 90 unten."""
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(von + (bis - von) * i / n)),
             cy + ry * math.sin(math.radians(von + (bis - von) * i / n))) for i in range(n + 1)]


def oval(cx, cy, rx, ry=None, grad=0):
    return dreh(bogen(cx, cy, rx, 0, 360, ry, 72), grad, cx, cy)


def kasten(x0, y0, x1, y1, r):
    return (bogen(x1 - r, y0 + r, r, -90, 0, n=10) + bogen(x1 - r, y1 - r, r, 0, 90, n=10)
            + bogen(x0 + r, y1 - r, r, 90, 180, n=10) + bogen(x0 + r, y0 + r, r, 180, 270, n=10))


def kapsel(x0, y0, x1, y1, r):
    w = math.degrees(math.atan2(y1 - y0, x1 - x0))
    return bogen(x1, y1, r, w - 90, w + 90, n=16) + bogen(x0, y0, r, w + 90, w + 270, n=16)


def strich(punkte, dicke):
    """Dicke Linie mit runden Enden, als Liste von Flaechen."""
    return [kapsel(a[0], a[1], b[0], b[1], dicke / 2) for a, b in zip(punkte, punkte[1:])]


def kurve(a, b, c, d, n=28):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append(tuple(u ** 3 * a[k] + 3 * u * u * t * b[k] + 3 * u * t * t * c[k] + t ** 3 * d[k] for k in (0, 1)))
    return out


def zacken(cx, cy, aussen, innen, n=5, grad=-90):
    return [(cx + (aussen if i % 2 == 0 else innen) * math.cos(math.radians(grad + 180 * i / n)),
             cy + (aussen if i % 2 == 0 else innen) * math.sin(math.radians(grad + 180 * i / n))) for i in range(2 * n)]


def herz(cx, cy, mal):
    out = []
    for i in range(73):
        t = math.radians(i * 5)
        out.append((cx + mal * 16 * math.sin(t) ** 3,
                    cy - mal * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) - 2 * mal))
    return out


def tropfen(cx, cy, r, grad=0):
    """Runder Tropfen mit der Spitze nach oben, cy = Mitte des Bauchs."""
    p = kurve((cx, cy - 2.05 * r), (cx + 0.3 * r, cy - 1.35 * r), (cx + r, cy - 0.75 * r), (cx + r, cy))
    p += bogen(cx, cy, r, 0, 180) + kurve((cx - r, cy), (cx - r, cy - 0.75 * r), (cx - 0.3 * r, cy - 1.35 * r), (cx, cy - 2.05 * r))
    return dreh(p, grad, cx, cy)


def hand(mal=1.0, grad=0, dx=0, dy=0):
    """Offene Hand von vorn: Handflaeche, vier Finger, Daumen links."""
    teile = [kasten(19, 31, 45, 57, 9), kapsel(23.4, 37, 17.6, 17.5, 4.5), kapsel(29.6, 34, 27.6, 10.5, 4.7),
             kapsel(36.4, 34, 38.4, 11, 4.7), kapsel(41.8, 37, 47.6, 18.5, 4.3), kapsel(23, 50, 9, 37.5, 4.8)]
    return [lege(dreh(t, grad, 32, 38), dx, dy, mal, 32, 38) for t in teile]


# ---------------------------------------------------------------- Malen

class Bild:
    def __init__(self):
        n = FELD + 2 * LUFT
        self.n, self.im = n, Image.new("RGBA", (n, n), (0, 0, 0, 0))

    def maske(self, flaechen, plus=0.0):
        m = Image.new("L", (self.n, self.n), 0)
        d = ImageDraw.Draw(m)
        for f in flaechen:
            p = [(LUFT + x * K, LUFT + y * K) for x, y in f]
            d.polygon(p, fill=255)
            if plus:
                r = plus * K
                d.line(p + p[:1], fill=255, width=int(round(2 * r)))
                for x, y in p:
                    d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        return m

    def form(self, flaechen, farben, rand=2.7, deckt=1.0, innen=None, weg=None):
        """Malt die Flaechen als eine Form mit Verlauf (oben, unten) und dunklem Rand. innen: nur dort; weg: dort nicht."""
        oben, unten = farben if isinstance(farben[0], tuple) else (farben, farben)
        if rand:
            self.decke(self.maske(flaechen, rand), RAND, RAND, (0, self.n), 1.0)
        m = self.maske(flaechen)
        if innen:
            m = Image.composite(m, Image.new("L", m.size, 0), self.maske(innen))
        if weg:
            m = Image.composite(Image.new("L", m.size, 0), m, self.maske(weg))
        ys = [LUFT + y * K for f in flaechen for _, y in f]
        self.decke(m, oben, unten, (min(ys), max(ys)), deckt)

    def decke(self, maske, oben, unten, spanne, deckt):
        y0, y1 = spanne
        saeule = Image.new("RGB", (1, self.n))
        for y in range(self.n):
            t = min(1.0, max(0.0, (y - y0) / max(1.0, y1 - y0)))
            saeule.putpixel((0, y), tuple(int(round(a + (b - a) * t)) for a, b in zip(oben, unten)))
        lage = saeule.resize((self.n, self.n)).convert("RGBA")
        lage.putalpha(maske if deckt >= 1 else maske.point(lambda a: int(a * deckt)))
        self.im.alpha_composite(lage)

    def linie(self, punkte, dicke, farbe=STRICH, rand=0, **mehr):
        self.form(strich(punkte, dicke), farbe, rand, **mehr)

    def glanz(self, *flaechen, deckt=0.5):
        self.form(list(flaechen), (255, 255, 255), 0, deckt)

    def fertig(self, kante=ZELLE - 2):
        """Das Zeichenfeld, verkleinert auf kante Pixel. Ragt die Zeichnung hinaus, rueckt es mit; ist sie zu gross,
        waechst es."""
        l, o, r, u = self.im.getchannel("A").getbbox()
        s = max(FELD, r - l, u - o)
        x, y = min(max(LUFT, r - s), l), min(max(LUFT, u - s), o)
        return self.im.crop((x, y, x + s, y + s)).resize((kante, kante), Image.LANCZOS)


def gesicht(b, farben=GELB, cx=32, cy=32, r=27):
    b.form([oval(cx, cy, r)], farben)
    b.glanz(oval(cx - 10, cy - 18, 8.5, 4, -28), deckt=0.55)


def augen(b, y=25, dx=9.5, rx=3.9, ry=5.6, cx=32):
    for x in (cx - dx, cx + dx):
        b.form([oval(x, y, rx, ry)], STRICH, 0)
        b.glanz(oval(x - 1.1, y - 2, 1.3), deckt=0.9)


# ---------------------------------------------------------------- Die Bilder

def laecheln(b):
    gesicht(b)
    augen(b)
    b.linie(bogen(32, 31, 15, 20, 160), 4.8)


def lachen(b):
    gesicht(b)
    for x in (21, 43):
        b.linie([(x - 6.5, 27), (x, 20.5), (x + 6.5, 27)], 4.4)
    mund = bogen(32, 33, 16.5, 0, 180, 16)
    b.form([mund], ((130, 20, 34), (90, 8, 22)), 2.0)
    b.form([oval(32, 48, 9, 6)], (255, 128, 140), 0, innen=[mund])
    b.form([[(15, 32), (49, 32), (49, 38), (15, 38)]], (255, 255, 255), 0, innen=[mund])
    for x, g in ((7.5, 24), (56.5, -24)):
        b.form([tropfen(x, 40, 5.2, g)], BLAU, 2.0)


def zwinkern(b):
    gesicht(b)
    b.form([oval(22.5, 25, 3.9, 5.6)], STRICH, 0)
    b.glanz(oval(21.4, 23, 1.3), deckt=0.9)
    b.linie(bogen(42, 28.5, 6.6, 200, 340), 4.4)
    b.form([kapsel(38, 44, 40.5, 51, 5)], ((255, 150, 160), (226, 74, 96)), 2.0)
    b.linie(bogen(32, 30, 15.5, 18, 160), 4.8)


def kuss(b):
    gesicht(b)
    for x in (21, 43):
        b.linie(bogen(x, 28, 6.4, 200, 340), 4.4)
    b.linie(bogen(28, 39, 4, -100, 80) + bogen(28, 47, 4, -80, 100), 4.0)
    b.form([herz(48, 45, 0.78)], ROT, 2.4)


def weinen(b):
    gesicht(b)
    voll = [oval(32, 32, 27)]
    for x in (21.5, 42.5):
        b.form([[(x - 4.6, 27), (x + 4.6, 27), (x + 4.6, 62), (x - 4.6, 62)]], BLAU, 0, innen=voll)
        b.linie(bogen(x, 23, 6.4, 20, 160), 4.4)
    b.linie([(13, 18), (24, 13.5)], 3.8)
    b.linie([(51, 18), (40, 13.5)], 3.8)
    b.form([oval(32, 45, 6.6, 6.2)], ((120, 18, 32), (80, 8, 20)), 1.6)


def wuetend(b):
    gesicht(b, ((255, 128, 84), (204, 30, 30)))
    dunkel = (62, 10, 16)
    for x in (22.5, 41.5):
        b.form([oval(x, 31, 3.9, 5)], dunkel, 0)
    b.linie([(13, 18.5), (27.5, 26.5)], 5.4, dunkel)
    b.linie([(51, 18.5), (36.5, 26.5)], 5.4, dunkel)
    b.linie(bogen(32, 54, 11.5, 212, 328), 4.8, dunkel)


def staunen(b):
    gesicht(b)
    for x in (21.5, 42.5):
        b.form([oval(x, 26, 7, 8)], (255, 255, 255), 1.8)
        b.form([oval(x, 26.5, 3.2, 3.9)], STRICH, 0)
    b.linie(bogen(21, 22, 10, 232, 308), 3.2)
    b.linie(bogen(43, 22, 10, 232, 308), 3.2)
    b.form([oval(32, 47, 6.2, 7.4)], ((130, 20, 34), (90, 8, 22)), 1.6)


def schlafen(b):
    gesicht(b, ((200, 220, 255), (96, 132, 214)), 27, 37, 23.5)
    nacht = (28, 34, 84)
    for x in (18, 36):
        b.linie(bogen(x, 33, 5.8, 20, 160), 4.0, nacht)
    b.form([oval(27.5, 47, 4.4, 3.8)], nacht, 0)
    b.linie([(43, 6), (57, 6), (43, 22), (57.5, 22)], 5.2, ((255, 255, 255), (170, 214, 255)), 2.4)


def winken(b):
    hell = ((255, 255, 255), (150, 214, 255))
    b.linie(bogen(33, 38, 30, 196, 226), 3.8, hell, 2.0)
    b.linie(bogen(33, 38, 30, 318, 346), 3.8, hell, 2.0)
    h = hand(0.88, 12, 1, 3)
    b.form(h, HAUT)
    b.linie(dreh(bogen(31, 52, 9, 215, 290), 12, 32, 38), 2.0, (196, 112, 66))


def daumen(b):
    b.form([kasten(5, 34, 18, 58, 3)], ((116, 172, 255), (36, 84, 204)))
    b.form([kasten(18, 31, 55, 57, 7), kapsel(28, 36, 35.5, 12.5, 6.4), [(20, 34), (30, 26), (40, 34)]], HAUT)
    for y in (37.6, 44, 50.4):
        b.linie([(41, y), (54, y)], 2.2, (150, 78, 46))


def klatschen(b):
    hell = ((255, 250, 190), (255, 206, 70))
    for p in ([(10, 22), (15, 28)], [(20, 9), (22.5, 17)], [(33, 5), (33, 12)]):
        b.linie(p, 3.8, hell, 2.0)
    b.form(hand(0.72, 32, 10, 0), ((246, 196, 140), (214, 132, 78)))
    b.form(hand(0.76, 32, -4, 7), HAUT)


def danke(b):
    b.form([herz(32, 31, 1.68)], ((255, 120, 130), (206, 18, 48)))
    b.glanz(oval(18.5, 19, 6.5, 4.2, -38), deckt=0.6)


def note(b):
    b.form([oval(16.5, 49, 9.4, 7.4, -18), oval(45.5, 43, 9.4, 7.4, -18), [(20.8, 15), (25.8, 14), (25.8, 48), (20.8, 48)],
            [(49.8, 9), (54.8, 8), (54.8, 42), (49.8, 42)], [(20.8, 15), (54.8, 7), (54.8, 17.5), (20.8, 25.5)]],
           ((226, 160, 255), (124, 44, 216)))
    b.glanz(oval(13, 46.5, 3.6, 2, -18), oval(42, 40.5, 3.6, 2, -18), deckt=0.55)


def jubel(b):
    b.linie(kurve((33, 30), (31, 16), (47, 22), (43, 6)), 4.0, ((255, 150, 210), (230, 60, 150)), 1.9)
    b.linie(kurve((39, 38), (47, 30), (49, 46), (60, 36)), 4.0, ((150, 240, 255), (40, 150, 236)), 1.9)
    kegel = [(5, 59), (20, 26), (38, 44)]
    b.form([kegel], GOLD)
    b.form([[(12, 39), (17, 30), (34, 47), (25, 52)], ], ((255, 110, 90), (206, 36, 40)), 0, innen=[kegel])
    b.form([oval(29.5, 34.5, 13, 5.2, 45)], ((140, 60, 20), (90, 34, 14)), 2.2)
    for x, y, r, c in ((22, 11, 3.8, ROT), (57, 17, 4.2, GOLD), (54, 53, 3.8, GRUEN), (33, 15, 2.6, BLAU), (50, 27, 3.0, GRUEN)):
        b.form([oval(x, y, r)], c, 1.8)


def zauberhut(b):
    farben = ((132, 124, 255), (58, 40, 176))
    b.form([oval(32, 51, 28.5, 8.6)], farben)
    kegel = kurve((13, 50), (24, 38), (22, 14), (45, 5)) + kurve((45, 5), (39, 16), (43, 34), (51, 50)) + bogen(32, 50, 19, 0, 180, 5)
    b.form([kegel], farben)
    b.form([[(8, 40), (56, 40), (56, 47.5), (8, 47.5)]], GOLD, 0, innen=[kegel])
    b.form([zacken(32, 27.5, 8, 3.7)], GOLD, 1.6)


def pfeil(b):
    b.form([[(5, 23), (30, 23), (30, 9), (59, 32), (30, 55), (30, 41), (5, 41)]], GRUEN)
    b.glanz(kapsel(9, 27, 32, 27, 1.7), deckt=0.55)


def blase(b):
    b.form([kasten(5, 7, 59, 45, 13), [(15, 40), (13, 59), (33, 43)]], WEISS)
    for x in (19, 32, 45):
        b.form([oval(x, 26, 4.5)], (62, 104, 190), 0)


def frage(b):
    b.form(strich(bogen(32, 21, 13, 172, 400) + [(33, 35), (32, 41)], 10.5) + [oval(32, 55, 6)], BLAU)


def ausruf(b):
    b.form([oval(32, 12.5, 8), oval(32, 38, 4.6), [(24, 13), (40, 13), (36.6, 38), (27.4, 38)], oval(32, 54, 6.4)], ROT)
    b.glanz(oval(29, 14, 2.2, 5), deckt=0.55)


def haken(b):
    b.form(strich([(9, 34), (25, 50), (55, 14)], 12), GRUEN)


def kreuz(b):
    b.form(strich([(13, 13), (51, 51)], 12.5) + strich([(51, 13), (13, 51)], 12.5), ROT)


def uhr(b):
    b.form([oval(32, 32, 27)], ((150, 196, 246), (48, 88, 170)))
    b.form([oval(32, 32, 20)], ((255, 255, 255), (220, 230, 242)), 1.6)
    for g in range(0, 360, 90):
        b.linie(dreh([(32, 15.5), (32, 18.5)], g), 2.6, (70, 90, 130))
    b.linie([(32, 20.5), (32, 32), (41, 37.5)], 4.6, (40, 44, 70))


def krug(b):
    b.linie(bogen(43, 39, 11.5, -80, 80), 6.4, ((250, 214, 120), (190, 118, 36)))
    b.form([kasten(10, 20, 44, 59, 5)], ((255, 206, 76), (214, 116, 18)))
    for x in (18, 27, 36):
        b.glanz(kapsel(x, 34, x, 52, 2.1), deckt=0.45)
    b.form([kasten(8, 15, 46, 26, 5), oval(16, 15, 8), oval(28, 11.5, 9), oval(39, 15.5, 7.5)], ((255, 255, 255), (232, 226, 210)))


def stern(b):
    b.form([zacken(32, 34.5, 29.5, 13.6)], ((255, 240, 130), (246, 158, 18)))
    b.glanz([(32, 13), (35, 25), (30, 27)], deckt=0.55)


def schwert(b, grad):
    def d(p):
        return dreh(p, grad, 32, 33)
    b.form([d([(27.6, 45), (27.6, 7), (32, -3), (36.4, 7), (36.4, 45)])], STAHL, 2.3)
    b.linie(d([(32, 6), (32, 41)]), 1.8, (140, 156, 184))
    b.form([d(kapsel(32, 49, 32, 58, 3))], ((176, 108, 60), (110, 58, 30)), 2.0)
    b.form([d(kapsel(22.5, 45, 41.5, 45, 3.2)), d(oval(32, 61.5, 4))], GOLD, 2.0)


def schwerter(b):
    schwert(b, 44)
    schwert(b, -44)


def schild(b):
    def form(mal):
        p = kurve((32, 5), (41, 11), (50, 11.5), (57, 10)) + kurve((57, 10), (58, 36), (47, 52), (32, 60))
        p += kurve((32, 60), (17, 52), (6, 36), (7, 10)) + kurve((7, 10), (14, 11.5), (23, 11), (32, 5))
        return lege(p, 0, 0, mal, 32, 31)
    b.form([form(1.0)], GOLD)
    innen = form(0.74)
    b.form([innen], ((110, 170, 255), (28, 70, 196)), 1.6)
    b.form([[(32, 0), (64, 0), (64, 64), (32, 64)]], (255, 255, 255), 0, 0.26, innen=[innen])
    b.form([zacken(32, 30, 9.5, 4.4)], GOLD, 1.6)


def heilung(b):
    b.form([kasten(22, 5, 42, 59, 5), kasten(5, 22, 59, 42, 5)], ((186, 255, 160), (22, 164, 74)))
    b.glanz(kapsel(27, 11, 27, 24, 2), kapsel(11, 27, 22, 27, 2), deckt=0.6)


def mana(b):
    b.form([tropfen(32, 40.5, 19)], ((160, 228, 255), (18, 78, 222)))
    b.glanz(oval(23.5, 43, 3.8, 8.4, 14), deckt=0.6)


def schaedel(b):
    b.form([oval(32, 27, 25, 22.5), kasten(19.5, 38, 44.5, 59, 5)], ((255, 252, 240), (204, 194, 170)))
    dunkel = (44, 26, 34)
    for x in (21.5, 42.5):
        b.form([oval(x, 29, 7.2, 8)], dunkel, 0)
    b.form([[(32, 36.5), (27.6, 43.5), (36.4, 43.5)]], dunkel, 0)
    for x in (26.5, 32, 37.5):
        b.linie([(x, 50.5), (x, 58)], 2.4, dunkel)


def muenze(b):
    b.form([oval(42, 21, 17.5)], GOLD)
    b.linie(bogen(42, 21, 11.6, 0, 360), 2.2, (196, 120, 20))
    b.form([oval(24, 39, 21)], GOLD)
    b.linie(bogen(24, 39, 14.6, 0, 360), 2.4, (196, 120, 20))
    b.form([zacken(24, 39.5, 9.5, 4.4)], (196, 120, 20), 0)
    b.glanz(oval(14, 27, 5, 2.6, -40), deckt=0.7)


def brot(b):
    b.form([kasten(4, 21, 60, 52, 14), oval(18, 25, 12, 9), oval(32, 22, 13, 9), oval(46, 25, 12, 9)], ((246, 188, 106), (176, 96, 38)))
    for x in (17, 31, 45):
        b.linie([(x - 3, 23), (x + 4, 35)], 5, (255, 230, 172))


def portal(b):
    b.form([oval(32, 32, 24, 29.5)], ((176, 246, 255), (36, 112, 232)))
    b.form([oval(32, 32, 16.5, 22.5)], ((104, 60, 196), (30, 12, 84)), 1.6)
    dreher = [(32 + (1.5 + i * 0.235) * math.cos(math.radians(i * 13)), 32 + (1.5 + i * 0.235) * 1.35 * math.sin(math.radians(i * 13)))
              for i in range(52)]
    b.linie(dreher, 3.6, (170, 240, 255), innen=[oval(32, 32, 16.5, 22.5)])


# Nummer im Blatt = Platz in dieser Liste (1 bis 32), so wie sie Texte.lua speichert.
BILDER = [
    ("Lächeln", laecheln), ("Lachen", lachen), ("Zwinkern", zwinkern), ("Kuss", kuss),
    ("Weinen", weinen), ("Wütend", wuetend), ("Staunen", staunen), ("Schlafen", schlafen),
    ("Winken", winken), ("Daumen hoch", daumen), ("Klatschen", klatschen), ("Herz", danke),
    ("Musik", note), ("Jubel", jubel), ("Zauberhut", zauberhut), ("Pfeil", pfeil),
    ("Sprechblase", blase), ("Frage", frage), ("Ausruf", ausruf), ("Haken", haken),
    ("Kreuz", kreuz), ("Uhr", uhr), ("Krug", krug), ("Stern", stern),
    ("Schwerter", schwerter), ("Schild", schild), ("Heilung", heilung), ("Mana", mana),
    ("Totenkopf", schaedel), ("Münzen", muenze), ("Brot", brot), ("Portal", portal),
]


def blatt():
    out = Image.new("RGBA", BLATT, (0, 0, 0, 0))
    for i, (_, male) in enumerate(BILDER):
        b = Bild()
        male(b)
        out.paste(b.fertig(), (i % SPALTEN * ZELLE + 1, i // SPALTEN * ZELLE + 1))
    return out


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--ansicht")
    a = p.parse_args()
    bild = blatt()
    alt = open(ZIEL, "rb").read() if os.path.exists(ZIEL) else None
    bild.save(ZIEL, format="TGA", compression="tga_rle", orientation=1)
    neu = open(ZIEL, "rb").read()
    print("%d Bilder, %d Bytes%s" % (len(BILDER), len(neu), " (unveraendert)" if neu == alt else ""))
    if a.ansicht:
        bild.crop((0, 0, SPALTEN * ZELLE, 4 * ZELLE)).save(a.ansicht)


if __name__ == "__main__":
    main()

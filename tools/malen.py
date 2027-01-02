"""Zeichengrundlagen der Bilder des SoftGuiders: Farben, Formen und die Klasse Bild, die sie malt.

Gebraucht von bilder.py, griffbild.py und rufbild.py. Alles ist selbst gezeichnet, aus Kreisen, Linien und Kurven;
nichts stammt aus einer Schrift oder einer fremden Datei. Jedes Bild ist 64 Einheiten breit und hoch (E), wird in
zwoelffacher Groesse gemalt und dann verkleinert."""
import math
import os

from PIL import Image, ImageDraw

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZELLE = 48                 # Kante eines Felds auf dem Blatt
FEIN = 12                  # Ueberabtastung
E = 64.0                   # Zeichenmass: jedes Bild ist 64 Einheiten breit und hoch
FELD = (ZELLE - 2) * FEIN  # das Zeichenfeld; aussen bleibt ein Pixel frei, sonst schiene das Nachbarbild durch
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
                    cy - mal * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t)
                                - math.cos(4 * t)) - 2 * mal))
    return out


def tropfen(cx, cy, r, grad=0):
    """Runder Tropfen mit der Spitze nach oben, cy = Mitte des Bauchs."""
    p = kurve((cx, cy - 2.05 * r), (cx + 0.3 * r, cy - 1.35 * r), (cx + r, cy - 0.75 * r), (cx + r, cy))
    p += bogen(cx, cy, r, 0, 180)
    p += kurve((cx - r, cy), (cx - r, cy - 0.75 * r), (cx - 0.3 * r, cy - 1.35 * r), (cx, cy - 2.05 * r))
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
        """Malt die Flaechen als eine Form mit Verlauf (oben, unten) und dunklem Rand. innen: nur dort; weg: dort
        nicht."""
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

"""Zeichnet Ruf.tga: ein goldenes Schild mit Stern, das Bild auf dem Knopf "Ruf" (Stufe60.lua).

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\office\\.venv\\Scripts\\python.exe -I -X utf8 tools\\rufbild.py [--ansicht <Datei.png>]

Selbst gezeichnet; Malweise, Farben und Zeichenmass kommen aus bilder.py daneben. Anders als bei Griff.tga fuellt
das Bild das ganze Blatt von 64 x 64, denn die Symbolreihe zeigt Bilder ohne Ausschnitt; aussen bleiben zwei Pixel frei.
--ansicht schreibt dazu ein PNG."""
import argparse
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # mit -I liegt der eigene Ordner nicht im Suchpfad
from bilder import GOLD, WURZEL, Bild, kapsel, kurve, zacken  # noqa: E402

ZIEL = os.path.join(WURZEL, "Ruf.tga")
BLATT, LUFT = 64, 2
RAND = 3.4  # der dunkle Rand haelt das Gold auch vor hellem Boden zusammen
TIEF = ((190, 106, 20), (136, 66, 14))  # das Feld im Schild
STERN = ((255, 253, 226), (255, 222, 120))


def umriss(mal):
    """Der Schild, um seine Mitte (32, 31) auf mal verkleinert."""
    p = kurve((32, 3), (24, 9), (14, 11), (6, 9)) + kurve((6, 9), (5, 34), (12, 51), (32, 61))
    p += [(64 - x, y) for x, y in reversed(p)]
    return [(32 + (x - 32) * mal, 31 + (y - 31) * mal) for x, y in p]


def ruf():
    b = Bild()
    b.form([umriss(1.0)], GOLD, RAND)
    b.form([umriss(0.8)], TIEF, 0)
    b.form([zacken(32, 31.5, 18.5, 8)], STERN, 2.2)
    b.glanz(kapsel(9.3, 14, 10.4, 30, 0.9), deckt=0.6)
    return b.fertig(BLATT - 2 * LUFT)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--ansicht")
    a = p.parse_args()
    blatt = Image.new("RGBA", (BLATT, BLATT), (0, 0, 0, 0))
    blatt.paste(ruf(), (LUFT, LUFT))
    alt = open(ZIEL, "rb").read() if os.path.exists(ZIEL) else None
    blatt.save(ZIEL, format="TGA", compression="tga_rle", orientation=1)
    neu = open(ZIEL, "rb").read()
    print("Ruf.tga, %d Bytes%s" % (len(neu), " (unveraendert)" if neu == alt else ""))
    if a.ansicht:
        blatt.save(a.ansicht)


if __name__ == "__main__":
    main()

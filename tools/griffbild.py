"""Zeichnet Griff.tga: vier Pfeile ueber Kreuz, das Bild auf dem Griff zum Verschieben (Fenstergriff.lua).

Aufruf (aus dem Projektordner oder von ueberall):
    C:\\Claude\\tools\\office\\.venv\\Scripts\\python.exe -I -X utf8 tools\\griffbild.py [--ansicht <Datei.png>]

Selbst gezeichnet; Malweise, Farben und Zeichenmass kommen aus bilder.py daneben. Das Blatt ist 64 x 64 gross,
weil das Spiel Zweierpotenzen verlangt; das Bild liegt links oben in 48 x 48, aussen bleibt ein Pixel frei.
--ansicht schreibt dazu ein PNG."""
import argparse
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # mit -I liegt der eigene Ordner nicht im Suchpfad
from bilder import GOLD, WURZEL, ZELLE, Bild, dreh, kapsel  # noqa: E402

ZIEL = os.path.join(WURZEL, "Griff.tga")
BLATT = 64
RAND = 3.8  # breiter als bei den uebrigen Bildern: Der Griff soll auch vor hellem Sand und Schnee auffallen


def griff():
    b = Bild()
    # Zeigt nach oben und reicht bis zur Mitte. Breitere Spitzen liefen mit ihrem Rand zu einer Raute zusammen.
    pfeil = [(32, 3), (41, 13), (35.5, 13), (35.5, 32), (28.5, 32), (28.5, 13), (23, 13)]
    b.form([dreh(pfeil, grad) for grad in (0, 90, 180, 270)], GOLD, RAND)
    b.glanz(kapsel(30.8, 11, 30.8, 29, 0.8), deckt=0.5)
    return b.fertig()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--ansicht")
    a = p.parse_args()
    blatt = Image.new("RGBA", (BLATT, BLATT), (0, 0, 0, 0))
    blatt.paste(griff(), (1, 1))
    alt = open(ZIEL, "rb").read() if os.path.exists(ZIEL) else None
    blatt.save(ZIEL, format="TGA", compression="tga_rle", orientation=1)
    neu = open(ZIEL, "rb").read()
    print("Griff.tga, %d Bytes%s" % (len(neu), " (unveraendert)" if neu == alt else ""))
    if a.ansicht:
        blatt.crop((0, 0, ZELLE, ZELLE)).save(a.ansicht)


if __name__ == "__main__":
    main()

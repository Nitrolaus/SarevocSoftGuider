"""Gesichter unter den Emote-Bildern (Nummern 35 bis 75 auf Bilder.tga) und was sie mit den uebrigen Emotes teilen.

Gebraucht von bilder_emotes.py, dort steht die Reihenfolge. Alles ist selbst gezeichnet, aus den Formen in malen.py."""
from malen import (BLAU, GELB, GRUEN, HAUT, ROT, STRICH, WEISS, augen, bogen, gesicht, hand, herz, kapsel, kasten,
                   kurve, oval, strich, tropfen)

MUND = ((130, 20, 34), (90, 8, 22))
ZUNGE = ((255, 140, 150), (232, 78, 104))
BLANK = (255, 255, 255)


# ---------------------------------------------------------------- Gemeinsames

def spiegel(flaechen):
    return [[(64 - x, y) for x, y in f] for f in flaechen]


def zu_augen(b, y=25, dx=10, r=6, cx=32, unten=False):
    """Geschlossene Augen: Bogen nach oben, mit unten=True nach unten."""
    for x in (cx - dx, cx + dx):
        if unten:
            b.linie(bogen(x, y - 3, r, 20, 160), 4.2)
        else:
            b.linie(bogen(x, y + 3, r, 200, 340), 4.2)


def kneif_augen(b, y=24):
    """Fest zugekniffene Augen: > <"""
    b.linie([(15, y - 6), (26, y), (15, y + 6)], 4.4)
    b.linie([(49, y - 6), (38, y), (49, y + 6)], 4.4)


def kleiner_kopf(b, farben, cx, cy, r):
    """Wie gesicht(), aber mit mitschrumpfendem Glanz; der feste ragte bei kleinen Koepfen ueber den Rand."""
    b.form([oval(cx, cy, r)], farben)
    b.glanz(oval(cx - 0.37 * r, cy - 0.64 * r, 0.3 * r, 0.15 * r, -28), deckt=0.55)


def kopf_mit_zeichen(b):
    gesicht(b, GELB, 28, 28, 24.5)
    augen(b, 22, 8.5, 3.6, 5, 28)


def aermel(b, flaechen, farben=BLAU):
    b.form(flaechen, farben, 2.2)


# ---------------------------------------------------------------- Gesichter

def herzaugen(b):
    gesicht(b)
    for x in (20.5, 43.5):
        b.form([herz(x, 25, 0.64)], ROT, 1.8)
        b.glanz(oval(x - 4, 21, 2.2, 1.5, -35), deckt=0.8)
    mund = bogen(32, 40, 14, 0, 180, 12)
    b.form([mund], MUND, 2.0)
    b.form([oval(32, 52, 8, 5)], ZUNGE, 0, innen=[mund])


def clown(b):
    for x, y, f in ((12, 22, ROT), (10, 35, GRUEN), (52, 22, BLAU), (54, 35, ((226, 160, 255), (124, 44, 216)))):
        b.form([oval(x, y, 8.5)], f, 2.2)
    kleiner_kopf(b, ((255, 248, 236), (236, 204, 180)), 32, 32, 22)
    for x in (23.5, 40.5):
        b.linie([(x, 17.5), (x, 30)], 2.4, (40, 110, 220))
        b.form([oval(x, 24, 3.4, 4.2)], STRICH, 0)
    mund = kurve((14, 38), (24, 44), (40, 44), (50, 38)) + kurve((50, 38), (46, 58), (18, 58), (14, 38))
    b.form([mund], ROT, 1.8)
    b.form([kurve((20, 43), (27, 46), (37, 46), (44, 43)) + kurve((44, 43), (39, 51), (25, 51), (20, 43))], MUND, 0)
    b.form([oval(32, 33.5, 7)], ROT, 2.0)
    b.glanz(oval(29.5, 31, 2.2), deckt=0.8)


def nicken(b):
    kopf_mit_zeichen(b)
    b.linie(bogen(28, 27, 13, 25, 155), 4.4)
    b.form(strich([(33, 47), (42, 56), (59, 37)], 8.5), GRUEN)


def kopfschuetteln(b):
    kopf_mit_zeichen(b)
    b.linie([(18, 38), (35, 38)], 4.6)
    b.form(strich([(39, 39), (58, 58)], 8.5) + strich([(58, 39), (39, 58)], 8.5), ROT)


def pfeifen(b):
    gesicht(b, GELB, 27, 34, 24)
    zu_augen(b, 27, 8.5, 5, 25)
    b.form([oval(36.5, 45, 4.8, 5.4)], ZUNGE, 2.0)
    b.form([oval(37, 45, 2.2, 2.8)], MUND, 0)
    b.form([oval(47, 27, 6.2, 4.8, -18), kapsel(51.5, 26, 51.5, 7, 1.9),
            kurve((51.5, 5), (56, 12), (63, 12), (60, 22)) + [(57, 20), (58, 15), (51.5, 13)]],
           ((226, 160, 255), (124, 44, 216)), 2.6)


def seufzen(b):
    gesicht(b, GELB, 29, 30, 25)
    zu_augen(b, 25, 9.5, 6, 29, unten=True)
    b.linie([(13, 17), (22, 14)], 3.0)
    b.linie([(45, 17), (36, 14)], 3.0)
    b.form([oval(30, 41, 4.4, 3.4)], MUND, 1.4)
    b.form([oval(42, 48, 5), oval(50.5, 51, 7.5), oval(55, 45, 5.5)], WEISS, 2.2)


def gaehnen(b):
    gesicht(b)
    zu_augen(b, 20, 11, 6, unten=True)
    mund = oval(32, 41, 11.5, 14.5)
    b.form([mund], MUND, 2.2)
    b.form([oval(32, 55, 9, 7)], ZUNGE, 0, innen=[mund])
    b.form([tropfen(52.5, 29, 3.6)], BLAU, 1.8)


def langeweile(b):
    gesicht(b)
    for x in (21.5, 42.5):
        auge = oval(x, 27, 8, 7.5)
        b.form([auge], BLANK, 1.8)
        b.form([oval(x, 30, 3.4)], STRICH, 0, innen=[auge])
        b.form([[(x - 9, 18), (x + 9, 18), (x + 9, 28), (x - 9, 28)]], (222, 146, 30), 0, innen=[auge])
        b.linie([(x - 8.5, 28), (x + 8.5, 28)], 3.2)
    b.linie([(22, 46), (42, 46)], 4.4)


def salut(b):
    kleiner_kopf(b, GELB, 27, 39, 22)
    augen(b, 38, 8, 3.4, 4.6, 27)
    b.linie(bogen(27, 42, 10, 30, 150), 4.0)
    aermel(b, [kapsel(55, 17, 57, 42, 6.5)])
    b.form([kapsel(15, 24, 33, 16, 4.6), kapsel(29, 17, 53, 13, 7), kapsel(33, 19, 38, 26, 3)], HAUT)
    b.linie([(14, 24), (31, 16.5)], 1.6, (180, 108, 64))


def schuechtern(b):
    gesicht(b)
    for x in (22, 42):
        auge = oval(x, 27, 6.4, 6.4)
        b.form([auge], BLANK, 1.8)
        b.form([oval(x + 1.5, 31, 4)], STRICH, 0, innen=[auge])
    for x in (15, 49):
        b.form([oval(x, 40, 8, 5.4)], (244, 58, 66), 0, 0.85)
    b.linie(bogen(32, 41, 7, 35, 145), 3.6)
    b.linie([(14, 20), (25, 16)], 2.8)
    b.linie([(50, 20), (39, 16)], 2.8)


def achselzucken(b):
    for teile in (hand(0.48, -52, -20, 8), spiegel(hand(0.48, -52, -20, 8))):
        b.form(teile, HAUT, 2.2)
    kleiner_kopf(b, GELB, 32, 23, 19.5)
    augen(b, 23, 6.8, 2.8, 3.8)
    b.linie(bogen(24.5, 19, 5, 225, 315), 2.4)
    b.linie(bogen(39.5, 19, 5, 225, 315), 2.4)
    b.linie([(25, 35), (31, 33), (39, 34.5)], 3.0)


def zunge(b):
    gesicht(b)
    kneif_augen(b, 22)
    b.form([kasten(23, 35, 41, 61, 9)], ZUNGE, 2.2)
    b.linie([(32, 40), (32, 53)], 2.2, (188, 40, 76))
    b.linie([(17, 38), (47, 38)], 4.6)


def umarmen(b):
    gesicht(b, GELB, 32, 28, 25)
    zu_augen(b, 22, 9.5, 5.5)
    b.linie(bogen(32, 27, 12, 30, 150), 4.2)
    links = hand(0.56, 48, -17, 11)
    for teile in (links, spiegel(links)):
        b.form(teile, ((255, 190, 132), (222, 128, 76)), 2.4)


def strahlen(b):
    gesicht(b)
    augen(b, 21, 10, 4.2, 6)
    mund = [(11, 34), (53, 34)] + bogen(32, 34, 21, 0, 180, 20)
    b.form([mund], MUND, 2.4)
    b.form([[(0, 32), (64, 32), (64, 45), (0, 45)]], BLANK, 0, innen=[mund])
    for x in (21.5, 32, 42.5):
        b.linie([(x, 35), (x, 44)], 1.4, (176, 190, 214))


def bedauern(b):
    gesicht(b, ((255, 226, 120), (226, 148, 40)))
    augen(b, 31, 10, 3.8, 4.8)
    b.linie([(13, 24), (26, 16)], 3.8)
    b.linie([(51, 24), (38, 16)], 3.8)
    b.linie(bogen(32, 56, 13, 228, 312), 4.6)


def stirnklatschen(b):
    gesicht(b)
    b.linie(bogen(30, 57, 11, 225, 315), 4.2)
    aermel(b, [kapsel(52, 50, 58, 56, 5.5)])
    b.form([kapsel(47, 35, 55, 51, 6.5), kasten(30, 22, 52, 40, 8), kapsel(34, 25, 12, 16, 4.3),
            kapsel(34, 30, 9, 25, 4.3), kapsel(35, 36, 13, 34, 4.1), kapsel(44, 24, 30, 9, 4.2)],
           ((255, 196, 140), (226, 134, 80)))
    for p in ([(15, 21), (30, 26)], [(14, 30), (31, 33)]):
        b.linie(p, 1.6, (168, 92, 52))

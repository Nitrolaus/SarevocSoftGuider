"""Die Bilder der Emote-Knoepfe, Nummern 35 bis 75 auf Bilder.tga; bilder.py haengt die Liste BILDER hinten an.

Hier stehen Dinge, Figuren und Haende samt Reihenfolge, die Gesichter in bilder_gesichter.py.
Alles ist selbst gezeichnet, aus den Formen in malen.py: keine Schrift, keine fremde Datei, kein fremdes Motiv."""
from bilder_gesichter import (BLANK, MUND, achselzucken, aermel, bedauern, clown, gaehnen, herzaugen, kleiner_kopf,
                              kopfschuetteln, langeweile, nicken, pfeifen, salut, schuechtern, seufzen, spiegel,
                              stirnklatschen, strahlen, umarmen, zunge)
from malen import (BLAU, GELB, GOLD, GRUEN, HAUT, ROT, STAHL, STRICH, WEISS, augen, bogen, dreh, hand, kapsel, kasten,
                   kurve, lege, oval, strich, tropfen, zacken)

HOLZ = ((204, 136, 76), (124, 68, 32))
FUNKE = ((255, 252, 200), (255, 196, 50))


# ---------------------------------------------------------------- Dinge, Figuren und Haende

def sonne(b):
    for g in range(0, 360, 45):
        b.form([dreh([(26.5, 16), (32, 2.5), (37.5, 16)], g)], ((255, 206, 60), (246, 138, 20)), 2.2)
    kleiner_kopf(b, GELB, 32, 32, 18.5)
    augen(b, 28, 6.5, 2.7, 3.8)
    b.linie(bogen(32, 32, 9.5, 25, 155), 3.4)


def mond(b):
    b.form([oval(32, 32, 28)], ((62, 82, 176), (18, 24, 80)))
    # Sichel: aussen ein Bogen um (27, 33), innen einer um (38, 25); beide treffen sich in zwei Spitzen.
    aussen = bogen(27, 33, 20, 12, 297)
    innen = kurve(aussen[-1], (17, 20), (23, 49), aussen[0])
    b.form([aussen + innen], ((255, 244, 150), (248, 180, 30)), 2.0)
    b.form([zacken(46, 22, 8.5, 3.8)], GELB, 1.4)
    b.form([zacken(49, 44, 6, 2.7)], GELB, 1.4)


def haus(b):
    b.form([kasten(40, 10, 49, 28, 1.5)], HOLZ, 2.2)
    b.form([kasten(11, 28, 53, 59, 2)], ((255, 238, 196), (226, 184, 128)))
    b.form([[(32, 5), (61, 31), (57, 35), (7, 35), (3, 31)]], ROT)
    b.form([kasten(24, 39, 42, 59, 2)], ((255, 252, 190), (255, 196, 60)), 2.2)
    b.form([[(24, 39), (31, 43), (31, 61), (24, 59)]], HOLZ, 1.8)


def geschenk(b):
    for x, g in ((21.5, 25), (42.5, -25)):
        b.form([oval(x, 13.5, 10.5, 7, g)], GOLD)
        b.form([oval(x, 13.5, 4.2, 2.4, g)], (170, 100, 16), 0)
    b.form([kasten(9, 29, 55, 59, 3)], ((196, 130, 255), (104, 44, 190)))
    b.form([kasten(5, 19, 59, 31, 3)], ((214, 160, 255), (134, 70, 214)), 2.2)
    b.form([[(27, 19), (37, 19), (37, 59), (27, 59)]], GOLD, 0)
    b.form([oval(32, 18, 5.5, 5)], GOLD, 2.0)


def huhn(b):
    for x, y, r in ((20, 12, 6.5), (29, 9, 7), (38, 13, 6)):
        b.form([oval(x, y, r)], ROT, 2.4)
    b.form([oval(29, 30, 19), [(13, 36), (44, 36), (48, 60), (9, 60)]], ((255, 255, 255), (216, 220, 232)))
    b.form([tropfen(44.5, 47, 6.4)], ROT, 2.2)
    b.form([[(43, 23), (61, 33), (43, 40)]], ((255, 190, 60), (232, 112, 14)), 2.2)
    b.linie([(44, 32.5), (57, 33)], 1.8, (160, 76, 14))
    b.form([oval(33, 25, 4.2, 5)], STRICH, 0)
    b.glanz(oval(31.8, 23, 1.4), deckt=0.9)


def lokomotive(b):
    for x, y, r in ((24, 12, 5.5), (33, 9, 7), (45, 10, 8.5)):
        b.form([oval(x, y, r)], WEISS, 2.0)
    b.form([[(9, 17), (22, 17), (19, 22), (19, 32), (12, 32), (12, 22)]], ((104, 112, 140), (60, 66, 92)), 2.2)
    b.form([kasten(6, 29, 40, 46, 7)], GRUEN)
    b.form([kasten(36, 20, 59, 46, 2)], ROT)
    b.form([kasten(34, 16, 61, 23, 2)], ((104, 112, 140), (60, 66, 92)), 2.2)
    b.form([kasten(42, 27, 53, 36, 2)], ((220, 248, 255), (140, 200, 246)), 1.6)
    b.form([[(4, 46), (60, 46), (60, 50), (4, 50)]], GOLD, 2.0)
    for x, r in ((14, 7), (30, 7), (49, 9)):
        b.form([oval(x, 60 - r, r)], ((120, 128, 156), (64, 68, 96)), 2.0)
        b.form([oval(x, 60 - r, r * 0.35)], GOLD, 0)


def wolke(b):
    farben = ((214, 244, 130), (104, 160, 48))
    b.form([oval(18, 38, 13), oval(30, 25, 15), oval(45, 30, 13), oval(47, 43, 12), oval(31, 43, 14)], farben)
    b.glanz(oval(24, 18, 7, 3.5, -30), deckt=0.55)
    for x, y in ((14, 40), (29, 45), (41, 33)):
        b.linie(bogen(x + 5, y, 5, 180, 20) + bogen(x + 7, y, 3, 20, -130), 2.4, (82, 128, 36))


def rettungsring(b):
    ring = bogen(32, 32, 28, 0, 360, n=72) + bogen(32, 32, 12, 360, 0, n=72)
    b.form([ring], ((255, 255, 255), (208, 220, 236)))
    for g in (0, 90, 180, 270):
        b.form([bogen(32, 32, 28, g - 23, g + 23) + bogen(32, 32, 12, g + 23, g - 23)], ROT, 0)
    b.linie(bogen(32, 32, 20, 200, 250), 3.4, BLANK, deckt=0.7)


def pflaster(b):
    for g in (45, -45):
        b.form([dreh(kasten(2, 22, 62, 42, 10), g)], ((255, 208, 154), (226, 152, 92)), 2.4)
    b.form([dreh(kasten(22, 22, 42, 42, 2), -45)], ((255, 244, 224), (240, 214, 178)), 0)
    for g in (45, -45):
        for x in (9, 15, 49, 55):
            for y in (28.5, 35.5):
                b.form([dreh(oval(x, y, 1.5), g)], (170, 100, 56), 0)


def leerer_trank(b):
    glas = [oval(32, 41, 20.5), kasten(25, 10, 39, 28, 2)]
    b.form(glas, ((236, 246, 255), (166, 188, 214)))
    b.form([[(0, 50), (20, 48), (32, 51), (46, 48), (64, 50), (64, 64), (0, 64)]], BLAU, 0, innen=[oval(32, 41, 17.5)])
    b.form([kasten(22.5, 9, 41.5, 15, 3)], STAHL, 2.0)
    b.form([kasten(26, 2.5, 38, 10, 2)], HOLZ, 2.0)
    b.glanz(kapsel(18, 35, 19.5, 45, 2.6), oval(29, 22, 1.8, 5), deckt=0.9)


def sanduhr(b):
    glas = (kurve((15, 10), (15, 22), (29, 27), (29, 32)) + kurve((29, 32), (29, 37), (15, 42), (15, 54))
            + kurve((49, 54), (49, 42), (35, 37), (35, 32)) + kurve((35, 32), (35, 27), (49, 22), (49, 10)))
    b.form([glas], ((230, 246, 255), (172, 206, 240)))
    b.form([[(0, 20), (64, 20), (64, 31), (0, 31)]], GOLD, 0, innen=[glas])
    b.form([[(32, 39), (52, 56), (12, 56)]], GOLD, 0, innen=[glas])
    b.linie([(32, 30), (32, 42)], 2.4, (232, 156, 30))
    for y in (3, 52):
        b.form([kasten(9, y, 55, y + 9, 3)], HOLZ)


def zielscheibe(b):
    b.form([oval(29, 35, 26.5)], ROT)
    for r, f in ((20, BLANK), (13.5, (222, 34, 40)), (7, BLANK)):
        b.form([oval(29, 35, r)], f, 0)
    b.linie([(30, 34), (52, 12)], 4.2, HOLZ, 2.0)
    for p in ([(48, 16), (49, 5), (55, 2), (54, 11)], [(48, 16), (59, 15), (62, 9), (53, 10)]):
        b.form([p], BLAU, 1.8)
    b.form([oval(29, 35, 3.6)], ((70, 70, 90), (30, 30, 46)), 1.4)


def flamme(b):
    aussen = (kurve((34, 3), (36, 18), (52, 22), (54, 39)) + kurve((54, 39), (56, 66), (8, 66), (10, 40))
              + kurve((10, 40), (10, 31), (15, 26), (17, 20)) + kurve((17, 20), (19, 27), (21, 29), (24, 30))
              + kurve((24, 30), (21, 18), (28, 10), (34, 3)))
    b.form([aussen], ((255, 176, 40), (226, 44, 20)))
    b.form([kurve((33, 25), (36, 36), (45, 39), (44, 48)) + kurve((44, 48), (42, 63), (20, 63), (20, 47))
            + kurve((20, 47), (22, 38), (31, 37), (33, 25))], ((255, 248, 150), (255, 186, 30)), 0)


def stiefel(b):
    stiefelform = ([(25, 8), (43, 8), (42, 33)] + kurve((42, 33), (44, 38), (60, 38), (60, 49))
                   + [(60, 52), (23, 52), (23, 36)])
    b.form([stiefelform], ((196, 124, 68), (116, 62, 30)))
    b.form([kasten(22, 5, 46, 15, 3)], ((232, 176, 108), (184, 118, 60)), 2.2)
    b.form([kasten(22, 50, 61, 57, 2)], ((100, 74, 66), (58, 40, 40)), 2.2)
    b.linie([(29, 37), (41, 33)], 3.4, GOLD, 1.4)
    for x, y in ((4, 22), (8, 34), (3, 46)):
        b.linie([(x, y), (16, y)], 4.4, WEISS, 2.2)


def bizeps(b):
    teile = [kapsel(11, 50, 45, 51, 7.5), oval(27, 41, 13.5, 14), kapsel(48, 50, 47, 22, 7), oval(43, 16, 12, 10.5),
             kasten(37, 12, 50, 24, 4)]
    b.form(teile, HAUT)
    b.linie(bogen(27, 42, 9, 205, 320), 2.6, (180, 100, 58))
    for y in (12.5, 18.5):
        b.linie([(34, y), (43, y)], 2.0, (180, 100, 58))
    aermel(b, [kasten(3, 39, 14, 61, 3)], ROT)


def zeigehand(b):
    b.form([kasten(14, 23, 39, 54, 8), kapsel(28, 27, 55, 27, 6.4), kapsel(22, 22, 35, 17, 5.4),
            kapsel(32, 38, 41, 38, 4.6), kapsel(31, 46, 39, 46, 4.4)], HAUT)
    for p in ([(30, 33.5), (42, 33)], [(30, 42), (42, 42)], [(24, 25), (36, 21.5)]):
        b.linie(p, 2.0, (180, 100, 58))
    aermel(b, [kasten(3, 22, 15, 57, 3)])


def loewe(b):
    b.form([zacken(32, 33, 30, 24, 12)], ((232, 134, 40), (150, 66, 18)))
    for x in (17, 47):
        b.form([oval(x, 16, 7)], GOLD, 2.0)
    b.form([oval(32, 35, 18.5, 20)], ((255, 222, 120), (234, 158, 44)), 2.0)
    for x, dx in ((24, 1), (40, -1)):
        b.form([oval(x, 28, 2.8, 3.4)], STRICH, 0)
        b.linie([(x - 5 * dx, 21), (x + 4 * dx, 24)], 2.6)
    mund = oval(32, 47, 10, 8.5)
    b.form([mund], MUND, 2.0)
    for x in (26.5, 37.5):
        b.form([[(x - 3, 37), (x + 3, 37), (x, 46)]], BLANK, 0, innen=[mund])
        b.form([[(x - 2.5, 57), (x + 2.5, 57), (x, 50)]], BLANK, 0, innen=[mund])
    b.form([[(26.5, 33), (37.5, 33), (32, 39.5)]], (96, 40, 26), 1.2)


def beten(b):
    links = (kurve((32, 4), (26, 5), (25, 15), (23, 24)) + [(16, 38), (13, 46), (23, 55), (32, 49)])
    b.form([links] + spiegel([links]), HAUT)
    b.linie([(32, 7), (32, 49)], 2.4, (168, 92, 52))
    for p in ([(29, 25), (24, 37), (28.5, 41)], [(35, 25), (40, 37), (35.5, 41)]):
        b.linie(p, 2.2, (168, 92, 52))
    aermel(b, [[(12, 44), (31, 54), (24, 62), (5, 53)]])
    aermel(b, [[(52, 44), (33, 54), (40, 62), (59, 53)]])


def knien(b):
    farben = ((120, 196, 255), (30, 88, 206))
    b.form([kasten(4, 55, 60, 61, 3)], ((196, 176, 156), (130, 110, 96)), 2.0)
    b.form(strich([(26, 39), (27, 51), (8, 51.5)], 9), ((92, 152, 232), (26, 66, 164)), 2.4)
    b.form([kapsel(29, 23, 26, 38, 7.5)] + strich([(27, 39), (44, 39), (45, 51), (53, 51)], 9.5), farben, 2.4)
    b.form(strich([(30, 25), (39, 31), (48, 27)], 6), farben, 2.0)
    b.form([oval(33, 11, 9)], farben, 2.4)
    b.glanz(oval(30, 7.5, 3, 2, -30), deckt=0.6)


def hocker(b):
    dunkel = ((170, 108, 58), (100, 54, 26))
    b.form([kapsel(32, 24, 32, 49, 4.2)], dunkel)
    b.form([kapsel(20, 24, 11, 57, 4.6), kapsel(44, 24, 53, 57, 4.6)], HOLZ)
    b.linie([(16, 43), (48, 43)], 4, HOLZ, 2.0)
    b.form([oval(32, 24, 27, 10)], dunkel)
    b.form([oval(32, 19, 27, 10)], ((240, 180, 112), (196, 128, 68)), 2.0)
    b.linie(bogen(32, 19, 17, 0, 360, 5), 1.8, (166, 100, 50))


def keule(b):
    knochen = ((255, 252, 240), (214, 204, 180))
    b.form([kapsel(27, 37, 13, 51, 4.6), oval(8.5, 49, 5.6), oval(15, 55.5, 5.6)], knochen)
    b.form([kurve((21, 43), (14, 24), (32, 2), (49, 8)) + kurve((49, 8), (67, 18), (52, 52), (21, 43))],
           ((236, 156, 62), (150, 70, 22)))
    b.glanz(oval(36, 16, 9, 4.6, -35), deckt=0.5)
    for p in ([(40, 34), (47, 28)], [(31, 36), (35, 33)]):
        b.linie(p, 2.6, (130, 58, 18))


def weisse_fahne(b):
    b.linie([(13, 7), (13, 59)], 5, HOLZ, 2.4)
    b.form([oval(13, 7, 4.6)], GOLD, 2.0)
    tuch = (kurve((15, 10), (29, 2), (40, 19), (59, 10)) + kurve((59, 10), (54, 22), (54, 30), (59, 41))
            + kurve((59, 41), (40, 50), (29, 33), (15, 41)))
    b.form([tuch], ((255, 255, 255), (214, 224, 240)))
    b.linie(kurve((29, 12), (33, 22), (27, 28), (31, 36)), 2.4, (188, 202, 226))
    b.linie(kurve((45, 16), (48, 24), (42, 32), (46, 40)), 2.4, (188, 202, 226))


def krone(b):
    b.form([[(9, 48), (5, 17), (20, 30), (32, 9), (44, 30), (59, 17), (55, 48)]], GOLD)
    for x, y in ((6, 16), (32, 8), (58, 16)):
        b.form([oval(x, y, 4.6)], GOLD, 2.2)
    b.form([kasten(8, 45, 56, 57, 3)], ((255, 214, 80), (206, 124, 18)), 2.2)
    b.form([oval(32, 37, 5, 6.5)], ROT, 1.8)
    for x, f in ((17, BLAU), (32, ROT), (47, GRUEN)):
        b.form([oval(x, 51, 3.8)], f, 1.4)
    b.glanz(oval(30.5, 34.5, 1.5, 2), deckt=0.85)


def gluehbirne(b):
    for g in (-90, -45, 0, 180, 225):
        b.linie(lege(dreh([(54, 25), (60, 25)], g, 32, 25), 0, 0), 4.2, FUNKE, 2.2)
    kolben = [oval(32, 25, 17), [(19, 34), (45, 34), (40, 46), (24, 46)]]
    b.form(kolben, ((255, 252, 160), (255, 188, 20)))
    for x, oben in ((27, 29), (37, 29)):
        b.linie([(x + (32 - x) * 0.4, 44), (x, oben)], 2.2, (214, 120, 10))
    b.linie(bogen(32, 28, 5.5, 0, 360, 3.6), 2.2, (214, 120, 10))
    b.form([kasten(23, 45, 41, 57, 3), kasten(27, 54, 37, 61, 2)], STAHL, 2.2)
    for y in (49, 53):
        b.linie([(24, y + 1), (40, y - 1)], 1.8, (110, 124, 156))
    b.glanz(oval(23.5, 18, 3.4, 6, 40), deckt=0.85)


def abklatschen(b):
    links = hand(0.62, 28, -16, 10)
    aermel(b, [kapsel(12, 55, 7, 61, 6)], BLAU)
    aermel(b, [kapsel(52, 55, 57, 61, 6)], ROT)
    b.form(links, HAUT)
    b.form(spiegel(links), ((236, 176, 120), (190, 112, 66)))
    b.form([zacken(32, 13, 13, 5.6, 6)], FUNKE, 2.0)


BILDER = [
    ("Sonne", sonne), ("Mond", mond), ("Haus", haus), ("Geschenk", geschenk),
    ("Herzaugen", herzaugen), ("Clown", clown), ("Nicken", nicken), ("Kopfschütteln", kopfschuetteln),
    ("Huhn", huhn), ("Lokomotive", lokomotive), ("Wolke", wolke), ("Pfeifen", pfeifen),
    ("Seufzen", seufzen), ("Gähnen", gaehnen), ("Langeweile", langeweile), ("Rettungsring", rettungsring),
    ("Pflaster", pflaster), ("Leerer Trank", leerer_trank), ("Sanduhr", sanduhr), ("Zielscheibe", zielscheibe),
    ("Flamme", flamme), ("Stiefel", stiefel), ("Salut", salut), ("Bizeps", bizeps),
    ("Zeigehand", zeigehand), ("Löwe", loewe), ("Gefaltete Hände", beten), ("Knien", knien),
    ("Hocker", hocker), ("Keule", keule), ("Schüchtern", schuechtern), ("Achselzucken", achselzucken),
    ("Zunge", zunge), ("Weiße Fahne", weisse_fahne), ("Krone", krone), ("Umarmen", umarmen),
    ("Strahlen", strahlen), ("Bedauern", bedauern), ("Stirnklatschen", stirnklatschen), ("Glühbirne", gluehbirne),
    ("Abklatschen", abklatschen),
]

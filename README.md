# Sarevoc's PoleStar SoftGuider

Sanfte Führung für das WoW-Addon **Polestar**. Der SoftGuider schaut, welche Gebiete und Quests gerade zu
deinem Charakter passen, und lässt Polestar dich hinführen. Du entscheidest, Polestar zeigt den Weg.

Gebaut für WoW Forever (Classic-Client, Interface 16001).

## Download

**[SarevocSoftGuider.zip herunterladen](https://github.com/Nitrolaus/SarevocSoftGuider/releases/latest/download/SarevocSoftGuider.zip)** (58 MB)

Der Link lädt immer die neueste Fassung, ein Klick genügt. Dazu brauchst du Polestar. Wie du beides einbaust,
steht unten unter [Installation](#installation).

In der ZIP liegen zwei Ordner. `SarevocSoftGuider` ist das Addon, mehr brauchst du nicht: Die Preise liest es selbst, sobald du das Auktionshaus öffnest. Wer sie auch ohne Besuch aktuell haben und wissen will, was sich wirklich verkauft, startet dazu das kleine Windows-Programm aus dem Ordner `SoftGuider-Preisholer` (freiwillig). Wie es geht, steht unter [Preise aus dem Netz](#preise-aus-dem-netz-freiwillig).

Weil ein Programm mit in der ZIP liegt, kann dein Browser beim Herunterladen nachfragen, ob du die Datei behalten willst.

## Was es kann

Unter dem Polestar-Fenster erscheinen drei Reihen: die Modusknöpfe, die Knopfzeile mit Symbolen und das Suchfeld.
Polestars Fenster wächst seit 1.12.0 nach oben; so bleiben die Knöpfe stehen, egal wie lang ein Schritt ist. Seit 1.14.0 steht Polestars Leiste (Fortschritt, Schrittanzeige, Reiter) wieder oben am Fenster und ist außerhalb von Dungeons immer zu sehen; in Dungeons und Schlachtzügen zeigt Polestar sie wie gewohnt nur unter der Maus. Beides setzt der SoftGuider über Polestars eigene Einstellungen (nach oben wachsen, Leisten unten, Leiste immer zeigen); die Leiste stellt er beim Betreten jedes Gebiets neu ein.

Seit 1.13.0 liegen in diesem Fenster zwei Rahmen mit Überschrift: AUFGABE um die Schrittkarte (Schrittkopf, Ziele, Tipp) und darunter WEG um Reise, "Wenn du schon hier bist", "Danach" und "Unterwegs". Polestar bleibt unverändert, der SoftGuider zeichnet die Rahmen zur Laufzeit; im Kompaktmodus gibt es keine Rahmen. Der Abstand über dem Schritttitel ist dafür 16 statt 10 (einmal je Profil gesetzt, in Polestars Einstellungen änderbar).

| Knopf | Was passiert |
| --- | --- |
| **Zwei grüne Pfeile** | Lädt die Oberfläche neu wie `/reload` und prüft danach das Gebiet neu. |
| **Zahnrad** | Öffnet die Einstellungsseite (siehe unten). |
| **Vier goldene Pfeile** (ganz rechts) | Halten und ziehen verschiebt Polestars Fenster samt den Knöpfen, die Stelle bleibt gespeichert. Der Griff ist immer zu sehen, auch bei durchsichtigem Fenster und ausgeschalteter Knopfleiste. Ist in Polestar "Fenster sperren" an, hält er still und sagt dir, wo du die Sperre löst. |
| **Gebiet prüfen** | Sucht im aktuellen Gebiet die Quests, die du schaffst, und öffnet einen Polestar-Reiter mit den Questgebern auf kurzem Weg. Passt das Gebiet nicht mehr (zu wenig Quests, weitgehend abgespielt oder unter deiner Stufe), schlägt es ein besseres vor. Solange ein Gebiet geführt wird, zeigt der Knopf einen grünen Haken und "Gebiet wird gespielt"; ein Klick prüft dann neu und meldet das Ergebnis im Chat. |
| **Nächstes Gebiet** | Zeigt die Gebiete, die für diesen Charakter am besten passen, mit Questzahl, Stufenbereich und Anteil schon erledigter Quests. Hak eines an, dann geht es dort weiter. "Fertig" blendet ein Gebiet für diesen Charakter aus, "Mag ich nicht" für alle Charaktere. Gebiete unter deiner Stufe kommen nie vor. Auf Stufe 60 steht hier "Meine Ziele", siehe [Auf Stufe 60](#auf-stufe-60). |
| **Solo spielen** | Fest auf Solo: Polestar-Profil "Default", es zählen nur Quests, die du allein schaffst - auch wenn du in einer Gruppe bist. |
| **Gruppe** | Fest auf Gruppe: Profil "Gilde" oder "Gruppe" je nach Mitspielern; Elite- und Gruppenquests zählen mit, Dungeonquests nicht. |
| **Dungeon** | Die Dungeons für deine Stufe zum Anhaken, auch solche ohne Quests für dich. Darunter, unter "Mit Stärkeren (über deiner Stufe)", die Dungeons über deiner Stufe, falls dich jemand mitnimmt. Ganz unten, unter "Niedrigere Dungeons (unter deiner Stufe)", stehen die Dungeons darunter, genauso anhakbar. Hinter dem Namen steht das Gebiet des Eingangs. Ist einer angehakt, springt der grüne Haken auf diesen Knopf, alle anderen Reiter gehen zu (unter Polestars "Zuletzt geschlossen" wieder zu holen), und Polestar führt zum Eingang des Dungeons (nur dorthin, nicht zu Questgebern; dafür gibt es den Knopf Vorquests). Haben Uldaman, Stratholme, Schwarzfelsspitze, Scharlachrotes Kloster oder Düsterbruch mehrere Eingänge, steht in ihrer Zeile ein Knopf mit dem gewählten Eingang; ein Klick wechselt zum nächsten (je Charakter gemerkt) und führt sofort dorthin, wenn dieser Dungeon gerade angeführt wird. "Abgeben" führt nach dem Lauf zu den Abgaben. Der Knopf "Dungeon beenden" im Fenster beendet den Modus, die Auswahl bleibt für "Abgeben"; "Solo spielen", "Gruppe" und jedes Gebiet beenden ihn auch. Die Auswahl ist dieselbe wie in Polestars Dungeon-Übersicht. |

Im Dungeon-Fenster steht rechts neben jedem Dungeon ein Haken **erledigt** (solche Dungeons zählen nicht mehr und stehen grau in der Liste) und unten der Knopf **Vorquests**: Er führt zu den Questgebern der Vorquests für die gewählten Dungeons, ohne Auswahl für alle im Fenster. Auf der Einstellungsseite nimmt "Dungeon-Vorquests im Gebiet zeigen" (ab Werk an) offene Vorquests auch in den Gebiet-Reiter mit, mit dem Hinweis "Vorquest für ...". Ketten, deren nächstes Glied erst im Dungeon beginnt (etwa ein Gegenstand, der im Dungeon fällt), schlägt er nicht vor. Jede Quest einer solchen Kette trägt hinter dem Namen das Dungeon-Portal des Spiels, auch Polestars eigenes Dungeon-Zeichen ist dieses Portal, und der Tooltip nennt den Dungeon, für den sie gebraucht wird.

Der aktive Modus trägt einen grünen Haken. Noch ein Klick auf ihn schaltet zurück auf die **Automatik**:
allein das Profil "Default", in einer Gruppe mit Gildenmitglied "Gilde", sonst "Gruppe". Im Kampf wird erst
danach umgeschaltet.

### Auf Stufe 60

Auf der Höchststufe bringt keine Quest mehr Erfahrung. Deshalb schaltet die Leiste beim Einloggen und beim Aufstieg von selbst um:
Aus **Nächstes Gebiet** wird **Meine Ziele**, und wo das gelbe "!" stand, sitzt ein Schild mit Stern, der Knopf **Ruf**. Die Leiste
bleibt so groß wie vorher, und beide Fenster öffnen sich nur auf Klick. Bis Stufe 59 ist alles so, wie es hier sonst beschrieben ist.
Wer es nicht will, schaltet auf der Einstellungsseite "Auf Stufe 60: Ziele statt Erfahrung" aus.

**Meine Ziele** zeigt je Ziel, wie weit du bist. Ein Haken davor, und Polestar führt dich:

| Zeile | Was sie zeigt | Was der Haken tut |
| --- | --- | --- |
| **Raidzugang** | Wie viele Schritte bis zum Amulett für Onyxias Hort geschafft sind und welcher als Nächstes kommt | Führt durch die ganze Reihe |
| **Ruf** | Die Fraktion, die du zuletzt gewählt hast, sonst die mit den meisten offenen Quests | Führt von Quest zu Quest |
| **Ausrüstung** | Wie viele bessere Teile es für dich gibt und wo sie liegen; "Teile ansehen" öffnet das Fenster "Ausrüstung" | Führt zum Dungeon mit den meisten davon, nie zu einem Raid |
| **Wochenquest aus Beutebucht** | Was noch fehlt und in welchem Dungeon es liegt | Führt zum Questgeber, danach zu den Dungeons und zurück zum Abgeben |
| **Gebiete mit offenen Quests** | Wo noch die meisten Quests ab Stufe 48 offen sind; "Liste öffnen" zeigt alle | Führt ins erste Gebiet |

Von selbst startet nichts. Ein Ziel bleibt, bis es geschafft ist, du den Haken wegnimmst, das rote X drückst oder mit einem anderen
Knopf etwas Neues wählst. "Meine Ziele" und "Ruf" kannst du zwischendurch öffnen und nachsehen, ohne es zu verlieren.

**Ruf** listet alle Fraktionen, bei denen für dich noch etwas offen ist, mit Rufstand und dem Ruf, den die Quests noch bringen. Gezählt
werden Quests ab Stufe 48, getrennt nach allein und mit Gruppe; graue stehen dahinter und kommen erst dran, wenn davon keine mehr offen
ist. Ob Elite- und Dungeonquests mitzählen, bestimmen die Haken deiner Spielweise in den Einstellungen. Abgaben, die sich wiederholen
lassen, kommen dazu, sobald du das Nötige in den Taschen hast. Dort steht "bis zu", weil ungeklärt ist, ob graue Quests auf Stufe 60
weniger Ruf geben.

Das **Dungeon-Fenster** stellt auf Stufe 60 die Dungeons nach oben, in denen etwas Besseres für dich liegt. Das Suchwort `leveln` und die
Zeile "Bestes Gebiet zum Leveln" im Menü an der Minimap öffnen dort "Meine Ziele", denn zu leveln gibt es nichts mehr.

### Pfeil im Dungeon

In Dungeons und Raids verrät das Spiel keinem Addon, wo du stehst. Deshalb geht Polestars Pfeil dort aus. Der SoftGuider findet
deinen Standort auf einem Umweg: Er lässt das Spiel kurz hintereinander Flugpunkte draußen in der Welt anpeilen und rechnet aus ihren
Richtungen aus, wo du bist. Der Pfeil sieht aus wie der von Polestar und steht an derselben Stelle. Verschiebst du einen, geht der
andere mit.

| Das tust du | Das passiert |
| --- | --- |
| **Nichts** | Er zeigt zum nächsten offenen Questziel aus deinem Questlog, mit Entfernung und Namen. Klein darunter stehen deine Koordinaten und die des Ziels, bei einem anderen Stockwerk auch dessen Name. Ohne offenes Questziel siehst du nur deine eigenen Koordinaten. |
| **Linksklick** | Das nächste Questziel ist dran. |
| **Rechtsklick** | Ein Menü mit den Questzielen, den Bossen und "Pfeil im Dungeon ausschalten". Zu einem Boss zeigt er nur, wenn du ihn dort wählst. |
| **`/way 48 62`** | Er zeigt zu diesen Koordinaten. Dahinter darf ein Text stehen (`/way 48 62 Truhe`), davor der Name des Dungeons oder eines anderen Stockwerks (`/way Tüftlerhof 48 62`). `/way reset` führt zurück zum Questziel. Nennst du ein Gebiet draußen, bekommt Polestar die Zeile wie immer. |
| **Ziehen** | Verschiebt ihn. |

- Er zeigt die **Luftlinie**. Wände, Treppen und Höhen kennt er nicht.
- Nach dem Betreten sucht er ein paar Sekunden, auch nach dem Blinzeln und nach einem Teleport braucht er einen Moment. Steht dort
  "Dreh die Kamera ein Stück", liegt in deiner Blickrichtung kein Flugpunkt.
- Im Kampf peilt er nichts an und zählt nur deine Schritte mit. Nach 15 Sekunden ohne neue Messung wird er blass.
- Solange er selbst peilt, ist die Zielmarke des Spiels ausgeblendet. Danach gilt wieder, was du vorher verfolgt hast. Wählst du
  zwischendurch selbst etwas aus, hat das Vorrang.
- Die **Koordinaten** gelten auf Blizzards Dungeonkarten aus dem heutigen WoW, ebenso wie die auf Wowheads Seiten zum heutigen WoW.
  WoW Forever selbst hat zu keinem Dungeon eine Karte. Zahlen von einer anderen Karte passen nicht.
- Die neuen Dungeons gibt es auf diesen Karten nicht. Dort zeigt der Pfeil Questziele und Bosse, aber keine Koordinaten, und die
  Plätze der Bosse sind ungefähr.
- Hast du Dungeon Maps oder Forever Dungeon Routes, liest er bei ihnen mit und schaltet selbst nichts um. Nötig ist keines von beiden.
- Ein gewähltes Ziel und besiegte Bosse vergisst er beim Neuladen.

### Knopfzeile, Suchfeld und Bestand

- **Knopfzeile:** Unter den Modusknöpfen steht links groß die Rüstungsfigur der Ausrüstung (öffnet das Fenster "Ausrüstung", siehe unten), daneben stehen bis zu 9 Symbolknöpfe je Reihe, ohne die Figur 10: Meiste Erfahrung (gelbes "!": die Quest in Reichweite, die die meiste Erfahrung bringt; auf Stufe 60 steht hier "Ruf"), Abgeben (gelbes "?": alle abgabebereiten Quests im Log in der kürzesten Reihenfolge von Abgabeort zu Abgabeort, ohne Dungeon-Abgaben und ohne unbekannten Abgabeort; die Runde bleibt, bis alles abgegeben ist oder du einen anderen Knopf oder Modus wählst), Flugmeister (öffnet ein Menü: oben der nächste Flugmeister im Gebiet, darunter die Flugpunkte, die dir noch fehlen, nächste zuerst mit Gebiet und Reisezeit; ein Klick führt hin, die unterste Zeile wechselt den Kontinent; Polestar kennt die fehlenden Flugpunkte eines Kontinents erst, wenn du dort einmal die Flugkarte geöffnet hast), Gasthaus, Klassenquest, je nach Beruf Leder (öffnet ein Menü: "Hier im Gebiet" für das Gebiet, in dem du stehst, ohne Treffer grau mit Hinweis, oder "Bestes Gebiet für meine Stufe"; im Flug wartet die Suche bis zur Landung), Kräuter, Erz, Fischschwärme und, bei jedem Beruf, Stoff (öffnet ein zweistufiges Menü: oben die Stoff-Mobs im Gebiet, darunter "Deine Berufe"; ein Klick auf einen Beruf öffnet rechts sein Untermenü mit "Nächsten Rang lernen" - der Lehrer, der nach deiner Fertigkeit den nächsten Rang lehrt, auch in einem Dungeon, dann führt Polestar bis zum Eingang -, "Lehrer für Rezepte", "Verkäufer für <Bedarf>" und "Handwerkswaren" nach Reisezeit, nur deine Seite, und darunter je nach Beruf Leder, Kräuter, Erz, Fischschwärme oder Stoff im Gebiet und im besten Gebiet für dich; ein Klick führt hin), zuletzt Gold (öffnet die Liste "Beste Beute", siehe unten). Welche es sind, wählt der SoftGuider je Charakter nach Klasse und Berufen. Auf der Einstellungsseite unter "Knopfzeile (dieser Charakter)" lässt sich das ausschalten und von Hand wählen. Sind es mehr, als in die erste Reihe passen, steht der Rest in einer zweiten Reihe direkt darunter, und Suchfeld und Fragezeichen rücken nach unten.
- **Suchfeld:** Ein Wort und Enter führt aus, was gemeint ist: `flug`, `gasthaus`, `gear`, `leder`, `gold`, `leveln`, `klasse`, `kraeuter`, `erz`, `fisch`, `stoff`, `gruppe`, `munition`, `futter`, `zaehmen`. Alles andere geht als Suche an Polestar (Items, Quests, Orte). Ab 3 Buchstaben zeigt eine Vorschlagsliste unter dem Feld Orte (nächste Bank, Gasthaus und so weiter), Flugpunkte, Questgeber, Quests, Berufsmaterial, Gebiete, Dungeons und NPCs; Pfeiltasten wählen, Enter oder Klick führt hin, Esc schließt, im Kampf bleibt sie zu. Die Vorschläge passen zu deiner Stufe: Material nur mit einer Fundstelle bei Gegnern höchstens 2 Stufen unter und 3 über dir, Quests, Questgeber und Dungeons nach demselben Fenster.
- **Fester Weg:** Was du mit einem Knopf als Ziel wählst, bleibt, bis du dort bist (bis auf 25 Yards, bei einem Dungeon beim Betreten), Polestar den Guide fertig nennt oder du einen anderen Knopf des SoftGuiders drückst. Solange der Weg fest ist, ersetzt der SoftGuider den Reiter nicht von sich aus (Gebiet-Meldungen, Gruppenleiter-Vorgabe, Abgaberunde bei Quest-Ereignissen, Questie-Fokus), und schaltet Polestar von sich aus um, holt er den Reiter zurück. Wählst du selbst einen anderen Reiter, ist der feste Weg aufgehoben. Er überlebt /reload.
- **Fundorte:** Kräuter, Erz, Fischschwärme und Stoff zeigen die dichtesten Fundstellen im Gebiet, Leder die besten Gebiete und Mobs.
- **Beute ansehen:** Ein Doppelklick mit der linken Maustaste auf einen Gegner in der Spielwelt oder auf seinen Lebensbalken öffnet außerhalb des Kampfes das Fenster "Sarevoc's und Sirefan's Mob Loot Inspector" (860 mal 560, Goldrahmen mit Titelschild, ziehbar, Esc schließt). Oben stehen der Name des Gegners in Gold und eine graue Infozeile mit Zone, Datenquelle, Stufe, "Wert ~X/Kill", dem Stand der Preise ("AH-Preise von heute, 18:42") und "zeige N von M". Darunter folgen die roten Knöpfe "Seltenheit: ..." (Alle, Weiß+, Grün+, Blau+, Lila+) und "Typ: ..." (Untertypen dieses Gegners) sowie ein Suchfeld; die Filter gelten für die Sitzung. Die Tabelle hat die Spalten Gegenstand, Seltenheit, Stufe, Chance, Kills, Händler, Auktionshaus und Quelle: Ein Klick auf eine Überschrift sortiert (vorgewählt Chance, absteigend), ein zweiter Klick dreht um. Jede Zeile zeigt Symbol mit Rand in der Farbe der Seltenheit, Name mit Untertyp, Chance, ungefähre Kills bis zum Drop, den Preis beim Händler und das günstigste Angebot im Auktionshaus, jeweils mit Wert je Kill (beim Auktionshaus nach der Gebühr) und einem grünen Haken beim besseren, und die Quelle (Forever mit Drops/Kills oder Klassik-Schätzung); Questgegenstände tragen "(Quest)". Ganz oben stehen die Berufsmaterialien, je Beruf ein Block mit Berufssymbol und Name: nur deine eigenen Berufe (golden, mit Band), erst die Hauptberufe, dann Kochen, Erste Hilfe und Angeln. Material von Berufen, die du nicht hast, steht ohne eigenen Block unter "Weitere Beute"; Häute siehst du nur mit Kürschnerei. Danach eine dünne goldene Linie und "Weitere Beute:" mit dem Rest; Sortierung und Filter gelten in jedem Block. Alles unter 0.1 % Chance fasst eine graue Zeile am Ende zusammen ("+ N seltene Gegenstände unter 0.1 %"). Auch Gegner, die nur WoW Forever kennt, zeigen ihre Beute (bei unter 20 Kills mit dem Hinweis "erst N Kills gemessen"). Über einer Zeile zeigt der Tooltip den Gegenstand (mit Umschalt den Vergleich), Umschalt-Klick fügt den Link in den Chat ein, Strg-Klick probiert ihn an. Zwischen den beiden Klicks dürfen bis zu 0,4 Sekunden liegen. Hältst du die Taste, um die Kamera zu drehen, zählt das nicht als Klick. Im Kampf öffnet sich nichts, und ein offenes Fenster schließt sich, sobald er beginnt. Beim Plündern bleibt es zu: Liegt auf einem toten Gegner noch Beute, öffnet der Doppelklick nichts. Bei leeren geht er 20 Sekunden nach dem Kampf oder dem letzten Plündern wieder, bei lebenden Gegnern nach 3 Sekunden. In Dungeons und Schlachtzügen verbirgt das Spiel die Gegner vor Addons. Dort bereitet der SoftGuider die Beute aller Gegner des Dungeons vor, und das Spiel blendet nur die des angeklickten ein. Sortieren, Seltenheit und Suche gehen auch dort, Tooltips, Links und der Filter "Typ" nicht. Fehlen zu einem Gegner die Beutedaten oder sein deutscher Name, steht das im Fenster. Mit installiertem Tnny's Mob Loot bleibt der Betrachter aus, dessen eigenes Fenster gilt dann. Der Knopf "Beste Beute" oben rechts wechselt zu der Liste, was gerade am meisten bringt.
- **Händler oder Auktionshaus:** Unten im Tooltip eines Gegenstands steht, was der Händler zahlt, was im Auktionshaus nach 5 % Gebühr übrig bleibt, was mehr bringt und von wann der Preis ist. Das gilt in der Tasche (für den ganzen Stapel), bei der Beute, beim Würfeln und bei Links im Chat. Gebundenes geht nur zum Händler, und gibt es gerade kein Angebot, steht der letzte Preis mit Datum da. Bei Teilen mit zufälligem Zusatz ("des Adlers") zählt in der Tasche genau dieser Zusatz, sonst steht dort die Spanne vom billigsten bis zum teuersten.
  - *Preise lesen:* Das geschieht von selbst, sobald du das Auktionshaus öffnest, höchstens alle 15 Minuten. Lass es beim ersten Mal offen, bis im Chat "Auktionshaus gelesen" steht, das dauert drei bis vier Minuten. Suchst, kaufst oder verkaufst du selbst, hält das Lesen solange an, ebenso auf der Seite eines anderen Addons. Die Preise gelten für alle deine Charaktere mit gleichem Regelwerk und gleicher Fraktion.
  - *Preise aus dem Netz:* Mit dem [Preisholer](#preise-aus-dem-netz-freiwillig) kennt der SoftGuider die Preise auch ohne Besuch im Auktionshaus. Es gilt immer der neuere Stand, deiner oder der aus dem Netz ([Data by Umbral Market](https://umbralmarket.com/forever)).
  - *Was der Preis sagt:* Er ist das günstigste Angebot zu dem Zeitpunkt, der dabeisteht, kein erzielter Verkaufspreis. Bei Preisen aus dem Netz zählt ein Angebot nicht, das nicht einmal halb so teuer ist wie der Marktwert: Da hat sich meist jemand vertippt, und es gilt der Marktwert. Die Kaution zählt nicht mit, die bekommst du beim Verkauf zurück. Das neutrale Auktionshaus, etwa in Beutebucht, liest der SoftGuider nicht.
- **Beste Beute (Gold):** Eine Liste, was für dich gerade das meiste Gold bringt. Du öffnest sie mit dem Knopf Gold, mit `gold` im Suchfeld oder mit "Beste Beute" im Beutefenster.
  - *Was dasteht:* oben "Allein machbar" mit Gegnern bis eine Stufe über dir, darunter "Im Dungeon" bis fünf Stufen über dir, je bis zu zehn Zeilen. Jede nennt den Gegenstand, was er nach der Gebühr bringt, die Chance, den Wert je Kill, den Gegner und den Ort.
  - *Hinkommen:* Ein Klick auf eine Zeile führt dich mit Polestar hin, bei einem Dungeon zum richtigen Eingang. Ein Rechtsklick zeigt im Beutefenster alles, was der Gegner fallen lässt (nicht neben dem vollen Tnny's Mob Loot).
  - *So wird gerechnet:* Es zählt das günstigste Angebot, aber höchstens das, was wirklich gezahlt wird, und nur, was sich auch verkauft. Diese Zahlen bringt der [Preisholer](#preise-aus-dem-netz-freiwillig) ab 1.1.0 mit. Ohne ihn zählt nur, wovon bei deinem letzten Besuch mindestens 20 Stück im Auktionshaus lagen, denn bei seltenen Angeboten stehen oft Preise, die nie jemand zahlt. Kommst du von einer Fassung vor 1.41.0, öffne es dafür einmal und lass es offen, bis im Chat "Auktionshaus gelesen" steht. Die Chancen sind Schätzungen, meist aus Classic; was seltener als in 0,5 % der Fälle fällt, steht nicht in der Liste. Als Kürschner zählt für dich auch die Haut.
- **Meldungen am oberen Bildrand:** Beide lassen Klicks durch, sperren also nie die Kamera. Unter der Maus bleiben sie stehen und zeigen den Gegenstand.
  - *Wertvolle Beute:* Liegt in der Beute etwas, das nach der Gebühr mindestens 1 Gold bringt, erscheint für 7 Sekunden eine Meldung mit Goldrahmen, dazu eine Zeile im Chat. Beim Würfeln kommt sie sofort und bleibt, bis entschieden ist. Zahlt der Händler mehr, steht das dabei, ebenso wenn sich etwas selten verkauft. Was beim Aufheben gebunden wird, zählt nicht.
  - *Lohnende Gegner:* Kommst du an einem Gegner vorbei, der je Kill mindestens dreimal so viel einbringt wie auf deiner Stufe üblich, erscheint eine schmale Meldung mit dem Wert und dem Gegenstand, auf den es ankommt. Erkannt wird er am Lebensbalken, unter der Maus, als Ziel oder daran, dass ein bekannter Platz höchstens 60 Meter entfernt ist. Dieselbe Art kommt erst wieder, wenn du ihr 15 Minuten nicht begegnet bist. In Dungeons, im Flug und als Geist ist Ruhe.
  - *Grenzen und Platz:* In den Einstellungen öffnet "Grenzen und Platz festlegen ..." ein kleines Fenster. Zwei Regler bestimmen, ab wann gemeldet wird, und solange es offen ist, stehen zwei Muster da, die du an ihren Platz ziehst.
- **Ausrüstung (Rüstungsfigur):** Ein Klick auf die große Figur öffnet das Fenster "Ausrüstung" (Esc schließt), eine Zeile je Platz: links, was du trägst, daneben zwei Sichten auf das, was besser wäre.
  - *Kopf:* Stufe, Klasse und Talentlinie, bei zwei Skillungen auch, welche gerade gilt ("Frost, sekundäre Skillung"), bis zu welcher Stufe Vorschläge kommen (deine plus 3) und ab welcher Chance Beute zählt (5 %). Rechts daneben steht, wie viele Teile verzaubert sind und welche Plätze noch fehlen.
  - *Getragen und Verzauberung:* das Teil, darunter golden die Verzauberung ("Verzaubert:" oder "Rüstungsset:"), rot "nicht verzaubert" oder, wenn sie sich leicht nachholen lässt, ein Berufssymbol und rot "Verzauberung fehlt" oder "Rüstungsset fehlt" mit dem Weg dahin: Rüstungsset in der Tasche, Rezept bekannt oder Rüstungsset herstellbar. Unter der Maus stehen die Möglichkeiten; ob du das Material hast, wird nicht geprüft. Schildhand und Fernkampf zählen nur, wenn dort etwas sitzt, das sich verzaubern lässt. Bei Schamane, Paladin und Druide heißt der letzte Platz Relikt. Lädt das Spiel ein Teil noch, etwa kurz nach dem Einloggen, steht solange der Name aus Polestars Daten da, und das Fenster füllt sich von selbst.
  - *Zwei Sichten:* Hast du zwei Skillungen, gehört je eine Sicht zu einer davon, etwa "Frost im Raid" und "Arkan solo". Mit nur einer zeigen sie dieselbe Skillung in der Gruppe und allein: "Für den Raid" (ab Stufe 60, darunter "Für Dungeons") und "Fürs Solospielen". Links steht immer, was gerade gilt, darüber "aktiv, gilt für Taschenpfeile und Tooltips": Danach richten sich auch die Pfeile in den Taschen, die Werte in den Tooltips und die grüne Figur. Rechts steht die andere Sicht, darüber "gerade nicht aktiv". Wechselst du die Skillung, tauschen die beiden die Seiten, ebenso, wenn du mit dem Knopf unten rechts zwischen Gruppe und solo umstellst und nur eine Skillung hast.
  - *Oben in jeder Sicht, was du schon hast:* das beste Teil aus Taschen oder Bank, etwa "Anziehen: [Name] +15 % aus der Tasche", mit "wenn verzaubert", falls es erst dann besser ist, oder "Ab Stufe 57: [Name]". Lohnt sich nichts, steht grau "nichts Besseres im Besitz" da, dahinter das nächstbeste Teil.
  - *Darunter, was sich zu holen lohnt:* "Holen: [Name]" mit dem Gewinn und der Quelle: "Beute:" (Gegner, Ort, Chance), "Quest:", "Händler:" (Preis, "begrenzt") oder "Selbst herstellen:" (nur ein Rezept, das du kennst). Es muss auch das Teil im Besitz übertreffen. Unter der Maus stehen die besten drei; ein Klick auf einen Quest-Vorschlag führt Polestar dorthin.
  - *Gewinn:* der Zuwachs gegenüber dem Getragenen, "freier Platz" oder "nicht vergleichbar" bei Schmuck, der nur über einen Effekt wirkt.
- **Vorgeschlagen wird nur, was es in WoW Forever schon gibt:** Was aus noch geschlossenen Raids stammt (Geschmolzener Kern, Pechschwingenhort, Zul'Gurub, beide von Ahn'Qiraj und Naxxramas), von Weltbossen oder von Händlern, die einen Rang im Kampf gegen Spieler verlangen, bleibt draußen. Quests, die Ruf verlangen, kommen erst dazu, wenn du ihn hast. "? %" heißt: Spieler haben das Teil dort schon gefunden, aber die Chance kennt noch niemand. Die Beute der neuen Raids Hügelgrabtiefen und Hyjalgipfel fehlt noch in Polestars Daten; sie erscheint von selbst, sobald sie dort steht.
- **So wird gerechnet:** Jeder Wert eines Teils bekommt Punkte nach deiner Talentlinie (Intelligenz zählt für einen Arkan-Magier etwa doppelt so viel wie für einen Feuer-Magier), und danach, wofür die Skillung da ist: solo zählt auch, wie schnell Mana und Gesundheit zurückkommen, im Raid vor allem, was gegen einen Boss hilft. In der Gruppe gilt ab Stufe 60 der Raid, darunter der Dungeon. Von zwei Skillungen ist die erste, die weder schützt noch heilt, die zum Solospielen, die andere die für die Gruppe. Der Knopf unten rechts im Fenster stellt die aktive Skillung um. Trefferchance zählt nur, bis nichts mehr danebengeht: mit Waffen und mit Zaubern solo bis 5 und 4 %, im Dungeon bis 6 und 6 %, im Raid bis 8 und 17 %, gerechnet mit allem, was du trägst, und den üblichen Talenten deiner Linie. Verzauberungen zählen mit: das Getragene und deine eigenen Teile so, wie sie sind, Vorschläge so, als wären sie verzaubert wie dein Teil. Unter 3 % Unterschied heißt es "etwa gleich gut". Den ganzen Rechenweg zeigt der Tooltip, dort steht auch, was die andere Sicht von dem Teil hält. Was nur als Effekt wirkt ("Chance bei Treffer", "Benutzen", manche Verzauberungen), hat keinen festen Wert und zählt nicht mit; auch das steht dort.
- **Wann gerechnet wird:** Im Hintergrund, nur außerhalb des Kampfs, höchstens alle 30 Sekunden und je Bild nur etwa 3 Millisekunden, damit nichts ruckelt. Wechselst du die Skillung, rechnet das Fenster sofort neu, im Kampf gleich danach; bis dahin zeigt es nur das Getragene. War die Bank noch nie offen, steht unter der Tabelle "Bank noch nicht gesehen - einmal die Bank öffnen."; Teile dort zählen mit ihrer Verzauberung, sobald die Bank mit dieser Fassung einmal offen war. Rezepte lernt der SoftGuider, solange ein Berufsfenster offen ist, also öffne deine Berufe einmal.
- **Die Figur selbst** ist die Rüstungsfigur des Spiels, zur Laufzeit aus dessen Teilen gelesen, keine mitgelieferte Grafik. Grün leuchtet, wofür du ein besseres Teil besitzt oder als Questbelohnung bekommen kannst. Hals und Schmuck leuchten an der Brust, der Umhang an den Schultern, Ringe und Waffen an den Händen. Der Tooltip nennt die Plätze.
- **Navi-Protokoll:** Der SoftGuider merkt sich still die letzten 30 Ziele von Polestars Pfeil, mit Gebiet, Koordinate und deinem Standort, und prüft, ob die Koordinate wirklich im eingetragenen Gebiet liegt. Liegt sie woanders, steht eine Zeile im Chat (nicht im Kampf). Das Protokoll steht nach einem /reload in den SavedVariables (`SarevocSoftGuiderDB.navlog`) und dient der Fehlersuche bei der Navigation.
- **Mit anderen Addons:** Leder, Stoff und Gold brauchen **Tnny's Mob Loot** nicht mehr: Ein Auszug seiner Daten steckt im SoftGuider (`MobData.lua`). Ist Tnny's Mob Loot installiert, nimmt der SoftGuider dessen volle Daten und lässt seinen eigenen Beute-Betrachter (Doppelklick auf einen Gegner) aus. Gold rechnet mit den Preisen, die der SoftGuider im Auktionshaus gelesen oder aus dem Netz bekommen hat. Was darin noch nie vorkam, nimmt er von Auctionator, wenn es da ist. Ausrüstung nutzt **Polestars Ausrüstungsdaten**, wenn Polestar sie hat. Fehlt etwas davon, erscheint ein Hinweis im Chat, sonst passiert nichts.
- **Bestand und Bank:** Bei jedem Bankabruf merkt sich der SoftGuider, was auf der Bank liegt (gilt bis zum nächsten Abruf). Leder, Kräuter, Erz, Stoff, Freitext und Ausrüstung nennen den Bestand in Taschen, Bank und bei deinen anderen Charakteren.
- **Knopf Gruppe:** Führt zu einem Gruppenmitglied. Im selben Gebiet folgt Polestars Pfeil ihm, sonst führt Polestar zu der Stelle, an der es beim Klick war. Bei mehreren Mitgliedern erscheint eine Liste.
- **Knopf "Zum Gruppenmitglied im Ziel":** Steht immer ganz hinten in der Reihe und führt zu dem Mitglied, das du als Ziel angewählt hast, sonst wie der Knopf Gruppe. Ohne Gruppe meldet der Klick das im Chat.
- **Rotes X "Auswahl aus":** Steht immer als letzter Knopf in der Reihe, auch bei eigener Auswahl. Ein Klick schaltet jede Route aus, damit du frei neu wählen kannst: alle Reiter in Polestar, feste Wege, Abgeben, Vorquests und Dungeon, den Questie-Fokus, die verfolgte Quest, das Ziel auf der Karte und den Pfeil von TomTom. Durch dein Gebiet führt danach wieder "Gebiet prüfen", die geschlossenen Reiter stehen in Polestar unter "Zuletzt geschlossen". Mitten im Kampf gehen Questie-Fokus, verfolgte Quest und Kartenziel erst nach dem Kampf aus. Der Weg zur Leiche und weitere Wegpunkte von TomTom bleiben.
- **Jäger:** Nur bei Jägern drei weitere Knöpfe: **Munition** (die beste zu Waffe und Stufe), **Tierfutter** (zu Diät und Stufe des Tiers) und **Zähmen** (Ziel ansehen: Familie, Fähigkeiten, Einschätzung).

### Minimap-Knopf und Menü

- **Knopf:** Am Rand der Minimap sitzt ein Knopf mit dem Symbol einer Landkarte. Mit der linken Maustaste ziehst du ihn am Rand entlang an eine andere Stelle; sie gilt für das ganze Konto. `/softguider minimap` blendet ihn aus und wieder ein.
- **Menü:** Ein Klick öffnet es, ein zweiter Klick oder Esc schließt es. Es hat die Aktionen der Knopfleiste: Gebiet prüfen, Nächstes Gebiet (auf Stufe 60 "Meine Ziele"), Abgeben, Flugmeister, Neu laden und Gebiet prüfen, die Spielweise (Automatik, Solo spielen, Gruppe, Dungeon), die Schnellsuche (Leveln, Ausrüstungs-Upgrade, Klassenquests, Gasthaus, Gruppenmitglied), die Haken "Knopfleiste anzeigen", "Zeichen und Pings anzeigen", "Pfeil im Dungeon", "Kanalknöpfe am Chatfenster" und "Emote- und Textknöpfe am Chat" und die Einstellungen. Ist JuPolestar aktiv, steht dort nur ein Hinweis.

### Zeichen und Pings

- **Leiste:** Eine kleine Leiste zeigt oben die acht Zielmarkierungen (Totenschädel bis Stern) und "Alle Zeichen entfernen", darunter die vier Pings Warnung, Angriff, Unterstützung und Unterwegs. Zu sehen sind nur die Symbole, ohne Kästchen und ohne Hintergrund.
- **Zeichen:** Ziel wählen und klicken, auch im Kampf. Noch ein Klick auf dasselbe Symbol nimmt das Zeichen wieder weg. Im Schlachtzug markieren nur Leiter und Assistenten.
- **Am Gegner:** Sind die Lebensbalken über Gegnern an, steht ein gesetztes Zeichen groß und mittig über dem Gegner, über seinem Namen und deinen Schwächungszaubern, auch wenn das Spiel den Namen gerade nicht zeigt. Das Spiel selbst hängt es klein links an den Balken. Über feindlichen Spielern mit Lebensbalken zeigt das Spiel kein Zeichen.
- **Pings:** Ein Klick pingt dein Ziel an, auch im Kampf. Ohne Ziel klickst du danach in die Welt, auf eine Stelle oder einen Gegner; Esc bricht das ab. Im Kampf braucht ein Ping ein Ziel. Wo der Ping am Gegner steht, legt das Spiel fest, ein Addon kann ihn nicht versetzen.
- **Verschieben:** Ist die Maus auf der Leiste, erscheint links ein kleiner Griff, an dem du sie ziehst, nur nicht im Kampf. Der Platz gilt für das ganze Konto.
- **Einstellen:** Ein Rechtsklick auf den Griff öffnet ein kleines Fenster, auch im Kampf. Dort stellst du ein, wie transparent die Symbole der Leiste sind (0 bis 80 %) und ob das Zeichen groß über dem Gegner steht, und kommst zu allen Einstellungen.
- **Ausschalten:** Der Haken "Zeichen und Pings anzeigen" im Menü am Minimap-Knopf und in den Einstellungen blendet sie aus und wieder ein.

### Kanalknöpfe am Chatfenster

- **Knöpfe:** Unter dem Eingabefeld des Chats stehen kleine Knöpfe: **/s** (Sagen), **/p** (Gruppe), **/ra** (Schlachtzug), **/g** (Gilde), **/w** (antwortet dem, der dich zuletzt angeflüstert hat) und einer für jeden deiner nummerierten Kanäle, etwa **/1** Allgemein und **/2** Handel. Jeder hat die Farbe seines Kanals.
- **Klick:** Er stellt das Eingabefeld auf diesen Kanal und öffnet es, du schreibst sofort los. Schon getippter Text bleibt stehen. Hervorgehoben ist der Kanal, in den deine nächste Nachricht geht, auch wenn du ihn mit der Tastatur gewechselt hast: heller und unterstrichen, mit eingeschaltetem Hintergrund ganz in seiner Farbe.
- **Blass:** So sieht aus, was gerade nicht geht, etwa /p ohne Gruppe. Unter der Maus steht, warum.
- **Mit der Gruppe wechseln:** Betrittst du eine Gruppe, springt der Kanal einmal auf /p (im Schlachtzug auf /ra), beim Verlassen zurück auf /s. Danach gilt, was du selbst wählst; schreibst du beim Verlassen gerade in der Gilde oder jemandem privat, bleibt das so. Tippst du in dem Moment, wartet der Wechsel, bis das Eingabefeld zu ist.
- **Auswählen:** Ein Rechtsklick auf einen Knopf öffnet ein kleines Fenster. Dort hakst du an, welche Knöpfe du willst. **/y** zum Schreien und die Kanäle zur Verteidigung sind ab Werk aus. Darunter wählst du den Platz: unten links am Eingabefeld oder oben rechts neben den Reitern. Ist unten kein Platz, etwa wegen einer Aktionsleiste, stehen die Knöpfe von selbst oben. Im selben Fenster schaltest du den Wechsel mit der Gruppe ab und stellst den Hintergrund ein: ab Werk ist er ganz durchsichtig, bei 0 % sind die Knöpfe voll gefüllt.
- **Im Bosskampf:** Das Spiel sperrt dort Nachrichten, an denen ein Addon mitgeschrieben hat. Die Knöpfe stellen deshalb nur den Kanal ein; das Feld öffnet dein Klick selbst, geschrieben und gesendet wird wie immer von dir. Bleibt das Feld einmal zu, steht am Knopf, dass du Enter drücken sollst.
- **Ausschalten:** Der Haken "Kanalknöpfe am Chatfenster" im Menü am Minimap-Knopf und in den Einstellungen blendet sie aus und wieder ein.

### Emote- und Textknöpfe am Chatfenster

- **Bilder:** Oben am Chat, rechts neben den Reitern, stehen kleine Bilder in Reihen zu zwölf, ab Werk 24: neun Emotes wie winken, danken oder klatschen und 15 kurze Texte wie "Bin bereit.", "Wartet bitte kurz." oder "Mana knapp.". Ein Klick sendet das Emote oder den Text. Unter der Maus steht, was gesendet wird und wohin.
- **Auswählen:** Welche Bilder auf der Leiste stehen, hakst du in einer Liste an. Sie öffnet sich in den Einstellungen mit "Emotes auswählen ..." oder nach einem Rechtsklick auf ein Bild mit "Emotes und Texte auswählen ...". Zur Wahl stehen 59 Emotes, geordnet danach, ob deine Figur dazu spricht, sich bewegt oder nur eine Zeile im Chat erscheint, und daneben deine Texte. Ohne Haken fehlt der Knopf, und die übrigen rücken auf. Ein Text behält dabei Bild und Wortlaut. "Eigener Text ..." legt einen neuen an. Auf die Leiste passen 36 Knöpfe.
- **Verschieben:** Links vor der obersten Reihe steht ein goldenes Pfeilkreuz, es ist immer zu sehen. Zieh daran mit der linken Maustaste, dann geht die ganze Leiste mit, und die Stelle bleibt gespeichert. Ein Rechtsklick darauf öffnet das Fenster zum Festlegen. Dort bringt "Leiste wieder an den Chat setzen" sie zurück. Im Kampf lässt das Spiel kein Verschieben zu.
- **Deutsch oder Englisch:** Die Flagge neben dem Pfeilkreuz zeigt, in welcher Sprache die Textknöpfe senden. Ein Klick wechselt sie, auch im Kampf. Senden sie Englisch, steht unter der Maus zusätzlich, was der Text auf Deutsch heißt. Emotes bleiben, wie sie sind, die übersetzt das Spiel selbst. Das Fragezeichen bittet um einfaches Englisch und sendet deshalb immer Englisch.
- **Selbst festlegen:** Ein Rechtsklick auf ein Bild öffnet ein kleines Fenster, ebenso der Knopf "Bilder und Texte festlegen ..." in den Einstellungen. Oben wählst du den Knopf, darunter schreibst du den Text auf Deutsch und auf Englisch und suchst dir eines von 75 Bildern aus. Es gilt sofort und für alle deine Charaktere. Bleibt eines der beiden Felder leer, geht immer der andere Text hinaus. Zu einem eigenen deutschen Text trägst du das Englische selbst ein. "Diesen Platz leeren" löscht Bild und Text, "Diesen Platz wie ab Werk" holt zurück, was dort anfangs stand.
- **Was hineindarf:** ein Emote wie `/winken`, ein Text, ein Text mit festem Kanal wie `/p Bin bereit.`, `/g Moin` oder `/2 Suche Leder`, oder ein anderer Befehl des Spiels. Ein Text ohne Schrägstrich geht in den Kanal, den die Kanalknöpfe gerade hervorheben. Kennt das Spiel einen Befehl nicht, steht das rot im Fenster, mit ähnlichen Emotes als Vorschlag.
- **Platz:** Solange du die Leiste nicht verschiebst, geht sie mit dem Chatfenster mit. Reichen die Reiter bis zu den Bildern, steht sie eine Zeile höher, und in einem schmalen Chat bricht jede Reihe um. Kanalknöpfe, die auch oben stehen, rücken darüber.
- **Im Kampf:** Die Bilder senden auch im Kampf. Im Bosskampf lässt das Spiel Texte von Knöpfen nur in Kanälen zu, die Außenstehende nicht mitlesen, also in Gruppe und Schlachtzug. Was du im Kampf anhakst oder an Bild und Text änderst, gilt gleich danach.
- **Ausschalten:** Der Haken "Emote- und Textknöpfe" im Menü am Minimap-Knopf und in den Einstellungen blendet sie aus und wieder ein.

### Spezialisierung automatisch

Der SoftGuider schaut, welchen Talentbaum ein Charakter spielt (den mit den meisten Punkten), und lässt Polestar danach arbeiten: Ausrüstung wird für diese Spezialisierung bewertet, die Talentwahl folgt ihr. Einmal je Charakter und Polestar-Profil stellt er dazu in Polestar die Ausrüstungs-Spezialisierung und die Talentwahl auf "automatisch"; danach folgt Polestar selbst jeder Änderung. Wählst du später in Polestar etwas anderes, bleibt das stehen. Beim Einloggen und wenn sich die Talentpunkte ändern, meldet der SoftGuider einmal im Chat: "Erkannt: <Klasse>, <Spezialisierung>". Abschalten lässt es sich auf der Einstellungsseite unter "Spezialisierung automatisch erkennen" (ab Werk an); ausgeschaltet ändert der SoftGuider nichts und nimmt nichts zurück.

Dazu kommen:

- **Merkliste:** Abgebrochene Quests und schon erledigte wiederholbare Quests schlägt der SoftGuider nicht
  wieder vor. Nimmst du eine davon selbst wieder an, ist sie vergessen.
- **Questie-Fokus:** Fokussierst du im Questie-Tracker eine Quest (das Symbol links vom Questtitel), führt
  Polestar sofort dorthin, etwa zum Abgeben einer alten fertigen Quest. Danach geht es zurück zum vorigen Guide.
- **Quest in den Chat:** Ein Doppelklick auf eine Quest in Questies Liste schreibt sie als Link in den Kanal, in den
  auch deine nächste Nachricht ginge (die Kanalknöpfe heben ihn hervor). Ein einfacher Klick tut weiter, was in
  Questie eingestellt ist; öffnet er die Karte, erscheint sie 0,2 Sekunden später. Im Bosskampf nimmt das Spiel keine
  Nachricht von einem Addon an. Abschalten: der Haken "Quest per Doppelklick in den Chat" in den Einstellungen.
- **Quests im Questlog:** Was du schon angenommen hast, zählt für sein Gebiet mit, auch bei "Gebiet prüfen" und
  "Nächstes Gebiet" ("3 im Questlog"). Im Gebiet-Reiter stehen solche Quests als eigener Schritt mit den Zielen
  und der Abgabe; der Reiter baut sich nach Annehmen, Abgeben und Abbrechen von selbst neu.
- **Bibliotheksbücher in der Nähe:** Liegt ein offenes Buch weniger als rund 275 Meter entfernt, meldet der
  SoftGuider es einmal im Chat, mit Entfernung, Richtung und Abgabeort. Im Gebiet-Reiter steht es als erster
  Schritt, solange es näher als rund 410 Meter liegt. Buchquests der Bibliothekare und Magierlehrer kommen sonst
  erst vor, wenn das Buch in deinen Taschen liegt.
- **Ein Reiter je Gebiet:** Hat Polestar für das Gebiet schon eine eigene Route offen, nimmt der SoftGuider
  diese, statt einen zweiten Reiter zu öffnen. Es gibt höchstens einen Gebiet-Reiter des SoftGuiders. Läuft
  ein Gebiet, schließen die anderen Reiter, bei jeder Gebietsprüfung und nach dem Einloggen; Polestar hält sie
  unter "Zuletzt geschlossen" bereit. Einen eigenen Guide beim Einloggen (etwa den ersten Guide deines Volkes) lädt
  Polestar nicht mehr; zurückholen kannst du das in Polestar unter Willkommen, "Load a guide for me when I log in".
- **Fertige Guides gehen zu, höchstens zwei Reiter:** Ist ein Guide fertig, schließt der SoftGuider seinen Reiter
  nach etwa vier Sekunden, nie im Kampf, und sagt es im Chat. Das gilt auch für Guides, die du selbst in Polestar
  gestartet hast. Offen bleiben höchstens zwei Reiter: der aktive und einer daneben, und zwar der feste Weg, die
  Abgaberunde, die Vorquests oder das gespielte Gebiet, sonst der zuletzt benutzte. Ein fertiger Guide bleibt offen,
  solange Polestar nach dem nächsten Guide fragt, solange sein Dungeon-Reiter noch Quests zum Abgeben hat, und wenn
  du ihn zum Ansehen öffnest. Alles Geschlossene steht in Polestar unter "Zuletzt geschlossen". Abschalten lässt es
  sich in den Einstellungen mit "Reiter automatisch schließen".

### Aufwertung in der Tooltip-Zeile ohne ForeverLevelingBiS

Polestar 0.5.0 zeigt "+X Aufwertung / Abwertung" und bewertet Ausrüstung nur über das Addon ForeverLevelingBiS. Ohne dieses Addon springt der SoftGuider ein: Die Datei `Bewertung.lua` legt einen Ersatz der Schnittstelle an, der mit den Gewichten und der Wertung von Polestar 0.4.5.2 rechnet, für Raids mit denen von PoleSim. Die Tooltip-Zeile, der Ausrüstungsknopf und die Gear-Suche gehen damit wieder. Ist ForeverLevelingBiS installiert, bleibt der Ersatz aus und das echte Addon antwortet. Polestar nennt die Quelle weiter "Forever Leveling BiS", das lässt sich ohne Änderung an Polestar nicht ändern. Herkunft und Lizenz stehen in `THIRD-PARTY-NOTICES.md`.

## In der Gruppe

- Eine Quest zählt nur, wenn sie für keinen in der Gruppe grau ist und für keinen zu hoch.
- In der Automatik zählen in einer Gruppe auch Elite- und Gruppenquests. Quests, die ein Mitspieler schon im
  Questlog hat, stehen vorn in der Route.
- Wählt der Gruppenführer ein Gebiet, bekommen Mitspieler, die den SoftGuider ab Fassung 1.1.0 haben, die Frage
  "Mitmachen?". Ein Ja öffnet bei ihnen dasselbe Gebiet.

## Einstellungen

Über das Zahnrad in der Knopfleiste oder unter Spielmenü - Optionen - AddOns - "Sarevoc's PoleStar SoftGuider". Fährst du mit der Maus über eine Zeile,
erklärt ein Tooltip, was sie tut und was empfohlen ist. Ab Werk steht alles auf den empfohlenen Werten, der Knopf
"Empfohlene Einstellungen" stellt sie wieder her. Unter dem Titel der Seite steht grau die installierte Fassung, etwa
"Version 1.16.0".

Die meisten Zeilen gibt es je Spielweise einzeln, in drei Spalten **Solo**, **Gruppe** und **Gildengruppe**:

| Bereich | Was sich einstellen lässt |
| --- | --- |
| Quests suchen | allein machbare, Elite- und Gruppen-, Dungeonquests; Quests der Mitspieler zuerst; Stufe passt für alle; höchstens Stufen über mir (Solo 3, Gruppe 4) |
| Gebiet | besseres Gebiet vorschlagen; abgespielt ab 75 % erledigt; mindestens 5 passende Quests; auch andere Kontinente; neues Gebiet selbst prüfen (ab Werk aus) |
| Gruppe | als Gruppenführer Gebiet vorgeben; "Mitmachen?" fragen; Vorgabe ohne Frage übernehmen (ab Werk aus); Polestar wartet auf Mitspieler |
| Polestar | Profil je Spielweise; was Polestar mit Gruppenquests und abgebrochenen Quests tut |

Je Charakter: die Knopfzeile (automatisch oder von Hand gewählt). Für alle gemeinsam: Dungeon-Vorquests im Gebiet zeigen, Reiter automatisch schließen (fertige Guides, höchstens zwei Reiter, Gebietswechsel), dabei die Levelroute behalten, doppelte Reiter beim
Einloggen schließen, Merkliste, Questie-Fokus, auf Stufe 60 Ziele statt Erfahrung zeigen, Pfeil im Dungeon, Quest per Doppelklick in den Chat, Knopfleiste anzeigen, Zeichen und Pings anzeigen, Kanalknöpfe am Chatfenster, Emote- und Textknöpfe am Chatfenster samt Auswahl, Bildern und Texten, Preise im Auktionshaus lesen, Händler oder Auktionshaus im Tooltip, Preise aus dem Netz übernehmen, wertvolle Beute und lohnende Gegner melden samt Grenzen und Platz und wie viele Meldungen im Chat erscheinen.

## Voraussetzungen

- World of Warcraft mit dem Classic-Client von WoW Forever
- [Polestar](https://github.com/Polestar-Guides/polestar) (Pflicht)
- Questie (freiwillig, für den Questie-Fokus und den Doppelklick in seiner Liste)
- Tnny's Mob Loot ist nicht mehr nötig (ein Auszug seiner Daten ist eingebaut; ist das Addon da, hat es Vorrang), Auctionator (freiwillig, die Preise im Auktionshaus liest der SoftGuider selbst)
- SoftGuider Preisholer (freiwillig, für Preise aus dem Netz; liegt mit im Download, braucht Windows 10 oder 11 mit 64 Bit)

## Installation

Du brauchst zwei Addons: zuerst Polestar, dann den SoftGuider.

### 1. Den AddOns-Ordner finden

Die Addons von WoW Forever liegen im Spielordner unter `_forever_\Interface\AddOns`. Bei einer
Standardinstallation ist das:

```
C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns
```

Liegt dein Spiel woanders: In der Battle.net-App das Spiel wählen, auf das Zahnrad neben "Spielen" klicken
und "Im Explorer anzeigen" wählen. Dort in `_forever_\Interface\AddOns` wechseln. Fehlen die Ordner
`Interface` oder `AddOns`, leg sie einfach an.

### 2. Polestar installieren

Auf der Seite von [Polestars neuester Fassung](https://github.com/Polestar-Guides/polestar/releases/latest) unten bei
"Assets" die Datei `Polestar-<Fassung>.zip` laden (rund 80 MB, nicht "Source code") und nach Polestars
Anleitung installieren. Danach liegt in `AddOns` ein Ordner `Polestar`.

### 3. Den SoftGuider installieren

1. Ganz oben auf **"SarevocSoftGuider.zip herunterladen"** klicken. Die Datei `SarevocSoftGuider.zip`
   landet in deinem Download-Ordner.
   Nicht den grünen Knopf "Code" und nicht "Source code" nehmen: Darin stecken Entwicklerdateien, und der
   Ordner heißt so, dass WoW ihn nicht lädt.
2. Die ZIP im Download-Ordner doppelt anklicken. Windows öffnet sie wie einen Ordner, darin liegen die
   Ordner `SarevocSoftGuider` und `SoftGuider-Preisholer` und die Kurzanleitung `Zuerst lesen.txt`.
3. Beide Ordner mit der Maus in den AddOns-Ordner ziehen. Am einfachsten mit zwei
   Explorer-Fenstern nebeneinander: links die geöffnete ZIP, rechts `AddOns`. `SoftGuider-Preisholer` stört WoW
   dort nicht. Willst du keine Preise aus dem Netz, genügt `SarevocSoftGuider`.
4. Nachsehen, ob es stimmt. Richtig ist:

   ```
   AddOns\SarevocSoftGuider\SarevocSoftGuider.toc
   ```

   Liegt dazwischen ein Ordner zu viel, etwa `AddOns\SarevocSoftGuider\SarevocSoftGuider\...` (das passiert
   leicht mit "Alle extrahieren"), dann den Ordner `AddOns\SarevocSoftGuider` wieder löschen und Schritt 2
   und 3 noch einmal machen.

### 4. Im Spiel einschalten

1. WoW starten. Läuft es schon, ganz beenden und neu starten: Ein neues Addon erkennt das Spiel nur beim
   Start.
2. In der Charakterauswahl unten links auf "AddOns" klicken.
3. "Polestar" und "Sarevoc's PoleStar SoftGuider" anhaken. Steht eines davon als veraltet da, oben
   "Veraltete AddOns laden" anhaken.
4. Einloggen. Unter dem Polestar-Fenster erscheinen die Knöpfe des SoftGuiders.

### Preise aus dem Netz (freiwillig)

Ein Addon kommt nicht selbst ins Netz. Das übernimmt der **SoftGuider Preisholer**, ein kleines Programm für Windows. Es liegt mit
im Download:

1. WoW beenden.
2. In `AddOns` den Ordner `SoftGuider-Preisholer` öffnen, den du bei der Installation mit hineingezogen hast. Er darf auch
   woanders liegen, nur nicht in der ZIP bleiben: Von dort findet ihn Windows später nicht wieder.
3. Darin `SoftGuider-Preisholer.exe` starten. Windows warnt beim ersten Mal, weil die Datei nicht signiert ist:
   "Weitere Informationen", dann "Trotzdem ausführen".
4. Er findet den WoW-Ordner selbst, holt die Preise und legt sie als kleines Addon `SarevocSoftGuider_Preise` neben
   den SoftGuider. Danach WoW starten.

Ab dann holt er jede Stunde neue Preise, solange WoW läuft. Es gibt sie zu jeder vollen Stunde, gut 20 Minuten später sind sie
abrufbar. Seltener geht auch: Unter "Beim Spielen nachschauen" stehen alle 2, 3 oder 6 Stunden und nur beim Start von WoW.
Schließt du sein Fenster, arbeitet er neben der Uhr weiter. Schaltest du "Mit Windows starten" ein, musst du nicht mehr an ihn
denken.

**Im Spiel kommen neue Preise von selbst an**, beim Einloggen und danach etwa eine halbe Stunde nach jeder vollen Stunde. Der
Chat meldet dann "Preise aus dem Netz übernommen". Im Kampf wartet der SoftGuider damit. Das reicht für acht Listen am Stück,
danach steht unten im Tooltip und in "Beste Beute", dass `/reload` die nächsten holt. Warst du selbst im Auktionshaus und sind
deine Preise neuer als die Liste, bleiben deine, auch das steht im Chat. `/softguider ah` sagt, wann die nächste Liste kommt.

Dafür legt der Preisholer acht kleine Addons an, "Sarevoc's PoleStar SoftGuider - Preise, Nachschub 1" bis "8". Lass sie in der
Addon-Liste angehakt. Sie wirken ab dem nächsten Start von WoW.

Seit 1.1.0 bringt er auch mit, was sich verkauft und zu welchem Preis. Davon leben die Liste "Beste Beute" und die
Meldungen: So steht dort nichts, was zwar teuer angeboten wird, aber keiner kauft.

Welches Auktionshaus das richtige ist, sagt ihm der SoftGuider ab dem ersten Ausloggen oder `/reload`; bis dahin nimmt
er EU, Normal, Allianz. Unter "Erweitert:" kannst du es selbst festlegen, ebenso den WoW-Ordner. Für Hardcore gibt es
keine Liste, dort gelten nur deine eigenen Preise.

Die Preise stammen von einem privaten Dienst, der Blizzards Auktionsdaten für WoW Forever stündlich aufbereitet:
**[Data by Umbral Market](https://umbralmarket.com/forever)**. Der Preisholer fragt ihn etwa einmal je Stunde, nämlich
einmal je neuem Stand, und schickt nur Region, Realm-Art und Fraktion mit, keinen Namen und kein Konto.

### Update

1. WoW beenden.
2. Den Ordner `AddOns\SarevocSoftGuider` löschen.
3. Über den Link ganz oben die neue ZIP laden und den Ordner `SarevocSoftGuider` daraus genauso nach `AddOns` ziehen wie oben.
4. WoW starten.

Merkliste und Einstellungen bleiben erhalten: Sie liegen nicht im Addon-Ordner, sondern in WoWs Ordner `WTF`.

Den Preisholer brauchst du nur neu, wenn in `Zuerst lesen.txt` eine neuere Fassung steht als unten rechts in seinem Fenster
(zuletzt 1.3.0, seit SoftGuider 1.43.0). Dann Rechtsklick auf sein Zeichen neben der Uhr, "Beenden", seinen Ordner durch den
neuen ersetzen und ihn starten, bevor du WoW startest. Vergisst du das Beenden, sagt es dir der neue. Seine Einstellungen
bleiben. Ab 1.3.0 löst jede neue Fassung die ältere von selbst ab.

### Entfernen

Den Ordner `AddOns\SarevocSoftGuider` löschen, mit dem Preisholer auch `AddOns\SarevocSoftGuider_Preise` und die acht Ordner
`SarevocSoftGuider_Preise1` bis `8`. Im Preisholer vorher "Mit Windows starten" ausschalten und ihn beenden, dann seinen Ordner
löschen. Die Polestar-Profile "Gilde" und "Gruppe", die der
SoftGuider angelegt hat, bleiben in Polestar und lassen sich dort löschen.

### Wenn es nicht klappt

- **Der SoftGuider fehlt in der Addon-Liste:** Der Ordner heißt anders als `SarevocSoftGuider` oder liegt
  eine Ebene zu tief (Schritt 4), oder WoW lief beim Hineinziehen noch.
- **Keine Knöpfe unter dem Polestar-Fenster:** Ist Polestar eingeschaltet? Die Knöpfe erscheinen, sobald
  das Polestar-Fenster offen ist.
- **Sterne nur auf der Minimap, nicht auf dem Boden:** Seit 1.49.0 stellt der SoftGuider die Bodenspur und Polestars vollen
  Modus in jedem Profil einmal ein. Hast du danach den Lite-Modus gewählt, fehlt sie, denn darin zeichnet Polestar keine.
  Das steht dann auch im Chat, und `/polestar full` schaltet zurück. Fehlt sie im Vollmodus immer noch, muss in der
  Addon-Liste "Polestar-Bodenspur" stehen und angehakt sein. In Dungeons, in Raids und auf Flügen gibt es sie nicht.
- **Kein Pfeil im Dungeon:** Auf der Einstellungsseite muss "Pfeil im Dungeon" angehakt sein, und Polestars eigener Pfeil muss
  eingeschaltet sein. Nach einem Fehler schaltet sich der Pfeil von selbst ab und sagt das im Chat; nach `/reload` läuft er wieder.
- **Keine Preise aus dem Netz:** In der Addon-Liste muss "Sarevoc's PoleStar SoftGuider - Preise" stehen und
  angehakt sein. Fehlt es, lief WoW beim ersten Holen schon: einmal ganz beenden und neu starten. `/softguider ah`
  sagt, von wann die Preise sind und woher.
- **Die Preise bleiben alt, obwohl der Preisholer läuft:** Unten rechts in seinem Fenster steht seine Fassung. Ist sie älter als
  1.3.0, siehe "Update". Sonst starte WoW einmal ganz neu, erst dann kennt es die acht kleinen Addons. Tippe danach
  `/softguider ah`: Da steht, von wann die Preise sind und wann die nächsten kommen. Hilft auch das nicht, sieh in sein
  Fenster: Dort steht, wann er zuletzt nachgesehen hat und wann er es wieder tut.
- **Eine Lua-Fehlermeldung:** bitte unter [Issues](../../issues/new/choose) melden, siehe unten.

## Was beim ersten Start eingestellt wird

Der SoftGuider stellt Polestar einmal so ein, wie es zu ihm passt. Danach lässt er die Einstellungen in Ruhe,
du kannst alles in Polestars Einstellungen wieder ändern.

- Fehlen die Polestar-Profile **"Gilde"** und **"Gruppe"**, legt er sie als Kopie von "Default" an.
- Je Profil einmal, sobald es das erste Mal benutzt wird, die Polestar-Werte aus den Einstellungen: Gruppenquests
  im Profil "Default" überspringen, in "Gilde" machen, in "Gruppe" nachfragen. Abgebrochene Quests holt Polestar
  nicht zurück. In Gruppen wartet Polestar auf die Mitspieler. Änderst du einen dieser Werte auf der
  Einstellungsseite, setzt der SoftGuider ihn neu.
- Entfernungen in Metern: in Polestar (m und km) einmal je Profil, dazu einmal je Charakter in TomToms Pfeil
  und, falls OpenMap geladen ist, unter dem Wegpunktpfeil des Spiels. Die beiden Fremdaddons bekommen nur
  diesen einen Wert; danach kannst du sie dort wieder umstellen.
- Die Ansicht einmal je Profil: transparent, Farbschema Nacht, Größe 85 %, Breite 346, Sternenpfad,
  aufgeräumtes Fenster (kein Hinweis "überlevelt", erledigte Ziele in einer Zeile, ohne Plan-Zeile und ohne
  "Noch offen"), Dungeon-Fenster ohne Hintergrund. Dazu der volle Modus und die Sternenspur auf dem Boden, auch in
  Gebäuden: 65 Yards lang (rund 59 m), 1,3 breit, Sterne in Größe 9, höchstens 240 davon.

## Befehle

| Befehl | Wirkung |
| --- | --- |
| `/softguider` | Zeigt die Lage: Profil, Modus, Anzahl gemerkter Quests |
| `/softguider gebiet` | Wie der Knopf "Gebiet prüfen" |
| `/softguider gebiete` | Wie der Knopf "Nächstes Gebiet"; auf Stufe 60 die Liste "Gebiete mit offenen Quests" |
| `/softguider leeren` | Vergisst alle gemerkten abgebrochenen und wiederholbaren Quests |
| `/way 48 62` | Im Dungeon: Der Pfeil zeigt zu diesen Koordinaten, siehe [Pfeil im Dungeon](#pfeil-im-dungeon). Draußen macht das Polestar |
| `/softguider minimap` | Blendet den Knopf an der Minimap aus oder ein |
| `/softguider ah` | Sagt, wie viele Preise aus dem Auktionshaus gemerkt sind, von wann und ob sie aus dem Netz kommen |

## Gut zu wissen

- Die Texte des SoftGuiders sind deutsch.
- Der SoftGuider verändert Polestar nicht, er benutzt nur dessen Schnittstellen. Er spielt nicht selbst und
  nimmt keine Quests an; das Führen übernimmt Polestar.
- Gespeichert wird nur in WoWs eigenen SavedVariables (`SarevocSoftGuiderDB` je Konto,
  `SarevocSoftGuiderCharDB` je Charakter). Der Preisholer schreibt im Spielordner nur in
  `AddOns\SarevocSoftGuider_Preise` und die acht Ordner `SarevocSoftGuider_Preise1` bis `8`, seine Einstellungen liegen unter
  `%APPDATA%\SoftGuider Preisholer`.

## Fehler melden

Unter [Issues](../../issues/new/choose) gibt es ein kurzes Formular. Hilfreich sind die Fassungen von
SoftGuider und Polestar, was du gemacht hast und gegebenenfalls die Lua-Fehlermeldung.

## Coding

Code von Claude (Anthropic) nach Sarevocs Vorgaben.

## Lizenz

GPLv3, siehe [LICENSE](LICENSE). Polestar gehört seinen Autoren und steht ebenfalls unter der GPLv3. Einzelne
Prüfungen des SoftGuiders, etwa ob eine Quest eine Gruppe braucht, sind Polestars freiem Modus nachempfunden. Die Ausrüstungsbewertung in `Bewertung.lua` ist von Polestar 0.4.5.2 abgeleitet (GPLv3), die Gewichte von PoleSim und wowsims (MIT), die Grenze der Trefferchance folgt PoleSim Gear (GPLv3); Einzelheiten in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Die mitgelieferten Bilder (`Bilder.tga`, `Griff.tga`, `Ruf.tga`) sind selbst gezeichnet und stehen unter derselben Lizenz wie der SoftGuider. Der Preisholer im Ordner `preisholer` steht ebenfalls unter der GPLv3, seine Oberfläche Glasdesign unter Apache-2.0.

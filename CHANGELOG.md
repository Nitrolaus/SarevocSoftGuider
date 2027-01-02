# Änderungen

## 1.52.0 - 2027-01-02
- Neu: Welche Emotes und Texte auf der Leiste am Chat stehen, hakst du jetzt in einer Liste an. Sie öffnet sich in den Einstellungen mit "Emotes auswählen ..." oder nach einem Rechtsklick auf ein Bild der Leiste mit "Emotes und Texte auswählen ...". Jeder Haken gilt sofort, im Kampf gleich danach.
- Zur Wahl stehen 59 Emotes, geordnet danach, was deine Figur dabei tut: 30 mit Stimme, 21 mit Bewegung und 8, die nur als Zeile im Chat erscheinen. Daneben stehen deine Texte. Nimmst du bei einem Text den Haken weg, bleiben sein Bild und sein Wortlaut erhalten. "Eigener Text ..." legt einen neuen an.
- Auf die Leiste passen jetzt 36 Knöpfe, zwölf je Reihe. Was du abwählst oder leerst, hinterlässt keine Lücke mehr, die übrigen rücken auf.
- Im Fenster für Bild und Text stehen 75 statt 34 Bilder zur Wahl. Auf niedrigen Bildschirmen stellt es sich neben die Leiste, statt sie zu verdecken.
- Geändert: Der Text am Tropfen lautet ab Werk "Mana knapp." und auf Englisch "Low on mana.". Hast du ihn selbst umgeschrieben, bleibt deiner.
- Technik: Zwei neue Dateien, `Emotes.lua` und `Emotefenster.lua`. Geprüft im Nachbau mit dem Klick- und Makrocode des Spiels, jedes der 59 Emotes wurde dort einmal gesendet. Im Spiel ist diese Fassung noch nicht gelaufen.
- Update: Diese Fassung bringt neue Dateien mit, ein /reload reicht nicht. Beende WoW ganz, ersetze den Ordner `SarevocSoftGuider` und starte WoW neu. Der Preisholer ist unverändert (1.3.0).

## 1.51.0 - 2027-01-02
- Neu: Die Emote- und Textknöpfe am Chat haben eine zweite Reihe. Dazugekommen sind klatschen, zwinkern, weinen und neun Texte wie "Wartet bitte kurz.", "Brauche bitte Heilung." oder "Achtung, da kommen noch welche!". Die untere Reihe bleibt, wie sie war.
- Neu: Die Leiste lässt sich verschieben. Links vor der oberen Reihe steht dafür ein goldenes Pfeilkreuz, das immer zu sehen ist. Zieh daran, und beide Reihen gehen mit. Die Stelle bleibt gespeichert. Ein Rechtsklick auf das Pfeilkreuz öffnet das Fenster zum Festlegen, und dort setzt du die Leiste auch wieder an den Chat. Im Kampf lässt das Spiel kein Verschieben zu.
- Neu: Die Flagge neben dem Pfeilkreuz schaltet die Textknöpfe zwischen Deutsch und Englisch um, auch im Kampf. Senden sie Englisch, steht unter der Maus zusätzlich, was der Text auf Deutsch heißt.
- Im Fenster zum Festlegen (Rechtsklick auf ein Bild) gibt es jetzt zwei Textfelder, eines für Deutsch und eines für Englisch, dazu zwei neue Bilder zur Auswahl: Stopp und Pokal.
- Was du schon selbst festgelegt hast, bleibt erhalten. Zu einem eigenen deutschen Text fehlt zunächst das Englische. Bis du es einträgst, geht er auch unter der englischen Flagge auf Deutsch hinaus.
- Technik: `Texte.lua` ist in drei Dateien aufgeteilt (`Texte.lua`, `Textleiste.lua`, `Textfenster.lua`). Geprüft im Nachbau mit dem Klick- und Makrocode des Spiels. Im Spiel ist diese Fassung noch nicht gelaufen.
- Update: Diese Fassung bringt neue Dateien mit, ein /reload reicht nicht. Beende WoW ganz, ersetze den Ordner `SarevocSoftGuider` und starte WoW neu. Der Preisholer ist unverändert (1.3.0).

## 1.50.2 - 2027-01-02
- Behoben: Der Pfeil im Dungeon fand im Spiel keinen Standort, es blieb bei "Standort wird gesucht". In einem Besuch von über zwei Stunden gelang keine einzige Ortung.
- Sehr wahrscheinlich lag es an einer Angabe des Spiels, die vorher niemand nachgemessen hatte: wie breit der Rahmen der Zielmarke ist. Daraus rechnete der SoftGuider aus, wie weit die Marke vom Bildschirmrand entfernt bleibt. Stimmt dieser Abstand nicht fast genau, passt keine Rechnung. Jetzt liest er ihn an den Marken selbst ab, auch auf anderen Bildschirmen.
- Außerdem begann die Suche schon bei der kleinsten Schwankung dieser Angabe wieder von vorn. Das passiert jetzt nur noch, wenn sich das Sichtfeld oder die Form des Fensters wirklich ändert.
- Bleibt der Standort doch einmal aus, hält die gespeicherte Mitschrift bis zu zwölf gescheiterte Rechnungen mit allen Ablesungen fest. Damit lässt sich die Ursache außerhalb des Spiels nachrechnen.
- Technik: Nachgerechnet mit echten Zielmarken aus zwei Dungeonbesuchen, Gnomeregan und Schwarzfelstiefen. Jede der 878 Runden für sich genommen, steht der Standort in drei von vier Fällen nach wenigen Sekunden fest, zur Hälfte höchstens 0,14 Yards neben dem, den Dungeon Maps berechnet hatte. Im Spiel ist diese Fassung noch nicht gelaufen.
- Update: Hast du WoW seit dem Einspielen von 1.48.0 schon einmal neu gestartet, reicht ein /reload. Sonst beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.50.1 - 2027-01-01
- Beute: Neue Daten aus Forever, Stand 31.12.2026 (aus Tnny's Mob Loot 1.14.0). Bei 150 Gegnern stehen jetzt gemessene statt geschätzter Chancen, bisher waren es 146. Neu dabei sind Geringer Wasserelementar, Silbermähnenpirscher, Räuber der Grimmtotem und Naturalist der Grimmtotem. Bei zwei weiteren sind die gemessenen Chancen genauer geworden. Zu 67 Gegnern gibt es erste Aufzeichnungen, aber noch zu wenige Kills für verlässliche Chancen.
- Das gilt für alle, die Tnny's Mob Loot nicht installiert haben. Mit dem Addon kommen die Daten aus dessen eigenem Update.
- Update: Hast du WoW seit dem Einspielen von 1.48.0 schon einmal neu gestartet, reicht ein /reload. Sonst beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.50.0 - 2027-01-01
- Geändert: Das Fenster "Ausrüstung" schaltet jetzt sichtbar mit um. Links steht immer, was gerade gilt, darüber "aktiv, gilt für Taschenpfeile und Tooltips". Rechts steht die andere Sicht, darüber "gerade nicht aktiv". Wechselst du die Skillung, tauschen die beiden die Seiten.
- Bisher blieb jede Sicht auf ihrer Seite, und nur der kleine Hinweis darüber wanderte. Gerechnet wurde auch bisher für die aktive Skillung, nur war es am Fenster kaum zu sehen.
- Mit nur einer Skillung gilt dasselbe für den Knopf unten rechts: Stellst du zum Beispiel von "Raid" auf "Solo", steht danach solo links.
- Technik: Geprüft im Nachbau, im Spiel noch nicht.
- Update: Hast du WoW seit dem Einspielen von 1.48.0 schon einmal neu gestartet, reicht ein /reload. Sonst beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.49.0 - 2027-01-01
- Neu: Die Sternenspur auf dem Boden ist jetzt überall gleich eingestellt, ob allein, in der Gruppe oder mit der Gilde: rund 59 Meter lang, mit feineren Sternen und auch in Gebäuden. Bisher schaltete der SoftGuider sie nur ein. Länge und Aussehen blieben so, wie Polestar sie ab Werk hat (rund 27 Meter), und im Lite-Modus fehlte sie ganz.
- Dafür stellt der SoftGuider in jedem der drei Profile einmal Polestars vollen Modus und die Werte der Spur ein. Hattest du die Spur ausgeschaltet, anders eingestellt oder den Lite-Modus gewählt, musst du das danach einmal neu einstellen. Ab dann bleibt deine Wahl.
- In Dungeons, in Raids und auf Flügen zeichnet Polestar weiterhin keine Spur.
- Technik: Stand 8 der Ansicht (`LOOK_VERSION`). Geprüft im Nachbau mit Polestars echtem Einstellungsspeicher, seinen Profilen und der Steuerung der Spur (0.5.1). Im Spiel noch nicht.
- Update: Hast du WoW seit dem Einspielen von 1.48.0 schon einmal neu gestartet, reicht ein /reload. Sonst beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.48.1 - 2027-01-01
- Richtiggestellt: WoW Forever hat zu keinem Dungeon eine Karte, auch zu den alten nicht. Die Beschreibung von 1.48.0 klang anders. Die Koordinaten, die der Pfeil zeigt und die `/way` im Dungeon versteht, gelten auf Blizzards Dungeonkarten aus dem heutigen WoW. Auf diese Karten beziehen sich auch die Koordinaten auf Wowheads Seiten zum heutigen WoW. Was jemand auf einer anderen Karte abgelesen hat, passt nicht.
- Die neuen Dungeons gibt es auf diesen Karten nicht. Dort bleibt es dabei: keine Koordinaten, aber Questziele und Bosse. Die Antwort auf `/way` sagt das jetzt so.
- Neu: `/way` versteht im Dungeon auch dessen Namen, etwa `/way Gnomeregan 48 62`. Gemeint ist das Stockwerk, auf dem du stehst. Bisher ging so eine Zeile an Polestar, und dort gibt es kein Gebiet mit diesem Namen.
- Technik: Verglichen mit Wowheads Angaben zu 36 Bossen liegen 33 höchstens drei Prozentpunkte auseinander, die übrigen höchstens fünf. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Hast du WoW seit dem Einspielen von 1.48.0 schon einmal neu gestartet, reicht ein /reload. Sonst beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.48.0 - 2027-01-01
- Neu: ein Pfeil im Dungeon und im Raid. Polestars Pfeil geht dort aus, weil das Spiel keinem Addon verrät, wo du stehst. Der SoftGuider peilt Flugpunkte draußen in der Welt an und rechnet deinen Standort daraus aus. Der Pfeil sieht aus wie der von Polestar und steht an derselben Stelle.
- Von selbst zeigt er zum nächsten offenen Questziel, darunter stehen deine Koordinaten und die des Ziels. Linksklick: das nächste Questziel. Rechtsklick: ein Menü mit den Questzielen, den Bossen und dem Ausschalten.
- `/way 48 62` führt auch im Dungeon zu diesen Koordinaten, auf Wunsch mit einem Text dahinter oder dem Namen eines anderen Stockwerks davor. `/way reset` kehrt zum Questziel zurück.
- Er zeigt die Luftlinie. Wände, Treppen und Höhen kennt er nicht; liegt das Ziel auf einem anderen Stockwerk, steht dessen Name dabei.
- Nach dem Betreten braucht er ein paar Sekunden. Steht dort "Dreh die Kamera ein Stück", liegt in deiner Blickrichtung kein Flugpunkt. Im Kampf peilt er nichts an, er zählt dann nur deine Schritte mit und wird nach 15 Sekunden blass.
- In den neuen Dungeons von WoW Forever hat das Spiel keine Karte. Dort gibt es keine Koordinaten, und die Plätze der Bosse sind ungefähr.
- Läuft daneben Dungeon Maps oder Forever Dungeon Routes, liest er bei ihnen mit und schaltet selbst nichts um. Nötig ist keines von beiden.
- Einstellungen und Menü am Minimap-Knopf: "Pfeil im Dungeon" schaltet ihn aus und wieder ein.
- Technik: 13 neue Lua-Dateien, von `Zielmarke.lua` (wo das Spiel eine Zielmarke zeichnet) bis `Dungeonbesuch.lua` (Ablauf). Die Orte in `Dungeondaten.lua` stammen aus Forever Dungeon Routes (GPL-3.0). Geprüft im Nachbau mit Polestars echtem Pfeil (0.5.1) und mit Zielmarken, die in einem echten Dungeon aufgezeichnet wurden. Im Spiel hat den Pfeil noch niemand gesehen.
- Update: Es kommen neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Der Preisholer ist unverändert (1.3.0).

## 1.47.0 - 2026-12-31
- Neu: Auf Stufe 60 bringt keine Quest mehr Erfahrung, deshalb zeigt die Leiste dort etwas anderes. Aus "Nächstes Gebiet" wird der Knopf "Meine Ziele", aus dem Ausrufezeichen ein Schild mit Stern, der Knopf "Ruf". Das schaltet sich beim Einloggen und beim Aufstieg von selbst um. Bis Stufe 59 bleibt alles wie bisher, und größer wird die Leiste nicht.
- Neu: Das Fenster "Meine Ziele" zeigt, was sich noch lohnt und wie weit du bist: der Zugang zu Onyxias Hort, Ruf, bessere Ausrüstung, die Wochenquest aus Beutebucht und Gebiete mit offenen Quests. Hak eines an, und Polestar führt dich Schritt für Schritt. Das Fenster öffnet sich nur, wenn du auf den Knopf klickst, und ist immer gleich groß.
- Von selbst startet dort nichts. Ein gewähltes Ziel bleibt, bis es geschafft ist, du den Haken wegnimmst oder etwas anderes wählst.
- Neu: Das Fenster "Ruf" nennt die Fraktionen, bei denen für dich noch Quests offen sind, mit deinem Rufstand und dem Ruf, den sie noch bringen. Ein Haken führt erst zu den Quests ab Stufe 48, danach zu den grauen. Dort steht "bis zu", weil ungeklärt ist, ob graue Quests auf Stufe 60 weniger Ruf geben.
- Dungeon-Fenster: Auf Stufe 60 stehen die Dungeons oben, in denen etwas Besseres für dich liegt, mit der Zahl der Teile.
- Gebietsliste: Auf Stufe 60 steht vorn, wo noch die meisten Quests ab Stufe 48 offen sind, auch in Gebieten unter deiner Stufe.
- Einstellungen: "Auf Stufe 60: Ziele statt Erfahrung" schaltet das alles ab.
- Behoben, auf jeder Stufe: Manche Quests zählten als offen, obwohl du sie nicht mehr annehmen kannst, weil du eine andere Fassung davon schon gemacht hast oder schon weiter bist.
- Behoben: Der Knopf für den Eingang eines Dungeons führt nur noch dann neu, wenn der Weg zu diesem Dungeon gerade läuft.
- Noch nicht dabei: Set-Teile und Ruf aus den neuen Raids. Dazu hat Polestar noch keine Daten.
- Technik: neu sind `Stufe60.lua`, `Ziele.lua`, `Zielfenster.lua`, `Ruf.lua`, `Wochenquest.lua` und das selbst gezeichnete Bild `Ruf.tga`. Geprüft im Nachbau mit Polestars echten Daten (0.5.1), im Spiel noch nicht.
- Update: Es kommen neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Der Preisholer ist unverändert (1.3.0).

## 1.46.1 - 2026-12-31
- Neu: Läuft Polestar im Lite-Modus, sagt der SoftGuider das einmal im Chat, kurz nach dem Einloggen oder nach dem Umschalten. Im Lite-Modus fehlen die Sterne auf dem Boden, obwohl die Linie auf der Minimap weiterläuft, und in Polestars Auswahl steht davon nichts. `/polestar full` schaltet sie ein.
- Umgestellt wird dabei nichts. Im Vollmodus und bei abgeschalteter Bodenspur kommt kein Hinweis, und ein `/reload` allein löst ihn nicht aus.
- Technik: neu ist `Litemodus.lua`. Geprüft im Nachbau mit Polestars echten Einstellungen (0.5.1), im Spiel noch nicht.
- Update: Wer 1.46.0 hat und die Sterne auf dem Boden sieht, braucht diese Fassung nicht. Sonst WoW ganz beenden, denn es kommt eine neue Datei dazu. Der Preisholer ist unverändert (1.3.0).

## 1.46.0 - 2026-12-31
- Neu: ein Griff zum Verschieben, vier goldene Pfeile rechts neben "Nächstes Gebiet". Linke Maustaste darauf halten und ziehen: Polestars Fenster und die Knöpfe gehen zusammen mit, und die Stelle bleibt gespeichert. Bisher ging das nur an Polestars oberen Zeilen und am Fuß, und dass man dort ziehen kann, sah man nicht.
- Der Griff ist immer zu sehen: auch bei fast durchsichtigem Fenster, auch bei ausgeschalteter Knopfleiste, und am Bildschirmrand rückt er ins Bild. Nur wo Polestar sein Fenster selbst versteckt, etwa im Dungeon, verschwindet er mit.
- Ist in Polestar "Fenster sperren" an, hält auch der Griff still. Der Hinweis an der Maus sagt dann, wo du die Sperre löst.
- Technik: neu sind `Fenstergriff.lua` und das selbst gezeichnete Bild `Griff.tga`. Bewegt und gespeichert wird mit Polestars eigenen Funktionen. Geprüft im Nachbau mit diesen Funktionen aus Polestar 0.5.1, im Spiel noch nicht.
- Anleitung: In der README steht jetzt, was hilft, wenn die Sterne nur auf der Minimap und nicht auf dem Boden zu sehen sind.
- Update: Es kommen neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Der Preisholer ist unverändert (1.3.0).

## 1.45.1 - 2026-12-31
- Behoben: War der Platz für das Relikt leer und lag ein Totem, ein Buchband oder ein Götze in der Tasche, stand im Fenster Ausrüstung "nichts im Besitz". Jetzt steht da "Anziehen: ... freier Platz", und die Figur leuchtet grün.
- Ist der Platz leer und hast du kein Relikt, nennt das Fenster welche, die sich holen lassen, zum Beispiel das Totem des Zorns aus den Schwarzfelstiefen. Zwei Relikte vergleicht es weiterhin nicht: Sie wirken nur über ihren Text, und der lässt sich nicht in Punkte fassen.
- Behoben: Bei Schamane, Paladin und Druide heißt der letzte Platz jetzt Relikt statt Fernkampf.
- Behoben: Schmuck, der nur eine Wirkung hat, fehlte in der Liste, solange ein Schmuckplatz leer war. Er steht jetzt als "Im Besitz" da, ohne Rat, denn oft ist es nur ein Reisegerät.
- Technik: Geprüft im Nachbau mit Polestars echten Daten, im Spiel noch nicht. Neu ist auch ein Test für den allerersten Start mit frisch installiertem Polestar.
- Update: Läuft 1.45.0 schon, genügt ein /reload. Kommst du von einer älteren Fassung, beende WoW einmal ganz und starte es neu. Der Preisholer ist unverändert (1.3.0).

## 1.45.0 - 2026-12-31
- Ausrüstung: Das Fenster zeigt jetzt zwei Sichten nebeneinander, links für Raid oder Dungeon, rechts fürs Solospielen. In beiden steht zu jedem Platz, welches Teil aus Tasche oder Bank du anziehen solltest und welches sich zu holen lohnt, mit Gewinn und Fundort. Hast du zwei Skillungen, gehört je eine Sicht zu einer davon, etwa "Frost im Raid" und "Arkan solo".
- Neu: eigene Werte für Raids, ab Stufe 60 und für alle 28 Talentlinien. Dort zählt zum Beispiel Trefferchance viel mehr als im Dungeon. Ab Stufe 60 gelten sie von selbst anstelle der Werte für Dungeons, auch für die Pfeile in den Taschen und die Zahlen in den Tooltips. Hast du am Knopf im Fenster schon selbst gewählt, bleibt deine Wahl.
- Der Knopf unten rechts stellt reihum auf Solo, Dungeon und Raid um. Über der Sicht, nach der sich Pfeile, Tooltips und die grüne Figur richten, steht "gilt für Taschenpfeile und Tooltips".
- Neu: Trefferchance zählt nur noch, bis nichts mehr danebengeht. Die Grenze liegt mit Waffen und mit Zaubern solo bei 5 und 4 %, im Dungeon bei 6 und 6 %, im Raid bei 8 und 17 %. Bisher riet der SoftGuider, immer mehr davon zu sammeln.
- Neu: Vorgeschlagen wird nur, was es in WoW Forever schon gibt. Auf Stufe 60 kamen die Vorschläge bisher fast alle aus Raids, die noch geschlossen sind. Auch Weltbosse und die Händler, die einen Rang im Kampf gegen Spieler verlangen, fallen weg.
- Quests, die Ruf verlangen, zählen erst, wenn du ihn hast. Das gilt auch für "Gebiet prüfen", "Meiste Erfahrung" und die Vorquests der Dungeons.
- Beute, die in Forever schon jemand beim Boss gefunden hat, deren Chance aber noch niemand kennt, steht jetzt mit "? %" da. Bisher fehlte sie.
- Behoben: Manche Plätze blieben ohne Vorschlag, obwohl es einen gab. Die Suche gab nach den sechs stärksten Teilen auf, jetzt geht sie weiter, bis drei erreichbare gefunden sind.
- Behoben: Jäger bekamen Wurfwaffen vorgeschlagen.
- Gerechnet wird nur etwa 3 Millisekunden je Bild, damit nichts ruckelt. Auf schmalen Bildschirmen öffnet sich das Fenster kleiner, statt über den Rand zu ragen.
- Noch nicht dabei: die Beute der neuen Raids Hügelgrabtiefen und Hyjalgipfel. Polestar kennt sie noch nicht. Sobald es sie kennt, erscheint sie von selbst.
- Technik: neu sind `Raidgewichte.lua` (Zahlen von PoleSim), `Trefferchance.lua` und `Erreichbar.lua`. Das Fenster selbst zog aus der Hauptdatei in vier eigene Dateien um. Geprüft im Nachbau mit Polestars echten Daten, im Spiel noch nicht.
- Update: Es kommen neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Der Preisholer ist unverändert (1.3.0): Wer ihn schon hat, ersetzt nur den Ordner `SarevocSoftGuider`.

## 1.44.0 - 2026-12-30
- Ausrüstung: Hast du zwei Skillungen, rechnet das Fenster jede für ihren Zweck, die eine fürs Solospielen und Farmen, die andere für Dungeons. Bisher galten für beide die Gewichte für Dungeons. Solo ist die erste Skillung, die weder schützt noch heilt.
- Neu: ein Knopf unten rechts im Fenster, "Fürs Solospielen rechnen" oder "Für Dungeons rechnen". Er stellt die aktive Skillung um, und der SoftGuider merkt es sich für diese Skillung auf diesem Charakter. Die Werte in den Tooltips und die Pfeile in den Taschen richten sich danach.
- Das zweite Urteil kommt jetzt von deiner anderen Skillung: "Taschen -44 %, Frost +29 %" heißt, für Arkan solo wäre das Teil schlechter, für Frost im Dungeon besser. Es steht weiter nur da, wenn es dem ersten widerspricht.
- Mit nur einer Skillung bleiben alle Zahlen, wie sie waren, bis du umstellst. Statt "allein" steht dort jetzt "solo".
- Technik: neu ist `Skillung.lua`. Der Zweck kam bisher nur aus einer Einstellung, die Polestar nicht mehr hat. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Es kommt eine neue Datei dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Was sonst zu tun ist, steht bei 1.43.0.

## 1.43.0 - 2026-12-30
- Neu: Preise aus dem Netz kommen beim Spielen von selbst an. Bisher las WoW sie nur beim Einloggen und bei /reload. Jetzt übernimmt der SoftGuider jede neue Liste kurz nach dem Termin, den der Preisholer nennt, und schreibt eine Zeile in den Chat. Im Kampf und während er selbst im Auktionshaus liest, wartet er.
- Das reicht für acht neue Listen, bei "jede Stunde" also acht Stunden am Stück. Danach steht wieder "Neuere Preise liegen bereit: /reload" im Tooltip, und nach dem /reload geht es von vorn los.
- Behoben: Sind deine eigenen Preise aus dem Auktionshaus neuer als die Liste aus dem Netz, bleiben sie. Das stand bisher nirgends und sah aus, als käme nichts an. Jetzt sagt es der Chat, einmal je Liste.
- Im Chat steht jetzt auch, wenn der Preisholer veraltet ist, WoW einmal ganz neu starten muss oder beim Spielen gar keine neue Liste kommt, jeweils höchstens einmal am Tag. `/softguider ah` nennt die Uhrzeit der nächsten Liste.
- Preisholer 1.3.0: Läuft beim Start noch eine ältere Fassung, sagt er es und macht weiter, sobald du sie beendet hast. Bisher holte ein Start der neuen nur das Fenster der alten nach vorn, und die arbeitete unbemerkt weiter. "Mit Windows starten" zeigt danach auf die neue. Spätere Fassungen lösen 1.3.0 von selbst ab. Gibt es WoW Forever zweimal, nimmt er den Ordner des laufenden Spiels.
- In der Addon-Liste stehen dafür acht kleine Einträge "Sarevoc's PoleStar SoftGuider - Preise, Nachschub 1" bis "8". Der Preisholer legt sie an, lass sie angehakt.
- Technik: neu ist `Nachschub.lua`. Die acht Einträge sind Addons, die WoW erst auf Zuruf lädt, und führen nur dieselbe Preisdatei auf; geladen liest WoW sie frisch von der Platte. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Diesmal sind beide Ordner neu. Beende WoW ganz, ersetze `SarevocSoftGuider` und `SoftGuider-Preisholer`, starte zuerst den Preisholer und dann WoW. Ein /reload reicht nicht. Läuft der alte Preisholer noch, sagt dir der neue beim Start, wie du ihn beendest. Deine Einstellungen bleiben.

## 1.42.0 - 2026-12-30
- Neu: Quest in den Chat. Ein Doppelklick auf eine Quest in Questies Liste am Bildschirmrand schreibt sie als Link in den Kanal, in den auch deine nächste Nachricht ginge, also in den, den die Kanalknöpfe hervorheben. Das geht auch im Kampf. Nur im Bosskampf nimmt das Spiel keine Nachricht von einem Addon an, dann steht das im Chat.
- Ein einfacher Klick tut weiter, was in Questie eingestellt ist. Ab Werk öffnet er die Karte mit der Beschreibung der Quest. Sie erscheint jetzt 0,2 Sekunden später, damit sie bei einem Doppelklick nicht aufblitzt. War die Karte schon offen, bleibt sie auch nach dem Doppelklick offen.
- Einstellungen: ein neuer Schalter, "Quest per Doppelklick in den Chat", ab Werk an.
- Technik: neu ist `Questklick.lua`. Es lauscht auf Questies Zeilen und auf den gesicherten Knopf, den Questie darüberlegt. Hat der erste Klick die Karte geöffnet, schließt der zweite sie über einen eigenen gesicherten Knopf, damit sie sich im Kampf weiter öffnen lässt. Geprüft im Nachbau mit dem echten Code von Questie 12.23.0 und des Spiels, im Spiel noch nicht.
- Update: Es kommt eine neue Datei dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht. Der Preisholer ist unverändert (1.2.0): Wer ihn schon hat, ersetzt nur den Ordner `SarevocSoftGuider`.

## 1.41.4 - 2026-12-29
- Beute: Beim Plündern geht das Fenster mit der Beuteliste nicht mehr auf. Wer mit der linken Taste plünderte, hatte es schon eine Sekunde nach dem Kampf ständig vor sich. Solange auf einem toten Gegner noch Beute liegt, öffnet ein Doppelklick auf ihn jetzt nichts. Bei leeren geht er 20 Sekunden nach dem Kampf oder dem letzten Plündern wieder, bei lebenden Gegnern nach 3 Sekunden.
- Beute: Zwischen den zwei Klicks dürfen wieder höchstens 0,4 Sekunden liegen. Die 0,7 Sekunden aus 1.38.4 machten aus zwei einzelnen Klicks zu leicht einen Doppelklick.
- Technik: `B.looting` in `Beute.lua` fragt das Spiel, ob der Gegner tot ist und noch Beute hat. Kampfende und Beutefenster beginnen die Ruhezeit jedes Mal neu. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Von 1.41.0 oder neuer aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu. Der Preisholer ist unverändert (1.2.0): Wer ihn schon hat, ersetzt nur den Ordner `SarevocSoftGuider`.

## 1.41.3 - 2026-12-28
- Beute: Neue Daten aus Forever, Stand 27.12.2026 (aus Tnny's Mob Loot 1.13.2). Bei 146 Gegnern stehen jetzt gemessene statt geschätzter Chancen, bisher waren es 143. Bei zehn weiteren sind die gemessenen Chancen genauer geworden.
- Das gilt für alle, die Tnny's Mob Loot nicht installiert haben. Mit dem Addon kommen die Daten aus dessen eigenem Update.
- Update: Von 1.41.0 oder neuer aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu. Der Preisholer ist unverändert (1.2.0): Wer ihn schon hat, ersetzt nur den Ordner `SarevocSoftGuider`.

## 1.41.2 - 2026-12-28
- Behoben: Trotz "jede Stunde" kamen neue Preise aus dem Netz oft viel zu spät, je nachdem, wann du WoW gestartet hattest. Der Preisholer wartete nach jedem Abruf starr 61 Minuten und verpasste den neuen Stand dabei immer wieder knapp, die Preise wurden so bis zu 140 Minuten alt. Jetzt richtet er sich nach der Quelle: Neue Preise gibt es zu jeder vollen Stunde, gut 20 Minuten später sind sie abrufbar, und kurz danach holt er sie.
- Neu im Spiel: WoW liest die Preise nur beim Einloggen und bei /reload. Wer lange spielte, sah deshalb stundenlang die vom Anfang, und nichts wies darauf hin. Liegen neuere bereit, steht das jetzt unten im Tooltip ("Neuere Preise liegen bereit: /reload"), in "Beste Beute" neben dem Stand der Preise und bei `/softguider ah`.
- Preisholer 1.2.0: Das Fenster sagt, wann er zuletzt nachgesehen hat und wann er es wieder tut. Gab es noch nichts Neues, sieht er nach einer Viertelstunde noch einmal nach. "Neue Preise sind da" verschwindet, sobald du /reload gemacht hast.
- Technik: `Takt.Gut` sperrt bis zum nächsten Stand, gerechnet aus der Lesezeit des Anbieters und nach dessen Uhr. `Daten.lua` nennt im neuen Feld `due`, wann die nächste Liste fällig ist, `A.newer` in `Preise.lua` vergleicht damit. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Diesmal sind beide Ordner neu. Beende den Preisholer (Rechtsklick auf sein Zeichen neben der Uhr, "Beenden"), ersetze seinen Ordner und starte ihn wieder, seine Einstellungen bleiben. Im Spiel reicht von 1.41.0 aus ein /reload, von einer älteren Fassung aus beendest du WoW einmal ganz.

## 1.41.1 - 2026-12-28
- Ein Download für alles: Der SoftGuider Preisholer liegt jetzt mit in `SarevocSoftGuider.zip`, im Ordner `SoftGuider-Preisholer` neben dem Addon. Zieh beide Ordner nach `AddOns` und starte dort die exe. Eine Kurzanleitung liegt bei (`Zuerst lesen.txt`), die zweite ZIP entfällt. Der Download ist dadurch 58 MB groß, und weil ein Programm darin steckt, kann dein Browser nachfragen, ob du die Datei behalten willst.
- Der Preisholer selbst ist unverändert (1.1.0). Wer ihn schon hat, braucht nur den Ordner `SarevocSoftGuider`.
- Im Spiel nennen der Tooltip von "Preise aus dem Netz übernehmen" und der Hinweis in "Beste Beute", solange es noch keine Preise gibt, jetzt, wo das Programm liegt.

## 1.41.0 - 2026-12-28
- Neu: Wertvolle Beute melden. Findest du etwas, das im Auktionshaus nach der Gebühr mindestens 1 Gold bringt, erscheint oben eine Meldung mit Goldrahmen, dazu eine Zeile im Chat. In der Gruppe kommt sie schon beim Würfeln, bevor du aus Versehen passt. Verkauft es sich selten, steht das dabei.
- Neu: Lohnende Gegner melden. Kommst du an einem Gegner vorbei, der mindestens dreimal so viel einbringt wie auf deiner Stufe üblich, erscheint eine schmale Meldung mit dem Wert je Kill und dem Gegenstand, auf den es ankommt. Er erkennt ihn am Lebensbalken, unter der Maus, als Ziel oder daran, dass ein bekannter Platz höchstens 60 Meter entfernt ist. Dieselbe Art meldet er erst wieder, wenn du ihr 15 Minuten nicht begegnet bist. Seltene Gegner und Einzelgänger meldet er nur, wenn du sie wirklich siehst. In Dungeons, im Flug und als Geist bleibt er still.
- Neu: die Liste "Beste Beute". Der Gold-Knopf und ein neuer Knopf im Beutefenster öffnen sie. Oben stehen bis zu zehn Gegenstände, die du allein holen kannst, darunter bis zu zehn aus Dungeons, geordnet nach dem Wert je Kill. Ein Klick auf eine Zeile führt dich mit Polestar hin, ein Rechtsklick zeigt die ganze Beute des Gegners. Die Liste ersetzt die bisherige Gold-Suche mit ihren drei Vorschlägen.
- So wird gerechnet: Es zählt, was wirklich gezahlt wird, und nur, was sich auch verkauft. Diese Zahlen bringt der Preisholer ab 1.1.0 mit. Ohne ihn öffnest du nach dem Update einmal das Auktionshaus und lässt es offen, bis im Chat "Auktionshaus gelesen" steht (drei bis vier Minuten); dann zählt, wovon dort mindestens 20 Stück liegen. Die Chancen sind Schätzungen, meist aus Classic. Was in Forever erst ein einziges Mal gefallen ist, hebt sie nicht an.
- Einstellungen: zwei neue Schalter, "Wertvolle Beute melden" und "Lohnende Gegner melden", beide ab Werk an. "Grenzen und Platz festlegen ..." öffnet ein kleines Fenster. Dort stellst du ein, ab wann gemeldet wird, und ziehst die Meldungen an ihren Platz.
- Behoben: Manche handelbaren Gegenstände führt das Spiel als Questgegenstand, etwa das Böse Fledermausauge oder den Schwarzen Diamanten. Bei ihnen fehlte im Tooltip der Preis im Auktionshaus, jetzt steht er da.
- Auktionshaus: Ist dort die Seite eines anderen Addons offen, etwa zum Einstellen oder Kaufen, wartet das Lesen der Preise. Bisher belegte es dabei die Leitung, und das Einstellen dort konnte daran scheitern.
- Preisholer 1.1.0: Er holt jetzt auch, was sich verkauft und zu welchem Preis. Neu ist auch "Beim Spielen nachschauen": Dort stellst du ein, wie oft er neue Preise holt, solange du spielst - jede Stunde, alle 2, 3 oder 6 Stunden oder nur beim Start von WoW. Öfter als einmal je Stunde erlaubt der Anbieter nicht. "Erweitert:" und "Mit Windows starten" lassen sich jetzt auch mit Bedienungshilfen wie der Sprachausgabe umschalten. Wer 1.0.0 hat, lädt ihn einmal neu, wie im README unter "Update" beschrieben. Mit der alten Fassung stehen die Preise weiter im Tooltip, die neue Liste und die Meldung für Gegner bleiben aber leer.
- Technik: neu sind `Gold.lua` (Rechnung in kleinen Häppchen, damit nichts stockt, und die Liste) und `Melder.lua` (beide Meldungen). `Find.computeGold`, `Find.price` und `Find.hasAH` entfallen, vorsichtig gerechnet wird in `A.worth` (`Preise.lua`). Geprüft im Nachbau und mit echten Preisen, im Spiel noch nicht.
- Update: Es kommen zwei neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht.

## 1.40.0 - 2026-12-28
- Neu: Preise aus dem Netz. Das kleine Windows-Programm "SoftGuider Preisholer" holt jede Stunde die Preisliste deines Auktionshauses und legt sie neben den SoftGuider. Tooltip, Beutefenster und Gold-Suche kennen die Preise damit, ohne dass du das Auktionshaus öffnest. WoW liest sie beim Einloggen und bei /reload. Das Programm ist freiwillig, Download und Anleitung stehen im README unter "Preise aus dem Netz".
- Auktionshaus: Es gilt immer der neuere Stand, dein eigener vom letzten Besuch oder der aus dem Netz. Gelesen wird im Auktionshaus weiter wie bisher. Aus dem Netz zählen vertippte Angebote nicht: Ist eines nicht einmal halb so teuer wie der Marktwert, gilt der Marktwert. Die Netzpreise kommen von einem privaten Dienst: Data by Umbral Market, https://umbralmarket.com/forever
- Ausrüstung: Das Fenster folgt jetzt deiner Skillung. Wechselst du zwischen der ersten und der zweiten, rechnet es sofort neu statt erst nach bis zu 30 Sekunden. Bis das Ergebnis da ist, steht nur das Getragene da, keine Zahl der alten Skillung. Oben steht, welche gilt, etwa "Magier (Frost, sekundäre Skillung)". Im Kampf wartet die Rechnung bis danach.
- Ausrüstung: "Verzauberung fehlt" und "Rüstungsset fehlt" stehen jetzt in roter Schrift.
- Einstellungen: ein neuer Schalter, "Preise aus dem Netz übernehmen", ab Werk an. `/softguider ah` sagt auch, ob die Preise aus dem Netz kommen.
- Technik: Ein Ergebnis des Ausrüstungsfensters gehört zu einer Talentlinie (`B.Line`), wechselt sie, verwirft `Find.ausrTurn` alles Gerechnete. Die Netzpreise liest `A.load` in `Preise.lua` aus dem Addon `SarevocSoftGuider_Preise`, das der Preisholer schreibt; sein Quelltext liegt unter `preisholer`. Geprüft im Nachbau und mit einer echten Preisliste, im Spiel noch nicht.
- Update: Von 1.39.0 aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu. Dasselbe gilt einmal, wenn der Preisholer sein kleines Addon zum ersten Mal angelegt hat.

## 1.39.0 - 2026-12-27
- Neu: Händler oder Auktionshaus? Fährst du mit der Maus über einen Gegenstand, steht unten im Tooltip, was der Händler zahlt, was im Auktionshaus nach 5 % Gebühr übrig bleibt und was mehr bringt, etwa "Besser ins Auktionshaus +1g 74s 20c". Das gibt es in der Tasche (für den ganzen Stapel), bei der Beute, beim Würfeln und bei Links im Chat. Bei Gebundenem heißt es "Nur zum Händler, weil gebunden".
- Auktionshaus: Die Preise liest der SoftGuider von selbst, sobald du das Auktionshaus öffnest, höchstens alle 15 Minuten. Lass es beim ersten Mal offen, bis im Chat "Auktionshaus gelesen" steht. Suchst, kaufst oder verkaufst du selbst, hält das Lesen solange an. Ein weiteres Addon braucht es dafür nicht.
- Beute: Das Fenster vom Doppelklick zeigt jetzt den Preis beim Händler und den im Auktionshaus nebeneinander. Beim besseren steht ein grüner Haken, der andere ist matt. "Wert ~X/Kill" rechnet mit dem besseren, und nach beiden Spalten kannst du sortieren.
- Gold-Suche: Sie rechnet mit denselben Preisen. Die von Auctionator nimmt sie nur noch für Gegenstände, die der SoftGuider im Auktionshaus noch nie gesehen hat.
- Gut zu wissen: Der Preis ist das günstigste Angebot bei deinem letzten Besuch, kein erzielter Verkaufspreis. Von wann er ist, steht immer dabei. Das neutrale Auktionshaus, etwa in Beutebucht, liest der SoftGuider nicht: Es hat eigene Preise und nimmt 15 %.
- Einstellungen: zwei neue Schalter, "Preise im Auktionshaus lesen" und "Händler oder Auktionshaus im Tooltip", beide ab Werk an. `/softguider ah` sagt, wie viele Preise gemerkt sind und von wann.
- Technik: neu ist `Preise.lua`. Gemerkt wird je Regelwerk und Fraktion in `SarevocSoftGuiderDB.ah`, alle Charaktere eines Kontos teilen sich die Preise. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Diese Fassung bringt eine neue Datei mit. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht.

## 1.38.4 - 2026-12-26
- Beute: Der Doppelklick auf einen Gegner darf jetzt langsamer sein. Zwischen den zwei Klicks dürfen 0,7 Sekunden liegen, bisher waren es 0,4. Wer gemütlicher klickte, bekam oft kein Fenster.
- Beute: Auch Klicks auf den Lebensbalken über dem Gegner zählen jetzt, genau wie Klicks auf die Figur.
- Beute: Das Fenster kommt, sobald du die Taste beim zweiten Klick loslässt. Hältst du sie länger als 0,35 Sekunden, etwa um die Kamera zu drehen, zählt das nicht als Klick. So geht trotz der längeren Zeit beim Drehen kein Fenster auf.
- Beute: In Dungeons gilt dasselbe. Dort müssen beide Klicks wie bisher an derselben Stelle liegen.
- Technik: `B.WINDOW` steht auf 0,7. Neu sind `B.HOLD`, `B.second`, `B.mouseUp` (Ereignis `GLOBAL_MOUSE_UP`) und `B.onWorld` (Lebensbalken über `C_NamePlate.GetNamePlateForUnit`). Meldet das Spiel das Loslassen nicht, öffnet der zweite Druck wie bisher. Geprüft im Nachbau, im Spiel noch nicht.
- Update: Von 1.38.0 oder neuer aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu.

## 1.38.3 - 2026-12-26
- Beute: Neue Daten aus Forever, Stand 25.12.2026 (aus Tnny's Mob Loot 1.13.0). 45 Gegner sind dazugekommen. Bei 143 Gegnern stehen jetzt gemessene statt geschätzter Chancen, bisher waren es 128. Neu gemessen ist auch die Schildkröte Oasis Snapjaw im Brachland.
- Das gilt für alle, die Tnny's Mob Loot nicht installiert haben. Mit dem Addon kommen die Daten aus dessen eigenem Update.
- Update: Von 1.38.0 oder neuer aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu.

## 1.38.2 - 2026-12-26
- Ausrüstung: Kurz nach dem Einloggen hat das Spiel noch nicht alle Gegenstände geladen. Wer das Fenster in diesem Moment öffnete, sah leere Namen, und verzauberte Teile standen rot als "nicht verzaubert" da, bis er es neu öffnete. Jetzt steht solange der Name aus Polestars Daten da, und das Fenster füllt sich von selbst, sobald das Spiel so weit ist.
- Ausrüstung: Ob ein Teil verzaubert ist, stimmt jetzt auch dann, wenn das Spiel den Text der Verzauberung noch nicht nennt. Solange heißt es "Verzaubert: ja".
- Ausrüstung: Vorschläge und Teile im Besitz bekommen ihre Farbe ebenfalls von selbst, sobald sie geladen sind. Die Spalte "Platz" ist breiter, "Handgelenke" passt ganz hinein.
- Technik: `A.enchantState` nimmt die Nummer der Verzauberung aus dem Verweis dazu. Fehlen dem offenen Fenster Gegenstandsdaten, füllt `Find.ausrAwait` es jede halbe Sekunde neu, höchstens 20 Mal in Folge.
- Update: Von 1.38.0 oder 1.38.1 aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu.

## 1.38.1 - 2026-12-25
- Knopfzeile: Das grüne Kästchen unten rechts am Ritter ist weg. Es meldete ein besseres Teil für Plätze, die die Figur nicht hat, lag aber halb auf dem Bogen und sah wie ein Bildfehler aus. Jetzt wird die Figur selbst grün, und zwar dort, wo man das Teil trägt: Hals und Schmuck an der Brust, der Umhang an den Schultern, Ringe und Waffen an den Händen. Welcher Platz es genau ist, steht weiter unter der Maus.
- Das Grün an der Figur ist kräftiger, damit es auch an kleinen Teilen wie den Händen auffällt.
- Technik: In `Ausruestung.lua` gehören zu einem Figurenteil jetzt mehrere Plätze, neu ist die Farbe `A.LIT`. `A.dotNeeded` und `A.covered` entfallen.
- Update: Von 1.38.0 aus reicht ein /reload. Von einer älteren Fassung aus beendest du WoW einmal ganz und startest es neu.

## 1.38.0 - 2026-12-25
- Neu: Emote- und Textknöpfe am Chatfenster. Oben rechts neben den Reitern stehen zwölf kleine Bilder, etwa eine winkende Hand, ein Herz und ein Haken. Ein Klick sendet das Emote oder den Text dahinter. Unter der Maus steht, was gesendet wird und wohin.
- Selbst festlegen: Ein Rechtsklick auf ein Bild öffnet ein kleines Fenster. Dort schreibst du den Text und suchst dir eines von 32 Bildern aus. Dasselbe Fenster öffnet der Knopf "Bilder und Texte festlegen ..." in den Einstellungen. Es gilt sofort und für alle deine Charaktere.
- Was hineindarf: ein Emote wie `/winken`, ein Text, ein Text mit festem Kanal wie `/p Bin bereit.` oder ein anderer Befehl des Spiels. Ein Text ohne Schrägstrich geht in den Kanal, den die Kanalknöpfe gerade hervorheben. Kennt das Spiel einen Befehl nicht, steht das im Fenster, mit ähnlichen Emotes als Vorschlag. Ein leerer Text nimmt das Bild aus der Reihe.
- Platz: Reichen die Reiter bis zu den Bildern, stehen sie eine Zeile höher, und in einem schmalen Chat werden es zwei Reihen. Kanalknöpfe, die auch oben stehen, rücken darüber.
- Im Kampf senden die Bilder auch. Im Bosskampf lässt das Spiel Texte von Knöpfen nur in Kanälen zu, die Außenstehende nicht mitlesen, also in Gruppe und Schlachtzug. Was du im Kampf an Bild oder Text änderst, gilt gleich danach.
- Einstellungen und Menü am Minimap-Knopf: Der Haken "Emote- und Textknöpfe" schaltet sie aus und wieder ein. Ab Werk sind sie an.
- Technik: neue Dateien `Texte.lua` (Tabelle `ns.Menu.texte`, Rahmen `SarevocSoftGuiderTexte`) und `Bilder.tga` (selbst gezeichnet, erzeugt mit `tools/bilder.py`). Jeder Knopf ist ein `SecureActionButton` mit einer Makrozeile, gesendet wird also vom Spiel selbst; ein Addon darf im Bosskampf nichts senden. Das Spiel nimmt den Kanal dabei aus dem Eingabefeld des ersten Chatfensters; schreibst du in einem anderen, bekommt jenes ihn für den einen Klick geliehen. Weil der Client im Kampf auch alles sperrt, woran gesicherte Knöpfe hängen, hängt die Leiste nur an `UIParent` und wird an die ausgemessene Stelle gesetzt. Geprüft ist das im Nachbau mit dem echten Klick-, Makro- und Chatcode des Clients, im Spiel noch nicht. Neu gespeichert werden `settings.textBar` und `SarevocSoftGuiderDB.texte` (je Platz nur die Abweichung von ab Werk).
- Update: Es kommen zwei neue Dateien dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht.

## 1.37.0 - 2026-12-25
- Ausrüstung: Das Fenster rechnet jetzt mit den Verzauberungen und nennt die Talentlinie, für die es rechnet, etwa "Magier (Arkan)". Bisher zählte die Verzauberung des getragenen Teils nicht mit. Deshalb stand ein unverzaubertes Teil aus dem Rucksack als besser da, obwohl es das nicht war.
- Ausrüstung: Ein eigenes Teil steht mit beiden Urteilen da: wie es jetzt ist, und "wenn verzaubert", falls es erst mit deiner Verzauberung besser wäre. Ist im Besitz nichts besser, steht das nächstbeste Teil grau da, damit du siehst, dass es verglichen wurde. Vorschläge zählen, als wären sie verzaubert wie dein Teil.
- Ausrüstung: "allein" steht daneben, wenn das Urteil beim Questen ohne Gruppe ein anderes ist als im Dungeon. Unter 3 % Unterschied steht "etwa gleich gut".
- Ausrüstung: Unter der Maus steht der Rechenweg: was jeder Wert des Teils für deine Talentlinie zählt, die Verzauberung und der Vergleich mit dem Getragenen. Auch Polestars Pfeile auf den Taschen und seine Zeile im Tooltip zählen die Verzauberungen jetzt mit.
- Jäger: Angriffskraft auf Teilen zählte bisher gar nicht, jetzt zählt sie wie Distanzangriffskraft.
- Ausrüstung: Vorschläge bis drei Stufen über deiner erscheinen jetzt wirklich, mit "ab Stufe ...". Bisher fielen sie alle heraus. Bei Quests mit mehreren Belohnungen wird jede geprüft, auch bei der Suche nach einer Quest mit Ausrüstungs-Upgrade.
- Knopfleiste: Die Rüstungsfigur der Ausrüstung steht jetzt groß unter "Neu laden" und dem Zahnrad, in voller Helligkeit. Die übrigen Symbole stehen rechts daneben.
- Kanalknöpfe am Chat: Betrittst du eine Gruppe, wechselt der Kanal einmal von selbst zu ihr (im Schlachtzug zu ihm), beim Verlassen zurück auf Sagen. Danach gilt, was du wählst. Schreibst du gerade, wartet der Wechsel, bis das Eingabefeld zu ist.
- Kanalknöpfe am Chat: Der Hintergrund ist durchsichtig. Ein Rechtsklick auf einen Knopf öffnet das Fenster mit dem Regler dafür; dort lässt sich auch der Wechsel mit der Gruppe abschalten.
- Grenzen: Effekte ohne festen Wert ("Chance bei Treffer", "Benutzen", manche Verzauberungen) lassen sich nicht in Punkte fassen und zählen nicht mit; der Tooltip sagt das dazu. Teile in der Bank zählen mit Verzauberung erst, wenn du die Bank einmal neu geöffnet hast.
- Technik: `Bewertung.lua` kennt die festen Werte von 280 dauerhaften Verzauberungen (erzeugt mit `tools/verzauberungen.py` aus den Tabellen des Spiels, `C_Item.GetItemStats` nennt sie nicht) und liest unbekannte aus dem Tooltip. Neu ist `priv.Bewertung` mit `State`, `Compare`, `Alone`, `Mark` und `Explain` für das Fenster; `GetGain` bleibt genau der Unterschied zweier `ScoreItem`-Werte, weil Polestar daran den Platz erkennt. Ist das echte Forever Leveling BiS installiert, vergleicht wie bisher Polestar. Neu in `Chat.lua`: `K.group`, `K.join`, `K.fade`. Neu gespeichert werden `SarevocSoftGuiderDB.kanal.fade` und `kanal.auto` sowie je Charakter `bankGear` (die Teile in der Bank samt Verzauberung).
- Update: Von 1.36.0 reicht ein /reload, die TOC ändert sich nur in der Versionszeile. Von einer älteren Fassung: WoW einmal ganz beenden und neu starten.

## 1.36.0 - 2026-12-25
- Neu: Kanalknöpfe am Chatfenster. Unter dem Eingabefeld stehen kleine Knöpfe für Sagen, Gruppe, Schlachtzug, Gilde, Flüstern und deine nummerierten Kanäle, jeder in der Farbe seines Kanals. Ein Klick stellt den Kanal ein und öffnet das Eingabefeld. Schon getippter Text bleibt stehen.
- Voll gefärbt ist der Kanal, in den deine nächste Nachricht geht, auch wenn du ihn mit der Tastatur wechselst. Was gerade nicht geht, etwa /p ohne Gruppe, ist blass und nennt unter der Maus den Grund. /w antwortet dem, der dich zuletzt angeflüstert hat.
- Rechtsklick auf einen Knopf: Dort wählst du aus, welche Knöpfe da sind (auch /y zum Schreien), und wo sie stehen: unten links am Eingabefeld oder oben rechts neben den Reitern. Ist unten kein Platz, stehen sie von selbst oben.
- Einstellungen und Menü am Minimap-Knopf: Der Haken "Kanalknöpfe am Chatfenster" schaltet sie aus und wieder ein. Ab Werk sind sie an.
- Technik: neue Datei `Chat.lua` (Tabelle `ns.Menu.kanal`, Rahmen `SarevocSoftGuiderKanaele`). Im Bosskampf sperrt der Client Nachrichten, an denen ein Addon beteiligt war. Deshalb öffnet das Addon das Eingabefeld nie selbst und schreibt keinen Text hinein, es setzt nur die Attribute für Kanal und Empfänger. Der Linksklick fällt durch den Knopf hindurch auf das Eingabefeld, dessen Klickfläche solange bis zum Knopf reicht. Im Chatstil "Klassisch" ist das Feld verborgen; dort liegt der Klick auf dem Tastenbefehl "Chat öffnen", nur außerhalb des Kampfes. Geprüft ist das im Nachbau mit dem echten Chatcode des Clients, noch nicht in einem Bosskampf. Neu gespeichert werden `settings.chanBar` sowie Platz und Auswahl in `SarevocSoftGuiderDB.kanal`.
- Update: Es kommt eine neue Datei dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht.

## 1.35.1 - 2026-12-24
- Zeichen am Gegner: Über Gegnern, deren Namen das Spiel gerade nicht anzeigt, konnte das Zeichen fehlen, etwa über gelben, die nicht dein Ziel sind. Jetzt steht es auch dort, auf derselben Höhe.
- Nach einem /reload mitten im Kampf stehen die Zeichen sofort über den Gegnern, nicht erst nach dem Kampf.
- Technik: Die Zauberzeile der Namensplakette hängt am Namen; ein leeres Textfeld hat keine Fläche und trägt nichts. `Z.row` in `Zeichen.lua` prüft das, ohne Namen verankert `Z.lift` das Bild am Lebensbalken. Ein Haken auf `CompactUnitFrame_UpdateName` wechselt den Halt mit, sobald das Spiel den Namen zeigt oder verbirgt.
- Update: Von 1.33.0 oder neuer reicht ein /reload, die TOC ändert sich nur in der Versionszeile. Von einer älteren Fassung: WoW einmal ganz beenden und neu starten.

## 1.35.0 - 2026-12-24
- Zeichen am Gegner: Ein gesetztes Zeichen steht jetzt groß und mittig über dem Gegner. Bisher hing es klein links am Lebensbalken, denn dort setzt das Spiel es hin, sobald die Lebensbalken über Gegnern an sind. Liegen deine Schwächungszauber auf dem Gegner, rückt es über sie.
- Fenster am Griff der Leiste: Der neue Haken "Zeichen groß über dem Gegner" schaltet das aus und wieder ein, auch im Kampf. Ist die Leiste für Zeichen und Pings aus, bleibt alles wie im Spiel.
- Technik: `Z.lift` in `Zeichen.lua` verankert bei `NAME_PLATE_UNIT_ADDED` nur das Bild `RaidTargetFrame.RaidTargetIcon` neu (36 statt 22, über `AurasFrame.DebuffListFrame`). Welches Zeichen es ist und ob es zu sehen ist, regelt weiter der Client. Gespeichert wird `SarevocSoftGuiderDB.zeichen.head = false`, wenn der Haken aus ist.
- Update: Von 1.33.0 oder 1.34.0 reicht ein /reload, die TOC ändert sich nur in der Versionszeile. Von einer älteren Fassung: WoW einmal ganz beenden und neu starten.

## 1.34.0 - 2026-12-24
- Leiste für Zeichen und Pings: Ein Rechtsklick auf den Griff öffnet jetzt ein kleines Fenster mit ihren Einstellungen, auch im Kampf. Noch ein Rechtsklick, "Schließen" oder Esc schließt es.
- Neu darin: "Transparenz der Symbole", von 0 bis 80 % mit dem Regler oder dem Mausrad. Die Wirkung siehst du sofort, sie gilt für das ganze Konto. Unter der Maus leuchtet ein Symbol weiterhin auf.
- "Alle Einstellungen ..." führt von dort zur Einstellungsseite des SoftGuiders, nur nicht im Kampf.
- Technik: `Z.toggleWin` und `Z.buildWin` in `Zeichen.lua` (Rahmen `SarevocSoftGuiderZeichenFenster`, hängt an der Leiste und ist nicht gesichert). `Z.setFade` und `Z.tint` setzen nur die Farbe der Symbolbilder. Gespeichert wird `SarevocSoftGuiderDB.zeichen.fade`; bei 0 % steht dort nichts.
- Update: Von 1.33.0 reicht ein /reload, die TOC ändert sich nur in der Versionszeile. Von einer älteren Fassung: WoW einmal ganz beenden und neu starten.

## 1.33.0 - 2026-12-24
- Neu: eine eigene Leiste für Zeichen und Pings. Oben stehen die acht Zielmarkierungen und "Alle Zeichen entfernen", darunter die vier Pings (Warnung, Angriff, Unterstützung, Unterwegs). Zu sehen sind nur die Symbole, ohne Kästchen und ohne Hintergrund.
- Zeichen: Ziel wählen und klicken, auch im Kampf. Noch ein Klick auf dasselbe Symbol nimmt das Zeichen wieder weg. Im Schlachtzug markieren nur Leiter und Assistenten.
- Pings: Ein Klick pingt dein Ziel an, auch im Kampf. Ohne Ziel klickst du danach in die Welt, auf eine Stelle oder einen Gegner. Esc bricht das ab, nach 8 Sekunden ist es von selbst vorbei. Im Kampf braucht ein Ping ein Ziel.
- Verschieben: Ist die Maus auf der Leiste, erscheint links ein kleiner Griff. Daran ziehst du sie, nur nicht im Kampf. Der Platz gilt für das ganze Konto.
- Einstellungen und Menü am Minimap-Knopf: Der Haken "Zeichen und Pings anzeigen" schaltet die Leiste aus und wieder ein. Ab Werk ist sie an.
- Technik: neue Datei `Zeichen.lua` (Tabelle `ns.Menu.zeichen`, Rahmen `SarevocSoftGuiderZeichen`). Jeder Knopf ist ein `SecureActionButtonTemplate`, Zeichen über `raidtarget`, Pings über die Makrozeile `/ping`, denn beides darf im Client nur ein eigener Klick auslösen. Beim Ping ohne Ziel liegt die linke Maustaste für diesen einen Klick auf dem Ping-Befehl des Spiels (`SetOverrideBinding`), die Tastaturbelegung bleibt unberührt. Bauen, Zeigen und Verschieben geht nur außerhalb des Kampfes, Ein- und Ausschalten wird sonst danach nachgeholt. Alle Symbole kommen vom Client. Neu gespeichert werden `settings.markBar` und der Platz in `SarevocSoftGuiderDB.zeichen`.
- Update: Es kommt eine neue Datei dazu. Beende WoW einmal ganz und starte es neu, ein /reload reicht nicht.

## 1.32.0 - 2026-12-23
- Reiter: Fertige Guides gehen jetzt von selbst zu, etwa vier Sekunden nach dem letzten Schritt und nie im Kampf. Im Chat steht dann "Fertig: ...". Das gilt für alle Reiter in Polestar: selbst gestartete Guides, erledigte Quests, Ziele der Knöpfe, sobald du dort bist, und ein Gebiet, in dem nichts mehr zu tun ist.
- Reiter: Es bleiben höchstens zwei offen, der aktive und einer daneben: der feste Weg, die Abgaberunde, die Vorquests oder das gespielte Gebiet, sonst der zuletzt benutzte.
- Ein fertiger Guide bleibt offen, solange Polestar nach dem nächsten Guide fragt, solange sein Dungeon-Reiter noch Quests zum Abgeben hat, und wenn du ihn zum Ansehen öffnest. Alles Geschlossene steht in Polestar unter "Zuletzt geschlossen".
- Questie-Fokus: Sein Reiter geht am Ende des Fokus auch dann zu, wenn du zwischendurch neu geladen hast.
- Einstellungen: "Beim Gebietswechsel Reiter schließen" heißt jetzt "Reiter automatisch schließen" und gilt für all das. Hattest du es abgeschaltet, bleibt es aus.
- Technik: `Find.tabStart` meldet sich nach dem Einloggen bei Polestars Meldungen `TABS_CHANGED`, `GUIDE_END` und `ROUTE_CHOICE` an, `Find.tabPass` räumt kurz danach auf (fertig heißt: kein offener Schritt und `Engine.GetGuideState` sagt "done" oder "passed"). Der Zustand liegt nur für die Sitzung in `Find.tabs`; neu gespeichert wird je Charakter `focusTab`, der eigene Reiter des Questie-Fokus.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.31.0 - 2026-12-22
- Knopfzeile: Das rote X ("Auswahl aus") schaltet jetzt jede Route aus, damit du frei neu wählen kannst: alle Reiter in Polestar (auch dort selbst gestartete und die Route deines Gebiets), feste Wege, Abgeben, Vorquests, Dungeon, den Questie-Fokus, die verfolgte Quest, das Ziel auf der Karte und den Pfeil von TomTom. Bisher führte es danach wieder durch dein Gebiet; dafür drückst du jetzt "Gebiet prüfen".
- Die geschlossenen Reiter stehen in Polestar unter "Zuletzt geschlossen". Es bleiben die Haken im Dungeon-Fenster, der Weg zur Leiche und weitere Wegpunkte von TomTom (als Marken auf der Karte).
- Im Kampf gehen Reiter, Ziel und Pfeil sofort aus, Questie-Fokus, verfolgte Quest und Kartenziel erst nach dem Kampf. Was du bis dahin neu wählst, bleibt.
- Technik: `Find.reset` öffnet nichts mehr. Neu sind `Find.offTabs` (Reiter, der aktive zuletzt, damit die Führung nicht durch die Nachbarn springt), `Find.offTarget` (`Polestar.Nav.ReleaseTarget` und TomToms Pfeil samt seinem Wegpunkt), `Find.mapPin` (Nadel des Spiels oder OpenMaps eigene), `Find.tracked` (`C_SuperTrack`) und `Find.offMarks` (Fokus, Nadel und Verfolgung; im Kampf alle 2 Sekunden ein neuer Versuch, weil die Questliste des Spiels sonst abbricht).
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.30.0 - 2026-12-21
- Beute-Fenster: Das Fenster hat jetzt den goldenen Rahmen des Spiels, dunklen Marmor als Hintergrund und oben ein Schild mit der Überschrift "Sarevoc's und Sirefan's Mob Loot Inspector". Das Addon heißt weiter SoftGuider.
- Technik: `B.frameArt(f)` zeichnet Rahmen, Marmor und Schild nur aus Bildern, die das Spiel selbst mitbringt. Fehlt der Marmor, bleibt der dunkle Grund. Die Überschrift steht in `B.TITLE`.
- Update: Es kommen keine neuen Dateien dazu und die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.29.0 - 2026-12-21
- Beute-Fenster: Der Doppelklick zeigt jetzt auch in Dungeons und Schlachtzügen die Beute des Gegners. Dort verbirgt das Spiel Kennung und Namen vor Addons (1.28.0 blieb deshalb stumm). Der SoftGuider bereitet darum die Beute aller Gegner des Dungeons vor und lässt das Spiel selbst den Namen vergleichen; angezeigt wird nur die Beute des angeklickten Gegners. Sortieren, Seltenheit und Suche gehen wie gewohnt. Tooltips, Links und der Filter "Typ" fehlen dort, weil das Addon nicht erfährt, welcher Gegner es ist.
- Welcher Gegner in welchem Dungeon steht, sagt Polestar. Verglichen wird mit Polestars deutschem Namen, mit dem Namen aus dem Spiel selbst (für neue Gegner, die Polestar nur englisch kennt) und mit der weiblichen Form ("Bandit der Defias" und "Banditin der Defias"). Fehlen Beutedaten oder der Name eines Gegners, steht das im Fenster.
- Technik: `B.place` (Gegner des Dungeons aus `Polestar.Codex.Npc(id).instance`), `B.learnNames` (Namen je Gegner), `B.gate` und `B.setGates` (Vergleich über `C_Intl.CompareStrings` und `C_Intl.SelectPlural`, mit Selbsttest in `B.canMatch`), `B.piece` (Text am Schalter), `B.clickHidden` (zwei Klicks in 0,4 s an derselben Stelle), `B.prepare` (4 s nach dem Betreten: Zuordnung in kleinen Schritten, Namen und Gegenstände vorladen). Die Namenssuche aus 1.28.0 ist wieder ausgebaut.
- Beute-Fenster: Meldet das Spiel einen Gegenstand als nicht vorhanden, wird nicht mehr neu gezeichnet. Fehler beim Klick stehen einmal im Chat, statt still zu verschwinden.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.28.0 - 2026-12-21
- Nachtrag: Das hat in Dungeons nicht funktioniert, weil das Spiel dort auch den Namen verbirgt. Behoben in 1.29.0.
- Beute-Fenster: Der Doppelklick geht jetzt auch in Dungeons. Dort verbirgt das Spiel die Kennung der Gegner; das Fenster sucht den Gegner dann über seinen Namen (deutsch über Polestar, englisch aus den Mobdaten). Bei gleichen Namen zählt der Gegner, dessen Stufe passt, sonst der mit der längsten Beuteliste. Gibt es zu einem Namen keine Daten, sagt eine Chatzeile das einmal.
- Technik: `B.readable` (verborgene Werte werden nie verglichen), `B.nameIndex` (entsteht beim ersten Bedarf), `B.byName`, `B.notFound`. Draußen gilt die Kennung wie bisher vor dem Namen. Freundliche Einheiten werden schon in `B.mouseDown` ausgelassen.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.27.0 - 2026-12-21
- Suchfeld: Die Vorschläge passen zu deiner Stufe. Berufsmaterial erscheint nur, wenn es eine Fundstelle für dich gibt: Gegner höchstens 2 Stufen unter und 3 über dir (Kräuter, Erz und Händler haben keine Stufe und zählen immer). Der Klick führt genau zu dieser Fundstelle, nicht mehr zur erstbesten (etwa Leder bei Gegnern der Stufe 8). Quests und Dungeons zählen nach demselben Fenster, Questgeber nur, wenn sie eine passende Quest vergeben.
- Technik: `Find.SUG_BELOW = 2`, `Find.SUG_ABOVE = 3`, `Find.sugFits(lo, hi)`, `Find.sugItemSource(id)` (erste fuehrbare Zeile aus `Polestar.Lookup.Sources`, deren Gegner passt; der Klick oeffnet sie ueber ihre Zeilennummer). `Find.sugGivers` merkt sich, ob ein Geber eine passende Quest hat, und baut neu bei Stufenwechsel. Gebiete werden nicht gefiltert. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.26.0 - 2026-12-21
- Suchfeld mit Vorschlägen: Ab 3 Buchstaben erscheint unter dem Suchfeld eine Liste (nach Orte, Flugpunkte, Questgeber, Quests, Berufsmaterial, Gebiete, Dungeons, NPCs geordnet, je Gruppe höchstens 4, insgesamt höchstens 12). Orte sind die nächste Bank, das nächste Gasthaus, der nächste Flugmeister und so weiter mit Gehzeit. Flugpunkte zeigen bekannte grün, nicht entdeckte als "noch nicht entdeckt"; es zählen nur deine Seite und deine Klasse. Questgeber und NPCs ohne Seltene, Elite und Bosse, Quests ohne bereits erledigte, Berufsmaterial mit der besten bekannten Fundstelle. Pfeiltasten wählen, Enter oder Klick führt über Polestar hin, Esc schließt. Im Kampf bleibt die Liste zu.
- Technik: `Find.sugCollect` (reine Logik), `Find.sugGo` (Weg je Art), `Find.sugAttach` (Skripte am Suchfeld), `Find.sugUpdate`, `Find.sugRender`, `Find.sugGivers` (Questgeber-Menge, einmal gebaut), `Find.sugFold` (Kleinschreibung mit Umlauten) und `Find.SUG_SERVICES`. Jede Polestar-Quelle läuft im pcall, fehlt sie, wird sie übersprungen. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.25.0 - 2026-12-21
- Navi-Protokoll: Jedes Ziel, das Polestars Pfeil bekommt, schreibt der SoftGuider still mit (die letzten 30, für alle Charaktere gemeinsam): Zeit, Charakter, Ziel, Gebiet des Ziels, Koordinate, wo du gerade stehst, und in welchem Gebiet die Koordinate wirklich liegt. Liegt sie in einem anderen Gebiet als dem eingetragenen, steht eine Zeile im Chat ("Navi: Ziel ... steht als ..., liegt aber in ..."), im Kampf nicht. Gespeichert wird beim /reload oder Ausloggen.
- Technik: `Find.naviInit` meldet sich über `Polestar.Nav.RegisterModule` (OnTarget) an, `Find.naviOnTarget` schreibt nach `SarevocSoftGuiderDB.navlog`, `Find.naviZoneAt` prüft über die Kontinentkarte und `C_Map.GetMapInfoAtPosition`. An Polestar wird nichts geändert. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.24.0 - 2026-12-21
- Beute-Fenster: Nach dem Kampf bleibt der Doppelklick auf Gegner noch eine Sekunde gesperrt, damit beim Plündern kein Fenster aufgeht. Erst danach öffnet ein Doppelklick das Fenster wieder.
- Technik: `B.AFTER_FIGHT = 1`, `B.fightEnd` setzt das Ereignis `PLAYER_REGEN_ENABLED`, `B.click` prüft beides. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.23.0 - 2026-12-20
- Beute-Fenster: Oben stehen nur noch die Blöcke deiner eigenen Berufe, erst die Hauptberufe, dann Kochen, Erste Hilfe und Angeln. Die grauen Blöcke für Berufe, die du nicht hast, sind weg; deren Material steht jetzt ohne eigenen Block unter "Weitere Beute". Wer etwa Schneiderei, Verzauberkunst und Kochen hat, sieht oben Schneiderei und Kochen; wer Kürschnerei und Lederverarbeitung hat, sieht Kürschnerei und Lederverarbeitung oben.
- Beute-Fenster: Häute, die es nur beim Kürschnern gibt, erscheinen nur noch mit Kürschnerei. Ohne Kürschnerei zählen sie auch nicht in "zeige N von M", im Wert je Kill, in der Zeile für Seltenes und im Typ-Filter.
- Technik: `B.skinner(profs)`; `B.lines` legt keine Blöcke mehr für fremde Berufe an (`B.BLOCKS` bleibt als Liste stehen, wird aber nicht mehr benutzt); `B.refresh` rechnet ohne Kürschnerei mit einer Kopie des Modells ohne Häute. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.22.0 - 2026-12-20
- Knopfzeile: Neuer letzter Knopf, ein rotes X ("Auswahl aus"). Ein Klick beendet, was ein Knopf gestartet hat (Flugmeister, Gasthaus, Abgaberunde, fester Weg, Vorquest- oder Dungeon-Modus), schließt dessen Reiter und kehrt zur Route des Gebiets zurück, das du spielst. Ist noch kein Gebiet gewählt, wirkt er wie "Gebiet prüfen".
- Knopfzeile: Das X ist immer da, auch wenn die Automatik aus ist, und steht nicht in der Liste "Erweitert:". Es belegt einen Platz in Reihe 1; wer bisher genau 10 Knöpfe hatte, findet den letzten davon jetzt in Reihe 2.
- Technik: `Find.reset()` ruft `openZone(db().playing)`, sonst `checkZone()`; Knopfeintrag mit `last = true, always = true`, `Find.countOn` zählt ihn nicht. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.21.0 - 2026-12-19
- Beute-Fenster: Das Fenster ist neu gebaut und zeigt die Beute als Tabelle (860 mal 560, ziehbar, Esc schließt). Oben stehen der Name des Gegners in Gold und eine graue Infozeile mit Zone, Datenquelle ("Forever-Daten aus N Kills (Everloot)" oder "Klassik-Schätzung (CMaNGOS)"), Stufe, "Wert ~X/Kill" (Verkaufspreis mal Chance über alle Gegenstände) und "zeige N von M". Darunter liegen die roten Knöpfe "Seltenheit" (Alle, Weiß+, Grün+, Blau+, Lila+; vorgewählt ist Weiß+) und "Typ" (Alle oder ein Untertyp der Gegenstände dieses Gegners) sowie ein Suchfeld "Gegenstände suchen...", das nach dem Namen filtert, ohne auf Groß- und Kleinschreibung zu achten. Die Filter gelten nur für die laufende Sitzung.
- Beute-Fenster: Die Spalten heißen Gegenstand, Seltenheit, Stufe, Chance, Kills, Wert und Quelle. Ein Klick auf die Spaltenüberschrift sortiert, ein zweiter Klick dreht die Reihenfolge um, ein Pfeil zeigt die aktive Spalte (vorgewählt: Chance, absteigend). Sortierung und Filter gelten in jedem Block; die Berufsblöcke bleiben immer oben, danach folgen die Linie, "Weitere Beute:" und die graue Zeile für Seltenes (unter 0.1 %).
- Beute-Fenster: Jede Zeile zeigt das Symbol mit Rand in der Farbe der Seltenheit, den Namen mit dem Untertyp darunter, den Namen der Seltenheit, die Mindeststufe, die Chance, die ungefähre Zahl der Kills bis zum Drop ("~N"), den Verkaufspreis in Gold, Silber und Kupfer mit dem Wert je Kill darunter und die Quelle ("Forever" mit Drops und Kills, oder "Schätzung Classic"). Die Berufsköpfe haben ein 24 mal 24 großes Symbol mit goldenem (bei fremden Berufen grauem) Rand. Mit der Maus über einer Zeile erscheint der Tooltip des Gegenstands (mit Umschalt der Vergleich), Umschalt-Klick fügt den Link in den Chat ein, Strg-Klick probiert den Gegenstand an.
- Technik: `B.lines(model, profs, opts)` nimmt optional `{ sort, desc, minQuality, typ, search, info }` (Gegenstände ohne Infos bestehen jeden Filter und stehen beim Sortieren hinten); ohne `opts` bleibt alles wie bisher. `B.build` behält bei Forever-Zeilen die Drops und Kills je Gegenstand. Die Zeilen sind gepoolte Frames in einem ScrollFrame. Der Aufbau des Fensters läuft unter pcall; bei einem Fehler erscheint eine Chatzeile statt eines Addon-Fehlers. Kein neues Top-Level-local, keine neuen Dateien.
- Update: Die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.20.2 - 2026-12-19
- Beute-Fenster: Die Berufsmaterialien stehen jetzt nach deinen Berufen geordnet ganz oben. Jeder Block hat eine Kopfzeile mit einem kleinen Berufssymbol (goldener Rand) und dem Namen des Berufs. Zuerst kommen deine eigenen Berufe in der Reihenfolge Hauptberufe, Kochen, Erste Hilfe, Angeln, mit goldenem Namen und dezentem goldenem Band hinter den Zeilen. Das Material der Berufe, die du nicht hast, folgt darunter mit grauer Kopfzeile und ohne Band. Danach kommt eine dünne goldene Linie und "Weitere Beute:" mit dem Rest. Die graue Zeile für Seltenes (unter 0.1 %) steht unverändert ganz am Ende.
- Beute-Fenster: Neue Blöcke je Beruf: Kürschnerei (die Haut des Gegners), Schneiderei (Stoff und Seide), Erste Hilfe (Stoff), Kochen (rohe Zutaten wie Fleisch, Flanken, Eier und Rohfisch, 54 Gegenstände) und Lederverarbeitung (Material, das Gegner fallen lassen, etwa Murlocschuppen, Deviate-Schuppen, Welpenschuppen und Drachenschuppen, 9 Gegenstände). Jeder Gegenstand steht nur einmal; beansprucht ihn keiner deiner Berufe, steht er im Block seines üblichen Berufs (Haut bei Kürschnerei, Stoff bei Schneiderei, Fleisch bei Kochen). Questgegenstände stehen nie in einem Berufsblock.
- Technik: `B.lines(model, profs)` bekommt die Berufe des Charakters aus `Find.craftProfs` (über `Find.B.profs`, gerufen unter pcall); ohne Berufe erscheinen alle Blöcke als fremde. Die Mengen `B.COOK`, `B.LWDROP` und `B.SILK` stehen in `Beute.lua`, die Symbole sind Spieltexturen über ihren Pfad. Kein neues Top-Level-local.
- Update: Es kommen keine neuen Dateien dazu und die TOC ändert sich nur in der Versionszeile, ein /reload reicht.

## 1.20.1 - 2026-12-19
- Beute-Fenster: Gegner, die nur WoW Forever kennt (354 Stück, etwa "Shadowgale Shriekling"), zeigen jetzt ihre Beute, statt "keine Beutedaten" zu melden. Gezeigt werden die Forever-Raten, egal wie viele Kills gemessen wurden; bei unter 20 Kills steht im Fuß "Daten: Everloot (WoW Forever), erst N Kills gemessen". Der Hinweis für Gegner ganz ohne Daten lautet jetzt "Für diesen Gegner gibt es noch keine Beutedaten."
- Beute-Fenster: Die Berufsmaterialien stehen immer ganz oben, damit man sie erkennt: erst der Block "Kürschnern:", dann "Stoff:" (die Stoffe aus der Beute, nie doppelt), jeweils mit ihrer Chance und einem dezenten goldenen Band hinter den Zeilen. Danach folgt "Weitere Beute:" mit dem Rest. Hat der Gegner weder Leder noch Stoff, beginnt die Liste wie bisher gleich mit der Beute.
- Beute-Fenster: Die Zeilen mit "0.0%" sind weg. Alles unter 0.1 % Chance wird nicht mehr einzeln gelistet, sondern in einer grauen Zeile am Ende zusammengefasst ("+ 52 seltene Gegenstände unter 0.1 %"). Leere Blockköpfe entfallen dadurch, und "Weitere Beute:" steht nur, wenn ein Berufsblock und weitere Beute übrig bleiben.
- Update: Es kommen keine neuen Dateien dazu und die TOC ändert sich nur in der Versionszeile, ein /reload reicht. Kein neues Top-Level-local.

## 1.20.0 - 2026-12-19
- Leder, Stoff und Gold brauchen das Addon Tnny's Mob Loot nicht mehr: Seine Beutedaten sind eingebaut (neue Datei `MobData.lua`, 2,4 MB, alle Drops samt Questmerker und alle Forever-Einträge). Ist Tnny's Mob Loot installiert, hat es Vorrang und der SoftGuider nimmt dessen Daten; die eingebaute Datei bleibt dann ungenutzt.
- Beute-Betrachter: Ein Doppelklick (zwei Linksklicks innerhalb von 0,4 Sekunden auf denselben Gegner) in der Spielwelt öffnet außerhalb des Kampfes ein deutsches Fenster "Beute: <Name> (Stufe a-b)" mit allem, was der Gegner fallen lassen kann: Symbol, Name in der Farbe der Seltenheit, Chance in Prozent mit einer Nachkommastelle, die höchste zuerst, Questgegenstände mit "(Quest)", darunter der Block "Kürschnern:". Das Mausrad blättert, ein Tooltip zeigt den Gegenstand, Esc und der Schließknopf schließen, das Fenster lässt sich ziehen. Im Kampf öffnet sich nichts, und ein offenes Fenster schließt sich, sobald der Kampf beginnt. Einfache Klicks und das Anvisieren bleiben unberührt, freundliche Figuren wie Händler und Wachen zählen nicht. Der Fuß nennt die Quelle: "Daten: Everloot (WoW Forever)" (Raten ab 20 Kills und passendem Namen, wie bei der Gold-Suche) oder "Daten: Klassik-Schätzung (CMaNGOS)". Ist Tnny's Mob Loot installiert, bleibt der Betrachter ganz aus (Datei Beute.lua, eigene Arbeit, nichts übernommen).
- Wichtig beim Update: Es kommen zwei neue Dateien dazu (`MobData.lua`, `Beute.lua`). Starte WoW danach einmal ganz neu, `/reload` reicht diesmal nicht.
- Die vier Hinweise im Chat lauten jetzt "Für die Leder-Suche fehlen die Beutedaten. Starte WoW einmal ganz neu." (ebenso Gold und Stoff); sie erscheinen nur noch, wenn MobData.lua nach einem Update noch nicht geladen ist.
- Quellen der Daten: Tnny's Mob Loot 1.12.0-data20261216 (Tony Perez, GPL-3.0), Klassik-Schätzungen aus CMaNGOS classic-db (GPL-3.0), Forever-Dropraten von den Everloot contributors (everloot.app, CC BY-SA 4.0). Einzelheiten in `THIRD-PARTY-NOTICES.md`.
- Technik: `Find.mobData` liefert Starter- und Forever-Daten, alle Zugriffe gehen darüber; der Betrachter (`Beute.lua`, Tabelle `B`, über `Find.B` und `Find.beuteInit` eingebunden) hört auf GLOBAL_MOUSE_DOWN (Mausfokus WorldFrame, Einheit unter der Maus) und PLAYER_REGEN_DISABLED. `tools\mobdaten.py` erzeugt `MobData.lua` aus den Originaldaten. Kein neues Top-Level-local.
- Update: Es kommt eine neue Datei dazu und die TOC ändert sich. Deshalb wird die neue Fassung erst nach einem vollen Neustart von WoW wirksam, ein /reload reicht nicht.

## 1.19.4 - 2026-12-19
- Melder im Fenster "Ausrüstung": Er erkennt jetzt auch die kurzen Rezeptnamen von WoW Forever, etwa "Umhang - Verteidigung" statt "Umhang verzaubern - Verteidigung". Deshalb blieb er bisher aus, obwohl die Rezepte gemerkt waren (gemessen an 83 gemerkten Rezepten). Die Kurzform gilt nur, wenn vor " - " genau ein Platzwort steht (Armschiene, Brust, Umhang, Stiefel, Handschuhe, Schild, Waffe, Zweihandwaffe, Halskette).

## 1.19.3 - 2026-12-19
- Rezepte werden jetzt verlässlich gemerkt: Solange ein Berufsfenster offen ist, liest der SoftGuider es alle zwei Sekunden, statt auf Signale des Spiels zu warten. Der Melder im Fenster "Ausrüstung" kennt die Verzauberungsrezepte damit, sobald das Fenster einmal offen war.
- Technik: Find.recipesInit läuft jetzt direkt beim Anmelden (nicht mehr nur über Find.ausrInit), hört zusätzlich auf TRADE_SKILL_DATA_SOURCE_CHANGED, liest nach jedem Signal sofort und nach 0,5 und 2 Sekunden noch einmal und startet einen Zwei-Sekunden-Takt (Find.recipesTick). Ein Lesen ohne neues Rezept läuft höchstens einmal je Sekunde (Find.recipesRun). Kein neues Top-Level-local.

## 1.19.2 - 2026-12-19
- Fenster "Ausrüstung": "nicht verzaubert" steht jetzt in Rot statt in Grau, damit ein unverzaubertes Teil sofort auffällt.

## 1.19.1 - 2026-12-19
- Fenster "Ausrüstung": Oben in der Infozeile steht jetzt, etwa 24 Pixel rechts neben "Stufe ... Chance", eine Zusammenfassung der Verzauberungen: "Alle 8 Teile sind verzaubert" (grün) oder "7 Teile verzaubert, 1 noch nicht: Rücken" (golden und orange, mit den Plätzen). Gezählt werden die getragenen Teile, die verzaubert sind (Verzauberung oder Rüstungsset) oder noch nicht (Melder oder graues "nicht verzaubert"); alle anderen Plätze zählen nicht. Gibt es nichts zu zählen, bleibt die Zeile leer.
- Technik: Ausruestung.lua bekommt enchSummary; ausrCells setzt enchOpen; ausrBuild legt f.ench an (kein Umbruch), ausrFill füllt es. Der Weg ausrEquipped, merge, ausrCells und recipesScan wurde mit gespielten Daten durchgeprüft: Es gingen keine Felder verloren. Kein neues Top-Level-local.

## 1.19.0 - 2026-12-19
- Fenster "Ausrüstung", Spalte "Getragen und Verzauberung": Ist die Verzauberung eines getragenen Teils ein Rüstungsset aus der Lederverarbeitung (Brust, Beine, Füße, Hände; erkannt an der Verzauberungsnummer oder an einem Rüstungsbonus von 8, 16, 24, 32 oder 40 im Text), steht davor golden und fett "Rüstungsset:" statt "Verzaubert:".
- Neu, Melder: Fehlt einem getragenen Teil die Verzauberung und lässt sie sich leicht nachholen, zeigt Zeile 2 ein Berufssymbol (14 Pixel) und einen orangen fetten Text: "Rüstungsset fehlt - <Name> in der Tasche", "Verzauberung fehlt - kannst du selbst" (du kennst ein passendes Rezept) oder "Rüstungsset fehlt - kannst du herstellen" (du kennst ein Rezept für ein Rüstungsset). Das Daraufzeigen nennt unter "Leicht zu machen:" bis zu acht Möglichkeiten. Statt des Melders bleibt das graue "nicht verzaubert" nur stehen, wenn nichts leicht zu machen ist. Materialien werden nicht geprüft.
- Wichtig: Die Rezeptnamen merkt sich der SoftGuider erst, wenn du die Berufsfenster nach diesem Update einmal geöffnet hast (SarevocSoftGuiderCharDB.recipeNames).
- Technik: Ausruestung.lua bekommt KIT_SLOTS, KIT_IDS, KIT_ITEMS, isKitText, isKit, enchantLabel, recipeTarget, recipeFits und missing. Hauptdatei: Find.ausrBagKits neu; Find.ausrEnchant liefert die Art als dritten Wert; ausrEquipped ergänzt kit, kind und is2H; recipesScan merkt Namen; ausrCells, ausrEnchShow, ausrHover, ausrBuild, ausrFill erweitert. Kein neues Top-Level-local.

## 1.18.1 - 2026-12-19
- Fenster "Ausrüstung": "Verzaubert:" steht jetzt golden und fett vor der Verzauberung, statt grau. "nicht verzaubert" bleibt grau.
- Technik: Find.ausrEnchShow und Find.ausrPixel; das fette Wort ist zweimal gezeichnet, um einen Bildpunkt versetzt.

## 1.18.0 - 2026-12-19
- Das Fenster "Ausrüstung" ist breiter (1120) und zeigt je Platz zwei Zeilen. Spalten: Platz, "Getragen und Verzauberung" (unter dem Teil grün die Verzauberung, grau "nicht verzaubert", wenn der Platz sich verzaubern ließe), "Besser im Besitz", "Vorschlag und Fundort" und "Gewinn". Die Spalte "Getragen" liest bei jedem Füllen neu, eine frische Verzauberung erscheint sofort.
- Neu: Je Platz der beste erstrebenswerte Fund mit Fundort: "Beute:" (NPC, Ort, Chance ab 5 %), "Quest:", "Händler:" (mit Preis, "begrenzt" wenn die Menge begrenzt ist) oder "Selbst herstellen:" (nur bei einem Rezept, das du kennst). Gesucht wird unter Polestars Gegenständen von Stufe -12 bis Stufe +3; Fernkampfwaffen, Wurfwaffen und Nebenhandwaffen zählen mit (Jäger), Taschen, Munition, Köcher, Wappenröcke und Hemden nicht. Das Daraufzeigen nennt die besten drei Vorschläge des Platzes mit Gewinn und Quelle. Ein Klick auf einen Quest-Vorschlag führt wie bisher; die übrigen Arten tun beim Klick nichts.
- Der Knopf leuchtet weiter nur bei Besitz oder Questbelohnung, nicht bei jeder Beute.
- Rezepte merkt sich der SoftGuider je Charakter (SarevocSoftGuiderCharDB.recipes), sobald ein Berufsfenster geöffnet wird oder ein Rezept neu gelernt ist.
- Technik: Ausruestung.lua bekommt enchantId, enchantFromLines, enchantState, coins, sourceLine, acceptSource; merge nimmt ein viertes Argument (weitere Vorschläge) und liefert questBest, reward und alts. Hauptdatei: Find.ausrEnchant, ausrCand, ausrSuggest, ausrSub, recipesInit, recipesScan, knownRecipe. Kein neues Top-Level-local.

## 1.17.1 - 2026-12-18
- Der Knopf Stoff mit dem Berufsmenü erscheint jetzt bei jedem Beruf, nicht mehr nur bei Schneiderei oder Erster Hilfe. Auch ein Schmied, Lederer oder Alchemist kommt so an den Lehrer für den nächsten Rang, den Bedarfsverkäufer und die Materialsuche seines Berufs.
- Technik: Die Automatik des Knopfs cloth fragt Find.craftProfs(Find.rank), also dieselbe Liste wie "Deine Berufe" im Menü. Kein neues Top-Level-local.

## 1.17.0 - 2026-12-18
- Knöpfe, die in der Knopfzeile nicht mehr Platz haben, erscheinen jetzt in einer zweiten Reihe darunter (höchstens 10 mehr). Die erste Reihe bleibt wie bisher; Suchfeld und Fragezeichen rutschen nur dann nach unten, wenn die zweite Reihe Knöpfe hat.
- Technik: Find.pick teilt auf zwei Reihen auf, Find.autoList und Find.selected liefern weiter Reihe 1 (zweiter Rückgabewert Reihe 2), Find.rows beide. Find.makeRow baut 20 Plätze, Find.iconsRefresh setzt Leistenhöhe (106/136), Suchfeld und Fragezeichen neu. Handwahl bis 20. Kein neues Top-Level-local.

## 1.16.0 - 2026-12-18
- Die Einstellungsseite zeigt unter ihrem Titel grau die installierte Fassung, zum Beispiel "Version 1.16.0". So siehst du im Spiel, ob die neueste Fassung läuft.
- Technik: Bloecke.versionText liest die Version aus dem TOC (C_AddOns.GetAddOnMetadata, sonst GetAddOnMetadata) unter pcall; ohne Angabe bleibt die Zeile weg. buildSettings setzt sie 22 Pixel unter den Titel. Kein neues Top-Level-local.

## 1.15.1 - 2026-12-18
- Das Dungeon-Portal hinter den Vorquests ist größer (22 statt 14 Pixel). In 1.15.0 ging es neben der Schrift unter und war leicht zu übersehen. Im Tooltip ist es genauso groß.
- Technik: Bloecke.PORTAL ist jetzt "|A:Dungeon:22:22|a", sonst nichts geändert.

## 1.15.0 - 2026-12-18
- Jede Quest einer Vorquest-Kette zeigt jetzt hinter ihrem Namen das Dungeon-Portal des Spiels (das kleine blaue Portal der Karte), und der Tooltip sagt, für welche Dungeon-Quest sie gebraucht wird. Bisher markierte Polestar nur die Dungeon-Quests und höchstens die drei nächsten Vorstufen. Polestars eigenes Zeichen für Dungeon-Quests (der kleine Bogen) ist ebenfalls das Portal, damit es nur ein Zeichen gibt. Fehlt das Portal im Client, bleibt Polestars Zeichen stehen.
- Technik: prequestData merkt je Kettenglied { key, quest } in focus.prequestMarks (bei mehreren Dungeons der mit der niedrigeren Mindeststufe, focus.prequestLevel). Bloecke.vorquestZeichen (einmalig, nicht mit JuPolestar) wickelt Polestars Dungeons.QuestMark (Polestars Ergebnis zuerst, sonst unser Eintrag), MarkAfter (" |A:Dungeon:14:14|a" bei vorhandenem Atlas) und MarkTooltip (führendes |T..|t wird zum Atlas) um; unser Teil läuft unter pcall, bei einem Fehler gilt Polestars Ergebnis. Aufruf bei PLAYER_LOGIN und nach dem ersten Lesen einer Seite. Kein neues Top-Level-local.

## 1.14.1 - 2026-12-18
- Die Vorquests eines Dungeons schlagen keine Kettenglieder mehr vor, die erst im Dungeon beginnen. Beispiel Uldaman: "Die zerbrochene Halskette" (das Teil fällt im Dungeon) und "Die Platinscheiben" (liegen am Ende des Dungeons) tauchen nicht mehr als Vorquest auf, die Quests dahinter auch nicht. Ketten, die draußen beginnen, bleiben wie sie waren.
- Technik: prequestData merkt je Dungeon in der Liste das Feld innen { [id] = true } (start.inside, oder start.kind "item", weil Polestar Gegenstände aus dem Dungeon mit inside=false führt). dungeonPrequests bricht eine Kette ab, sobald ihr nächstes offenes Glied in innen steht; focus.prequestStates nutzt die Zahlen daraus und folgt damit derselben Regel. Kein neues Top-Level-local.

## 1.14.0 - 2026-12-18
- Polestars Leiste mit Fortschritt, Schrittanzeige und Reitern steht wieder oben am Fenster und blendet sich außerhalb von Dungeons nicht mehr aus. Bisher saß sie unten direkt über unseren Knöpfen und war im durchsichtigen Fenster nur zu sehen, solange die Maus darüber war. In Dungeons und Schlachtzügen zeigt Polestar sie wie bisher nur unter der Maus; beim Verlassen ist sie von selbst wieder da. Das Fenster wächst weiter nach oben, unsere Knöpfe bleiben stehen.
- Technik: Stand 7 der Ansicht (LOOK_VERSION 7) setzt ui.barsBottom einmal je Profil aus. Bloecke.leiste setzt ui.barShown bei PLAYER_ENTERING_WORLD, ZONE_CHANGED_NEW_AREA und nach jedem Profilwechsel: an außerhalb von Instanzen, aus in Dungeon (party) und Schlachtzug (raid); mit JuPolestar nicht. Kein neues Top-Level-local.

## 1.13.0 - 2026-12-18
- Polestars Fenster zeigt Aufgabe und Weg getrennt: oben ein Rahmen AUFGABE um Schrittkopf, Ziele und Tipp, darunter ein Rahmen WEG um Reise, "Wenn du schon hier bist", "Danach" und "Unterwegs". Polestar bleibt unverändert, SoftGuider zeichnet die Rahmen dazu. Über dem Schritttitel ist dafür etwas mehr Luft (Polestars Abstand über dem Titel 16 statt 10, einmal je Profil gesetzt, in Polestars Einstellungen änderbar). Im Kompaktmodus bleibt alles wie bisher.
- Technik: Stand 6 der Ansicht (LOOK_VERSION 6) setzt guideWindow.stepSpace 16. Die Tabelle Bloecke (kein weiteres Top-Level-local als diese eine) hakt hinter Polestars GF.Layout (hooksecurefunc, bei ersetzter Funktion neu) und hängt zwei Rahmen per SetPoint an GF.parts.card bzw. an das erste und letzte sichtbare Teil von journey, here, after, along, upnext; Teile mit fremdem Anker, Kompakt- und Minimalmodus und eine unsichtbare Karte blenden die Rahmen aus. Alles in pcall.

## 1.12.0 - 2026-12-18
- Polestars Fenster wächst nach oben, seine Knopfzeile sitzt unten direkt über unserer Leiste: die Knöpfe bleiben stehen, egal wie lang ein Schritt ist. Einmal je Polestar-Profil gesetzt, das Fenster rückt dabei einmal so, dass es nach oben so viel Platz hat wie bisher nach unten. Zurück in Polestars Einstellungen: nach oben wachsen, Leisten unten.
- Technik: Stand 5 der Ansicht (LOOK_VERSION 5) setzt ui.growUp und ui.barsBottom; die Lage ui.pos wird einmal von der Oberkante auf die Unterkante umgerechnet (Höhe nach CapHeight, sonst Bildhöhe mal ui.maxHeight, untere Grenze 130). Kein neues Top-Level-local.

## 1.11.0 - 2026-12-17
- Der Dungeon-Knopf (und ein Haken im Dungeon-Fenster) führt jetzt nur noch zum Eingang des Dungeons. Die Runde über die Questgeber ist weg; wer die Vorquests will, nimmt den Knopf Vorquests. Der Chat sagt "<Dungeon>: Polestar führt dich zum Eingang." und der Reiter heißt "Dungeon: <Name>"; bei mehreren Eingängen steht der gewählte dahinter in Klammern, etwa "Uldaman: Polestar führt dich zum Eingang (Vordereingang)." und "Dungeon: Uldaman (Vordereingang)". Beim Eingang "Nächster" steht dort das Gebiet des Eingangs, den Polestar gerade nimmt (etwa "Brennende Steppe").
- Neu: Dungeons mit mehreren Eingängen haben in ihrer Zeile einen Knopf links vom Haken "erledigt" mit dem gewählten Eingang. Ein Klick wechselt zum nächsten (nach dem letzten wieder zum ersten); der Tooltip nennt Eingang, Hinweis und den nächsten. Wird dieser Dungeon gerade angeführt, gilt der neue Eingang sofort. Die Wahl merkt sich der SoftGuider je Charakter, das Gebiet in der Zeile folgt dem Eingang.
- Die Dungeons mit Wahl: Uldaman (Vordereingang, Hintereingang; beim Vordereingang gilt von zwei Türen die nähere), Stratholme (Haupttor für die lebende Seite, Dienstboteneingang für die untote; fehlt der Schlüssel zur Stadt, sagt der Chat es), Schwarzfelsspitze (Nächster, Sengende Schlucht, Brennende Steppe), Scharlachrotes Kloster (Friedhof, Bibliothek, Waffenkammer, Kathedrale) und Düsterbruch (Ost, West, Nord).
- Das Dungeon-Fenster ist breiter (600 statt 520 Punkte).
- Fehler behoben: Beim Klick auf Vorquests wurde das Polestar-Fenster nicht geöffnet, weil die Zeile dafür in einem Kommentar stand.
- Technik: Die Eingänge hängen an der Tabelle Find (Find.ENT, Find.entOptions, Find.entIndex, Find.entName, Find.entLabel, Find.entCycle, Find.entPoint), kein neues Top-Level-local. goDungeon ruft Polestars PickUpAll nicht mehr; die Daten der Eingänge stammen aus Polestar_Codex\Dungeons1.lua.

## 1.10.0 - 2026-12-17
- Das Stoff-Menü hat jetzt zwei Stufen. Stufe 1: oben "Stoff-Mobs hier im Gebiet" wie bisher, darunter die Überschrift "Deine Berufe" und eine Zeile je gelerntem Beruf mit Fertigkeit und ">" rechts. Lehrer und Verkäufer stehen nicht mehr in Stufe 1. Ein Klick auf einen Beruf öffnet rechts daneben Stufe 2 (oben auf gleicher Höhe wie die Zeile); ein zweiter Klick auf denselben Beruf schließt sie, ebenso Esc und der Knopf Stoff (beide Stufen zusammen).
- Stufe 2 zeigt oben "<Beruf> <Fertigkeit>/<Obergrenze> - nächster Rang: <Rang>" (Lehrling, Geselle, Experte, Fachmann, Meister; bei Nebenberufen ohne Rangteil) und darunter, je mit Ziel und Reisezeit: "Nächsten Rang lernen", "Lehrer für Rezepte", "Verkäufer für <Bedarf>" (nur bei Berufen mit Bedarf) und "Handwerkswaren". Danach ein dünner Trenner und die Materialsuchen: Leder (Lederverarbeitung, Kürschnerei), Kräuter (Kräuterkunde, Alchemie), Erz (Bergbau, Schmiedekunst, Ingenieurskunst), Fischschwärme (Angeln), Stoff (Schneiderei, Erste Hilfe), je "hier im Gebiet" und "bestes Gebiet für deine Stufe/Fertigkeit". Kochen und Verzauberkunst haben keine Materialzeilen.
- Fehler behoben: Der Lehrer für den nächsten Rang wurde bisher nach Entfernung gewählt und ließ Lehrer in Dungeons aus - ein Verzauberer mit Fertigkeit 225 wurde zu einem Lehrer geschickt, der nur bis 225 lehrt, statt zu Annora in Uldaman. Jetzt gilt Polestars Berufsdatenbank: Der Lehrer muss den nächsten Rang lehren und die Fertigkeit annehmen (Tor), auch wenn er in einem Dungeon steht - dann führt Polestar bis zum Eingang, die Zeile nennt "<NPC>, in <Dungeon> (Dungeon)" und in Grau "Weg bis zum Eingang, <Gebiet> <x>,<y>". Reicht die Fertigkeit noch nicht, steht die Zeile grau mit "ab Fertigkeit <Zahl>", beim höchsten Rang "höchster Rang erreicht".
- Die Suche sucht auch auf anderen Kontinenten: Bleiben nach dem Filter höchstens 8 Lehrer übrig, werden alle nach Reisezeit verglichen, sonst die 8 nächsten auf deinem Kontinent (nach Luftlinie), und liegt keiner auf deinem Kontinent, die der anderen. "Lehrer für Rezepte" nimmt den nächsten Lehrer, dessen höchster Rang mindestens dein Rang ist und dessen Tor deine Fertigkeit durchlässt.
- Neu: Fester Weg. Was du mit einem Knopf als Ziel wählst, bleibt, bis du dort bist oder einen anderen Knopf des SoftGuiders drückst. Beim Setzen steht eine Zeile im Chat ("Fester Weg: <Titel> - bleibt, bis du dort bist oder einen anderen Knopf drückst."), beim Ankommen "Am Ziel: <Titel>. Der feste Weg ist aufgehoben." (der Polestar-Reiter bleibt offen). Angekommen heißt: bis auf 25 Yards am Ziel, bei einem Dungeon schon beim Betreten, bei einem Ziel nur mit Gebiet im Gebiet (stehst du dort schon beim Wählen, gibt es kein Ankommen). Der Weg überlebt /reload und fällt, wenn sein Reiter zu ist.
- Fester Weg: Solange er gilt, ersetzt der SoftGuider den Reiter von sich aus nicht mehr: keine Gebiet-Meldung beim Gebietswechsel, keine Übernahme der Gebiet-Vorgabe des Gruppenleiters ohne Frage, kein Schließen der anderen Reiter fürs gespielte Gebiet, keine Neuplanung der Abgaberunde bei Quest-Ereignissen, kein Questie-Fokus-Reiter und kein Hochschalten des Gebiet-Reiters beim Bibliotheksbuch. Schaltet Polestar von sich aus auf einen anderen Reiter (oder öffnet einen neuen), holt der SoftGuider den festen Reiter im nächsten Bild zurück und sagt höchstens alle 30 Sekunden "Fester Weg: <Titel> bleibt aktiv.". Wählst du selbst einen anderen Reiter (Polestars Fenster, Befehl), ist der feste Weg aufgehoben.
- Fester Weg aufgehoben wird durch jeden Klick auf ein Bedienelement des SoftGuiders: Symbolknöpfe, Menüzeilen, Gebiet prüfen, Nächstes Gebiet, Solo, Gruppe, Dungeon, Neu laden, Suchfeld und Minimap-Menü. Fest werden die Wege der Symbolknöpfe (Ziel mit Koordinaten bei Flugmeister, Gasthaus, Lehrer und Verkäufern, Gebiet bei den Suchen), des Dungeon-Knopfs (Eingang) und der Vorquests.
- Technik: Die Tabelle Find wird jetzt oben in der Datei angelegt, weil der feste Weg auch von früheren Teilen aus gefragt wird. Find.open nimmt als sechstes Argument das Ziel des festen Wegs. Neu: Find.gatherRun, Find.gatherBest, Find.clothRun, Find.lockSet, Find.lockClear, Find.locked.

## 1.9.0 - 2026-12-17
- Der Knopf Stoff öffnet jetzt ein Menü (zweiter Klick oder Esc schließt es). Oben steht "Stoff-Mobs hier im Gebiet" - das tut, was der Knopf bisher sofort tat. Darunter steht für jeden deiner Berufe (Schneiderei, Lederverarbeitung, Alchemie, Schmiedekunst, Ingenieurskunst, Verzauberkunst, Kräuterkunde, Bergbau, Kürschnerei, Kochen, Erste Hilfe, Angeln) eine Gruppe mit dem Rang und zwei Zeilen: "Lehrer für <Beruf>" und "Verkäufer für <Bedarf>" (zum Beispiel Schneiderbedarf, Alchemiebedarf, Kochbedarf).
- Gesucht wird der nächste Lehrer und der nächste Verkäufer auf deinem Kontinent, gemessen an der Reisezeit von dort, wo du stehst, nur unter Leuten, mit denen deine Seite handelt. Die Zeile zeigt Gebiet und Reisezeit, der Tooltip den Namen. Ein Klick führt dich über Polestar hin und nennt den Namen im Chat. Gibt es für einen Beruf keinen Bedarfsverkäufer (Kürschnerei, Erste Hilfe) oder ist keiner erreichbar, nimmt die Zeile den nächsten Verkäufer für Handwerkswaren; findet sich gar keiner, steht sie grau mit "keiner gefunden".
- Die Rechnung läuft still nacheinander im Hintergrund (bis dahin steht "..."), je Beruf einmal; das Ergebnis gilt, bis du das Gebiet wechselst. Mehr als 12 Zeilen scrollen mit dem Mausrad.
- Die Bedarfsverkäufer erkennt der SoftGuider am englischen Untertitel im Polestar-Codex (zum Beispiel "Tailoring Supplies"); die deutschen Zeilentexte stammen vom SoftGuider selbst.

## 1.8.0 - 2026-12-17
- Neu: Knopf am Rand der Minimap (Symbol Weltkarte, Name SarevocSoftGuiderMinimapButton). Mit der linken Maustaste lässt er sich am Rand entlang verschieben, die Stelle merkt sich der SoftGuider für das ganze Konto (rund und eckig); direkt nach dem Ziehen löst der Loslass-Klick nichts aus. Der Tooltip nennt "Klick: Menü" und "Ziehen: am Rand verschieben".
- Neu: Ein Klick auf den Knopf öffnet ein Menü (zweiter Klick oder Esc schließt es) mit den Aktionen der Knopfleiste: Gebiet prüfen, Nächstes Gebiet, Abgeben (Abgaberunde), Flugmeister (öffnet dessen Menü), Neu laden und Gebiet prüfen; Spielweise als Haken (Automatik, Solo spielen, Gruppe - wie die Modusknöpfe, ein Dungeon-Modus endet dabei) und Dungeon; Schnellsuche (Bestes Gebiet zum Leveln, Ausrüstungs-Upgrade, Klassenquests, Nächstes Gasthaus, Zu einem Gruppenmitglied); Haken "Knopfleiste anzeigen" und Einstellungen. Die Haken lesen nach jeder Aktion neu.
- Ist die private Fassung JuPolestar aktiv, zeigt das Menü nur den Hinweis "JuPolestar ist aktiv, der SoftGuider bleibt aus." und Schließen.
- Neu: `/softguider minimap` schaltet den Knopf aus und wieder ein; die Wahl bleibt nach dem Neuladen.
- Technik: neue Datei `SarevocSoftGuider_Minimap.lua` (in der TOC zuletzt); die Hauptdatei stellt am Ende die Tabelle `ns.Menu` bereit (ohne neues Top-Level-local).

## 1.7.0 - 2026-12-16
- Der Knopf Flugmeister öffnet jetzt ein Menü (zweiter Klick oder Esc schließt es). Oben steht "Nächster Flugmeister hier" - das tut, was der Knopf bisher sofort tat. Darunter stehen die Flugpunkte, die dir noch fehlen, auf deinem Kontinent, nächste zuerst, mit Gebiet und Reisezeit. Ein Klick auf eine Zeile führt dich dorthin, damit du den Flugpunkt entdeckst (etwa im Brachland).
- Flugmeister-Menü: Die Reisezeiten rechnet der SoftGuider still nacheinander im Hintergrund (bis dahin steht "..."), danach ordnet sich die Liste neu. Mehr als 10 Einträge scrollen mit dem Mausrad. Die unterste Zeile "Anderer Kontinent" wechselt der Reihe nach durch die Kontinente, die Polestar kennt.
- Flugmeister-Menü: Polestar weiß erst von den fehlenden Flugpunkten eines Kontinents, wenn du dort einmal die Flugkarte bei einem Flugmeister geöffnet hast; bis dahin steht ein Hinweis statt der Liste. Das Suchwort "flug" führt weiter sofort zum nächsten Flugmeister.

## 1.6.1 - 2026-12-16
- Abgaberunde: Die Runde plant sich jetzt selbst neu. Nach jeder Abgabe (oder jedem Abbruch), bei der noch Quests der Runde übrig sind, rechnet sie die Reihenfolge still ab der Stelle, an der du gerade stehst, und baut den offenen Reiter an Ort und Stelle neu (kein zweiter Reiter, er springt nicht nach vorn). Das behebt den Fall, dass dich die Runde nach der ersten Abgabe in der Burg zu einer weit entfernten Station schickte, obwohl die zweite Abgabe gleich nebenan war.
- Abgaberunde: Wird unterwegs oder durch eine Abgabe (Questkette) eine Quest abgabebereit, die noch nicht in der Runde steht, kommt sie dazu (Prüfung bei QUEST_LOG_UPDATE, höchstens einmal je Sekunde). Das Neuplanen schreibt nichts in den Chat; "Abgaberunde fertig." kommt wie bisher, wenn nichts mehr offen ist.

## 1.6.0 - 2026-12-16
- Neuer Knopf "Abgeben" (gelbes "?", in der Knopfzeile direkt nach "Meiste Erfahrung"): Ein Klick sammelt alle Quests im Log, die du abgeben kannst, und führt dich in der kürzesten Reihenfolge von Abgabeort zu Abgabeort (eine Station je NPC, offene Tour ab deiner Stelle; bis 12 Stationen exakt, darüber nächster zuerst mit Verbesserung). Der Reiter "Abgaberunde" zeigt je Station die Quests, abgegeben wird ganz normal über Polestar.
- Abgaberunde: Nicht dabei sind Abgaben in einem Dungeon oder Raid, Quests ohne bekannten Abgabeort und gescheiterte Quests; der Chat nennt sie in einer Zeile. Die Rechnung läuft still in kleinen Häppchen über mehrere Bilder, ohne Chatzeilen und ohne Ruckeln. Der Tooltip zeigt, wie viele Quests an wie vielen Stationen bereit sind.
- Abgaberunde: Die Runde zählt als gewählte Aufgabe (keine Gebiet-Vorschläge, keine Gebiet-Übernahme ohne Frage) und bleibt auch nach Neuladen und Einloggen, bis alle Quests der Runde abgegeben sind oder du einen anderen Knopf, "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", einen Dungeon oder Vorquests wählst. Dann geht der Reiter zu.
- Die Knopfzeile hat höchstens 10 Plätze; bei Jägern kann dadurch hinten ein Knopf der Automatik entfallen (von Hand wählbar auf der Einstellungsseite).

## 1.5.4 - 2026-12-16
- Gebiet-Frage: Hast du gerade eine Aufgabe gewählt (Quest abgeben, Vorquests, ein Knopf der Leiste), zeigt die Frage einen dritten Knopf "Aufgabe weitermachen" - dann bleibt die Aufgabe offen und kein Reiter geht zu.
- Gewählte Aufgabe bleibt, bis du sie selbst beendest: Beim Reisen kommt kein Gebiet-Hinweis mehr, nach dem Einloggen und Neuladen geht ihr Reiter nicht zu, eine Gebiet-Vorgabe des Gruppenleiters wird nur nach Frage übernommen, und "Gebiet prüfen" fragt auch bei passendem Gebiet erst nach ("Gebiet öffnen" oder "Aufgabe weitermachen").
- Vorquests: Ist bei einem Dungeon die letzte offene Vorquest erledigt, erscheint grün in der Bildschirmmitte "Vorquests erledigt" (mit Ton und Chatzeile), und der Reiter führt dich zum Geber der Dungeon-Quest. Sind alle Dungeon-Quests im Log, meldet er "bereit - du kannst loslegen" und zeigt am Ende den Schritt "Bereit: <Dungeon>" mit dem Weg zum Eingang; der Reiter bleibt, bis du ihn schließt.

## 1.5.3 - 2026-12-15
- Munition für Jäger: Der Knopf erkennt Bogen, Armbrust und Schusswaffe jetzt sicher (er fragte das Spiel auf einem Weg, den WoW Forever nicht zuverlässig beantwortet). Findet er trotzdem keine passende Waffe, nennt die Meldung den Grund, etwa "Fernkampfplatz leer" oder die Waffenart.

## 1.5.2 - 2026-12-15
- Dungeon-Fenster: Das Fenster richtet seine Breite nach der längsten Zeile, damit keine Zeile mehr umbricht (mindestens so breit wie bisher, höchstens 1000 Punkte).

## 1.5.1 - 2026-12-15
- Vorquests: Der Reiter mit den Vorquests bleibt jetzt offen, bis du ihn selbst beendest - mit "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", einem Dungeon oder indem du den Reiter schließt. Neuladen, Einloggen, der Neu-laden-Knopf und Gebietswechsel lassen ihn stehen.
- Vorquests: Gibt der Gruppenführer ein Gebiet vor, während der Vorquest-Reiter offen ist, fragt der SoftGuider nach, auch bei "Vorgabe ohne Frage übernehmen", und wechselt nicht von allein.
- Vorquests: Die Suchknöpfe öffnen ihre Reiter neben dem Vorquest-Reiter; sind alle sechs Plätze belegt, geht ein anderer Reiter zu, nie der der Vorquests.

## 1.5.0 - 2026-12-15
- Ausrüstungsknopf: Ein Klick öffnet jetzt das Fenster "Ausrüstung" statt Chatzeilen und einer Führung. Je Platz (Kopf bis Fernkampf) steht dort das Getragene, das beste bessere Teil aus Taschen oder gemerkter Bank (mit "+X %") und die beste Questbelohnung, die auch das Teil im Besitz übertrifft, mit Quest. Teile zeigen beim Daraufzeigen ihren Tooltip, ein Klick auf eine Zeile mit Quest führt Polestar dorthin. Hat die Bank noch nie offen gestanden, steht eine Zeile darunter. Neue Datei Ausruestung.lua (Logik, im Paket).
- Ausrüstungsknopf: Das Symbol ist eine kleine Kopie der Rüstungsfigur, die das Spiel bei beschädigter Ausrüstung zeigt, zur Laufzeit aus den Teilen von DurabilityFrame gelesen (es wird keine Grafik mitgeliefert, das Spielfenster bleibt unberührt). Teile grau, bei einem Fund grün; Plätze ohne Figurenteil (Hals, Rücken, Ringe, Schmuck) zünden einen grünen Punkt unten rechts. Der Tooltip nennt die Plätze ("Upgrade gefunden: Kopf, Ring") oder "Kein Upgrade gefunden". Lässt sich die Figur nicht lesen, bleibt das alte Symbol und nur der Punkt.
- Die Daten rechnet der SoftGuider im Hintergrund: nur außerhalb des Kampfs, höchstens alle 30 Sekunden, die Quests in Häppchen von etwa 40 je Bild. Anstoß 10 Sekunden nach dem Einloggen und bei Ausrüstungswechsel, Stufenaufstieg, Bank schließen, Quest abgeben und Taschenänderung. Das Suchwort "gear" schreibt weiter wie bisher in den Chat.

## 1.4.0 - 2026-12-15
- Ausrüstungsbewertung ohne ForeverLevelingBiS: Neue Datei `Bewertung.lua` legt, wenn das Addon fehlt, einen Ersatz der Schnittstelle `ForeverLevelingBiS_API` (Fassung 2) an. Er rechnet mit den Gewichten und der Wertung von Polestar 0.4.5.2 (GPLv3, Gewichte von PoleSim und wowsims, MIT). Damit zeigt Polestar 0.5.0 die Zeile "Aufwertung / Abwertung" im Tooltip wieder, und `CompareToEquipped`, `IsUpgrade` und `RouteUpgrades` (Ausrüstungsknopf, Gear-Suche) gehen ohne ForeverLevelingBiS. Ist das echte Addon da, bleibt der Ersatz aus. Neu im Paket: `Bewertung.lua` und `THIRD-PARTY-NOTICES.md`. Nicht übernommen: Rassenmerkmale, eigene Gewichtsänderungen, Pawn-Skalen.

## 1.3.0 - 2026-12-15
- Dungeon-Fenster: Neue Gruppe "Niedrigere Dungeons (unter deiner Stufe)" unten, anhakbar wie die anderen. Hinter jedem Dungeonnamen steht jetzt das Gebiet des Eingangs, zum Beispiel "Versunkener Tempel (Sümpfe des Elends)"; ohne bekannten Eingang steht nur der Name.
- Knopfzeile: Der Knopf mit dem gelben "!" heißt jetzt "Meiste Erfahrung" und führt zur Quest in Reichweite (Log und annehmbare), die die meiste Erfahrung bringt; die besten drei stehen im Chat.
- Knopfzeile: Der Lederknopf öffnet ein Menü mit "Hier im Gebiet" (das Gebiet, in dem du stehst; gibt es dort nichts zu häuten, ist der Eintrag grau, kein stiller Rückfall mehr) und "Bestes Gebiet für meine Stufe". Beim Fliegen wartet die Suche, bis du gelandet bist.

## 1.2.5 - 2026-12-14
- Knopfzeile: Der Knopf "Zum Gruppenmitglied im Ziel" ist jetzt immer da, nicht mehr nur in einer Gruppe. Ohne Gruppe meldet ein Klick im Chat, dass kein Gruppenmitglied da ist.

## 1.2.4 - 2026-12-14
- Knopfzeile: Neuer Knopf ganz hinten, "Zum Gruppenmitglied im Ziel", nur in einer Gruppe. Er führt zu dem Gruppenmitglied, das du als Ziel angewählt hast. Ohne angewähltes Mitglied geht es zum einzigen Mitglied, bei mehreren erscheint die Liste wie beim Knopf "Gruppe". Im selben Gebiet folgt Polestars Pfeil dem Mitglied, sonst führt Polestar zu der Stelle, an der es beim Klick war. Der Knopf behält seinen Platz ganz hinten auch bei voller Reihe, vorn wird dafür gekürzt. Auf der Einstellungsseite steht er in der Liste zum Abhaken.

## 1.2.3 - 2026-12-14
- Knopfzeile: Die Spielsymbole mit schwarzem Grund im Bild (Ruhestein, Ausrüstung, Flugmeister, Klasse, Leder, Kräuter, Erz, Fisch, Stoff) werden additiv gezeichnet: Schwarz zählt dabei nichts, der Grund ist also durchsichtig, helle Teile leuchten, sehr dunkle Teile werden blass. Die Symbole mit eigenem Alphakanal (Ausrufezeichen, Gold) und das Gruppenportrait bleiben wie sie waren. Abschaltbar im Code über `Find.ICON_KEY_BLACK = false`.

## 1.2.2 - 2026-12-14
- Knopfzeile: Die Symbole der Reihe sind wieder voll deckend. Durchsichtig ist nur die schwarze Kachel hinter ihnen (ab Werk ganz, einstellbar im Code über `Find.ICON_TILE_ALPHA`). Das ersetzt die Änderung aus 1.2.1, die Symbol und Kachel zusammen abgeschwächt hatte.

## 1.2.1 - 2026-12-14
- Knopfzeile: Das Suchfeld sitzt 7 Pixel tiefer, mit Luft zu den Symbolen, und schließt links bündig mit ihnen ab. Das Fragezeichen steht rechts am Ende der Zeile.
- Knopfzeile: Die roten Knöpfe (Gebiet prüfen, Nächstes Gebiet, Solo spielen, Gruppe, Dungeon, Fragezeichen) haben durchscheinende Flächen (Deckkraft 0,6). Schrift und das Aufleuchten unter der Maus bleiben voll.
- Knopfzeile: Auch die Symbole der Reihe samt ihrer schwarzen Kachel sind durchscheinend (Deckkraft 0,6, einstellbar im Code über `Find.ICON_ALPHA`).

## 1.2.0 - 2026-12-14
- Ab dieser Fassung gibt es nur noch den SoftGuider: Die private Fassung JuPolestar ist abgelöst. Gespeichert wird weiter in `SarevocSoftGuiderDB` und `SarevocSoftGuiderCharDB`; läuft JuPolestar noch mit, bleibt der SoftGuider aus.
- Spezialisierung automatisch erkennen (neue Einstellung, ab Werk an): Polestar bewertet Ausrüstung und wählt Talente nach dem Talentbaum mit den meisten Punkten. Der SoftGuider stellt beides einmal je Charakter und Polestar-Profil auf "automatisch", danach folgt Polestar selbst jeder Änderung des Talentbaums. Was du danach in Polestar selbst wählst, bleibt stehen. Ausgeschaltet ändert und widerruft der SoftGuider nichts.
- Der SoftGuider meldet im Chat einmal, was er erkannt hat ("Erkannt: Magier, Arkan - Polestar richtet Ausrüstung und Talente danach."), beim Einloggen und wenn sich die Talentpunkte ändern.

## 1.1.16 - 2026-12-14
- Dungeon-Vorquests: Im Dungeon-Fenster führt der Knopf "Vorquests" zu den Questgebern der Vorquests für die gewählten Dungeons (ohne Auswahl für alle im Fenster). Dazu gibt es je Dungeon einen Haken "erledigt"; solche Dungeons zählen nicht mehr und stehen grau in der Liste. Auf Wunsch (Einstellungsseite, "Dungeon-Vorquests im Gebiet zeigen", ab Werk an) nimmt der Gebiet-Reiter offene Vorquests für Dungeons deiner Stufe mit, mit dem Hinweis "Vorquest für ...".
- Suchfeld: Ein Wort und Enter in der Knopfleiste führt aus, was gemeint ist: flug, gasthaus, gear, leder, gold, leveln, klasse, kraeuter, erz, fisch, stoff, gruppe, munition, futter, zaehmen. Alles andere geht an Polestars Suche.
- Knopfzeile: Unter den Modusknöpfen stehen bis zu 10 Symbolknöpfe: Leveln, Flugmeister, Gasthaus, Ausrüstung, Klassenquest, dazu je nach Beruf Leder, Kräuter, Erz, Fischschwärme und Stoff, zuletzt Gold. Die Auswahl macht der SoftGuider je Charakter nach Klasse und Berufen; auf der Einstellungsseite lässt sie sich ausschalten und von Hand wählen.
- Fundorte: Kräuter, Erz, Fischschwärme und Stoff zeigen die dichtesten Fundstellen im Gebiet, Leder und Gold die besten Gebiete und Mobs, Leveln das beste Gebiet für dich, Klassenquest die offenen Quests deiner Klasse.
- Leder, Stoff und Gold brauchen das Addon Tnny's Mob Loot (Gold nimmt Auktionspreise von Auctionator, wenn es da ist). Ist es nicht da, kommt ein Hinweis im Chat. Ausrüstung nutzt Polestars Ausrüstungsdaten, wenn Polestar sie hat; sonst kommt ebenfalls ein Hinweis.
- Bestand und Bank: Bei jedem Bankabruf merkt sich der SoftGuider, was auf der Bank liegt (gilt bis zum nächsten Abruf). Leder, Kräuter, Erz, Stoff, Freitext und Ausrüstung nennen den Bestand in Taschen, Bank und bei deinen anderen Charakteren.
- Knopf "Gruppe": führt zu einem Gruppenmitglied. Im selben Gebiet folgt Polestars Pfeil ihm, sonst führt Polestar zu der Stelle, an der es beim Klick war. Bei mehreren Mitgliedern erscheint eine Liste.
- Jäger: Drei neue Knöpfe nur für Jäger: Munition (die beste Munition zu Waffe und Stufe, mit Weg zum Händler), Tierfutter (Futter zu Diät und Stufe des Tiers) und Zähmen (Ziel ansehen: Familie, Fähigkeiten, Einschätzung).

## 1.1.15 - 2026-12-13
- Dungeon-Auswahl: Der Versunkene Tempel gilt ab Stufe 45 statt Polestars 50 und steht als "Stufe 45-60" in der Liste. Polestars eigene Daten bleiben unverändert, "am besten ab" ist weiter Polestars Empfehlung.

## 1.1.14 - 2026-12-13
- Dungeon-Auswahl: Unter den Dungeons für deine Stufe steht eine eigene Gruppe "Mit Stärkeren (über deiner Stufe)" mit allen Dungeons darüber, nach Mindeststufe sortiert. Für alle, die von Stärkeren mitgenommen werden. Raids und Dungeons in der feindlichen Hauptstadt bleiben draußen.

## 1.1.13 - 2026-12-13

- Buchquests der Bibliothekare und Magierlehrer erscheinen erst, wenn das Buch in deinen Taschen liegt. Vorher fehlen sie im Gebiet-Reiter und in der Gebietszählung.
- Einstellungsseite: Die Haken ließen sich nicht anklicken, weil die Tooltip-Fläche der Zeile darüber lag. Jetzt sind sie Kinder dieser Fläche und gehen wieder.
- Bibliotheksbücher in der Nähe: Liegt ein offenes Buch weniger als rund 275 Meter entfernt, meldet der SoftGuider es einmal im Chat, mit Entfernung, Richtung und Abgabeort. Im Gebiet-Reiter steht es als erster Schritt, solange es näher als rund 410 Meter liegt.
- Quests, die schon im Questlog stehen, zählen für ihr Gebiet mit (auch bei der Gebietswahl: "(3 im Questlog)") und stehen im Gebiet-Reiter als eigener Schritt mit Zielen und Abgabe. Der Reiter baut sich nach Annehmen, Abgeben und Abbrechen neu, ohne nach vorn zu springen.
- Entfernungen in Metern: Polestar zeigt m und km, einmal je Profil gesetzt. Dazu stellt der SoftGuider einmal je Charakter TomToms Pfeil auf Meter und, falls OpenMap da ist, die Entfernung unter dem Wegpunktpfeil des Spiels. Danach lässt es sich dort wieder ändern.

## 1.1.12 - 2026-12-12

- Gebiet-Reiter: Quests, die das Questlog unter einem Gebiet führt, deren Questgeber aber in einem anderen Gebiet steht, kommen jetzt mit (etwa die Alterac-Quests aus Southshore, auch die Crushridge-Oger). Bisher zählte Gebiet prüfen sie, der Reiter blieb aber leer. Solche Questgeber stehen vorn in der Route, mit dem Hinweis, in welchem Gebiet sie stehen.

## 1.1.11 - 2026-12-12

- Aufräumen nach dem Einloggen wartet jetzt, bis Polestar die Reiter des SoftGuiders zurückgeholt hat (höchstens etwa 30 Sekunden). Bisher lief es zu früh und ließ alte Reiter stehen, etwa einen schon offenen Dun-Morogh-Guide.

## 1.1.10 - 2026-12-12

- Polestar lädt beim Einloggen keinen eigenen Guide mehr, wenn kein Reiter übrig ist. Bisher tauchte dann jedes Mal der erste Guide des Volkes auf, etwa Dun Morogh. Die Reiter macht der SoftGuider. Wer es zurück will: in Polestar unter Willkommen "Load a guide for me when I log in".

## 1.1.9 - 2026-12-12

- Dungeon-Fenster: Neuer Knopf Dungeon beenden. Er beendet nur den Dungeon-Modus (der grüne Haken springt zurück), die Auswahl bleibt für Abgeben.

## 1.1.8 - 2026-12-12

- Polestars Dungeon-Fenster (Quests hier) ist durchsichtig: ohne Hintergrund und Rand, die Schrift mit Umriss. Das setzt der SoftGuider einmal je Profil; in Polestars Einstellungen unter Aussehen, Tracker lässt es sich wieder ändern.

## 1.1.7 - 2026-12-12

- Dungeon-Modus: Ist ein Dungeon angehakt, springt der grüne Haken auf den Knopf Dungeon und alle anderen Reiter gehen zu. Solo spielen, Gruppe und jedes Gebiet beenden den Modus.
- Ein Dungeon ohne Quests für dich lässt sich jetzt wählen und spielen: Er bekommt einen eigenen Reiter mit dem Weg zum Eingang. Die Liste zeigt auch Dungeons, für die du keine Quests hast.
- Das Dungeon-Fenster führt mit einem Knopf Zum Dungeon; das Anhaken selbst setzt schon alles um.

## 1.1.6 - 2026-12-12

- Dungeon: "Quests einsammeln" und "Abgeben" im Dungeon-Fenster schließen alle anderen Reiter, auch Polestar-Routen. So bleibt nur das sichtbar, was für den Dungeon gilt. Die Reiter sind unter Polestars "Zuletzt geschlossen" wieder zu holen. Wer das nicht will, schaltet "Beim Gebietswechsel Reiter schließen" in den Einstellungen aus.

## 1.1.5 - 2026-12-12

- Zahnrad-Knopf unter den grünen Pfeilen: öffnet die Einstellungsseite.

## 1.1.4 - 2026-12-12

- Neu-laden-Knopf: Die grünen Pfeile sind dicker und haben einen dunklen Rand, damit sie auf jedem Untergrund
  zu sehen sind. In 1.1.3 waren sie kaum zu erkennen.

## 1.1.3 - 2026-12-12

- Neu-laden-Knopf: zwei Pfeile im Kreis, hell- und dunkelgrün, kleiner als zuvor; selbst gezeichnet.

## 1.1.2 - 2026-12-12

- Knopfleiste: beide Reihen gleich breit, gleiche Abstände, rechte Kanten bündig.

## 1.1.1 - 2026-12-12

- Der Knopf mit den runden Pfeilen lädt die Oberfläche neu und prüft danach das Gebiet neu.
- Läuft ein Gebiet, schließen die anderen Polestar-Reiter bei jeder Gebietsprüfung und nach Einloggen oder
  Neuladen, nicht nur beim Wechsel in ein neues Gebiet. Ein Questie-Fokus-Reiter bleibt offen.

## 1.1.0 - 2026-12-12

- **Einstellungsseite** unter Spielmenü - Optionen - AddOns: Haken und Werte je Spielweise (Solo, Gruppe,
  Gildengruppe), Tooltip an jeder Zeile, alles ab Werk auf den empfohlenen Werten. Der Knopf "Empfohlene
  Einstellungen" setzt zurück.
- **Spielen in der Gruppe:** Eine Quest zählt nur, wenn sie für keinen grau und für keinen zu hoch ist. In der
  Automatik zählen in einer Gruppe Elite- und Gruppenquests mit. Quests, die ein Mitspieler schon hat, kommen
  zuerst.
- **Gruppenführer gibt das Gebiet vor:** Mitspieler mit SoftGuider bekommen die Frage "Mitmachen?".
- **Reiter:** Beim Wechsel in ein neues Gebiet schließen die anderen Polestar-Reiter (bei Polestar unter
  "Zuletzt geschlossen" wieder zu holen).
- **Neu-laden-Knopf** mit den runden Pfeilen vorn in der Knopfleiste, wie `/reload`.
- Neu und abschaltbar: neues Gebiet selbst prüfen, Vorgabe ohne Frage übernehmen, Levelroute behalten,
  Knopfleiste ausblenden, Menge der Chatmeldungen.
- Polestars Verhalten bei Gruppenquests, abgebrochenen Quests und "Warten auf Mitspieler" kommt jetzt aus den
  Einstellungen und wird einmal neu gesetzt.

## 1.0.0 - 2026-12-12

Erste öffentliche Fassung.

- Knöpfe unter dem Polestar-Fenster: "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", "Dungeon".
- Grüner Haken "Gebiet wird gespielt", solange ein Gebiet geführt wird; ein Klick prüft neu und meldet das
  Ergebnis.
- Profilumschaltung nach Lage (allein, Gildengruppe, fremde Gruppe) oder fest gewählt; fehlende Profile
  "Gilde" und "Gruppe" werden angelegt.
- Merkliste für abgebrochene und erledigte wiederholbare Quests.
- Questie-Fokus führt Polestar zur fokussierten Quest.
- Ein Reiter je Gebiet; eine vorhandene Polestar-Route hat Vorrang.
- Einmalige Polestar-Ansicht: transparent, Nacht, Sternenpfad, aufgeräumtes Fenster.

# Sarevoc's PoleStar SoftGuider - Projekt

## Was es ist

Ein WoW-Addon (Lua, Classic-Client von WoW Forever, Interface 16001), das auf Polestar aufsetzt. Es schlägt
Gebiete, Quests und Dungeons vor, die zum Charakter passen, und lässt Polestar hinführen. Ab 1.2.0 ist es
die einzige Fassung, für alle und auch für den Autor. Die frühere private Fassung (JuPolestar) ist abgelöst und wird nicht mehr gepflegt.

## Grenzen, die nicht verhandelbar sind

- Polestar wird nie verändert. Der SoftGuider benutzt nur Polestars öffentliche Schnittstellen
  (`Polestar.Lookup`, `Polestar.Engine`, `Polestar.Profiles`, `Polestar.Dungeons`, `Polestar.UI.DungeonsSection`,
  `Polestar.Nav`, `Polestar.On`, `Polestar.Free`, `Polestar.Search`, `Polestar.Maps`, `Polestar.Codex`, `Polestar.Compat`, `Polestar.Names`).
- Kein Netz, kein Spielen an Stelle des Spielers: Er führt, er handelt nicht. Quests nimmt der Spieler oder
  Polestar nach dessen eigenen Einstellungen an.
- TomTom und OpenMap bekommen genau eine Einstellung (Meter), einmal je Charakter (`applyMetric`), nie mehr.
- Polestar-Einstellungen werden nur einmal je Profil gesetzt (Ansicht `LOOK`, Verhalten aus der
  Einstellungsspalte über `applySetup`, Spezialisierung "auto" über `Spec.apply`) und danach nur neu gesetzt, wenn die Einstellungsseite einen dieser Werte
  ändert.
- Gesicherte Knöpfe (`Zeichen.lua`, `Texte.lua`) hängen nur an `UIParent`, nie an den Fenstern des SoftGuiders, am Chat oder an Polestar: Der Client
  sperrt sonst auch diese Fenster im Kampf. Was addonseitig gesperrt ist (Zeichen, Pings, Nachrichten im Bosskampf), löst immer ein eigener Klick aus.
- Das Eingabefeld des Chats öffnet nur der Klick oder die Taste des Spielers. `Chat.lua` setzt dort nur Attribute und ruft nie `OpenChat`,
  `SetFocus` oder `SetText` auf: Der Client sperrt sonst im Bosskampf die Nachrichten, und das wirkt bis zum Neuladen nach. Aus demselben Grund liest
  `Texte.lua` die Verzeichnisse der Befehle und Emotes nur und füllt sie nie.
- Gespeichert wird nur in den eigenen SavedVariables `SarevocSoftGuiderDB` (Konto) und
  `SarevocSoftGuiderCharDB` (Charakter).
- Läuft das frühere private Addon `JuPolestar` noch mit, bleibt der SoftGuider aus (`originalActive`). Die Wache bleibt, damit beide nie zugleich Polestars Profile schalten; wer vom alten Addon kommt, schaltet es ab.
- Texte deutsch; als Striche nur `-` und `_`.

## Was gebaut ist (1.2.0)

Knöpfe "Neu laden", "Einstellungen" (Zahnrad), "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", "Dungeon"; Profilumschaltung
nach Lage oder fest; Merkliste; Questie-Fokus; ein Reiter je Gebiet, andere schließen, sobald ein Gebiet läuft; fertige Guides gehen von selbst zu, höchstens zwei Reiter bleiben offen (ab 1.32.0, `Find.tabPass`, Zustand nur je Sitzung in `Find.tabs`);
einmalige Ansicht; Gruppenspiel mit Stufe für alle und Gebietsvorgabe des Gruppenführers; Einstellungsseite mit
Spalten Solo, Gruppe, Gildengruppe; Quests im Questlog als Schritt im Gebiet-Reiter und in der Gebietszählung;
Buchquests nur mit dem Buch in den Taschen, Bibliotheksbücher in der Nähe (Wächter und erster Schritt);
Entfernungen in Metern (Polestar, TomTom, OpenMap); Dungeon-Vorquests (Knopf, Haken "erledigt", Gebiet-Reiter; Vorquest-Modus bleibt bis zur eigenen Wahl, ab 1.5.1; Hinweis "Vorquests erledigt" und "Dungeon bereit" mit Schluss-Schritt im Reiter, ab 1.5.4); Gebiet-Frage mit drittem Knopf "Aufgabe weitermachen" bei laufender Aufgabe (ab 1.5.4); Abgaberunde (Knopf "Abgeben": kürzeste Tour über alle abgabebereiten Quests, Planer `sghandin`, bleibt bis alles abgegeben oder ein anderer Knopf gewählt wird, ab 1.6.0, plant sich nach jeder Abgabe und bei neu bereiten Quests still neu, ab 1.6.1); Suchfeld mit Stichwörtern; Knopfzeile mit bis zu 10 Symbolknöpfen je Reihe und Charakter (Fundorte, Leder, Stoff, Gold mit eingebautem Auszug der Mobdaten von Tnny's Mob Loot, `MobData.lua` seit 1.20.0, das volle Addon hat Vorrang); Beute-Betrachter (Doppelklick auf einen Gegner außerhalb des Kampfes, `Beute.lua` seit 1.20.0, aus mit dem vollen Addon); Bestand und Bankmerker; Ausrüstungsknopf mit Tabelle (getragen, im Besitz, Vorschlag je Platz) und Hintergrundrechnung (`Ausruestung.lua`, ab 1.5.0), seit 1.37.0 groß als Rüstungsfigur links neben der Knopfzeile (`side` in `Find.BTN`, dritter Rückgabewert von `Find.pick`); Flugmeister-Menü (Knopf Flugmeister: nächster Flugmeister im Gebiet und alle fehlenden Flugpunkte je Kontinent, nächste zuerst mit Reisezeit, Klick führt hin, ab 1.7.0); Stoff-Menü (Knopf Stoff, zweistufig ab 1.10.0: Stufe 1 Stoff-Mobs im Gebiet und die Berufe, Stufe 2 je Beruf Lehrer für den nächsten Rang nach Polestars Berufsdaten auch im Dungeon bis zum Eingang, Lehrer für Rezepte, Verkäufer für den Bedarf, Handwerkswaren und Materialsuchen Leder, Kräuter, Erz, Fischschwärme, Stoff; nach Reisezeit, nur die eigene Seite, Klick führt hin, Zuordnung über den englischen Untertitel des Codex, ab 1.9.0); Dungeon-Knopf führt nur zum Eingang, bei Dungeons mit mehreren Eingängen mit Knopf je Zeile zur Eingangswahl (ab 1.11.0); Fester Weg (ab 1.10.0: ein per Knopf gewähltes Ziel bleibt bis zur Ankunft oder bis zu einem anderen Knopf; nichts Selbstständiges ersetzt den Reiter, Haken auf Polestars Engine.SelectTab und Engine.OpenTab holt ihn zurück; Zustand `SarevocSoftGuiderCharDB.lock`); rotes X "Auswahl aus" als letzter Knopf (ab 1.22.0; seit 1.31.0 schaltet es alle Routen aus: Reiter in Polestar, eigene Modi, Questie-Fokus, Verfolgung des Spiels, Kartenziel, TomToms Pfeil, und öffnet nichts neu); Minimap-Knopf (ziehbar, Winkel im Konto, `/softguider minimap`) mit Klickmenü der Knopfleisten-Aktionen und der Spielweise (`SarevocSoftGuider_Minimap.lua`, Ausfuhr `ns.Menu` am Ende der Hauptdatei, ab 1.8.0); Knopf Gruppe; Jäger-Knöpfe (Munition, Tierfutter, Zähmen); Spezialisierung automatisch (Ausrüstung und Talente je Charakter und Profil auf "automatisch", Meldung der erkannten Spezialisierung). Einzelheiten in `README.md`, Fundorte im Code in `CODEMAP.csv`.

Eigene Leiste für die acht Zielmarkierungen und die vier Pings (ab 1.33.0, `Zeichen.lua`): nur die Symbole des Spiels, gesicherte Knöpfe, frei verschiebbar, Platz in `SarevocSoftGuiderDB.zeichen`, Schalter `settings.markBar`. Ein Rechtsklick auf den Griff öffnet ein kleines Fenster mit der Transparenz der Symbole (ab 1.34.0, `zeichen.fade`, 0 bis 80 %). Ein gesetztes Zeichen steht groß über dem Gegner statt klein an seinem Lebensbalken (ab 1.35.0, `Z.lift`, aus mit `zeichen.head = false`); versetzt wird nur das Bild, an den Namensplaketten des Spiels ändert sich sonst nichts. Zeigt das Spiel den Namen, hängt es über Name und Zauberzeile, sonst am Lebensbalken (ab 1.35.1, `Z.row`): Ein leeres Namensfeld hat keine Fläche und trägt nichts. Pings zeichnet das Spiel in seiner gesicherten Umgebung (`Blizzard_PingUI`); ein Addon kann sie weder versetzen noch bemerken.

Ausrüstung nach Talentlinie (ab 1.37.0): `Bewertung.lua` legt den Ersatz für ForeverLevelingBiS an und gibt dem Fenster mit `priv.Bewertung` denselben Vergleich samt Rechenweg. Verzauberungen zählen mit; ihre festen Werte stehen in `ENCHANTS`, erzeugt mit `tools\verzauberungen.py`, weil `C_Item.GetItemStats` sie nicht nennt. Hauptzahl ist das Gewicht der Talentlinie im Dungeon (oder was in Polestar eingestellt ist), "allein" das Gewicht beim Questen; beides wird nie gemischt. `GetGain` muss genau der Unterschied zweier `ScoreItem`-Werte bleiben, denn Polestar findet daran den Platz. Fehlt `priv.Bewertung`, weil das echte Addon da ist, vergleicht Polestar wie bisher. Effekte ohne festen Wert zählen nicht.

Kanalknöpfe am Chatfenster (ab 1.36.0, `Chat.lua`): je Kanal ein Knopf in dessen Farbe (/s, /p, /ra, /g, /w, wahlweise /y, dazu die nummerierten Kanäle), unten links am Eingabefeld oder oben rechts neben den Reitern, Schalter `settings.chanBar`, Platz und Auswahl in `SarevocSoftGuiderDB.kanal` (je Knopf nur die Abweichung von ab Werk). Der Linksklick fällt durch den Knopf auf das Eingabefeld, dessen Klickfläche solange bis dorthin reicht (`K.reach`); ist das Feld verborgen (Chatstil "Klassisch"), liegt der Klick außerhalb des Kampfes auf dem Tastenbefehl "Chat öffnen". Ob der erste Weg im Spiel zum Ziel führt, merkt sich `kanal.hit` oder `kanal.miss`; nach einem Fehlschlag nimmt der Knopf den zweiten. Seit 1.37.0 wechselt der Kanal einmal mit der Gruppe (`K.group` merkt den Übergang, `K.join` stellt ein, sobald kein Feld offen ist; aus mit `kanal.auto = false`), und der Hintergrund ist durchsichtig (`K.fade`, `kanal.fade` in Prozent, fehlt = 100).

Emote- und Textknöpfe am Chatfenster (ab 1.38.0, `Texte.lua`): bis zu zwölf Bilder oben rechts neben den Reitern, Schalter `settings.textBar`, Bild und Text je Platz in `SarevocSoftGuiderDB.texte` (nur die Abweichung von ab Werk, `T.FACTORY`). Jeder Knopf ist ein `SecureActionButton` vom Typ `macro`; gesendet wird vom Spiel selbst, deshalb geht es auch im Kampf. Ein Text ohne Schrägstrich geht in den Kanal, der im Eingabefeld des ersten Chatfensters steht; ist ein anderes Fenster das benutzte, leiht `T.before` ihn für den einen Klick und gibt ihn im nächsten Bild zurück. Gebaut, verschoben und neu belegt wird nur außerhalb des Kampfes (`T.due` holt es nach). `T.high` ist die Oberkante über dem Chat, danach richten sich die Kanalknöpfe, wenn sie auch oben stehen. Die Bilder zeichnet `tools\bilder.py` nach `Bilder.tga`; gemerkt wird die Nummer eines Bilds, neue kommen deshalb nur hinten dazu.

Im Spiel noch nicht geprüft: aus 1.38.4 Klicks auf den Lebensbalken und der Doppelklick im Dungeon (geprüft im Nachbau; der Doppelklick mit 0,7 s Frist selbst ist seit 26.12.2026 im Spiel abgenommen); aus 1.38.0 Texte in den Kanal, Senden im Kampf und im Bosskampf und das Fenster zum Festlegen (geprüft im Nachbau mit dem echten Klick-, Makro- und Chatcode des Clients; dass ein Klick auf ein Bild das Emote sendet, ist seit 25.12.2026 im Spiel bestätigt); aus 1.38.1 das Grün an der Figur für Plätze ohne eigenes Teil; aus 1.37.0 der Rechenweg im Tooltip (die Rechnung mit Verzauberungen selbst ist seit 26.12.2026 im Spiel gesehen, das Opal-Medaillon steht dort grau mit -23 %; das Fenster mit allen Namen aus 1.38.2 ist am selben Tag abgenommen), der Wechsel des Kanals mit der Gruppe und der durchsichtige Hintergrund (die große Rüstungsfigur ist seit 25.12.2026 im Spiel gesehen); Kanalknöpfe am Chatfenster: Nachrichten im Bosskampf, das Fenster zum Rechtsklick und der Wechsel des Platzes (geprüft im Nachbau mit dem echten Chatcode des Clients; dass ein Klick auf einen Knopf das Eingabefeld öffnet, ist seit 25.12.2026 im Spiel bestätigt); Fenster am Griff der Zeichenleiste und Transparenz der Symbole (benutzt, aber nicht einzeln abgenommen); Ping ohne Ziel in der Leiste für Zeichen und Pings (die Leiste selbst ist seit 24.12.2026 abgenommen, das Zeichen über dem Gegner seit 25.12.2026); Breite der Einstellungsseite und der Auswahlfelder, `C_QuestLog.IsUnitOnQuest`
auf dem Forever-Client; Knopfzeile (Aufbau, Zahl der Plätze, Auswahl je Charakter), Fundpunkt-Markierungen auf der Karte, Bankmerker (Abruf und Bestandszeilen), Gruppen-Knopf (Reise zum Mitglied, Liste), Jäger-Knöpfe (Munition, Tierfutter, Zähmen); Minimap-Knopf und Menü (Lage am Rand rund und eckig, Ziehen, Haken, Aufklapprichtung; Ladetest und Mock-Test laufen, im Spiel nicht gesehen).

## Offen

- Englische Texte, falls das Addon einmal breiter verteilt wird (etwa über CurseForge).

## Wie gearbeitet wird

- Änderungen entstehen hier; eine private Fassung gibt es nicht mehr.
- Vor jeder Fassung: Lua-Syntax prüfen, `tools\codemap-pruefen.ps1 -Projekt .` laufen lassen, Fassung in
  `SarevocSoftGuider.toc` und `CHANGELOG.md` nachziehen.
- Paket mit `tools\paket.ps1`: ZIP mit dem Ordner `SarevocSoftGuider` (TOC, Lua, MobData.lua, Beute.lua, Bewertung.lua, Ausruestung.lua, Zeichen.lua, Chat.lua, Texte.lua, Bilder.tga, SarevocSoftGuider_Minimap.lua, LICENSE, THIRD-PARTY-NOTICES.md, README.md), als
  Release-Anhang auf GitHub. Der Anhang heißt in jedem Release `SarevocSoftGuider.zip`, ohne Fassung: Der
  Download-Link oben im README zeigt auf `releases/latest/download/SarevocSoftGuider.zip` und findet ihn nur
  unter diesem Namen.
- Beutedaten (Ju, 19.12.2026: "Über Tnny"): Die Forever-Daten kommen über Tnny's Mob Loot, nicht direkt von
  Everloot. Bringt ein Update von Tnny's Mob Loot neue Daten, `tools\mobdaten.py` laufen lassen, die Tests
  `ssg-mobdaten-test.py`, `ssg-beute-test.py` und `ssg-verborgen-test.py` prüfen und als neue Fassung veröffentlichen.
- Verborgene Werte (Dungeon): Was Addons damit dürfen, steht je Funktion in Blizzards Schnittstellenbeschreibung
  (github.com/Gethe/wow-ui-source, Zweig `forever`, `Blizzard_APIDocumentationGenerated`): Nur `SecretArguments =
  "AllowedWhenTainted"` nimmt sie an. Vor jeder neuen Funktion dort nachsehen, nicht raten (1.28.0 ging daran vorbei).

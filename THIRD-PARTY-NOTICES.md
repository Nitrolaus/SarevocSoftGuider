# Drittanteile

Der SoftGuider selbst steht unter der GPLv3 (siehe `LICENSE`). Folgende Teile stammen aus fremder Arbeit.

## Polestar 0.4.5.2 - GPL-3.0

- Quelle: Polestar 0.4.5.2, Paket `Polestar-0.4.5.2.zip`
- Urheber: Copyright (c) 2026 The Polestar authors
- Lizenz: GNU General Public License, Version 3 (GPL-3.0), Text in `LICENSE` von Polestar und in diesem Ordner
- Was übernommen wurde (in `Bewertung.lua`, abgeleitet, nicht unverändert kopiert):
  - die Gewichtstabellen je Klasse und Spezialisierung aus `Gear/Weights.lua` (Klassen, Formelgewichte, Rüstungs- und Waffenfähigkeiten der Klassen) und die Gewichtsbänder aus `Gear/SpecData.lua` (Dungeon, Questen, Heilen), ohne die Rassenmerkmale
  - die Wertung und der Vergleich mit dem Getragenen aus `Gear/Gear.lua` (Gegenstandswerte aus `C_Item.GetItemStats`, Summe aus Wert mal Gewicht mit Schulenkappe, Ringe und Schmuck, Zweihänder gegen Haupt- plus Nebenhand, leerer Platz, Tragbarkeit) und das Lesen der Talentpunkte zur Spezialisierung
- Wozu: Polestar 0.5.0 bewertet Ausrüstung nur über die Schnittstelle `ForeverLevelingBiS_API`. Fehlt das Addon ForeverLevelingBiS, legt `Bewertung.lua` einen Ersatz dieser Schnittstelle an, der mit den Zahlen und der Wertung von Polestar 0.4.5.2 antwortet.
- Änderungen: neu geordnet, Zugriffe auf den Client abgesichert (`pcall`), Ausgabe in den Namen der Schnittstelle.

## PoleSim und wowsims - MIT

Die Gewichtsbänder in `Gear/SpecData.lua` hat Polestar mit PoleSim (https://polesim.petllama.com) simuliert, das auf wowsims (https://github.com/wowsims) aufbaut. Sie stehen unverändert in `Bewertung.lua`. Die Gewichte für Raids in `Raidgewichte.lua` stammen aus derselben Quelle, bezogen über PoleSim Gear (siehe unten). Lizenztext von wowsims:

```
MIT License

Copyright (c) 2024 wowsims team

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## PoleSim Gear 1.1.1 - GPL-3.0

- Quelle: https://github.com/petllama/polesim-gear, Autor petllama, Lizenz GNU General Public License, Version 3 (GPL-3.0-only)
- Was übernommen wurde:
  - `Raidgewichte.lua` ist ein **veränderter Auszug** aus `Data/Weights.lua`: nur die Zahlen für Raids ab Stufe 60 und die Trefferchance aus Talenten, in der Form von `Bewertung.lua`, ohne die Werte für das Tempo der Waffen. Die Zahlen sind unverändert; gerechnet hat sie PoleSim (MIT, siehe oben). Erzeugt von `tools\raidgewichte.py`, nicht von Hand geändert.
  - `Trefferchance.lua` folgt der Rechnung aus `Bands.lua` und `Score.lua`: die Grenzen je Zweck und was jenseits davon mit zwei Waffen noch zählt. Neu geschrieben, kein kopierter Code.
- Nicht enthalten sind das Addon selbst, seine Gegenstandsdaten und seine Bilder.

## MobData.lua: Auszug aus Tnny's Mob Loot - GPL-3.0 und CC BY-SA 4.0

`MobData.lua` ist ein **veränderter Auszug** aus den Datendateien von Tnny's Mob Loot 1.14.0-data20261231 (Autor Tony Perez, Addon-Code GPL-3.0). Die Datei steckt im Paket, damit Leder, Stoff und Gold ohne das Addon laufen; ist Tnny's Mob Loot installiert, lädt sie nicht.

- Klassik-Schätzungen (`StarterData.lua`, hier `starter`): aus dem Projekt CMaNGOS classic-db (https://github.com/cmangos/classic-db), Lizenz GPL-3.0, Datei über Tnny's Mob Loot bezogen (Tony Perez, GPL-3.0)
- Forever-Dropraten (`ForeverData.lua`, hier `forever`): Everloot contributors (https://everloot.app), Lizenz Creative Commons Attribution-ShareAlike 4.0 (CC BY-SA 4.0), https://creativecommons.org/licenses/by-sa/4.0/. Auszüge davon stehen weiter unter CC BY-SA 4.0.
- Änderungen: Übernommen sind alle Mobs mit Beute oder Häuten, von jedem aber nur die Felder, die der SoftGuider liest. Der Merker für Weltdrops und die Karte fehlen. Inhaltlich sind die Werte unverändert.
- Erzeugt von `tools\mobdaten.py` aus den Originaldateien (nicht von Hand geändert). Der Quellcode von Tnny's Mob Loot ist nicht enthalten.

## Dungeondaten.lua: Auszug aus Forever Dungeon Routes - GPL-3.0

- Quelle: Forever Dungeon Routes 1.8.3 (https://github.com/Checkov23/ForeverDungeonRoutes, Stand c5361eb66dfa9d8ac83e361fbfa909a47419dfd6 vom 29.12.2026), Copyright (c) 2026 Checkov23
- Lizenz: GNU General Public License, Version 3 oder später (GPL-3.0-or-later). Die Questziele darin (`Data/Quests.lua`) stehen nur unter Version 3, weil sie aus der Weltdatenbank des Projekts CMaNGOS stammen (classic-db, https://github.com/cmangos/classic-db, Commit 04bc476, GPL-3.0).
- Was übernommen wurde:
  - `Dungeondaten.lua` ist ein **veränderter Auszug** aus sieben Dateien im Ordner `Data`: Plätze der Bosse, Orte der Questziele, Verlauf der Gänge, Maße und Namen der Stockwerke, Raumnamen und Flugpunkte. Die Orte sind in Yards umgerechnet und gerundet, 25 fehlende deutsche Namen von Bossen ergänzt. Erzeugt von `tools\dungeondaten.py`, nicht von Hand geändert.
  - `Verfolgung.lua` folgt den Regeln aus `Locator.lua`: wann ein Addon den verfolgten Flugpunkt wechseln darf und woran es erkennt, dass die Zielmarke angekommen ist. Neu geschrieben, kein kopierter Code.
- Woher die Plätze dort kommen, nennt die README des Addons im Abschnitt "Credits": Routen nach Karten von aetherflask.com, abgeglichen mit den Kartendaten des Spiels; in den beiden neuen Raids nach öffentlichen Protokollen auf Warcraft Logs; in den neuen Dungeons nach Anleitungen und Videos. Namen, Maße und Flugpunkte stammen aus den Tabellen des Spiels World of Warcraft (Blizzard Entertainment).
- Nicht enthalten sind das Addon selbst, seine Texte, Zeichnungen und Kampfdaten und alle Kartenbilder. Die Karten von Santiago Reyes und die Kacheln von Blizzard stehen nicht unter der GPL.

## Forever Leveling BiS

Nichts aus dem Addon ForeverLevelingBiS ist enthalten oder kopiert. `Bewertung.lua` übernimmt nur die Namen und die Form der öffentlichen Schnittstelle `ForeverLevelingBiS_API` (Fassung 2), wie sie Polestar in `Gear/FLB.lua` beschreibt, und tritt hinter das echte Addon zurück, sobald es installiert ist.

## Werte der Verzauberungen - Zahlen aus den Tabellen des Spiels

- Quelle: die Tabellen `SpellItemEnchantment` und `SpellEffect` des Spiels World of Warcraft (Blizzard Entertainment), Fassung 1.60.1.71619, gelesen über https://wago.tools
- Was daraus stammt (in `Bewertung.lua`, Tabelle `ENCHANTS`): zu 280 Verzauberungsnummern die festen Zahlenwerte, etwa 1892 = Ausdauer 10. Texte, Namen, Bilder und die Tabellen selbst sind nicht enthalten.
- Wozu: Die Schnittstelle des Spiels nennt einem Addon die Werte eines Teils ohne seine Verzauberung.
- Erzeugt von `tools\verzauberungen.py` (nicht von Hand geändert).

## Einteilung der Emotes - Angaben aus den Tabellen des Spiels

- Quelle: die Tabellen `EmotesText`, `EmotesTextSound` und `Emotes` des Spiels World of Warcraft (Blizzard Entertainment), Fassung 1.60.1.71619, gelesen über https://wago.tools
- Was daraus stammt (in `Emotes.lua`, Tabelle `E.GROUPS`): zu 59 Emotes die Kennung, etwa `WAVE`, und die Gruppe, in der es steht: mit Stimme, mit Bewegung oder nur Text im Chat. Die Namen in der Liste und die Bilder sind eigene. Die Sätze der Emotes, ihre Töne und die Tabellen selbst sind nicht enthalten.
- Wozu: Die Liste zum Anhaken ordnet die Emotes danach, was die Figur dabei tut.

## Auktionspreise aus dem Netz - Data by Umbral Market

- Quelle: Umbral Market, WoW Forever Price API (https://umbralmarket.com/forever, Beschreibung: https://github.com/umbral-market/wow-forever-price-api), ein privater Dienst, der Blizzards Auktionsdaten aufbereitet
- Nutzung: kostenlos und ohne Anmeldung zu den Bedingungen des Anbieters. Wo die Preise stehen, steht sichtbar "Data by Umbral Market" mit der Adresse; etwa eine Anfrage je Auktionshaus und Stunde, nämlich eine je neuem Stand; die Daten werden nicht verkauft und nicht als eigener Dienst weitergegeben.
- Was daraus stammt: Gegenstandsnummern, Preise und Verkaufszahlen, die der Preisholer auf dem Rechner des Nutzers selbst lädt. Weder die Pakete noch das Repository enthalten Daten von Umbral Market.

## Preisholer: Glasdesign - Apache-2.0

- Quelle: Glasdesign 0.5.0-beta.13 von Sarevoc, aus https://github.com/Nitrolaus/JG-TacRelay, unverändert unter `preisholer/extern/Glasdesign`
- Lizenz: Apache License 2.0, Text in `preisholer/extern/Glasdesign/LICENSE` und im Download unter `SoftGuider-Preisholer/Lizenzen`
- Wozu: die Oberfläche des Preisholers

## Preisholer: Laufzeit von .NET 10 - MIT

- Quelle: Microsoft.NETCore.App und Microsoft.WindowsDesktop.App 10.0.16 (Copyright (c) .NET Foundation and Contributors), Pakete `Microsoft.NETCore.App.Runtime.win-x64` und `Microsoft.WindowsDesktop.App.Runtime.win-x64` von nuget.org
- Lizenz: MIT. Die Lizenztexte aus den Paketen und Microsofts Hinweise auf weitere Bestandteile liegen im Download unter `SoftGuider-Preisholer/Lizenzen`.
- Wozu: steckt in `SoftGuider-Preisholer.exe`, damit niemand .NET installieren muss. Im Repository und im Ordner des Addons ist nichts davon.

## Questie - nur die Idee, kein Code

- Quelle: Questie 12.21.0 (https://github.com/Questie/Questie), Anzeige verborgener Gegner im Tooltip
- Lizenz: uneinheitlich. Neue Beiträge stehen unter GPLv3; für ältere bitten die Autoren in ihrer LICENSE.md, Questie im Zweifel wie "all rights reserved" zu behandeln.
- Was daraus stammt: die Idee, in Dungeons den verborgenen Namen eines Gegners vom Spiel vergleichen zu lassen und nur das Ergebnis anzuzeigen. Der Rechenweg in `Beute.lua` ist ein eigener, nach Blizzards Schnittstellenbeschreibung geschrieben. Ist Questie installiert, hängt sich `Questklick.lua` im Spiel an seine Liste und lässt sich dort den Link zur Quest geben. Code und Daten aus Questie oder QuestieDB sind nicht enthalten.

## NKMarks - nur das Vorbild, kein Code

- Quelle: NKMarks 0.1.2 von Tyrnix (CurseForge, Projekt 1884150), Leiste für Zielmarkierungen und Pings
- Lizenz: All Rights Reserved
- Was daraus stammt: die Idee einer Leiste mit den Zeichen in der ersten und den Pings in der zweiten Reihe. `Zeichen.lua` ist selbst geschrieben, nach der Oberfläche des Spiels (github.com/Gethe/wow-ui-source, Zweig `forever`). Code, Texte und Grafiken aus NKMarks sind nicht enthalten.
- Die Symbole zeigt das Spiel selbst an; es liegt keine Grafikdatei bei.

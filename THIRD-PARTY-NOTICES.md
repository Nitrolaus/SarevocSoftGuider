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

Die Gewichtsbänder in `Gear/SpecData.lua` hat Polestar mit PoleSim (https://polesim.petllama.com) simuliert, das auf wowsims (https://github.com/wowsims) aufbaut. Sie stehen unverändert in `Bewertung.lua`. Lizenztext von wowsims:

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

## MobData.lua: Auszug aus Tnny's Mob Loot - GPL-3.0 und CC BY-SA 4.0

`MobData.lua` ist ein **veränderter Auszug** aus den Datendateien von Tnny's Mob Loot 1.12.0-data20261216 (Autor Tony Perez, Addon-Code GPL-3.0). Die Datei steckt im Paket, damit Leder, Stoff und Gold ohne das Addon laufen; ist Tnny's Mob Loot installiert, lädt sie nicht.

- Klassik-Schätzungen (`StarterData.lua`, hier `starter`): aus dem Projekt CMaNGOS classic-db (https://github.com/cmangos/classic-db), Lizenz GPL-3.0, Datei über Tnny's Mob Loot bezogen (Tony Perez, GPL-3.0)
- Forever-Dropraten (`ForeverData.lua`, hier `forever`): Everloot contributors (https://everloot.app), Lizenz Creative Commons Attribution-ShareAlike 4.0 (CC BY-SA 4.0), https://creativecommons.org/licenses/by-sa/4.0/. Auszüge davon stehen weiter unter CC BY-SA 4.0.
- Änderungen: Es sind nur die Mobs übernommen, die die Leder-, Stoff- und Gold-Suche brauchen, und von jedem nur die Felder, die der SoftGuider liest; bei Forever nur Mobs, deren Name zum Starter-Eintrag passt und die mindestens 20 Kills haben. Bei den Drops fehlen die Questgegenstände (Merker `q`), wo andere Drops bleiben. Inhaltlich sind die Werte unverändert.
- Erzeugt von `tools\mobdaten.py` aus den Originaldateien (nicht von Hand geändert). Der Quellcode von Tnny's Mob Loot ist nicht enthalten.

## Forever Leveling BiS

Nichts aus dem Addon ForeverLevelingBiS ist enthalten oder kopiert. `Bewertung.lua` übernimmt nur die Namen und die Form der öffentlichen Schnittstelle `ForeverLevelingBiS_API` (Fassung 2), wie sie Polestar in `Gear/FLB.lua` beschreibt, und tritt hinter das echte Addon zurück, sobald es installiert ist.

## Werte der Verzauberungen - Zahlen aus den Tabellen des Spiels

- Quelle: die Tabellen `SpellItemEnchantment` und `SpellEffect` des Spiels World of Warcraft (Blizzard Entertainment), Fassung 1.60.1.71619, gelesen über https://wago.tools
- Was daraus stammt (in `Bewertung.lua`, Tabelle `ENCHANTS`): zu 280 Verzauberungsnummern die festen Zahlenwerte, etwa 1892 = Ausdauer 10. Texte, Namen, Bilder und die Tabellen selbst sind nicht enthalten.
- Wozu: Die Schnittstelle des Spiels nennt einem Addon die Werte eines Teils ohne seine Verzauberung.
- Erzeugt von `tools\verzauberungen.py` (nicht von Hand geändert).

## Questie - nur die Idee, kein Code

- Quelle: Questie 12.21.0 (https://github.com/Questie/Questie), Anzeige verborgener Gegner im Tooltip
- Lizenz: uneinheitlich. Neue Beiträge stehen unter GPLv3; für ältere bitten die Autoren in ihrer LICENSE.md, Questie im Zweifel wie "all rights reserved" zu behandeln.
- Was daraus stammt: die Idee, in Dungeons den verborgenen Namen eines Gegners vom Spiel vergleichen zu lassen und nur das Ergebnis anzuzeigen. Der Rechenweg in `Beute.lua` ist ein eigener, nach Blizzards Schnittstellenbeschreibung geschrieben. Code und Daten aus Questie oder QuestieDB sind nicht enthalten.

## NKMarks - nur das Vorbild, kein Code

- Quelle: NKMarks 0.1.2 von Tyrnix (CurseForge, Projekt 1884150), Leiste für Zielmarkierungen und Pings
- Lizenz: All Rights Reserved
- Was daraus stammt: die Idee einer Leiste mit den Zeichen in der ersten und den Pings in der zweiten Reihe. `Zeichen.lua` ist selbst geschrieben, nach der Oberfläche des Spiels (github.com/Gethe/wow-ui-source, Zweig `forever`). Code, Texte und Grafiken aus NKMarks sind nicht enthalten.
- Die Symbole zeigt das Spiel selbst an; es liegt keine Grafikdatei bei.

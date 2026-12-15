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

## Forever Leveling BiS

Nichts aus dem Addon ForeverLevelingBiS ist enthalten oder kopiert. `Bewertung.lua` übernimmt nur die Namen und die Form der öffentlichen Schnittstelle `ForeverLevelingBiS_API` (Fassung 2), wie sie Polestar in `Gear/FLB.lua` beschreibt, und tritt hinter das echte Addon zurück, sobald es installiert ist.

# Sarevoc's PoleStar SoftGuider

Sanfte Führung für das WoW-Addon **Polestar**. Der SoftGuider schaut, welche Gebiete und Quests gerade zu
deinem Charakter passen, und lässt Polestar dich hinführen. Du entscheidest, Polestar zeigt den Weg.

Gebaut für WoW Forever (Classic-Client, Interface 16001).

## Was es kann

Unter dem Polestar-Fenster erscheinen zwei Reihen Knöpfe:

| Knopf | Was passiert |
| --- | --- |
| **Gebiet prüfen** | Sucht im aktuellen Gebiet die Quests, die du schaffst, und öffnet einen Polestar-Reiter mit den Questgebern auf kurzem Weg. Passt das Gebiet nicht mehr (zu wenig Quests, weitgehend abgespielt oder unter deiner Stufe), schlägt es ein besseres vor. Solange ein Gebiet geführt wird, zeigt der Knopf einen grünen Haken und "Gebiet wird gespielt"; ein Klick prüft dann neu und meldet das Ergebnis im Chat. |
| **Nächstes Gebiet** | Zeigt die Gebiete, die für diesen Charakter am besten passen, mit Questzahl, Stufenbereich und Anteil schon erledigter Quests. Hak eines an, dann geht es dort weiter. "Fertig" blendet ein Gebiet für diesen Charakter aus, "Mag ich nicht" für alle Charaktere. Gebiete unter deiner Stufe kommen nie vor. |
| **Solo spielen** | Fest auf Solo: Polestar-Profil "Default", es zählen nur Quests, die du allein schaffst - auch wenn du in einer Gruppe bist. |
| **Gruppe** | Fest auf Gruppe: Profil "Gilde" oder "Gruppe" je nach Mitspielern; Elite- und Gruppenquests zählen mit, Dungeonquests nicht. |
| **Dungeon** | Die Dungeons für deine Stufe zum Anhaken. "Quests einsammeln" führt zu allen Questgebern und zum Eingang, "Abgeben" nach dem Lauf zu den Abgaben. Die Auswahl ist dieselbe wie in Polestars Dungeon-Übersicht. |

Der aktive Modus trägt einen grünen Haken. Noch ein Klick auf ihn schaltet zurück auf die **Automatik**:
allein das Profil "Default", in einer Gruppe mit Gildenmitglied "Gilde", sonst "Gruppe". Im Kampf wird erst
danach umgeschaltet.

Dazu kommen:

- **Merkliste:** Abgebrochene Quests und schon erledigte wiederholbare Quests schlägt der SoftGuider nicht
  wieder vor. Nimmst du eine davon selbst wieder an, ist sie vergessen.
- **Questie-Fokus:** Fokussierst du im Questie-Tracker eine Quest (das Symbol links vom Questtitel), führt
  Polestar sofort dorthin, etwa zum Abgeben einer alten fertigen Quest. Danach geht es zurück zum vorigen Guide.
- **Ein Reiter je Gebiet:** Hat Polestar für das Gebiet schon eine eigene Route offen, nimmt der SoftGuider
  diese, statt einen zweiten Reiter zu öffnen. Es gibt höchstens einen Gebiet-Reiter des SoftGuiders.

## Voraussetzungen

- World of Warcraft mit dem Classic-Client von WoW Forever
- [Polestar](https://github.com/fitzforge/polestar) (Pflicht)
- Questie (freiwillig, für den Questie-Fokus)

## Installation

1. Unter [Releases](../../releases/latest) die Datei `SarevocSoftGuider-<Fassung>.zip` laden.
2. Entpacken nach `World of Warcraft\_forever_\Interface\AddOns\`, sodass dort der Ordner
   `SarevocSoftGuider` liegt.
3. WoW starten und in der Addon-Liste "Sarevoc's PoleStar SoftGuider" einschalten.

Für ein Update die neue ZIP genauso entpacken und den alten Ordner ersetzen. Deine Merkliste und
Einstellungen bleiben erhalten.

## Was beim ersten Start eingestellt wird

Der SoftGuider stellt Polestar einmal so ein, wie es zu ihm passt. Danach lässt er die Einstellungen in Ruhe,
du kannst alles in Polestars Einstellungen wieder ändern.

- Fehlen die Polestar-Profile **"Gilde"** und **"Gruppe"**, legt er sie als Kopie von "Default" an.
- Je Profil einmal, sobald es das erste Mal benutzt wird: Gruppenquests im Profil "Default" überspringen, in
  "Gilde" machen, in "Gruppe" nachfragen. Abgebrochene Quests holt Polestar nicht zurück. "Gilde" fragt bei
  Dungeons nach.
- Die Ansicht einmal je Profil: transparent, Farbschema Nacht, Größe 85 %, Breite 346, Sternenpfad,
  aufgeräumtes Fenster (kein Hinweis "überlevelt", erledigte Ziele in einer Zeile, ohne Plan-Zeile und ohne
  "Noch offen").

## Befehle

| Befehl | Wirkung |
| --- | --- |
| `/softguider` | Zeigt die Lage: Profil, Modus, Anzahl gemerkter Quests |
| `/softguider gebiet` | Wie der Knopf "Gebiet prüfen" |
| `/softguider gebiete` | Wie der Knopf "Nächstes Gebiet" |
| `/softguider leeren` | Vergisst alle gemerkten abgebrochenen und wiederholbaren Quests |

## Gut zu wissen

- Die Texte des SoftGuiders sind deutsch.
- Der SoftGuider verändert Polestar nicht, er benutzt nur dessen Schnittstellen. Er spielt nicht selbst und
  nimmt keine Quests an; das Führen übernimmt Polestar.
- Gespeichert wird nur in WoWs eigenen SavedVariables (`SarevocSoftGuiderDB` je Konto,
  `SarevocSoftGuiderCharDB` je Charakter).

## Fehler melden

Unter [Issues](../../issues/new/choose) gibt es ein kurzes Formular. Hilfreich sind die Fassungen von
SoftGuider und Polestar, was du gemacht hast und gegebenenfalls die Lua-Fehlermeldung.

## Coding

Code von Claude (Anthropic) nach Sarevocs Vorgaben.

## Lizenz

GPLv3, siehe [LICENSE](LICENSE). Polestar gehört seinen Autoren und steht ebenfalls unter der GPLv3. Einzelne
Prüfungen des SoftGuiders, etwa ob eine Quest eine Gruppe braucht, sind Polestars freiem Modus nachempfunden.

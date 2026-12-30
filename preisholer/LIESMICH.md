# SoftGuider Preisholer 1.3.0

Ein WoW-Addon kommt nicht selbst ins Netz. Der Preisholer holt einmal je Stunde die Preisliste deines Auktionshauses
von WoW Forever und schreibt sie als kleines Addon `SarevocSoftGuider_Preise` neben den SoftGuider. Der übernimmt sie beim
Einloggen und danach beim Spielen von selbst. Die Liste sagt auch, was sich wirklich verkauft.

Data by Umbral Market: https://umbralmarket.com/forever

## So geht es

Gebraucht werden Windows 10 oder 11 (64 Bit) und der SoftGuider ab 1.40.0. .NET musst du nicht installieren.

1. WoW beenden. Den Ordner `SoftGuider-Preisholer` aus der ZIP dorthin ziehen, wo er bleiben soll, am einfachsten nach
   `AddOns` neben den SoftGuider. WoW stört er dort nicht.
2. Dort `SoftGuider-Preisholer.exe` starten, nicht aus der ZIP heraus. Windows warnt beim ersten Mal, weil die Datei
   nicht signiert ist: "Weitere Informationen", dann "Trotzdem ausführen".
3. Den WoW-Ordner findet er selbst und holt die Preise sofort. Danach WoW starten.

- Ab dann holt er jede Stunde neue Preise, solange WoW läuft. Es gibt sie zu jeder vollen Stunde, gut 20 Minuten später
  sind sie abrufbar, und kurz danach holt er sie. Das Fenster sagt, wann er zuletzt nachgesehen hat und wann er es
  wieder tut.
- Der SoftGuider ab 1.43.0 übernimmt sie beim Spielen von selbst und meldet es im Chat, acht Listen lang. Danach
  braucht er einmal `/reload`, das steht dann im Tooltip. Ältere Fassungen brauchen es für jede neue Liste.
- Wie oft er beim Spielen nachschaut, stellst du im Fenster ein: jede Stunde, alle 2, 3 oder 6 Stunden oder nur beim
  Start von WoW. Öfter gibt es keine neuen Preise. Gab es beim Start von WoW schon neuere, holt er sie immer gleich.
- Lief WoW beim ersten Mal schon, beende es einmal ganz und starte es neu. Ein neues Addon erkennt es nur beim Start.
- Für das Übernehmen beim Spielen legt er acht kleine Addons an, `SarevocSoftGuider_Preise1` bis `8`. Sie führen nur
  dieselbe Preisdatei auf, denn jedes lässt sich bis zum nächsten `/reload` einmal laden. Lass sie in der Addon-Liste
  angehakt.
- Schließt du das Fenster, arbeitet er neben der Uhr weiter. "Mit Windows starten" ist aus, bis du es einschaltest.
- Dein Auktionshaus sagt ihm der SoftGuider ab dem ersten Ausloggen oder `/reload`, bis dahin nimmt er EU, Normal,
  Allianz. Unter "Erweitert:" kannst du Region, Realm-Art, Fraktion und WoW-Ordner selbst wählen.

Von einer älteren Fassung aus: Rechtsklick auf das Zeichen neben der Uhr, "Beenden", dann den alten Ordner durch den neuen
ersetzen und ihn starten. Liegt der neue in einem anderen Ordner, startest du ihn einfach: Läuft der alte noch, sagt er
es und macht weiter, sobald du ihn beendet hast. "Mit Windows starten" übernimmt er, die Einstellungen bleiben. Ab 1.3.0
löst jede neue Fassung die ältere von selbst ab. Danach WoW einmal ganz neu starten.

## Was er sendet und speichert

- Eine Anfrage an umbralmarket.com mit Region, Realm-Art und Fraktion, einmal je neuem Stand, also etwa einmal je
  Stunde. Keine Anmeldung, keine Kennung, kein Name, kein Konto.
- Im Spielordner schreibt er nur in `Interface\AddOns\SarevocSoftGuider_Preise\` und in die acht Ordner mit angehängter
  Ziffer daneben und löscht nichts.
- Seine Einstellungen liegen in `%APPDATA%\SoftGuider Preisholer\einstellungen.json`. Ein Protokoll gibt es nicht.

## Quelltext und Lizenz

Der Quelltext liegt im Ordner `preisholer` von https://github.com/Nitrolaus/SarevocSoftGuider und steht unter der
GPL-3.0. Glasdesign, die Oberfläche, steht unter Apache-2.0. Die Lizenztexte liegen dem Paket im Ordner `Lizenzen` bei.

Zum Bauen genügt das .NET-SDK 10, Fremdpakete gibt es keine:

    dotnet build Preisholer.slnx -c Release
    tests\Preisholer.Tests\bin\Release\net10.0-windows\Preisholer.Tests.exe
    tests\Preisholer.Tests\bin\Release\net10.0-windows\Preisholer.Tests.exe --bilder <Ordner>

`tools\paket.ps1` baut, testet und packt ihn, `tools\symbol-bauen.ps1` zeichnet das Programmsymbol. In den Download des
SoftGuiders legt ihn `tools\paket.ps1` im Hauptordner des Repositorys.

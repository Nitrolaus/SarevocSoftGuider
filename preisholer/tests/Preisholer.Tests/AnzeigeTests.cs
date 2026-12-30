// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class AnzeigeTests
{
    static Listenstand Stand(DateTimeOffset zeit) => new(zeit.ToUnixTimeSeconds(), 7642, Haus.Vorgabe);

    static string Datum(DateTimeOffset stand, DateTimeOffset jetzt) => Anzeige.Datum(Stand(stand), jetzt, TimeZoneInfo.Utc);

    static string Vergangen(DateTimeOffset zeit) => Anzeige.Vergangen(zeit, Zeit(2026, 12, 28, 12), TimeZoneInfo.Utc);

    static DateTimeOffset Zeit(int jahr, int monat, int tag, int stunde, int minute = 0) => new(jahr, monat, tag, stunde, minute, 0, TimeSpan.Zero);

    [Test]
    static void Datumstexte()
    {
        var jetzt = Zeit(2026, 12, 28, 23, 30);
        Pruefe.Gleich("Preise von heute, 23:00", Datum(Zeit(2026, 12, 28, 23), jetzt), "heute");
        Pruefe.Gleich("Preise von heute, 00:05", Datum(Zeit(2026, 12, 28, 0, 5), jetzt), "zwei Stellen");
        Pruefe.Gleich("Preise von gestern, 23:00", Datum(Zeit(2026, 12, 27, 23), jetzt), "gestern");
        Pruefe.Gleich("Preise vom 21.12.", Datum(Zeit(2026, 12, 21, 12), jetzt), "älter");
        Pruefe.Gleich("Preise von gestern, 23:00", Datum(Zeit(2026, 12, 31, 23), Zeit(2027, 1, 1, 0, 30)), "Jahreswechsel");
        Pruefe.Gleich("Preise vom 30.12.", Datum(Zeit(2026, 12, 30, 23), Zeit(2027, 1, 1, 0, 30)), "Jahreswechsel älter");
        Pruefe.Gleich("Noch keine Preise", Anzeige.Datum(null, jetzt, TimeZoneInfo.Utc), "keine");
    }

    [Test]
    static void Uhrzeit_und_Zahl()
    {
        Pruefe.Gleich("0:02 Uhr", Anzeige.Uhr(Zeit(2026, 12, 28, 0, 2), TimeZoneInfo.Utc), "ohne führende Null");
        Pruefe.Gleich("0:03 Uhr", Anzeige.Uhr(Zeit(2026, 12, 28, 0, 2).AddSeconds(1), TimeZoneInfo.Utc), "aufgerundet");
        Pruefe.Gleich("um 0:02 Uhr", Vergangen(Zeit(2026, 12, 28, 0, 2).AddSeconds(59)), "Vergangenes wird nicht aufgerundet");
        Pruefe.Gleich("gestern um 23:50 Uhr", Vergangen(Zeit(2026, 12, 27, 23, 50)), "gestern");
        Pruefe.Gleich("am 26.12.", Vergangen(Zeit(2026, 12, 26, 23, 50)), "älter");
        Pruefe.Gleich("7.642", Anzeige.Zahl(7642), "Punkt");
        Pruefe.Gleich("12", Anzeige.Zahl(12), "klein");
    }

    [Test]
    static void Bitte_die_aeltere_Fassung_zu_beenden() =>
        Pruefe.Gleich("Neben der Uhr läuft noch die ältere Fassung 1.2.0. " +
            "Klicke mit rechts auf ihr Zeichen und wähle \"Beenden\". " +
            "Klicke danach hier auf OK, dann macht die neue weiter.",
            Anzeige.AeltereLaeuft(new Version(1, 2, 0, 0)), "drei Stellen");

    [Test]
    static void Alle_Zustandssaetze()
    {
        var basis = new Lage(true, true, false, false, false, Stoerung.Keine, Zeit(2026, 12, 28, 0, 2), Zeit(2026, 12, 28, 0, 2), Stand(Helfer.Jetzt), Haus.Vorgabe,
            Zuletzt: Zeit(2026, 12, 27, 23, 41));
        void Satz(Lage lage, string satz, Ampel punkt)
        {
            var a = Anzeige.Aus(lage, Helfer.Jetzt, TimeZoneInfo.Utc);
            Pruefe.Gleich(satz, a.Zustand, "Satz");
            Pruefe.Gleich(punkt, a.Punkt, satz);
        }

        Satz(basis, "WoW läuft.\nZuletzt nachgesehen gestern um 23:41 Uhr. Nächstes Mal um 0:02 Uhr.", Ampel.Gruen);
        Satz(basis with { Zuletzt = Helfer.Jetzt }, "WoW läuft.\nZuletzt nachgesehen um 0:00 Uhr. Nächstes Mal um 0:02 Uhr.", Ampel.Gruen);
        Satz(basis with { Zuletzt = null }, "WoW läuft.\nNachgesehen wird um 0:02 Uhr.", Ampel.Gruen);
        Satz(basis with { Zuletzt = Helfer.Jetzt.AddSeconds(1) }, "WoW läuft.\nNachgesehen wird um 0:02 Uhr.", Ampel.Gruen);
        Satz(basis with { NichtsNeues = true },
            "WoW läuft.\nGestern um 23:41 Uhr gab es noch nichts Neues. Nächstes Mal um 0:02 Uhr.", Ampel.Gruen);
        Satz(basis with { WowLaeuft = false }, "WoW ist zu. Sobald es startet, sehe ich nach neuen Preisen.", Ampel.Gelb);
        Satz(basis with { Holt = true }, "Hole Preise ...", Ampel.Gelb);
        Satz(basis with { NeustartAussteht = true }, "Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", Ampel.Gruen);
        foreach (var nichtsNeues in new[] { false, true })
            Satz(basis with { NeuePreise = true, VonSelbstAb = Zeit(2026, 12, 28, 1, 3), NichtsNeues = nichtsNeues },
                "Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen.\nZuletzt nachgesehen gestern um 23:41 Uhr. Nächstes Mal um 1:03 Uhr.", Ampel.Gruen);
        Satz(basis with { Stoerung = Stoerung.KeinNetz, VonSelbstAb = Zeit(2026, 12, 28, 0, 7) }, "Kein Netz. Nächster Versuch um 0:07 Uhr.", Ampel.Rot);
        Satz(basis with { Stoerung = Stoerung.Server, VonSelbstAb = Zeit(2026, 12, 28, 1, 3) },
            "Umbral Market antwortet gerade nicht. Nächster Versuch um 1:03 Uhr.", Ampel.Gelb);
        Satz(basis with { OrdnerDa = false }, "Der SoftGuider ist nicht zu finden. Wähle unter Erweitert deinen WoW-Ordner.", Ampel.Rot);
        Satz(basis with { Stoerung = Stoerung.Schreiben }, "Die Preisdatei lässt sich nicht schreiben. Ich versuche es gleich noch einmal.", Ampel.Rot);

        Satz(basis with { VonSelbstAb = null }, "WoW läuft.\nZuletzt nachgesehen gestern um 23:41 Uhr. Nächstes Mal beim Start von WoW.", Ampel.Gruen);

        // Der Knopf richtet sich nach der Sperre, der Satz nach dem, was von selbst passiert.
        var spaeter = Anzeige.Aus(basis with { VonSelbstAb = Zeit(2026, 12, 28, 3, 0) }, Helfer.Jetzt, TimeZoneInfo.Utc);
        Pruefe.Gleich("wieder ab 0:02 Uhr", spaeter.Knopfhinweis, "Knopfhinweis");
        Pruefe.Gleich("WoW läuft.\nZuletzt nachgesehen gestern um 23:41 Uhr. Nächstes Mal um 3:00 Uhr.", spaeter.Zustand, "Satz später");
        var frei = Anzeige.Aus(basis with { NaechsteAb = null, VonSelbstAb = null }, Helfer.Jetzt, TimeZoneInfo.Utc);
        Pruefe.Wahr(frei.KnopfAktiv && frei.Knopfhinweis == "", "Knopf frei, auch wenn von selbst nichts kommt");

        var a = Anzeige.Aus(basis, Helfer.Jetzt, TimeZoneInfo.Utc);
        Pruefe.Gleich("7.642 Gegenstände - EU, Normal, Allianz", a.Unterzeile, "Unterzeile");
        Pruefe.Gleich("SoftGuider Preisholer - Preise von heute, 00:00", a.Symboltext, "Symbol");
    }
}

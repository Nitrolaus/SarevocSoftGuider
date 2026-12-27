// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Net;
using System.Net.Http;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class TaktTests
{
    static readonly DateTimeOffset T0 = Helfer.Jetzt;

    static bool Erlaubt(Anfrage? letzte, DateTimeOffset jetzt) => Takt.NaechsteAb(letzte, jetzt) is null;

    [Test]
    static void Reine_Rechnung()
    {
        var a = Takt.Beginn(T0);
        Pruefe.Wahr(Erlaubt(null, T0), "erste Anfrage");
        Pruefe.Wahr(!Erlaubt(a, T0.AddMinutes(60.9)), "vor 61 Minuten");
        Pruefe.Wahr(Erlaubt(a, T0.AddMinutes(61)), "nach 61 Minuten");
        Pruefe.Gleich(T0.AddMinutes(5), Takt.KeineVerbindung(a).Wieder, "ohne Netz");
        Pruefe.Gleich(T0.AddHours(2), Takt.Gebremst(a, T0, TimeSpan.FromHours(2)).Wieder, "429 länger");
        Pruefe.Gleich(T0.AddMinutes(61), Takt.Gebremst(a, T0, TimeSpan.FromSeconds(30)).Wieder, "429 kürzer");
        Pruefe.Wahr(Erlaubt(Takt.Beginn(T0.AddYears(3)), T0), "verstellte Uhr sperrt nicht für immer");
        Pruefe.Wahr(Erlaubt(new Anfrage(T0, DateTimeOffset.MaxValue), T0), "unmögliche Sperre in der Datei gilt nicht");
        Pruefe.Wahr(!Erlaubt(Takt.Gebremst(a, T0, TimeSpan.FromDays(3)), T0), "ein Tag Bremse gilt");
    }

    [Test]
    static void Erste_Liste_sofort_auch_ohne_WoW()
    {
        var a = new Aufbau();
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "erste Liste ohne WoW");
        Pruefe.Wahr(File.Exists(Helfer.Daten(a.Forever)) && File.Exists(Helfer.Toc(a.Forever)), "Addon liegt da");
        Pruefe.Gleich("WoW ist zu. Sobald es startet, hole ich frische Preise.", a.Anzeige.Zustand, "kein Neustart nötig");
        a.Zeit = T0.AddHours(5);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "danach nur mit WoW");
        a.WowAn().Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "WoW gestartet");
        Pruefe.Wahr(!a.Dienst.Lage.NeustartAussteht, "Addon war beim Start schon da");
    }

    [Test]
    static void Erste_Liste_haelt_die_Stunde()
    {
        var a = new Aufbau();
        a.Server.Antwort = () => new HttpResponseMessage(HttpStatusCode.InternalServerError);
        a.Takt();
        a.Zeit = T0.AddMinutes(60);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Stunde nicht um");
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Stunde um, Liste fehlt noch");
    }

    [Test]
    static void Nur_Forever_zaehlt_als_WoW()
    {
        var a = new Aufbau().MitAddon();
        a.Rechner.Prozesse.Add(new WowProzess(@"C:\Spiele\World of Warcraft\_retail_\Wow.exe", T0));
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "Retail");
        Pruefe.Wahr(!a.Dienst.Lage.WowLaeuft, "Retail ist kein Forever");
        a.Rechner.Prozesse.Add(new WowProzess(null, null));
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "ohne Pfad im Zweifel ja");
    }

    [Test]
    static void Ohne_WoW_nichts_ausser_von_Hand_und_nur_je_Stunde()
    {
        var a = new Aufbau().MitAddon();
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "WoW zu");
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Jetzt holen");
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Stunde nicht um");
        Pruefe.Wahr(!a.Anzeige.KnopfAktiv, "Knopf gesperrt");
        Pruefe.Gleich("wieder ab 1:01 Uhr", a.Anzeige.Knopfhinweis, "Hinweis");
    }

    [Test]
    static void WoW_startet_und_Stunde_auch_nach_Neustart()
    {
        var a = new Aufbau().MitAddon();
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "WoW zu");
        a.WowAn().Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "beim Start von WoW");
        a.Neustarten();
        a.Zeit = T0.AddMinutes(60);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "nach Neustart des Programms");
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Stunde um");
    }

    [Test]
    static void Fehlerantwort_haelt_die_Stunde()
    {
        var a = new Aufbau().WowAn();
        var vermerkt = false;
        a.Server.Antwort = () =>
        {
            vermerkt = File.ReadAllText(a.Einstellungspfad).Contains("eu-B-alliance", StringComparison.Ordinal);
            return new HttpResponseMessage(HttpStatusCode.InternalServerError);
        };
        a.Takt();
        Pruefe.Wahr(vermerkt, "schon vor der Antwort gespeichert");
        a.Zeit = T0.AddMinutes(30);
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "eine Anfrage");
        Pruefe.Gleich("Umbral Market antwortet gerade nicht. Nächster Versuch um 1:01 Uhr.", a.Anzeige.Zustand, "Satz");
        a.Neustarten();
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "auch nach einem Neustart des Programms");
    }

    [Test]
    static void Kaputte_Antwort_behaelt_die_alte_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        var vorher = File.ReadAllText(Helfer.Daten(a.Forever));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 3));
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "gefragt");
        Pruefe.Gleich(vorher, File.ReadAllText(Helfer.Daten(a.Forever)), "alte Datei");
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "alte Anzeige");
    }

    [Test]
    static void Halbe_Liste_behaelt_die_alte_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        var vorher = File.ReadAllText(Helfer.Daten(a.Forever));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 3600, anzahl: 649));
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "gefragt");
        Pruefe.Gleich(vorher, File.ReadAllText(Helfer.Daten(a.Forever)), "alte Datei");
        Pruefe.Gleich(1300, a.Dienst.Einstellungen.Liste!.Anzahl, "alte Anzeige");
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 7200, anzahl: 650));
        a.Zeit = T0.AddMinutes(122);
        a.Takt();
        Pruefe.Gleich(650, a.Dienst.Einstellungen.Liste!.Anzahl, "genau die Hälfte gilt");
    }

    [Test]
    static void Kurze_Liste_gilt_nach_einem_Tag_und_fuer_ein_anderes_Haus()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "anderes Haus");
        a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.Zeit = T0.AddHours(23);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: a.Zeit.ToUnixTimeSeconds()));
        a.Zeit = a.Zeit.AddSeconds(-1);
        a.Takt();
        Pruefe.Gleich(1300, a.Dienst.Einstellungen.Liste!.Anzahl, "kurz vor einem Tag");
        a.Zeit = T0.AddHours(24.5);
        a.Takt();
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "nach einem Tag ist es der neue Stand");
    }

    [Test]
    static void Verstellte_Uhr_aendert_die_Stunde_nicht()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Verstellt = TimeSpan.FromHours(2);
        a.Zeit = T0.AddHours(2).AddMinutes(1);
        a.Takt();
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Uhr zwei Stunden vor, vergangen ist eine Minute");
        Pruefe.Gleich("wieder ab 3:01 Uhr", a.Anzeige.Knopfhinweis, "Uhrzeit nach der neuen Uhr");
        a.Verstellt = TimeSpan.FromHours(-5);
        a.Zeit = T0.AddHours(-5).AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Uhr fünf Stunden nach, die Stunde ist um");
        a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.ConnectionError);
        a.Zeit = a.Zeit.AddMinutes(61);
        a.Takt();
        a.Zeit = a.Zeit.AddMinutes(4.9);
        a.Takt();
        Pruefe.Gleich(3, a.Server.Anfragen.Count, "ohne Netz fünf Minuten");
        a.Zeit = a.Zeit.AddMinutes(0.1);
        a.Takt();
        Pruefe.Gleich(4, a.Server.Anfragen.Count, "ohne Netz nach fünf Minuten");
    }

    [Test]
    static void Ohne_Einstellungen_gilt_der_Stand_der_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.WowAus();
        File.Delete(a.Einstellungspfad);
        a.Neustarten();
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "keine neue Anfrage");
        Pruefe.Gleich("Preise von gestern, 23:00", a.Anzeige.Ueberschrift, "Überschrift");
        Pruefe.Gleich("1.300 Gegenstände - EU, Normal, Allianz", a.Anzeige.Unterzeile, "Unterzeile");
    }

    [Test]
    static void Verdrehte_Einstellungsdatei_haelt_nichts_auf()
    {
        var a = new Aufbau().WowAn();
        File.WriteAllText(a.Einstellungspfad,
            "{\"Anfragen\":{\"eu-B-alliance\":{\"Zeit\":\"2026-12-28T00:00:00+00:00\",\"Wieder\":\"9999-12-31T23:59:59.5+00:00\"}}}");
        a.Neustarten();
        Pruefe.Gleich("Noch keine Preise", a.Anzeige.Ueberschrift, "Fenster geht auf");
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "und holt");
    }

    [Test]
    static void Kein_Netz_fuenf_Minuten()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.NameResolutionError);
        a.Takt();
        Pruefe.Gleich("Kein Netz. Nächster Versuch um 0:05 Uhr.", a.Anzeige.Zustand, "Satz");
        a.Zeit = T0.AddMinutes(4);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "vor fünf Minuten");
        a.Zeit = T0.AddMinutes(5);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort());
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "nach fünf Minuten");
        Pruefe.Wahr(File.Exists(Helfer.Daten(a.Forever)), "geschrieben");
    }

    [Test]
    static void Gebremst_mit_429()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () =>
        {
            var r = new HttpResponseMessage(HttpStatusCode.TooManyRequests);
            r.Headers.TryAddWithoutValidation("Retry-After", "7200");
            return r;
        };
        a.Takt();
        a.Zeit = T0.AddMinutes(90);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Retry-After gilt");
        a.Zeit = T0.AddHours(2);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "danach");
    }

    [Test]
    static void Zwei_Haeuser_je_eine_Stunde()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "zweites Haus sofort");
        a.Dienst.Waehlen(new HausWahl());
        a.Takt(vonHand: true);
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "erstes Haus noch gesperrt");
    }

    [Test]
    static void Haus_aus_dem_Spielstand()
    {
        var a = new Aufbau().WowAn();
        Helfer.Spielstand(a.Forever, "GEHEIM", "[\"ahHome\"] = { [\"faction\"] = \"horde\", }", DateTime.UtcNow);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        Pruefe.Wahr(a.Server.Anfragen[0].RequestUri!.Query.EndsWith("faction=horde", StringComparison.Ordinal), "Horde");
        Pruefe.Wahr(!File.ReadAllText(a.Einstellungspfad).Contains("GEHEIM", StringComparison.Ordinal), "kein Kontoname gespeichert");
    }

    [Test]
    static void Kein_SoftGuider_keine_Anfrage()
    {
        var a = new Aufbau().WowAn();
        File.Delete(Addonordner.SoftGuiderToc(a.Forever));
        a.Takt(vonHand: true);
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "keine Anfrage");
        Pruefe.Gleich("Der SoftGuider ist nicht zu finden. Wähle unter Erweitert deinen WoW-Ordner.", a.Anzeige.Zustand, "Satz");
        Pruefe.Wahr(!a.Anzeige.KnopfAktiv, "Knopf");
    }

    [Test]
    static void Gesperrte_Datei_wird_ohne_neue_Anfrage_nachgeholt()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Zeit = T0.AddMinutes(61);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(zusatz: "[\"a\",5,7,\"\"]"));
        using (new FileStream(Helfer.Daten(a.Forever), FileMode.Open, FileAccess.Read, FileShare.None))
        {
            a.Takt();
            Pruefe.Gleich("Die Preisdatei lässt sich nicht schreiben. Ich versuche es gleich noch einmal.", a.Anzeige.Zustand, "Satz");
        }
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "keine dritte Anfrage");
        Pruefe.Gleich(501, a.Dienst.Einstellungen.Liste!.Anzahl, "nachgeholt");
        Pruefe.Wahr(File.ReadAllText(Helfer.Daten(a.Forever)).Contains("\n7:5\n", StringComparison.Ordinal), "Datei neu");
    }

    [Test]
    static void Erstes_Mal_dann_reload()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        Pruefe.Gleich("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", a.Anzeige.Zustand, "erstes Mal");
        a.Neustarten();
        a.Takt();
        Pruefe.Gleich("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", a.Anzeige.Zustand, "auch nach Neustart des Programms");
        a.WowAus();
        a.Takt();
        Pruefe.Gleich("WoW ist zu. Sobald es startet, hole ich frische Preise.", a.Anzeige.Zustand, "zu");
        a.Zeit = T0.AddMinutes(10);
        a.WowAn().Takt();
        Pruefe.Gleich("WoW läuft. Nächste Abfrage um 1:01 Uhr.", a.Anzeige.Zustand, "neu gestartet");
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich("Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen. Nächste Abfrage um 2:02 Uhr.", a.Anzeige.Zustand, "reload");
    }

    [Test]
    static void Neustart_von_WoW_zwischen_zwei_Takten()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Zeit = T0.AddMinutes(1);
        a.WowAn().Takt();
        Pruefe.Wahr(!a.Dienst.Lage.NeustartAussteht && !a.Dienst.Lage.NeuePreise, "neue Startzeit erkannt");
    }
}

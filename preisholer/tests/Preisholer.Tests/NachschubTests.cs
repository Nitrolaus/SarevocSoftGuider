// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class NachschubTests
{
    const string Zweizeilig = "Neue Preise sind da. Der SoftGuider übernimmt sie gleich von selbst.";
    const string Neustartsatz =
        "Neue Preise sind da. Sie gelten nach /reload, ab dem nächsten Start von WoW kommen sie von selbst ins Spiel.";
    const string Ladesatz = "Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen.";

    static string Toc(int faecher, string interfaceWert = "16001") =>
        $"## Interface: {interfaceWert}\n## X-Preisfaecher: {faecher}\n";

    static string Fach(string forever, int nummer)
    {
        var name = Nachschub.Name(nummer);
        return Path.Combine(forever, "Interface", "AddOns", name, name + ".toc");
    }

    static string Addons(string forever) => Path.Combine(forever, "Interface", "AddOns");

    static int Ordnerzahl(string forever) =>
        Directory.GetDirectories(Addons(forever), "SarevocSoftGuider_Preise*")
            .Count(o => Path.GetFileName(o) != Addonordner.Name);

    static void SoftGuiderSetzen(string forever, string inhalt, int minuten = 0)
    {
        File.WriteAllText(Addonordner.SoftGuiderToc(forever), inhalt);
        File.SetLastWriteTimeUtc(Addonordner.SoftGuiderToc(forever), Helfer.Jetzt.UtcDateTime.AddMinutes(minuten));
    }

    [Test]
    static void Anzahl_aus_der_TOC()
    {
        Pruefe.Gleich(8, Nachschub.Anzahl("## Interface: 1\n## X-Preisfaecher: 8\n"), "acht");
        Pruefe.Gleich(8, Nachschub.Anzahl("## Interface: 1\r\n## X-Preisfaecher: 8\r\n## Title: x\r\n"), "CRLF");
        Pruefe.Gleich(8, Nachschub.Anzahl("## X-Preisfaecher:   8  \n"), "Leerzeichen");
        Pruefe.Gleich(8, Nachschub.Anzahl("## X-Preisfaecher:8"), "ohne Leerzeichen und Zeilenende");
        Pruefe.Gleich(0, Nachschub.Anzahl("## Interface: 1\n"), "fehlt");
        Pruefe.Gleich(0, Nachschub.Anzahl("## X-Preisfaecher: acht\n"), "Text");
        Pruefe.Gleich(0, Nachschub.Anzahl("## X-Preisfaecher: 8x\n"), "Text hinter der Zahl");
        Pruefe.Gleich(0, Nachschub.Anzahl("## X-Preisfaecher:\n8\n"), "Zahl erst in der nächsten Zeile");
        Pruefe.Gleich(0, Nachschub.Anzahl("## X-Preisfaecher: 0\n"), "null");
        Pruefe.Gleich(20, Nachschub.Anzahl("## X-Preisfaecher: 99\n"), "gedeckelt");
        Pruefe.Gleich(20, Nachschub.Anzahl("## X-Preisfaecher: 99999999999\n"), "riesig");
        Pruefe.Gleich(20, Nachschub.Hoechstens, "Höchstzahl");
    }

    [Test]
    static void Fach_TOC_genau_und_ohne_BOM()
    {
        var forever = Helfer.Spielordner(toc: Toc(2, "16001, 11507"));
        Pruefe.Wahr(Nachschub.Anlegen(forever), "angelegt");
        var erwartet = "## Interface: 16001, 11507\n## Title: Sarevoc's PoleStar SoftGuider - Preise, Nachschub 2\n" +
            "## Notes: Damit übernimmt der SoftGuider neue Preise beim Spielen, ohne /reload. " +
            "Geschrieben vom SoftGuider Preisholer.\n" +
            "## Author: Sarevoc\n## Version: 1.0\n## Dependencies: SarevocSoftGuider\n## LoadOnDemand: 1\n" +
            "..\\SarevocSoftGuider_Preise\\Daten.lua\n";
        Pruefe.Gleich("SarevocSoftGuider_Preise2", Nachschub.Name(2), "Name");
        Pruefe.Gleich(erwartet, Nachschub.Kopf("16001, 11507", 2), "Kopf");
        Pruefe.Gleich(erwartet, File.ReadAllText(Fach(forever, 2)), "Datei");
        Pruefe.Gleich((byte)'#', File.ReadAllBytes(Fach(forever, 2))[0], "ohne BOM");
    }

    [Test]
    static void Genau_so_viele_Faecher_und_nichts_wird_geloescht()
    {
        var forever = Helfer.Spielordner(toc: Toc(3));
        Pruefe.Wahr(Nachschub.Anlegen(forever), "drei");
        Pruefe.Gleich(3, Ordnerzahl(forever), "drei Ordner");
        Pruefe.Wahr(File.Exists(Fach(forever, 1)) && File.Exists(Fach(forever, 3)), "von 1 bis 3");
        SoftGuiderSetzen(forever, Toc(2));
        Pruefe.Wahr(Nachschub.Anlegen(forever), "zwei");
        Pruefe.Gleich(3, Ordnerzahl(forever), "das dritte bleibt liegen");
    }

    [Test]
    static void Aelterer_oder_fehlender_SoftGuider_legt_nichts_an()
    {
        var alt = Helfer.Spielordner();
        Pruefe.Wahr(Nachschub.Anlegen(alt), "nichts zu tun ist kein Fehler");
        Pruefe.Gleich(0, Ordnerzahl(alt), "älterer SoftGuider");
        var ohne = Helfer.Spielordner(softGuider: false);
        Pruefe.Wahr(!Nachschub.Anlegen(ohne), "ohne SoftGuider");
        Pruefe.Gleich(0, Directory.GetFileSystemEntries(Addons(ohne)).Length, "nichts angelegt");
    }

    [Test]
    static void Fach_nur_bei_Aenderung_neu_geschrieben()
    {
        var forever = Helfer.Spielordner(toc: Toc(1));
        Nachschub.Anlegen(forever);
        var alt = new DateTime(2020, 1, 1, 0, 0, 0, DateTimeKind.Utc);
        File.SetLastWriteTimeUtc(Fach(forever, 1), alt);
        Pruefe.Wahr(Nachschub.Anlegen(forever), "nochmal");
        Pruefe.Gleich(alt, File.GetLastWriteTimeUtc(Fach(forever, 1)), "unverändert");
        SoftGuiderSetzen(forever, Toc(1, "99999"));
        Pruefe.Wahr(Nachschub.Anlegen(forever), "neue Interface-Zeile");
        Pruefe.Gleich(Nachschub.Kopf("99999", 1), File.ReadAllText(Fach(forever, 1)), "nachgezogen");
    }

    [Test]
    static void Gesperrtes_Fach_meldet_den_Fehler()
    {
        var forever = Helfer.Spielordner(toc: Toc(1));
        Nachschub.Anlegen(forever);
        File.WriteAllText(Fach(forever, 1), "alt");
        var pausen = new List<TimeSpan>();
        using (new FileStream(Fach(forever, 1), FileMode.Open, FileAccess.Read, FileShare.Read))
            Pruefe.Wahr(!Nachschub.Anlegen(forever, pausen.Add), "nicht ersetzbar");
        Pruefe.Gleich(4, pausen.Count, "fünf Versuche über die Hilfsdatei");
        using (new FileStream(Fach(forever, 1), FileMode.Open, FileAccess.Read, FileShare.None))
            Pruefe.Wahr(!Nachschub.Anlegen(forever, _ => { }), "nicht lesbar");
        Pruefe.Wahr(Nachschub.Anlegen(forever), "danach geht es");
        Pruefe.Gleich(Nachschub.Kopf("16001", 1), File.ReadAllText(Fach(forever, 1)), "nachgeholt");
    }

    [Test]
    static void Seit_ist_die_juengste_Schreibzeit()
    {
        var forever = Helfer.Spielordner(toc: Toc(3));
        Pruefe.Gleich(null, Nachschub.Seit(forever), "noch keine");
        Nachschub.Anlegen(forever);
        for (var i = 1; i <= 3; i++)
            File.SetLastWriteTimeUtc(Fach(forever, i), Helfer.Jetzt.UtcDateTime.AddMinutes(i == 2 ? 30 : i));
        Pruefe.Gleich(Helfer.Jetzt.AddMinutes(30), Nachschub.Seit(forever), "die jüngste");
        File.Delete(Fach(forever, 3));
        Pruefe.Gleich(null, Nachschub.Seit(forever), "eines fehlt");
        SoftGuiderSetzen(forever, "## Interface: 16001\n");
        Pruefe.Gleich(null, Nachschub.Seit(forever), "der SoftGuider benutzt keine");
        Pruefe.Gleich(null, Nachschub.Seit(Helfer.Spielordner(softGuider: false)), "kein SoftGuider");
    }

    [Test]
    static void Dienst_legt_im_ersten_Takt_an_ohne_WoW_und_ohne_Anfrage()
    {
        var a = new Aufbau().MitAddon();
        SoftGuiderSetzen(a.Forever, Toc(3));
        a.Takt();
        Pruefe.Gleich(3, Ordnerzahl(a.Forever), "Fächer");
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "keine Anfrage");
    }

    [Test]
    static void Dienst_legt_nur_nach_einer_neuen_TOC_wieder_an()
    {
        var a = new Aufbau().MitAddon();
        SoftGuiderSetzen(a.Forever, Toc(2));
        a.Takt();
        File.Delete(Fach(a.Forever, 2));
        a.Takt();
        Pruefe.Wahr(!File.Exists(Fach(a.Forever, 2)), "nicht in jedem Takt neu gelesen");
        SoftGuiderSetzen(a.Forever, Toc(4), minuten: 1);
        a.Takt();
        Pruefe.Gleich(4, Ordnerzahl(a.Forever), "nach dem Update des SoftGuiders");
        Pruefe.Wahr(File.Exists(Fach(a.Forever, 2)), "auch das gelöschte");
    }

    [Test]
    static void Dienst_holt_ein_gesperrtes_Fach_im_naechsten_Takt_nach()
    {
        var a = new Aufbau().MitAddon();
        SoftGuiderSetzen(a.Forever, Toc(1));
        Directory.CreateDirectory(Path.GetDirectoryName(Fach(a.Forever, 1))!);
        File.WriteAllText(Fach(a.Forever, 1), "alt");
        using (new FileStream(Fach(a.Forever, 1), FileMode.Open, FileAccess.Read, FileShare.None))
        {
            a.Takt();
            Pruefe.Gleich(Nachschubstand.Keiner, a.Dienst.Lage.Nachschub, "noch nicht da");
        }
        a.Takt();
        Pruefe.Gleich(Nachschub.Kopf("16001", 1), File.ReadAllText(Fach(a.Forever, 1)), "nachgeholt");
        Pruefe.Gleich(Nachschubstand.Bereit, a.Dienst.Lage.Nachschub, "jetzt da");
    }

    /// <summary>
    /// Fächer, die schon zu <paramref name="seit"/> geschrieben waren, und ein WoW, das zu <paramref name="start"/>
    /// anfing.
    /// </summary>
    static Aufbau MitFaechern(DateTimeOffset seit, DateTimeOffset? start)
    {
        var a = new Aufbau().MitAddon();
        SoftGuiderSetzen(a.Forever, Toc(2));
        Nachschub.Anlegen(a.Forever);
        for (var i = 1; i <= 2; i++) File.SetLastWriteTimeUtc(Fach(a.Forever, i), seit.UtcDateTime);
        if (start is not null) a.Rechner.Prozesse.Add(new WowProzess(Path.Combine(a.Forever, "Wow.exe"), start));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        return a;
    }

    [Test]
    static void Stand_nach_dem_Start_von_WoW()
    {
        var seit = Helfer.Jetzt;
        var a = MitFaechern(seit, seit).Takt();
        Pruefe.Gleich(Nachschubstand.NachNeustart, a.Dienst.Lage.Nachschub, "zugleich gestartet");
        a.Rechner.Prozesse[0] = a.Rechner.Prozesse[0] with { Start = seit.AddSeconds(1) };
        a.Takt();
        Pruefe.Gleich(Nachschubstand.Bereit, a.Dienst.Lage.Nachschub, "danach neu gestartet");
        a.WowAus();
        a.Takt();
        Pruefe.Gleich(Nachschubstand.Bereit, a.Dienst.Lage.Nachschub, "WoW zu");
        var ohne = new Aufbau().MitAddon().WowAn().Takt();
        Pruefe.Gleich(Nachschubstand.Keiner, ohne.Dienst.Lage.Nachschub, "ohne Fächer");
    }

    static void Erwarte(Aufbau a, double minuten, string erstens, string was)
    {
        a.Zeit = Helfer.Jetzt.AddMinutes(minuten);
        a.Takt();
        Pruefe.Gleich(erstens, a.Anzeige.Zustand.Split('\n')[0], was);
        Pruefe.Wahr(a.Anzeige.Zustand.Contains("\nZuletzt nachgesehen", StringComparison.Ordinal),
            was + ": Nachsehsatz darunter");
    }

    [Test]
    static void Bei_Bereit_verschwindet_der_Satz_nach_fuenf_Minuten()
    {
        Pruefe.Gleich(TimeSpan.FromMinutes(5), Takt.Uebernahme, "Frist");
        var a = MitFaechern(Helfer.Jetzt.AddHours(-1), Helfer.Jetzt);
        Erwarte(a, 0, Zweizeilig, "gleich");
        Erwarte(a, 4.99, Zweizeilig, "kurz davor");
        Erwarte(a, 5, "WoW läuft.", "nach fünf Minuten");
        Erwarte(a, 10, "WoW läuft.", "bleibt weg");
    }

    [Test]
    static void Sonst_bleibt_der_Satz_stehen()
    {
        var spaeter = MitFaechern(Helfer.Jetzt.AddHours(1), Helfer.Jetzt);
        Erwarte(spaeter, 0, Neustartsatz, "WoW lief schon");
        Erwarte(spaeter, 30, Neustartsatz, "auch später");

        var ohne = new Aufbau().MitAddon().WowAn();
        Erwarte(ohne, 0, Ladesatz, "ohne Fächer");
        Erwarte(ohne, 30, Ladesatz, "auch später");
    }

    [Test]
    static void Fassung_steht_in_der_Preisdatei_und_alte_Dateien_bleiben_lesbar()
    {
        Pruefe.Gleich("1.3.0", Programmfassung.Text, "Fassung");
        Pruefe.Gleich(new Version(1, 3, 0), Programmfassung.Nummer, "Nummer");
        var forever = Helfer.Spielordner();
        Addonordner.Schreiben(forever, Helfer.Liste());
        var text = File.ReadAllText(Helfer.Daten(forever));
        Pruefe.Wahr(text.Contains("\tn = 500,\n\tvon = \"1.3.0\",\n", StringComparison.Ordinal), "direkt nach n");
        var stand = new Listenstand(Helfer.Ts, 500, Haus.Vorgabe);
        Pruefe.Gleich(stand, Addonordner.Stand(forever), "neue Datei");
        File.WriteAllText(Helfer.Daten(forever), text.Replace("\tvon = \"1.3.0\",\n", "", StringComparison.Ordinal));
        Pruefe.Gleich(stand, Addonordner.Stand(forever), "alte Datei");
    }
}

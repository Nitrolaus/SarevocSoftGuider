// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class EinstellungenTests
{
    [Test]
    static void Kaputte_Datei_ergibt_Vorgaben()
    {
        var pfad = Path.Combine(Ablage.Neu(), "einstellungen.json");
        foreach (var inhalt in new[]
        {
            "{kaputt", "null", "[]", "{\"Anfragen\":null}", "{\"Liste\":{\"Ts\":5,\"Anzahl\":1,\"Haus\":null}}",
            Von110(Helfer.Ts, "9999-12-31T23:59:59+00:00", "2026-12-28T00:00:00+00:00", "2026-12-28T01:01:00+00:00"),
        })
        {
            File.WriteAllText(pfad, inhalt);
            var e = Einstellungen.Laden(pfad);
            Pruefe.Wahr(e.WowOrdner is null && e.Liste is null && e.Anfragen.Count == 0, inhalt);
        }
    }

    /// <summary>So sieht die Datei von 1.1.0 aus: Es fehlt, wann es den nächsten Stand gibt.</summary>
    internal static string Von110(long ts, string geholt, string zeit, string wieder) =>
        "{\"WowOrdner\":null,\"Region\":null,\"Satz\":null,\"Fraktion\":null,\"Stunden\":1," +
        $"\"Anfragen\":{{\"eu-B-alliance\":{{\"Zeit\":\"{zeit}\",\"Wieder\":\"{wieder}\"}}}}," +
        $"\"Liste\":{{\"Ts\":{ts},\"Anzahl\":500,\"Haus\":{{\"Region\":\"eu\",\"Satz\":\"B\",\"Fraktion\":\"alliance\"}},\"Geholt\":\"{geholt}\"}}," +
        "\"NeustartSeit\":null}";

    [Test]
    static void Datei_von_1_1_0_bekommt_den_naechsten_Stand_nachgetragen()
    {
        var pfad = Path.Combine(Ablage.Neu(), "einstellungen.json");
        (double Liste, double Sperre) Nach(long ts, string geholt, string? zeit = null, string wieder = "2026-12-28T01:17:20+00:00")
        {
            File.WriteAllText(pfad, Von110(ts, geholt, zeit ?? geholt, wieder));
            var e = Einstellungen.Laden(pfad);
            return ((e.Liste!.NaechsterAb!.Value - Helfer.Jetzt).TotalMinutes, (e.Anfragen["eu-B-alliance"].Wieder - Helfer.Jetzt).TotalMinutes);
        }

        // Um 0:16:20 gab es noch den Stand von 23 Uhr: eine Viertelstunde später noch einmal, nicht erst um 1:17:20.
        var knapp = Nach(Helfer.Ts, "2026-12-28T00:16:20+00:00");
        Pruefe.Wahr(Math.Abs(knapp.Liste - (31 + 1 / 3.0)) < 0.001 && knapp.Sperre == knapp.Liste, $"knapp verpasst: {knapp}");
        Pruefe.Gleich((85.0, 85.0), Nach(Helfer.Ts + 3600, "2026-12-28T00:40:00+00:00"), "Stand von 0 Uhr: der von 1 Uhr kommt um 1:25");
        // Nach der Liste gab es einen Fehlversuch: Dessen Sperre bleibt, wie sie ist.
        Pruefe.Gleich((85.0, 105.0), Nach(Helfer.Ts + 3600, "2026-12-28T00:40:00+00:00", "2026-12-28T00:44:00+00:00", "2026-12-28T01:45:00+00:00"), "Fehlversuch danach");

        // Ein Termin, der schon dasteht, bleibt. Einer, den es nicht geben kann, zählt wie keiner.
        double MitTermin(string termin)
        {
            const string Geholt = "2026-12-28T00:40:00+00:00";
            File.WriteAllText(pfad, Von110(Helfer.Ts + 3600, Geholt, Geholt, "2026-12-28T01:41:00+00:00")
                .Replace("\"},\"NeustartSeit\"", $"\",\"NaechsterAb\":\"{termin}\"}},\"NeustartSeit\"", StringComparison.Ordinal));
            return (Einstellungen.Laden(pfad).Liste!.NaechsterAb!.Value - Helfer.Jetzt).TotalMinutes;
        }

        Pruefe.Gleich(1480.0, MitTermin("2026-12-29T00:40:00+00:00"), "einen Tag nach dem Abruf");
        Pruefe.Gleich(85.0, MitTermin("2026-12-29T00:40:01+00:00"), "mehr als einen Tag danach");
        Pruefe.Gleich(85.0, MitTermin("2026-12-28T00:40:00+00:00"), "nicht nach dem Abruf");
    }

    [Test]
    static void Pfad_und_Probelauf()
    {
        const string Name = "PREISHOLER_EINSTELLUNGEN";
        var vorher = Environment.GetEnvironmentVariable(Name);
        try
        {
            Environment.SetEnvironmentVariable(Name, null);
            Pruefe.Wahr(Einstellungen.Standardpfad.EndsWith(@"\Roaming\SoftGuider Preisholer\einstellungen.json", StringComparison.Ordinal), "im Profil");
            Environment.SetEnvironmentVariable(Name, @"C:\probe\e.json");
            Pruefe.Gleich(@"C:\probe\e.json", Einstellungen.Standardpfad, "Probelauf");
        }
        finally
        {
            Environment.SetEnvironmentVariable(Name, vorher);
        }
    }

    [Test]
    static void Alte_und_ungueltige_Stufe_ergibt_jede_Stunde()
    {
        var pfad = Path.Combine(Ablage.Neu(), "einstellungen.json");
        foreach (var inhalt in new[] { "{}", "{\"Stunden\":4}", "{\"Stunden\":-1}", "{\"Stunden\":\"3\"}", "{kaputt" })
        {
            File.WriteAllText(pfad, inhalt);
            Pruefe.Gleich(1, Einstellungen.Laden(pfad).Stunden, inhalt);
        }
        File.WriteAllText(pfad, "{\"Liste\":{\"Ts\":5,\"Anzahl\":600,\"Haus\":{\"Region\":\"eu\",\"Satz\":\"B\",\"Fraktion\":\"alliance\"}}}");
        var alt = Einstellungen.Laden(pfad).Liste;
        Pruefe.Wahr(alt is not null && alt.Geholt is null, "alte Liste ohne Zeitpunkt");
        foreach (var (stunden, _) in Takt.Stufen)
        {
            new Einstellungen { Stunden = stunden }.Speichern(pfad);
            Pruefe.Gleich(stunden, Einstellungen.Laden(pfad).Stunden, "gespeichert");
        }
    }

    [Test]
    static void Speichern_und_Laden()
    {
        var pfad = Path.Combine(Ablage.Neu(), "tief", "einstellungen.json");
        var e = new Einstellungen { WowOrdner = @"C:\x", Fraktion = "horde", Liste = new Listenstand(5, 600, Haus.Vorgabe, Helfer.Jetzt, Helfer.Jetzt.AddMinutes(25)) };
        e.Anfragen[Haus.Vorgabe.Schluessel] = Takt.Beginn(Helfer.Jetzt);
        e.Speichern(pfad);
        var g = Einstellungen.Laden(pfad);
        Pruefe.Gleich("horde", g.Fraktion, "Wahl");
        Pruefe.Gleich(Takt.Beginn(Helfer.Jetzt), g.Anfragen["eu-B-alliance"], "Anfrage");
        Pruefe.Gleich(e.Liste, g.Liste, "Liste");
    }

    sealed class FalscherRun : IRunSchluessel
    {
        public Dictionary<string, string> Werte { get; } = [];
        public string? Lesen(string name) => Werte.GetValueOrDefault(name);
        public void Setzen(string name, string wert) => Werte[name] = wert;
        public void Entfernen(string name) => Werte.Remove(name);
    }

    [Test]
    static void Autostart_nur_auf_Wunsch()
    {
        var run = new FalscherRun();
        var auto = new Autostart(run, @"C:\Ordner mit Leerzeichen\SoftGuider-Preisholer.exe");
        Pruefe.Wahr(!auto.Aktiv && run.Werte.Count == 0, "Voreinstellung aus");
        auto.Schalten(true);
        Pruefe.Gleich("\"C:\\Ordner mit Leerzeichen\\SoftGuider-Preisholer.exe\" --still", run.Werte["SoftGuider Preisholer"], "Wert");
        Pruefe.Wahr(auto.Aktiv, "an");
        var verschoben = new Autostart(run, @"D:\Neu\SoftGuider-Preisholer.exe");
        Pruefe.Wahr(!verschoben.Aktiv, "nach dem Verschieben aus");
        verschoben.Schalten(true);
        Pruefe.Wahr(verschoben.Aktiv && run.Werte.Count == 1, "neu eingeschaltet, ein Eintrag");
        auto.Schalten(false);
        Pruefe.Wahr(!auto.Aktiv, "aus");
    }
}

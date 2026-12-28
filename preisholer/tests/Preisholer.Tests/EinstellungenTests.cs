// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class EinstellungenTests
{
    [Test]
    static void Kaputte_Datei_ergibt_Vorgaben()
    {
        var pfad = Path.Combine(Ablage.Neu(), "einstellungen.json");
        foreach (var inhalt in new[] { "{kaputt", "null", "[]", "{\"Anfragen\":null}", "{\"Liste\":{\"Ts\":5,\"Anzahl\":1,\"Haus\":null}}" })
        {
            File.WriteAllText(pfad, inhalt);
            var e = Einstellungen.Laden(pfad);
            Pruefe.Wahr(e.WowOrdner is null && e.Liste is null && e.Anfragen.Count == 0, inhalt);
        }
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
        var e = new Einstellungen { WowOrdner = @"C:\x", Fraktion = "horde", Liste = new Listenstand(5, 600, Haus.Vorgabe, Helfer.Jetzt) };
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

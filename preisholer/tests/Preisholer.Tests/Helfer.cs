// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Net;
using System.Net.Http;
using System.Text;
using Preisholer.Kern;

namespace Preisholer.Tests;

/// <summary>Erzeugte Antworten, nachgestellter Spielordner, Rechner, Uhr und Server.</summary>
internal static class Helfer
{
    public static readonly DateTimeOffset Jetzt = new(2026, 12, 28, 0, 0, 0, TimeSpan.Zero);
    public static readonly long Ts = Jetzt.AddHours(-1).ToUnixTimeSeconds();

    /// <summary>
    /// Spalten absichtlich vertauscht; <paramref name="zusatz"/> sind weitere Zeilen [name, minp, id, bkey].
    /// <paramref name="spalten"/> hängt Spaltennamen an; nur die Zusatzzeilen bringen dafür Werte mit.
    /// </summary>
    public static byte[] Antwort(Haus? haus = null, long? ts = null, int anzahl = 500, string[]? spalten = null, long? gelesen = null, params string[] zusatz)
    {
        haus ??= Haus.Vorgabe;
        var zeilen = Enumerable.Range(1000, anzahl).Select(i => $"[\"x\",{i},{i},\"\"]").Concat(zusatz);
        var text = $"{{\"region\":\"{haus.Region}\",\"set\":\"{haus.Satz}\",\"faction\":\"{haus.Fraktion}\",\"ts\":{ts ?? Ts}," +
                   (gelesen is { } g ? $"\"scanned\":{g}," : "") +
                   "\"fields\":[\"name\",\"minp\",\"id\",\"bkey\"" + string.Concat((spalten ?? []).Select(s => $",\"{s}\"")) +
                   "],\"rows\":[" + string.Join(',', zeilen) + "]}";
        return Encoding.UTF8.GetBytes(text);
    }

    public static Preisliste Liste(Haus? haus = null, params string[] zusatz) =>
        Preisliste.Lesen(Antwort(haus, zusatz: zusatz), haus ?? Haus.Vorgabe, Jetzt);

    /// <summary>Ein _forever_ unter <paramref name="basis"/> mit SoftGuider.</summary>
    public static string Spielordner(string? basis = null, string toc = "## Interface: 16001\n", bool softGuider = true)
    {
        var forever = Path.Combine(basis ?? Path.Combine(Ablage.Neu(), "World of Warcraft"), "_forever_");
        Directory.CreateDirectory(Path.Combine(forever, "Interface", "AddOns"));
        if (softGuider)
        {
            var ziel = Addonordner.SoftGuiderToc(forever);
            Directory.CreateDirectory(Path.GetDirectoryName(ziel)!);
            File.WriteAllText(ziel, toc);
        }
        return forever;
    }

    public static void Spielstand(string forever, string konto, string inhalt, DateTime zeit)
    {
        var ordner = Path.Combine(forever, "WTF", "Account", konto, "SavedVariables");
        Directory.CreateDirectory(ordner);
        var datei = Path.Combine(ordner, "SarevocSoftGuider.lua");
        File.WriteAllText(datei, inhalt);
        File.SetLastWriteTimeUtc(datei, zeit);
    }

    public static string Daten(string forever) => Path.Combine(forever, "Interface", "AddOns", Addonordner.Name, "Daten.lua");

    public static string Toc(string forever) => Path.Combine(forever, "Interface", "AddOns", Addonordner.Name, Addonordner.Name + ".toc");
}

internal sealed class FalscherRechner : IRechner
{
    public List<WowProzess> Prozesse { get; } = [];
    public string? Registry { get; set; }
    public List<string> Platten { get; } = [];

    public IReadOnlyList<WowProzess> WowProzesse() => Prozesse.ToList();
    public string? Installationspfad() => Registry;
    public IReadOnlyList<string> Festplatten() => Platten;
}

/// <summary>Der Zweig "Run", nachgestellt: Kein Test fasst die Registry an.</summary>
internal sealed class FalscherRun : IRunSchluessel
{
    public Dictionary<string, string> Werte { get; } = [];
    public string? Lesen(string name) => Werte.GetValueOrDefault(name);
    public void Setzen(string name, string wert) => Werte[name] = wert;
    public void Entfernen(string name) => Werte.Remove(name);
}

internal sealed class FalscherServer : HttpMessageHandler
{
    public List<HttpRequestMessage> Anfragen { get; } = [];
    public List<string> Kopfzeilen { get; } = [];
    public Func<HttpResponseMessage> Antwort { get; set; } = () => Gut(Helfer.Antwort());

    public static HttpResponseMessage Gut(byte[] inhalt, DateTimeOffset? serverzeit = null)
    {
        var antwort = new HttpResponseMessage(HttpStatusCode.OK) { Content = new ByteArrayContent(inhalt) };
        antwort.Headers.Date = serverzeit;
        return antwort;
    }

    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
    {
        Anfragen.Add(request);
        Kopfzeilen.AddRange(request.Headers.NonValidated.Select(k => k.Key + ": " + string.Join(' ', k.Value)));
        return Task.FromResult(Antwort());
    }
}

/// <summary>Ein Dienst mit allem Nachgestellten.</summary>
internal sealed class Aufbau
{
    public Aufbau()
    {
        Forever = Helfer.Spielordner();
        Einstellungspfad = Path.Combine(Ablage.Neu(), "einstellungen.json");
        Rechner.Registry = Path.GetDirectoryName(Forever);
        Neustarten();
    }

    public string Forever { get; }
    public string Einstellungspfad { get; }
    public FalscherRechner Rechner { get; } = new();
    public FalscherServer Server { get; } = new();
    public DateTimeOffset Zeit { get; set; } = Helfer.Jetzt;

    /// <summary>Um so viel geht die Uhr vor; die Laufzeit des Rechners merkt davon nichts.</summary>
    public TimeSpan Verstellt { get; set; }

    public Dienst Dienst { get; private set; } = null!;

    public Aufbau WowAn()
    {
        Rechner.Prozesse.Clear();
        Rechner.Prozesse.Add(new WowProzess(Path.Combine(Forever, "Wow.exe"), Zeit));
        return this;
    }

    public void WowAus() => Rechner.Prozesse.Clear();

    /// <summary>Als hätte der Preisholer schon früher einmal geschrieben.</summary>
    public Aufbau MitAddon()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(Helfer.Toc(Forever))!);
        File.WriteAllText(Helfer.Toc(Forever), "## Interface: 16001\n");
        return this;
    }

    public void Neustarten() => Dienst = new Dienst(Einstellungspfad, Rechner, new Abruf(Server), () => Zeit, _ => { }, () => Zeit - Verstellt - Helfer.Jetzt);

    public Aufbau Takt(bool vonHand = false)
    {
        Dienst.TaktAsync(vonHand).GetAwaiter().GetResult();
        return this;
    }

    public Anzeige Anzeige => Kern.Anzeige.Aus(Dienst.Lage, Zeit, TimeZoneInfo.Utc);
}

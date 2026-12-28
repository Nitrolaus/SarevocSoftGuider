// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Text.Json;

namespace Preisholer.Kern;

/// <summary>Die zuletzt geschriebene Liste: wann geholt und ab wann es ihren Nachfolger gibt.</summary>
public sealed record Listenstand(long Ts, int Anzahl, Haus Haus, DateTimeOffset? Geholt = null, DateTimeOffset? NaechsterAb = null);

/// <summary>Das Einzige, was der Preisholer speichert. Kaputte Datei = Vorgaben.</summary>
public sealed class Einstellungen
{
    private static readonly JsonSerializerOptions Format = new() { WriteIndented = true };

    public string? WowOrdner { get; set; }

    /// <summary>Feste Wahl unter "Erweitert:"; null heißt automatisch.</summary>
    public string? Region { get; set; }
    public string? Satz { get; set; }
    public string? Fraktion { get; set; }

    /// <summary>Wie oft beim Spielen nachgeschaut wird, siehe <see cref="Takt.Stufen"/>.</summary>
    public int Stunden { get; set; } = 1;

    public Dictionary<string, Anfrage> Anfragen { get; set; } = [];

    public Listenstand? Liste { get; set; }

    /// <summary>Gesetzt, wenn das Addon bei laufendem WoW neu angelegt wurde und WoW noch nicht neu gestartet ist.</summary>
    public DateTimeOffset? NeustartSeit { get; set; }

    /// <summary>Für Probeläufe nennt PREISHOLER_EINSTELLUNGEN eine andere Datei.</summary>
    public static string Standardpfad => Environment.GetEnvironmentVariable("PREISHOLER_EINSTELLUNGEN") is { Length: > 0 } probe
        ? probe
        : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "SoftGuider Preisholer", "einstellungen.json");

    public static Einstellungen Laden(string pfad)
    {
        try
        {
            var e = File.Exists(pfad) ? JsonSerializer.Deserialize<Einstellungen>(File.ReadAllText(pfad), Format) : null;
            if (e is null) return new Einstellungen();
            e.Stunden = Takt.Pruefen(e.Stunden);
            e.Anfragen = (e.Anfragen ?? []).Where(a => a.Value is not null).ToDictionary();
            if (e.Liste is { Haus: not { Gueltig: true } } or { Ts: < 1 or > 250_000_000_000 }) e.Liste = null;
            e.NaechstenNachtragen();
            return e;
        }
        catch (Exception x) when (x is JsonException or IOException or UnauthorizedAccessException or NotSupportedException or ArgumentOutOfRangeException)
        {
            return new Einstellungen();
        }
    }

    /// <summary>
    /// Bis 1.1.0 stand nicht dabei, wann es den nächsten Stand gibt. Dann zählt, was am 28.12.2026 immer galt: Der Anbieter liest eine
    /// Viertelstunde nach der Veröffentlichung. Auch die Sperre aus derselben Anfrage wird danach neu gerechnet.
    /// </summary>
    private void NaechstenNachtragen()
    {
        if (Liste is not { Geholt: { } geholt } l || (l.NaechsterAb > geholt && l.NaechsterAb <= geholt.AddDays(1))) return;
        var anfrage = Takt.Gut(Takt.Beginn(geholt), DateTimeOffset.FromUnixTimeSeconds(l.Ts).AddMinutes(15), geholt);
        Liste = l with { NaechsterAb = anfrage.Wieder };
        if (Anfragen.TryGetValue(l.Haus.Schluessel, out var a) && a.Zeit == geholt) Anfragen[l.Haus.Schluessel] = anfrage;
    }

    public void Speichern(string pfad)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(pfad)!);
            var hilfe = pfad + ".neu";
            File.WriteAllText(hilfe, JsonSerializer.Serialize(this, Format));
            File.Move(hilfe, pfad, overwrite: true);
        }
        catch (Exception x) when (x is IOException or UnauthorizedAccessException)
        {
            // Nicht speichern zu können hält den Betrieb nicht auf; die Stunde gilt im Speicher weiter.
        }
    }
}

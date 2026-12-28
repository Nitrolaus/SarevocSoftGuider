// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Text.RegularExpressions;

namespace Preisholer.Kern;

/// <summary>
/// Liest aus den gespeicherten Daten des SoftGuiders, an welchem Auktionshaus gespielt wird. Der Kontoname steckt im Pfad
/// und ist privat: Er wird nirgends zurückgegeben, angezeigt oder gespeichert.
/// </summary>
public static partial class Spielstand
{
    private const long Hoechstgroesse = 16 * 1024 * 1024;

    public static HausWahl Lesen(string foreverOrdner)
    {
        ArgumentNullException.ThrowIfNull(foreverOrdner);
        try
        {
            if (Neueste(foreverOrdner) is not { Length: <= Hoechstgroesse } neueste) return new HausWahl();
            using var strom = new FileStream(neueste.FullName, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
            using var leser = new StreamReader(strom);
            return AusText(leser.ReadToEnd());
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return new HausWahl();
        }
    }

    /// <summary>
    /// Wann WoW die Daten des SoftGuiders zuletzt gespeichert hat. Das tut es beim /reload und beim Ausloggen; danach liest es alle
    /// Addons neu, auch die Preise.
    /// </summary>
    public static DateTime? Gespeichert(string foreverOrdner)
    {
        ArgumentNullException.ThrowIfNull(foreverOrdner);
        try
        {
            return Neueste(foreverOrdner)?.LastWriteTimeUtc;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    private static FileInfo? Neueste(string foreverOrdner)
    {
        var konten = new DirectoryInfo(Path.Combine(foreverOrdner, "WTF", "Account"));
        if (!konten.Exists) return null;
        return konten.EnumerateDirectories()
            .Select(k => new FileInfo(Path.Combine(k.FullName, "SavedVariables", "SarevocSoftGuider.lua")))
            .Where(f => f.Exists)
            .MaxBy(f => f.LastWriteTimeUtc);
    }

    /// <summary>Nur der Block ["ahHome"]; unbekannte Werte (auch "-") zählen als fehlend.</summary>
    public static HausWahl AusText(string lua)
    {
        var block = Block().Match(lua);
        if (!block.Success) return new HausWahl();
        string? region = null, satz = null, fraktion = null;
        foreach (Match m in Feld().Matches(block.Groups[1].Value))
        {
            var wert = m.Groups[2].Value;
            switch (m.Groups[1].Value)
            {
                case "region": region = Haus.Pruefen(Haus.Regionen, wert); break;
                case "set": satz = Haus.Pruefen(Haus.Saetze, wert); break;
                default: fraktion = Haus.Pruefen(Haus.Fraktionen, wert); break;
            }
        }
        return new HausWahl(region, satz, fraktion);
    }

    [GeneratedRegex(@"\[""ahHome""\]\s*=\s*\{([^{}]*)\}")]
    private static partial Regex Block();

    [GeneratedRegex(@"\[""(region|set|faction)""\]\s*=\s*""([^""]*)""")]
    private static partial Regex Feld();
}

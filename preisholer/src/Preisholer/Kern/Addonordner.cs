// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace Preisholer.Kern;

public enum Schreibergebnis
{
    /// <summary>Kein SoftGuider da, nichts angefasst.</summary>
    KeinSoftGuider,
    Geschrieben,
    /// <summary>Geschrieben, und das Addon gab es vorher noch nicht: WoW muss einmal ganz neu starten.</summary>
    NeuAngelegt,
    Fehlgeschlagen,
}

/// <summary>Schreibt das kleine Addon SarevocSoftGuider_Preise neben den SoftGuider. Sonst wird nichts angefasst.</summary>
public static partial class Addonordner
{
    public const string Name = "SarevocSoftGuider_Preise";
    public const int Versuche = 5;
    private const string Ersatz = "16001";

    /// <summary>Wahr, solange noch nie eine Preisliste neben dem SoftGuider liegt.</summary>
    public static bool Fehlt(string foreverOrdner) => !File.Exists(Toc(foreverOrdner, Name));

    private static string Toc(string foreverOrdner, string addon) => Path.Combine(foreverOrdner, "Interface", "AddOns", addon, addon + ".toc");

    private static string Daten(string foreverOrdner) => Path.Combine(foreverOrdner, "Interface", "AddOns", Name, "Daten.lua");

    public static string SoftGuiderToc(string foreverOrdner) =>
        Toc(foreverOrdner, "SarevocSoftGuider");

    /// <summary>Die Interface-Zeile aus der TOC des SoftGuiders, nur wenn sie aus Ziffern, Komma und Leerzeichen besteht.</summary>
    public static string Interface(string toc)
    {
        var treffer = InterfaceZeile().Match(toc);
        var wert = treffer.Success ? treffer.Groups[1].Value.Trim() : "";
        return wert.Length > 0 && wert.Any(char.IsAsciiDigit) && wert.All(c => char.IsAsciiDigit(c) || c is ',' or ' ') ? wert : Ersatz;
    }

    public static string Kopf(string interfaceWert) => string.Join('\n',
        "## Interface: " + interfaceWert,
        "## Title: Sarevoc's PoleStar SoftGuider - Preise",
        "## Notes: Auktionshauspreise für den SoftGuider, geholt vom SoftGuider Preisholer. Data by Umbral Market (https://umbralmarket.com/forever).",
        "## Author: Sarevoc",
        "## Version: 1.0",
        "## Dependencies: SarevocSoftGuider",
        "Daten.lua") + "\n";

    /// <param name="naechste">Wann die nächste Liste geplant ist; null, wenn beim Spielen keine mehr kommt.</param>
    public static Schreibergebnis Schreiben(string foreverOrdner, Preisliste liste, DateTimeOffset? naechste = null, Action<TimeSpan>? warten = null)
    {
        ArgumentNullException.ThrowIfNull(foreverOrdner);
        ArgumentNullException.ThrowIfNull(liste);
        var quelle = SoftGuiderToc(foreverOrdner);
        if (!File.Exists(quelle)) return Schreibergebnis.KeinSoftGuider;
        warten ??= Thread.Sleep;
        try
        {
            var toc = Toc(foreverOrdner, Name);
            var ordner = Path.GetDirectoryName(toc)!;
            var neu = !File.Exists(toc);
            var inhalt = Kopf(Interface(File.ReadAllText(quelle)));
            Directory.CreateDirectory(ordner);
            if (!Ersetzen(Daten(foreverOrdner), liste.AlsLua(naechste), warten)) return Schreibergebnis.Fehlgeschlagen;
            if ((neu || File.ReadAllText(toc) != inhalt) && !Ersetzen(toc, inhalt, warten)) return Schreibergebnis.Fehlgeschlagen;
            return neu ? Schreibergebnis.NeuAngelegt : Schreibergebnis.Geschrieben;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return Schreibergebnis.Fehlgeschlagen;
        }
    }

    /// <summary>Haus, Zeit und Zahl aus dem Kopf der vorhandenen Preisdatei; null, wenn keine da ist oder der Kopf nicht stimmt.</summary>
    public static Listenstand? Stand(string foreverOrdner)
    {
        try
        {
            var kopf = Dateikopf().Match(string.Join('\n', File.ReadLines(Daten(foreverOrdner)).Take(8)));
            if (!kopf.Success) return null;
            var k = CultureInfo.InvariantCulture;
            var haus = new Haus(kopf.Groups[1].Value, kopf.Groups[2].Value, kopf.Groups[3].Value);
            return haus.Gueltig ? new Listenstand(long.Parse(kopf.Groups[4].Value, k), int.Parse(kopf.Groups[5].Value, k), haus) : null;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    /// <summary>Über eine Hilfsdatei im selben Ordner; bei Zugriffsfehlern <see cref="Versuche"/> Versuche mit 200 ms Abstand.</summary>
    internal static bool Ersetzen(string ziel, string inhalt, Action<TimeSpan> warten)
    {
        var hilfe = ziel + ".neu";
        for (var versuch = 1; ; versuch++)
        {
            try
            {
                File.WriteAllText(hilfe, inhalt, new UTF8Encoding(false));
                File.Move(hilfe, ziel, overwrite: true);
                return true;
            }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException)
            {
                if (versuch >= Versuche) return false;
                warten(TimeSpan.FromMilliseconds(200));
            }
        }
    }

    [GeneratedRegex(@"^##[ \t]*Interface:([^\r\n]*)", RegexOptions.Multiline)]
    private static partial Regex InterfaceZeile();

    [GeneratedRegex(@"region = ""(\w+)"",\s+set = ""(\w+)"",\s+faction = ""(\w+)"",\s+ts = ([0-9]{1,10}),\s+n = ([0-9]{1,6}),")]
    private static partial Regex Dateikopf();
}

// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Globalization;
using System.Text.RegularExpressions;

namespace Preisholer.Kern;

/// <summary>
/// Ob neue Preise beim Spielen von selbst ankommen: ohne Fächer, erst nach einem Neustart von WoW oder jetzt schon.
/// </summary>
public enum Nachschubstand { Keiner, NachNeustart, Bereit }

/// <summary>
/// Die "Fächer": winzige Addons, die der SoftGuider erst auf Zuruf lädt und die alle dieselbe Daten.lua aufführen. So
/// liest WoW eine neue Liste von der Platte, ohne /reload. Wie viele er braucht, steht in seiner TOC. Gelöscht wird nie
/// etwas.
/// </summary>
public static partial class Nachschub
{
    public const int Hoechstens = 20;

    public static int Anzahl(string toc)
    {
        var treffer = AnzahlZeile().Match(toc);
        if (!treffer.Success) return 0;
        // Passt die Zahl in keinen int, ist sie erst recht zu groß.
        var lesbar = int.TryParse(treffer.Groups[1].Value, CultureInfo.InvariantCulture, out var zahl);
        return lesbar ? Math.Min(zahl, Hoechstens) : Hoechstens;
    }

    public static string Name(int nummer) => Addonordner.Name + nummer.ToString(CultureInfo.InvariantCulture);

    public static string Kopf(string interfaceWert, int nummer) => string.Join('\n',
        "## Interface: " + interfaceWert,
        "## Title: Sarevoc's PoleStar SoftGuider - Preise, Nachschub " + nummer.ToString(CultureInfo.InvariantCulture),
        "## Notes: Damit übernimmt der SoftGuider neue Preise beim Spielen, ohne /reload. " +
            "Geschrieben vom SoftGuider Preisholer.",
        "## Author: Sarevoc",
        "## Version: 1.0",
        "## Dependencies: SarevocSoftGuider",
        "## LoadOnDemand: 1",
        @"..\" + Addonordner.Name + @"\Daten.lua") + "\n";

    /// <summary>
    /// Legt an, was fehlt oder anders ist. False bei einem Fehler oder ohne SoftGuider; dann später noch einmal.
    /// </summary>
    public static bool Anlegen(string foreverOrdner, Action<TimeSpan>? warten = null)
    {
        ArgumentNullException.ThrowIfNull(foreverOrdner);
        warten ??= Thread.Sleep;
        try
        {
            var quelle = Addonordner.SoftGuiderToc(foreverOrdner);
            if (!File.Exists(quelle)) return false;
            var text = File.ReadAllText(quelle);
            var interfaceWert = Addonordner.Interface(text);
            var anzahl = Anzahl(text);
            for (var nummer = 1; nummer <= anzahl; nummer++)
            {
                var toc = Toc(foreverOrdner, nummer);
                var inhalt = Kopf(interfaceWert, nummer);
                if (File.Exists(toc) && File.ReadAllText(toc) == inhalt) continue;
                Directory.CreateDirectory(Path.GetDirectoryName(toc)!);
                if (!Addonordner.Ersetzen(toc, inhalt, warten)) return false;
            }
            return true;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return false;
        }
    }

    /// <summary>Seit wann alle Fächer so daliegen; null, wenn der SoftGuider keine benutzt oder eines fehlt.</summary>
    public static DateTimeOffset? Seit(string foreverOrdner)
    {
        ArgumentNullException.ThrowIfNull(foreverOrdner);
        try
        {
            var anzahl = Anzahl(File.ReadAllText(Addonordner.SoftGuiderToc(foreverOrdner)));
            var juengste = DateTime.MinValue;
            for (var nummer = 1; nummer <= anzahl; nummer++)
            {
                var toc = new FileInfo(Toc(foreverOrdner, nummer));
                if (!toc.Exists) return null;
                if (toc.LastWriteTimeUtc > juengste) juengste = toc.LastWriteTimeUtc;
            }
            return anzahl == 0 ? null : new DateTimeOffset(juengste, TimeSpan.Zero);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    private static string Toc(string foreverOrdner, int nummer) =>
        Path.Combine(foreverOrdner, "Interface", "AddOns", Name(nummer), Name(nummer) + ".toc");

    [GeneratedRegex(@"^##[ \t]*X-Preisfaecher:[ \t]*([0-9]+)[ \t\r]*$", RegexOptions.Multiline)]
    private static partial Regex AnzahlZeile();
}

/// <summary>
/// Hält die Fächer eines Ordners aktuell. Neu gelesen wird nur, wenn sich der Ordner oder die Schreibzeit der
/// SoftGuider-TOC seit dem letzten gelungenen Anlegen geändert haben. Nur von einem Faden aus benutzen; die Dateiarbeit
/// geht in den Hintergrund.
/// </summary>
internal sealed class Faecherwache(Action<TimeSpan>? warten)
{
    private (string Ordner, DateTime Toc)? _angelegt;
    private DateTimeOffset? _seit;

    /// <param name="wowSeit">Seit wann WoW läuft; null, wenn es zu ist.</param>
    public async Task<Nachschubstand> NachsehenAsync(string? ordner, DateTimeOffset? wowSeit)
    {
        if (ordner is null) return Nachschubstand.Keiner;
        var bisher = _angelegt;
        var (angelegt, seit) = await Task.Run(() => Pflegen(ordner, bisher));
        if (angelegt != bisher) _seit = seit;
        _angelegt = angelegt;
        if (_seit is not { } da) return Nachschubstand.Keiner;
        return wowSeit <= da ? Nachschubstand.NachNeustart : Nachschubstand.Bereit;
    }

    private ((string, DateTime)? Angelegt, DateTimeOffset? Seit) Pflegen(string ordner, (string, DateTime)? bisher)
    {
        DateTime zeit;
        try
        {
            zeit = File.GetLastWriteTimeUtc(Addonordner.SoftGuiderToc(ordner));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return (null, null);
        }
        if (bisher == (ordner, zeit)) return (bisher, null);
        return Nachschub.Anlegen(ordner, warten) ? ((ordner, zeit), Nachschub.Seit(ordner)) : (null, null);
    }
}

// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;

namespace Preisholer.Kern;

/// <summary>Was zählt, um einen laufenden Prozess als ältere Fassung zu erkennen.</summary>
internal sealed record Instanz(int Prozess, int Sitzung, Version? Fassung);

/// <summary>
/// Erkennt, ob noch eine ältere Fassung läuft. Beendet wird hier nichts: Darum bittet <see cref="Einzelinstanz"/>, oder
/// der Nutzer tut es selbst.
/// </summary>
public static class Abloesung
{
    /// <summary>Erst ab dieser Fassung hört eine laufende auf den Ruf, sich zu beenden.</summary>
    public static readonly Version HoertAufBeenden = new(1, 3, 0);

    /// <summary>
    /// Die Fassung eines älteren Programms dieses Namens in derselben Windows-Anmeldung; null, wenn keines läuft.
    /// </summary>
    public static Version? Aeltere(string programmname, Version eigene)
    {
        ArgumentNullException.ThrowIfNull(eigene);
        using var ich = Process.GetCurrentProcess();
        var selbst = new Instanz(ich.Id, ich.SessionId, eigene);
        Version? gefunden = null;
        foreach (var p in Process.GetProcessesByName(programmname))
        {
            using (p) gefunden ??= AeltereFassung(p, selbst);
        }
        return gefunden;
    }

    private static Version? AeltereFassung(Process p, Instanz selbst)
    {
        try
        {
            var andere = new Instanz(p.Id, p.SessionId, Dateifassung(Rechner.Pfad(p.Id)));
            return Zaehlt(andere, selbst) ? andere.Fassung : null;
        }
        catch (Exception e) when (e is System.ComponentModel.Win32Exception or InvalidOperationException)
        {
            // Inzwischen beendet oder nicht lesbar: zählt nicht.
            return null;
        }
    }

    internal static bool Zaehlt(Instanz andere, Instanz selbst) =>
        andere.Prozess != selbst.Prozess && andere.Sitzung == selbst.Sitzung
        && andere.Fassung is not null && andere.Fassung < selbst.Fassung;

    /// <summary>Major, Minor, Build aus den Angaben der Datei; null, wenn sie sich nicht lesen lassen.</summary>
    internal static Version? Dateifassung(string? pfad)
    {
        if (pfad is null) return null;
        try
        {
            var info = FileVersionInfo.GetVersionInfo(pfad);
            if (info.FileVersion is null) return null;
            return new Version(info.FileMajorPart, info.FileMinorPart, info.FileBuildPart);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or ArgumentException)
        {
            return null;
        }
    }
}

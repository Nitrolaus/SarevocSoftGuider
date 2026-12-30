// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Runtime.InteropServices;
using Microsoft.Win32;

namespace Preisholer.Kern;

/// <summary>Ein laufendes Wow.exe: Pfad und Startzeit, soweit Windows sie hergibt.</summary>
public sealed record WowProzess(string? Pfad, DateTimeOffset? Start);

/// <summary>Was der Preisholer vom Rechner wissen will. Tests setzen eine nachgestellte Fassung ein.</summary>
public interface IRechner
{
    IReadOnlyList<WowProzess> WowProzesse();

    /// <summary>InstallPath von World of Warcraft aus der Registry, nur lesend.</summary>
    string? Installationspfad();

    /// <summary>Wurzeln der festen Laufwerke.</summary>
    IReadOnlyList<string> Festplatten();
}

/// <summary>Findet den Ordner _forever_, in dem der SoftGuider liegt.</summary>
public static class Wowordner
{
    private const string Forever = "_forever_";

    private static readonly string[] FesteOrte =
    [
        "World of Warcraft", @"Program Files (x86)\World of Warcraft", @"Program Files\World of Warcraft",
        @"Spiele\World of Warcraft", @"Games\World of Warcraft",
    ];

    public static bool Gueltig(string ordner) =>
        Path.GetFileName(Path.TrimEndingDirectorySeparator(ordner)).Equals(Forever, StringComparison.OrdinalIgnoreCase)
        && File.Exists(Addonordner.SoftGuiderToc(ordner));

    /// <summary>Der Ordner selbst, ein _forever_ darin oder eines neben ihm (InstallPath zeigt oft auf _retail_).</summary>
    public static string? AnOrt(string? ort)
    {
        if (string.IsNullOrWhiteSpace(ort) || !Path.IsPathFullyQualified(ort)) return null;
        try
        {
            var voll = Path.TrimEndingDirectorySeparator(Path.GetFullPath(ort));
            string?[] kandidaten = [voll, Path.Combine(voll, Forever), Path.GetDirectoryName(voll) is { } eltern ? Path.Combine(eltern, Forever) : null];
            return kandidaten.FirstOrDefault(k => k is not null && Gueltig(k));
        }
        catch (Exception e) when (e is ArgumentException or IOException or NotSupportedException)
        {
            return null;
        }
    }

    /// <summary>Aus dem Prozesspfad: alles bis einschließlich _forever_.</summary>
    public static string? AusProzesspfad(string? pfad)
    {
        var stelle = pfad?.IndexOf(@"\_forever_\", StringComparison.OrdinalIgnoreCase) ?? -1;
        return stelle < 0 ? null : pfad![..(stelle + Forever.Length + 1)];
    }

    /// <summary>Retail und andere Fassungen zählen nicht; gibt Windows den Pfad nicht her, gilt es im Zweifel als Forever.</summary>
    public static IReadOnlyList<WowProzess> NurForever(IReadOnlyList<WowProzess> prozesse) =>
        prozesse.Where(p => p.Pfad is null || AusProzesspfad(p.Pfad) is not null).ToList();

    /// <summary>
    /// Der Ordner des laufenden Spiels geht vor, sonst schriebe man bei zwei Installationen am Spiel vorbei.
    /// </summary>
    public static string? Finden(string? gemerkt, IRechner rechner, IReadOnlyList<WowProzess> prozesse)
    {
        ArgumentNullException.ThrowIfNull(rechner);
        ArgumentNullException.ThrowIfNull(prozesse);
        foreach (var p in prozesse)
            if (AnOrt(AusProzesspfad(p.Pfad)) is { } a) return a;
        if (AnOrt(gemerkt) is { } b) return b;
        if (AnOrt(rechner.Installationspfad()) is { } c) return c;
        foreach (var platte in rechner.Festplatten())
            foreach (var ort in FesteOrte)
                if (AnOrt(Path.Combine(platte, ort)) is { } d) return d;
        return null;
    }

    /// <summary>Für die Auswahl von Hand: auch die Elternordner und die Kindordner prüfen.</summary>
    public static string? AusWahl(string ordner)
    {
        for (string? o = ordner; !string.IsNullOrEmpty(o); o = Path.GetDirectoryName(o))
            if (AnOrt(o) is { } oben) return oben;
        try
        {
            return Directory.EnumerateDirectories(ordner).Select(AnOrt).FirstOrDefault(f => f is not null);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or ArgumentException)
        {
            return null;
        }
    }
}

/// <summary>Der echte Rechner.</summary>
public sealed partial class Rechner : IRechner
{
    private const uint ProcessQueryLimitedInformation = 0x1000;

    public IReadOnlyList<WowProzess> WowProzesse()
    {
        var alle = System.Diagnostics.Process.GetProcessesByName("Wow");
        var liste = new List<WowProzess>(alle.Length);
        foreach (var p in alle)
        {
            using (p)
            {
                DateTimeOffset? start = null;
                try
                {
                    start = p.StartTime;
                }
                catch (Exception e) when (e is System.ComponentModel.Win32Exception or InvalidOperationException)
                {
                    // Ohne Startzeit genügt, dass er läuft.
                }
                liste.Add(new WowProzess(Pfad(p.Id), start));
            }
        }
        return liste;
    }

    internal static unsafe string? Pfad(int prozess)
    {
        var handle = OpenProcess(ProcessQueryLimitedInformation, false, prozess);
        if (handle == 0) return null;
        try
        {
            var puffer = stackalloc char[1024];
            uint laenge = 1024;
            return QueryFullProcessImageNameW(handle, 0, puffer, ref laenge) ? new string(puffer, 0, (int)laenge) : null;
        }
        finally
        {
            _ = CloseHandle(handle);
        }
    }

    public string? Installationspfad()
    {
        try
        {
            using var basis = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry32);
            using var schluessel = basis.OpenSubKey(@"SOFTWARE\Blizzard Entertainment\World of Warcraft");
            return schluessel?.GetValue("InstallPath") as string;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or System.Security.SecurityException)
        {
            return null;
        }
    }

    public IReadOnlyList<string> Festplatten() =>
        DriveInfo.GetDrives().Where(d => d.DriveType == DriveType.Fixed && d.IsReady).Select(d => d.RootDirectory.FullName).ToList();

    [LibraryImport("kernel32.dll")]
    private static partial nint OpenProcess(uint rechte, [MarshalAs(UnmanagedType.Bool)] bool erben, int prozess);

    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static unsafe partial bool QueryFullProcessImageNameW(nint prozess, uint flags, char* name, ref uint laenge);

    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool CloseHandle(nint handle);
}

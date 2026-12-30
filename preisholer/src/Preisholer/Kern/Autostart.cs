// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Microsoft.Win32;

namespace Preisholer.Kern;

/// <summary>Der Zweig "Run" des angemeldeten Benutzers. Tests setzen eine nachgestellte Fassung ein.</summary>
public interface IRunSchluessel
{
    string? Lesen(string name);
    void Setzen(string name, string wert);
    void Entfernen(string name);
}

/// <summary>"Mit Windows starten": nur der Nutzer schaltet das.</summary>
public sealed class Autostart(IRunSchluessel run, string programm)
{
    public const string Name = "SoftGuider Preisholer";

    private readonly string _befehl = $"\"{programm}\" --still";
    private readonly string _programm = programm;

    /// <summary>Nur wahr, wenn genau dieses Programm startet: Nach dem Verschieben des Ordners steht der Schalter wieder auf aus.</summary>
    public bool Aktiv => string.Equals(run.Lesen(Name), _befehl, StringComparison.OrdinalIgnoreCase);

    public void Schalten(bool an)
    {
        if (an) run.Setzen(Name, _befehl);
        else run.Entfernen(Name);
    }

    /// <summary>
    /// Ist "Mit Windows starten" an und zeigt auf eine andere Datei, die fehlt oder älter ist, zeigt es danach auf
    /// dieses Programm. Aus <paramref name="tempordner"/> gestartet (aus der ZIP heraus) bleibt alles: Diese Datei ist
    /// morgen weg.
    /// </summary>
    /// <param name="fassung">Fassung einer Datei; null, wenn es sie nicht gibt.</param>
    public void Nachfuehren(Version eigene, Func<string, Version?> fassung, string tempordner)
    {
        ArgumentNullException.ThrowIfNull(eigene);
        ArgumentNullException.ThrowIfNull(fassung);
        ArgumentNullException.ThrowIfNull(tempordner);
        if (Ziel(run.Lesen(Name)) is not { } ziel || ziel.Equals(_programm, StringComparison.OrdinalIgnoreCase)) return;
        if (LiegtUnter(_programm, tempordner)) return;
        if (fassung(ziel) is { } andere && andere >= eigene) return;
        Schalten(true);
    }

    /// <summary>
    /// Die Fassung für <see cref="Nachfuehren"/>. Was sich nicht lesen lässt, gilt als neuer und bleibt.
    /// </summary>
    public static Version? Fassung(string pfad) =>
        File.Exists(pfad) ? Abloesung.Dateifassung(pfad) ?? new Version(int.MaxValue, 0) : null;

    /// <summary>
    /// Der Programmpfad aus einem Eintrag der Form "Pfad" mit Schaltern; null, wenn er nicht so aussieht.
    /// </summary>
    private static string? Ziel(string? befehl)
    {
        if (befehl is null || !befehl.StartsWith('"')) return null;
        var ende = befehl.IndexOf('"', 1);
        return ende > 1 && Path.IsPathFullyQualified(befehl[1..ende]) ? befehl[1..ende] : null;
    }

    private static bool LiegtUnter(string datei, string ordner)
    {
        var anfang = Path.TrimEndingDirectorySeparator(Path.GetFullPath(ordner)) + Path.DirectorySeparatorChar;
        return Path.GetFullPath(datei).StartsWith(anfang, StringComparison.OrdinalIgnoreCase);
    }
}

public sealed class RunSchluessel : IRunSchluessel
{
    private const string Pfad = @"Software\Microsoft\Windows\CurrentVersion\Run";

    public string? Lesen(string name)
    {
        using var k = Registry.CurrentUser.OpenSubKey(Pfad);
        return k?.GetValue(name) as string;
    }

    public void Setzen(string name, string wert)
    {
        using var k = Registry.CurrentUser.CreateSubKey(Pfad);
        k.SetValue(name, wert, RegistryValueKind.String);
    }

    public void Entfernen(string name)
    {
        using var k = Registry.CurrentUser.OpenSubKey(Pfad, writable: true);
        k?.DeleteValue(name, throwOnMissingValue: false);
    }
}

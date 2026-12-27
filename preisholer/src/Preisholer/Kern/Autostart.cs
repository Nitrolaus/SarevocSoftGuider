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

    /// <summary>Nur wahr, wenn genau dieses Programm startet: Nach dem Verschieben des Ordners steht der Schalter wieder auf aus.</summary>
    public bool Aktiv => string.Equals(run.Lesen(Name), _befehl, StringComparison.OrdinalIgnoreCase);

    public void Schalten(bool an)
    {
        if (an) run.Setzen(Name, _befehl);
        else run.Entfernen(Name);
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

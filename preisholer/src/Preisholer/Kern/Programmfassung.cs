// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
namespace Preisholer.Kern;

/// <summary>Die Fassung dieses Programms, drei Stellen: im Fenster, in der Preisdatei und beim Ablösen.</summary>
public static class Programmfassung
{
    public static Version Nummer { get; } = DreiStellen(typeof(Programmfassung).Assembly.GetName().Version!);

    public static string Text => Nummer.ToString();

    private static Version DreiStellen(Version v) => new(v.Major, v.Minor, v.Build);
}

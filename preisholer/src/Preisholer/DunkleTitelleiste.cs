// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using Glasdesign;

namespace Preisholer;

/// <summary>
/// Titelleiste, Fensterrand und Titeltext im Ton des Fensters statt in Windows-Weiß.
/// Farben aus der Farbstellung Standard: Leiste im Grund, Text wie Glas.Text, Rand eine
/// Spur heller als der Grund. Windows 10 kennt nur den dunklen Modus, nicht die eigenen Farben; schlägt ein Aufruf fehl,
/// bleibt es dort eben beim Systemton.
/// </summary>
internal static class DunkleTitelleiste
{
    private const int DunklerModus = 20;
    private const int Randfarbe = 34;
    private const int Leistenfarbe = 35;
    private const int Textfarbe = 36;

    [DllImport("dwmapi.dll")]
    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    private static extern int DwmSetWindowAttribute(IntPtr fenster, int attribut, ref int wert, int groesse);

    /// <summary>Ab OnSourceInitialized aufrufen; vorher gibt es kein Fensterhandle.</summary>
    public static void Anwenden(Window fenster)
    {
        var handle = new WindowInteropHelper(fenster).Handle;
        if (handle == IntPtr.Zero) return;
        var farben = Thema.Laden("Standard");
        var grund = (Color)farben[Schluessel.GrundFarbe];
        var text = ((SolidColorBrush)farben[Schluessel.Text]).Color;
        var rand = Color.FromRgb(Heller(grund.R), Heller(grund.G), Heller(grund.B));
        Setzen(handle, DunklerModus, 1);
        Setzen(handle, Leistenfarbe, Farbwert(grund));
        Setzen(handle, Randfarbe, Farbwert(rand));
        Setzen(handle, Textfarbe, Farbwert(text));
    }

    private static void Setzen(IntPtr handle, int attribut, int wert) => _ = DwmSetWindowAttribute(handle, attribut, ref wert, sizeof(int));

    private static byte Heller(byte b) => (byte)Math.Min(255, b + 0x16);

    // COLORREF ist 0x00BBGGRR.
    private static int Farbwert(Color c) => c.R | (c.G << 8) | (c.B << 16);
}

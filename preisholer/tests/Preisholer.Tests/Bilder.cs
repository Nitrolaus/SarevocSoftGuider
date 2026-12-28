// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Preisholer.Kern;

namespace Preisholer.Tests;

/// <summary>Rendert die Ansicht in sieben Zuständen als PNG, mit 192 dpi, ohne Fenster und ohne Application.</summary>
internal static class Bilder
{
    public static int Rendern(string ordner)
    {
        Directory.CreateDirectory(ordner);
        var jetzt = new DateTimeOffset(2026, 12, 28, 23, 32, 0, TimeSpan.Zero);
        var liste = new Listenstand(jetzt.AddMinutes(-32).ToUnixTimeSeconds(), 7642, Haus.Vorgabe);
        var frisch = new Lage(true, true, false, false, true, Stoerung.Keine, jetzt.AddMinutes(50), jetzt.AddMinutes(50), liste, Haus.Vorgabe, jetzt.AddMinutes(-10));
        const string wow = @"C:\Program Files (x86)\World of Warcraft\_forever_";

        (string Name, Lage Lage, bool Offen, int Stunden)[] zustaende =
        [
            ("frisch", frisch, false, 1),
            ("wow-zu", frisch with { WowLaeuft = false, NeuePreise = false, NaechsteAb = null, VonSelbstAb = null }, false, 1),
            ("erstes-mal", frisch with { NeustartAussteht = true }, false, 1),
            ("kein-netz", frisch with { NeuePreise = false, Stoerung = Stoerung.KeinNetz, Liste = null, NaechsteAb = jetzt.AddMinutes(5), VonSelbstAb = jetzt.AddMinutes(5) }, false, 1),
            ("erweitert-offen", frisch with { NeuePreise = false }, true, 1),
            ("nichts-neues", frisch with { NeuePreise = false, NichtsNeues = true, NaechsteAb = jetzt.AddMinutes(5), VonSelbstAb = jetzt.AddMinutes(5) }, false, 1),
            ("nur-beim-start", frisch with { VonSelbstAb = null }, false, 0),
        ];
        foreach (var (name, lage, offen, stunden) in zustaende)
        {
            var ansicht = new Ansicht { ErweitertOffen = offen };
            var anzeige = Anzeige.Aus(lage, jetzt, TimeZoneInfo.Utc);
            ansicht.Zeigen(new Ansichtsdaten(anzeige, Haus.Vorgabe, new HausWahl(), wow, Autostart: name == "frisch", stunden));
            Speichern(ansicht, Path.Combine(ordner, name + ".png"));
            Console.WriteLine(name + ".png");
        }
        return 0;
    }

    private static void Speichern(FrameworkElement element, string datei)
    {
        // WPF reicht eine Skalierung nur weiter, wenn sie sich ändert: erst 1, dann 2.
        VisualTreeHelper.SetRootDpi(element, new DpiScale(1, 1));
        VisualTreeHelper.SetRootDpi(element, new DpiScale(2, 2));
        element.Measure(new Size(560, double.PositiveInfinity));
        element.Arrange(new Rect(element.DesiredSize));
        element.UpdateLayout();
        var bild = new RenderTargetBitmap((int)Math.Ceiling(element.ActualWidth * 2), (int)Math.Ceiling(element.ActualHeight * 2), 192, 192, PixelFormats.Pbgra32);
        bild.Render(element);
        var png = new PngBitmapEncoder();
        png.Frames.Add(BitmapFrame.Create(bild));
        using var strom = File.Create(datei);
        png.Save(strom);
    }
}

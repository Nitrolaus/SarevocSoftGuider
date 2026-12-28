// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Windows;
using System.Windows.Automation.Peers;
using System.Windows.Automation.Provider;
using System.Windows.Controls.Primitives;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class AnsichtTests
{
    static void Zeigen(Ansicht ansicht, bool autostart)
    {
        var lage = new Lage(true, true, false, false, false, Stoerung.Keine, null, null, Haus.Vorgabe);
        ansicht.Zeigen(new Ansichtsdaten(Anzeige.Aus(lage, Helfer.Jetzt, TimeZoneInfo.Utc), Haus.Vorgabe, new HausWahl(), null, autostart));
    }

    /// <summary>Wie eine Bedienungshilfe, etwa die Sprachausgabe: schaltet um, ohne dass ein Klick kommt.</summary>
    static void Umschalten(Ansicht ansicht, string name) =>
        ((IToggleProvider)UIElementAutomationPeer.CreatePeerForElement((ToggleButton)ansicht.FindName(name)).GetPattern(PatternInterface.Toggle)).Toggle();

    [Test]
    static void Erweitert_klappt_auch_ohne_Klick_auf()
    {
        var ansicht = new Ansicht();
        Zeigen(ansicht, autostart: false);
        var feld = (FrameworkElement)ansicht.FindName("Feineinstellung");
        Pruefe.Gleich(Visibility.Collapsed, feld.Visibility, "am Anfang zu");
        Umschalten(ansicht, "Erweitert");
        Pruefe.Gleich(Visibility.Visible, feld.Visibility, "auf");
        Umschalten(ansicht, "Erweitert");
        Pruefe.Gleich(Visibility.Collapsed, feld.Visibility, "wieder zu");
        ansicht.ErweitertOffen = true;
        Pruefe.Gleich(Visibility.Visible, feld.Visibility, "vom Programm geöffnet");
    }

    [Test]
    static void Mit_Windows_starten_meldet_nur_den_Nutzer()
    {
        var ansicht = new Ansicht();
        var gemeldet = new List<bool>();
        ansicht.AutostartGeschaltet += gemeldet.Add;
        Zeigen(ansicht, autostart: true);
        Zeigen(ansicht, autostart: false);
        Pruefe.Gleich(0, gemeldet.Count, "Anzeigen schaltet nichts");
        Umschalten(ansicht, "MitWindows");
        Umschalten(ansicht, "MitWindows");
        Pruefe.Gleich("True, False", string.Join(", ", gemeldet), "je Umschaltung eine Meldung");
    }
}

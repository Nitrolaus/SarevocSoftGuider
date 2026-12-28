// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using Glasdesign;
using Preisholer.Kern;

namespace Preisholer;

/// <summary>Was das Fenster außer den Texten zeigt.</summary>
public sealed record Ansichtsdaten(Anzeige Anzeige, Haus Erkannt, HausWahl Wahl, string? Ordner, bool Autostart, int Stunden);

/// <summary>Der ganze Fensterinhalt. Er rechnet nichts und zeichnet auch ohne Application und Fenster.</summary>
public partial class Ansicht : UserControl
{
    public const string Internetseite = "https://umbralmarket.com/forever";

    private bool _fuellt;

    public Ansicht()
    {
        InitializeComponent();
        var fassung = typeof(Ansicht).Assembly.GetName().Version!;
        Fassung.Text = $"Version {fassung.Major}.{fassung.Minor}.{fassung.Build}";
        Nachschauen.ItemsSource = Takt.Stufen.Select(s => s.Name).ToList();
    }

    public event Action? JetztHolen;
    public event Action? Beenden;
    public event Action? OrdnerAendern;
    public event Action<bool>? AutostartGeschaltet;
    public event Action<HausWahl>? WahlGeaendert;
    public event Action<int>? StundenGeaendert;

    public bool ErweitertOffen
    {
        get => Erweitert.IsChecked == true;
        set => Erweitert.IsChecked = value;
    }

    public void Zeigen(Ansichtsdaten daten)
    {
        ArgumentNullException.ThrowIfNull(daten);
        var a = daten.Anzeige;
        Ueberschrift.Text = a.Ueberschrift;
        Unterzeile.Text = a.Unterzeile;
        // Bei neuen Preisen beginnt die Uhrzeit auf eigener Zeile, statt mitten im Satz umzubrechen.
        Zustand.Text = a.Zustand.Replace("Einloggen. Nächste", "Einloggen.\nNächste", StringComparison.Ordinal);
        Punkt.Fill = (Brush)FindResource(a.Punkt switch
        {
            Ampel.Gruen => "Glas.Status.Erfolg",
            Ampel.Gelb => "Glas.Status.Warnung",
            _ => "Glas.Status.Gefahr",
        });
        Holen.IsEnabled = a.KnopfAktiv;
        Hinweis.Text = a.Knopfhinweis;
        Ordner.Text = daten.Ordner ?? "Noch nicht gefunden";
        _fuellt = true;
        MitWindows.IsChecked = daten.Autostart;
        // Eine offene Liste bleibt, wie der Nutzer sie gerade sieht.
        if (!Nachschauen.IsDropDownOpen)
            for (var i = 0; i < Takt.Stufen.Count; i++)
                if (Takt.Stufen[i].Stunden == daten.Stunden) Nachschauen.SelectedIndex = i;
        Fuellen(Region, Haus.Regionen, daten.Erkannt.Region, daten.Wahl.Region);
        Fuellen(Art, Haus.Saetze, daten.Erkannt.Satz, daten.Wahl.Satz);
        Fuellen(Fraktion, Haus.Fraktionen, daten.Erkannt.Fraktion, daten.Wahl.Fraktion);
        _fuellt = false;
    }

    /// <summary>Erster Eintrag "Automatisch (erkannter Wert)", dann die festen Werte.</summary>
    private static void Fuellen(ComboBox liste, IReadOnlyList<(string Wert, string Name)> werte, string erkannt, string? fest)
    {
        // Eine offene Liste nicht unter dem Mauszeiger neu aufbauen.
        if (liste.IsDropDownOpen) return;
        var eintraege = werte.Select(w => w.Name).Prepend($"Automatisch ({Haus.NameVon(werte, erkannt)})").ToList();
        if (liste.ItemsSource is not List<string> alt || !alt.SequenceEqual(eintraege)) liste.ItemsSource = eintraege;
        var wahl = 0;
        for (var i = 0; i < werte.Count; i++)
            if (werte[i].Wert == fest) wahl = i + 1;
        liste.SelectedIndex = wahl;
    }

    private static string? Gewaehlt(ComboBox liste, IReadOnlyList<(string Wert, string Name)> werte) =>
        liste.SelectedIndex > 0 ? werte[liste.SelectedIndex - 1].Wert : null;

    private void WahlVeraendert(object sender, SelectionChangedEventArgs e)
    {
        if (_fuellt || Region.SelectedIndex < 0 || Art.SelectedIndex < 0 || Fraktion.SelectedIndex < 0) return;
        WahlGeaendert?.Invoke(new HausWahl(Gewaehlt(Region, Haus.Regionen), Gewaehlt(Art, Haus.Saetze), Gewaehlt(Fraktion, Haus.Fraktionen)));
    }

    private void StundenGewaehlt(object sender, SelectionChangedEventArgs e)
    {
        if (!_fuellt && Nachschauen.SelectedIndex >= 0) StundenGeaendert?.Invoke(Takt.Stufen[Nachschauen.SelectedIndex].Stunden);
    }

    private void HolenGeklickt(object sender, RoutedEventArgs e) => JetztHolen?.Invoke();

    private void BeendenGeklickt(object sender, RoutedEventArgs e) => Beenden?.Invoke();

    private void AendernGeklickt(object sender, RoutedEventArgs e) => OrdnerAendern?.Invoke();

    // Checked und Unchecked statt Click: Bedienungshilfen schalten um, ohne zu klicken.
    private void MitWindowsGeschaltet(object sender, RoutedEventArgs e)
    {
        if (!_fuellt) AutostartGeschaltet?.Invoke(MitWindows.IsChecked == true);
    }

    private void ErweitertGeschaltet(object sender, RoutedEventArgs e) =>
        Feineinstellung.Visibility = ErweitertOffen ? Visibility.Visible : Visibility.Collapsed;

    private void LinkGeklickt(object sender, RoutedEventArgs e)
    {
        try
        {
            using var _ = Process.Start(new ProcessStartInfo(Internetseite) { UseShellExecute = true });
        }
        catch (System.ComponentModel.Win32Exception)
        {
            // Ohne Browser passiert eben nichts.
        }
    }
}

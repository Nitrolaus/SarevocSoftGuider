// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.ComponentModel;
using System.Windows;

namespace Preisholer;

/// <summary>Das Fenster; Schließen versteckt es nur, das Symbol neben der Uhr bleibt.</summary>
public partial class Hauptfenster : Window
{
    public Hauptfenster()
    {
        InitializeComponent();
    }

    public Ansicht Ansicht => Inhalt;

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        DunkleTitelleiste.Anwenden(this);
    }

    protected override void OnClosing(CancelEventArgs e)
    {
        ArgumentNullException.ThrowIfNull(e);
        base.OnClosing(e);
        e.Cancel = true;
        Hide();
    }
}

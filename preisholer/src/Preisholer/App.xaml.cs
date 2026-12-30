// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.IO;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Threading;
using Microsoft.Win32;
using Preisholer.Kern;

namespace Preisholer;

/// <summary>
/// Zusammensetzung: Einzelinstanz, Takt, Symbol neben der Uhr, Fenster. Schalter <c>--still</c>: ohne Fenster starten.
/// </summary>
public sealed partial class App : Application, IDisposable
{
    /// <summary>Name der Programmdatei und der benannten Objekte, über die sich zwei Starts verständigen.</summary>
    private const string Programmname = "SoftGuider-Preisholer";
    private static readonly TimeSpan Abloesefrist = TimeSpan.FromSeconds(10);

    private Einzelinstanz? _instanz;
    private Abruf? _abruf;
    private Dienst? _dienst;
    private Autostart? _autostart;
    private Ablagesymbol? _symbol;
    private Hauptfenster? _fenster;
    private DispatcherTimer? _takt;

    protected override void OnStartup(StartupEventArgs e)
    {
        ArgumentNullException.ThrowIfNull(e);
        base.OnStartup(e);
        if (!AlsErsterAntreten())
        {
            Shutdown();
            return;
        }

        _abruf = new Abruf();
        _dienst = new Dienst(Einstellungen.Standardpfad, new Rechner(), _abruf, () => DateTimeOffset.Now);
        _autostart = new Autostart(new RunSchluessel(), Environment.ProcessPath!);
        AutostartNachfuehren();
        SymbolAnlegen();
        RufeHoeren();
        TaktStarten();

        if (!e.Args.Contains("--still", StringComparer.OrdinalIgnoreCase)) FensterZeigen();
        Takten(vonHand: false);
    }

    /// <summary>
    /// Wahr, wenn dieses Programm jetzt das einzige ist, notfalls nach dem Ablösen einer älteren Fassung. Sonst zeigt
    /// die laufende ihr Fenster, oder der Nutzer hat das Ablösen abgebrochen.
    /// </summary>
    private bool AlsErsterAntreten()
    {
        _instanz = new Einzelinstanz(Programmname);
        if (_instanz.Antreten()) return true;

        if (Abloesung.Aeltere(Programmname, Programmfassung.Nummer) is not { } aeltere)
        {
            // Der erste darf sein Fenster nach vorn holen, weil der Nutzer gerade uns gestartet hat.
            _ = AllowSetForegroundWindow(-1);
            _instanz.ZeigenLassen();
            return false;
        }
        if (aeltere >= Abloesung.HoertAufBeenden && _instanz.BeendenLassen(Abloesefrist)) return true;
        return VonHandBeenden(aeltere);
    }

    /// <summary>Fragt, bis die ältere Fassung weg ist oder der Nutzer abbricht.</summary>
    private bool VonHandBeenden(Version aeltere)
    {
        while (MessageBox.Show(Kern.Anzeige.AeltereLaeuft(aeltere), Kern.Anzeige.Programm, MessageBoxButton.OKCancel,
            MessageBoxImage.Information) == MessageBoxResult.OK)
        {
            if (_instanz!.Antreten()) return true;
        }
        return false;
    }

    private void AutostartNachfuehren()
    {
        try
        {
            _autostart!.Nachfuehren(Programmfassung.Nummer, Autostart.Fassung, Path.GetTempPath());
        }
        catch (Exception e) when (e is UnauthorizedAccessException or System.Security.SecurityException or System.IO.IOException)
        {
            // Dann bleibt der Eintrag, wie er ist; der Schalter im Fenster zeigt den wirklichen Stand.
        }
    }

    private void SymbolAnlegen()
    {
        _symbol = new Ablagesymbol();
        _symbol.Linksklick += FensterZeigen;
        _symbol.Oeffnen += FensterZeigen;
        _symbol.JetztHolen += () => Takten(vonHand: true);
        _symbol.Beenden += Shutdown;
        _symbol.HolenErlaubt = () => Anzeige().KnopfAktiv;
        _symbol.Anmelden(Anzeige().Symboltext);
        _dienst!.Geaendert += Aktualisieren;
    }

    private void RufeHoeren() =>
        _instanz!.Hoeren(() => Dispatcher.InvokeAsync(FensterZeigen), () => Dispatcher.InvokeAsync(Shutdown));

    private void TaktStarten()
    {
        _takt = new DispatcherTimer { Interval = Takt.Nachsehen };
        _takt.Tick += (_, _) => Takten(vonHand: false);
        _takt.Start();
    }

    protected override void OnExit(ExitEventArgs e)
    {
        Dispose();
        base.OnExit(e);
    }

    public void Dispose()
    {
        _takt?.Stop();
        _symbol?.Dispose();
        _abruf?.Dispose();
        _instanz?.Dispose();
    }

    private Anzeige Anzeige() => Kern.Anzeige.Aus(_dienst!.Lage, DateTimeOffset.Now, TimeZoneInfo.Local);

    private async void Takten(bool vonHand)
    {
        try
        {
            await _dienst!.TaktAsync(vonHand);
        }
#pragma warning disable CA1031 // Ein unerwarteter Fehler in einem Schritt darf das Programm nicht beenden; der nächste Takt kommt.
        catch (Exception)
#pragma warning restore CA1031
        {
            // Kein Protokoll: Meldungen könnten den Kontonamen aus Pfaden enthalten.
        }
    }

    private void Aktualisieren()
    {
        var anzeige = Anzeige();
        _symbol?.TooltipSetzen(anzeige.Symboltext);
        if (_fenster is { IsVisible: true }) Fuellen(anzeige);
    }

    private void Fuellen(Anzeige anzeige) =>
        _fenster!.Ansicht.Zeigen(new Ansichtsdaten(anzeige, _dienst!.Erkannt, _dienst.Wahl, _dienst.Ordner, _autostart!.Aktiv, _dienst.Einstellungen.Stunden));

    private void FensterZeigen()
    {
        if (_fenster is null)
        {
            _fenster = new Hauptfenster();
            var ansicht = _fenster.Ansicht;
            ansicht.JetztHolen += () => Takten(vonHand: true);
            ansicht.Beenden += Shutdown;
            ansicht.WahlGeaendert += wahl => _dienst!.Waehlen(wahl);
            ansicht.StundenGeaendert += stunden => _dienst!.StundenWaehlen(stunden);
            ansicht.AutostartGeschaltet += AutostartSchalten;
            ansicht.OrdnerAendern += OrdnerAendern;
        }
        Fuellen(Anzeige());
        _fenster.Show();
        if (_fenster.WindowState == WindowState.Minimized) _fenster.WindowState = WindowState.Normal;
        _fenster.Activate();
    }

    private void AutostartSchalten(bool an)
    {
        try
        {
            _autostart!.Schalten(an);
        }
        catch (Exception e) when (e is UnauthorizedAccessException or System.Security.SecurityException or System.IO.IOException)
        {
            // Der Schalter springt zurück auf den wirklichen Stand.
        }
        Fuellen(Anzeige());
    }

    private void OrdnerAendern()
    {
        var dialog = new OpenFolderDialog { Title = "Wähle deinen WoW-Ordner" };
        if (dialog.ShowDialog(_fenster) != true) return;
        if (_dienst!.OrdnerWaehlen(dialog.FolderName)) Takten(vonHand: false);
        else
            MessageBox.Show(_fenster!, "Dort liegt kein SoftGuider. Wähle den Ordner, in dem World of Warcraft installiert ist.",
                Kern.Anzeige.Programm, MessageBoxButton.OK, MessageBoxImage.Information);
    }

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool AllowSetForegroundWindow(int prozess);
}

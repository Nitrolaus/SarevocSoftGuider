// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;

namespace Preisholer.Kern;

/// <summary>
/// Sorgt dafür, dass nur einer läuft, und überbringt der laufenden Fassung zwei Rufe: Zeig dich, und beende dich. Alles
/// über benannte Objekte der Windows-Anmeldung. <see cref="Antreten"/> und <see cref="Hoeren"/> gehören auf denselben
/// Faden.
/// </summary>
public sealed class Einzelinstanz(string name) : IDisposable
{
    private static readonly TimeSpan Pause = TimeSpan.FromMilliseconds(100);

    private readonly string _mutexname = $@"Local\{name}-Laeuft";
    private readonly EventWaitHandle _zeigen = new(false, EventResetMode.AutoReset, $@"Local\{name}-Zeigen");
    private readonly EventWaitHandle _beenden = new(false, EventResetMode.AutoReset, $@"Local\{name}-Beenden");
    private readonly List<RegisteredWaitHandle> _warten = [];
    private Mutex? _mutex;

    /// <summary>Wahr, wenn dieses Programm jetzt das einzige ist.</summary>
    public bool Antreten()
    {
        if (_mutex is not null) return true;
        var mutex = new Mutex(false, _mutexname, out var erster);
        // Ein behaltener Griff hielte den Mutex am Leben, und er wäre nie frei.
        if (erster) _mutex = mutex;
        else mutex.Dispose();
        return erster;
    }

    /// <summary>Die laufende holt ihr Fenster nach vorn.</summary>
    public void ZeigenLassen() => _zeigen.Set();

    /// <summary>
    /// Bittet die laufende, sich zu beenden. Wahr, sobald dieses Programm antreten konnte, falsch nach der Frist.
    /// </summary>
    public bool BeendenLassen(TimeSpan frist)
    {
        _beenden.Set();
        var uhr = Stopwatch.StartNew();
        while (!Antreten())
        {
            if (uhr.Elapsed >= frist) return false;
            Thread.Sleep(Pause);
        }
        return true;
    }

    /// <summary>Ab jetzt auf beide Rufe hören. Sie kommen auf einem Faden des Threadpools an.</summary>
    public void Hoeren(Action zeigen, Action beenden)
    {
        ArgumentNullException.ThrowIfNull(zeigen);
        ArgumentNullException.ThrowIfNull(beenden);
        // Ein Ruf, den eine alte Fassung nicht gehört hat, darf nicht diese treffen.
        _beenden.Reset();
        Anmelden(_zeigen, zeigen);
        Anmelden(_beenden, beenden);
    }

    private void Anmelden(EventWaitHandle ruf, Action antwort) =>
        _warten.Add(ThreadPool.RegisterWaitForSingleObject(
            ruf, (_, _) => antwort(), null, Timeout.Infinite, executeOnlyOnce: false));

    public void Dispose()
    {
        foreach (var warten in _warten) warten.Unregister(null);
        _warten.Clear();
        _zeigen.Dispose();
        _beenden.Dispose();
        _mutex?.Dispose();
        _mutex = null;
    }
}

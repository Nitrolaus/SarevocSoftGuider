// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;
using Preisholer.Kern;

namespace Preisholer.Tests;

/// <summary>
/// Zwei Starts im selben Prozess, immer unter einem zufälligen Namen: Ein laufender Preisholer merkt davon nichts.
/// </summary>
internal static class EinzelinstanzTests
{
    static readonly TimeSpan Geduld = TimeSpan.FromSeconds(5);

    static string Name() => "Preisholer-Test-" + Guid.NewGuid().ToString("N");

    static void Nichts() { }

    [Test]
    static void Nur_einer_tritt_an_und_nach_ihm_der_Naechste()
    {
        var name = Name();
        using var erste = new Einzelinstanz(name);
        using var zweite = new Einzelinstanz(name);
        Pruefe.Wahr(erste.Antreten(), "der Erste");
        Pruefe.Wahr(erste.Antreten(), "er bleibt es");
        Pruefe.Wahr(!zweite.Antreten(), "nicht der Zweite");
        erste.Dispose();
        Pruefe.Wahr(zweite.Antreten(), "nach dem Ende des Ersten");
    }

    [Test]
    static void Ein_vergeblicher_Versuch_haelt_den_Mutex_nicht_fest()
    {
        var name = Name();
        using var erste = new Einzelinstanz(name);
        using var zweite = new Einzelinstanz(name);
        using var dritte = new Einzelinstanz(name);
        Pruefe.Wahr(erste.Antreten(), "der Erste");
        Pruefe.Wahr(!zweite.Antreten(), "vergeblich");
        erste.Dispose();
        Pruefe.Wahr(dritte.Antreten(), "frei, obwohl der Zweite noch da ist");
    }

    [Test]
    static void Zeigen_kommt_an_auch_zweimal_und_nach_dem_Ende_nicht_mehr()
    {
        var name = Name();
        using var angekommen = new AutoResetEvent(false);
        using var erste = new Einzelinstanz(name);
        using var zweite = new Einzelinstanz(name);
        erste.Antreten();
        erste.Hoeren(() => angekommen.Set(), Nichts);
        zweite.ZeigenLassen();
        Pruefe.Wahr(angekommen.WaitOne(Geduld), "erstes Mal");
        zweite.ZeigenLassen();
        Pruefe.Wahr(angekommen.WaitOne(Geduld), "zweites Mal");
        erste.Dispose();
        zweite.ZeigenLassen();
        Pruefe.Wahr(!angekommen.WaitOne(TimeSpan.FromMilliseconds(300)), "abgemeldet");
    }

    [Test]
    static void Beenden_gelingt_wenn_der_Erste_auf_den_Ruf_aufhoert()
    {
        var name = Name();
        var gezeigt = false;
        using var erste = new Einzelinstanz(name);
        using var zweite = new Einzelinstanz(name);
        using var dritte = new Einzelinstanz(name);
        erste.Antreten();
        erste.Hoeren(() => gezeigt = true, erste.Dispose);
        Pruefe.Wahr(zweite.BeendenLassen(Geduld), "abgelöst");
        Pruefe.Wahr(!dritte.Antreten(), "jetzt ist der Zweite der Eine");
        Pruefe.Wahr(!gezeigt, "der andere Ruf kam nicht");
    }

    [Test]
    static void Beenden_liefert_falsch_innerhalb_der_Frist()
    {
        var name = Name();
        using var erste = new Einzelinstanz(name);
        using var zweite = new Einzelinstanz(name);
        erste.Antreten();
        var uhr = Stopwatch.StartNew();
        Pruefe.Wahr(!zweite.BeendenLassen(TimeSpan.FromMilliseconds(500)), "er hört nicht");
        Pruefe.Wahr(uhr.Elapsed >= TimeSpan.FromMilliseconds(500), "die Frist wird abgewartet");
        Pruefe.Wahr(uhr.Elapsed < TimeSpan.FromSeconds(3), "nicht länger, brauchte " + uhr.Elapsed);
    }

    [Test]
    static void Ein_ungehoerter_Ruf_beendet_die_Neue_nicht()
    {
        var name = Name();
        using var gerufen = new AutoResetEvent(false);
        using var alte = new Einzelinstanz(name);
        using var neue = new Einzelinstanz(name);
        using var spaetere = new Einzelinstanz(name);
        alte.Antreten();
        Pruefe.Wahr(!neue.BeendenLassen(TimeSpan.FromMilliseconds(200)), "die alte hört nicht");
        alte.Dispose();
        Pruefe.Wahr(neue.Antreten(), "von Hand beendet");
        neue.Hoeren(Nichts, () => gerufen.Set());
        Pruefe.Wahr(!gerufen.WaitOne(TimeSpan.FromMilliseconds(500)), "der alte Ruf ist verfallen");
        spaetere.BeendenLassen(TimeSpan.FromMilliseconds(200));
        Pruefe.Wahr(gerufen.WaitOne(Geduld), "ein neuer Ruf kommt an");
    }
}

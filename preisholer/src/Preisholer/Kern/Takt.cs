// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
namespace Preisholer.Kern;

/// <summary>Zeitpunkt der letzten Anfrage für ein Haus und ab wann wieder gefragt werden darf.</summary>
public sealed record Anfrage(DateTimeOffset Zeit, DateTimeOffset Wieder);

/// <summary>Reine Rechnung mit übergebener Uhr: höchstens eine Anfrage je Haus in 61 Minuten.</summary>
public static class Takt
{
    public static readonly TimeSpan Abstand = TimeSpan.FromMinutes(61);
    public static readonly TimeSpan OhneNetz = TimeSpan.FromMinutes(5);
    public static readonly TimeSpan Nachsehen = TimeSpan.FromSeconds(10);

    /// <summary>Ab wann wieder gefragt werden darf; null, wenn sofort.</summary>
    public static DateTimeOffset? NaechsteAb(Anfrage? letzte, DateTimeOffset jetzt)
    {
        // Länger als einen Tag sperrt nichts: Dann ging die Uhr falsch, oder die Datei ist verdreht.
        if (letzte is null || letzte.Wieder > jetzt.AddDays(1) || letzte.Wieder <= jetzt) return null;
        return letzte.Wieder;
    }

    /// <summary>Wird vor der Anfrage vermerkt, damit auch ein Absturz oder Neustart die Stunde nicht verkürzt.</summary>
    public static Anfrage Beginn(DateTimeOffset jetzt) => new(jetzt, jetzt + Abstand);

    /// <summary>Kam gar keine Verbindung zustande, darf es nach fünf Minuten weitergehen.</summary>
    public static Anfrage KeineVerbindung(Anfrage begonnen) => begonnen with { Wieder = begonnen.Zeit + OhneNetz };

    /// <summary>Bei 429 mit Retry-After gilt das Spätere von beidem.</summary>
    public static Anfrage Gebremst(Anfrage begonnen, DateTimeOffset jetzt, TimeSpan retryAfter)
    {
        var bis = jetzt + (retryAfter < TimeSpan.FromDays(1) ? retryAfter : TimeSpan.FromDays(1));
        return bis > begonnen.Wieder ? begonnen with { Wieder = bis } : begonnen;
    }
}

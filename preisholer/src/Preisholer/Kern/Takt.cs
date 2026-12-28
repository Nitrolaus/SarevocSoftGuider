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

    /// <summary>Wie oft beim Spielen von selbst nachgeschaut wird, in Stunden; 0 heißt nur beim Start von WoW.</summary>
    public static readonly IReadOnlyList<(int Stunden, string Name)> Stufen =
    [
        (1, "jede Stunde"),
        (2, "alle 2 Stunden"),
        (3, "alle 3 Stunden"),
        (6, "alle 6 Stunden"),
        (0, "nur beim Start von WoW"),
    ];

    public static int Pruefen(int stunden) => Stufen.Any(s => s.Stunden == stunden) ? stunden : 1;

    /// <summary>
    /// Ab wann beim Spielen von selbst gefragt wird; null heißt erst beim nächsten Start von WoW.
    /// <paramref name="alter"/> ist das Alter der geschriebenen Liste dieses Hauses, gemessen ab dem Beginn ihrer Anfrage.
    /// </summary>
    public static DateTimeOffset? VonSelbstAb(DateTimeOffset? sperre, TimeSpan? alter, TimeSpan gespielt, int stunden, DateTimeOffset jetzt)
    {
        var ab = sperre ?? jetzt;
        // Ohne Liste, oder WoW kam erst eine Stunde nach ihr: Dann zählt nur die Sperre.
        if (alter is not { } a || a >= gespielt + Abstand) return ab;
        if (stunden == 0) return null;
        var voll = jetzt + TimeSpan.FromHours(stunden) - a;
        return voll > ab ? voll : ab;
    }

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

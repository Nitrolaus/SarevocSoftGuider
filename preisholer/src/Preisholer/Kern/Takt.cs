// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
namespace Preisholer.Kern;

/// <summary>Zeitpunkt der letzten Anfrage für ein Haus und ab wann wieder gefragt werden darf.</summary>
public sealed record Anfrage(DateTimeOffset Zeit, DateTimeOffset Wieder);

/// <summary>
/// Reine Rechnung mit übergebener Uhr. Blizzard veröffentlicht jedes Auktionshaus einmal je Stunde. Gefragt wird deshalb einmal je
/// Stand, nämlich erst wieder, wenn der nächste abrufbar ist.
/// </summary>
public static class Takt
{
    /// <summary>Sperre, solange nichts verrät, wann es den nächsten Stand gibt.</summary>
    public static readonly TimeSpan Abstand = TimeSpan.FromMinutes(61);

    /// <summary>Enger folgen zwei Anfragen für ein Haus nie aufeinander, auch wenn der nächste Stand gleich kommt.</summary>
    public static readonly TimeSpan Mindestabstand = TimeSpan.FromMinutes(15);

    /// <summary>
    /// So lange nach seinem Lesen kann der Anbieter noch die vorige Liste ausliefern. Gemessen am 28.12.2026: In seiner Übersicht
    /// stand der neue Stand nach vier Minuten, in den Preislisten nach knapp sieben. Er lässt sie fünf Minuten zwischenspeichern
    /// (max-age=300), bis zu neun sind also möglich.
    /// </summary>
    public static readonly TimeSpan Reserve = TimeSpan.FromMinutes(10);

    public static readonly TimeSpan OhneNetz = TimeSpan.FromMinutes(5);
    public static readonly TimeSpan Nachsehen = TimeSpan.FromSeconds(10);
    /// <summary>
    /// So lange nach dem Schreiben hat der SoftGuider neue Preise übernommen; eine Rückmeldung vom Spiel gibt es nicht.
    /// </summary>
    public static readonly TimeSpan Uebernahme = TimeSpan.FromMinutes(5);

    private static readonly TimeSpan Stunde = TimeSpan.FromHours(1);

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
    /// <paramref name="bisNeu"/>: wie lange es noch dauert, bis es zur geschriebenen Liste dieses Hauses den nächsten Stand gibt;
    /// negativ, wenn er schon so lange abrufbar ist, null ohne Liste.
    /// </summary>
    public static DateTimeOffset? VonSelbstAb(DateTimeOffset? sperre, TimeSpan? bisNeu, TimeSpan gespielt, int stunden, DateTimeOffset jetzt)
    {
        var ab = sperre ?? jetzt;
        // Ohne Liste, oder beim Start von WoW gab es schon einen neueren Stand: Dann zählt nur die Sperre.
        if (bisNeu is not { } b || -b >= gespielt) return ab;
        return Geplant(jetzt + b, stunden) is not { } voll ? null : voll > ab ? voll : ab;
    }

    /// <summary>Jeder wievielte Stand geholt wird, sagt die Stufe; null heißt keiner mehr, solange WoW läuft.</summary>
    public static DateTimeOffset? Geplant(DateTimeOffset naechsterStand, int stunden) =>
        stunden == 0 ? null : naechsterStand + (stunden - 1) * Stunde;

    /// <summary>Ab wann wieder gefragt werden darf; null, wenn sofort.</summary>
    public static DateTimeOffset? NaechsteAb(Anfrage? letzte, DateTimeOffset jetzt)
    {
        // Länger als einen Tag sperrt nichts: Dann ging die Uhr falsch, oder die Datei ist verdreht.
        if (letzte is null || letzte.Wieder > jetzt.AddDays(1) || letzte.Wieder <= jetzt) return null;
        return letzte.Wieder;
    }

    /// <summary>Wird vor der Anfrage vermerkt, damit auch ein Absturz oder Neustart die Stunde nicht verkürzt.</summary>
    public static Anfrage Beginn(DateTimeOffset jetzt) => new(jetzt, jetzt + Abstand);

    /// <summary>
    /// Nach einer brauchbaren Liste: gesperrt, bis der nächste Stand abrufbar ist. <paramref name="gelesen"/> und
    /// <paramref name="antwort"/> gehen nach der Uhr des Anbieters, eine falsche Uhr am PC ändert also nichts.
    /// </summary>
    public static Anfrage Gut(Anfrage begonnen, DateTimeOffset? gelesen, DateTimeOffset antwort)
    {
        // Ohne Angabe oder weiter weg als möglich bleibt es bei der ganzen Sperre. Ebenso, wenn der nächste Stand schon länger
        // überfällig ist: Kommt er nur ein paar Minuten später als sonst, lohnt ein zweiter Blick, aber nicht immer wieder.
        if (gelesen + Stunde + Reserve - antwort is not { } rest || rest <= -Mindestabstand || rest > Stunde + Reserve) return begonnen;
        return begonnen with { Wieder = begonnen.Zeit + (rest > Mindestabstand ? rest : Mindestabstand) };
    }

    /// <summary>Kam gar keine Verbindung zustande, darf es nach fünf Minuten weitergehen.</summary>
    public static Anfrage KeineVerbindung(Anfrage begonnen) => begonnen with { Wieder = begonnen.Zeit + OhneNetz };

    /// <summary>Bei 429 mit Retry-After gilt das Spätere von beidem.</summary>
    public static Anfrage Gebremst(Anfrage begonnen, DateTimeOffset jetzt, TimeSpan retryAfter)
    {
        var bis = jetzt + (retryAfter < TimeSpan.FromDays(1) ? retryAfter : TimeSpan.FromDays(1));
        return bis > begonnen.Wieder ? begonnen with { Wieder = bis } : begonnen;
    }
}

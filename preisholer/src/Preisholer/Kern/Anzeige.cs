// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Globalization;

namespace Preisholer.Kern;

public enum Ampel { Gruen, Gelb, Rot }

public enum Stoerung { Keine, KeinNetz, Server, Schreiben }

/// <summary>Alles, woraus die Sätze im Fenster entstehen.</summary>
/// <param name="Zuletzt">Wann für dieses Haus zuletzt gefragt wurde.</param>
/// <param name="NichtsNeues">Dabei kam derselbe Stand wie beim Mal davor.</param>
public sealed record Lage(
    bool OrdnerDa,
    bool WowLaeuft,
    bool Holt,
    bool NeustartAussteht,
    bool NeuePreise,
    Stoerung Stoerung,
    DateTimeOffset? NaechsteAb,
    DateTimeOffset? VonSelbstAb,
    Listenstand? Liste,
    Haus Haus,
    DateTimeOffset? Zuletzt = null,
    bool NichtsNeues = false,
    Nachschubstand Nachschub = Nachschubstand.Keiner);

/// <summary>Die fertigen Texte des Fensters.</summary>
public sealed record Anzeige(string Ueberschrift, string Unterzeile, string Zustand, Ampel Punkt, bool KnopfAktiv, string Knopfhinweis)
{
    public const string Programm = "SoftGuider Preisholer";

    public string Symboltext => $"{Programm} - {Ueberschrift}";

    /// <summary>Die Bitte, eine ältere Fassung, die auf keinen Ruf hört, von Hand zu beenden.</summary>
    public static string AeltereLaeuft(Version fassung)
    {
        ArgumentNullException.ThrowIfNull(fassung);
        return $"Neben der Uhr läuft noch die ältere Fassung {fassung.ToString(3)}. " +
            "Klicke mit rechts auf ihr Zeichen und wähle \"Beenden\". " +
            "Klicke danach hier auf OK, dann macht die neue weiter.";
    }

    /// <summary>"Preise von heute, 23:00", "von gestern, 23:00", "vom 21.12."; alle Zeiten in <paramref name="zone"/>.</summary>
    public static string Datum(Listenstand? liste, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        if (liste is null) return "Noch keine Preise";
        var k = CultureInfo.InvariantCulture;
        var stand = TimeZoneInfo.ConvertTime(DateTimeOffset.FromUnixTimeSeconds(liste.Ts), zone);
        var heute = TimeZoneInfo.ConvertTime(jetzt, zone).Date;
        if (stand.Date == heute) return "Preise von heute, " + stand.ToString("HH:mm", k);
        if (stand.Date == heute.AddDays(-1)) return "Preise von gestern, " + stand.ToString("HH:mm", k);
        return "Preise vom " + stand.ToString("dd.MM.", k);
    }

    /// <summary>Uhrzeit im Satz ohne führende Null, auf die volle Minute aufgerundet.</summary>
    public static string Uhr(DateTimeOffset zeit, TimeZoneInfo zone)
    {
        var rest = zeit.Ticks % TimeSpan.TicksPerMinute;
        if (rest != 0) zeit = zeit.AddTicks(TimeSpan.TicksPerMinute - rest);
        return TimeZoneInfo.ConvertTime(zeit, zone).ToString("H:mm", CultureInfo.InvariantCulture) + " Uhr";
    }

    /// <summary>Vergangener Zeitpunkt im Satz: "um 20:50 Uhr", "gestern um 23:50 Uhr", "am 21.12.".</summary>
    public static string Vergangen(DateTimeOffset zeit, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        var k = CultureInfo.InvariantCulture;
        var z = TimeZoneInfo.ConvertTime(zeit, zone);
        var heute = TimeZoneInfo.ConvertTime(jetzt, zone).Date;
        var uhr = "um " + z.ToString("H:mm", k) + " Uhr";
        if (z.Date == heute) return uhr;
        return z.Date == heute.AddDays(-1) ? "gestern " + uhr : "am " + z.ToString("dd.MM.", k);
    }

    /// <summary>Tausenderpunkte unabhängig von der Sprache von Windows.</summary>
    public static string Zahl(int zahl) => zahl.ToString("#,##0", CultureInfo.InvariantCulture).Replace(',', '.');

    public static Anzeige Aus(Lage lage, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        ArgumentNullException.ThrowIfNull(lage);
        var unterzeile = lage.Liste is { } l
            ? $"{Zahl(l.Anzahl)} Gegenstände - {l.Haus.Text}"
            : lage.Haus.Text;
        var (satz, punkt) = Zustandssatz(lage, jetzt, zone);
        var aktiv = lage.OrdnerDa && !lage.Holt && lage.NaechsteAb is null;
        var hinweis = lage.OrdnerDa && !lage.Holt && lage.NaechsteAb is not null ? "wieder ab " + Uhr(lage.NaechsteAb.Value, zone) : "";
        return new Anzeige(Datum(lage.Liste, jetzt, zone), unterzeile, satz, punkt, aktiv, hinweis);
    }

    private static (string, Ampel) Zustandssatz(Lage lage, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        var naechste = Uhr(lage.VonSelbstAb ?? jetzt, zone);
        if (lage.Holt) return ("Hole Preise ...", Ampel.Gelb);
        if (!lage.OrdnerDa) return ("Der SoftGuider ist nicht zu finden. Wähle unter Erweitert deinen WoW-Ordner.", Ampel.Rot);
        if (lage.Stoerung == Stoerung.Schreiben)
            return ("Die Preisdatei lässt sich nicht schreiben. Ich versuche es gleich noch einmal.", Ampel.Rot);
        // Ein Fehlversuch zählt, solange gewartet wird oder WoW läuft; danach gilt wieder der normale Satz.
        var aktuell = lage.WowLaeuft || lage.NaechsteAb is not null;
        if (lage.Stoerung == Stoerung.KeinNetz && aktuell) return ($"Kein Netz. Nächster Versuch um {naechste}.", Ampel.Rot);
        if (lage.Stoerung == Stoerung.Server && aktuell)
            return ($"Umbral Market antwortet gerade nicht. Nächster Versuch um {naechste}.", Ampel.Gelb);
        if (!lage.WowLaeuft) return ("WoW ist zu. Sobald es startet, sehe ich nach neuen Preisen.", Ampel.Gelb);
        if (lage.NeustartAussteht) return ("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", Ampel.Gruen);
        var erstens = lage.NeuePreise ? NeuePreiseSatz(lage.Nachschub) : "WoW läuft.";
        return (erstens + "\n" + Nachsehsatz(lage, jetzt, zone), Ampel.Gruen);
    }

    private static string NeuePreiseSatz(Nachschubstand nachschub) => "Neue Preise sind da. " + nachschub switch
    {
        Nachschubstand.Bereit => "Der SoftGuider übernimmt sie gleich von selbst.",
        Nachschubstand.NachNeustart =>
            "Sie gelten nach /reload, ab dem nächsten Start von WoW kommen sie von selbst ins Spiel.",
        _ => "Sie gelten nach /reload oder dem nächsten Einloggen.",
    };

    /// <summary>Wann zuletzt nachgesehen wurde und wann wieder. Die Überschrift nennt ja nur den Stand der Preise, und der ist immer älter.</summary>
    private static string Nachsehsatz(Lage lage, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        var wieder = lage.VonSelbstAb is { } ab ? "um " + Uhr(ab, zone) : "beim Start von WoW";
        if (lage.Zuletzt is not { } zuletzt || zuletzt > jetzt) return $"Nachgesehen wird {wieder}.";
        var wann = Vergangen(zuletzt, jetzt, zone);
        return (lage.NichtsNeues && !lage.NeuePreise ? $"{char.ToUpperInvariant(wann[0])}{wann[1..]} gab es noch nichts Neues." : $"Zuletzt nachgesehen {wann}.")
            + $" Nächstes Mal {wieder}.";
    }
}

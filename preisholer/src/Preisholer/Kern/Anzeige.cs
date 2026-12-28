// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Globalization;

namespace Preisholer.Kern;

public enum Ampel { Gruen, Gelb, Rot }

public enum Stoerung { Keine, KeinNetz, Server, Schreiben }

/// <summary>Alles, woraus die Sätze im Fenster entstehen.</summary>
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
    Haus Haus);

/// <summary>Die fertigen Texte des Fensters.</summary>
public sealed record Anzeige(string Ueberschrift, string Unterzeile, string Zustand, Ampel Punkt, bool KnopfAktiv, string Knopfhinweis)
{
    public const string Programm = "SoftGuider Preisholer";

    public string Symboltext => $"{Programm} - {Ueberschrift}";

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

    /// <summary>Tausenderpunkte unabhängig von der Sprache von Windows.</summary>
    public static string Zahl(int zahl) => zahl.ToString("#,##0", CultureInfo.InvariantCulture).Replace(',', '.');

    public static Anzeige Aus(Lage lage, DateTimeOffset jetzt, TimeZoneInfo zone)
    {
        ArgumentNullException.ThrowIfNull(lage);
        var unterzeile = lage.Liste is { } l
            ? $"{Zahl(l.Anzahl)} Gegenstände - {l.Haus.Text}"
            : lage.Haus.Text;
        var (satz, punkt) = Zustandssatz(lage, Uhr(lage.VonSelbstAb ?? jetzt, zone));
        var aktiv = lage.OrdnerDa && !lage.Holt && lage.NaechsteAb is null;
        var hinweis = lage.OrdnerDa && !lage.Holt && lage.NaechsteAb is not null ? "wieder ab " + Uhr(lage.NaechsteAb.Value, zone) : "";
        return new Anzeige(Datum(lage.Liste, jetzt, zone), unterzeile, satz, punkt, aktiv, hinweis);
    }

    private static (string, Ampel) Zustandssatz(Lage lage, string naechste)
    {
        if (lage.Holt) return ("Hole Preise ...", Ampel.Gelb);
        if (!lage.OrdnerDa) return ("Der SoftGuider ist nicht zu finden. Wähle unter Erweitert deinen WoW-Ordner.", Ampel.Rot);
        if (lage.Stoerung == Stoerung.Schreiben)
            return ("Die Preisdatei lässt sich nicht schreiben. Ich versuche es gleich noch einmal.", Ampel.Rot);
        // Ein Fehlversuch zählt, solange gewartet wird oder WoW läuft; danach gilt wieder der normale Satz.
        var aktuell = lage.WowLaeuft || lage.NaechsteAb is not null;
        if (lage.Stoerung == Stoerung.KeinNetz && aktuell) return ($"Kein Netz. Nächster Versuch um {naechste}.", Ampel.Rot);
        if (lage.Stoerung == Stoerung.Server && aktuell)
            return ($"Umbral Market antwortet gerade nicht. Nächster Versuch um {naechste}.", Ampel.Gelb);
        if (!lage.WowLaeuft) return ("WoW ist zu. Sobald es startet, hole ich frische Preise.", Ampel.Gelb);
        if (lage.NeustartAussteht) return ("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", Ampel.Gruen);
        var abfrage = lage.VonSelbstAb is null ? "Nächste Abfrage beim nächsten Start von WoW." : $"Nächste Abfrage um {naechste}.";
        if (lage.NeuePreise)
            return ($"Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen. {abfrage}", Ampel.Gruen);
        return ($"WoW läuft. {abfrage}", Ampel.Gruen);
    }
}

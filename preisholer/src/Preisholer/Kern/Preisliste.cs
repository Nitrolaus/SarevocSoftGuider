// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Globalization;
using System.Text;
using System.Text.Json;

namespace Preisholer.Kern;

/// <summary>Die Antwort taugt nicht; die alte Datei bleibt stehen.</summary>
public sealed class PreislisteUngueltigException : Exception
{
    public PreislisteUngueltigException() { }
    public PreislisteUngueltigException(string meldung) : base(meldung) { }
    public PreislisteUngueltigException(string meldung, Exception innen) : base(meldung, innen) { }
}

/// <summary>Niedrigster Preis eines Gegenstands und je Fassung (bkey), ohne vertippte Angebote.</summary>
public sealed class Eintrag
{
    public long Preis { get; set; } = long.MaxValue;

    /// <summary>Durchschnittlicher wirklicher Erlös je Stück in Kupfer; 0 heißt unbekannt.</summary>
    public long Erloes { get; set; }

    /// <summary>Verkäufe je Tag in Zehnteln; 0 heißt unbekannt.</summary>
    public int Absatz { get; set; }

    public SortedDictionary<int, long> Fassungen { get; } = [];
}

/// <summary>
/// Die geprüfte Preisliste. Aus der Antwort bleiben nur selbst geparste Zahlen; das Haus stammt aus der eigenen Anfrage.
/// </summary>
public sealed class Preisliste
{
    public const int Mindestanzahl = 500;

    /// <summary>Rund das Siebenfache einer echten Liste. Übergroße Tabellen kann WoW womöglich nicht wieder laden.</summary>
    public const int Hoechstanzahl = 60_000;
    public const int Hoechstfassungen = 200_000;

    private Preisliste(Haus haus, long ts, DateTimeOffset? gelesen, SortedDictionary<int, Eintrag> gegenstaende)
    {
        Haus = haus;
        Ts = ts;
        Gelesen = gelesen;
        Gegenstaende = gegenstaende;
    }

    public Haus Haus { get; }

    /// <summary>Unixzeit, zu der Blizzard die Liste veröffentlicht hat.</summary>
    public long Ts { get; }

    /// <summary>Wann der Anbieter sie bei Blizzard gelesen hat, nach seiner Uhr; null, wenn die Antwort es nicht sagt.</summary>
    public DateTimeOffset? Gelesen { get; }

    public IReadOnlyDictionary<int, Eintrag> Gegenstaende { get; }

    /// <summary>Weniger als <paramref name="mindestens"/> Gegenstände sind eine halbe Antwort.</summary>
    public static Preisliste Lesen(ReadOnlyMemory<byte> json, Haus haus, DateTimeOffset jetzt, int mindestens = 0)
    {
        ArgumentNullException.ThrowIfNull(haus);
        if (!haus.Gueltig) throw new PreislisteUngueltigException("Unbekanntes Haus.");
        try
        {
            using var dokument = JsonDocument.Parse(json);
            return Lesen(dokument.RootElement, haus, jetzt, Math.Max(mindestens, Mindestanzahl));
        }
        catch (Exception e) when (e is JsonException or InvalidOperationException)
        {
            throw new PreislisteUngueltigException("Die Antwort ist kein gültiges JSON.", e);
        }
    }

    private static Preisliste Lesen(JsonElement wurzel, Haus haus, DateTimeOffset jetzt, int mindestens)
    {
        if (wurzel.ValueKind != JsonValueKind.Object) throw new PreislisteUngueltigException("Kein Objekt.");
        Gleich(wurzel, "region", haus.Region);
        Gleich(wurzel, "set", haus.Satz);
        Gleich(wurzel, "faction", haus.Fraktion);
        if (!wurzel.TryGetProperty("ts", out var t) || !Ganzzahl(t, 1, jetzt.ToUnixTimeSeconds() + 86400, out var ts))
            throw new PreislisteUngueltigException("Zeitstempel fehlt oder liegt in der Zukunft.");
        // Dieses Feld beschreibt der Anbieter bei der Preisliste nicht. Fehlt es oder taugt es nicht, geht es ohne.
        DateTimeOffset? gelesen = wurzel.TryGetProperty("scanned", out var s) && Ganzzahl(s, ts, ts + 86400, out var sekunden)
            ? DateTimeOffset.FromUnixTimeSeconds(sekunden)
            : null;

        if (!wurzel.TryGetProperty("fields", out var felder) || felder.ValueKind != JsonValueKind.Array)
            throw new PreislisteUngueltigException("Spaltennamen fehlen.");
        var namen = felder.EnumerateArray().Select(f => f.ValueKind == JsonValueKind.String ? f.GetString() : null).ToList();
        int idSpalte = namen.IndexOf("id"), bkeySpalte = namen.IndexOf("bkey"), preisSpalte = namen.IndexOf("minp"), marktSpalte = namen.IndexOf("mkt");
        int erloesSpalte = namen.IndexOf("avg_sale"), absatzSpalte = namen.IndexOf("sold_per_day");
        if (idSpalte < 0 || bkeySpalte < 0 || preisSpalte < 0) throw new PreislisteUngueltigException("Eine Spalte fehlt.");
        var breite = Math.Max(idSpalte, Math.Max(bkeySpalte, preisSpalte)) + 1;

        if (!wurzel.TryGetProperty("rows", out var zeilen) || zeilen.ValueKind != JsonValueKind.Array)
            throw new PreislisteUngueltigException("Zeilen fehlen.");
        var liste = new SortedDictionary<int, Eintrag>();
        foreach (var zeile in zeilen.EnumerateArray())
        {
            if (zeile.ValueKind != JsonValueKind.Array || zeile.GetArrayLength() < breite) continue;
            if (!Ganzzahl(zeile[idSpalte], 1, 99_999_999, out var id)) continue;
            if (!Ganzzahl(zeile[preisSpalte], 1, 99_999_999_999, out var preis)) continue;
            if (!Fassung(zeile[bkeySpalte], out var fassung)) continue;
            // Nicht halb so teuer wie der Marktwert (Durchschnitt der billigsten 15 % der Ware): vertippt, kein Preis.
            if (marktSpalte >= 0 && marktSpalte < zeile.GetArrayLength() && Ganzzahl(zeile[marktSpalte], 1, 99_999_999_999, out var markt)
                && preis * 2 < markt) preis = markt;
            if (!liste.TryGetValue((int)id, out var eintrag)) liste.Add((int)id, eintrag = new Eintrag());
            eintrag.Preis = Math.Min(eintrag.Preis, preis);
            if (eintrag.Absatz == 0 && Verkauf(zeile, erloesSpalte, absatzSpalte, out var erloes, out var absatz))
                (eintrag.Erloes, eintrag.Absatz) = (erloes, absatz);
            if (fassung is { } f && (!eintrag.Fassungen.TryGetValue(f, out var alt) || preis < alt)) eintrag.Fassungen[f] = preis;
        }
        if (liste.Count < mindestens || liste.Count > Hoechstanzahl || liste.Values.Sum(e => e.Fassungen.Count) > Hoechstfassungen)
            throw new PreislisteUngueltigException($"{liste.Count.ToString(CultureInfo.InvariantCulture)} Gegenstände können nicht stimmen.");
        return new Preisliste(haus, ts, gelesen, liste);
    }

    private static void Gleich(JsonElement wurzel, string name, string erwartet)
    {
        if (!wurzel.TryGetProperty(name, out var e) || e.ValueKind != JsonValueKind.String || e.GetString() != erwartet)
            throw new PreislisteUngueltigException($"Die Antwort gehört nicht zur Anfrage ({name}).");
    }

    private static bool Ganzzahl(JsonElement e, long von, long bis, out long wert)
    {
        wert = 0;
        return e.ValueKind == JsonValueKind.Number && e.TryGetInt64(out wert) && wert >= von && wert <= bis;
    }

    /// <summary>Beide Spalten sind freiwillig; nur ein vollständiges, brauchbares Paar zählt.</summary>
    private static bool Verkauf(JsonElement zeile, int erloesSpalte, int absatzSpalte, out long erloes, out int absatz)
    {
        erloes = 0;
        absatz = 0;
        if (erloesSpalte < 0 || absatzSpalte < 0 || Math.Max(erloesSpalte, absatzSpalte) >= zeile.GetArrayLength()) return false;
        if (!Kommazahl(zeile[erloesSpalte], 99_999_999_999, out var kupfer) || !Kommazahl(zeile[absatzSpalte], 1_000_000, out var jeTag))
            return false;
        erloes = (long)Math.Round(kupfer, MidpointRounding.AwayFromZero);
        absatz = (int)Math.Round(jeTag * 10, MidpointRounding.AwayFromZero);
        return erloes > 0 && absatz > 0;
    }

    /// <summary>Null und Negatives fallen erst nach dem Runden heraus, in <see cref="Verkauf"/>.</summary>
    private static bool Kommazahl(JsonElement e, double bis, out double wert)
    {
        wert = 0;
        return e.ValueKind == JsonValueKind.Number && e.TryGetDouble(out wert) && wert <= bis;
    }

    /// <summary>Leer heißt keine Fassung; sonst 1 bis 7 ASCII-Ziffern. Alles andere verwirft die Zeile.</summary>
    private static bool Fassung(JsonElement e, out int? fassung)
    {
        fassung = null;
        if (e.ValueKind != JsonValueKind.String) return false;
        var text = e.GetString()!;
        if (text.Length == 0) return true;
        if (text.Length > 7 || !text.All(char.IsAsciiDigit)) return false;
        fassung = int.Parse(text, NumberStyles.None, CultureInfo.InvariantCulture);
        return true;
    }

    /// <summary>
    /// Der Inhalt von Daten.lua (LF). Nur Zahlen und Werte aus der festen Liste in <see cref="Haus"/>. <paramref name="naechste"/>
    /// steht als due darin: Ab dann liegt eine neuere Liste bereit, und der SoftGuider kann auf /reload hinweisen.
    /// </summary>
    public string AlsLua(DateTimeOffset? naechste = null)
    {
        var k = CultureInfo.InvariantCulture;
        var s = new StringBuilder();
        s.Append("-- Geschrieben vom SoftGuider Preisholer, nicht von Hand ändern. Data by Umbral Market, https://umbralmarket.com/forever\n");
        s.Append("SarevocSoftGuider_Netzpreise = {\n");
        s.Append("\tv = 1,\n");
        s.Append(k, $"\tregion = \"{Haus.Region}\",\n");
        s.Append(k, $"\tset = \"{Haus.Satz}\",\n");
        s.Append(k, $"\tfaction = \"{Haus.Fraktion}\",\n");
        s.Append(k, $"\tts = {Ts},\n");
        s.Append(k, $"\tn = {Gegenstaende.Count},\n");
        s.Append(k, $"\tvon = \"{Programmfassung.Text}\",\n");
        if (naechste is { } ab) s.Append(k, $"\tdue = {ab.ToUnixTimeSeconds()},\n");
        s.Append("\tdata = [[\n");
        foreach (var (id, eintrag) in Gegenstaende)
        {
            s.Append(k, $"{id}:{eintrag.Preis}");
            var trenner = ':';
            foreach (var (fassung, preis) in eintrag.Fassungen)
            {
                s.Append(k, $"{trenner}{fassung}={preis}");
                trenner = ',';
            }
            s.Append('\n');
        }
        s.Append("]],\n");
        var verkauft = Gegenstaende.Where(g => g.Value.Absatz > 0).ToList();
        if (verkauft.Count > 0)
        {
            s.Append("\tsale = [[\n");
            foreach (var (id, eintrag) in verkauft) s.Append(k, $"{id}:{eintrag.Erloes}:{eintrag.Absatz}\n");
            s.Append("]],\n");
        }
        s.Append("}\n");
        return s.ToString();
    }
}

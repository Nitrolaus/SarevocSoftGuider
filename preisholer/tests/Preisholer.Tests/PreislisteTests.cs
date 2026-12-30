// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Text;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class PreislisteTests
{
    [Test]
    static void Spalten_vertauscht_bkey_und_doppelte_Zeilen()
    {
        var liste = Helfer.Liste(null,
            "[\"a\",6100,727,\"12719\"]", "[\"a\",5000,727,\"12718\"]", "[\"a\",5500,727,\"12718\"]",
            "[\"b\",20,2589,\"\"]", "[\"b\",18,2589,\"\"]");
        Pruefe.Gleich(502, liste.Gegenstaende.Count, "Anzahl");
        Pruefe.Gleich(18L, liste.Gegenstaende[2589].Preis, "niedrigster Preis");
        Pruefe.Gleich(5000L, liste.Gegenstaende[727].Preis, "Preis mit Fassungen");
        Pruefe.Wahr(liste.AlsLua().Contains("\n727:5000:12718=5000,12719=6100\n", StringComparison.Ordinal), "Zeile 727");
        Pruefe.Wahr(liste.AlsLua().Contains("\n2589:18\n", StringComparison.Ordinal), "Zeile 2589");
    }

    [Test]
    static void Vertippte_Angebote_zaehlen_nicht()
    {
        // Die übrigen Zeilen haben keinen Marktwert und bleiben, wie sie sind.
        var antwort = Encoding.UTF8.GetString(Helfer.Antwort(zusatz:
        [
            "[\"Seide\",19,4306,\"\",198]", "[\"genau halb\",99,10,\"\",198]", "[\"knapp darunter\",98,11,\"\",198]",
            "[\"Kette\",10,727,\"12718\",100]", "[\"Kette\",60,727,\"12719\",100]",
            "[\"ohne Wert\",5,12,\"\",0]", "[\"kein Wert\",5,13,\"\",\"x\"]", "[\"leer\",5,14,\"\",null]",
        ])).Replace("\"bkey\"]", "\"bkey\",\"mkt\"]", StringComparison.Ordinal);
        var preise = Preisliste.Lesen(Encoding.UTF8.GetBytes(antwort), Haus.Vorgabe, Helfer.Jetzt).Gegenstaende;
        Pruefe.Gleich(198L, preise[4306].Preis, "Seide zum Marktwert");
        Pruefe.Gleich(99L, preise[10].Preis, "genau die Hälfte ist ein Preis");
        Pruefe.Gleich(198L, preise[11].Preis, "knapp darunter nicht mehr");
        Pruefe.Gleich(60L, preise[727].Preis, "Fassung einzeln, der Gegenstand zum besten echten Preis");
        Pruefe.Gleich(100L, preise[727].Fassungen[12718], "vertippte Fassung");
        Pruefe.Wahr(preise[12].Preis == 5 && preise[13].Preis == 5 && preise[14].Preis == 5, "ohne brauchbaren Marktwert bleibt der Preis");
        Pruefe.Gleich(1000L, preise[1000].Preis, "Zeile ohne die Spalte");
    }

    [Test]
    static void Ungueltige_Zeilen_werden_uebersprungen()
    {
        var liste = Helfer.Liste(null,
            "[\"a\",0,1,\"\"]", "[\"a\",100000000000,2,\"\"]", "[\"a\",1.5,3,\"\"]", "[\"a\",\"5\",4,\"\"]", "[\"a\",5,0,\"\"]",
            "[\"a\",5,100000000,\"\"]", "[\"a\",5,\"6\",\"\"]", "[\"a\",5,7,\"12345678\"]", "[\"a\",5,8,\"-1\"]", "[\"a\",5,9,null]",
            "[\"a\",5]", "{}", "null", "[\"a\",99999999999,99999999,\"1234567\"]");
        Pruefe.Gleich(501, liste.Gegenstaende.Count, "nur die eine gute Zeile kommt dazu");
        Pruefe.Gleich(99999999999L, liste.Gegenstaende[99999999].Preis, "Grenzwert");
    }

    [Test]
    static void Falsches_Haus_zu_wenig_und_Zukunft_werden_abgelehnt()
    {
        Abgelehnt(Helfer.Antwort(new Haus("us", "B", "alliance")), "Region");
        Abgelehnt(Helfer.Antwort(new Haus("eu", "A", "alliance")), "Realm-Art");
        Abgelehnt(Helfer.Antwort(new Haus("eu", "B", "horde")), "Fraktion");
        Abgelehnt(Helfer.Antwort(anzahl: 499), "zu wenig");
        Abgelehnt(Helfer.Antwort(ts: 0), "ts 0");
        Abgelehnt(Helfer.Antwort(ts: Helfer.Jetzt.AddDays(1).ToUnixTimeSeconds() + 1), "ts Zukunft");
        Abgelehnt(Encoding.UTF8.GetBytes("<html>"), "kein JSON");
        Abgelehnt(Encoding.UTF8.GetBytes("[1,2]"), "kein Objekt");
    }

    [Test]
    static void Obergrenze_und_halbe_Liste()
    {
        Pruefe.Gleich(60_000, Preisliste.Lesen(Helfer.Antwort(anzahl: 60_000), Haus.Vorgabe, Helfer.Jetzt).Gegenstaende.Count, "60.000 gehen");
        Abgelehnt(Helfer.Antwort(anzahl: 60_001), "zu viele Gegenstände");
        var fassungen = Enumerable.Range(1, 200_001).Select(i => $"[\"a\",5,1000,\"{i}\"]").ToArray();
        Pruefe.Gleich(200_000, Helfer.Liste(null, fassungen[..200_000]).Gegenstaende[1000].Fassungen.Count, "200.000 Fassungen gehen");
        Abgelehnt(Helfer.Antwort(zusatz: fassungen), "zu viele Fassungen");
        Pruefe.Gleich(600, Preisliste.Lesen(Helfer.Antwort(anzahl: 600), Haus.Vorgabe, Helfer.Jetzt, 600).Gegenstaende.Count, "genau genug");
        Abgelehnt(Helfer.Antwort(anzahl: 600), "halbe Liste", 601);
    }

    static void Abgelehnt(byte[] antwort, string was, int mindestens = 0)
    {
        try
        {
            Preisliste.Lesen(antwort, Haus.Vorgabe, Helfer.Jetzt, mindestens);
        }
        catch (PreislisteUngueltigException)
        {
            return;
        }
        throw new PruefungException("nicht abgelehnt: " + was);
    }

    [Test]
    static void Schadtext_landet_nie_in_der_Datei()
    {
        const string boese = "1]] os.exit() --";
        var liste = Helfer.Liste(null, $"[\"{boese}\",5,77,\"\"]", $"[\"a\",5,78,\"{boese}\"]");
        var lua = liste.AlsLua();
        Pruefe.Wahr(!lua.Contains("os.exit", StringComparison.Ordinal), "Name oder bkey in der Datei");
        Pruefe.Wahr(!liste.Gegenstaende.ContainsKey(78), "Zeile mit bösem bkey");
        Abgelehnt(Helfer.Antwort(new Haus(boese, "B", "alliance")), "böse Region");
    }

    [Test]
    static void Daten_lua_genau()
    {
        var lua = Helfer.Liste().AlsLua();
        var erwartet = "-- Geschrieben vom SoftGuider Preisholer, nicht von Hand ändern. Data by Umbral Market, https://umbralmarket.com/forever\n" +
            "SarevocSoftGuider_Netzpreise = {\n\tv = 1,\n\tregion = \"eu\",\n\tset = \"B\",\n\tfaction = \"alliance\",\n" +
            $"\tts = {Helfer.Ts},\n\tn = 500,\n\tvon = \"1.3.0\",\n\tdata = [[\n" +
            string.Concat(Enumerable.Range(1000, 500).Select(i => $"{i}:{i}\n")) + "]],\n}\n";
        Pruefe.Gleich(erwartet, lua, "Daten.lua");
        var mitTermin = Helfer.Liste().AlsLua(Helfer.Jetzt.AddMinutes(21));
        const string Fassung = "\tvon = \"1.3.0\",\n";
        var danach = $"{Fassung}\tdue = {Helfer.Ts + 81 * 60},\n";
        Pruefe.Gleich(erwartet.Replace(Fassung, danach, StringComparison.Ordinal), mitTermin, "mit nächstem Termin");
    }

    [Test]
    static void Wann_der_Anbieter_gelesen_hat()
    {
        static DateTimeOffset? Gelesen(long? wert) => Preisliste.Lesen(Helfer.Antwort(gelesen: wert), Haus.Vorgabe, Helfer.Jetzt).Gelesen;
        Pruefe.Gleich(Helfer.Jetzt.AddMinutes(-45), Gelesen(Helfer.Ts + 900), "eine Viertelstunde nach der Veröffentlichung");
        Pruefe.Gleich(null, Gelesen(null), "ohne Angabe");
        Pruefe.Gleich(null, Gelesen(Helfer.Ts - 1), "vor der Veröffentlichung");
        Pruefe.Gleich(Helfer.Jetzt.AddHours(23), Gelesen(Helfer.Ts + 86400), "ein Tag geht noch");
        Pruefe.Gleich(null, Gelesen(Helfer.Ts + 86401), "zu spät");
        var text = Encoding.UTF8.GetString(Helfer.Antwort(gelesen: 5)).Replace("\"scanned\":5", "\"scanned\":\"gleich\"", StringComparison.Ordinal);
        Pruefe.Gleich(null, Preisliste.Lesen(Encoding.UTF8.GetBytes(text), Haus.Vorgabe, Helfer.Jetzt).Gelesen, "keine Zahl");
    }

    static Preisliste Verkaeufe(string[] spalten, params string[] zusatz) =>
        Preisliste.Lesen(Helfer.Antwort(spalten: spalten, zusatz: zusatz), Haus.Vorgabe, Helfer.Jetzt);

    static readonly string[] BeideSpalten = ["avg_sale", "sold_per_day"];

    static Preisliste Verkaeufe(params string[] zusatz) => Verkaeufe(BeideSpalten, zusatz);

    /// <summary>Eine Zeile mit Preis 5 und diesen beiden Werten, als JSON geschrieben.</summary>
    static string Zeile(int id, string erloes, string absatz) => $"[\"a\",5,{id},\"\",{erloes},{absatz}]";

    static void OhneVerkaufszahl(Eintrag eintrag, string was)
    {
        Pruefe.Gleich(5L, eintrag.Preis, was + ": der Preis bleibt");
        Pruefe.Gleich(0L, eintrag.Erloes, was + ": kein Erlös");
        Pruefe.Gleich(0, eintrag.Absatz, was + ": kein Absatz");
    }

    [Test]
    static void Daten_lua_mit_Verkaufszahlen_genau()
    {
        // Absichtlich nicht nach id sortiert angeliefert.
        var lua = Verkaeufe(Zeile(7080, "38754", "562.1"), Zeile(5, "12", "3"), Zeile(6, "null", "1")).AlsLua();
        var ids = Enumerable.Range(1000, 500).Prepend(6).Prepend(5).Append(7080);
        var erwartet = "-- Geschrieben vom SoftGuider Preisholer, nicht von Hand ändern. Data by Umbral Market, https://umbralmarket.com/forever\n" +
            "SarevocSoftGuider_Netzpreise = {\n\tv = 1,\n\tregion = \"eu\",\n\tset = \"B\",\n\tfaction = \"alliance\",\n" +
            $"\tts = {Helfer.Ts},\n\tn = 503,\n\tvon = \"1.3.0\",\n\tdata = [[\n" +
            string.Concat(ids.Select(i => i is 5 or 6 or 7080 ? $"{i}:5\n" : $"{i}:{i}\n")) +
            "]],\n\tsale = [[\n5:12:30\n7080:38754:5621\n]],\n}\n";
        Pruefe.Gleich(erwartet, lua, "Daten.lua");
    }

    [Test]
    static void Ohne_Verkaufsspalten_oder_mit_nur_einer_wie_bisher()
    {
        var bisher = Helfer.Liste(null, "[\"a\",5,5,\"\"]").AlsLua();
        Pruefe.Wahr(!bisher.Contains("sale", StringComparison.Ordinal), "ohne Spalten kein Feld sale");
        foreach (var spalte in new[] { "avg_sale", "sold_per_day" })
        {
            var liste = Verkaeufe([spalte], "[\"a\",5,5,\"\",7]");
            OhneVerkaufszahl(liste.Gegenstaende[5], "nur " + spalte);
            Pruefe.Gleich(bisher, liste.AlsLua(), "nur " + spalte);
        }
        // Spalten genannt, aber die Zeile ist zu kurz.
        var kurz = Verkaeufe("[\"a\",5,5,\"\"]", "[\"a\",5,6,\"\",7]");
        OhneVerkaufszahl(kurz.Gegenstaende[5], "ohne beide Werte");
        OhneVerkaufszahl(kurz.Gegenstaende[6], "ohne den zweiten Wert");
        Pruefe.Wahr(!kurz.AlsLua().Contains("sale", StringComparison.Ordinal), "keine einzige Zahl, kein Feld");
    }

    [Test]
    static void Unbrauchbare_Verkaufswerte_kosten_nur_die_Verkaufszahl()
    {
        string[] boese = ["0", "-1", "null", "\"7\"", "true", "{}", "1e400"];
        var erloese = boese.Append("100000000000").Append("99999999999.5").Append("0.4").ToArray();
        var absaetze = boese.Append("1000000.1").Append("1e30").ToArray();
        foreach (var wert in erloese) OhneVerkaufszahl(Verkaeufe(Zeile(5, wert, "1")).Gegenstaende[5], "avg_sale " + wert);
        foreach (var wert in absaetze) OhneVerkaufszahl(Verkaeufe(Zeile(5, "7", wert)).Gegenstaende[5], "sold_per_day " + wert);
        var grenze = Verkaeufe(Zeile(5, "99999999999", "1000000")).Gegenstaende[5];
        Pruefe.Gleich(99999999999L, grenze.Erloes, "größter Erlös");
        Pruefe.Gleich(10_000_000, grenze.Absatz, "größter Absatz");
    }

    [Test]
    static void Verkaufszahlen_werden_kaufmaennisch_gerundet()
    {
        var preise = Verkaeufe(Zeile(1, "2.5", "0.05"), Zeile(2, "7", "0.04"), Zeile(3, "0.5", "0.25"), Zeile(4, "7.4", "2")).Gegenstaende;
        Pruefe.Gleich(3L, preise[1].Erloes, "2,5 Kupfer");
        Pruefe.Gleich(1, preise[1].Absatz, "0,05 je Tag");
        OhneVerkaufszahl(preise[2], "0,04 je Tag");
        Pruefe.Gleich(1L, preise[3].Erloes, "0,5 Kupfer");
        Pruefe.Gleich(3, preise[3].Absatz, "0,25 je Tag");
        Pruefe.Gleich(7L, preise[4].Erloes, "7,4 Kupfer");
    }

    [Test]
    static void Bei_zwei_Zeilen_gilt_das_erste_brauchbare_Paar()
    {
        var eintrag = Verkaeufe(
            "[\"a\",9,5,\"1\",100,0]", "[\"a\",8,5,\"2\",200,2]", "[\"a\",5,5,\"3\",300,3]", "[\"a\",7,5,\"4\"]").Gegenstaende[5];
        Pruefe.Gleich(200L, eintrag.Erloes, "Erlös");
        Pruefe.Gleich(20, eintrag.Absatz, "Absatz");
        Pruefe.Gleich(5L, eintrag.Preis, "niedrigster Preis");
    }

    /// <summary>Nur mit einer selbst geholten Antwort (EU, B, Allianz vom 27.12.2026), genannt in PREISHOLER_BEISPIEL.</summary>
    [Test]
    static void Echte_Beispielantwort()
    {
        if (Environment.GetEnvironmentVariable("PREISHOLER_BEISPIEL") is not { } datei || !File.Exists(datei)) return;
        var liste = Preisliste.Lesen(File.ReadAllBytes(datei), Haus.Vorgabe, Helfer.Jetzt);
        Pruefe.Gleich(7642, liste.Gegenstaende.Count, "Gegenstände");
        Pruefe.Gleich(18L, liste.Gegenstaende[2589].Preis, "Leinenstoff");
        Pruefe.Wahr(liste.Gegenstaende[727].Fassungen.Count > 1, "Fassungen von 727");
        Pruefe.Gleich(51L, liste.Gegenstaende[11754].Preis, "Schwarzer Diamant: Marktwert statt 13");
        Pruefe.Gleich(7291, liste.Gegenstaende.Values.Count(e => e.Absatz > 0), "mit Verkaufszahl");
        Pruefe.Gleich(38754L, liste.Gegenstaende[7080].Erloes, "Erlös von 7080");
        Pruefe.Gleich(5621, liste.Gegenstaende[7080].Absatz, "Absatz von 7080");
        if (Environment.GetEnvironmentVariable("PREISHOLER_AUSGABE") is { Length: > 0 } ausgabe)
            File.WriteAllText(ausgabe, liste.AlsLua(), new UTF8Encoding(false));
    }
}

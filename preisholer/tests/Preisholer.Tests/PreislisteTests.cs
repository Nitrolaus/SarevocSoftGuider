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
            $"\tts = {Helfer.Ts},\n\tn = 500,\n\tdata = [[\n" +
            string.Concat(Enumerable.Range(1000, 500).Select(i => $"{i}:{i}\n")) + "]],\n}\n";
        Pruefe.Gleich(erwartet, lua, "Daten.lua");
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
    }
}

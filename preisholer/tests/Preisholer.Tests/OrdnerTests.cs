// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Text;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class OrdnerTests
{
    [Test]
    static void Toc_genau_und_ohne_BOM()
    {
        var forever = Helfer.Spielordner();
        Pruefe.Gleich(Schreibergebnis.NeuAngelegt, Addonordner.Schreiben(forever, Helfer.Liste()), "erstes Mal");
        var erwartet = "## Interface: 16001\n## Title: Sarevoc's PoleStar SoftGuider - Preise\n" +
            "## Notes: Auktionshauspreise für den SoftGuider, geholt vom SoftGuider Preisholer. Data by Umbral Market (https://umbralmarket.com/forever).\n" +
            "## Author: Sarevoc\n## Version: 1.0\n## Dependencies: SarevocSoftGuider\nDaten.lua\n";
        Pruefe.Gleich(erwartet, File.ReadAllText(Helfer.Toc(forever)), "TOC");
        var bytes = File.ReadAllBytes(Helfer.Daten(forever));
        Pruefe.Gleich((byte)'-', bytes[0], "ohne BOM");
        Pruefe.Wahr(!bytes.Contains((byte)'\r'), "nur LF");
        Pruefe.Gleich(Helfer.Liste().AlsLua(), Encoding.UTF8.GetString(bytes), "Inhalt");
        Pruefe.Gleich(Schreibergebnis.Geschrieben, Addonordner.Schreiben(forever, Helfer.Liste()), "zweites Mal");
    }

    [Test]
    static void Stand_aus_dem_Dateikopf()
    {
        var forever = Helfer.Spielordner();
        Pruefe.Gleich(null, Addonordner.Stand(forever), "keine Datei");
        var haus = new Haus("us", "E", "horde");
        Addonordner.Schreiben(forever, Helfer.Liste(haus));
        Pruefe.Gleich(new Listenstand(Helfer.Ts, 500, haus), Addonordner.Stand(forever), "gelesen");
        var text = File.ReadAllText(Helfer.Daten(forever));
        foreach (var (alt, neu) in new[] { ("\"us\"", "\"xx\""), ("ts = ", "ts = -"), ("n = 500", "n = viele") })
        {
            File.WriteAllText(Helfer.Daten(forever), text.Replace(alt, neu, StringComparison.Ordinal));
            Pruefe.Gleich(null, Addonordner.Stand(forever), neu);
        }
    }

    [Test]
    static void Toc_nur_bei_Aenderung()
    {
        var forever = Helfer.Spielordner();
        Addonordner.Schreiben(forever, Helfer.Liste());
        var alt = new DateTime(2020, 1, 1, 0, 0, 0, DateTimeKind.Utc);
        File.SetLastWriteTimeUtc(Helfer.Toc(forever), alt);
        Addonordner.Schreiben(forever, Helfer.Liste());
        Pruefe.Gleich(alt, File.GetLastWriteTimeUtc(Helfer.Toc(forever)), "unverändert");
    }

    [Test]
    static void Interface_Uebernahme()
    {
        Pruefe.Gleich("16001, 11507", Addonordner.Interface("## Title: x\r\n## Interface: 16001, 11507\r\n"), "Liste");
        Pruefe.Gleich("20505", Addonordner.Interface("## Interface:20505\n"), "ohne Leerzeichen");
        Pruefe.Gleich("16001", Addonordner.Interface("## Interface: 1 os.exit()\n"), "Schadtext");
        Pruefe.Gleich("16001", Addonordner.Interface("## Interface:\n## Title: 5\n"), "leer");
        var forever = Helfer.Spielordner(toc: "## Interface: 99999\n");
        Addonordner.Schreiben(forever, Helfer.Liste());
        Pruefe.Wahr(File.ReadAllText(Helfer.Toc(forever)).StartsWith("## Interface: 99999\n", StringComparison.Ordinal), "übernommen");
    }

    [Test]
    static void Ohne_SoftGuider_wird_nichts_geschrieben()
    {
        var forever = Helfer.Spielordner(softGuider: false);
        Pruefe.Gleich(Schreibergebnis.KeinSoftGuider, Addonordner.Schreiben(forever, Helfer.Liste()), "Ergebnis");
        Pruefe.Gleich(0, Directory.GetFileSystemEntries(Path.Combine(forever, "Interface", "AddOns")).Length, "nichts angelegt");
    }

    [Test]
    static void Gesperrte_Datei_fuenf_Versuche_alte_bleibt()
    {
        var forever = Helfer.Spielordner();
        Addonordner.Schreiben(forever, Helfer.Liste());
        var vorher = File.ReadAllText(Helfer.Daten(forever));
        var pausen = new List<TimeSpan>();
        using (new FileStream(Helfer.Daten(forever), FileMode.Open, FileAccess.Read, FileShare.None))
            Pruefe.Gleich(Schreibergebnis.Fehlgeschlagen, Addonordner.Schreiben(forever, Helfer.Liste(null, "[\"a\",5,7,\"\"]"), warten: pausen.Add), "gesperrt");
        Pruefe.Gleich(4, pausen.Count, "Pausen zwischen fünf Versuchen");
        Pruefe.Gleich(TimeSpan.FromMilliseconds(200), pausen[0], "Abstand");
        Pruefe.Gleich(vorher, File.ReadAllText(Helfer.Daten(forever)), "alte Datei");
    }

    [Test]
    static void Spielstand_neuere_Datei_gewinnt()
    {
        var forever = Helfer.Spielordner();
        var t = new DateTime(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc);
        Helfer.Spielstand(forever, "EINS", "x = {\n\t[\"ahHome\"] = {\n\t\t[\"region\"] = \"eu\",\n\t\t[\"set\"] = \"A\",\n\t},\n}", t);
        Helfer.Spielstand(forever, "ZWEI", "x = {\n\t[\"ahHome\"] = {\n\t\t[\"faction\"] = \"horde\",\n\t\t[\"set\"] = \"E\",\n\t\t[\"region\"] = \"us\",\n\t},\n}", t.AddHours(1));
        Pruefe.Gleich(new HausWahl("us", "E", "horde"), Spielstand.Lesen(forever), "neuere");
        Pruefe.Gleich(t.AddHours(1), Spielstand.Gespeichert(forever), "wann gespeichert");
        Pruefe.Gleich(null, Spielstand.Gespeichert(Helfer.Spielordner()), "noch nie gespeichert");
    }

    [Test]
    static void Spielstand_fehlende_und_unbekannte_Felder()
    {
        var wahl = Spielstand.AusText("[\"ahHome\"] = {\n[\"set\"] = \"-\",\n[\"faction\"] = \"horde\",\n},\n[\"region\"] = \"us\",");
        Pruefe.Gleich(new HausWahl(null, null, "horde"), wahl, "nur der Block");
        Pruefe.Gleich(new Haus("eu", "B", "horde"), wahl.Auf(Haus.Vorgabe), "Vorgabe Feld für Feld");
        Pruefe.Gleich(new HausWahl(), Spielstand.AusText("[\"ahHome\"] = { [\"region\"] = \"cn\", }"), "unbekannt");
        Pruefe.Gleich(new HausWahl(), Spielstand.Lesen(Helfer.Spielordner()), "kein Spielstand");
    }

    [Test]
    static void Wowordner_Reihenfolge_und_nachgestellte_Orte()
    {
        var wurzel = Ablage.Neu();
        var fest = Helfer.Spielordner(Path.Combine(wurzel, "Spiele", "World of Warcraft"));
        var registry = Helfer.Spielordner();
        var prozess = Helfer.Spielordner();
        var gemerkt = Helfer.Spielordner();
        var rechner = new FalscherRechner { Registry = Path.Combine(Path.GetDirectoryName(registry)!, "_retail_") + @"\" };
        rechner.Platten.Add(wurzel);
        List<WowProzess> laeuft = [new(Path.Combine(prozess, "Wow.exe"), null)];

        Pruefe.Gleich(prozess, Wowordner.Finden(gemerkt, rechner, laeuft), "das laufende WoW vor dem gemerkten Ordner");
        Pruefe.Gleich(gemerkt, Wowordner.Finden(gemerkt, rechner, []), "WoW zu: gemerkt");
        List<WowProzess> ohne = [new(Path.Combine(Helfer.Spielordner(softGuider: false), "Wow.exe"), null)];
        Pruefe.Gleich(gemerkt, Wowordner.Finden(gemerkt, rechner, ohne), "läuft ohne SoftGuider: gemerkt");
        Pruefe.Gleich(prozess, Wowordner.Finden(wurzel + @"\fort", rechner, laeuft), "Prozess");
        Pruefe.Gleich(registry, Wowordner.Finden(null, rechner, []), "Registry über Elternordner");
        rechner.Registry = null;
        Pruefe.Gleich(fest, Wowordner.Finden(null, rechner, []), "fester Ort");
        rechner.Platten.Clear();
        Pruefe.Gleich(null, Wowordner.Finden(null, rechner, []), "nichts");
    }

    [Test]
    static void Wowordner_von_Hand_und_ohne_SoftGuider()
    {
        var forever = Helfer.Spielordner();
        var wow = Path.GetDirectoryName(forever)!;
        Pruefe.Gleich(forever, Wowordner.AusWahl(forever), "selbst");
        Pruefe.Gleich(forever, Wowordner.AusWahl(wow), "darüber");
        Pruefe.Gleich(forever, Wowordner.AusWahl(Path.Combine(forever, "Interface", "AddOns")), "darunter");
        Pruefe.Gleich(forever, Wowordner.AusWahl(Path.GetDirectoryName(wow)!), "zwei darüber, über Kindordner");
        Pruefe.Gleich(null, Wowordner.AusWahl(Path.GetDirectoryName(Helfer.Spielordner(softGuider: false))!), "ohne SoftGuider");
    }
}

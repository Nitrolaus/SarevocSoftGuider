// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class AbloesungTests
{
    [Test]
    static void Wer_als_aeltere_Fassung_zaehlt()
    {
        var ich = new Instanz(10, 1, new Version(1, 3, 0));
        bool Zaehlt(int prozess, int sitzung, Version? fassung) =>
            Abloesung.Zaehlt(new Instanz(prozess, sitzung, fassung), ich);
        Pruefe.Wahr(Zaehlt(11, 1, new Version(1, 2, 0)), "älter");
        Pruefe.Wahr(!Zaehlt(11, 1, new Version(1, 3, 0)), "gleich");
        Pruefe.Wahr(!Zaehlt(11, 1, new Version(1, 3, 1)), "neuer");
        Pruefe.Wahr(!Zaehlt(10, 1, new Version(1, 2, 0)), "nie sich selbst");
        Pruefe.Wahr(!Zaehlt(11, 2, new Version(1, 2, 0)), "andere Anmeldung");
        Pruefe.Wahr(!Zaehlt(11, 1, null), "unlesbar");
    }

    [Test]
    static void Dateifassung_mit_drei_Stellen()
    {
        Pruefe.Gleich(Programmfassung.Nummer, Abloesung.Dateifassung(Environment.ProcessPath), "eigene Datei");
        Pruefe.Gleich(null, Abloesung.Dateifassung(null), "ohne Pfad");
        Pruefe.Gleich(null, Abloesung.Dateifassung(Path.Combine(Ablage.Neu(), "fehlt.exe")), "fehlt");
        var ohne = Path.Combine(Ablage.Neu(), "ohne.exe");
        File.WriteAllText(ohne, "keine Fassung");
        Pruefe.Gleich(null, Abloesung.Dateifassung(ohne), "keine Programmdatei");
    }

    [Test]
    static void Ohne_laufendes_Programm_gibt_es_keine_aeltere_Fassung()
    {
        var niemand = "gibt-es-nicht-" + Guid.NewGuid().ToString("N");
        Pruefe.Gleich(null, Abloesung.Aeltere(niemand, new Version(999, 0, 0)), "keines");
        Pruefe.Gleich(new Version(1, 3, 0), Abloesung.HoertAufBeenden, "ab hier hört sie auf den Ruf");
    }

    const string Eigen = @"C:\Neu\SoftGuider-Preisholer.exe";
    const string Anderes = @"C:\Alt\SoftGuider-Preisholer.exe";

    static string Eintrag(string pfad) => $"\"{pfad}\" --still";

    /// <summary>Was nach dem Nachführen im nachgestellten Run-Schlüssel steht.</summary>
    static string? Danach(string? vorher, Version? fassung, string eigen = Eigen, string tempordner = @"C:\Temp\")
    {
        var run = new FalscherRun();
        if (vorher is not null) run.Setzen(Autostart.Name, vorher);
        new Autostart(run, eigen).Nachfuehren(new Version(1, 3, 0), _ => fassung, tempordner);
        return run.Lesen(Autostart.Name);
    }

    [Test]
    static void Autostart_folgt_der_neuen_Fassung()
    {
        Pruefe.Gleich(Eintrag(Eigen), Danach(Eintrag(Anderes), new Version(1, 2, 0)), "älter");
        Pruefe.Gleich(Eintrag(Eigen), Danach(Eintrag(Anderes), null), "fehlt");
        Pruefe.Gleich(Eintrag(Eigen), Danach(Eintrag(Anderes), null, tempordner: @"C:\Ne"),
            "ein Namensanfang ist nicht der tempordner");
    }

    [Test]
    static void Autostart_bleibt_wie_er_ist()
    {
        var alt = new Version(1, 2, 0);
        Pruefe.Gleich(null, Danach(null, alt), "kein Eintrag");
        Pruefe.Gleich(Eintrag(Anderes), Danach(Eintrag(Anderes), new Version(1, 3, 0)), "gleiche Fassung");
        Pruefe.Gleich(Eintrag(Anderes), Danach(Eintrag(Anderes), new Version(1, 4, 0)), "neuere Fassung");
        var klein = Eintrag(Eigen.ToLowerInvariant());
        Pruefe.Gleich(klein, Danach(klein, null), "eigener Pfad");
        Pruefe.Gleich(Eintrag(Anderes), Danach(Eintrag(Anderes), alt, tempordner: @"c:\neu"), "aus der ZIP gestartet");
        Pruefe.Gleich(Eintrag(Anderes), Danach(Eintrag(Anderes), alt, tempordner: @"C:\Neu\"),
            "tempordner mit Rückstrich");
        foreach (var kaputt in new[] { "", "\"", "\"\"", Anderes, "\"" + Anderes, "\"nur-ein-name.exe\" --still" })
            Pruefe.Gleich(kaputt, Danach(kaputt, null), "unlesbar: " + kaputt);
    }

    [Test]
    static void Autostartfassung_fehlt_nur_ohne_Datei()
    {
        Pruefe.Gleich(Programmfassung.Nummer, Autostart.Fassung(Environment.ProcessPath!), "vorhanden");
        Pruefe.Gleich(null, Autostart.Fassung(Path.Combine(Ablage.Neu(), "fehlt.exe")), "fehlt");
        var ohne = Path.Combine(Ablage.Neu(), "ohne.exe");
        File.WriteAllText(ohne, "keine Fassung");
        Pruefe.Wahr(Autostart.Fassung(ohne) > Programmfassung.Nummer, "unlesbar zählt nicht als älter");
    }
}

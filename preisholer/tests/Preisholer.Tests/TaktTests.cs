// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Net;
using System.Net.Http;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class TaktTests
{
    static readonly DateTimeOffset T0 = Helfer.Jetzt;

    static bool Erlaubt(Anfrage? letzte, DateTimeOffset jetzt) => Takt.NaechsteAb(letzte, jetzt) is null;

    static TimeSpan M(double minuten) => TimeSpan.FromMinutes(minuten);

    [Test]
    static void Reine_Rechnung()
    {
        var a = Takt.Beginn(T0);
        Pruefe.Wahr(Erlaubt(null, T0), "erste Anfrage");
        Pruefe.Wahr(!Erlaubt(a, T0.AddMinutes(60.9)), "vor 61 Minuten");
        Pruefe.Wahr(Erlaubt(a, T0.AddMinutes(61)), "nach 61 Minuten");
        Pruefe.Gleich(T0.AddMinutes(5), Takt.KeineVerbindung(a).Wieder, "ohne Netz");
        Pruefe.Gleich(T0.AddHours(2), Takt.Gebremst(a, T0, TimeSpan.FromHours(2)).Wieder, "429 länger");
        Pruefe.Gleich(T0.AddMinutes(61), Takt.Gebremst(a, T0, TimeSpan.FromSeconds(30)).Wieder, "429 kürzer");
        Pruefe.Wahr(Erlaubt(Takt.Beginn(T0.AddYears(3)), T0), "verstellte Uhr sperrt nicht für immer");
        Pruefe.Wahr(Erlaubt(new Anfrage(T0, DateTimeOffset.MaxValue), T0), "unmögliche Sperre in der Datei gilt nicht");
        Pruefe.Wahr(!Erlaubt(Takt.Gebremst(a, T0, TimeSpan.FromDays(3)), T0), "ein Tag Bremse gilt");
    }

    [Test]
    static void Von_selbst_mit_allen_Grenzen()
    {
        DateTimeOffset? Ab(double? bisNeu, int stunden, double gespielt = 500, DateTimeOffset? sperre = null) =>
            Takt.VonSelbstAb(sperre, bisNeu is { } b ? M(b) : null, M(gespielt), stunden, T0);

        Pruefe.Gleich("1, 2, 3, 6, 0", string.Join(", ", Takt.Stufen.Select(s => s.Stunden)), "Reihenfolge");
        foreach (var (stunden, _) in Takt.Stufen) Pruefe.Gleich(stunden, Takt.Pruefen(stunden), "bekannt");
        foreach (var unbekannt in new[] { -1, 4, 5, 7, 24 }) Pruefe.Gleich(1, Takt.Pruefen(unbekannt), "unbekannt");

        foreach (var (stunden, _) in Takt.Stufen)
        {
            Pruefe.Gleich(T0, Ab(null, stunden), "ohne Liste sofort");
            Pruefe.Gleich(T0.AddMinutes(7), Ab(null, stunden, sperre: T0.AddMinutes(7)), "ohne Liste nach der Sperre");
            Pruefe.Gleich(T0, Ab(0, stunden, gespielt: 0), "WoW startet, als es gerade etwas Neues gibt");
            Pruefe.Gleich(T0, Ab(-30, stunden, gespielt: 30), "Start zählt, nicht jetzt");
        }
        Pruefe.Gleich(null, Ab(0.1, 0, gespielt: 0), "nur beim Start, zu früh gestartet");
        Pruefe.Gleich(null, Ab(-29.9, 0, gespielt: 30), "nur beim Start, das Neue kam erst danach");
        Pruefe.Gleich(T0.AddMinutes(31), Ab(31, 1), "jede Stunde: der nächste Stand");
        Pruefe.Gleich(T0.AddMinutes(151), Ab(31, 3), "3 Stunden: der dritte");
        Pruefe.Gleich(T0.AddMinutes(1), Ab(-119, 3), "kurz davor");
        Pruefe.Gleich(T0, Ab(-120, 3), "genau");
        Pruefe.Gleich(T0, Ab(-140, 3), "nie in der Vergangenheit");
        Pruefe.Gleich(T0.AddMinutes(331), Ab(31, 6), "6 Stunden");
        Pruefe.Gleich(T0.AddMinutes(91), Ab(31, 2), "2 Stunden");
        Pruefe.Gleich(T0.AddMinutes(40), Ab(31, 1, sperre: T0.AddMinutes(40)), "die Sperre dauert länger");
        Pruefe.Gleich(T0.AddHours(4), Ab(31, 3, sperre: T0.AddHours(4)), "Bremse gilt vor dem Abstand");
    }

    static Aufbau Gestellt(int stunden)
    {
        var a = new Aufbau().MitAddon().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Dienst.StundenWaehlen(stunden);
        return a;
    }

    static Aufbau Um(Aufbau a, double minuten, int anfragen, string was, bool vonHand = false)
    {
        a.Zeit = T0.AddMinutes(minuten);
        a.Takt(vonHand);
        Pruefe.Gleich(anfragen, a.Server.Anfragen.Count, was);
        return a;
    }

    /// <summary>Was als due in der Preisdatei steht: Danach richtet sich der Hinweis im Spiel.</summary>
    static DateTimeOffset? Termin(Aufbau a) =>
        File.ReadLines(Helfer.Daten(a.Forever)).FirstOrDefault(z => z.StartsWith("\tdue = ", StringComparison.Ordinal)) is { } zeile
            ? DateTimeOffset.FromUnixTimeSeconds(long.Parse(zeile[7..^1], System.Globalization.CultureInfo.InvariantCulture))
            : null;

    [Test]
    static void Drei_Stunden_und_Knopf_von_Hand()
    {
        var a = Gestellt(3);
        Um(a, 0, 1, "beim Start");
        Um(a, 61, 1, "nach der Sperre nicht von selbst");
        Pruefe.Wahr(a.Anzeige.KnopfAktiv, "Knopf frei");
        Pruefe.Gleich("Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen.\nZuletzt nachgesehen um 0:00 Uhr. Nächstes Mal um 3:01 Uhr.", a.Anzeige.Zustand, "Satz");
        Pruefe.Gleich(T0.AddMinutes(181), Termin(a), "steht auch in der Preisdatei");
        Um(a, 70, 2, "von Hand", vonHand: true);
        Um(a, 181, 2, "der Abstand zählt neu");
        Um(a, 250.9, 2, "kurz vor dem dritten Stand");
        Um(a, 251, 3, "der dritte Stand von selbst");
    }

    [Test]
    static void Start_von_WoW_nach_61_Minuten_holt_gleich()
    {
        foreach (var (stunden, _) in Takt.Stufen)
        {
            var a = Gestellt(stunden);
            Um(a, 0, 1, "beim Start");
            a.WowAus();
            a.Zeit = T0.AddMinutes(60);
            a.WowAn();
            Um(a, 60, 1, "Start nach 60 Minuten");
            a.WowAus();
            a.Takt();
            a.Zeit = T0.AddMinutes(61);
            a.WowAn();
            Um(a, 61, 2, "Start nach 61 Minuten");
        }
    }

    [Test]
    static void Start_von_WoW_zaehlt_auch_wenn_erst_spaeter_nachgesehen_wird()
    {
        var a = Gestellt(6);
        Um(a, 0, 1, "beim Start");
        a.WowAus();
        a.Zeit = T0.AddMinutes(30);
        a.WowAn();
        Um(a, 100, 1, "WoW lief schon 30 Minuten nach der Anfrage");
        a.WowAus();
        a.Zeit = T0.AddMinutes(100);
        a.WowAn();
        Um(a, 100.1, 2, "neu gestartet");
    }

    [Test]
    static void WoW_ohne_Startzeit_zaehlt_ab_dem_ersten_Sehen()
    {
        var a = new Aufbau();
        a.Dienst.StundenWaehlen(0);
        a.Rechner.Prozesse.Add(new WowProzess(null, null));
        Um(a, 0, 1, "erste Liste");
        Um(a, 61, 1, "kein neuer Start");
        Um(a, 600, 1, "läuft einfach weiter");
        a.WowAus();
        a.Takt();
        a.Rechner.Prozesse.Add(new WowProzess(null, null));
        Um(a, 601, 2, "wieder gesehen");
    }

    [Test]
    static void Nur_beim_Start_einmal_je_Start()
    {
        var a = Gestellt(0);
        Um(a, 0, 1, "beim Start");
        Um(a, 61, 1, "nicht von selbst");
        Um(a, 600, 1, "auch nach Stunden nicht");
        Pruefe.Gleich("Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen.\nZuletzt nachgesehen um 0:00 Uhr. Nächstes Mal beim Start von WoW.", a.Anzeige.Zustand, "Satz");
        Pruefe.Gleich(null, Termin(a), "kein Termin in der Preisdatei");
        a.WowAus();
        a.Takt();
        a.WowAn();
        Um(a, 600, 2, "nächster Start");
        Um(a, 900, 2, "wieder nur einmal");
        Um(a, 901, 3, "von Hand geht", vonHand: true);
    }

    [Test]
    static void Fehlversuch_wird_nach_der_Sperre_wiederholt()
    {
        foreach (var (stunden, _) in Takt.Stufen)
        {
            var a = Gestellt(stunden);
            a.Server.Antwort = () => new HttpResponseMessage(HttpStatusCode.InternalServerError);
            Um(a, 0, 1, "Server");
            Pruefe.Gleich("Umbral Market antwortet gerade nicht. Nächster Versuch um 1:01 Uhr.", a.Anzeige.Zustand, "Satz");
            a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.ConnectionError);
            Um(a, 61, 2, "nach der Sperre");
            Um(a, 66, 3, "ohne Netz nach fünf Minuten");

            // Auch wenn von Hand mitten im Abstand etwas schiefgeht.
            a = Gestellt(stunden);
            Um(a, 0, 1, "gut");
            a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.ConnectionError);
            Um(a, 61, 2, "von Hand ohne Netz", vonHand: true);
            Pruefe.Gleich("Kein Netz. Nächster Versuch um 1:06 Uhr.", a.Anzeige.Zustand, "Satz");
            a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort());
            Um(a, 65.9, 2, "noch gesperrt");
            Um(a, 66, 3, "von selbst weiter");
        }
    }

    /// <summary>
    /// Die Quelle, wie sie am 28.12.2026 gemessen wurde: ein Stand zur vollen Stunde, vom Anbieter 15:09 Minuten danach gelesen und
    /// <paramref name="verzug"/> Minuten später abrufbar. Liefert, was er zu dieser Zeit herausgibt und wann er es gelesen hat.
    /// </summary>
    static (DateTimeOffset Stand, DateTimeOffset Gelesen) Quelle(DateTimeOffset zeit, double verzug)
    {
        var z = zeit - Gelesen - M(verzug);
        var stand = z.AddTicks(-(z.Ticks % TimeSpan.TicksPerHour));
        return (stand, stand + Gelesen);
    }

    static readonly TimeSpan Gelesen = new(0, 15, 9);

    /// <summary>So viele Minuten Spiel mit "jede Stunde", ein Takt je Minute. Liefert die Zeiten der Anfragen.</summary>
    static List<DateTimeOffset> Spielen(int start, int minuten, Func<DateTimeOffset, (DateTimeOffset Stand, DateTimeOffset Gelesen)> quelle,
        Action<int, DateTimeOffset>? jeMinute = null)
    {
        var a = new Aufbau().MitAddon();
        a.Zeit = T0.AddMinutes(start);
        a.WowAn();
        var anfragen = new List<DateTimeOffset>();
        a.Server.Antwort = () =>
        {
            anfragen.Add(a.Zeit);
            var (stand, gelesen) = quelle(a.Zeit);
            return FalscherServer.Gut(Helfer.Antwort(ts: stand.ToUnixTimeSeconds(), gelesen: gelesen.ToUnixTimeSeconds()), a.Zeit);
        };
        for (var m = 0; m < minuten; m++)
        {
            a.Zeit = T0.AddMinutes(start + m);
            a.Takt();
            jeMinute?.Invoke(m, DateTimeOffset.FromUnixTimeSeconds(a.Dienst.Einstellungen.Liste!.Ts));
        }
        return anfragen;
    }

    /// <summary>
    /// Bis 1.1.0 wartete der Preisholer starr 61 Minuten. Traf er dabei immer kurz vor dem neuen Stand ein, zeigte er trotz "jede Stunde"
    /// Preise, die bis zu 140 Minuten alt waren.
    /// </summary>
    [Test]
    static void Jede_Stunde_kommt_jeder_neue_Stand()
    {
        foreach (var verzug in new[] { 0, 4, 9 })
            for (var start = 0; start < 60; start += 5)
            {
                var wo = $"Start um :{start:00}, abrufbar {verzug} Minuten nach dem Lesen";
                var staende = new HashSet<DateTimeOffset>();
                var anfragen = Spielen(start, 200, zeit => Quelle(zeit, verzug), (m, gezeigt) =>
                {
                    staende.Add(gezeigt);
                    var zeit = T0.AddMinutes(start + m);
                    // Seit wann gibt es schon etwas Neueres als das, was im Fenster steht?
                    var rueckstand = zeit - (gezeigt.AddHours(1) + Gelesen + M(verzug));
                    Pruefe.Wahr(rueckstand <= M(m < 60 ? 15 : 11), $"{wo}: um {zeit:HH:mm} {rueckstand.TotalMinutes:0} Minuten hinterher");
                });
                Pruefe.Gleich(staende.Count, anfragen.Count, wo + ": jede Anfrage bringt etwas Neues");
                Pruefe.Wahr(anfragen.Zip(anfragen.Skip(1)).All(p => p.Second - p.First >= M(15)), wo + ": Abstand der Anfragen");
            }
    }

    static string Zeiten(List<DateTimeOffset> anfragen) => string.Join(' ', anfragen.Select(z => z.ToString("H:mm", System.Globalization.CultureInfo.InvariantCulture)));

    [Test]
    static void Kommt_der_naechste_Stand_spaeter_folgt_ein_zweiter_Blick()
    {
        // Den Stand von 2:00 liest der Anbieter erst um 2:26 und gibt ihn um 2:30 heraus.
        var spaet = Spielen(30, 300, zeit => zeit >= T0.AddMinutes(135) && zeit < T0.AddMinutes(150) ? Quelle(T0.AddMinutes(90), 4)
            : zeit >= T0.AddMinutes(150) && zeit < T0.AddMinutes(195) ? (T0.AddHours(2), T0.AddMinutes(146)) : Quelle(zeit, 4));
        Pruefe.Gleich("0:30 1:26 2:26 2:41 3:36 4:26 5:26", Zeiten(spaet), "eine Viertelstunde später noch einmal, dann wieder wie sonst");

        // Bleibt er ganz aus, wird nicht immer wieder nachgefragt.
        var aus = Spielen(30, 300, zeit => Quelle(zeit < T0.AddMinutes(90) ? zeit : T0.AddMinutes(90), 4));
        Pruefe.Gleich("0:30 1:26 2:26 2:41 3:42 4:43", Zeiten(aus), "nur ein zweiter Blick");
    }

    [Test]
    static void Nach_einer_Liste_gesperrt_bis_zum_naechsten_Stand()
    {
        var a = Takt.Beginn(T0);
        // Minuten Sperre, wenn der Anbieter die Liste vor so vielen Minuten gelesen hat; der nächste Stand kommt 70 Minuten nach dem Lesen.
        double Sperre(double? gelesenVor, double falscheUhr = 0) =>
            (Takt.Gut(a, gelesenVor is { } m ? T0 + M(falscheUhr - m) : null, T0 + M(falscheUhr)).Wieder - T0).TotalMinutes;
        Pruefe.Gleich(25.0, Sperre(45), "der nächste Stand");
        Pruefe.Gleich(25.0, Sperre(45, falscheUhr: 600), "eine falsche Uhr am PC ändert nichts");
        Pruefe.Gleich(70.0, Sperre(0), "eben erst gelesen");
        Pruefe.Gleich(15.0, Sperre(55), "genau eine Viertelstunde");
        Pruefe.Gleich(15.0, Sperre(69), "er kommt gleich, trotzdem eine Viertelstunde");
        Pruefe.Gleich(15.0, Sperre(84.9), "ein paar Minuten überfällig: zweiter Blick");
        Pruefe.Gleich(61.0, Sperre(85), "länger überfällig");
        Pruefe.Gleich(61.0, Sperre(-0.1), "gelesen in der Zukunft");
        Pruefe.Gleich(61.0, Sperre(null), "ohne Angabe");
    }

    [Test]
    static void Falsche_Uhr_am_PC_aendert_den_Abstand_nicht()
    {
        foreach (var falsch in new[] { -10, 0, 10 })
        {
            var a = new Aufbau().MitAddon().WowAn();
            // So spät ist es beim Anbieter, wenn der PC 0:00 Uhr zeigt.
            var dort = T0.AddHours(falsch);
            var stand = dort.AddHours(-1);
            a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: stand.ToUnixTimeSeconds(), gelesen: (stand + Gelesen).ToUnixTimeSeconds()), dort);
            a.Takt();
            Pruefe.Gleich(T0 + Gelesen + M(10), a.Dienst.Lage.VonSelbstAb, $"der PC geht {falsch} Stunden falsch");
        }
    }

    [Test]
    static void Von_1_1_0_auf_diese_Fassung_kommt_gleich_der_neue_Stand()
    {
        var a = new Aufbau().MitAddon();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 3600));
        File.WriteAllText(a.Einstellungspfad,
            EinstellungenTests.Von110(Helfer.Ts, "2026-12-28T00:16:20+00:00", "2026-12-28T00:16:20+00:00", "2026-12-28T01:17:20+00:00"));
        a.WowAn();
        a.Neustarten();
        Um(a, 31, 0, "eine Viertelstunde Abstand bleibt");
        Pruefe.Gleich("WoW läuft.\nZuletzt nachgesehen um 0:16 Uhr. Nächstes Mal um 0:32 Uhr.", a.Anzeige.Zustand, "Satz");
        Um(a, 31.5, 1, "nicht erst um 1:17");
        Pruefe.Gleich("Preise von heute, 00:00", a.Anzeige.Ueberschrift, "der neue Stand");
    }

    [Test]
    static void Neustart_des_Programms_behaelt_den_Abstand()
    {
        var a = Gestellt(3);
        Um(a, 0, 1, "beim Start");
        a.Neustarten();
        Pruefe.Gleich(3, a.Dienst.Einstellungen.Stunden, "Stufe gespeichert");
        Um(a, 180.9, 1, "vor dem dritten Stand");
        Um(a, 181, 2, "der dritte Stand");
    }

    [Test]
    static void Verstellte_Uhr_aendert_den_Abstand_nicht()
    {
        var a = Gestellt(3);
        Um(a, 0, 1, "beim Start");
        a.Verstellt = TimeSpan.FromHours(10);
        a.Zeit = T0.AddHours(10).AddMinutes(62);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Uhr zehn Stunden vor");
        a.Verstellt = TimeSpan.Zero;

        // Nach einem Neustart des Programms bleibt nur die Uhr; ein Zeitpunkt in der Zukunft taugt nicht.
        a.Neustarten();
        a.Verstellt = TimeSpan.FromHours(-1);
        a.Rechner.Prozesse.Clear();
        a.Zeit = T0.AddHours(-1);
        a.WowAn();
        a.Verstellt = TimeSpan.Zero;
        a.Zeit = T0.AddMinutes(-1);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "noch gesperrt");
        Pruefe.Gleich(a.Dienst.Lage.NaechsteAb, a.Dienst.Lage.VonSelbstAb, "nur die Sperre");
    }

    [Test]
    static void Anderes_Haus_hin_und_zurueck()
    {
        var a = Gestellt(6);
        Um(a, 0, 1, "Allianz");
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        Um(a, 1, 2, "Horde sofort");
        a.Dienst.Waehlen(new HausWahl());
        Um(a, 30, 2, "zurück, Stunde nicht um");
        Um(a, 61, 3, "die Liste ist die der Horde, also nur die Sperre");
        Um(a, 200, 3, "danach wieder der Abstand");
    }

    [Test]
    static void Gescheitertes_Schreiben_zaehlt_nicht_als_Liste()
    {
        var a = Gestellt(3);
        a.WowAus();
        a.MitAddon();
        File.WriteAllText(Helfer.Daten(a.Forever), "alt");
        a.WowAn();
        using (new FileStream(Helfer.Daten(a.Forever), FileMode.Open, FileAccess.Read, FileShare.None))
        {
            Um(a, 0, 1, "holen");
            Pruefe.Wahr(a.Dienst.Einstellungen.Liste is null, "nichts geschrieben");
            Um(a, 60, 1, "noch gesperrt");
            Um(a, 61, 2, "ohne Liste gilt nur die Sperre");
        }
        Um(a, 100, 2, "nachgeschrieben");
        Pruefe.Gleich(T0.AddMinutes(61), a.Dienst.Einstellungen.Liste!.Geholt, "Zeitpunkt der Anfrage, nicht des Schreibens");
        Um(a, 241.9, 2, "gezählt ab der Anfrage");
        Um(a, 242, 3, "der dritte Stand nach der Anfrage");
    }

    [Test]
    static void Umstellen_wirkt_im_naechsten_Takt()
    {
        var a = Gestellt(3);
        Um(a, 0, 1, "beim Start");
        Um(a, 90, 1, "3 Stunden");
        var gemeldet = 0;
        a.Dienst.Geaendert += () => gemeldet++;
        a.Dienst.StundenWaehlen(1);
        Pruefe.Gleich(1, gemeldet, "gemeldet");
        Pruefe.Gleich(1, Einstellungen.Laden(a.Einstellungspfad).Stunden, "gespeichert");
        Um(a, 90.2, 2, "jede Stunde");
        a.Dienst.StundenWaehlen(17);
        Pruefe.Gleich(1, a.Dienst.Einstellungen.Stunden, "unbekannt");
    }

    [Test]
    static void Erste_Liste_sofort_auch_ohne_WoW()
    {
        var a = new Aufbau();
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "erste Liste ohne WoW");
        Pruefe.Wahr(File.Exists(Helfer.Daten(a.Forever)) && File.Exists(Helfer.Toc(a.Forever)), "Addon liegt da");
        Pruefe.Gleich("WoW ist zu. Sobald es startet, sehe ich nach neuen Preisen.", a.Anzeige.Zustand, "kein Neustart nötig");
        a.Zeit = T0.AddHours(5);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "danach nur mit WoW");
        a.WowAn().Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "WoW gestartet");
        Pruefe.Wahr(!a.Dienst.Lage.NeustartAussteht, "Addon war beim Start schon da");
    }

    [Test]
    static void Erste_Liste_haelt_die_Stunde()
    {
        var a = new Aufbau();
        a.Server.Antwort = () => new HttpResponseMessage(HttpStatusCode.InternalServerError);
        a.Takt();
        a.Zeit = T0.AddMinutes(60);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Stunde nicht um");
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Stunde um, Liste fehlt noch");
    }

    [Test]
    static void Nur_Forever_zaehlt_als_WoW()
    {
        var a = new Aufbau().MitAddon();
        a.Rechner.Prozesse.Add(new WowProzess(@"C:\Spiele\World of Warcraft\_retail_\Wow.exe", T0));
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "Retail");
        Pruefe.Wahr(!a.Dienst.Lage.WowLaeuft, "Retail ist kein Forever");
        a.Rechner.Prozesse.Add(new WowProzess(null, null));
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "ohne Pfad im Zweifel ja");
    }

    [Test]
    static void Ohne_WoW_nichts_ausser_von_Hand_und_nur_je_Stunde()
    {
        var a = new Aufbau().MitAddon();
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "WoW zu");
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Jetzt holen");
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Stunde nicht um");
        Pruefe.Wahr(!a.Anzeige.KnopfAktiv, "Knopf gesperrt");
        Pruefe.Gleich("wieder ab 1:01 Uhr", a.Anzeige.Knopfhinweis, "Hinweis");
    }

    [Test]
    static void WoW_startet_und_Stunde_auch_nach_Neustart()
    {
        var a = new Aufbau().MitAddon();
        a.Takt();
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "WoW zu");
        a.WowAn().Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "beim Start von WoW");
        a.Neustarten();
        a.Zeit = T0.AddMinutes(60);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "nach Neustart des Programms");
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Stunde um");
    }

    [Test]
    static void Fehlerantwort_haelt_die_Stunde()
    {
        var a = new Aufbau().WowAn();
        var vermerkt = false;
        a.Server.Antwort = () =>
        {
            vermerkt = File.ReadAllText(a.Einstellungspfad).Contains("eu-B-alliance", StringComparison.Ordinal);
            return new HttpResponseMessage(HttpStatusCode.InternalServerError);
        };
        a.Takt();
        Pruefe.Wahr(vermerkt, "schon vor der Antwort gespeichert");
        a.Zeit = T0.AddMinutes(30);
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "eine Anfrage");
        Pruefe.Gleich("Umbral Market antwortet gerade nicht. Nächster Versuch um 1:01 Uhr.", a.Anzeige.Zustand, "Satz");
        a.Neustarten();
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "auch nach einem Neustart des Programms");
    }

    [Test]
    static void Kaputte_Antwort_behaelt_die_alte_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        var vorher = File.ReadAllText(Helfer.Daten(a.Forever));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 3));
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "gefragt");
        Pruefe.Gleich(vorher, File.ReadAllText(Helfer.Daten(a.Forever)), "alte Datei");
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "alte Anzeige");
    }

    [Test]
    static void Halbe_Liste_behaelt_die_alte_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        var vorher = File.ReadAllText(Helfer.Daten(a.Forever));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 3600, anzahl: 649));
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "gefragt");
        Pruefe.Gleich(vorher, File.ReadAllText(Helfer.Daten(a.Forever)), "alte Datei");
        Pruefe.Gleich(1300, a.Dienst.Einstellungen.Liste!.Anzahl, "alte Anzeige");
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 7200, anzahl: 650));
        a.Zeit = T0.AddMinutes(122);
        a.Takt();
        Pruefe.Gleich(650, a.Dienst.Einstellungen.Liste!.Anzahl, "genau die Hälfte gilt");
    }

    [Test]
    static void Kurze_Liste_gilt_nach_einem_Tag_und_fuer_ein_anderes_Haus()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "anderes Haus");
        a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.Zeit = T0.AddHours(23);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: a.Zeit.ToUnixTimeSeconds()));
        a.Zeit = a.Zeit.AddSeconds(-1);
        a.Takt();
        Pruefe.Gleich(1300, a.Dienst.Einstellungen.Liste!.Anzahl, "kurz vor einem Tag");
        a.Zeit = T0.AddHours(24.5);
        a.Takt();
        Pruefe.Gleich(500, a.Dienst.Einstellungen.Liste!.Anzahl, "nach einem Tag ist es der neue Stand");
    }

    [Test]
    static void Verstellte_Uhr_aendert_die_Stunde_nicht()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Verstellt = TimeSpan.FromHours(2);
        a.Zeit = T0.AddHours(2).AddMinutes(1);
        a.Takt();
        a.Takt(vonHand: true);
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Uhr zwei Stunden vor, vergangen ist eine Minute");
        Pruefe.Gleich("wieder ab 3:01 Uhr", a.Anzeige.Knopfhinweis, "Uhrzeit nach der neuen Uhr");
        a.Verstellt = TimeSpan.FromHours(-5);
        a.Zeit = T0.AddHours(-5).AddMinutes(61);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "Uhr fünf Stunden nach, die Stunde ist um");
        a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.ConnectionError);
        a.Zeit = a.Zeit.AddMinutes(61);
        a.Takt();
        a.Zeit = a.Zeit.AddMinutes(4.9);
        a.Takt();
        Pruefe.Gleich(3, a.Server.Anfragen.Count, "ohne Netz fünf Minuten");
        a.Zeit = a.Zeit.AddMinutes(0.1);
        a.Takt();
        Pruefe.Gleich(4, a.Server.Anfragen.Count, "ohne Netz nach fünf Minuten");
    }

    [Test]
    static void Ohne_Einstellungen_gilt_der_Stand_der_Datei()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(anzahl: 1300));
        a.Takt();
        a.WowAus();
        File.Delete(a.Einstellungspfad);
        a.Neustarten();
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "keine neue Anfrage");
        Pruefe.Gleich("Preise von gestern, 23:00", a.Anzeige.Ueberschrift, "Überschrift");
        Pruefe.Gleich("1.300 Gegenstände - EU, Normal, Allianz", a.Anzeige.Unterzeile, "Unterzeile");
    }

    [Test]
    static void Verdrehte_Einstellungsdatei_haelt_nichts_auf()
    {
        var a = new Aufbau().WowAn();
        File.WriteAllText(a.Einstellungspfad,
            "{\"Anfragen\":{\"eu-B-alliance\":{\"Zeit\":\"2026-12-28T00:00:00+00:00\",\"Wieder\":\"9999-12-31T23:59:59.5+00:00\"}}}");
        a.Neustarten();
        Pruefe.Gleich("Noch keine Preise", a.Anzeige.Ueberschrift, "Fenster geht auf");
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "und holt");
    }

    [Test]
    static void Kein_Netz_fuenf_Minuten()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => throw new HttpRequestException(HttpRequestError.NameResolutionError);
        a.Takt();
        Pruefe.Gleich("Kein Netz. Nächster Versuch um 0:05 Uhr.", a.Anzeige.Zustand, "Satz");
        a.Zeit = T0.AddMinutes(4);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "vor fünf Minuten");
        a.Zeit = T0.AddMinutes(5);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort());
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "nach fünf Minuten");
        Pruefe.Wahr(File.Exists(Helfer.Daten(a.Forever)), "geschrieben");
    }

    [Test]
    static void Gebremst_mit_429()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () =>
        {
            var r = new HttpResponseMessage(HttpStatusCode.TooManyRequests);
            r.Headers.TryAddWithoutValidation("Retry-After", "7200");
            return r;
        };
        a.Takt();
        a.Zeit = T0.AddMinutes(90);
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "Retry-After gilt");
        a.Zeit = T0.AddHours(2);
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "danach");
    }

    [Test]
    static void Zwei_Haeuser_je_eine_Stunde()
    {
        var a = new Aufbau().WowAn();
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "zweites Haus sofort");
        a.Dienst.Waehlen(new HausWahl());
        a.Takt(vonHand: true);
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "erstes Haus noch gesperrt");
    }

    [Test]
    static void Haus_aus_dem_Spielstand()
    {
        var a = new Aufbau().WowAn();
        Helfer.Spielstand(a.Forever, "GEHEIM", "[\"ahHome\"] = { [\"faction\"] = \"horde\", }", DateTime.UtcNow);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus));
        a.Takt();
        Pruefe.Wahr(a.Server.Anfragen[0].RequestUri!.Query.EndsWith("faction=horde", StringComparison.Ordinal), "Horde");
        Pruefe.Wahr(!File.ReadAllText(a.Einstellungspfad).Contains("GEHEIM", StringComparison.Ordinal), "kein Kontoname gespeichert");
    }

    [Test]
    static void Kein_SoftGuider_keine_Anfrage()
    {
        var a = new Aufbau().WowAn();
        File.Delete(Addonordner.SoftGuiderToc(a.Forever));
        a.Takt(vonHand: true);
        Pruefe.Gleich(0, a.Server.Anfragen.Count, "keine Anfrage");
        Pruefe.Gleich("Der SoftGuider ist nicht zu finden. Wähle unter Erweitert deinen WoW-Ordner.", a.Anzeige.Zustand, "Satz");
        Pruefe.Wahr(!a.Anzeige.KnopfAktiv, "Knopf");
    }

    [Test]
    static void Gesperrte_Datei_wird_ohne_neue_Anfrage_nachgeholt()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Zeit = T0.AddMinutes(61);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(zusatz: "[\"a\",5,7,\"\"]"));
        using (new FileStream(Helfer.Daten(a.Forever), FileMode.Open, FileAccess.Read, FileShare.None))
        {
            a.Takt();
            Pruefe.Gleich("Die Preisdatei lässt sich nicht schreiben. Ich versuche es gleich noch einmal.", a.Anzeige.Zustand, "Satz");
        }
        a.Takt();
        Pruefe.Gleich(2, a.Server.Anfragen.Count, "keine dritte Anfrage");
        Pruefe.Gleich(501, a.Dienst.Einstellungen.Liste!.Anzahl, "nachgeholt");
        Pruefe.Wahr(File.ReadAllText(Helfer.Daten(a.Forever)).Contains("\n7:5\n", StringComparison.Ordinal), "Datei neu");
    }

    [Test]
    static void Erstes_Mal_dann_reload()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        Pruefe.Gleich("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", a.Anzeige.Zustand, "erstes Mal");
        a.Neustarten();
        a.Takt();
        Pruefe.Gleich("Fertig. Starte WoW einmal ganz neu, dann stehen die Preise im SoftGuider.", a.Anzeige.Zustand, "auch nach Neustart des Programms");
        a.WowAus();
        a.Takt();
        Pruefe.Gleich("WoW ist zu. Sobald es startet, sehe ich nach neuen Preisen.", a.Anzeige.Zustand, "zu");
        a.Zeit = T0.AddMinutes(10);
        a.WowAn().Takt();
        Pruefe.Gleich("WoW läuft.\nZuletzt nachgesehen um 0:00 Uhr. Nächstes Mal um 1:01 Uhr.", a.Anzeige.Zustand, "neu gestartet");
        a.Zeit = T0.AddMinutes(61);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(ts: Helfer.Ts + 3600));
        a.Takt();
        Pruefe.Gleich("Neue Preise sind da. Sie gelten nach /reload oder dem nächsten Einloggen.\nZuletzt nachgesehen um 1:01 Uhr. Nächstes Mal um 2:02 Uhr.", a.Anzeige.Zustand, "reload");
    }

    [Test]
    static void Nach_reload_sind_die_Preise_nicht_mehr_neu()
    {
        var a = new Aufbau().MitAddon().WowAn();
        Helfer.Spielstand(a.Forever, "EINS", "", T0.AddHours(-1).UtcDateTime);
        a.Takt();
        a.Zeit = T0.AddMinutes(10);
        a.Takt();
        Pruefe.Wahr(a.Dienst.Lage.NeuePreise, "geholt, WoW hat noch nicht neu geladen");
        // Beim /reload speichert WoW, dann liest es alle Addons neu.
        Helfer.Spielstand(a.Forever, "EINS", "", T0.AddMinutes(10).UtcDateTime);
        a.Takt();
        Pruefe.Wahr(!a.Dienst.Lage.NeuePreise, "nach /reload");
        Pruefe.Gleich("WoW läuft.\nZuletzt nachgesehen um 0:00 Uhr. Nächstes Mal um 1:01 Uhr.", a.Anzeige.Zustand, "Satz");

        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Gleich("WoW läuft.\nUm 1:01 Uhr gab es noch nichts Neues. Nächstes Mal um 2:02 Uhr.", a.Anzeige.Zustand, "derselbe Stand noch einmal");
        a.Zeit = T0.AddMinutes(122);
        a.Server.Antwort = () => FalscherServer.Gut(Helfer.Antwort(a.Dienst.Haus, ts: Helfer.Ts + 3600));
        a.Takt();
        Pruefe.Wahr(a.Dienst.Lage is { NeuePreise: true, NichtsNeues: false }, "ein neuer Stand");
        a.Takt();
        Pruefe.Wahr(a.Dienst.Lage.NeuePreise, "bleibt bis zum nächsten /reload");

        // Derselbe Zeitpunkt in einem anderen Haus sind trotzdem neue Preise.
        Helfer.Spielstand(a.Forever, "EINS", "", T0.AddMinutes(122).UtcDateTime);
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        a.Takt();
        Pruefe.Wahr(a.Dienst.Lage is { NeuePreise: true, NichtsNeues: false }, "anderes Haus");
    }

    [Test]
    static void Nichts_Neues_gilt_nur_fuer_dieses_Haus()
    {
        var a = new Aufbau().MitAddon().WowAn();
        a.Takt();
        a.Zeit = T0.AddMinutes(61);
        a.Takt();
        Pruefe.Wahr(a.Dienst.Lage.NichtsNeues, "derselbe Stand noch einmal");
        a.Dienst.Waehlen(new HausWahl(Fraktion: "horde"));
        Pruefe.Wahr(!a.Dienst.Lage.NichtsNeues, "nach dem Wechsel");
    }

    [Test]
    static void Vor_WoW_geholte_Preise_liest_es_beim_Einloggen()
    {
        var a = new Aufbau();
        a.Takt();
        Pruefe.Gleich(1, a.Server.Anfragen.Count, "das erste Mal auch ohne WoW");
        a.Zeit = T0.AddMinutes(1);
        a.WowAn().Takt();
        Pruefe.Wahr(!a.Dienst.Lage.NeuePreise, "kein /reload nötig");
    }

    [Test]
    static void Neustart_von_WoW_zwischen_zwei_Takten()
    {
        var a = new Aufbau().WowAn();
        a.Takt();
        a.Zeit = T0.AddMinutes(1);
        a.WowAn().Takt();
        Pruefe.Wahr(!a.Dienst.Lage.NeustartAussteht && !a.Dienst.Lage.NeuePreise, "neue Startzeit erkannt");
    }
}

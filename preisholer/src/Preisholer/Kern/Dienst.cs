// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;

namespace Preisholer.Kern;

/// <summary>
/// Hält alles zusammen. Alle Methoden laufen auf demselben Faden (im Programm der Oberflächen-Faden); nur Abruf, Prüfen
/// und Schreiben gehen in den Hintergrund.
/// </summary>
public sealed class Dienst
{
    private readonly string _einstellungspfad;
    private readonly IRechner _rechner;
    private readonly Abruf _abruf;
    private readonly Func<DateTimeOffset> _uhr;
    private readonly Action<TimeSpan>? _warten;
    private readonly Func<TimeSpan> _laufzeit;
    private readonly Dictionary<string, TimeSpan> _sperren = [];
    private readonly Faecherwache _faecher;
    private Nachschubstand _nachschub;
    private TimeSpan _geschrieben;
    private bool _beschaeftigt;
    private bool _holt;
    private bool _wowLaeuft;
    private bool _neuePreise;
    private bool _nichtsNeues;
    private DateTime? _gespeichert;
    private DateTimeOffset? _wowStart;
    private DateTimeOffset? _wowSeit;
    private TimeSpan? _naechsterNach;
    private Stoerung _stoerung;
    private Abholung? _ungeschrieben;

    /// <summary>Eine geholte Liste mit ihrer Anfrage und deren Beginn nach der Laufzeit.</summary>
    private sealed record Abholung(Preisliste Liste, Anfrage Anfrage, TimeSpan Beginn);

    /// <param name="laufzeit">Seit dem Start des Rechners vergangene Zeit, Ruhezustand eingerechnet.</param>
    public Dienst(string einstellungspfad, IRechner rechner, Abruf abruf, Func<DateTimeOffset> uhr,
        Action<TimeSpan>? warten = null, Func<TimeSpan>? laufzeit = null)
    {
        _einstellungspfad = einstellungspfad;
        _rechner = rechner;
        _abruf = abruf;
        _uhr = uhr;
        _warten = warten;
        _laufzeit = laufzeit ?? (() => Stopwatch.GetElapsedTime(0));
        _faecher = new Faecherwache(warten);
        Einstellungen = Einstellungen.Laden(einstellungspfad);
        Erkannt = Haus.Vorgabe;
    }

    public event Action? Geaendert;

    public Einstellungen Einstellungen { get; }

    public string? Ordner { get; private set; }

    /// <summary>Das aus dem Spielstand erkannte Haus, ohne die feste Wahl.</summary>
    public Haus Erkannt { get; private set; }

    public HausWahl Wahl => new(Einstellungen.Region, Einstellungen.Satz, Einstellungen.Fraktion);

    public Haus Haus => Wahl.Auf(Erkannt);

    public Lage Lage => new(
        Ordner is not null,
        _wowLaeuft,
        _holt,
        Einstellungen.NeustartSeit is not null,
        _neuePreise,
        _stoerung,
        NaechsteAb(Haus),
        VonSelbstAb(Haus),
        Einstellungen.Liste,
        Haus,
        Einstellungen.Anfragen.GetValueOrDefault(Haus.Schluessel)?.Zeit,
        _nichtsNeues,
        _nachschub);

    public void Waehlen(HausWahl wahl)
    {
        ArgumentNullException.ThrowIfNull(wahl);
        Einstellungen.Region = Haus.Pruefen(Haus.Regionen, wahl.Region);
        Einstellungen.Satz = Haus.Pruefen(Haus.Saetze, wahl.Satz);
        Einstellungen.Fraktion = Haus.Pruefen(Haus.Fraktionen, wahl.Fraktion);
        _stoerung = Stoerung.Keine;
        _nichtsNeues = false;
        Speichern();
        Geaendert?.Invoke();
    }

    public void StundenWaehlen(int stunden)
    {
        Einstellungen.Stunden = Takt.Pruefen(stunden);
        Speichern();
        Geaendert?.Invoke();
    }

    /// <summary>Von Hand gewählter Ordner; false, wenn dort kein SoftGuider liegt.</summary>
    public bool OrdnerWaehlen(string ordner)
    {
        if (Wowordner.AusWahl(ordner) is not { } gefunden) return false;
        Ordner = gefunden;
        Einstellungen.WowOrdner = gefunden;
        Speichern();
        Geaendert?.Invoke();
        return true;
    }

    /// <summary>Ein Schritt des Takts, oder "Jetzt holen" mit <paramref name="vonHand"/>. Nie zwei zugleich.</summary>
    public async Task TaktAsync(bool vonHand = false)
    {
        if (_beschaeftigt) return;
        _beschaeftigt = true;
        try
        {
            var prozesse = Wowordner.NurForever(_rechner.WowProzesse());
            WowNachsehen(prozesse);
            OrdnerNachsehen(prozesse);
            await NachschubNachsehenAsync();
            Geaendert?.Invoke();
            if (Ordner is null) return;

            var haus = Haus;
            // Die allererste Liste kommt sofort: WoW nimmt ein neues Addon nur auf, wenn es beim Start schon da liegt.
            var faellig = ((vonHand || Addonordner.Fehlt(Ordner)) && NaechsteAb(haus) is null)
                || (_wowLaeuft && VonSelbstAb(haus) <= _uhr());
            if (_ungeschrieben is { } offen)
            {
                // Eine fertige Liste wird ohne neue Anfrage noch einmal geschrieben.
                if (offen.Liste.Haus == haus && !faellig)
                {
                    await SchreibenAsync(Ordner, offen);
                    return;
                }
                _ungeschrieben = null;
                _stoerung = Stoerung.Keine;
            }
            if (faellig) await HolenAsync(Ordner, haus);
        }
        finally
        {
            _beschaeftigt = false;
            Geaendert?.Invoke();
        }
    }

    /// <summary>Ab wann für das Haus wieder gefragt werden darf; null, wenn sofort.</summary>
    private DateTimeOffset? NaechsteAb(Haus haus)
    {
        var jetzt = _uhr();
        // Was in diesem Lauf gefragt wurde, misst die Laufzeit: Eine umgestellte Uhr ändert die Stunde nicht.
        if (_sperren.TryGetValue(haus.Schluessel, out var bis))
            return bis - _laufzeit() is var rest && rest > TimeSpan.Zero ? jetzt + rest : null;
        return Takt.NaechsteAb(Einstellungen.Anfragen.GetValueOrDefault(haus.Schluessel), jetzt);
    }

    /// <summary>Ab wann beim Spielen von selbst gefragt wird; null heißt erst beim nächsten Start von WoW.</summary>
    private DateTimeOffset? VonSelbstAb(Haus haus)
    {
        var jetzt = _uhr();
        var sperre = NaechsteAb(haus);
        // Nach einem Fehlversuch geht es weiter, sobald die Sperre um ist, egal was eingestellt ist.
        if (_stoerung is Stoerung.KeinNetz or Stoerung.Server) return sperre ?? jetzt;
        var gespielt = _wowSeit is { } seit && jetzt > seit ? jetzt - seit : TimeSpan.Zero;
        return Takt.VonSelbstAb(sperre, BisNeu(haus, jetzt), gespielt, Einstellungen.Stunden, jetzt);
    }

    /// <summary>
    /// Wie lange noch, bis es zur geschriebenen Liste dieses Hauses den nächsten Stand gibt; negativ: so lange schon. Null, wenn es
    /// keine gibt oder der Zeitpunkt nicht taugt.
    /// </summary>
    private TimeSpan? BisNeu(Haus haus, DateTimeOffset jetzt)
    {
        if (Einstellungen.Liste is not { } l || l.Haus != haus) return null;
        // In diesem Lauf geschrieben: Die Laufzeit misst, eine umgestellte Uhr ändert nichts.
        if (_naechsterNach is { } nach) return nach - _laufzeit();
        return l.Geholt is { } geholt && jetzt >= geholt ? l.NaechsterAb - jetzt : null;
    }

    private void Vermerken(Haus haus, Anfrage anfrage, TimeSpan beginn)
    {
        Einstellungen.Anfragen[haus.Schluessel] = anfrage;
        _sperren[haus.Schluessel] = beginn + (anfrage.Wieder - anfrage.Zeit);
        Speichern();
    }

    /// <summary>Weniger als halb so viel wie in der letzten Liste ist eine halbe Antwort. Nach einem Tag ist es der neue Stand.</summary>
    private int Mindestens(Haus haus, DateTimeOffset jetzt) =>
        Einstellungen.Liste is { } l && l.Haus == haus && Math.Abs(jetzt.ToUnixTimeSeconds() - l.Ts) < 86400 ? l.Anzahl / 2 : 0;

    private void WowNachsehen(IReadOnlyList<WowProzess> prozesse)
    {
        var start = prozesse.Count == 0 ? null : prozesse.Min(p => p.Start);
        // Neu gestartetes WoW hat die Preise schon beim Einloggen gelesen.
        if (prozesse.Count == 0 || (start is not null && _wowStart is not null && start != _wowStart)) _neuePreise = false;
        _wowLaeuft = prozesse.Count > 0;
        _wowStart = start;
        // Ohne Startzeit von Windows zählt, wann WoW zuerst gesehen wurde.
        _wowSeit = _wowLaeuft ? start ?? _wowSeit ?? _uhr() : null;
        if (Einstellungen.NeustartSeit is { } seit && (!_wowLaeuft || start > seit))
        {
            Einstellungen.NeustartSeit = null;
            Speichern();
        }
    }

    private void OrdnerNachsehen(IReadOnlyList<WowProzess> prozesse)
    {
        Ordner = Wowordner.Finden(Einstellungen.WowOrdner, _rechner, prozesse);
        if (Ordner is null) return;
        Erkannt = Spielstand.Lesen(Ordner).Auf(Haus.Vorgabe);
        Einstellungen.Liste ??= Addonordner.Stand(Ordner);
        // Seit dem Schreiben hat WoW gespeichert, also neu geladen oder ausgeloggt: Damit sind die neuen Preise im Spiel.
        if (_neuePreise && Spielstand.Gespeichert(Ordner) != _gespeichert) _neuePreise = false;
        if (Einstellungen.WowOrdner == Ordner) return;
        Einstellungen.WowOrdner = Ordner;
        Speichern();
    }

    private async Task NachschubNachsehenAsync()
    {
        _nachschub = await _faecher.NachsehenAsync(Ordner, _wowSeit);
        // Holt der SoftGuider die Preise selbst, ist nach der Frist nichts mehr zu melden.
        if (_nachschub == Nachschubstand.Bereit && _laufzeit() - _geschrieben >= Takt.Uebernahme) _neuePreise = false;
    }

    private async Task HolenAsync(string ordner, Haus haus)
    {
        var jetzt = _uhr();
        var beginn = _laufzeit();
        var begonnen = Takt.Beginn(jetzt);
        var mindestens = Mindestens(haus, jetzt);
        Vermerken(haus, begonnen, beginn);
        _holt = true;
        _stoerung = Stoerung.Keine;
        Geaendert?.Invoke();
        try
        {
            var (ergebnis, liste) = await Task.Run(async () =>
            {
                var r = await _abruf.HolenAsync(haus).ConfigureAwait(false);
                if (r.Art != Abrufart.Gut) return (r, (Preisliste?)null);
                try
                {
                    return (r, Preisliste.Lesen(r.Daten, haus, jetzt, mindestens));
                }
                catch (PreislisteUngueltigException)
                {
                    return (r with { Art = Abrufart.Server, Daten = null }, null);
                }
            });
            if (liste is not null)
            {
                begonnen = Takt.Gut(begonnen, liste.Gelesen, ergebnis.Serverzeit ?? jetzt);
                Vermerken(haus, begonnen, beginn);
                await SchreibenAsync(ordner, new Abholung(liste, begonnen, beginn));
                return;
            }
            if (ergebnis.Art == Abrufart.KeinNetz)
            {
                _stoerung = Stoerung.KeinNetz;
                Vermerken(haus, Takt.KeineVerbindung(begonnen), beginn);
            }
            else
            {
                _stoerung = Stoerung.Server;
                if (ergebnis.RetryAfter is { } warten) Vermerken(haus, Takt.Gebremst(begonnen, _uhr(), warten), beginn);
            }
        }
        finally
        {
            _holt = false;
        }
    }

    private async Task SchreibenAsync(string ordner, Abholung abholung)
    {
        var (liste, anfrage, beginn) = abholung;
        var naechste = Takt.Geplant(anfrage.Wieder, Einstellungen.Stunden);
        var ergebnis = await Task.Run(() => Addonordner.Schreiben(ordner, liste, naechste, _warten));
        switch (ergebnis)
        {
            case Schreibergebnis.Geschrieben or Schreibergebnis.NeuAngelegt:
                _ungeschrieben = null;
                _stoerung = Stoerung.Keine;
                _nichtsNeues = Einstellungen.Liste is { } vorige && vorige.Haus == liste.Haus && vorige.Ts == liste.Ts;
                Einstellungen.Liste = new Listenstand(liste.Ts, liste.Gegenstaende.Count, liste.Haus, anfrage.Zeit, anfrage.Wieder);
                _naechsterNach = beginn + (anfrage.Wieder - anfrage.Zeit);
                if (ergebnis == Schreibergebnis.NeuAngelegt && _wowLaeuft) Einstellungen.NeustartSeit = _uhr();
                if (!_nichtsNeues)
                {
                    _neuePreise = _wowLaeuft;
                    _geschrieben = _laufzeit();
                    _gespeichert = Spielstand.Gespeichert(ordner);
                }
                Speichern();
                break;
            case Schreibergebnis.Fehlgeschlagen:
                _ungeschrieben = abholung;
                _stoerung = Stoerung.Schreiben;
                break;
            default:
                _ungeschrieben = abholung;
                Ordner = null;
                break;
        }
    }

    private void Speichern() => Einstellungen.Speichern(_einstellungspfad);
}

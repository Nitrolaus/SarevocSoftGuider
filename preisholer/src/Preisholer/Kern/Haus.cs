// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
namespace Preisholer.Kern;

/// <summary>Ein Auktionshaus: Region, Realm-Art (set) und Fraktion, so wie die Schnittstelle sie nennt.</summary>
public sealed record Haus(string Region, string Satz, string Fraktion)
{
    public static readonly Haus Vorgabe = new("eu", "B", "alliance");

    /// <summary>Die erlaubten Werte mit ihrem Namen. Nur sie kommen je in eine Adresse oder eine Datei.</summary>
    public static IReadOnlyList<(string Wert, string Name)> Regionen { get; } = [("eu", "EU"), ("us", "US")];
    public static IReadOnlyList<(string Wert, string Name)> Saetze { get; } =
        [("B", "Normal"), ("A", "PvP"), ("D", "Rollenspiel"), ("E", "Rollenspiel-PvP")];
    public static IReadOnlyList<(string Wert, string Name)> Fraktionen { get; } = [("alliance", "Allianz"), ("horde", "Horde")];

    public static string? Pruefen(IReadOnlyList<(string Wert, string Name)> liste, string? wert) =>
        liste.Any(e => e.Wert == wert) ? wert : null;

    public static string NameVon(IReadOnlyList<(string Wert, string Name)> liste, string wert) =>
        liste.FirstOrDefault(e => e.Wert == wert).Name ?? wert;

    public bool Gueltig => Pruefen(Regionen, Region) is not null && Pruefen(Saetze, Satz) is not null && Pruefen(Fraktionen, Fraktion) is not null;

    public string Schluessel => $"{Region}-{Satz}-{Fraktion}";

    public string Text => $"{NameVon(Regionen, Region)}, {NameVon(Saetze, Satz)}, {NameVon(Fraktionen, Fraktion)}";
}

/// <summary>Teilangabe zu einem Haus: aus dem Spielstand erkannt oder von Hand fest gewählt. Fehlendes bleibt null.</summary>
public sealed record HausWahl(string? Region = null, string? Satz = null, string? Fraktion = null)
{
    /// <summary>Ersetzt in <paramref name="basis"/> Feld für Feld, was hier gültig angegeben ist.</summary>
    public Haus Auf(Haus basis) => new(
        Haus.Pruefen(Haus.Regionen, Region) ?? basis.Region,
        Haus.Pruefen(Haus.Saetze, Satz) ?? basis.Satz,
        Haus.Pruefen(Haus.Fraktionen, Fraktion) ?? basis.Fraktion);
}

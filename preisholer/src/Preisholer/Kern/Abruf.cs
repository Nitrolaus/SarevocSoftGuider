// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Net;
using System.Net.Http;

namespace Preisholer.Kern;

public enum Abrufart
{
    Gut,
    /// <summary>Es kam gar keine Verbindung zustande.</summary>
    KeinNetz,
    /// <summary>Der Server antwortet nicht brauchbar.</summary>
    Server,
}

/// <param name="Serverzeit">Die Uhr des Anbieters bei seiner Antwort.</param>
public sealed record Abrufergebnis(Abrufart Art, byte[]? Daten = null, TimeSpan? RetryAfter = null, DateTimeOffset? Serverzeit = null);

/// <summary>Die eine Anfrage an Umbral Market: ohne Anmeldung, ohne Kennung, ohne Weiterleitung.</summary>
public sealed class Abruf : IDisposable
{
    public const string Kennzeichen = "Preisholer/1.2 (WoW Forever price loader)";
    public const int Hoechstgroesse = 24 * 1024 * 1024;
    public static readonly TimeSpan Zeitlimit = TimeSpan.FromSeconds(60);

    private readonly HttpClient _client;

    public Abruf(HttpMessageHandler? handler = null)
    {
        _client = new HttpClient(handler ?? Vorgabe(), disposeHandler: true) { Timeout = System.Threading.Timeout.InfiniteTimeSpan };
    }

    public static SocketsHttpHandler Vorgabe() => new()
    {
        AllowAutoRedirect = false,
        AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Brotli,
        UseCookies = false,
        ActivityHeadersPropagator = null,
    };

    public static Uri Adresse(Haus haus)
    {
        ArgumentNullException.ThrowIfNull(haus);
        if (!haus.Gueltig) throw new ArgumentException("Unbekanntes Haus.", nameof(haus));
        return new Uri($"https://umbralmarket.com/api/forever/v1/items?region={haus.Region}&set={haus.Satz}&faction={haus.Fraktion}");
    }

    public async Task<Abrufergebnis> HolenAsync(Haus haus)
    {
        using var anfrage = new HttpRequestMessage(HttpMethod.Get, Adresse(haus));
        anfrage.Headers.TryAddWithoutValidation("User-Agent", Kennzeichen);
        using var ende = new CancellationTokenSource(Zeitlimit);
        try
        {
            using var antwort = await _client.SendAsync(anfrage, HttpCompletionOption.ResponseHeadersRead, ende.Token).ConfigureAwait(false);
            if (antwort.StatusCode != HttpStatusCode.OK)
            {
                var bremse = antwort.StatusCode == HttpStatusCode.TooManyRequests ? antwort.Headers.RetryAfter : null;
                var warten = bremse?.Delta ?? (bremse?.Date is { } bis ? bis - DateTimeOffset.UtcNow : null);
                return new Abrufergebnis(Abrufart.Server, RetryAfter: warten);
            }
            using var strom = await antwort.Content.ReadAsStreamAsync(ende.Token).ConfigureAwait(false);
            using var puffer = new MemoryStream();
            var stueck = new byte[81920];
            int gelesen;
            while ((gelesen = await strom.ReadAsync(stueck, ende.Token).ConfigureAwait(false)) > 0)
            {
                if (puffer.Length + gelesen > Hoechstgroesse) return new Abrufergebnis(Abrufart.Server);
                puffer.Write(stueck, 0, gelesen);
            }
            return new Abrufergebnis(Abrufart.Gut, puffer.ToArray(), Serverzeit: antwort.Headers.Date);
        }
        catch (HttpRequestException e) when (e.HttpRequestError is HttpRequestError.NameResolutionError or HttpRequestError.ConnectionError)
        {
            return new Abrufergebnis(Abrufart.KeinNetz);
        }
        // InvalidOperationException: So meldet BrotliStream eine kaputt gepackte Antwort.
        catch (Exception e) when (e is HttpRequestException or IOException or OperationCanceledException or InvalidDataException
            or InvalidOperationException)
        {
            return new Abrufergebnis(Abrufart.Server);
        }
    }

    public void Dispose() => _client.Dispose();
}

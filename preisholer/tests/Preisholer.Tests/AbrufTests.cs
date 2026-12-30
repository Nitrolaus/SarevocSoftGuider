// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.IO.Compression;
using System.Net;
using System.Net.Http;
using Preisholer.Kern;

namespace Preisholer.Tests;

internal static class AbrufTests
{
    static Abrufergebnis Holen(FalscherServer server, Haus? haus = null)
    {
        using var abruf = new Abruf(server);
        return abruf.HolenAsync(haus ?? Haus.Vorgabe).GetAwaiter().GetResult();
    }

    [Test]
    static void Adresse_und_User_Agent()
    {
        var server = new FalscherServer();
        Pruefe.Gleich(Abrufart.Gut, Holen(server, new Haus("us", "E", "horde")).Art, "Art");
        var anfrage = server.Anfragen.Single();
        Pruefe.Gleich(HttpMethod.Get, anfrage.Method, "GET");
        Pruefe.Gleich("https://umbralmarket.com/api/forever/v1/items?region=us&set=E&faction=horde", anfrage.RequestUri!.AbsoluteUri, "Adresse");
        Pruefe.Gleich("User-Agent: Preisholer/1.3 (WoW Forever price loader)", server.Kopfzeilen.Single(),
            "nur der User-Agent");
    }

    [Test]
    static void Keine_Weiterleitung_keine_Cookies()
    {
        using var handler = Abruf.Vorgabe();
        Pruefe.Wahr(!handler.AllowAutoRedirect && !handler.UseCookies, "Vorgabe");
        Pruefe.Gleich(DecompressionMethods.GZip | DecompressionMethods.Brotli, handler.AutomaticDecompression, "gzip und br");
        var server = new FalscherServer { Antwort = () => new HttpResponseMessage(HttpStatusCode.Found) };
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "Weiterleitung ist ein Fehler");
    }

    [Test]
    static void Zu_gross_500_und_kein_Netz()
    {
        var server = new FalscherServer { Antwort = () => FalscherServer.Gut(new byte[Abruf.Hoechstgroesse + 1]) };
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "zu groß");
        server.Antwort = () => FalscherServer.Gut(new byte[Abruf.Hoechstgroesse]);
        Pruefe.Gleich(Abrufart.Gut, Holen(server).Art, "genau die Grenze");
        server.Antwort = () => new HttpResponseMessage(HttpStatusCode.InternalServerError);
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "500");
        server.Antwort = () => throw new HttpRequestException(HttpRequestError.NameResolutionError);
        Pruefe.Gleich(Abrufart.KeinNetz, Holen(server).Art, "DNS");
        server.Antwort = () => throw new HttpRequestException(HttpRequestError.ConnectionError);
        Pruefe.Gleich(Abrufart.KeinNetz, Holen(server).Art, "verweigert");
        server.Antwort = () => throw new HttpRequestException(HttpRequestError.ResponseEnded);
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "abgebrochen");
        server.Antwort = () => throw new TaskCanceledException();
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "Zeitlimit");
        server.Antwort = () => Gepackt(s => new BrotliStream(s, CompressionMode.Decompress));
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "kaputtes Brotli");
        server.Antwort = () => Gepackt(s => new GZipStream(s, CompressionMode.Decompress));
        Pruefe.Gleich(Abrufart.Server, Holen(server).Art, "kaputtes gzip");
    }

    static HttpResponseMessage Gepackt(Func<Stream, Stream> packer) =>
        new(HttpStatusCode.OK) { Content = new StreamContent(packer(new MemoryStream([0xff, 0xfe, 0xfd, 0xfc, 0xfb, 0xfa, 0xf9, 0xf8]))) };

    [Test]
    static void Uhr_des_Anbieters()
    {
        var zeit = Helfer.Jetzt.AddSeconds(7);
        Pruefe.Gleich(zeit, Holen(new FalscherServer { Antwort = () => FalscherServer.Gut(Helfer.Antwort(), zeit) }).Serverzeit, "aus dem Kopf der Antwort");
        Pruefe.Gleich(null, Holen(new FalscherServer()).Serverzeit, "ohne Angabe");
    }

    [Test]
    static void Retry_After()
    {
        var server = new FalscherServer
        {
            Antwort = () =>
            {
                var r = new HttpResponseMessage(HttpStatusCode.TooManyRequests);
                r.Headers.TryAddWithoutValidation("Retry-After", "7200");
                return r;
            },
        };
        Pruefe.Gleich(TimeSpan.FromHours(2), Holen(server).RetryAfter, "Sekunden");
    }
}

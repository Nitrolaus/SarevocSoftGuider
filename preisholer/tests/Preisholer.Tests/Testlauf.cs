// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
using System.Diagnostics;
using System.Globalization;
using System.Reflection;

namespace Preisholer.Tests;

/// <summary>Markiert eine statische Testmethode. Sie wirft bei Fehlschlag, sonst gilt sie als bestanden.</summary>
[AttributeUsage(AttributeTargets.Method)]
internal sealed class TestAttribute : Attribute;

/// <summary>Fehlschlag eines Tests mit lesbarer Meldung.</summary>
#pragma warning disable CA1032 // Nur für den Testlauf; die Standardkonstruktoren braucht hier niemand.
internal sealed class PruefungException(string meldung) : Exception(meldung);
#pragma warning restore CA1032

/// <summary>Kleine Prüfhilfen, damit kein Testframework nachgeladen werden muss.</summary>
internal static class Pruefe
{
    public static void Wahr(bool bedingung, string was)
    {
        if (!bedingung) throw new PruefungException("Erwartet wahr: " + was);
    }

    public static void Gleich<T>(T erwartet, T tatsaechlich, string was)
    {
        if (!EqualityComparer<T>.Default.Equals(erwartet, tatsaechlich))
            throw new PruefungException($"{was}: erwartet <{erwartet}>, war <{tatsaechlich}>");
    }
}

/// <summary>Findet alle [Test]-Methoden per Reflection und führt sie aus. Optional Filter über Namensteil.</summary>
internal static class Testlauf
{
    public static int Ausfuehren(string[] args)
    {
        CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;
        var filter = args.FirstOrDefault(a => !a.StartsWith('-'));
        var tests = typeof(Testlauf).Assembly.GetTypes()
            .SelectMany(t => t.GetMethods(BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static))
            .Where(m => m.GetCustomAttribute<TestAttribute>() is not null)
            .Where(m => filter is null || $"{m.DeclaringType!.Name}.{m.Name}".Contains(filter, StringComparison.OrdinalIgnoreCase))
            .OrderBy(m => m.DeclaringType!.Name, StringComparer.Ordinal).ThenBy(m => m.Name, StringComparer.Ordinal)
            .ToList();

        Ablage.Leeren();
        int bestanden = 0, fehlgeschlagen = 0;
        var uhr = Stopwatch.StartNew();
        foreach (var m in tests)
        {
            var name = $"{m.DeclaringType!.Name}.{m.Name}";
            var dauer = Stopwatch.StartNew();
            try
            {
                m.Invoke(null, null);
                bestanden++;
                // Langsame Tests mit Dauer nennen, damit ein schleichender Zuwachs auffällt.
                if (dauer.ElapsedMilliseconds > 2000) Console.WriteLine($"langsam {name}: {dauer.ElapsedMilliseconds} ms");
            }
#pragma warning disable CA1031 // Ein Testlauf fängt alles, was ein Test wirft.
            catch (Exception e)
#pragma warning restore CA1031
            {
                var innen = e is TargetInvocationException { InnerException: { } i } ? i : e;
                fehlgeschlagen++;
                Console.WriteLine($"FEHLER {name}: {innen.GetType().Name}: {innen.Message}");
                // Bei unerwarteten Ausnahmen die ersten Stapelzeilen, damit die Stelle ohne Debugger zu finden ist.
                if (innen is not PruefungException)
                    foreach (var zeile in (innen.StackTrace ?? "").Split('\n').Take(4)) Console.WriteLine("    " + zeile.Trim());
            }
        }
        Console.WriteLine($"{bestanden} bestanden, {fehlgeschlagen} fehlgeschlagen, {tests.Count} gesamt, {uhr.ElapsedMilliseconds} ms");
        return fehlgeschlagen == 0 ? 0 : 1;
    }
}

/// <summary>Arbeitsordner der Tests: jeder Aufruf ein frischer unter .lokal neben den Tests, beim nächsten Lauf geleert.</summary>
internal static class Ablage
{
    private static readonly string Basis = Path.Combine(AppContext.BaseDirectory, ".lokal");

    public static void Leeren()
    {
        if (Directory.Exists(Basis)) Directory.Delete(Basis, recursive: true);
    }

    public static string Neu()
    {
        var ordner = Path.Combine(Basis, Guid.NewGuid().ToString("N")[..12]);
        Directory.CreateDirectory(ordner);
        return ordner;
    }
}

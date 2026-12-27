// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
// Nach Ablagesymbol.cs aus JG TacRelay (eigene Arbeit von Sarevoc), auf das Nötige gekürzt.
using System.Buffers.Binary;
using System.Runtime.InteropServices;
using System.Windows.Interop;

namespace Preisholer;

/// <summary>Das Symbol neben der Uhr über Shell_NotifyIconW, ohne WinForms. Nur auf dem Oberflächen-Faden benutzen.</summary>
public sealed partial class Ablagesymbol : IDisposable
{
    private const uint NimAdd = 0;
    private const uint NimModify = 1;
    private const uint NimDelete = 2;
    private const uint NimSetversion = 4;
    private const uint NifMessage = 0x01;
    private const uint NifIcon = 0x02;
    private const uint NifTip = 0x04;
    private const uint NifShowtip = 0x80;
    private const uint Fassung4 = 4;
    private const int Rueckruf = 0x8000 + 0x21;
    private const int WmContextmenu = 0x007B;
    private const int NinSelect = 0x0400;
    private const int NinKeyselect = 0x0401;
    private const int WsPopup = unchecked((int)0x80000000);
    private const int WsExToolwindow = 0x00000080;
    private const int SmCxsmicon = 49;
    private const uint MfString = 0x0000;
    private const uint MfGrayed = 0x0001;
    private const uint MfSeparator = 0x0800;
    private const uint TpmRightbutton = 0x0002;
    private const uint TpmNonotify = 0x0080;
    private const uint TpmReturncmd = 0x0100;
    private const int TipMax = 127;

    private readonly HwndSource _fenster;
    private readonly uint _taskleisteNeu;
    private nint _symbol;
    private string _tooltip = "";
    private bool _angemeldet;
    private bool _frei;

    public Ablagesymbol()
    {
        _taskleisteNeu = RegisterWindowMessageW("TaskbarCreated");
        // Verstecktes Fenster der obersten Ebene: Nur so kommt die Rundsendung TaskbarCreated an.
        _fenster = new HwndSource(new HwndSourceParameters("SoftGuider Preisholer Infobereich")
        {
            WindowStyle = WsPopup,
            ExtendedWindowStyle = WsExToolwindow,
            Width = 0,
            Height = 0,
        });
        _fenster.AddHook(Nachricht);
    }

    public event Action? Linksklick;
    public event Action? Oeffnen;
    public event Action? JetztHolen;
    public event Action? Beenden;

    public Func<bool>? HolenErlaubt { get; set; }

    public void Anmelden(string tooltip)
    {
        if (_frei) return;
        _tooltip = tooltip;
        if (_symbol == 0) _symbol = SymbolLaden();
        var daten = Daten(NifMessage | NifIcon | NifTip | NifShowtip);
        unsafe
        {
            _ = Shell_NotifyIconW(NimDelete, &daten);
            _angemeldet = true;
            if (!Shell_NotifyIconW(NimAdd, &daten)) return;
            daten.ZeitOderVersion = Fassung4;
            _ = Shell_NotifyIconW(NimSetversion, &daten);
        }
    }

    public void TooltipSetzen(string tooltip)
    {
        if (_frei || !_angemeldet || tooltip == _tooltip) return;
        _tooltip = tooltip;
        var daten = Daten(NifTip | NifShowtip);
        unsafe
        {
            _ = Shell_NotifyIconW(NimModify, &daten);
        }
    }

    public void Dispose()
    {
        if (_frei) return;
        _frei = true;
        if (_angemeldet)
        {
            var daten = Daten(0);
            unsafe
            {
                _ = Shell_NotifyIconW(NimDelete, &daten);
            }
        }
        _fenster.RemoveHook(Nachricht);
        _fenster.Dispose();
        if (_symbol != 0) _ = DestroyIcon(_symbol);
        _symbol = 0;
    }

    private NotifyIconData Daten(uint flags)
    {
        var d = new NotifyIconData
        {
            Groesse = (uint)Marshal.SizeOf<NotifyIconData>(),
            Fenster = _fenster.Handle,
            Kennung = 1,
            Flags = flags,
            Rueckruf = Rueckruf,
            Symbol = _symbol,
        };
        var tip = _tooltip.Length <= TipMax ? _tooltip : _tooltip[..TipMax];
        unsafe
        {
            for (var i = 0; i < tip.Length; i++) d.Tip[i] = tip[i];
            d.Tip[tip.Length] = '\0';
        }
        return d;
    }

    /// <summary>Aus der eingebetteten ICO-Datei das kleinste Bild, das für die DPI reicht.</summary>
    private nint SymbolLaden()
    {
        using var strom = typeof(Ablagesymbol).Assembly.GetManifestResourceStream("Preisholer.ico");
        if (strom is null) return 0;
        var ico = new byte[strom.Length];
        strom.ReadExactly(ico);

        var dpi = GetDpiForWindow(_fenster.Handle);
        var soll = GetSystemMetricsForDpi(SmCxsmicon, dpi == 0 ? 96 : dpi);
        if (soll <= 0) soll = 16;
        int anzahl = BinaryPrimitives.ReadUInt16LittleEndian(ico.AsSpan(4));
        var bilder = Enumerable.Range(0, anzahl).Select(i =>
        {
            var e = ico.AsSpan(6 + (16 * i), 16);
            return (Groesse: e[0] == 0 ? 256 : e[0], Laenge: BinaryPrimitives.ReadInt32LittleEndian(e[8..]),
                Anfang: BinaryPrimitives.ReadInt32LittleEndian(e[12..]));
        }).OrderBy(b => b.Groesse).ToList();
        if (bilder.Count == 0) return 0;
        var bild = bilder.FirstOrDefault(b => b.Groesse >= soll);
        if (bild.Laenge == 0) bild = bilder[^1];
        unsafe
        {
            fixed (byte* p = &ico[bild.Anfang])
                return CreateIconFromResourceEx(p, (uint)bild.Laenge, 1, 0x00030000, soll, soll, 0);
        }
    }

    private nint Nachricht(nint fenster, int nachricht, nint w, nint l, ref bool behandelt)
    {
        if (_taskleisteNeu != 0 && (uint)nachricht == _taskleisteNeu)
        {
            if (_angemeldet) Anmelden(_tooltip);
            return 0;
        }
        if (nachricht != Rueckruf) return 0;
        behandelt = true;
        switch ((int)(l & 0xFFFF))
        {
            case NinSelect or NinKeyselect:
                Linksklick?.Invoke();
                break;
            case WmContextmenu:
                MenueZeigen((short)(w & 0xFFFF), (short)((w >> 16) & 0xFFFF));
                break;
        }
        return 0;
    }

    private void MenueZeigen(int x, int y)
    {
        var menue = CreatePopupMenu();
        if (menue == 0) return;
        try
        {
            _ = AppendMenuW(menue, MfString, 1, "Öffnen");
            _ = AppendMenuW(menue, HolenErlaubt?.Invoke() == false ? MfString | MfGrayed : MfString, 2, "Jetzt holen");
            _ = AppendMenuW(menue, MfSeparator, 0, null);
            _ = AppendMenuW(menue, MfString, 3, "Beenden");
            // Ohne Vordergrund schließt das Menü nicht; das geschieht nur auf einen Rechtsklick des Nutzers.
            _ = SetForegroundWindow(_fenster.Handle);
            var wahl = TrackPopupMenuEx(menue, TpmReturncmd | TpmRightbutton | TpmNonotify, x, y, _fenster.Handle, 0);
            _ = PostMessageW(_fenster.Handle, 0, 0, 0);
            (wahl switch { 1 => Oeffnen, 2 => JetztHolen, 3 => Beenden, _ => null })?.Invoke();
        }
        finally
        {
            _ = DestroyMenu(menue);
        }
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private unsafe struct NotifyIconData
    {
        public uint Groesse;
        public nint Fenster;
        public uint Kennung;
        public uint Flags;
        public uint Rueckruf;
        public nint Symbol;
        public fixed char Tip[128];
        public uint Zustand;
        public uint ZustandMaske;
        public fixed char Info[256];
        public uint ZeitOderVersion;
        public fixed char InfoTitel[64];
        public uint InfoFlags;
        public Guid Element;
        public nint BallonSymbol;
    }

    [LibraryImport("shell32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static unsafe partial bool Shell_NotifyIconW(uint nachricht, NotifyIconData* daten);

    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial uint RegisterWindowMessageW(string name);

    [LibraryImport("user32.dll")]
    private static unsafe partial nint CreateIconFromResourceEx(byte* daten, uint laenge, int symbol, uint fassung, int breite, int hoehe, uint flags);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool DestroyIcon(nint symbol);

    [LibraryImport("user32.dll")]
    private static partial uint GetDpiForWindow(nint fenster);

    [LibraryImport("user32.dll")]
    private static partial int GetSystemMetricsForDpi(int index, uint dpi);

    [LibraryImport("user32.dll")]
    private static partial nint CreatePopupMenu();

    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool AppendMenuW(nint menue, uint flags, nuint kennung, string? text);

    [LibraryImport("user32.dll")]
    private static partial int TrackPopupMenuEx(nint menue, uint flags, int x, int y, nint fenster, nint parameter);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool DestroyMenu(nint menue);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool SetForegroundWindow(nint fenster);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool PostMessageW(nint fenster, uint nachricht, nint w, nint l);
}

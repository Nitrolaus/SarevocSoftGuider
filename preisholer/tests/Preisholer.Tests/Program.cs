// SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
// Ohne Schalter laufen die Tests; mit --bilder <Ordner> wird die Ansicht gerendert. Beides auf einem STA-Faden, ohne Fenster.
var code = 1;
var faden = new Thread(() => code = args is ["--bilder", var ordner] ? Preisholer.Tests.Bilder.Rendern(ordner) : Preisholer.Tests.Testlauf.Ausfuehren(args));
faden.SetApartmentState(ApartmentState.STA);
faden.Start();
faden.Join();
return code;

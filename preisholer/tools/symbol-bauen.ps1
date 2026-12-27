# SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
#requires -Version 7.0
<#
    Zeichnet das Programmsymbol selbst (türkise Glaskachel, darauf eine Goldmünze mit dem vierstrahligen Stern und ein
    weißer Pfeil nach unten: Preise holen) und schreibt ..\src\Preisholer\Preisholer.ico. Kein Fenster, keine fremden Bilder.
    Mit -Vorschau <Datei.png> entsteht zusätzlich ein Bogen aller Größen zum Ansehen.

        pwsh -NoProfile -File tools\symbol-bauen.ps1
#>
[CmdletBinding()]
param([string]$Vorschau)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName PresentationCore, WindowsBase

function Get-Farbe([string]$Hex) { [System.Windows.Media.ColorConverter]::ConvertFromString($Hex) }
function Get-Pinsel([string]$Hex) { [System.Windows.Media.SolidColorBrush]::new((Get-Farbe $Hex)) }
function Get-Verlauf([string]$Oben, [string]$Unten) {
    [System.Windows.Media.LinearGradientBrush]::new((Get-Farbe $Oben), (Get-Farbe $Unten), 90.0)
}
function Get-Punkt([double]$X, [double]$Y) { [System.Windows.Point]::new($X, $Y) }

# Geschlossener Linienzug; Punkte in Anteilen der Kantenlänge.
function Get-Flaeche([double]$Seite, [double[]]$Werte) {
    $figur = [System.Windows.Media.PathFigure]::new()
    $figur.StartPoint = Get-Punkt ($Werte[0] * $Seite) ($Werte[1] * $Seite)
    $figur.IsClosed = $true
    for ($i = 2; $i -lt $Werte.Count; $i += 2) {
        $ziel = Get-Punkt ($Werte[$i] * $Seite) ($Werte[$i + 1] * $Seite)
        $figur.Segments.Add([System.Windows.Media.LineSegment]::new($ziel, $true))
    }
    $g = [System.Windows.Media.PathGeometry]::new()
    $g.Figures.Add($figur)
    $g
}

# Jede Größe wird für sich gezeichnet, nicht verkleinert.
function Get-Bild([int]$Px) {
    $bild = [System.Windows.Media.DrawingVisual]::new()
    $z = $bild.RenderOpen()
    $s = [double]$Px
    $rand = $s * 0.04
    $kachel = [System.Windows.Rect]::new($rand, $rand, $s - 2 * $rand, $s - 2 * $rand)
    $linie = [System.Windows.Media.Pen]::new((Get-Pinsel '#8CC8F6FA'), [Math]::Max(1.0, $s / 128))
    $z.DrawRoundedRectangle((Get-Verlauf '#FF3AA5AF' '#FF164A52'), $linie, $kachel, $s * 0.22, $s * 0.22)
    $glanz = [System.Windows.Rect]::new($s * 0.10, $s * 0.07, $s * 0.80, $s * 0.34)
    $z.DrawRoundedRectangle((Get-Verlauf '#66FFFFFF' '#00FFFFFF'), $null, $glanz, $s * 0.17, $s * 0.17)

    # Münze
    $mitte = Get-Punkt ($s * 0.50) ($s * 0.62)
    $z.DrawEllipse((Get-Pinsel '#55000000'), $null, (Get-Punkt ($s * 0.50) ($s * 0.65)), $s * 0.29, $s * 0.29)
    $z.DrawEllipse((Get-Verlauf '#FFFFE39A' '#FFC98E1E'), $null, $mitte, $s * 0.29, $s * 0.29)
    if ($Px -ge 24) {
        $ring = [System.Windows.Media.Pen]::new((Get-Pinsel '#FF9A6A10'), $s * 0.022)
        $z.DrawEllipse($null, $ring, $mitte, $s * 0.225, $s * 0.225)
        $stern = Get-Flaeche $s @(0.50, 0.46, 0.535, 0.585, 0.66, 0.62, 0.535, 0.655, 0.50, 0.78, 0.465, 0.655, 0.34, 0.62, 0.465, 0.585)
        $z.DrawGeometry((Get-Pinsel '#FF8A5C0A'), $null, $stern)
    }

    # Pfeil nach unten, mit dunklem Rand, damit er sich von der Münze löst.
    $pfeil = Get-Flaeche $s @(0.41, 0.11, 0.59, 0.11, 0.59, 0.27, 0.70, 0.27, 0.50, 0.48, 0.30, 0.27, 0.41, 0.27)
    $kante = [System.Windows.Media.Pen]::new((Get-Pinsel '#FF164A52'), [Math]::Max(1.0, $s * 0.03))
    $kante.LineJoin = [System.Windows.Media.PenLineJoin]::Round
    $z.DrawGeometry((Get-Verlauf '#FFFFFFFF' '#FFD6F4F7'), $kante, $pfeil)
    $z.Close()

    $ziel = [System.Windows.Media.Imaging.RenderTargetBitmap]::new($Px, $Px, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $ziel.Render($bild)
    $ziel
}

function Get-Png($Bild) {
    $png = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($Bild))
    $strom = [System.IO.MemoryStream]::new()
    $png.Save($strom)
    , $strom.ToArray()
}

$groessen = 16, 20, 24, 32, 40, 48, 64, 128, 256
$pngs = @(foreach ($g in $groessen) { , (Get-Png (Get-Bild $g)) })

$strom = [System.IO.MemoryStream]::new()
$w = [System.IO.BinaryWriter]::new($strom)
$w.Write([int16]0); $w.Write([int16]1); $w.Write([int16]$groessen.Count)
$lage = 6 + 16 * $groessen.Count
for ($i = 0; $i -lt $groessen.Count; $i++) {
    $kante = [byte]($groessen[$i] % 256)
    $w.Write($kante); $w.Write($kante); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([int16]1); $w.Write([int16]32); $w.Write([int]$pngs[$i].Length); $w.Write([int]$lage)
    $lage += $pngs[$i].Length
}
foreach ($png in $pngs) { $w.Write([byte[]]$png) }
$w.Flush()
$ico = Join-Path (Split-Path -Parent $PSScriptRoot) 'src\Preisholer\Preisholer.ico'
[System.IO.File]::WriteAllBytes($ico, $strom.ToArray())
"geschrieben: $ico"

if ($Vorschau) {
    $bogen = [System.Windows.Media.DrawingVisual]::new()
    $z = $bogen.RenderOpen()
    $z.DrawRectangle((Get-Pinsel '#FF2B2F33'), $null, [System.Windows.Rect]::new(0, 0, 720, 290))
    $x = 10.0
    foreach ($g in $groessen) {
        $z.DrawImage((Get-Bild $g), [System.Windows.Rect]::new($x, 10, $g, $g))
        $x += $g + 12
        if ($g -eq 128) { break }
    }
    $z.DrawImage((Get-Bild 256), [System.Windows.Rect]::new(440, 24, 256, 256))
    $z.Close()
    $ziel = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(720, 290, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $ziel.Render($bogen)
    [System.IO.File]::WriteAllBytes($Vorschau, (Get-Png $ziel))
}

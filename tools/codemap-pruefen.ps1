#requires -Version 7.0
<#
    Pruefer fuer die Codemap (CODEMAP.csv mit CODEMAP_SCHEMA.json) dieses Repositorys.

        pwsh -File tools\codemap-pruefen.ps1 -Projekt .
        pwsh -File tools\codemap-pruefen.ps1 -Projekt . -Still   nur der Rueckgabewert

    Je Zeile der Codemap eine Funktion mit Pfaden, Symbol, Ein- und Ausgabe, Schreibzugriffen und Rechten;
    Hinweise (Datenweg, wo man was aendert, Fallen) als eigene Zeilen mit Area "Hinweis: ...".

    Geprueft wird die Form gegen das Schema (Spalten, Status- und Confidence-Werte, eindeutige
    Kennungen mit der Vorsilbe aus "idPrefix", Datum in Funktionszeilen, keine typografischen Zeichen),
    dass jeder Pfad in PrimaryPath existiert und dass jede Quelldatei in mindestens einer Zeile steht.
    Welche Dateien zaehlen, steht im Schema unter "sources" (patterns, exclude).

    Exit 0 heisst: nichts zu tun. Exit 1 heisst: Befunde. Exit 2: Codemap oder Schema fehlt.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$Projekt,
    [switch]$Still
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Projekt = (Resolve-Path -LiteralPath $Projekt).Path.TrimEnd('\')
$Karte   = Join-Path $Projekt 'CODEMAP.csv'
$SchemaDatei = Join-Path $Projekt 'CODEMAP_SCHEMA.json'
foreach ($d in $Karte, $SchemaDatei) { if (-not (Test-Path -LiteralPath $d)) { Write-Host "Fehlt: $d"; exit 2 } }

function Sage([string]$text) { if (-not $Still) { Write-Host $text } }

$schema = Get-Content -LiteralPath $SchemaDatei -Raw -Encoding utf8 | ConvertFrom-Json
$Muster = @($schema.sources.patterns)
$Ausschluss = @($schema.sources.exclude)
$Vorsilbe = [string]$schema.idPrefix
$HinweisVorsilbe = [string]$schema.hintAreaPrefix

$dateien = @(Get-ChildItem -LiteralPath $Projekt -Recurse -File -Include $Muster |
    Where-Object { $p = $_.FullName; -not ($Ausschluss | Where-Object { $p -like "*$_*" }) })
function Relativ([string]$voll) { $voll.Substring($Projekt.Length + 1).Replace('\', '/') }

$befunde = [System.Collections.Generic.List[string]]::new()
function Befund([string]$art, [string]$text) { $befunde.Add(("{0,-14} {1}" -f $art, $text)) }

# ------------------------------------------------------------------ Form

$roh = [IO.File]::ReadAllBytes($Karte)
if ($roh.Length -ge 3 -and $roh[0] -eq 0xEF -and $roh[1] -eq 0xBB -and $roh[2] -eq 0xBF) { Befund 'FORM' 'Datei beginnt mit BOM - verlangt ist UTF-8 ohne BOM.' }
$text = [Text.Encoding]::UTF8.GetString($roh)
$sollEnde = [string]$schema.format.lineEnding
if ($sollEnde -eq 'LF' -and $text.Contains("`r`n")) { Befund 'FORM' 'Zeilenenden CRLF - das Schema verlangt LF.' }
$kopf = ($text -split "`n", 2)[0].TrimEnd("`r")
$sollKopf = ($schema.columns | ForEach-Object { '"' + $_ + '"' }) -join ','
if ($kopf -ne $sollKopf) { Befund 'FORM' "Kopfzeile weicht vom Schema ab: $kopf" }
foreach ($z in [regex]::Matches($text, '[\u2013\u2014\u2026\u201C\u201D\u201E\u2018\u2019\u00A0]')) {
    Befund 'ZEICHEN' ("U+{0:X4} an Stelle {1} - als Striche nur - und _, gerade Anfuehrungszeichen." -f [int][char]$z.Value, $z.Index)
}

$zeilen = @($text | ConvertFrom-Csv)
if ($zeilen.Count -gt 0) {
    $hier = @($zeilen[0].PSObject.Properties.Name)
    foreach ($s in @($schema.columns)) { if ($hier -notcontains $s) { Befund 'FORM' "Spalte fehlt: $s" } }
}

# ------------------------------------------------------------------ Zeilen

$ids = @{}
$abgedeckt = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$idMuster = '^' + [regex]::Escape($Vorsilbe) + '-[A-Z0-9]+(-[A-Z0-9]+)+$'
$nr = 1
foreach ($z in $zeilen) {
    $nr++
    $id = [string]$z.Id
    $ort = "Zeile $nr ($id)"
    if ($id -notmatch $idMuster) { Befund 'KENNUNG' "$ort - Form $Vorsilbe-BEREICH-NAME verlangt" }
    if ($ids.ContainsKey($id)) { Befund 'KENNUNG' "$ort - doppelt, schon in Zeile $($ids[$id])" } else { $ids[$id] = $nr }
    $hinweis = ([string]$z.Area).StartsWith($HinweisVorsilbe)
    if ([string]::IsNullOrWhiteSpace($z.Area) -or [string]::IsNullOrWhiteSpace($z.Function)) { Befund 'PFLICHT' "$ort - Area und Function duerfen nicht leer sein" }
    if ($schema.statusValues -notcontains $z.Status) { Befund 'WERT' "$ort - Status '$($z.Status)' nicht erlaubt" }
    if ($schema.confidenceValues -notcontains $z.Confidence) { Befund 'WERT' "$ort - Confidence '$($z.Confidence)' nicht erlaubt" }
    if (-not $hinweis) {
        if ($z.LastVerified -notmatch '^\d{4}-\d{2}-\d{2}$') { Befund 'DATUM' "$ort - LastVerified als JJJJ-MM-TT verlangt" }
        if ([string]::IsNullOrWhiteSpace($z.PrimaryPath)) { Befund 'PFAD' "$ort - Funktionszeile ohne PrimaryPath" }
    }
    foreach ($pfad in ([string]$z.PrimaryPath -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        if ($pfad.Contains('\')) { Befund 'PFAD' "$ort - '$pfad' mit Rueckstrich, verlangt ist /" }
        $voll = Join-Path $Projekt ($pfad.TrimEnd('/').Replace('/', '\'))
        if ($pfad.EndsWith('/')) {
            if (-not (Test-Path -LiteralPath $voll -PathType Container)) { Befund 'PFAD' "$ort - Ordner '$pfad' gibt es nicht" }
        } elseif (-not (Test-Path -LiteralPath $voll -PathType Leaf)) {
            Befund 'PFAD' "$ort - Datei '$pfad' gibt es nicht"
        } else {
            [void]$abgedeckt.Add($pfad)
        }
    }
}

# ------------------------------------------------------------------ Abdeckung

$fehlend = @($dateien | Where-Object { -not $abgedeckt.Contains((Relativ $_.FullName)) } | ForEach-Object { Relativ $_.FullName })
foreach ($f in $fehlend) { Befund 'FEHLT' "$f steht in keiner Zeile" }

Sage ''
Sage '========================================================================'
Sage "  CODEMAP-PRUEFUNG $([IO.Path]::GetFileName($Projekt))  -  $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
Sage '========================================================================'
Sage "  $($zeilen.Count) Zeilen, $($dateien.Count) Quelldateien, davon $($dateien.Count - $fehlend.Count) abgedeckt"
if ($befunde.Count -gt 0) {
    Sage ''
    foreach ($b in $befunde) { Sage "  $b" }
}
Sage ''
if ($befunde.Count -eq 0) { Sage '  Codemap ist auf dem Stand des Codes.' }
else { Sage "  $($befunde.Count) Befunde." }
Sage ''
exit ($befunde.Count -eq 0 ? 0 : 1)

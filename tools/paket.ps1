<#
    Baut zwei Pakete. Die Fassung kommt aus SarevocSoftGuider.toc und steht nur in der Ausgabe und in "Zuerst lesen.txt".

      dist\SarevocSoftGuider.zip            der Download auf GitHub: Ordner SarevocSoftGuider (das Addon), Ordner
                                            SoftGuider-Preisholer (das Windows-Programm, seit 1.41.1) und "Zuerst lesen.txt"
      dist\nur-addon\SarevocSoftGuider.zip  nur das Addon, zum Einspielen auf dem eigenen Rechner

    Der Name des Downloads bleibt mit Absicht ohne Fassung: Der Link im README
    (releases/latest/download/SarevocSoftGuider.zip) findet den Anhang jedes Release nur unter diesem Namen.

    Der Preisholer wird hier nicht gebaut. Er kommt so mit, wie preisholer\tools\paket.ps1 ihn zuletzt gebaut und getestet hat;
    so bleibt dieselbe Fassung auch dieselbe Datei. Hat sich sein Quelltext seitdem geändert, bricht dieses Skript ab.

        pwsh -File tools\paket.ps1
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$toc = Join-Path $root 'SarevocSoftGuider.toc'
$zeile = Select-String -Path $toc -Pattern '^## Version:\s*(\S+)' | Select-Object -First 1
if (-not $zeile) { throw 'Keine "## Version:"-Zeile in SarevocSoftGuider.toc.' }
$fassung = $zeile.Matches[0].Groups[1].Value

$dateien = 'SarevocSoftGuider.toc', 'MobData.lua', 'Beute.lua', 'Preise.lua', 'Nachschub.lua', 'Gold.lua',
    'Raidgewichte.lua', 'Trefferchance.lua', 'Erreichbar.lua', 'Bewertung.lua', 'Ausruestung.lua', 'Skillung.lua',
    'SarevocSoftGuider.lua', 'Ausruestungsrechnung.lua', 'Ausruestungstipp.lua', 'Ausruestungszeile.lua',
    'Ausruestungsfenster.lua', 'Fenstergriff.lua', 'Litemodus.lua', 'Zielfenster.lua', 'Ruf.lua',
    'Wochenquest.lua', 'Ziele.lua', 'Stufe60.lua', 'Dungeondaten.lua', 'Zielmarke.lua', 'Standort.lua',
    'Ortung.lua', 'Dungeonkarte.lua', 'Laufrichtung.lua', 'Flugpunktwahl.lua', 'Verfolgung.lua', 'Dungeonlauf.lua',
    'Dungeonziele.lua', 'Dungeonwahl.lua', 'Dungeonpfeil.lua', 'Dungeonbesuch.lua',
    'Zeichen.lua', 'Chat.lua', 'Texte.lua', 'Textleiste.lua', 'Textfenster.lua',
    'Emotes.lua', 'Emotefenster.lua',
    'Questklick.lua', 'Melder.lua', 'Bilder.tga', 'Griff.tga', 'Ruf.tga', 'SarevocSoftGuider_Minimap.lua',
    'LICENSE', 'THIRD-PARTY-NOTICES.md', 'README.md'
$dist = Join-Path $root 'dist'
$stufe = Join-Path $dist 'stufe'

# der gebaute Preisholer; hinter dem + seiner Fassung steht der Commit, aus dem er entstand
$gebaut = Join-Path $dist 'paket\SoftGuider-Preisholer'
$exe = Join-Path $gebaut 'SoftGuider-Preisholer.exe'
$bauen = 'Zuerst preisholer\tools\paket.ps1 laufen lassen.'
if (-not (Test-Path -LiteralPath $exe)) { throw "Der Preisholer fehlt in dist. $bauen" }
$preisholer, $commit = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion -split '\+'
if (-not $commit) { throw "Die Programmdatei nennt ihren Commit nicht. $bauen" }
$quelle = 'preisholer', ':(exclude)preisholer/LIESMICH.md', ':(exclude)preisholer/tests', ':(exclude)preisholer/tools'
$anders = @(git -C $root diff --name-only $commit -- $quelle)
if ($LASTEXITCODE -ne 0) { throw "Der Commit $commit des Preisholers ist hier nicht bekannt. $bauen" }
$anders += @(git -C $root ls-files --others --exclude-standard -- $quelle)
if ($anders) { throw "Seit dem Bau des Preisholers geändert: $($anders -join ', '). $bauen" }

if (Test-Path -LiteralPath $stufe) { Remove-Item -LiteralPath $stufe -Recurse -Force }
$addon = Join-Path $stufe 'SarevocSoftGuider'
New-Item -ItemType Directory -Force $addon | Out-Null
foreach ($d in $dateien) { Copy-Item -LiteralPath (Join-Path $root $d) -Destination $addon }
Copy-Item -LiteralPath $gebaut -Destination $stufe -Recurse
Copy-Item -LiteralPath (Join-Path $root 'preisholer\LIESMICH.md') -Destination (Join-Path $stufe 'SoftGuider-Preisholer')
$text = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'zuerst-lesen.txt')).Replace('{SOFTGUIDER}', $fassung).Replace('{PREISHOLER}', $preisholer)
Set-Content -LiteralPath (Join-Path $stufe 'Zuerst lesen.txt') -Value $text -NoNewline -Encoding utf8

$nurAddon = Join-Path $dist 'nur-addon'
New-Item -ItemType Directory -Force $nurAddon | Out-Null
$pakete = [ordered]@{
    (Join-Path $dist 'SarevocSoftGuider.zip')     = Join-Path $stufe '*'
    (Join-Path $nurAddon 'SarevocSoftGuider.zip') = $addon
}
foreach ($zip in $pakete.Keys) {
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path $pakete[$zip] -DestinationPath $zip
}
Remove-Item -LiteralPath $stufe -Recurse -Force

"SarevocSoftGuider $fassung mit Preisholer $preisholer (Commit $($commit.Substring(0, 7)))"
foreach ($zip in $pakete.Keys) { '{0,12:N0}  {1}  SHA-256 {2}' -f (Get-Item -LiteralPath $zip).Length, $zip, (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash }

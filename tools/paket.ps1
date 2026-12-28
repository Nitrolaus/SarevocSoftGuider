<#
    Baut das Spielerpaket: dist\SarevocSoftGuider.zip mit dem Ordner SarevocSoftGuider
    (TOC, Lua, MobData.lua, Beute.lua, Preise.lua, Gold.lua, Bewertung.lua, Ausruestung.lua, Zeichen.lua, Chat.lua, Texte.lua, Melder.lua, Bilder.tga, SarevocSoftGuider_Minimap.lua, LICENSE, THIRD-PARTY-NOTICES.md, README.md). Die Fassung kommt aus SarevocSoftGuider.toc und steht nur in der Ausgabe.

    Der Name bleibt mit Absicht ohne Fassung: Der Download-Link im README
    (releases/latest/download/SarevocSoftGuider.zip) findet den Anhang jedes Release nur unter diesem Namen.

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

$dateien = 'SarevocSoftGuider.toc', 'MobData.lua', 'Beute.lua', 'Preise.lua', 'Gold.lua', 'Bewertung.lua', 'Ausruestung.lua', 'SarevocSoftGuider.lua', 'Zeichen.lua', 'Chat.lua', 'Texte.lua', 'Melder.lua', 'Bilder.tga', 'SarevocSoftGuider_Minimap.lua', 'LICENSE', 'THIRD-PARTY-NOTICES.md', 'README.md'
$dist = Join-Path $root 'dist'
$stufe = Join-Path $dist 'stufe'
$ordner = Join-Path $stufe 'SarevocSoftGuider'
if (Test-Path $stufe) { Remove-Item -Recurse -Force $stufe }
New-Item -ItemType Directory -Force $ordner | Out-Null
foreach ($d in $dateien) { Copy-Item (Join-Path $root $d) $ordner }

$zip = Join-Path $dist 'SarevocSoftGuider.zip'
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path $ordner -DestinationPath $zip
Remove-Item -Recurse -Force $stufe

$hash = (Get-FileHash $zip -Algorithm SHA256).Hash
"Paket: $zip (Fassung $fassung)"
"SHA-256: $hash"

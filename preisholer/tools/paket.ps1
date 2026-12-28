# SoftGuider Preisholer - Lizenz: GPLv3, siehe LICENSE
<#
    Baut dist\paket\SoftGuider-Preisholer: eine einzige Programmdatei, die .NET schon mitbringt, dazu Anleitung und Lizenzen.
    Von dort nimmt sie tools\paket.ps1 im Hauptordner mit in den Download. dist\SoftGuider-Preisholer.zip ist dasselbe als ZIP.
    Bricht ab, wenn die Tests nicht grün sind.

    Gebraucht wird das .NET-SDK (10 oder neuer). Die Laufzeit zum Einpacken holt NuGet beim ersten Mal von nuget.org
    (Microsoft.NETCore.App.Runtime.win-x64, Microsoft.WindowsDesktop.App.Runtime.win-x64, Microsoft.NET.ILLink.Tasks).
#>
[CmdletBinding()]
param([string]$Quelle = 'https://api.nuget.org/v3/index.json')
$ErrorActionPreference = 'Stop'

$wurzel = Split-Path $PSScriptRoot
$repo = Split-Path $wurzel
$dist = Join-Path $repo 'dist'
$fertig = Join-Path $dist 'preisholer'
$paket = Join-Path $dist 'paket\SoftGuider-Preisholer'
$zip = Join-Path $dist 'SoftGuider-Preisholer.zip'

function Assert-Erfolg([string]$was) { if ($LASTEXITCODE -ne 0) { throw "$was ist gescheitert (Exit $LASTEXITCODE)." } }

dotnet build (Join-Path $wurzel 'Preisholer.slnx') -c Release --disable-build-servers -v q
Assert-Erfolg 'Der Bau'
& (Join-Path $wurzel 'tests\Preisholer.Tests\bin\Release\net10.0-windows\Preisholer.Tests.exe')
Assert-Erfolg 'Der Testlauf'

foreach ($ordner in $fertig, $paket) { if (Test-Path -LiteralPath $ordner) { Remove-Item -LiteralPath $ordner -Recurse -Force } }
$projekt = Join-Path $wurzel 'src\Preisholer\Preisholer.csproj'
dotnet publish $projekt -c Release -r win-x64 --self-contained --source $Quelle --disable-build-servers -v q -o $fertig `
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -p:DebugType=none
Assert-Erfolg 'Das Packen'
$dateien = @(Get-ChildItem -LiteralPath $fertig -File -Recurse)
if ($dateien.Count -ne 1 -or $dateien[0].Name -ne 'SoftGuider-Preisholer.exe') { throw "Erwartet war nur die exe: $($dateien.Name -join ', ')" }

# Lizenzen dessen, was in der Programmdatei steckt
$lizenzen = Join-Path $paket 'Lizenzen'
New-Item -ItemType Directory -Force -Path $lizenzen | Out-Null
Copy-Item -LiteralPath $dateien[0].FullName -Destination $paket
Copy-Item -LiteralPath (Join-Path $wurzel 'LIESMICH.md') -Destination $paket
Copy-Item -LiteralPath (Join-Path $repo 'LICENSE') -Destination (Join-Path $lizenzen 'Preisholer (GPL-3.0).txt')
Copy-Item -LiteralPath (Join-Path $wurzel 'extern\Glasdesign\LICENSE') -Destination (Join-Path $lizenzen 'Glasdesign (Apache-2.0).txt')
$pakete = (dotnet nuget locals global-packages --list) -replace '^[^:]+:\s*', ''
$geladen = Get-Content -Raw -LiteralPath (Join-Path $wurzel 'src\Preisholer\obj\project.assets.json') | ConvertFrom-Json
$fassungen = $geladen.project.frameworks.PSObject.Properties.Value.downloadDependencies
foreach ($laufzeit in 'Microsoft.NETCore.App.Runtime.win-x64', 'Microsoft.WindowsDesktop.App.Runtime.win-x64') {
    $fassung = (($fassungen | Where-Object name -EQ $laufzeit).version -replace '[\[\]\s]', '' -split ',')[0]
    $ordner = Join-Path $pakete "$($laufzeit.ToLowerInvariant())\$fassung"
    foreach ($text in Get-ChildItem -LiteralPath $ordner -File | Where-Object Name -Match '^(LICENSE|THIRD-PARTY-NOTICES)') {
        Copy-Item -LiteralPath $text.FullName -Destination (Join-Path $lizenzen "$laufzeit $fassung - $($text.Name)")
    }
}
if (@(Get-ChildItem -LiteralPath $lizenzen -Filter 'Microsoft*').Count -lt 2) { throw 'Die Lizenzen der Laufzeit fehlen.' }

if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -LiteralPath $paket -DestinationPath $zip -CompressionLevel Optimal
Get-ChildItem -LiteralPath $paket -Recurse -File | ForEach-Object { '{0,12:N0}  {1}' -f $_.Length, $_.FullName.Substring($paket.Length + 1) }
'{0,12:N0}  {1}  SHA-256 {2}' -f (Get-Item -LiteralPath $zip).Length, $zip, (Get-FileHash -LiteralPath $zip).Hash

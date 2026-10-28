# Exporta el juego para Windows (preset "Windows Desktop" de export_presets.cfg) a .out\build\ y deja
# un zip listo: .out\build\super-stick-brawl-win64.zip (exe + pck + DLL de Rapier y de D3D12 si hay + licencias).
# Necesita las plantillas de exportacion 4.7.2.stable en %APPDATA%\Godot\export_templates\4.7.2.stable\.
# Si faltan, NO lanza Godot: dice que hay que descargar (nombre, origen, tamano) y sale con 2.
# Solo escribe dentro de .out\. Mismos criterios de "verde" que el resto de tools\: sin timeout, exit 0,
# log existe, sin lineas de error; el centinela aqui son los archivos exportados (exe, pck, DLL de Rapier).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\export.ps1 [-Debug] [-NoZip] [-TimeoutSec n]
#   -Debug   export de depuracion (plantilla debug + super-stick-brawl.console.exe); zip super-stick-brawl-win64-debug.zip
#   -NoZip   exporta y comprueba, sin zip
# Salida: 0 = verde, 1 = fallo del export o de sus comprobaciones, 2 = faltan las plantillas.
param(
    [switch]$Debug,
    [switch]$NoZip,
    [int]$TimeoutSec = 600
)

. "$PSScriptRoot\_godot.ps1"

$templateVersion = '4.7.2.stable'
$templateFile = 'Godot_v4.7.2-stable_export_templates.tpz'
$templateUrl = 'https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz'
$templateBytes = 1281349702
$presetName = 'Windows Desktop'

$templateDir = Join-Path $env:APPDATA "Godot\export_templates\$templateVersion"
$kind = if ($Debug) { 'debug' } else { 'release' }
$needed = @("windows_${kind}_x86_64.exe")
if ($Debug) { $needed += 'windows_debug_x86_64_console.exe' }

# 1. Plantillas instaladas? Si no, fallar limpio sin tocar Godot.
$missing = @()
foreach ($f in $needed) {
    if (-not (Test-Path -LiteralPath (Join-Path $templateDir $f))) { $missing += $f }
}
$versionFile = Join-Path $templateDir 'version.txt'
$versionBad = $false
if ((Test-Path -LiteralPath $versionFile) -and ((Get-Content -LiteralPath $versionFile -Raw).Trim() -ne $templateVersion)) {
    $versionBad = $true
}
if ($missing.Count -gt 0 -or $versionBad) {
    Write-Output "EXPORT BLOCKED: faltan las plantillas de exportacion $templateVersion"
    Write-Output "  buscadas en: $templateDir"
    if ($missing.Count -gt 0) { Write-Output ("  archivos que faltan: " + ($missing -join ', ')) }
    if ($versionBad) { Write-Output "  version.txt no dice $templateVersion" }
    Write-Output '  descarga pendiente (NO aprobada todavia):'
    Write-Output "    archivo: $templateFile"
    Write-Output "    origen:  $templateUrl"
    Write-Output ("    tamano:  {0} bytes (1,28 GB)" -f $templateBytes)
    Write-Output '  instalacion: editor de Godot > Editor > Manage Export Templates > Install From File,'
    Write-Output "    o descomprimir el .tpz (es un zip) y copiar el contenido de su carpeta templates\ a la ruta de arriba."
    Write-Output '  despues: anotar el SHA-256 del .tpz en VERSIONS.md y volver a lanzar este script.'
    Write-Output 'EXPORT BLOCKED'
    exit 2
}

# 2. Export. Todo con rutas absolutas dentro de .out\build\.
$buildDir = Join-Path (Get-OutDir) 'build'
$exe = Join-Path $buildDir 'super-stick-brawl.exe'
$pck = Join-Path $buildDir 'super-stick-brawl.pck'
$consoleExe = Join-Path $buildDir 'super-stick-brawl.console.exe'
$rapierDll = Join-Path $buildDir 'libgodot_rapier.windows.x86_64-pc-windows-msvc.dll'
$zipName = if ($Debug) { 'super-stick-brawl-win64-debug.zip' } else { 'super-stick-brawl-win64.zip' }
$zipPath = Join-Path $buildDir $zipName

New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
# Fuera la build anterior (solo lo que cuelga de .out\build\): un exe viejo no debe poder pasar por uno nuevo.
Get-ChildItem -LiteralPath $buildDir -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

$flag = if ($Debug) { '--export-debug' } else { '--export-release' }
$r = Invoke-Godot -Name "export_$kind" -GodotArgs @('--headless', $flag, $presetName, $exe) -TimeoutSec $TimeoutSec
Write-GodotResult -Result $r

# 3. Comprobaciones de lo exportado.
$problems = @()
if (-not $r.Ok) { $problems += 'el export de Godot no salio en verde (ver arriba)' }
foreach ($p in @($exe, $pck, $rapierDll)) {
    if (-not (Test-Path -LiteralPath $p)) { $problems += "no existe $p" }
    elseif ((Get-Item -LiteralPath $p).Length -le 0) { $problems += "vacio: $p" }
}
if ($Debug -and -not (Test-Path -LiteralPath $consoleExe)) { $problems += "no existe $consoleExe" }

# El pck lista sus rutas en claro (sin cifrar): debe llevar el juego y el .gdextension y nada de pruebas.
if (Test-Path -LiteralPath $pck) {
    $text = [System.Text.Encoding]::GetEncoding('iso-8859-1').GetString([System.IO.File]::ReadAllBytes($pck))
    foreach ($need in @('src/game/main.tscn', 'godot-rapier2d.gdextension')) {
        if ($text.IndexOf($need, [System.StringComparison]::Ordinal) -lt 0) { $problems += "el pck no contiene $need" }
    }
    foreach ($ban in @('res://tests/', 'res://addons/gut/', 'res://docs/', 'res://tools/')) {
        if ($text.IndexOf($ban, [System.StringComparison]::Ordinal) -ge 0) { $problems += "el pck contiene $ban" }
    }
    $text = $null
}

if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Output "  FALLO: $_" }
    Write-Output 'EXPORT FAIL'
    exit 1
}

# 4. Zip: exe, pck, todas las DLL de la carpeta (Rapier y, si el export las pone, las de D3D12), consola en
# depuracion, y las licencias que obligan a viajar con el binario.
if (-not $NoZip) {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $project = Get-ProjectDir
    $entries = @()
    $entries += [pscustomobject]@{ Path = $exe; Name = 'super-stick-brawl.exe' }
    $entries += [pscustomobject]@{ Path = $pck; Name = 'super-stick-brawl.pck' }
    if ($Debug) { $entries += [pscustomobject]@{ Path = $consoleExe; Name = 'super-stick-brawl.console.exe' } }
    Get-ChildItem -LiteralPath $buildDir -File -Filter '*.dll' | ForEach-Object {
        $entries += [pscustomobject]@{ Path = $_.FullName; Name = $_.Name }
    }
    $extras = @(
        @{ Path = (Join-Path $project 'CREDITS.md'); Name = 'CREDITS.md' },
        @{ Path = (Join-Path $project 'licenses\godot-LICENSE.txt'); Name = 'licenses/godot-LICENSE.txt' },
        @{ Path = (Join-Path $project 'licenses\OFL-Anton.txt'); Name = 'licenses/OFL-Anton.txt' },
        @{ Path = (Join-Path $project 'licenses\OFL-Barlow.txt'); Name = 'licenses/OFL-Barlow.txt' },
        @{ Path = (Join-Path $project 'licenses\Kenney-Input-Prompts.txt'); Name = 'licenses/Kenney-Input-Prompts.txt' },
        @{ Path = (Join-Path $project 'addons\godot-rapier2d\LICENSE'); Name = 'licenses/godot-rapier2d-LICENSE.txt' },
        @{ Path = (Join-Path $project 'addons\godot-rapier2d\THIRDPARTY.txt'); Name = 'licenses/godot-rapier2d-THIRDPARTY.txt' },
        @{ Path = (Join-Path $project 'addons\epic-online-services-godot\LICENSE.md'); Name = 'licenses/eosg-LICENSE.txt' }
    )
    foreach ($x in $extras) {
        if (Test-Path -LiteralPath $x.Path) { $entries += [pscustomobject]@{ Path = $x.Path; Name = $x.Name } }
    }
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
    $zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($e in $entries) {
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $e.Path, $e.Name,
                [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally {
        $zip.Dispose()
    }
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash
    Write-Output ("zip: {0} ({1} bytes) sha256={2}" -f $zipPath, (Get-Item -LiteralPath $zipPath).Length, $hash)
    $entries | ForEach-Object { Write-Output ("  {0} <- {1}" -f $_.Name, $_.Path) }
}

Write-Output ("exe: {0} ({1} bytes) pck: {2} bytes" -f $exe, (Get-Item -LiteralPath $exe).Length, (Get-Item -LiteralPath $pck).Length)
Write-Output 'EXPORT OK'
exit 0

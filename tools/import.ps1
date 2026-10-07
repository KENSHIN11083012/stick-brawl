# Importa y valida el proyecto. OBLIGATORIO tras crear, mover o borrar archivos, tras copiar un addon
# y antes de tests o escenas. Sale con 0 si el log queda limpio.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\import.ps1
param([int]$TimeoutSec = 300)

. "$PSScriptRoot\_godot.ps1"

if (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) {
    Write-Output 'AVISO: hay un Godot abierto. Si es el editor con este proyecto, cierralo antes de importar.'
}
$r = Invoke-Godot -Name 'import' -GodotArgs @('--headless', '--import') -TimeoutSec $TimeoutSec
Write-GodotResult -Result $r

# Nada de lo que genera el agente ni las herramientas debe entrar en el escaneo de Godot.
$leaks = @()
foreach ($dir in @('.out', '.tools', 'tools')) {
    $full = Join-Path (Get-ProjectDir) $dir
    if (Test-Path -LiteralPath $full) {
        # -Include no filtra junto a -LiteralPath en PowerShell 5.1: se filtra por extension a mano.
        $leaks += @(Get-ChildItem -LiteralPath $full -Recurse -Force -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Extension -in '.import', '.uid' })
    }
}
if ($leaks.Count -gt 0) {
    Write-Output 'FAIL: Godot escaneo carpetas que deberia ignorar:'
    $leaks | ForEach-Object { Write-Output "  $($_.FullName)" }
    exit 1
}
if ($r.Ok) { exit 0 } else { exit 1 }

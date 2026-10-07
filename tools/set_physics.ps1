# Cambia el motor de fisicas 2D SOLO para pruebas locales, escribiendo o borrando override.cfg
# (ignorado por git; Godot lo aplica encima de project.godot). Despues importa el proyecto.
#   Project        -> lo que diga project.godot (Rapier2D): borra override.cfg
#   GodotPhysics2D -> motor integrado de Godot
#   Rapier2D       -> addon addons\godot-rapier2d
# El escenario engine_probe comprueba que motor corre de verdad: si la extension de Rapier no carga,
# Godot usa su motor integrado SIN avisar.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\set_physics.ps1 -Engine Project|GodotPhysics2D|Rapier2D
param([Parameter(Mandatory = $true)][ValidateSet('Project', 'GodotPhysics2D', 'Rapier2D')][string]$Engine)

$project = Split-Path -Parent $PSScriptRoot
$override = Join-Path $project 'override.cfg'

if ($Engine -eq 'Project') {
    Remove-Item -LiteralPath $override -Force -ErrorAction SilentlyContinue
} else {
    if ($Engine -eq 'Rapier2D') {
        $addon = Join-Path $project 'addons\godot-rapier2d\godot-rapier2d.gdextension'
        if (-not (Test-Path -LiteralPath $addon)) { Write-Output "No esta instalado el addon: $addon"; exit 2 }
    }
    Set-Content -LiteralPath $override -Encoding ascii -Value '[physics]', '', "2d/physics_engine=`"$Engine`""
}
Write-Output "physics: $Engine"
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'import.ps1')
exit $LASTEXITCODE

# Formato de GDScript con GDScript-formatter 0.27.0 sobre src\ y tests\ (nunca addons\).
# Sin argumentos solo comprueba (exit 1 si hay archivos por formatear). Con -Write reescribe en sitio:
# hacer commit antes y tools\import.ps1 despues.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\fmt.ps1 [-Write]
param([switch]$Write)

$project = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $project '.tools\gdscript-formatter\gdscript-formatter.exe'
if (-not (Test-Path -LiteralPath $exe)) { Write-Output "No existe $exe (ver VERSIONS.md)"; exit 2 }

# @(...) obligatorio: con un solo elemento PowerShell devuelve un string y el splat lo pasaria letra a letra.
$targets = @(@('src', 'tests') | ForEach-Object { Join-Path $project $_ } | Where-Object { Test-Path -LiteralPath $_ })
if ($targets.Count -eq 0) { Write-Output 'fmt: nada que revisar'; exit 0 }

if ($Write) { & $exe @targets } else { & $exe --check @targets }
$code = $LASTEXITCODE
$state = if ($code -eq 0) { 'OK' } else { 'FAIL' }
Write-Output ("fmt: {0} exit={1} mode={2}" -f $state, $code, $(if ($Write) { 'write' } else { 'check' }))
exit $code

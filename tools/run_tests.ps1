# Corre los tests de GUT en headless. Ejecutar tools\import.ps1 antes si hay archivos nuevos.
# Verde = corrida limpia AND gut.xml existe AND tests >= 1 AND fallos = 0. Sale con 0 o 1.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
param([int]$TimeoutSec = 300)

. "$PSScriptRoot\_godot.ps1"

$xml = Join-Path (Get-OutDir) 'gut.xml'
Remove-Item -LiteralPath $xml -Force -ErrorAction SilentlyContinue
$xmlArg = '-gjunit_xml_file=' + ($xml -replace '\\', '/')

$r = Invoke-Godot -Name 'tests' -TimeoutSec $TimeoutSec -GodotArgs @(
    '--headless', '--fixed-fps', '120', '-s', 'addons/gut/gut_cmdln.gd', '-gexit', '-gdisable_colors', $xmlArg)
Write-GodotResult -Result $r

$tests = 0
$failures = -1
if (Test-Path -LiteralPath $xml) {
    $doc = [xml](Get-Content -LiteralPath $xml -Raw)
    $tests = [int]$doc.testsuites.tests
    $failures = [int]$doc.testsuites.failures
}
Write-Output ("gut: tests={0} failures={1} xml={2}" -f $tests, $failures, (Test-Path -LiteralPath $xml))

if ($r.Ok -and $tests -ge 1 -and $failures -eq 0) {
    Write-Output 'TESTS OK'
    exit 0
}
Write-Output 'TESTS FAIL'
if (Test-Path -LiteralPath $r.LogPath) {
    Select-String -LiteralPath $r.LogPath -Pattern 'FAILED|have not been imported|Parse Error' |
        Select-Object -First 20 | ForEach-Object { Write-Output "  $($_.Line)" }
}
exit 1

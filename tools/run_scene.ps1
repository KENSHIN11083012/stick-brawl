# Corre un escenario (src\debug\scenarios\sc_<nombre>.gd) dentro del juego y devuelve su veredicto.
# Sin -Visual: headless y determinista (--fixed-fps 120). Con -Visual: abre una ventana 1280x720 unos
# segundos y guarda un PNG en .out\shots\. El escenario termina solo; --quit-after es red de seguridad.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_scene.ps1 -Scenario empty [-Seconds 10] [-Visual] [-Seed 1]
param(
    [Parameter(Mandatory = $true)][string]$Scenario,
    [int]$Seconds = 10,
    [int]$Seed = 1,
    [switch]$Visual,
    # Con -Visual: tick de fisica en el que se toma la captura (0 = al terminar el escenario).
    [int]$ShotTick = 0,
    # Argumentos de usuario extra para el juego, sin los guiones y separados por ';':
    # -Extra 'settings-file=C:/ruta/a.cfg;real-window' pasa --settings-file=C:/ruta/a.cfg --real-window
    [string]$Extra = '',
    # Con -Visual la ventana corre muda (controlador de audio "Dummy"): las pruebas no tienen por que sonar
    # en el PC de quien esta trabajando. -Audio la deja sonar (para escuchar algo a proposito).
    [switch]$Audio,
    # Con -Visual: graba la ventana con su sonido en ese .avi (Movie Maker de Godot, a 60 fps). La hora de la
    # partida va por ticks (--tick-clock), porque el motor no corre en tiempo real mientras graba.
    [string]$Movie = ''
)

. "$PSScriptRoot\_godot.ps1"

$out = Get-OutDir
$suffix = if ($Visual) { 'visual' } else { 'headless' }
$name = "scene_{0}_s{1}_{2}" -f $Scenario, $Seed, $suffix
$dump = (Join-Path $out "dumps\$name.json") -replace '\\', '/'
$shot = (Join-Path $out "shots\$name.png") -replace '\\', '/'
Remove-Item -LiteralPath $dump, $shot -Force -ErrorAction SilentlyContinue

$safetyFrames = $Seconds * 120 + 1200
$engineArgs = @('--quit-after', "$safetyFrames")
if ($Visual) {
    $engineArgs += @('--resolution', '1280x720', '--position', '40,40')
    if (-not $Audio) { $engineArgs += @('--audio-driver', 'Dummy') }
    if ($Movie) { $engineArgs += @('--write-movie', ($Movie -replace '\\', '/')) }
} else {
    $engineArgs += @('--headless', '--fixed-fps', '120')
}
$userArgs = @('--', "--scenario=$Scenario", "--seed=$Seed", "--out=$dump")
# Con --fixed-fps el juego corre mas deprisa que el reloj de la maquina: la hora de partida se cuenta
# en ticks de fisica (3 s de cuenta atras = 360 ticks, siempre). Con ventana va en tiempo real.
if (-not $Visual -or $Movie) { $userArgs += '--tick-clock' }
if ($Visual) { $userArgs += "--shot=$shot" }
if ($Visual -and $ShotTick -gt 0) { $userArgs += "--shot-tick=$ShotTick" }
foreach ($item in ($Extra -split ';')) { if ($item.Trim()) { $userArgs += ('--' + $item.Trim()) } }

# El timeout de reloj (4 x Seconds + 60) lo conoce tambien gate.ps1 (Get-SceneTimeout), que da un margen
# mas a este script antes de matarlo: si cambia aqui, cambiarlo alli. Medido con 16 corridas a la vez:
# la que mas tarda usa menos de la decima parte.
$r = Invoke-Godot -Name $name -GodotArgs ($engineArgs + $userArgs) -TimeoutSec (4 * $Seconds + 60) -Sentinel 'HARNESS_DONE ok'
Write-GodotResult -Result $r
if (Test-Path -LiteralPath $r.LogPath) {
    Select-String -LiteralPath $r.LogPath -Pattern '^(SCENARIO_RESULT|HARNESS_DONE)' | ForEach-Object { Write-Output "  $($_.Line)" }
}

$shotOk = $true
if ($Visual) {
    $shotOk = $false
    if (Test-Path -LiteralPath $shot) {
        Add-Type -AssemblyName System.Drawing
        $bmp = New-Object System.Drawing.Bitmap($shot)
        $px = $bmp.GetPixel([int]($bmp.Width / 2), [int]($bmp.Height / 2))
        $shotOk = ($bmp.Width -eq 1280) -and ($bmp.Height -eq 720) -and (($px.R + $px.G + $px.B) -gt 0)
        Write-Output ("shot: {0}x{1} centro=({2},{3},{4}) {5}" -f $bmp.Width, $bmp.Height, $px.R, $px.G, $px.B, $shot)
        $bmp.Dispose()
    } else {
        Write-Output "shot: no se genero $shot"
    }
}

if ($r.Ok -and $shotOk) { Write-Output 'SCENE OK'; exit 0 }
Write-Output 'SCENE FAIL'
exit 1

# Prueba de humo de la build exportada (paso 4 de la seccion 10 del plan): lanza el exe de .out\build\ como
# host y como cliente en 127.0.0.1 (mismo mecanismo que run_net_pair.ps1: host primero, el cliente cuando
# el host escribe su --ready-file) y comprueba que conectan. No usa el motor de .tools\: solo el exe exportado.
# Falla limpio (exit 2, sin lanzar nada) si no existe la build: primero tools\export.ps1.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\smoke_build.ps1 [-Normal] [-BuildDir ruta] [-TimeoutSec n]
#   Por defecto corre el escenario net_smoke DENTRO de la build (src\debug va en ella): verde = ambos procesos
#   salen con 0, log sin lineas de error y centinela "HARNESS_DONE ok", el host cuenta 1 peer y el cliente
#   sincronizo el reloj. Es el mismo veredicto que net_smoke/basic de run_net_pair.ps1.
#   -Normal  sin escenarios, con los argumentos normales del juego (--host --quick / --join=127.0.0.1 --quick,
#            como host.cmd y join.cmd). El juego no escribe nada al conectar, asi que la prueba es DEBIL:
#            ambos procesos siguen vivos tras unos segundos, el host escucha en el puerto, sin lineas de error.
# Salida: 0 = verde, 1 = fallo, 2 = no hay build.
param(
    [switch]$Normal,
    [string]$BuildDir = '',
    [int]$TimeoutSec = 60,
    [int]$NormalSeconds = 12
)

. "$PSScriptRoot\_godot.ps1"

if (-not $BuildDir) { $BuildDir = Join-Path (Get-OutDir) 'build' }
$exe = Join-Path $BuildDir 'super-stick-brawl.exe'
$needed = @($exe, (Join-Path $BuildDir 'super-stick-brawl.pck'),
    (Join-Path $BuildDir 'libgodot_rapier.windows.x86_64-pc-windows-msvc.dll'))
$absent = @($needed | Where-Object { -not (Test-Path -LiteralPath $_) })
if ($absent.Count -gt 0) {
    Write-Output 'SMOKE BLOCKED: no hay build exportada (o esta incompleta). Primero: tools\export.ps1'
    $absent | ForEach-Object { Write-Output "  falta: $_" }
    exit 2
}

function Start-Exe {
    # Como Start-Godot, pero con el exe exportado: sin --path (el exe busca su .pck al lado).
    param([string]$Name, [string[]]$ExeArgs)
    $logDir = Join-Path (Get-OutDir) 'logs'
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
    $log = Join-Path $logDir "$Name.log"
    $stdout = Join-Path $logDir "$Name.out.txt"
    $stderr = Join-Path $logDir "$Name.err.txt"
    Remove-Item -LiteralPath $log, $stdout, $stderr -Force -ErrorAction SilentlyContinue
    $all = @('--log-file', $log) + $ExeArgs
    $quoted = $all | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $proc = Start-Process -FilePath $exe -ArgumentList $quoted -PassThru -WindowStyle Hidden `
        -WorkingDirectory $BuildDir -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $proc.Handle
    return [pscustomobject]@{ Name = $Name; Process = $proc; LogPath = $log }
}

$netDir = Join-Path (Get-OutDir) 'net'
New-Item -ItemType Directory -Force -Path $netDir | Out-Null
$label = if ($Normal) { 'smoke_build_normal' } else { 'smoke_build_net_smoke' }
$ready = (Join-Path $netDir "$label.ready") -replace '\\', '/'
$hostOut = (Join-Path $netDir "$label.host.json") -replace '\\', '/'
$clientOut = (Join-Path $netDir "$label.client1.json") -replace '\\', '/'
$settingsFile = (Join-Path $netDir "$label.settings.cfg") -replace '\\', '/'
Remove-Item -LiteralPath $ready, $hostOut, $clientOut, $settingsFile -Force -ErrorAction SilentlyContinue
$port = Get-Random -Minimum 20000 -Maximum 29999
$deadline = (Get-Date).AddSeconds($TimeoutSec)

$handles = @()
$failed = 0
try {
    if ($Normal) {
        # Argumentos normales del juego. --settings-file: los ajustes de la prueba no pisan los del jugador.
        $common = @('--headless', '--audio-driver', 'Dummy', '--max-fps', '120', '--')
        $handles += Start-Exe -Name "$label.host" -ExeArgs ($common + @('--host', '--quick', "--port=$port", '--bind=127.0.0.1', "--settings-file=$settingsFile"))
        Start-Sleep -Seconds 3
        $handles += Start-Exe -Name "$label.client1" -ExeArgs ($common + @('--join=127.0.0.1', '--quick', "--port=$port", "--settings-file=$settingsFile"))
        Start-Sleep -Seconds $NormalSeconds
        $listening = $false
        try {
            $listening = [bool](Get-NetUDPEndpoint -LocalPort $port -OwningProcess $handles[0].Process.Id -ErrorAction Stop)
        } catch {
            $listening = $false
        }
        Write-Output ("  host escuchando en UDP {0}: {1}" -f $port, $listening)
        if (-not $listening) { $failed++ }
        foreach ($h in $handles) {
            $alive = -not $h.Process.HasExited
            Write-Output ("  {0}: vivo tras {1} s = {2}" -f $h.Name, $NormalSeconds, $alive)
            if (-not $alive) { $failed++ }
        }
    } else {
        $engine = @('--headless', '--audio-driver', 'Dummy', '--max-fps', '120', '--quit-after', "$($TimeoutSec * 120)")
        $handles += Start-Exe -Name "$label.host" -ExeArgs ($engine + @('--', '--scenario=net_smoke', '--host',
                "--port=$port", '--bind=127.0.0.1', '--expect-peers=1', "--ready-file=$ready", "--out=$hostOut"))
        $waited = 0
        while ($waited -lt 150 -and -not (Test-Path -LiteralPath $ready)) { Start-Sleep -Milliseconds 100; $waited++ }
        if (Test-Path -LiteralPath $ready) {
            $handles += Start-Exe -Name "$label.client1" -ExeArgs ($engine + @('--', '--scenario=net_smoke',
                    '--join=127.0.0.1', "--port=$port", "--out=$clientOut"))
        } else {
            Write-Output 'FAIL: el host de la build no llego a escuchar en 15 s'
            $failed++
        }
    }
} finally {
    foreach ($h in $handles) {
        if ($Normal) {
            # Sin final propio: se mata por PID y su veredicto es el log limpio.
            if (-not $h.Process.HasExited) { & taskkill /PID $h.Process.Id /T /F | Out-Null }
            $h.Process.WaitForExit(5000) | Out-Null
            $errs = @(Get-LogErrors -LogPath $h.LogPath)
            Write-Output ("{0}: log={1} errors={2}" -f $h.Name, (Test-Path -LiteralPath $h.LogPath), $errs.Count)
            $errs | Select-Object -First 15 | ForEach-Object { Write-Output "  $_" }
            if (-not (Test-Path -LiteralPath $h.LogPath) -or $errs.Count -gt 0) { $failed++ }
        } else {
            $res = Complete-Godot -Handle $h -Deadline $deadline -Sentinel 'HARNESS_DONE ok' -ExpectedExit 0
            Write-GodotResult -Result $res
            if (Test-Path -LiteralPath $res.LogPath) {
                Select-String -LiteralPath $res.LogPath -Pattern '^(SCENARIO_RESULT|HARNESS_DONE)' | ForEach-Object { Write-Output "  $($_.Line)" }
            }
            if (-not $res.Ok) { $failed++ }
        }
    }
}

if (-not $Normal -and $failed -eq 0) {
    # Que de verdad hayan conectado: el host conto al cliente y el cliente sincronizo el reloj con el.
    $hostMetrics = $null
    $clientMetrics = $null
    if (Test-Path -LiteralPath $hostOut) { $hostMetrics = (Get-Content -LiteralPath $hostOut -Raw | ConvertFrom-Json).metrics }
    if (Test-Path -LiteralPath $clientOut) { $clientMetrics = (Get-Content -LiteralPath $clientOut -Raw | ConvertFrom-Json).metrics }
    if ($null -eq $hostMetrics -or $hostMetrics.peers_joined -ne 1) {
        Write-Output 'FAIL: el host de la build no conto 1 peer'
        $failed++
    }
    if ($null -eq $clientMetrics -or $null -eq $clientMetrics.rtt_ms) {
        Write-Output 'FAIL: el cliente de la build no sincronizo el reloj'
        $failed++
    } else {
        Write-Output ("  rtt_ms del cliente: {0}" -f $clientMetrics.rtt_ms)
    }
    if (Test-Path -LiteralPath $hostOut) {
        $engineName = (Get-Content -LiteralPath $hostOut -Raw | ConvertFrom-Json).physics_engine
        Write-Output ("  motor de fisicas del proyecto en la build: {0}" -f $engineName)
        if ($engineName -ne 'Rapier2D') { Write-Output 'FAIL: la build no usa Rapier2D'; $failed++ }
    }
}

if ($failed -eq 0) { Write-Output 'SMOKE OK'; exit 0 }
Write-Output 'SMOKE FAIL'
exit 1

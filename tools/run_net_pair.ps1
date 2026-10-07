# Lanza un host y sus clientes en esta maquina (127.0.0.1) con un escenario de red, espera a que
# terminen solos, mata lo que quede y da el veredicto. Corre en TIEMPO REAL: nunca --fixed-fps
# (desacopla la simulacion del reloj y cada proceso iria a su ritmo).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_net_pair.ps1 -Scenario net_smoke -Case basic
# -SimSeed <n>: semilla del simulador de mala red (--net-sim-seed); solo cuenta en los casos con --net-sim.
param(
    [Parameter(Mandatory = $true)][string]$Scenario,
    [string]$Case = 'basic',
    [int]$TimeoutSec = 60,
    [int]$SimSeed = 1
)

. "$PSScriptRoot\_godot.ps1"
. "$PSScriptRoot\_traces.ps1"

# Limites del titere frente al stickman real, a la misma hora de red (ver _traces.ps1).
$syncLimits = @{ MaxMean = 2.0; MaxP95 = 6.0; MaxDelay = 150.0; MinSamples = 300 }
# Lo mismo con mala red simulada (50 ms +/-10 ms y 3 % de perdida en cada sentido).
$lagLimits = @{ MaxMean = 4.0; MaxP95 = 15.0; MaxDelay = 150.0; MinSamples = 300 }
$lagSim = '--net-sim=50,10,3'
# Tres procesos con mala red: el titere de un cliente visto por OTRO cliente cruza dos tramos
# (cliente -> host -> cliente, ~115 ms). Su retraso de interpolacion se adapta y tiene limite propio.
# Los frames sin datos (<= 5 %, lo comprueba el escenario) se cuentan desde el primer frame de cada
# titere, sin calentamiento.
$lagRelayLimits = @{ MaxMean = 4.0; MaxP95 = 15.0; MaxDelay = 150.0; MaxDelayRelayed = 250.0; MinSamples = 300 }

# Casos por escenario: argumentos extra de host y cliente, numero de clientes y codigo de salida esperado.
# Compare (opcional): medidas del escenario que deben valer lo mismo en todos los procesos.
# Traces (opcional): limites para cruzar las trazas de pose de todos los procesos.
$cases = @{
    # Ragdolls sincronizados: cada proceso mueve al suyo y ve a los demas como titeres.
    'net_sync/basic'             = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Traces = $syncLimits }
    # Con dos clientes el host ademas reenvia los snapshots de cada uno al otro.
    'net_sync/three'             = @{ Clients = 2; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Traces = $syncLimits }
    # Con mala red simulada en host y cliente: el titere aguanta, los eventos llegan todos y en orden
    # (misma tabla, mismos nodos, mismo ultimo numero de evento) y el ping sale el doble del retraso.
    'net_sync/lag'               = @{ Clients = 1; HostArgs = @($lagSim); ClientArgs = @($lagSim); HostExit = 0; ClientExit = 0
        Traces = $lagLimits; Compare = @('registry', 'player_nodes', 'last_event_seq') }
    # Lo mismo con dos clientes: cada uno ve al otro a traves del host, con el doble de latencia.
    'net_sync/three_lag'         = @{ Clients = 2; HostArgs = @($lagSim); ClientArgs = @($lagSim); HostExit = 0; ClientExit = 0
        Traces = $lagRelayLimits; Compare = @('registry', 'player_nodes', 'last_event_seq') }
    # Registro de jugadores y aparicion: host y cliente deben acabar con la misma tabla y los mismos nodos.
    'net_spawn/basic'            = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Compare = @('registry', 'player_nodes') }
    'net_smoke/basic'            = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0 }
    # El cliente anuncia otra version de protocolo: debe irse solo con codigo 11 y el host seguir hosteando.
    'net_smoke/version_mismatch' = @{ Clients = 1; HostArgs = @('--expect-peers=0', '--hold-ticks=480')
        ClientArgs = @('--fake-protocol=999'); HostExit = 0; ClientExit = 11 }
    # El host se va primero: el cliente debe terminar con el motivo host_closed.
    'net_smoke/host_leaves'      = @{ Clients = 1; HostArgs = @('--host-leaves-first')
        ClientArgs = @('--expect-end=host_closed'); HostExit = 0; ClientExit = 0 }
}
$key = "$Scenario/$Case"
if (-not $cases.ContainsKey($key)) { Write-Output "No existe el caso $key"; exit 2 }
$spec = $cases[$key]

$netDir = Join-Path (Get-OutDir) 'net'
New-Item -ItemType Directory -Force -Path $netDir | Out-Null
$label = "net_{0}_{1}" -f $Scenario, $Case
$ready = (Join-Path $netDir "$label.ready") -replace '\\', '/'
# Fuera lo de la corrida anterior: un volcado viejo no debe poder pasar por uno nuevo.
Get-ChildItem -LiteralPath $netDir -Filter "$label.*" | Where-Object { $_.Extension -in '.ready', '.json' } |
    Remove-Item -Force -ErrorAction SilentlyContinue
# Puerto alto al azar: dos corridas seguidas no chocan aunque el sistema tarde en liberar el anterior.
$port = Get-Random -Minimum 20000 -Maximum 29999
# --quit-after es solo red de seguridad (iteraciones del bucle a 120 por segundo).
$engineArgs = @('--headless', '--max-fps', '120', '--quit-after', "$($TimeoutSec * 120)")
$deadline = (Get-Date).AddSeconds($TimeoutSec)

$handles = @()
$expected = @()
$results = @()
$dumps = @()
try {
    $hostOut = (Join-Path $netDir "$label.host.json") -replace '\\', '/'
    $dumps += $hostOut
    $hostArgs = $engineArgs + @('--', "--scenario=$Scenario", '--host', "--port=$port", '--bind=127.0.0.1',
        "--expect-peers=$($spec.Clients)", "--ready-file=$ready", "--out=$hostOut", "--net-sim-seed=$SimSeed") + $spec.HostArgs
    $handles += Start-Godot -Name "$label.host" -GodotArgs $hostArgs
    $expected += $spec.HostExit

    # Los clientes solo se lanzan cuando el host ya escucha.
    $waited = 0
    while ($waited -lt 150 -and -not (Test-Path -LiteralPath $ready)) { Start-Sleep -Milliseconds 100; $waited++ }
    if (Test-Path -LiteralPath $ready) {
        for ($i = 1; $i -le $spec.Clients; $i++) {
            $clientOut = (Join-Path $netDir "$label.client$i.json") -replace '\\', '/'
            $dumps += $clientOut
            $clientArgs = $engineArgs + @('--', "--scenario=$Scenario", '--join=127.0.0.1', "--port=$port",
                "--out=$clientOut", "--net-sim-seed=$SimSeed") + $spec.ClientArgs
            $handles += Start-Godot -Name "$label.client$i" -GodotArgs $clientArgs
            $expected += $spec.ClientExit
        }
    } else {
        Write-Output 'FAIL: el host no llego a escuchar en 15 s'
    }
} finally {
    for ($i = 0; $i -lt $handles.Count; $i++) {
        # Un proceso que debe salir con error termina con "HARNESS_DONE fail"; los demas, con "ok".
        $sentinel = if ($expected[$i] -eq 0) { 'HARNESS_DONE ok' } else { 'HARNESS_DONE fail' }
        $results += Complete-Godot -Handle $handles[$i] -Deadline $deadline -Sentinel $sentinel -ExpectedExit $expected[$i]
    }
}

$failed = 0
if ($results.Count -ne ($spec.Clients + 1)) { $failed++ }
foreach ($r in $results) {
    Write-GodotResult -Result $r
    if (Test-Path -LiteralPath $r.LogPath) {
        Select-String -LiteralPath $r.LogPath -Pattern '^(SCENARIO_RESULT|HARNESS_DONE)' | ForEach-Object { Write-Output "  $($_.Line)" }
    }
    if (-not $r.Ok) { $failed++ }
}
# Lo que decide el host debe verse igual en todos los procesos.
if ($spec.Compare -and $failed -eq 0) {
    $metricSets = @()
    foreach ($dump in $dumps) {
        $metricSets += (Get-Content -LiteralPath $dump -Raw | ConvertFrom-Json).metrics
    }
    foreach ($metric in $spec.Compare) {
        $values = @($metricSets | ForEach-Object { [string]$_.$metric })
        $distinct = @($values | Select-Object -Unique)
        if ($distinct.Count -eq 1 -and $distinct[0] -ne '') {
            Write-Output "  igual en $($values.Count) procesos: $metric = $($distinct[0])"
        } else {
            Write-Output "FAIL: $metric difiere entre procesos: $($values -join ' | ')"
            $failed++
        }
    }
}
# Cada titere debe haber estado donde estaba el stickman real de otro proceso.
if ($spec.Traces -and $failed -eq 0) {
    $tracePaths = @($dumps | ForEach-Object { $_ -replace '\.json$', '.trace.json' })
    $limits = $spec.Traces
    $relayedDelay = if ($limits.ContainsKey('MaxDelayRelayed')) { $limits.MaxDelayRelayed } else { $limits.MaxDelay }
    $traceResult = Compare-Traces -Paths $tracePaths -MaxMean $limits.MaxMean -MaxP95 $limits.MaxP95 `
        -MaxDelay $limits.MaxDelay -MaxDelayRelayed $relayedDelay -MinSamples $limits.MinSamples
    $traceResult.Lines | ForEach-Object { Write-Output $_ }
    $failed += $traceResult.Failed
}
# No debe quedar vivo ninguno de los procesos lanzados.
$alive = @($handles | Where-Object { -not $_.Process.HasExited })
if ($alive.Count -gt 0) { Write-Output "FAIL: quedan $($alive.Count) procesos vivos"; $failed++ }

if ($failed -eq 0) { Write-Output "NET OK $key"; exit 0 }
Write-Output "NET FAIL $key"
exit 1

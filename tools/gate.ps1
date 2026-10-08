# Gate de commit: import -> lint -> formato -> tests -> escenarios (M1) -> pares de red (M2).
# Para al primer fallo y sale con 1.
# Ningun commit sin gate verde. La ultima linea ("Gate: ...") va en el cuerpo del mensaje de commit.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1

# Escenarios deterministas (un proceso, headless). Cada sub-fase anade los suyos y nunca se quitan:
# el gate es tambien la regresion de todas las fases anteriores.
$scenarios = @(
    # Primero: si no corre el motor de fisicas configurado, nada de lo demas vale.
    @{ Name = 'engine_probe'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'empty'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'level_smoke'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'ragdoll_drop'; Seconds = 6; Seeds = @(1, 2, 3) },
    @{ Name = 'pose_hold'; Seconds = 7; Seeds = @(1, 2, 3) },
    @{ Name = 'impulse_stress'; Seconds = 9; Seeds = @(1, 2, 3) },
    @{ Name = 'area_events'; Seconds = 14; Seeds = @(1) },
    @{ Name = 'respawn'; Seconds = 26; Seeds = @(1) },
    @{ Name = 'oneway'; Seconds = 26; Seeds = @(1, 2, 3) },
    @{ Name = 'pause'; Seconds = 5; Seeds = @(1) },
    @{ Name = 'teleport'; Seconds = 7; Seeds = @(1) },
    @{ Name = 'perf4'; Seconds = 32; Seeds = @(1) },
    @{ Name = 'stand'; Seconds = 10; Seeds = @(1, 2, 3) },
    @{ Name = 'run'; Seconds = 8; Seeds = @(1, 2, 3) },
    @{ Name = 'jump'; Seconds = 20; Seeds = @(1) },
    @{ Name = 'knockback'; Seconds = 21; Seeds = @(1, 2, 3) },
    @{ Name = 'boot_local'; Seconds = 12; Seeds = @(1) },
    @{ Name = 'net_spawn'; Seconds = 4; Seeds = @(1) },
    @{ Name = 'codec_mirror'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_sync'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_drop'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_play'; Seconds = 14; Seeds = @(1) },
    @{ Name = 'input_router'; Seconds = 50; Seeds = @(1) },
    @{ Name = 'device_join'; Seconds = 90; Seeds = @(1) },
    @{ Name = 'match_flow'; Seconds = 30; Seeds = @(1) },
    @{ Name = 'lobby_flow'; Seconds = 75; Seeds = @(1) },
    # Semilla 1: el menu. Semilla 2: el lobby con 3 huecos ocupados.
    @{ Name = 'lobby_shot'; Seconds = 4; Seeds = @(1, 2) },
    # Semillas pares: el atacante a la derecha, mirando a la izquierda.
    @{ Name = 'punch'; Seconds = 50; Seeds = @(1, 2, 3) },
    @{ Name = 'camera_group'; Seconds = 40; Seeds = @(1, 2, 3) },
    # Los 6 niveles: validos, de pie en los 4 puntos, recorrido por todas las plataformas y caida por los lados.
    @{ Name = 'levels_all'; Seconds = 120; Seeds = @(1, 2, 3) },
    # Semilla 1: cambia todos los ajustes desde la pantalla y los guarda. Semilla 2: otro proceso los
    # encuentra (va siempre despues de la 1). Semilla 3: la pantalla quieta, para ver que todo cabe.
    @{ Name = 'options'; Seconds = 25; Seeds = @(1, 2, 3) },
    @{ Name = 'sfx'; Seconds = 30; Seeds = @(1) },
    # Semilla 1: elegir nivel en el lobby y jugar 5 partidas. Semilla 2: el lobby quieto con un nivel elegido.
    @{ Name = 'level_select'; Seconds = 80; Seeds = @(1, 2) },
    # Semilla 1: el menu de la partida de principio a fin. Semillas 2 y 3: quieto (lista y confirmacion).
    @{ Name = 'match_menu'; Seconds = 60; Seeds = @(1, 2, 3) },
    # Semillas pares: el atacante a la derecha. Semilla 4: el dueno de la victima no responde (plazo
    # de 400 ms) y un golpe a una victima que reaparece antes de cerrarse.
    @{ Name = 'hit_pipeline'; Seconds = 45; Seeds = @(1, 2, 3, 4) },
    # Barrido de % (golpe fuerte y jab) sobre el nivel de prueba: tabla de KO, flinch y aturdimiento.
    # Semillas pares: el atacante a la derecha.
    @{ Name = 'knockback_sweep'; Seconds = 150; Seeds = @(1, 2, 3) },
    @{ Name = 'knockback_net'; Seconds = 40; Seeds = @(1) },
    # Glow, fondos, particulas y cuenta atras en una partida de 4 (lo que se comprueba sin pantalla).
    @{ Name = 'fx_showcase'; Seconds = 90; Seeds = @(1) }
)

# Pruebas de red (M2): host y cliente como dos procesos en 127.0.0.1, en tiempo real.
# Los casos estan definidos en run_net_pair.ps1.
$netPairs = @(
    @{ Scenario = 'net_smoke'; Case = 'basic' },
    @{ Scenario = 'net_smoke'; Case = 'version_mismatch' },
    @{ Scenario = 'net_smoke'; Case = 'host_leaves' },
    @{ Scenario = 'net_spawn'; Case = 'basic' },
    @{ Scenario = 'net_sync'; Case = 'basic' },
    @{ Scenario = 'net_sync'; Case = 'three' },
    @{ Scenario = 'net_sync'; Case = 'lag' },
    @{ Scenario = 'net_sync'; Case = 'three_lag' },
    @{ Scenario = 'net_drop'; Case = 'client_killed' },
    @{ Scenario = 'net_drop'; Case = 'host_killed' },
    @{ Scenario = 'net_play'; Case = 'basic' },
    @{ Scenario = 'net_play'; Case = 'host_killed' },
    @{ Scenario = 'net_play'; Case = 'no_host' },
    @{ Scenario = 'device_join'; Case = 'basic' },
    @{ Scenario = 'match_flow'; Case = 'basic' },
    @{ Scenario = 'match_flow'; Case = 'lag' },
    @{ Scenario = 'match_flow'; Case = 'late_join' },
    @{ Scenario = 'match_flow'; Case = 'load_timeout' },
    # M3: host con 2 jugadores locales + 1 cliente = 3 stickmen, por el menu y el lobby.
    @{ Scenario = 'lobby_flow'; Case = 'm3' },
    @{ Scenario = 'level_select'; Case = 'basic' },
    @{ Scenario = 'match_menu'; Case = 'basic' },
    # Golpes validados por el host: atacante en el cliente, en el host, 2 + 1 (M3), dueno de la victima
    # que no responde, y mala red con dos clientes.
    @{ Scenario = 'hit_pipeline'; Case = 'client_attacks' },
    @{ Scenario = 'hit_pipeline'; Case = 'host_attacks' },
    @{ Scenario = 'hit_pipeline'; Case = 'm3' },
    @{ Scenario = 'hit_pipeline'; Case = 'mute' },
    @{ Scenario = 'hit_pipeline'; Case = 'lag' },
    # Knockback en red: la victima vuela en el proceso que la simula y su titere la sigue en el otro.
    @{ Scenario = 'knockback_net'; Case = 'host_attacks' },
    @{ Scenario = 'knockback_net'; Case = 'client_attacks' }
)

function Invoke-Step {
    # Corre un script de tools\ en un PowerShell hijo y devuelve su salida y su exit code.
    param([string]$Script, [string[]]$StepArgs = @())
    $path = Join-Path $PSScriptRoot $Script
    $output = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $path @StepArgs)
    return [pscustomobject]@{ Code = $LASTEXITCODE; Output = $output }
}

$summary = @()

function Stop-Gate {
    param([string]$Step, $Result)
    $Result.Output | ForEach-Object { Write-Output "  $_" }
    Write-Output ("Gate: FAIL en {0} | {1}" -f $Step, ($script:summary -join ' | '))
    exit 1
}

$r = Invoke-Step 'import.ps1'
if ($r.Code -ne 0) { Stop-Gate 'import' $r }
$summary += 'import OK'

$r = Invoke-Step 'check_rules.ps1'
if ($r.Code -ne 0) { Stop-Gate 'lint' $r }
$summary += 'lint OK'

$r = Invoke-Step 'fmt.ps1'
if ($r.Code -ne 0) { Stop-Gate 'fmt' $r }
$summary += 'fmt OK'

$r = Invoke-Step 'run_tests.ps1'
if ($r.Code -ne 0) { Stop-Gate 'gut' $r }
$gutLine = @($r.Output | Where-Object { $_ -match '^gut: tests=(\d+) failures=(\d+)' })[-1]
$null = $gutLine -match 'tests=(\d+) failures=(\d+)'
$summary += ("gut {0}/{0}" -f $Matches[1])

$runs = 0
foreach ($sc in $scenarios) {
    foreach ($seed in $sc.Seeds) {
        $r = Invoke-Step 'run_scene.ps1' @('-Scenario', $sc.Name, '-Seconds', "$($sc.Seconds)", '-Seed', "$seed")
        if ($r.Code -ne 0) { Stop-Gate ("M1 {0} seed {1}" -f $sc.Name, $seed) $r }
        $runs++
    }
}
$summary += ("M1 {0}/{0}" -f $runs)

$runs = 0
foreach ($pair in $netPairs) {
    $r = Invoke-Step 'run_net_pair.ps1' @('-Scenario', $pair.Scenario, '-Case', $pair.Case)
    if ($r.Code -ne 0) { Stop-Gate ("M2 {0}/{1}" -f $pair.Scenario, $pair.Case) $r }
    $runs++
}
$summary += ("M2 {0}/{0}" -f $runs)

Write-Output ("Gate: " + ($summary -join ' | '))
exit 0

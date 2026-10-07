# Cruza las trazas de un escenario de red (<out>.trace.json de cada proceso). Se carga con ". _traces.ps1".
# Cada traza tiene "owned" (pose real de los stickmen que ese proceso simula, una fila por tick) y
# "puppets" (pose que mostro cada titere, una fila por frame). Fila: [hora de red de la pose en ms,
# hora del sistema en ms, x0, y0, ... x10, y10].
# Para cada titere se busca la traza real del mismo jugador en otro proceso y, a la misma hora de red,
# se mide lo lejos que esta el segmento que peor coincide. El retraso es lo que tardo esa pose en verse.
# Cada traza dice su papel ("role": host o client). Un titere cuyo dueno y cuyo espectador son los dos
# clientes cruza dos tramos (cliente -> host -> cliente) y su retraso tiene limite propio (MaxDelayRelayed).

function Get-Percentile {
    param([double[]]$Values, [double]$Fraction)
    if ($Values.Count -eq 0) { return 0.0 }
    $sorted = @($Values | Sort-Object)
    $index = [int][Math]::Ceiling($Fraction * $sorted.Count) - 1
    if ($index -lt 0) { $index = 0 }
    return [double]$sorted[$index]
}

function Compare-Traces {
    # Devuelve un objeto con Failed (numero de comprobaciones fallidas) y Lines (texto para mostrar).
    param(
        [string[]]$Paths,
        [double]$MaxMean,
        [double]$MaxP95,
        [double]$MaxDelay,
        [int]$MinSamples,
        # Limite de retraso para los titeres que cruzan dos tramos. 0 = el mismo que MaxDelay.
        [double]$MaxDelayRelayed = 0
    )
    if ($MaxDelayRelayed -le 0) { $MaxDelayRelayed = $MaxDelay }
    $lines = @()
    $failed = 0
    $traces = @()
    foreach ($path in $Paths) {
        if (-not (Test-Path -LiteralPath $path)) {
            $lines += "FAIL: falta la traza $path"
            $failed++
            continue
        }
        $traces += [pscustomobject]@{
            Name = [System.IO.Path]::GetFileName($path)
            Data = (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json)
        }
    }
    $pairs = 0
    foreach ($viewer in $traces) {
        foreach ($entry in @($viewer.Data.puppets.PSObject.Properties)) {
            $playerId = $entry.Name
            $shown = @($entry.Value)
            $real = $null
            $ownerRole = ''
            foreach ($candidate in $traces) {
                $found = $candidate.Data.owned.PSObject.Properties[$playerId]
                if ($found) { $real = @($found.Value); $ownerRole = [string]$candidate.Data.role }
            }
            if ($null -eq $real -or $real.Count -lt 2) {
                $lines += "FAIL: nadie tiene la traza real del jugador $playerId"
                $failed++
                continue
            }
            $pairs++
            $errs = New-Object 'System.Collections.Generic.List[double]'
            $delays = New-Object 'System.Collections.Generic.List[double]'
            $firstTime = [double]$real[0][0]
            $lastTime = [double]$real[$real.Count - 1][0]
            $j = 0
            foreach ($row in $shown) {
                $t = [double]$row[0]
                if ($t -lt $firstTime -or $t -gt $lastTime) { continue }
                while (($j + 2) -lt $real.Count -and [double]$real[$j + 1][0] -le $t) { $j++ }
                $a = $real[$j]
                $b = $real[$j + 1]
                $span = [double]$b[0] - [double]$a[0]
                $w = 0.0
                if ($span -gt 0) { $w = ($t - [double]$a[0]) / $span }
                $worst = 0.0
                for ($k = 2; $k -lt 24; $k += 2) {
                    $dx = [double]$a[$k] + ([double]$b[$k] - [double]$a[$k]) * $w - [double]$row[$k]
                    $dy = [double]$a[$k + 1] + ([double]$b[$k + 1] - [double]$a[$k + 1]) * $w - [double]$row[$k + 1]
                    $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
                    if ($d -gt $worst) { $worst = $d }
                }
                $errs.Add($worst)
                $delays.Add([double]$row[1] - ([double]$a[1] + ([double]$b[1] - [double]$a[1]) * $w))
            }
            $count = $errs.Count
            $mean = 0.0
            $delay = 0.0
            if ($count -gt 0) {
                $mean = ($errs | Measure-Object -Average).Average
                $delay = ($delays | Measure-Object -Average).Average
            }
            $p95 = Get-Percentile -Values $errs.ToArray() -Fraction 0.95
            $max = Get-Percentile -Values $errs.ToArray() -Fraction 1.0
            # Dos tramos solo si ni el dueno ni quien lo ve son el host. Sin papel conocido no se supone nada: falla.
            $viewerRole = [string]$viewer.Data.role
            $rolesKnown = ($viewerRole -in 'host', 'client') -and ($ownerRole -in 'host', 'client')
            $relayed = ($viewerRole -eq 'client') -and ($ownerRole -eq 'client')
            $delayLimit = if ($relayed) { $MaxDelayRelayed } else { $MaxDelay }
            $hops = if ($relayed) { '2 tramos' } else { '1 tramo' }
            $ok = $rolesKnown -and ($count -ge $MinSamples) -and ($mean -le $MaxMean) -and ($p95 -le $MaxP95) -and ($delay -le $delayLimit) -and ($delay -gt 0)
            $state = if ($ok) { 'ok  ' } else { 'FAIL' }
            if (-not $ok) { $failed++ }
            $format = '  {0} jugador {1} visto en {2}: {3} muestras, error medio {4:N2} px, p95 {5:N2} px, max {6:N2} px, retraso {7:N0} ms ({8}, max {9})'
            $lines += ($format -f $state, $playerId, $viewer.Name, $count, $mean, $p95, $max, $delay, $hops, $delayLimit)
            if (-not $rolesKnown) { $lines += "FAIL: la traza no dice su papel (visto en '$viewerRole', dueno '$ownerRole')" }
        }
    }
    if ($pairs -eq 0) {
        $lines += 'FAIL: no hay ningun titere que comparar'
        $failed++
    }
    $lines += ("  limites: media <= {0} px, p95 <= {1} px, retraso <= {2} ms (dos tramos: {3} ms), muestras >= {4}" -f $MaxMean, $MaxP95, $MaxDelay, $MaxDelayRelayed, $MinSamples)
    return [pscustomobject]@{ Failed = $failed; Lines = $lines }
}

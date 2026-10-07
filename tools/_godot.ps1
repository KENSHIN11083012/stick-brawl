# Libreria comun para lanzar Godot desde scripts. Solo ASCII (PowerShell 5.1 lee .ps1 sin BOM como ANSI).
# Uso: . "$PSScriptRoot\_godot.ps1"; $r = Invoke-Godot -Name 'import' -GodotArgs @('--headless', '--import')
# Para varios procesos a la vez (host y cliente): Start-Godot por cada uno y luego Complete-Godot.
# Para probar una caida brusca: Stop-Godot sobre uno de ellos y Complete-KilledGodot para su veredicto.

$script:ProjectDir = Split-Path -Parent $PSScriptRoot
$script:GodotExe = Join-Path $script:ProjectDir '.tools\godot\Godot_v4.7.2-stable_win64_console.exe'
$script:OutDir = Join-Path $script:ProjectDir '.out'
$script:LogDir = Join-Path $script:OutDir 'logs'
$script:ErrorPattern = '^\s*(SCRIPT ERROR|SHADER ERROR|ERROR):|CrashHandlerException|Debugger Break'

function Get-ProjectDir { return $script:ProjectDir }
function Get-OutDir { return $script:OutDir }

function Get-LogErrors {
    # Lineas de error de un log de Godot, menos las que casan con tools\log_allowlist.txt (una regex por linea).
    param([Parameter(Mandatory = $true)][string]$LogPath)
    if (-not (Test-Path -LiteralPath $LogPath)) { return @() }
    $allow = @()
    $allowFile = Join-Path $PSScriptRoot 'log_allowlist.txt'
    if (Test-Path -LiteralPath $allowFile) {
        $allow = @(Get-Content -LiteralPath $allowFile | Where-Object { $_ -and -not $_.StartsWith('#') })
    }
    $found = @()
    foreach ($line in (Get-Content -LiteralPath $LogPath)) {
        if ($line -notmatch $script:ErrorPattern) { continue }
        $skip = $false
        foreach ($rx in $allow) { if ($line -match $rx) { $skip = $true; break } }
        if (-not $skip) { $found += $line }
    }
    return $found
}

function Start-Godot {
    # Lanza Godot con --path y --log-file absolutos y vuelve sin esperar. Devuelve un objeto para Complete-Godot.
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string[]]$GodotArgs
    )
    if (-not (Test-Path -LiteralPath $script:GodotExe)) { throw "No existe $($script:GodotExe)" }
    New-Item -ItemType Directory -Force -Path $script:LogDir | Out-Null
    $log = Join-Path $script:LogDir "$Name.log"
    $stdout = Join-Path $script:LogDir "$Name.out.txt"
    $stderr = Join-Path $script:LogDir "$Name.err.txt"
    Remove-Item -LiteralPath $log, $stdout, $stderr -Force -ErrorAction SilentlyContinue

    $all = @('--path', $script:ProjectDir, '--log-file', $log) + $GodotArgs
    $quoted = $all | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $proc = Start-Process -FilePath $script:GodotExe -ArgumentList $quoted -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $proc.Handle  # necesario para que ExitCode se rellene
    return [pscustomobject]@{ Name = $Name; Process = $proc; LogPath = $log }
}

function Complete-Godot {
    # Espera a un proceso lanzado con Start-Godot hasta $Deadline, mata su arbol de procesos si vence y
    # devuelve el veredicto. Ok = sin timeout AND exit esperado AND el log existe AND sin lineas de error
    # AND centinela (si se pide).
    param(
        [Parameter(Mandatory = $true)]$Handle,
        [Parameter(Mandatory = $true)][datetime]$Deadline,
        [string]$Sentinel = '',
        [int]$ExpectedExit = 0
    )
    $proc = $Handle.Process
    $waitMs = [int][Math]::Max(0, ($Deadline - (Get-Date)).TotalMilliseconds)
    $timedOut = -not $proc.WaitForExit($waitMs)
    if ($timedOut) {
        & taskkill /PID $proc.Id /T /F | Out-Null
        $proc.WaitForExit(5000) | Out-Null
    }
    $exitCode = if ($timedOut) { -1 } else { $proc.ExitCode }
    $log = $Handle.LogPath
    $logExists = Test-Path -LiteralPath $log
    $errors = @(Get-LogErrors -LogPath $log)
    $sentinelOk = $true
    if ($Sentinel) {
        $sentinelOk = $logExists -and [bool](Select-String -LiteralPath $log -SimpleMatch -Pattern $Sentinel -Quiet)
    }
    $ok = (-not $timedOut) -and ($exitCode -eq $ExpectedExit) -and $logExists -and ($errors.Count -eq 0) -and $sentinelOk
    return [pscustomobject]@{
        Name       = $Handle.Name
        Ok         = $ok
        ExitCode   = $exitCode
        TimedOut   = $timedOut
        LogPath    = $log
        LogExists  = $logExists
        Errors     = $errors
        SentinelOk = $sentinelOk
    }
}

function Stop-Godot {
    # Mata de golpe (sin despedida) un proceso lanzado con Start-Godot y su arbol, solo por su PID.
    # Devuelve $true si seguia vivo en ese momento.
    param([Parameter(Mandatory = $true)]$Handle)
    $proc = $Handle.Process
    if ($proc.HasExited) { return $false }
    & taskkill /PID $proc.Id /T /F | Out-Null
    $proc.WaitForExit(5000) | Out-Null
    return $true
}

function Complete-KilledGodot {
    # Veredicto de un proceso que el lanzador mato a proposito con Stop-Godot.
    # Ok = seguia vivo al matarlo AND ya no corre AND sin lineas de error en su log AND sin centinela
    # (si lo hubiera escrito, es que termino por su cuenta antes de tiempo).
    param(
        [Parameter(Mandatory = $true)]$Handle,
        [Parameter(Mandatory = $true)][bool]$WasAlive,
        [string]$Sentinel = 'HARNESS_DONE'
    )
    $proc = $Handle.Process
    $log = $Handle.LogPath
    $logExists = Test-Path -LiteralPath $log
    $errors = @(Get-LogErrors -LogPath $log)
    $sentinelFound = $logExists -and [bool](Select-String -LiteralPath $log -SimpleMatch -Pattern $Sentinel -Quiet)
    $ok = $WasAlive -and $proc.HasExited -and ($errors.Count -eq 0) -and (-not $sentinelFound)
    return [pscustomobject]@{
        Name       = $Handle.Name
        Ok         = $ok
        ExitCode   = if ($WasAlive) { 'killed' } else { 'gone' }
        TimedOut   = $false
        LogPath    = $log
        LogExists  = $logExists
        Errors     = $errors
        SentinelOk = (-not $sentinelFound)
    }
}

function Invoke-Godot {
    # Lanza Godot y espera su veredicto (ver Complete-Godot).
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string[]]$GodotArgs,
        [int]$TimeoutSec = 300,
        [string]$Sentinel = ''
    )
    $handle = Start-Godot -Name $Name -GodotArgs $GodotArgs
    return Complete-Godot -Handle $handle -Deadline (Get-Date).AddSeconds($TimeoutSec) -Sentinel $Sentinel
}

function Write-GodotResult {
    # Una linea de resumen + las primeras lineas de error.
    param([Parameter(Mandatory = $true)]$Result)
    $state = if ($Result.Ok) { 'OK' } else { 'FAIL' }
    Write-Output ("{0}: {1} exit={2} timeout={3} log={4} errors={5} sentinel={6}" -f `
            $Result.Name, $state, $Result.ExitCode, $Result.TimedOut, $Result.LogExists, $Result.Errors.Count, $Result.SentinelOk)
    $Result.Errors | Select-Object -First 15 | ForEach-Object { Write-Output "  $_" }
    Write-Output ("  log: {0}" -f $Result.LogPath)
}

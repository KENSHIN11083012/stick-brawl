# Libreria comun para lanzar Godot desde scripts. Solo ASCII (PowerShell 5.1 lee .ps1 sin BOM como ANSI).
# Uso: . "$PSScriptRoot\_godot.ps1"; $r = Invoke-Godot -Name 'import' -GodotArgs @('--headless', '--import')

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

function Invoke-Godot {
    # Lanza Godot con --path y --log-file absolutos, espera con timeout y mata el arbol de procesos si vence.
    # Veredicto Ok = sin timeout AND exit 0 AND el log existe AND sin lineas de error AND centinela (si se pide).
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string[]]$GodotArgs,
        [int]$TimeoutSec = 300,
        [string]$Sentinel = ''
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
    $timedOut = -not $proc.WaitForExit($TimeoutSec * 1000)
    if ($timedOut) {
        & taskkill /PID $proc.Id /T /F | Out-Null
        $proc.WaitForExit(5000) | Out-Null
    }
    $exitCode = if ($timedOut) { -1 } else { $proc.ExitCode }
    $logExists = Test-Path -LiteralPath $log
    $errors = @(Get-LogErrors -LogPath $log)
    $sentinelOk = $true
    if ($Sentinel) {
        $sentinelOk = $logExists -and [bool](Select-String -LiteralPath $log -SimpleMatch -Pattern $Sentinel -Quiet)
    }
    $ok = (-not $timedOut) -and ($exitCode -eq 0) -and $logExists -and ($errors.Count -eq 0) -and $sentinelOk
    return [pscustomobject]@{
        Name       = $Name
        Ok         = $ok
        ExitCode   = $exitCode
        TimedOut   = $timedOut
        LogPath    = $log
        LogExists  = $logExists
        Errors     = $errors
        SentinelOk = $sentinelOk
    }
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

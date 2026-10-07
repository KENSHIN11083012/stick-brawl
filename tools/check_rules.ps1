# Lint de reglas de arquitectura sobre src\*.gd (ver CLAUDE.md). Sale con 0 si no hay infracciones.
# Cada regla: patron prohibido + rutas donde SI esta permitido (prefijos relativos al proyecto, con '/').
# Las lineas de comentario (# ...) no cuentan.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\check_rules.ps1

$project = Split-Path -Parent $PSScriptRoot
$src = Join-Path $project 'src'

$rules = @(
    @{ Id = 'R1'; Why = 'Input.* solo en src/input/ (el resto lee PlayerInput)'
        Pattern = '(?<![A-Za-z0-9_])Input\.'; Allow = @('src/input/') },
    @{ Id = 'R2'; Why = 'multiplayer.is_server() y multiplayer_peer solo en NetManager y src/net/'
        Pattern = 'multiplayer\.is_server\(|multiplayer_peer\s*='; Allow = @('src/autoload/net_manager.gd', 'src/net/') },
    @{ Id = 'R3'; Why = 'get_remote_sender_id() solo en NetManager'
        Pattern = 'get_remote_sender_id\('; Allow = @('src/autoload/net_manager.gd') },
    @{ Id = 'R4'; Why = 'azar global solo en efectos y UI (el gameplay usa el rng con semilla)'
        Pattern = '(?<![A-Za-z0-9_.])(randf|randi|randf_range|randi_range|randomize)\('; Allow = @('src/fx/', 'src/ui/') },
    @{ Id = 'R5'; Why = 'una sola escena Main: prohibido cambiar o recargar de escena'
        Pattern = 'change_scene_to_|reload_current_scene'; Allow = @() },
    @{ Id = 'R6'; Why = '@rpc solo en NetManager'
        Pattern = '@rpc'; Allow = @('src/autoload/net_manager.gd') },
    @{ Id = 'R7'; Why = 'Engine.time_scale solo en GameFeel'
        Pattern = 'Engine\.time_scale'; Allow = @('src/autoload/game_feel.gd') },
    @{ Id = 'R8'; Why = 'argumentos de linea de comandos solo en CmdArgs'
        Pattern = 'OS\.get_cmdline'; Allow = @('src/core/cmd_args.gd') },
    @{ Id = 'R9'; Why = 'limites y motor de PinJoint2D estan rotos en Godot Physics: van por script'
        Pattern = 'angular_limit_enabled|motor_enabled'; Allow = @() }
)

$violations = @()
$files = @()
if (Test-Path -LiteralPath $src) {
    $files = @(Get-ChildItem -LiteralPath $src -Recurse -File | Where-Object { $_.Extension -eq '.gd' })
}
foreach ($file in $files) {
    $rel = $file.FullName.Substring($project.Length + 1) -replace '\\', '/'
    $lines = @(Get-Content -LiteralPath $file.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line.TrimStart().StartsWith('#')) { continue }
        foreach ($rule in $rules) {
            # -cnotmatch: sensible a mayusculas (con -notmatch, "input.x" casaria con "Input.").
            if ($line -cnotmatch $rule.Pattern) { continue }
            $allowed = $false
            foreach ($prefix in $rule.Allow) { if ($rel.StartsWith($prefix)) { $allowed = $true; break } }
            if (-not $allowed) {
                $violations += ("{0} {1}:{2}  {3}`n      -> {4}" -f $rule.Id, $rel, ($i + 1), $line.Trim(), $rule.Why)
            }
        }
    }
}

if ($violations.Count -gt 0) {
    $violations | ForEach-Object { Write-Output $_ }
    Write-Output ("lint: FAIL {0} infracciones en {1} archivos revisados" -f $violations.Count, $files.Count)
    exit 1
}
Write-Output ("lint: OK {0} archivos, {1} reglas" -f $files.Count, $rules.Count)
exit 0

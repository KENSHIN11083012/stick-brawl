# Sube la build de Windows a itch.io con butler (sub-fase 11d, ADR-009): .out\build\super-stick-brawl-win64.zip
# al canal "windows" de la pagina del juego, con la version del proyecto y el commit (0.1.0+abc1234).
# No lanza Godot. Antes de subir comprueba:
#   - butler en .tools\butler\butler.exe (VERSIONS.md) y la sesion hecha: `butler login` lo hace Erick
#     (abre el navegador); este script nunca pide ni escribe claves.
#   - el repo sin cambios sin commit en archivos versionados (lo que se sube es un commit concreto);
#   - la build existe y es posterior al ultimo commit (si no, primero tools\export.ps1).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\publish_itch.ps1 -Target <usuario>/<juego> [-DryRun]
#   -Target   la pagina en itch.io, como en su direccion: usuario.itch.io/juego -> usuario/juego
#   -Channel  canal de butler (por defecto windows: itch lo marca como build de Windows)
#   -DryRun   hace todas las comprobaciones y dice que subiria, sin subir nada (no necesita la sesion)
# Salida: 0 = subido (o DryRun en verde), 1 = fallo de butler, 2 = falta algo (butler, sesion, build, commit).
param(
    [Parameter(Mandatory = $true)][string]$Target,
    [string]$Channel = 'windows',
    [switch]$DryRun
)

$project = Split-Path -Parent $PSScriptRoot
$butler = Join-Path $project '.tools\butler\butler.exe'
$zip = Join-Path $project '.out\build\super-stick-brawl-win64.zip'

function Stop-Blocked([string]$why) {
    Write-Output "PUBLISH BLOCKED: $why"
    exit 2
}

# 1. Destino con forma usuario/juego.
if ($Target -notmatch '^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+$') {
    Stop-Blocked "Target debe ser usuario/juego (de usuario.itch.io/juego), no '$Target'"
}

# 2. butler.
if (-not (Test-Path -LiteralPath $butler)) {
    Stop-Blocked "falta $butler (butler 15.32.0, ver VERSIONS.md)"
}
$butlerVersion = (& $butler version 2>$null | Select-Object -First 1)
Write-Output "butler: $butlerVersion"

# 3. Repo limpio (los archivos sin versionar no cuentan) y commit actual.
$dirty = & git -C $project status --porcelain --untracked-files=no
if ($dirty) {
    Write-Output $dirty
    Stop-Blocked 'hay cambios sin commit: se sube siempre un commit concreto'
}
$commit = (& git -C $project rev-parse --short HEAD).Trim()
$commitTime = [DateTimeOffset]::FromUnixTimeSeconds([long](& git -C $project log -1 --format=%ct)).LocalDateTime

# 4. Build posterior al ultimo commit.
if (-not (Test-Path -LiteralPath $zip)) {
    Stop-Blocked "no hay build: falta $zip (primero tools\export.ps1)"
}
$zipItem = Get-Item -LiteralPath $zip
if ($zipItem.LastWriteTime -lt $commitTime) {
    Stop-Blocked ("la build ({0:yyyy-MM-dd HH:mm}) es anterior al commit {1} ({2:yyyy-MM-dd HH:mm}): vuelve a exportar" -f $zipItem.LastWriteTime, $commit, $commitTime)
}

# 5. Version: la del proyecto mas el commit.
$versionLine = Select-String -LiteralPath (Join-Path $project 'project.godot') -Pattern '^config/version="([^"]+)"' | Select-Object -First 1
if (-not $versionLine) { Stop-Blocked 'project.godot no tiene config/version' }
$version = $versionLine.Matches[0].Groups[1].Value
$userVersion = "$version+$commit"
$dest = "${Target}:$Channel"

Write-Output ("build:   {0} ({1:N0} bytes, {2:yyyy-MM-dd HH:mm})" -f $zip, $zipItem.Length, $zipItem.LastWriteTime)
Write-Output "destino: $dest"
Write-Output "version: $userVersion"

if ($DryRun) {
    Write-Output "DRY RUN: subiria con: butler push <build> $dest --userversion $userVersion"
    Write-Output 'PUBLISH DRY RUN OK'
    exit 0
}

# 6. Sesion de butler hecha (la crea `butler login`; no se lee su contenido).
$creds = @((Join-Path $env:APPDATA 'itch\butler_creds'), (Join-Path $env:USERPROFILE '.config\itch\butler_creds'))
if (-not ($creds | Where-Object { Test-Path -LiteralPath $_ })) {
    Stop-Blocked 'butler no tiene sesion: Erick tiene que ejecutar una vez .tools\butler\butler.exe login'
}

# 7. Subida y estado.
& $butler push $zip $dest --userversion $userVersion
if ($LASTEXITCODE -ne 0) {
    Write-Output "PUBLISH FAIL: butler push salio con $LASTEXITCODE"
    exit 1
}
& $butler status $dest
Write-Output "PUBLISH OK $dest $userVersion"
exit 0

# Arma el documento del parcial: diagramas PlantUML -> PNG, capitulos Markdown -> .docx, y Word
# (instalado en este PC) actualiza la tabla de contenido y las listas de tablas y figuras y exporta el PDF.
# No lanza Godot. Necesita Java y .tools\plantuml\plantuml-1.2025.4.jar (VERSIONS.md), Python 3 y Word.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_docs.ps1 [-Name Parcial_GrupoN_SuperStickBrawl] [-SkipDiagrams] [-SkipPdf]
param(
    [string]$Name = 'Parcial_GrupoN_SuperStickBrawl',
    [switch]$SkipDiagrams,
    [switch]$SkipPdf
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$diagrams = Join-Path $project 'docs\diagramas'
$jar = Join-Path $project '.tools\plantuml\plantuml-1.2025.4.jar'
$outDir = Join-Path $project 'docs'
$docx = Join-Path $outDir ($Name + '.docx')
$pdf = Join-Path $outDir ($Name + '.pdf')
$ok = $true

if (-not $SkipDiagrams) {
    if (-not (Test-Path -LiteralPath $jar)) { Write-Output "No existe $jar (ver VERSIONS.md)"; exit 2 }
    $sources = @(Get-ChildItem -LiteralPath $diagrams -Filter '*.puml' -File -ErrorAction SilentlyContinue)
    if ($sources.Count -gt 0) {
        $env:PLANTUML_LIMIT_SIZE = '16384'
        $list = $sources | ForEach-Object { $_.FullName }
        & java '-Djava.awt.headless=true' -jar $jar -charset UTF-8 -tpng -failfast2 @list
        if ($LASTEXITCODE -ne 0) {
            Write-Output "diagramas: FAIL exit=$LASTEXITCODE (se sigue con los PNG que haya)"
            $ok = $false
        }
        $missing = @($sources | Where-Object { -not (Test-Path -LiteralPath ([IO.Path]::ChangeExtension($_.FullName, '.png'))) })
        Write-Output ("diagramas: {0} fuentes, {1} sin PNG" -f $sources.Count, $missing.Count)
        foreach ($m in $missing) { Write-Output ("  sin PNG: " + $m.Name) }
    }
}

$burndown = Join-Path $diagrams 'burndown.csv'
if (Test-Path -LiteralPath $burndown) {
    & python -I (Join-Path $PSScriptRoot 'docs\burndown_chart.py') $burndown
    if ($LASTEXITCODE -ne 0) { Write-Output 'burndown: FAIL'; $ok = $false }
}

& python -I (Join-Path $PSScriptRoot 'docs\build_doc.py') $docx
if ($LASTEXITCODE -ne 0) { Write-Output 'docx: FAIL'; exit 1 }

if (-not $SkipPdf) {
    # Word por enlace tardio (JScript): en este PC la interfaz COM tipada de Word no carga
    # (TYPE_E_CANTLOADLIBRARY), y cscript no la necesita.
    & cscript //nologo (Join-Path $PSScriptRoot 'docs\word_update.js') $docx $pdf
    if ($LASTEXITCODE -ne 0) { $ok = $false }
}

if ($ok) { Write-Output 'DOCS OK'; exit 0 }
Write-Output 'DOCS FAIL'
exit 1

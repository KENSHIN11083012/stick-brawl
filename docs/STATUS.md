# Estado

**Sub-fase actual:** 0b terminada. **Siguiente:** 0c (`debug_harness.gd`, escenarios, captura, `gate.ps1`, `main.tscn`).

## Hecho

- 0b: GUT 9.7.1 en `addons\gut\`, GDScript-formatter 0.27.0 en `.tools\`, `tools\run_tests.ps1` y `tools\fmt.ps1`,
  `tests\unit\test_smoke.gd` (2 tests).
- 0a: carpeta renombrada a `stick-brawl`, Godot 4.7.2 en `.tools\godot\`, repo git en `main`, `project.godot`,
  `tools\_godot.ps1` e `import.ps1`, especificación en `docs/`. Primer import limpio.

## Observaciones de 0a

- Godot ignora de verdad las carpetas que empiezan por punto (`.out\`, `.tools\`): tras el import no aparece ningún
  `.import` ni `.uid` dentro. `tools\` lleva `.gdignore`.
- El primer `--headless --import` de un proyecto vacío no imprime ninguna línea `ERROR:`; `log_allowlist.txt` sigue vacío.
- `Get-ChildItem -LiteralPath … -Include` no filtra en PowerShell 5.1: filtrar con `Where-Object`.
- Los scripts `.ps1` hay que lanzarlos con `powershell -NoProfile -ExecutionPolicy Bypass -File <ruta>`.
- `project.godot` todavía no define `run/main_scene` ni autoloads: entran en 0c con `main.tscn` y `debug_harness.gd`.

## Observaciones de 0b

- Confirmado: **Godot sale con exit 0 aunque haya un `ERROR:`** (GUT sin import previo). El wrapper lo marca rojo por
  la línea de error del log y porque no existe `gut.xml`.
- Un test que falla da exit 1 y `failures=1` en `.out\gut.xml`.
- El plugin de GUT no hace falta activarlo en `project.godot` para la CLI.
- PowerShell 5.1: una tubería con un solo resultado devuelve un string; al hacer splat (`@var`) se pasa letra a letra.
  Envolver siempre en `@( … )`.

## Problemas conocidos

Ninguno.

## Tests en cuarentena

Ninguno.

## Pendiente de Erick

- ¿Tienes mandos? (antes de 3a)

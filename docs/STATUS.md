**Fase 0 cerrada (tag `fase-0`). Sub-fase actual:** 1c terminada. **Siguiente:** 1d (músculos PD y límites por script).
La 0c del plan se partió en 0c (harness y captura) y 0d (lint, gate y sondas) para no pasar de 6 archivos por sub-fase.

## Hecho

- 1d: `Muscles` (PD implícito por segmento, espacio mundo o relativo al padre), `JointLimits` (resorte implícito fuera
  de rango), `PoseLibrary` (STAND, JUMP_RISE, FALL), `Stickman.facing`, `muscle_strength`, `set_target_pose`,
  `get_pose_error`. Escenario `pose_hold` con 3 semillas. 37 tests.
  `ragdoll_drop` corre ahora con fuerza muscular 0 (flojo) y límites activos.

- 1c: stickman pasivo construido por código: `Segment` (11 ids fijos), `StickmanConfig` + `data/stickman_config.tres`,
  `StickmanBuilder`, `StickmanView` (`set_pose` de 33 números), `Stickman` (`get_center`, `get_velocity`, `get_pose`,
  medidor de separación de articulaciones). Escenario `ragdoll_drop` con 3 semillas. 24 tests.
  Sin músculos ni límites todavía: al caer se pliega en un montón.
  Se movieron los puntos de aparición 0 y 3 de `level_test` a encima de las plataformas (debajo no cabía de pie).

- 1b: `Layers` (constantes de capas), `Level` (se dibuja desde sus colisiones, `validate()`, `get_camera_rect()`),
  `SpawnPoint`, `level_test.tscn` (suelo de 1200 px con su parte superior en y = 0, dos plataformas atravesables con
  su parte superior en y = −160, 4 puntos de aparición en y = −80, zona de muerte x ±1260 / −1000 / +680),
  `FixedCamera` en `Main/CameraRig`, escenario `level_smoke`.
- 1a: `PlayerInput` (move, aim, 5 botones con "recién pulsado" de 1 tick), `InputProvider`, `ScriptInputProvider`
  (guion por tick) y `KeyboardInputProvider` (KB1: WASD, saltar W/Espacio, F atacar, G bloquear, H habilidad, T lanzar).
  16 tests. **El proveedor de teclado no tiene test automático**: se prueba a mano en el hito H1 (1j).
- 0d: `tools\check_rules.ps1` (9 reglas de lint), `tools\gate.ps1`, `play.cmd`, `test_scripts_compile.gd`,
  ADR-001 en `docs/DECISIONS.md` con el resultado de las sondas de error. 6 tests.
- 0c: `src/game/main.tscn` (árbol fijo), autoload `DebugHarness`, clase base `Scenario`, `CmdArgs`, `sc_empty`,
  `tools\run_scene.ps1` (headless determinista o con ventana y captura). 5 tests.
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

## Observaciones de 0c

- `--headless --fixed-fps 120`: un escenario de 60 ticks termina en menos de 1 s de reloj; 1 iteración = 1 tick de física.
- El vigilante del harness corta un escenario que no termina (exit 3, `HARNESS_DONE fail`); un escenario inexistente da exit 2.
- **El import no compila los scripts de `tests\`**: un error de tipos en un test solo aparece al correr `run_tests.ps1`.
- Con HDR 2D el viewport es lineal y de medio flotante: la captura necesita `convert(RGBA8)` + `linear_to_srgb()`.
- `Dictionary.get()` devuelve `Variant` y choca con `unsafe_call_argument`; con diccionarios tipados usar `dict[clave]`.
- GDScript-formatter escribe `{ }` para diccionarios vacíos; correr `tools\fmt.ps1 -Write` antes del gate.
- La captura abre una ventana real en (40,40); el escenario vacío tarda ~3 s en total.

## Observaciones de 1c

- El solver de Godot Physics deja 1.5–4.4 px de separación durante 1–2 ticks en el impacto; ver ADR-003.
- `override.cfg` en la raíz del proyecto SÍ se aplica a `physics/2d/solver/*` (sirve para el spike 1e).
- Los resultados de un escenario con `--fixed-fps 120` y la misma semilla se repiten exactamente entre corridas.
- Operador ternario con dos tipos distintos (`Line2D`/`Polygon2D`): usar `if/else` para no perder el tipo.

## Observaciones de 1d

- El PD explícito del plan diverge con el cuerpo en el aire; se sustituyó por un PD implícito (ADR-004).
- Convención de signos: en Godot la rotación positiva es horaria. Un hueso que cuelga va hacia delante con rotación
  negativa; uno que apunta hacia arriba (cadera, pecho, cabeza), con positiva. Lo resuelve
  `StickmanConfig.get_forward_sign()`; las poses se escriben siempre con "hacia delante" positivo.
- La "inercia efectiva" coincide con los valores del plan (rodilla 188, muslo 696, codo 85, hombro 302, cuello 150,
  cintura 3124, cadera 627).
- Con la fuerza muscular a 0 queda el 15 % de la amortiguación y los límites: el ragdoll flojo ya no se pliega del todo.

## Problemas conocidos

Ninguno.

## Tests en cuarentena

Ninguno.

## Pendiente de Erick

- ¿Tienes mandos? (antes de 3a)

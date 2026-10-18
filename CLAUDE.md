# Super Stick Brawl — reglas del proyecto

Platform fighter 2D con ragdoll activo, reglas tipo Smash, armas y habilidades por color. Godot 4.7.2 (GDScript),
solo Windows, online desde la Fase 2. Especificación completa: `docs/PLAN.md`.

## Antes de empezar una sesión

1. Lee `docs/STATUS.md` (sub-fase actual, qué sigue, problemas conocidos).
2. Lee la sub-fase correspondiente en `docs/PLAN.md` sección 6 y, si toca red o físicas, `docs/PROTOCOL.md` o `docs/TUNING.md`.
3. Decisiones ya tomadas: `docs/DECISIONS.md`. No las reabras sin que Erick lo pida.

## Proceso (preferencias fijas de Erick)

- Una sub-fase = 1 objetivo, ≤ 6 archivos nuevos, 1 gate, 1 commit. Antes de escribir código: PLAN en una frase +
  árbol de archivos + gate con umbrales, y esperar el OK.
- Al terminar: resumen del gate, `git show --stat`, solo diffs de lo modificado, y `docs/STATUS.md` actualizado.
- Una sola rama (`main`). Nunca crear ramas. Commits en Conventional Commits; tag `fase-N` al cerrar cada fase.
- Si el gate falla 3 veces seguidas: parar y preguntar. Nunca bajar un umbral sin OK explícito.
- Antes de cada descarga: decir nombre de archivo, origen y tamaño. Versión y SHA-256 en `VERSIONS.md`.

## Cómo se ejecuta Godot

- Motor: `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` (los dos exe juntos, sin renombrar ni mover: la regla del
  Firewall va ligada a la ruta).
- **Nunca invocar Godot a mano.** Usar los scripts, siempre así (la política de ejecución bloquea `.ps1` sueltos):
  `powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\<script>.ps1`
- Scripts: `import.ps1`, `fmt.ps1 [-Write]`, `check_rules.ps1`, `run_tests.ps1`,
  `run_scene.ps1 -Scenario <nombre> [-Seconds n] [-Seed n] [-Visual] [-ShotTick n]`,
  `run_net_pair.ps1 -Scenario <nombre> -Case <caso>` (host + clientes en 127.0.0.1, tiempo real; los casos se
  definen dentro del script) y **`gate.ps1`** (los encadena todos: M1 escenarios, M2 pares de red).
  **Ningún commit sin `gate.ps1` en verde**; su última línea (`Gate: …`) va en el cuerpo del commit.
  Cada sub-fase añade sus escenarios a la lista de `gate.ps1` y nunca se quitan.
- Antes del gate: `fmt.ps1 -Write`. El import no compila scripts sin `class_name`; eso lo detectan los tests.
- `tools\import.ps1` es obligatorio tras crear, mover o borrar archivos, tras copiar un addon y antes de tests o escenas.
  El import crea los `.uid` que falten: se commitean. Mover o borrar un `.gd` junto con su `.gd.uid`.
- No lanzar el import si Erick tiene el editor abierto con el proyecto.
- Un resultado es verde solo si: sin timeout, exit 0, el log existe, sin líneas `^(SCRIPT ERROR|SHADER ERROR|ERROR):`
  y con el centinela esperado. El exit code de Godot por sí solo no es fiable.
- Nunca `-d`/`--debug` en corridas desatendidas, nunca `2>&1` sobre Godot, nunca matar procesos por nombre
  (solo `taskkill /PID <pid> /T /F` del proceso lanzado).
- Todo lo que generan el agente y las herramientas va a `.out\` con ruta absoluta. Nada en `user://`.
- `--fixed-fps 120` solo en corridas de un proceso. El par de red corre en tiempo real con `--max-fps 120`.

## Reglas de código

- GDScript con tipado estático: los avisos `untyped_declaration` y `unsafe_*` son errores. Excepciones puntuales con
  `@warning_ignore` en la línea.
- No llamar a ninguna variable `puppet`, `master`, `remote`, `remotesync` ni `puppetsync`: el formateador las trata
  como palabras reservadas y falla con "parse errors".
- No escribir `uid=` ni `unique_id=` a mano en `.tscn`/`.tres`. No editar `.godot\`. No dejar comentarios en
  `project.godot` (el editor los borra).
- El tick de física es 120 Hz y no se cambia.
- El motor de físicas 2D es **Rapier 2D 0.36.0** (`addons/godot-rapier2d/`, ADR-002). No actualizar el addon ni cambiar
  de motor. Rapier colisiona si cualquiera de los dos cuerpos enmascara al otro: lo estático lleva `mask = 0`.
  `collision_mask` se cambia solo cuando su valor cambia, nunca en cada tick.
- Ningún ancestro de un stickman cambia `transform` o `scale` tras `_ready`. Sacudida de cámara solo en `Camera2D.offset`.
  Nunca leer la posición de la raíz de un stickman: usar `get_center()`.
- Nunca `scale` negativo en cuerpos físicos. Nunca `PinJoint2D.angular_limit_enabled` ni `motor_enabled`.
- Una sola escena principal (`Main`); prohibido `change_scene_to_*` y `reload_current_scene`.
- `@rpc` solo en `src/autoload/net_manager.gd`. Peticiones al host con `rpc_id(1, …)` y `call_local`. Los mensajes llevan
  `player_id` (0–3), nunca `peer_id`.
- `Input.*` solo dentro de `src/input/`. `Engine.time_scale` solo en `src/autoload/game_feel.gd`.
  `OS.get_cmdline*` solo en `src/core/cmd_args.gd`. `randf`/`randi` solo en `src/fx/` y `src/ui/`.
- Tests: `tests\unit\test_*.gd`, `extends GutTest`. Física con `await wait_physics_frames(n)`, nunca `wait_seconds`.
  Solo umbrales sobre ventanas de ticks, nunca trayectorias exactas.
- Scripts `.ps1` solo ASCII. Archivos `.cmd` con CRLF.

# 5. Construcción

Este capítulo describe cómo está escrito y organizado el código de Super Stick Brawl, cómo se controla su historia en
git, qué versiones de cada herramienta hacen falta para reproducir el build y qué deuda técnica queda. Los datos salen
del repositorio en el commit `a383a78` (2026-10-26, "docs: drop the idle and jump comparison with the original"), el
último de `main` con las sub-fases P1 a P10 integradas.

## 5.1 Estándar de codificación

### 5.1.1 Guía de estilo adoptada

El código sigue la guía de estilo oficial de GDScript (Godot Engine, s. f.-e), usa tipado estático (Godot Engine,
s. f.-j) y documenta clases, funciones y propiedades exportadas con comentarios `##` (Godot Engine, s. f.-d). La
@tab:d7-estilo resume cada regla de la guía, cómo se aplica en el repositorio y qué la comprueba.

Tabla: Reglas de la guía de estilo de GDScript y su aplicación {#tab:d7-estilo}

| Regla | Cómo se aplica en el repositorio | Ejemplo real | Qué lo comprueba |
|---|---|---|---|
| Archivos y carpetas en snake_case | Todos los archivos de `src/`, `tests/` y `data/` | `src/stickman/stickman_puppet.gd`, `data/maps/boss/la_puerta_del_castillo.tres` | Revisión. Recuento con `git ls-files`: 0 archivos fuera de la regla |
| `class_name` y nodos en PascalCase | Cada script con estado propio declara su `class_name` (232 de los 237 scripts de `src/` fuera de `src/debug/`; los 5 autoloads no lo llevan) | `class_name StickmanPuppet`, nodos `InputRouter` y `World/LevelSlot` de `main.tscn` | Revisión |
| Funciones y variables en snake_case | Las privadas empiezan por `_` | `get_action_keys()`, `_move_keys`, `_is_down()` (`src/input/keyboard_input_provider.gd`) | Revisión; el formateador no renombra |
| Constantes y valores de `enum` en CONSTANT_CASE | Constantes tipadas | `MOVE_ACTIONS`, `Layout.KB1` (`keyboard_input_provider.gd:16-23`); `Phase.MATCH_END` (`src/autoload/match_state.gd:30-42`) | Revisión |
| Señales en tiempo pasado | 112 de los 118 nombres de señal de `src/` | `phase_changed`, `percent_changed`, `hit_committed`, `weapon_dropped` | Revisión (ver 5.1.4) |
| Orden de declaraciones | `class_name`, `extends`, comentario `##`, señales, `enum`, constantes, variables, funciones | `keyboard_input_provider.gd:1-61` | Revisión; el formateador no reordena (ver 5.1.4) |
| Sangría y largo de línea | Tabuladores; 100 caracteres como máximo | `.editorconfig:9-11` | `tools\fmt.ps1` (GDScript-formatter 0.27.0) |
| Tipado estático | Variables, parámetros y retornos con tipo, también en los bucles (`for key: Key in keys`) | `static func get_action_keys(p_layout: Layout, name: StringName) -> Array[Key]` | El analizador de Godot: avisos elevados a error en `project.godot:29-34` |
| Comentarios de documentación `##` | Encima de clases, constantes, señales, funciones y `@export` | `## Cambio el % de dano de un jugador (valor absoluto).` (`match_state.gd:50`) | Revisión |

Nota. Los comentarios del código están en español y sin tildes. Los recuentos se hicieron con `grep` y `git ls-files`
sobre `main` en `a383a78` (2026-10-26).

### 5.1.2 Reglas propias del grupo

Las reglas del proyecto están en `CLAUDE.md`, sección "Reglas de código". Se resumen así:

- Tipado estático obligatorio. `project.godot` (sección `[debug]`) pone en 2 (error) los avisos
  `gdscript/warnings/untyped_declaration`, `unsafe_property_access`, `unsafe_method_access` y `unsafe_call_argument`.
  Un script sin tipos no compila. Las excepciones van en la línea con `@warning_ignore`: en `src/` hay 34 y todas son
  `@warning_ignore("integer_division")`.
- Prohibido llamar a una variable `puppet`, `master`, `remote`, `remotesync` o `puppetsync`: el formateador las toma
  por palabras reservadas y falla.
- No se escriben `uid=` ni `unique_id=` a mano en `.tscn` ni `.tres`, no se edita `.godot\` y no se dejan comentarios en
  `project.godot`. Los `.uid` que crea el import se versionan (620 en el repositorio).
- El tick de física es 120 Hz y no se cambia. El motor de físicas 2D es Rapier 2D 0.36.0 y no se actualiza (ADR-002).
- Ningún ancestro de un stickman cambia `transform` ni `scale` después de `_ready`, nunca `scale` negativo en cuerpos
  físicos y la posición de un stickman se lee con `get_center()`.
- Una sola escena principal (`Main`), sin `change_scene_to_*` ni `reload_current_scene`.
- `@rpc` solo en `src/autoload/net_manager.gd`; las peticiones al anfitrión van con `rpc_id(1, …)` y los mensajes
  llevan `player_id` (0 a 3), nunca `peer_id`.
- Pruebas en `tests\unit\test_*.gd` con `extends GutTest`; la física se espera con `await wait_physics_frames(n)` y se
  comprueban umbrales sobre ventanas de ticks, nunca trayectorias exactas.
- Scripts `.ps1` solo en ASCII y archivos `.cmd` con finales de línea CRLF.

Nueve de esas reglas las comprueba `tools\check_rules.ps1` sobre los 362 `.gd` de `src/` (@tab:d7-lint). El script
busca el patrón prohibido línea a línea, distingue mayúsculas, salta las líneas de comentario y acepta el patrón solo
en las rutas permitidas. Sale con `lint: OK 362 archivos, 9 reglas` o con la lista de infracciones y código 1.

Tabla: Reglas de arquitectura que comprueba tools\check_rules.ps1 {#tab:d7-lint}

| Regla | Texto de la regla en el script | Patrón prohibido | Permitido en |
|---|---|---|---|
| R1 | Input.* solo en src/input/ (el resto lee PlayerInput) | `(?<![A-Za-z0-9_])Input\.` | `src/input/` |
| R2 | multiplayer.is_server() y multiplayer_peer solo en NetManager y src/net/ | `multiplayer\.is_server\(` o `multiplayer_peer\s*=` | `src/autoload/net_manager.gd`, `src/net/` |
| R3 | get_remote_sender_id() solo en NetManager | `get_remote_sender_id\(` | `src/autoload/net_manager.gd` |
| R4 | azar global solo en efectos y UI (el gameplay usa el rng con semilla) | `randf`, `randi`, `randf_range`, `randi_range` o `randomize` seguidos de `(` | `src/fx/`, `src/ui/` |
| R5 | una sola escena Main: prohibido cambiar o recargar de escena | `change_scene_to_` o `reload_current_scene` | Ninguna ruta |
| R6 | @rpc solo en NetManager | `@rpc` | `src/autoload/net_manager.gd` |
| R7 | Engine.time_scale solo en GameFeel | `Engine\.time_scale` | `src/autoload/game_feel.gd` |
| R8 | argumentos de linea de comandos solo en CmdArgs | `OS\.get_cmdline` | `src/core/cmd_args.gd` |
| R9 | limites y motor de PinJoint2D estan rotos en Godot Physics: van por script | `angular_limit_enabled` o `motor_enabled` | Ninguna ruta |

Nota. Fuente: `tools/check_rules.ps1:9-28`. El texto de la segunda columna se copia del campo `Why` de cada regla, sin
tildes como en el script.

### 5.1.3 Formato y archivos de texto

- Formateador: GDScript-formatter 0.27.0 de GDQuest (GDQuest, s. f.), que aplica la guía de estilo oficial. Lo lanza
  `tools\fmt.ps1` sobre `src\` y `tests\` (nunca sobre `addons\`). Sin argumentos solo comprueba (`--check`, sale con
  1 si un archivo no está formateado); con `-Write` reescribe los archivos. Se corre `fmt.ps1 -Write` antes del gate.
- `.editorconfig` (EditorConfig, s. f.): UTF-8, finales LF, salto de línea al final, sin espacios al final de línea;
  en `*.gd`, tabuladores y `max_line_length = 100`; en `*.cmd` y `*.bat`, CRLF.

```ini
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true

[*.gd]
indent_style = tab
max_line_length = 100

[*.{cmd,bat}]
end_of_line = crlf
```

### 5.1.4 Cómo se verifica

Ningún commit de código entra sin `tools\gate.ps1` en verde, y la última línea del gate va en el cuerpo del commit
(`CLAUDE.md`, sección "Cómo se ejecuta Godot"). El gate encadena estos pasos y para en el primer fallo de los cinco
primeros:

1. `tools\import.ps1`: importa el proyecto en modo headless y falla si Godot escaneó `.out`, `.tools` o `tools`.
2. `tools\check_rules.ps1`: reglas R1 a R9 (@tab:d7-lint).
3. `tools\fmt.ps1`: formato con `--check`.
4. `tools\run_tests.ps1`: las 2042 pruebas GUT de `tests/unit/`. `tests/unit/test_scripts_compile.gd` carga todos los
   `.gd` de `src/`, porque el import no compila los scripts sin `class_name` (ADR-001). Con los avisos elevados a
   error, un script sin tipos hace fallar este paso.
5. Escenarios M1 (112 escenarios, 290 corridas) y pares de red M2 (177 pares), descritos en el capítulo 6.

Un resultado es verde solo si no hubo timeout, el código de salida es 0, existe el log, no hay líneas
`SCRIPT ERROR`, `SHADER ERROR` ni `ERROR:` y aparece el centinela esperado (ADR-001). En I4, además, cada pull request
lleva en su descripción la línea `Gate:` de su rama (5.3.2).

Las herramientas no comprueban todo. Estas desviaciones se contaron en el código el 2026-10-23; la lista de señales se
comprobó otra vez en `a383a78`:

- Orden de declaraciones: en 10 scripts el `enum` va antes de las señales, al revés de lo que pide la guía (por
  ejemplo, `src/autoload/match_state.gd:30-45` y `src/autoload/net_manager.gd`). `fmt.ps1` no usa la opción
  `--reorder-code` del formateador, así que el orden no se comprueba.
- Nombres de señal que no están en pasado: `tracks_ready` (`src/fx/music_player.gd:15`), `round_starting`
  (`src/game/round_flow.gd:36`), `ending_due` (`src/lobby/lore_progress.gd:11`), `room_ready`
  (`src/net/transports/eos_room.gd:20`), `platform_closing` (`src/net/transports/eos_service.gd:22`) y `weapon_safe`
  (`src/weapons/weapon_authority.gd:129`).
- El subcomando `lint` del formateador no se usa.

### 5.1.5 Ejemplo de código que cumple el estándar

El fragmento es de `src/input/keyboard_input_provider.gd:76-107`, de la sub-fase P3. El archivo empieza con
`class_name KeyboardInputProvider`, `extends InputProvider` y un comentario `##` que explica la clase. En el
fragmento se ven las funciones estáticas en snake_case con parámetros y retorno tipados, el bucle con tipo, la
conversión con `as` comprobada contra `null` y un comentario `##` encima de cada función pública.

```gdscript
## Nombre de la accion del Input Map de un boton o una direccion: `kb1_jump`, `kb2_move_left`...
static func get_action_name(p_layout: Layout, name: StringName) -> StringName:
	return StringName(ACTION_PREFIXES[p_layout] + String(name))


## Teclas fisicas de una accion del Input Map, en su orden. Vacio si la accion no tiene teclas.
static func get_action_keys(p_layout: Layout, name: StringName) -> Array[Key]:
	var keys: Array[Key] = []
	for event: InputEvent in _get_action_events(p_layout, name):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null and key_event.physical_keycode != KEY_NONE:
			keys.append(key_event.physical_keycode)
	return keys


## Botones del raton de una accion del Input Map, en su orden.
static func get_action_mouse_buttons(p_layout: Layout, name: StringName) -> Array[MouseButton]:
	var buttons: Array[MouseButton] = []
	for event: InputEvent in _get_action_events(p_layout, name):
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event != null:
			buttons.append(mouse_event.button_index)
	return buttons


static func _get_action_events(p_layout: Layout, name: StringName) -> Array[InputEvent]:
	var action: StringName = get_action_name(p_layout, name)
	if not InputMap.has_action(action):
		push_error("Input Map: falta la accion %s (project.godot, seccion [input])" % action)
		return []
	return InputMap.action_get_events(action)
```

`_get_action_events()` es privada: empieza por `_` y no lleva comentario `##`. Si falta una acción en el Input Map,
escribe un `push_error`, que el gate cuenta como fallo.

## 5.2 Estructura de carpetas y nombres

### 5.2.1 Árbol del repositorio

El código se organiza por funcionalidad, como permite la guía del parcial (sección 3.1) y recomienda la documentación
de Godot (Godot Engine, s. f.-f): cada carpeta de `src/` agrupa los scripts y las escenas de una parte del juego.

```text
stick-brawl/
├── project.godot            configuración del proyecto (versión, Input Map, capas)
├── export_presets.cfg       preset "Windows Desktop"
├── icon.png                 icono, dibujado por código (src/debug/icon_maker.gd)
├── default_bus_layout.tres  buses de audio
├── play.cmd  edit.cmd  host.cmd  join.cmd
├── README.md  CHANGELOG.md  CREDITS.md  VERSIONS.md  CLAUDE.md
├── .gitignore  .gitattributes  .editorconfig  .gutconfig.json
├── addons/
│   ├── gut/                         GUT 9.7.1 (solo desarrollo)
│   ├── godot-rapier2d/              Rapier 2D 0.36.0
│   └── epic-online-services-godot/  EOSG 2.3.1 y EOS SDK 1.19.1.2
├── licenses/                godot-LICENSE.txt (va en el zip, sub-fase P2)
├── data/                    recursos .tres
│   ├── abilities/  attacks/  traps/  weapons/
│   ├── eos/                 credentials.example.cfg (credentials.cfg no se versiona)
│   ├── maps/                boss/ castle/ factory/ halloween/ laser/ lava/ woods/
│   └── shield.tres  slow_motion.tres  stickman_config.tres
├── src/
│   ├── abilities/           habilidades por color
│   ├── autoload/            NetManager, PlayerRegistry, MatchState, GameFeel, DebugHarness
│   ├── combat/              knockback, ataques, escudo, autoridad de golpes
│   ├── core/                Settings, CmdArgs, MatchRules, Layers y otros servicios estáticos
│   ├── debug/               DebugHarness y escenarios de prueba (scenarios/sc_*.gd)
│   ├── decision/            Teoría de Decisiones (panel F2)
│   ├── fx/                  efectos, cámara lenta, sintetizadores de música y sonido
│   ├── game/                main.tscn, Main, RoundFlow, MatchReferee, SpawnManager
│   ├── input/               InputRouter y proveedores de teclado, mando y guion
│   ├── levels/              niveles .tscn, catálogo, traps/ y mechanics/ (guardianes)
│   ├── lobby/               sala de entrada (ArenaLobby, LobbyMenu)
│   ├── net/                 protocolo, códec, red local; transports/ (ENet y EOS)
│   ├── stickman/            ragdoll, músculos, movimiento, títere
│   ├── ui/                  HUD, menús, opciones, controles, pantallas de la historia
│   └── weapons/             armas, armas sueltas y director de armas
├── tests/
│   └── unit/                152 archivos test_*.gd (2042 pruebas)
├── tools/                   scripts .ps1 (gate, import, fmt, lint, pruebas, exportación, itch.io)
│   └── docs/                conversor del documento (build_doc.py, burndown_chart.py, word_update.js)
└── docs/                    planes y registros, research/, adr/, diagramas/, parcial/
```

Nota. No se versionan `.godot/`, `.tools/` (motor y herramientas, que se reconstruyen con `VERSIONS.md`) ni `.out/`
(logs, reportes, builds y el video demo). `README.md` y `CHANGELOG.md` se añadieron el 2026-10-23 (`bb23937`), en la
rama del documento.

La @tab:d7-carpetas da el tamaño de cada carpeta de `src/`.

Tabla: Carpetas de src/ por funcionalidad {#tab:d7-carpetas}

| Carpeta | Scripts `.gd` | Escenas `.tscn` | Subcarpetas |
|---|---|---|---|
| `src/abilities/` | 15 | 0 | — |
| `src/autoload/` | 5 | 0 | — |
| `src/combat/` | 8 | 0 | — |
| `src/core/` | 6 | 0 | — |
| `src/debug/` | 125 | 0 | `scenarios/` |
| `src/decision/` | 16 | 0 | — |
| `src/fx/` | 23 | 0 | — |
| `src/game/` | 10 | 1 (`main.tscn`) | — |
| `src/input/` | 12 | 0 | — |
| `src/levels/` | 52 | 8 | `mechanics/`, `traps/` |
| `src/lobby/` | 10 | 0 | — |
| `src/net/` | 14 | 0 | `transports/` |
| `src/stickman/` | 18 | 0 | — |
| `src/ui/` | 20 | 0 | — |
| `src/weapons/` | 28 | 0 | — |
| **Total** | **362** | **9** | |

Nota. Recuento con `git ls-files 'src/*.gd'` y `git ls-files 'src/*.tscn'` en `a383a78`. Casi todos los
nodos se crean por código: solo hay 9 escenas, `main.tscn` y los 8 niveles hechos a mano (`level_test.tscn`,
`level_01.tscn` a `level_05.tscn`, `level_mech.tscn` y `level_mech2.tscn`). En `data/` hay 99 recursos `.tres`, de
ellos 55 mapas.

### 5.2.2 Diferencias con la estructura mínima de la guía

Tabla: Estructura mínima de la guía frente al repositorio {#tab:d7-estructura-guia}

| Elemento de la guía | En el repositorio | Justificación |
|---|---|---|
| `project.godot`, `export_presets.cfg` en la raíz | Igual | — |
| `icon.svg` | `icon.png` (256 × 256) | El icono lo dibuja el juego por código (`src/debug/icon_maker.gd`, escenario `app_icon`) y se guarda como PNG; `project.godot` lo usa con `config/icon="res://icon.png"` |
| `README.md`, `CHANGELOG.md` | Creados el 2026-10-23 (`bb23937`) | Faltaban hasta I4 (DT-20) |
| `.gitignore`, `.gitattributes` | Igual (5.3.5) | — |
| `addons/` con su versión | `addons/gut/` 9.7.1, `addons/godot-rapier2d/` 0.36.0, `addons/epic-online-services-godot/` 2.3.1 | Versiones en `VERSIONS.md` y en @tab:config |
| `assets/` (audio, música, sprites, fuentes) | `assets/fonts/` (Anton y Barlow) y `assets/ui/` (iconos de Kenney), desde la versión 2.0.0; sus licencias en `licenses/` | No hay audio ni sprites externos: el juego genera el arte, los efectos de sonido y las 2 pistas de música por código (`src/fx/sfx_synth.gd`, `src/fx/music_synth.gd`, `src/stickman/stickman_view.gd`) |
| `scenes/` y `scripts/` | `src/<funcionalidad>/` con `.gd` y `.tscn` juntos | La guía admite carpetas por funcionalidad (sección 12.2); así un cambio de una mecánica queda en una sola carpeta |
| `test/` (pruebas y reportes) | `tests/unit/` (`.gutconfig.json`: `"dirs": ["res://tests/unit/"]`) y el reporte de la versión 2.0.0 en `docs/pruebas/reporte_gut_v2.0.0.xml` | Nombre fijado desde la Fase 0 (`ac4393b`). `tools\run_tests.ps1` escribe el reporte JUnit en `.out\gut.xml`; el de la versión entregada se copia a `docs/pruebas/` |
| `docs/` (PDF, diagramas fuente, `adr/`, `planeacion/`, `playtesting/`, `rendimiento/`, `evidencias/`) | `docs/` con los PDF de las versiones 1.0 y 2.0, `adr/` (ADR-001 a ADR-020), `diagramas/` (fuentes PlantUML), `parcial/` (este documento en Markdown), `rendimiento/` (mediciones de la versión 2.0.0), `pruebas/` (reporte GUT) y los registros del proyecto | No hay `planeacion/` (no hubo actas de planeación, D-14), ni `playtesting/` (no hay hojas de sesión, D-10), ni `evidencias/` con la captura de la protección de `main` (no hay regla, D-15). La estructura del código es la desviación D-09 |
| — | `data/` | Recursos `.tres` del juego (ataques, armas, trampas, habilidades, mapas), separados del código porque el juego los carga como datos |
| — | `tools/` | Scripts de PowerShell del gate, la exportación y la publicación; no van en el build (`exclude_filter`) |

### 5.2.3 Convención de nombres

Tabla: Convención de nombres de archivos, nodos, acciones y recursos {#tab:d7-nombres}

| Elemento | Convención | Ejemplo real |
|---|---|---|
| Script | snake_case, igual que su `class_name` en PascalCase | `src/stickman/stickman_puppet.gd` → `StickmanPuppet` |
| Autoload | Nombre global en PascalCase, script en `src/autoload/` | `NetManager` → `res://src/autoload/net_manager.gd` |
| Escena | snake_case | `src/game/main.tscn`, `src/levels/level_01.tscn` |
| Nodo | PascalCase | `Main`, `InputRouter`, `World/LevelSlot`; stickman `P<id>_L<vida>` (lo genera el código) |
| Recurso de datos | snake_case, una carpeta por tipo | `data/weapons/shotgun.tres`, `data/attacks/*.tres` |
| Mapa | Nombre del mapa en snake_case, carpeta por tema | `data/maps/boss/la_puerta_del_castillo.tres` |
| Prueba unitaria | `tests/unit/test_<tema>.gd`, funciones `test_*` | `tests/unit/test_input_map_actions.gd` |
| Escenario M1/M2 | `src/debug/scenarios/sc_<nombre>.gd`; se lanza con `--scenario=<nombre>` | `sc_perf4.gd` → `perf4` |
| Acción del Input Map | `kb1_` o `kb2_` más el botón | `kb1_move_left`, `kb2_jump` |
| Capa de física | snake_case en `project.godot` (`[layer_names]`) | `world_solid`, `body_p1`, `hurtbox` |
| Script de herramienta | `tools/<verbo o tema>.ps1`; `_` para librerías | `tools/gate.ps1`, `tools/_godot.ps1` |

## 5.3 Control de versiones

### 5.3.1 Historia hasta I3

El repositorio está en GitHub, en `https://github.com/KENSHIN11083012/stick-brawl` (remoto `origin` desde el
2026-10-08). Hasta el 2026-10-21 la historia es lineal:

- 148 commits en `main`, del 2026-10-07 13:32 (`2097a68`, "chore: initialize godot 4.7.2 project") al 2026-10-21
  09:07 (`76e0963`). Un solo autor y committer: `KENSHIN11083012` (Erick Ocampo).
- Una sola rama por política del proyecto: "Una sola rama (`main`). Nunca crear ramas" (`CLAUDE.md:17`). No hay
  commits de merge ni pull requests en ese tramo.
- El código se escribió con agentes de IA de Claude Code (Anthropic, s. f.). Los 148 commits lo declaran con la línea
  `Co-Authored-By`: 146 con Claude Opus 5.5 y 2 con Claude Fable 5.1 (`deff375`, `1ae7521`). Erick fijaba el objetivo,
  aprobaba el plan, probaba a mano e integraba.
- Los agentes trabajaban en copias aparte (`git worktree add --detach`, sin ramas) con commits `wip`. Su trabajo se
  traía a `main` con `git cherry-pick -n`, se pasaba el gate completo y se hacía un commit nuevo. Por eso en ese tramo
  no hay ningún commit `wip` en `main`; cuatro tags `wip-*` guardan trabajo aparcado (@tab:d7-tags).
- 121 de los 148 commits llevan la línea `Gate:`. No la llevan 26 commits `docs` que no tocan código ni el `build`
  `4ef070d`.

Esa historia no cumplía dos puntos de la guía (sección 12.3): todo se integraba directamente en `main` y no había pull
requests. Es el riesgo R-04; en I4 se pasó a ramas y pull requests (5.3.2).

La @tab:d7-commits-tipo cuenta los commits de toda la historia de `main` hasta `a383a78`, sin los 14 commits de merge.

Tabla: Commits de main por tipo de Conventional Commits {#tab:d7-commits-tipo}

| Tipo | Commits | % | Ejemplo real |
|---|---|---|---|
| `feat` | 105 | 61,8 % | `9472dec` feat(combat): add smash knockback formula |
| `docs` | 31 | 18,2 % | `176e878` docs: record the reworked intro |
| `test` | 11 | 6,5 % | `cfc474b` test(net): add net pair runner and connection smoke test |
| `fix` | 10 | 5,9 % | `c09ad33` fix(net): show the real network card address when hosting |
| `chore` | 8 | 4,7 % | `76e0963` chore(release): version 0.2.0 |
| `wip` | 2 | 1,2 % | `0115940` wip(input): read keyboard bindings from the Input Map (P3) |
| `build` | 2 | 1,2 % | `4ef070d` build: export the first Windows build with the 4.7.2 templates |
| `refactor` | 1 | 0,6 % | `c33e0ae` refactor(weapons): use one explosion for rockets, grenades, thrusters and the gold pistol |
| **Total** | **170** | **100 %** | |

Nota. Fuente: `git log main --no-merges --format=%s`. Los 170 asuntos cumplen la expresión
`^[a-z]+(\([a-z0-9_-]+\))?!?: .+` (100 %) y 136 llevan ámbito (80,0 %). Los ámbitos más usados son `net` (22),
`levels` (16), `stickman` (11), `weapons`, `decision` y `combat` (8 cada uno). Los porcentajes están redondeados a
una cifra decimal.

### 5.3.2 Ramas y pull requests en I4

El 2026-10-23 Erick decidió usar ramas y pull requests desde ese día para cumplir la guía (`docs/STATUS.md`, sección
"Parcial de Diseño Multimedia y Videojuegos", commit `621930a`). La forma real de trabajo fue esta:

1. Cada sub-fase del parcial va en su propia rama, con el prefijo `feat/` y un nombre que dice qué trae
   (`feat/p1-pause`, `feat/p8b-boss-attacks`). Las ramas están encadenadas: cada una sale de la anterior y su pull
   request (GitHub, s. f.-a) se abrió contra ella, para que cada sub-fase se revisara sin repetir lo de las anteriores.
2. Cada pull request lleva una descripción con cuatro apartados: qué cambia, pruebas nuevas, la línea `Gate:` del gate
   completo de su rama y el orden de integración.
3. El 2026-10-26, entre las 06:46 y las 06:47, los 14 pull requests se integraron en `main` en orden, de #1 a #14, cada
   uno con su commit de merge (`Merge pull request #N from KENSHIN11083012/<rama>`), que conserva los commits de la
   rama. Erick pidió integrarlos sin esperar la revisión de Daniel Arteaga y Andres Rodriguez (`docs/HANDOFF.md`,
   sección 0): en GitHub ninguno tiene revisión registrada.
4. Los dos commits `wip` de la rama de P3 no se reescribieron, porque la rama ya estaba publicada y reescribirla exigía
   un push forzado; entraron en `main` con el merge de #1.
5. Después de integrarse, las ramas de las sub-fases se eliminan y queda solo `main`. El documento del parcial, los
   ADR, `README.md` y `CHANGELOG.md` se escribieron en la rama `docs/parcial`.

La @tab:d7-pr lista los pull requests de I4. Cada uno está en
`https://github.com/KENSHIN11083012/stick-brawl/pull/<número>`.

Tabla: Pull requests de I4 {#tab:d7-pr}

| # | Rama | Contenido | Commit de la sub-fase | Gate de la rama | Merge en `main` |
|---|---|---|---|---|---|
| 1 | `feat/p3-input-map` | P3: teclas del teclado leídas del Input Map; pantalla de controles | `0115940`, `c3b181f` | gut 1968/1968 \| M1 262/262 \| M2 176/176 | `47f9422` |
| 2 | `feat/p1-pause` | P1: pausa de la partida local y `Reiniciar ronda` | `07e82af` | gut 1975/1975 \| M1 263/263 \| M2 176/176 | `589cf25` |
| 3 | `feat/p2-credits` | P2: pantalla de créditos y licencia de Godot en el zip | `a45d4a9` | gut 1980/1980 \| M1 265/265 \| M2 176/176 | `949de14` |
| 4 | `feat/p4-hitbox` | P4: golpes en todo el cuerpo y a un rival tumbado | `892d3e0` | gut 1983/1983 \| M1 267/267 \| M2 176/176 | `4de77b0` |
| 5 | `feat/p5-empty-gun` | P5: aviso `SIN BALAS` sobre el jugador | `c25eac7` | gut 1987/1987 \| M1 268/268 \| M2 176/176 | `1d888c9` |
| 6 | `feat/p6a-body` | P6a: el cuerpo se mueve como el original | `bf2c90b` | gut 1996/1996 \| M1 270/270 \| M2 176/176 | `b88169e` |
| 7 | `feat/p6b-strike-fx` | P6b: media luna del golpe y manchas de color | `9aa367b` | gut 1999/1999 \| M1 271/271 \| M2 176/176 | `f676b87` |
| 8 | `feat/p7-deadly-traps` | P7: trampas mortales y trampas que castigan | `887e005` | gut 2002/2002 \| M1 271/271 \| M2 176/176 | `309a441` |
| 9 | `feat/p8a-boss-stages` | P8a: fases por tiempo de los guardianes, más castigo y avisos en rojo | `203c407` | gut 2012/2012 \| M1 275/275 \| M2 176/176 | `92b700f` |
| 10 | `feat/p6c-punch-body` | P6c: el golpe con todo el cuerpo | `cbe9634` | gut 2020/2020 \| M1 277/277 \| M2 176/176 | `19f69c8` |
| 11 | `feat/p6d-run-body` | P6d: correr como el original | `14c5885` | gut 2024/2024 \| M1 279/279 \| M2 176/176 | `837ec51` |
| 12 | `feat/p8b-boss-attacks` | P8b: un ataque nuevo por guardián, mortal en la fase 3 | `1cfdede` | gut 2033/2033 \| M1 283/283 \| M2 177/177 | `0fa8b24` |
| 13 | `feat/p9-crouch` | P9: agacharse con abajo | `2067f0a` | gut 2038/2038 \| M1 285/285 \| M2 177/177 | `d15cc43` |
| 14 | `feat/p10-match-chain` | P10: partidas encadenadas sin volver a la sala | `4dc40ea` | gut 2041/2041 \| M1 287/287 \| M2 177/177 | `95ce5d9` |

Nota. Fuente: `git log --first-parent main`, el cuerpo de cada commit y `gh pr list --state all` (GitHub, s. f.-c). Todas
las líneas de gate empiezan por `import OK | lint OK | fmt OK`. Autor de los 14 pull requests: `KENSHIN11083012`.

### 5.3.3 Convención de commits

Los mensajes siguen Conventional Commits 1.0.0 (Conventional Commits, s. f.): `tipo(ámbito): descripción`. El
ámbito es la carpeta o el tema (`net`, `levels`, `input`, `tools`…). La descripción va en inglés, en imperativo y en
minúscula. El cuerpo explica qué cambia y por qué, y termina con la línea `Gate:` y la línea de coautoría del agente
de IA. Ejemplo real (`4dc40ea`, sub-fase P10):

```text
feat(match): chain matches into the next level without the lobby

When a match ends the host starts the next one on the next level with the
same players; each spawns at the free spawn point closest to where they
were. "Leave to lobby" still returns to the lobby (ADR-011, sub-phase P10).

Also end boss_attacks step C at a shared round time so the client no
longer records between the respawn and invincibility events.

Gate: import OK | lint OK | fmt OK | gut 2041/2041 | M1 287/287 | M2 177/177

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

El "ADR-011" de ese mensaje es la numeración de `docs/DECISIONS.md`; en este documento esa decisión es ADR-017 (DT-18).

Tipos que se usan: `feat` (función nueva del juego o de las herramientas), `fix` (corrección de un defecto), `test`
(pruebas y escenarios), `docs` (solo documentación), `refactor` (cambio interno sin cambio de comportamiento),
`build` (exportación) y `chore` (entorno, herramientas, versiones). `wip` marca trabajo a medias en una copia o una
rama; solo los dos de P3 llegaron a `main`. Los commits de merge de los pull requests llevan el asunto que pone GitHub
y, en el cuerpo, el título del pull request.

### 5.3.4 Releases y tags

Las versiones siguen el versionado semántico (Preston-Werner, s. f.). La versión del juego está en `project.godot`
(`config/version`) y en `export_presets.cfg` (`application/file_version` y `application/product_version`). Tiene tres
versiones publicadas:

- 0.1.0 en `a2f084f` (2026-10-19), primera build para itch.io, sin tag.
- 0.2.0 en `76e0963` (2026-10-21), con el tag anotado `v0.2.0` (creado el 2026-10-23) y su release de GitHub, "Super
  Stick Brawl v0.2.0", con el build `super-stick-brawl-v0.2.0-win64.zip` (53 676 270 bytes) adjunto: es la release
  intermedia que pide la guía.
- 1.0.0, la versión del parcial anterior (2026-10-26), con el tag anotado `v1.0.0`, su release de GitHub con el zip de Windows
  (51,3 MB; SHA-256 `2d8fba6cf818b2cb64e27ad8dbb85c8f984a0b9777a48ce6949b993b1ceb7c66`) y la misma build en itch.io. Su gate: `import OK | lint OK | fmt OK | gut 2042/2042 | M1 290/290 | M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)`.

- 2.0.0, la versión entregada en el parcial final (2026-12-04), con el tag anotado `v2.0.0` y su release de GitHub
  con el zip de Windows. Entre las dos, el arte de la fase 10 se publicó en itch.io como `1.0.0+9bcca33` (2026-10-28),
  sin cambiar `config/version` ni crear una release de GitHub. No hay versiones 1.1.0 ni 1.2.0 (desviación D-12).

`Protocol.VERSION` es aparte y solo sube cuando cambian los mensajes de red: 23 en la 0.2.0 y 26 en la 1.0.0 (24 en
P7, 25 en P8a y 26 en P8b). La versión 2.0.0 no cambia los mensajes y sigue en 26, así que un build 1.0.0 y uno 2.0.0
pueden jugar juntos. La @tab:d7-tags lista los tags.

Tabla: Tags del repositorio {#tab:d7-tags}

| Tag | Tipo | Commit | Fecha | Mensaje o uso |
|---|---|---|---|---|
| `fase-0` | Anotado | `e0d2148` | 2026-10-07 | "fin de fase 0: entorno, tests, harness y gate" |
| `fase-1` | Anotado | `9a0b2af` | 2026-10-07 | "fin de fase 1: stickman controlable (hito H1)" (H-01) |
| `fase-2` | Anotado | `89f4652` | 2026-10-07 | "Fase 2: ragdolls sincronizados en red (codigo). Pendiente de Erick: hito H2 y export de Windows." |
| `fase-3` | Anotado | `a713496` | 2026-10-07 | "Fase 3: enrutado de entrada, pulsa para unirte, fases de partida y lobby" |
| `fase-4` | Ligero | `2492a21` | 2026-10-08 | Fin de la Fase 4, combate (H-02) |
| `fase-5` a `fase-9` | Anotados | `a383a78` | 2026-10-26 | "Fase N del plan cerrada (etiqueta puesta el 2026-10-26 sobre main; la fase se cerro antes, ver docs/STATUS.md)" |
| `wip-abilities` | Ligero | `deff375` | 2026-10-08 | Habilidades antes de integrarlas (está en `main`) |
| `wip-strike` | Ligero | `922086a` | 2026-10-08 | Trabajo aparcado, fuera de `main` (2 commits) |
| `wip-weapons` | Ligero | `952dc0a` | 2026-10-08 | Trabajo aparcado, fuera de `main` (7 commits); integrado después con commits nuevos |
| `wip-physics` | Ligero | `cbf3080` | 2026-10-14 | Trabajo aparcado, fuera de `main` (16 commits); integrado después con commits nuevos |
| `v0.2.0` | Anotado | `76e0963` | 2026-10-23 | "Super Stick Brawl 0.2.0"; release de GitHub con el zip del build |
| `v1.0.0` | Anotado | `3e5fa84` | 2026-10-26 | Versión del parcial anterior (H-07); release de GitHub con el zip del build |
| `fase-10` | Ligero | `91e964a` | 2026-10-28 | Fin de la fase 10, arte definitivo (H-08) |
| `v2.0.0` | Anotado | Commit de `main` de la entrega del parcial final | 2026-12-04 | Versión entregada (H-09); release de GitHub con el zip del build |

Nota. Fuente: `git tag -n9`, `git cat-file -t <tag>` y `gh release view`. Las fechas de los tags ligeros son las de su
commit. Desde la Fase 5 el trabajo se hizo en paralelo y por lotes, y los tags `fase-5` a `fase-9` se pusieron juntos
al cerrar el parcial. La fase 10 del plan (arte definitivo) se cerró el 2026-10-28 con el tag ligero `fase-10`; la
11 (falta probar el build de itch.io en otro PC) sigue abierta y no tiene tag. Las sub-fases P1 a P10 no son fases del plan y no llevan tag `fase-N`.

Los pasos para publicar una versión, en el PC de referencia, son estos (GitHub, s. f.-b):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1
git tag -a v2.0.0 -m "Super Stick Brawl 2.0.0"
git push origin v2.0.0
powershell -NoProfile -ExecutionPolicy Bypass -File tools\export.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\smoke_build.ps1
gh release create v2.0.0 .out\build\super-stick-brawl-win64.zip --title "Super Stick Brawl 2.0.0" --notes-file <notas de la versión>
powershell -NoProfile -ExecutionPolicy Bypass -File tools\publish_itch.ps1 -Target kenshin1108/super-stick-brawl
```

Las notas de cada release salen de su sección de `CHANGELOG.md` (capítulo 7).

### 5.3.5 Archivos de Godot en git

`.gitignore` y `.gitattributes` siguen la recomendación de Godot para el control de versiones (Godot Engine,
s. f.-m): se excluye `.godot/` (y con ella `.godot/export_credentials.cfg`) y los finales de línea se normalizan a LF.

```text
# Godot 4
.godot/
/android/
*.translation

# herramientas locales y salidas del agente
.tools/
.out/
/build/
*.tmp

# ajustes locales de prueba (tools/set_physics.ps1); nunca se versionan
/override.cfg

# generador de SFX (fase 10)
node_modules/

# credenciales de Epic Online Services (las escribe Erick; plantilla en data/eos/credentials.example.cfg)
/data/eos/credentials.cfg

# Claude Code
.claude/settings.local.json

# NO ignorar: *.uid, *.import, export_presets.cfg, .gutconfig.json, .editorconfig
```

```text
* text=auto eol=lf
*.cmd text eol=crlf
*.bat text eol=crlf
*.svg text eol=lf
*.png binary
*.jpg binary
*.webp binary
*.wav binary
*.ogg binary
*.mp3 binary
*.ttf binary
*.otf binary
*.dll binary
```

Los `.uid` y `.import` sí se versionan, porque Godot los necesita para resolver las referencias. Las credenciales de
EOS (`data/eos/credentials.cfg`) no entran en git; el repositorio solo trae la plantilla
`data/eos/credentials.example.cfg`. No se usa Git LFS: los binarios son pocos y pequeños (`VERSIONS.md`).

### 5.3.6 Control de versiones después de v1.0.0

La guía del parcial final pide ramas de corta duración, `main` protegida con al menos una aprobación, Conventional
Commits en commits y títulos de pull request, pull requests revisados por otro integrante (al menos 9 en el grupo de 3,
con al menos 3 propios y 3 revisiones por integrante) y tags publicados. La @tab:d7-post-v1 compara cada punto con lo
que hay en el repositorio después del tag `v1.0.0`.

Tabla: Control de versiones después de v1.0.0 frente a la guía {#tab:d7-post-v1}

| Punto de la guía | Mínimo (grupo de 3) | En el repositorio | Evidencia |
|---|---|---|---|
| Repositorio público | Abre sin iniciar sesión | Sí, desde antes de la entrega del parcial final | `gh api repos/KENSHIN11083012/stick-brawl`: `"visibility": "public"` (2026-12-04) |
| Historial y tag `v1.0.0` conservados | Sin `git push --force` sobre `main` | Sí: `v1.0.0` apunta a `3e5fa84` y `main` lo contiene | `git rev-parse v1.0.0^{commit}` y `git merge-base --is-ancestor v1.0.0 main` |
| Estrategia de ramas | Ramas cortas `feat/…`, `fix/…`; nadie integra directo en `main` | No: los 16 commits posteriores a `v1.0.0` (I5) y los de I6, incluidos los tres de Daniel Arteaga (`7956742`, `a329887`, `de9ed92`), entraron directamente en `main` | `git log --first-parent v1.0.0..main` |
| `main` protegida | Regla con una aprobación obligatoria y captura | No hay regla | API de GitHub: «Branch not protected» (2026-12-04); desviación D-15 |
| Conventional Commits | Todos los commits de `main` y títulos de PR | No del todo: los commits de Erick posteriores a `v1.0.0` siguen la convención (`feat(art)`, `feat(ui)`, `docs(status)`, `docs(parcial)`, `docs`); los tres de Daniel Arteaga («Fix formatting issues in README.md», «Update CREDITS.md with audio quality note», «Add support for additional binary file types») no | `git log v1.0.0..main --format=%s` filtrado con la expresión del Anexo H de la guía: 3 fuera de la convención (`7956742`, `a329887`, `de9ed92`) |
| Pull requests revisados | 9 en el grupo; 3 propios y 3 revisiones por integrante | 0 después de `v1.0.0`. Los 14 de I4 se integraron sin revisión (G1-04) | `gh pr list --state merged` |
| Tags nuevos | 3 (v1.1.0, v1.2.0 y v2.0.0), publicados con su build | 1 release (`v2.0.0`) y el tag ligero `fase-10` | `git ls-remote --tags origin`; desviación D-12 |
| Participación por integrante | Commits, PR y revisiones de cada uno | Erick Ocampo (`KENSHIN11083012`) y tres commits de Daniel Arteaga (`AntionART`); ningún pull request ni revisión de nadie después de `v1.0.0` | @tab:contribuciones; desviación D-13 |

Nota. La guía considera que un pull request fusionado sin revisión no cuenta, y que un integrante sin commits, pull
requests ni revisiones no evidencia participación (sección 17.6). El documento lo declara tal cual en la sección 1.9 y
no presenta como existente ningún pull request, revisión ni regla de protección.

## 5.4 Gestión de configuración

La @tab:config registra cada elemento que hace falta para reproducir el build y el documento. Las versiones salen de
`VERSIONS.md`, que guarda también la URL de descarga y el SHA-256 de cada archivo. Las plantillas de exportación tienen
la misma versión que el editor (4.7.2-stable), como pide Godot (Godot Engine, s. f.-c).

Tabla: Elementos de configuración {#tab:config}

| Elemento | Versión o valor | Ubicación o fuente | Licencia u observación |
|---|---|---|---|
| Editor de Godot | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | `.tools\godot\Godot_v4.7.2-stable_win64.exe` y `_console.exe` (no versionados); URL y SHA-256 en `VERSIONS.md:7-8` (exe estándar `AB1824F8…B22424`) | MIT. La guía pide 4.5; se usa 4.7.2 porque Rapier 0.36.0 exige 4.7 (`compatibility_minimum = 4.7`; ADR-011) |
| Plantillas de exportación | 4.7.2-stable | `%APPDATA%\Godot\export_templates\4.7.2.stable\`; tpz SHA-256 `F298490B…248011`, SHA-512 comprobado contra la release oficial (`VERSIONS.md:12`) | MIT. Misma versión que el editor; `tools\export.ps1` sale con 2 si faltan |
| Renderizador | Forward Plus, driver `d3d12` en Windows | `project.godot:19` (`config/features`), `:163-165` (`rendering_device/driver.windows="d3d12"`, `viewport/hdr_2d=true`, `msaa_2d=2`) | El zip no lleva `D3D12Core.dll` (DT-06) |
| Física | Rapier2D, 120 ticks por segundo | `project.godot:157-159` | El tick no se cambia (`CLAUDE.md`) |
| Versión del juego | 2.0.0 | `project.godot` (`config/version`); `export_presets.cfg` (`application/file_version` y `application/product_version`, 2.0.0.0) | Tag `v2.0.0` |
| Versión del protocolo de red | `Protocol.VERSION = 26` | `src/net/protocol.gd:10` | Igual en 1.0.0 y 2.0.0; las builds 0.2.0 (versión 23) no se unen |
| Fuentes del juego | Anton 2.116 (caja vertical ajustada) y Barlow SemiBold 1.408 | `assets/fonts/`; origen y SHA-256 en `VERSIONS.md` | SIL OFL 1.1 (`licenses/OFL-Anton.txt`, `licenses/OFL-Barlow.txt`). Van en el build (ADR-018) |
| Iconos de teclas y mando | Kenney Input Prompts 1.5A | `assets/ui/input_prompts.png` (27 iconos); SHA-256 del zip, de la imagen y de la licencia en `VERSIONS.md` | CC0 1.0 (`licenses/Kenney-Input-Prompts.txt`). Van en el build (ADR-018) |
| Integración continua | No hay | Sin `.github/workflows/` | Las pruebas corren en local con `tools\gate.ps1` y `tools\run_tests.ps1` (1.8) |
| Presets de exportación | `[preset.0]` "Windows Desktop", x86_64, `export_path=".out/build/super-stick-brawl.exe"`, `embed_pck=false` | `export_presets.cfg` | `exclude_filter` deja fuera `tests/*`, `addons/gut/*`, `tools/*`, `docs/*` y `*.md`; `include_filter` mete las `.gdextension` y `data/eos/credentials.cfg` (DT-04, DT-05, DT-07). `tools\export.ps1` añade al zip `CREDITS.md` y las licencias de Godot, Rapier y EOSG en `licenses/` |
| Complemento de pruebas | GUT 9.7.1 (tag `v9.7.1`) | `addons/gut/` (`plugin.cfg`: `version="9.7.1"`); zip SHA-256 `14969AA4…AA4086` (`VERSIONS.md:9`); configuración en `.gutconfig.json` | MIT (Bitwes, s. f.). Solo desarrollo, no va en el build. La guía cita 9.5.0, la serie de Godot 4.5 |
| Motor de físicas 2D | Godot Rapier Physics 2D 0.36.0 | `addons/godot-rapier2d/`; zip SHA-256 `6C2C8EA8…CF542A` (`VERSIONS.md:11`) | MIT (appsinacup, s. f.); dentro de la DLL van rapier y salva, con Apache 2.0 (`THIRDPARTY.txt`). Va en el build (ADR-002) |
| Juego por internet | EOSG 2.3.1 | `addons/epic-online-services-godot/`; zip SHA-256 `929D1FCB…30EE1` (`VERSIONS.md:13`) | MIT (Lourenco, s. f.). Va en el build (ADR-008) |
| EOS SDK | 1.19.1.2 | `addons/epic-online-services-godot/bin/windows/EOSSDK-Win64-Shipping.dll` y `bin/windows/x64/xaudio2_9redist.dll` | Licencia del EOS SDK de Epic (Epic Games, s. f.). Credenciales en `data/eos/credentials.cfg`, no versionado; sin él `EosService` queda en `NO_CREDENTIALS` |
| Formateador | GDScript-formatter 0.27.0 | `.tools\gdscript-formatter\gdscript-formatter.exe`; SHA-256 del exe `5B579AD9…E23A73` (`VERSIONS.md:10`) | MIT (GDQuest, s. f.). Solo desarrollo |
| Publicación en itch.io | butler 15.32.0 | `.tools\butler\` (`VERSIONS.md:14`) | MIT (itch.io, s. f.). No va en el build (ADR-009) |
| Releases de GitHub | gh 2.102.0 | `.tools\gh\bin\gh.exe` (`VERSIONS.md:16`) | MIT (GitHub, s. f.-c). No va en el build |
| Control de versiones | Git 2.56.0 | Instalado en el PC de la documentación | GPL 2.0 |
| Diagramas | PlantUML 1.2025.4 con Java 1.8.0_341 | `.tools\plantuml\plantuml-1.2025.4.jar` (`VERSIONS.md:15`) | GPL 3.0 (PlantUML, s. f.). Solo documentación; usa su motor de dibujo interno, sin Graphviz |
| Conversor del documento | Python 3.14.4, solo biblioteca estándar | `tools/docs/build_doc.py`, `tools/docs/burndown_chart.py`; lo lanza `tools\build_docs.ps1` | PSF. Solo documentación |
| Índices y PDF del documento | Microsoft Word (Office 16.0.14332.20255) | `tools/docs/word_update.js` (por `cscript`) | Licencia de Microsoft Office. Solo documentación |
| Sistema operativo | Windows 10 Pro 10.0.19045 (PC de la documentación, Ryzen 3 PRO 4350G); Windows 11 Pro 10.0.26200 (PC de referencia, Ryzen 7 7800X3D) | — | El gate completo, la exportación y la release se hacen en el PC de referencia (@tab:d8-entorno) |

Nota. Los SHA-256 se acortan con `…`; los completos están en `VERSIONS.md`. Git, Java, Python y Word se leyeron en el
PC de la documentación el 2026-10-23 (`git --version`, `java -version`, `python --version` y las propiedades de
`WINWORD.EXE`). `.tools\` no se versiona: se reconstruye descargando cada archivo de la URL de `VERSIONS.md` y
comprobando su SHA-256.

Para reproducir el build basta con: clonar el repositorio, poner el Godot 4.7.2 y el formateador en `.tools\` según
`VERSIONS.md`, instalar las plantillas 4.7.2-stable, copiar `data/eos/credentials.example.cfg` como
`data/eos/credentials.cfg` con los datos del producto en el Epic Developer Portal (sin ellas el juego funciona, pero no
por internet) y correr `tools\import.ps1`, `tools\gate.ps1` y `tools\export.ps1`. El manual técnico (capítulo 7)
detalla cada paso.

## 5.5 Deuda técnica

La @tab:deuda registra la deuda técnica al cierre de I6 (2026-12-04); DT-01 a DT-21 vienen de la versión 1.0 y
DT-22 a DT-24 son nuevas. En `src/` no hay marcas `TODO`, `FIXME` ni
`HACK`: toda la deuda sale de los registros del proyecto (`docs/HANDOFF.md`, `docs/STATUS.md`), de los logs de pruebas
y de la revisión del código para este documento. La prioridad es una estimación del equipo. Las deudas pagadas en I4
se conservan en la tabla con el commit que las pagó.

Tabla: Registro de deuda técnica {#tab:deuda}

| ID | Descripción | Ubicación | Causa | Impacto | Plan y prioridad |
|---|---|---|---|---|---|
| DT-01 | Quien va sobre una caja física que cae se separa hasta ~45 px en un cliente (22 px en el anfitrión) | `BoxAuthority` (`src/levels/mechanics/box_authority.gd`), `LooseWeapon.Track` (`src/weapons/loose_weapon.gd`) | El cliente arranca la caja con ~26 px/s y no modela el `LINEAR_DAMP` 0,2 del anfitrión | Solo en el nivel de prueba 201; Erick lo aceptó el 2026-10-15 | Mandar la velocidad en el paquete o modelar el freno en `Track`. Baja. Erick |
| DT-02 | Pares M2 intermitentes por la granularidad del reloj de Windows (15,6 ms) | Escenarios M2 (`src/debug/scenarios/`) | Pruebas que leen tiempos muy justos | Gates que se repiten (R-05, DF-26). En I4 aparecieron `ko_stocks/m3` y `mech_platform/rider_host` (5 de 5 al repetirlos) y se corrigió `boss_attacks/lethal_client` (`4dc40ea`) | Pruebas tolerantes al reloj, sin bajar umbrales sin el OK de Erick. Media. Erick |
| DT-03 | `perf4` mide con reloj de pared y depende de la carga de la máquina y del procesador | `src/debug/scenarios/sc_perf4.gd` | Medida de tiempo real con umbral de 1,5 ms fijado en el Ryzen 7 7800X3D | Falsos fallos: el 2026-10-23 dio 1,745 y 1,756 ms en el Ryzen 3 PRO 4350G (DF-27, R-06); en el de referencia da 0,83 ms | Mientras tanto, gate completo solo en el PC de referencia; cambiar a una medida que no dependa de la carga. Media. Erick |
| DT-04 | `src/debug/` (escenarios y `DebugHarness`) va entero en el build | `export_presets.cfg` (`exclude_filter`) | `tools\smoke_build.ps1` usa `net_smoke` dentro del build | Cientos de KB de más y `--scenario=` disponible en el exportado | Excluir `src/debug/scenarios/*` y usar `smoke_build.ps1 -Normal`. Baja. Erick |
| DT-05 | El `.exe` dice "Godot Engine" en sus propiedades y no lleva icono | `export_presets.cfg` (`application/modify_resources=false`, `application/icon=""`) | Hace falta `rcedit`, una descarga sin aprobar | Aspecto poco cuidado en Windows | Aprobar `rcedit` y rellenar el preset. Baja. Erick |
| DT-06 | El zip no lleva `D3D12Core.dll`; el arranque con ventana en otro PC no está comprobado | Build (`project.godot:163` pide `d3d12`) | Sin probar las DLL del Agility SDK | Puede caer a Vulkan o no arrancar (R-09) | Probar el build de itch.io en otro PC (fase 11 del plan). Alta. Erick |
| DT-07 | Credenciales de cliente de EOS dentro del `.pck`, extraíbles, con el sandbox Live | `data/eos/credentials.cfg` (`include_filter`) | ADR-008 | Uso indebido posible de la organización de Epic (R-11) | Aceptada: Erick descartó el sandbox de desarrollo aparte el 2026-10-21 (`docs/ITCH.md`). Baja. Erick |
| DT-08 | Teclas escritas en el código fuera del Input Map: unirse en la sala (`ARENA_KB1_KEYS`, `ARENA_KB2_KEYS`), salir (Tab, Retroceso), Esc de los menús y el texto `PLAYER_HELP` | `src/input/device_join.gd:85-98`, `:113-114`; `src/ui/match_menu.gd:43`; `src/lobby/lobby_menu.gd:392`; `src/ui/debug_overlay.gd:12-20` | P3 solo pasó al Input Map las acciones de juego | Si alguien cambia una tecla en Project Settings, estas no la siguen | Leerlas del Input Map o sacarlas de las acciones. Media. Erick |
| DT-09 | El mando no tiene acciones en el Input Map | `GamepadInputProvider.BUTTONS` (`src/input/gamepad_input_provider.gd:16-22`) | Botones escritos como constantes | La columna de mando de la tabla del Input Map sale de constantes, no de Project Settings | Añadir acciones de mando o declararlo en @tab:input-map. Baja. Erick |
| DT-10 | Capas `projectile` (8) y `hazard` (12) con nombre pero sin ningún nodo | `project.godot:140-153`; `src/core/layers.gd:17`, `:21` | Los proyectiles van por rayos y las trampas por geometría | Capas vacías en @tab:capas | Quitarlas o marcarlas como reservadas. Baja. Erick |
| DT-11 | La opción "sin habilidades" no se puede cambiar desde la sala | `src/input/device_join.gd`; cajas en `src/lobby/arena_lobby.gd` | Solo existe H o LB en el lobby de paneles (`--classic-menu`) | Función que el jugador normal no ve | Añadir una caja en la sala o quitarla del documento. Baja. Erick |
| DT-12 | `MatchMenu` decía al cliente "Dejas la partida y vuelves al menu principal", pero vuelve a su sala | `src/ui/match_menu.gd` (`CONFIRM_CLIENT`) | Texto anterior a la sala jugable | El texto no coincidía con lo que pasa | Pagada en P1 (`07e82af`): "Dejas la partida y vuelves a tu sala" |
| DT-13 | Avisos `WARNING: Nodes with non-equal opposite anchors ...` en la corrida de GUT (34 el 2026-10-23) | `tests/unit/test_hud.gd` (o el `Hud` que monta) | Sin analizar | No hace fallar: el gate solo cuenta las líneas `ERROR:` | Buscar el nodo con anclas opuestas distintas. Baja. Erick |
| DT-14 | 6 nodos huérfanos al arrancar (no crecen) | Arranque de `Main` | No se ha buscado cuáles son | Ninguno medido | Buscarlos con los monitores de `Performance`. Baja. Erick |
| DT-15 | Con mala red, el sonido y las chispas de un golpe de trampa salen una ida y vuelta tarde | `HitFeel` (`src/fx/hit_feel.gd`) | El lanzamiento ya se predice; los efectos no | Efecto retrasado en red | Adelantarlos en `HitFeel`. Baja. Erick |
| DT-16 | La espada y la lanza de otros jugadores no suenan al atacar, solo al conectar | Títere (`StickmanPuppet`) | El inicio del ataque del títere no viaja por la red | Falta un sonido en red | Mandar el inicio del ataque. Baja. Erick |
| DT-17 | Un arma quieta bajo un ascensor que baja se queda dentro de la plataforma hasta que sube | Armas sueltas (`LooseWeapon`) | Sin analizar | Solo visual | Analizar la colisión del arma posada con la plataforma que baja. Baja. Erick |
| DT-18 | Documentos del repositorio desactualizados: `docs/PROTOCOL.md` (versión 7 frente a 26), "56 mapas" (`docs/HANDOFF.md:89`, `docs/ITCH.md:44`), `docs/MAPAS.md:225` (jefes "no existen aun"), `docs/LORE.md`, `docs/PLAN.md` §9, `VERSIONS.md:24`, `docs/DECISIONS.md:42`, `CLAUDE.md:17` (una sola rama). Además, `docs/DECISIONS.md` numera ADR-010b a ADR-010d (trampas y guardianes) y ADR-011 (partidas encadenadas) con números que en `docs/adr/` son otras decisiones; en este documento son ADR-014 a ADR-017 | `docs/`, `VERSIONS.md`, `CLAUDE.md` | El código avanzó sin actualizar los planes | Incoherencia entre registros del repositorio y build (R-07); el documento usa los datos del código | Corregirlos o marcarlos como históricos; renumerar en `docs/DECISIONS.md` las decisiones posteriores a ADR-009 como ADR-014 a ADR-017. Alta. Andres, con Erick para `CLAUDE.md` |
| DT-19 | P1 y P2 no tenían pruebas | `tests/unit/`, `src/debug/scenarios/` | Aún no estaban construidas | Sin pruebas de pausa, `Reiniciar ronda` ni créditos | Pagada en P1 y P2: `test_pause_clock.gd` y escenario `pause_local` (`07e82af`); `test_credits_screen.gd` y escenario `credits` (`a45d4a9`) |
| DT-20 | `CREDITS.md` no mencionaba la Apache 2.0 de rapier y salva ni las fuentes `.ttf` de GUT con `OFL.txt`; faltaban `README.md` y `CHANGELOG.md` | `CREDITS.md`; raíz del repositorio | Créditos escritos antes de revisar `THIRDPARTY.txt` | Atribución incompleta (guía 9.7) | Pagada: `CREDITS.md` corregido en P2 (`a45d4a9`); `README.md` y `CHANGELOG.md` en `bb23937` |
| DT-21 | El aviso `SIN BALAS` no tiene prueba en red: no está comprobado que solo lo vea el PC del jugador | `EmptyGunMarker` (`src/weapons/empty_gun_marker.gd`) | `sc_empty_gun` corre en un solo proceso | Un aviso de más o de menos en un cliente | Añadir un par M2 al escenario. Baja. Erick |
| DT-22 | Diagramas que no dibujan lo de la versión 2.0: el de casos de uso no tiene CU-12 y el de componentes C4 no dibuja las pieles, los paisajes, el logo ni los iconos | `docs/diagramas/casos_uso.puml`, `docs/diagramas/c4_componentes.puml` | La versión 2.0 del documento se hizo en una iteración de un día | Lo que falta está en las tablas (@tab:cu-lista, @tab:d5-componentes) | Añadirlos a los diagramas. Baja. Andres Rodriguez |
| DT-23 | No hay integración continua: las pruebas solo corren en local | Sin `.github/workflows/` | El gate necesita Godot 4.7.2, Rapier y la máquina en silencio (`perf4`) | Un cambio podría entrar sin pruebas si se salta el gate | Un flujo de GitHub Actions con las pruebas GUT en modo headless. Media. Erick |
| DT-24 | `CLAUDE.md` sigue con la regla de la rama única y con la ruta del PC de referencia (`C:\Users\erick\...`) | `CLAUDE.md` | Se escribió antes del parcial | Choca con el flujo de ramas y pull requests que pide la guía; en otro PC hay que cambiar la ruta de los scripts | Actualizar las políticas cuando se adopte el flujo de pull requests. Media. Erick |

Nota. Fuentes: DT-01, DT-15, DT-16 y DT-17, `docs/HANDOFF.md` §4.3 y `docs/STATUS.md:4228-4242`; DT-02,
`docs/STATUS.md:4491-4494` y las líneas `Gate:` de I4; DT-03, `docs/STATUS.md:1542-1545` y la sección del parcial de
`docs/STATUS.md`; DT-04 y DT-05, `docs/STATUS.md:2562-2570`; DT-06, `docs/HANDOFF.md:32-34`; DT-07, `docs/ITCH.md`;
DT-13, `.out\logs\tests.log` del 2026-10-23; DT-14, `docs/STATUS.md:2497-2499`; DT-21, `docs/STATUS.md`, sección P5;
DT-08 a DT-12 y DT-18 a DT-20, revisión del código para este documento. El responsable sale de los roles de @tab:raci.

En I4 se pagaron DT-12, DT-19 y DT-20. En I5 e I6 no se pagó ninguna; DT-03 se materializó otra vez el 2026-12-04
(`perf4` dio 1,86, 1,72 y 1,83 ms por tick en el equipo secundario, 6.4). De las cuatro deudas de prioridad alta del inicio de la iteración siguen
abiertas DT-06, que depende de probar el build en otro PC, y DT-18. Las de prioridad media y baja quedan abiertas en la versión
1.0.0 y se declaran en las limitaciones conocidas de las notas de la versión (capítulo 7).

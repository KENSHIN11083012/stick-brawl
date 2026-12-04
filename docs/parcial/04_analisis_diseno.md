# 4. Análisis y diseño

Este capítulo describe cómo está construido por dentro el build de Super Stick Brawl: su arquitectura en los tres
niveles del modelo C4, los patrones de diseño que se ven en el código, los modelos UML (clases, secuencia, estados y
actividades), el árbol de escenas y nodos, las señales, el Input Map, las capas de colisión, los datos y la
persistencia, y los registros de decisiones de arquitectura (ADR). Todos los nombres de clases, nodos, funciones,
señales, acciones y archivos se escriben igual que en el repositorio. Los datos corresponden a la versión 1.0.0: la
rama `main` con las sub-fases P1 a P10 del parcial integradas (pull requests #1 a #14, 2026-10-26). Cada diagrama
tiene su archivo fuente PlantUML en `docs/diagramas/`, con las rutas y líneas del código que representa en su
cabecera.

## 4.1 Arquitectura

La arquitectura se documenta con el modelo C4 (Brown, s. f.), en sus tres niveles: contexto, contenedores y
componentes. Los diagramas se dibujaron con PlantUML (PlantUML, s. f.) y su biblioteca C4-PlantUML (plantuml-stdlib,
s. f.); cada uno lleva su propia leyenda. El nivel 3 es opcional para un grupo de 3 integrantes (guía, Tabla 4) y se
entrega completo (ver 1.8).

Antes de los diagramas conviene fijar cuatro rasgos que condicionan todo el diseño:

- **Una sola escena principal.** El motor abre `res://src/game/main.tscn` (`project.godot`, `run/main_scene`) y nunca
  se cambia de escena: los niveles se cargan y se descargan como nodos dentro de `Main/World/LevelSlot` (4.4.1).
- **El anfitrión decide.** En red, un PC hace de anfitrión (peer 1) y los demás solo hablan con él. En partida local
  el propio PC es su anfitrión con un `OfflineMultiplayerPeer`, así que el mismo código sirve para los dos casos
  (`src/autoload/net_manager.gd:10-11`).
- **Física de ragdoll.** Cada jugador son 11 cuerpos `RigidBody2D` unidos por 10 `PinJoint2D` sobre el motor de
  física Rapier 2D 0.36.0, a 120 ticks por segundo (ADR-002, ADR-010).
- **Todo por código.** Salvo `main.tscn` y las escenas de los niveles clásicos, los nodos (jugadores, menús, HUD,
  trampas) se crean por código con fábricas `static func create(...)`.

### 4.1.1 Nivel 1: contexto

La @fig:c4-contexto muestra el juego como un único sistema, las personas que lo usan y los sistemas externos con los
que habla. La @tab:d5-c4-contexto describe cada elemento.

![Diagrama de contexto de Super Stick Brawl (C4, nivel 1)](../diagramas/c4_contexto.png){#fig:c4-contexto}

Nota. Elaboración propia con C4-PlantUML. Fuente: `docs/diagramas/c4_contexto.puml` (DIAG-02).

Tabla: Elementos del diagrama de contexto {#tab:d5-c4-contexto}

| Elemento | Tipo C4 | Qué hace o qué relación tiene con el juego | Dónde se ve en el repositorio |
|---|---|---|---|
| Super Stick Brawl | Sistema | Juego de lucha de plataformas 2D para Windows x86_64, hecho con Godot 4.7.2 y GDScript | `project.godot` (`config/name`, `config/version`) |
| Jugador local | Persona | De 1 a 4 por PC: teclado 1 con ratón (KB1), teclado 2 (KB2) y mandos | `src/input/input_router.gd:11-13` |
| Jugador remoto | Persona externa | Juega desde otro PC con el mismo build | `docs/PROTOCOL.md` |
| Equipo de desarrollo | Persona | Exporta el build y lo sube a itch.io | `tools/export.ps1`, `tools/publish_itch.ps1` |
| Otro PC con Super Stick Brawl | Sistema externo | Anfitrión o cliente de una sesión por IP o red local: ENet por UDP 24565; balizas de búsqueda en UDP 24566 y 24567 | `src/net/protocol.gd:11`; `src/net/lan_discovery.gd:14-19` |
| Epic Online Services | Sistema externo | Entrada anónima con el Device ID del PC, sala con código `SSB-` y conexión P2P con relay de Epic | `src/net/transports/eos_service.gd:1-17`; `eos_room.gd:20-37`; ADR-008 |
| itch.io | Sistema externo | Página de descarga del zip de Windows; las builds se suben con butler al canal `windows` | ADR-009; `docs/ITCH.md` |

### 4.1.2 Nivel 2: contenedores

En C4 un contenedor es algo que se ejecuta o guarda datos por separado. En el build de Windows son el ejecutable, el
paquete de recursos, las bibliotecas nativas (Rapier, EOSG y el EOS SDK) y el archivo de ajustes en `user://` (@fig:c4-contenedores y
@tab:d5-c4-contenedores).

![Diagrama de contenedores de Super Stick Brawl (C4, nivel 2)](../diagramas/c4_contenedores.png){#fig:c4-contenedores}

Nota. Elaboración propia con C4-PlantUML. Fuente: `docs/diagramas/c4_contenedores.puml` (DIAG-03).

Tabla: Contenedores del build de Windows {#tab:d5-c4-contenedores}

| Contenedor | Tecnología | Qué hace o qué guarda | Fuente |
|---|---|---|---|
| `super-stick-brawl.exe` | Plantilla de exportación release de Godot 4.7.2, Windows x86_64, D3D12 | Ejecuta el juego; carga el `.pck` y las GDExtension | `export_presets.cfg` (`binary_format/architecture="x86_64"`); `project.godot` (`rendering_device/driver.windows="d3d12"`) |
| `super-stick-brawl.pck` | Paquete de recursos de Godot (`embed_pck=false`, sin cifrar) | Escenas, scripts, `data/*.tres`, los `.gdextension` y `data/eos/credentials.cfg`; excluye `tests/`, `addons/gut/`, `tools/` y `docs/` | `export_presets.cfg` (`include_filter`, `exclude_filter`); `tools/export.ps1` |
| `libgodot_rapier.windows.x86_64-pc-windows-msvc.dll` | GDExtension Rapier 2D 0.36.0 | Motor de física 2D (`2d/physics_engine="Rapier2D"`) | `addons/godot-rapier2d/godot-rapier2d.gdextension`; ADR-002 |
| `libeosg.windows.template_release.x86_64.dll` | GDExtension EOSG 2.3.1 | Puente entre GDScript y el EOS SDK (singleton `IEOS`) | `addons/epic-online-services-godot/eosg.gdextension`; ADR-008 |
| `EOSSDK-Win64-Shipping.dll` y `x64/xaudio2_9redist.dll` | EOS SDK 1.19.1.2 | SDK nativo de Epic y su dependencia de audio | `eosg.gdextension` (`[dependencies]`); `VERSIONS.md` |
| `user://settings.cfg` | `ConfigFile` (texto) | Ajustes, reposo de los mandos, nombre y progreso del lore (4.5.3); al lado, la caché `user://eosg-cache` | `src/core/settings.gd:33`; `src/net/transports/eos_service.gd:269` |

Nota. `user://` es la carpeta `stick-brawl` del usuario (`config/use_custom_user_dir=true` y
`config/custom_user_dir_name="stick-brawl"` en `project.godot`). Todo lo demás viaja dentro del zip
`super-stick-brawl-win64.zip` que genera `tools/export.ps1`.

### 4.1.3 Nivel 3: componentes

La @fig:c4-componentes abre el ejecutable: los 5 autoloads, las clases con estado estático y los nodos de `Main`, con
las llamadas y señales principales entre ellos. La @tab:d5-componentes describe cada componente.

![Diagrama de componentes del ejecutable (C4, nivel 3)](../diagramas/c4_componentes.png){#fig:c4-componentes}

Nota. Elaboración propia con C4-PlantUML. Fuente: `docs/diagramas/c4_componentes.puml` (DIAG-04). Las flechas con
nombre de función son llamadas; las que llevan nombre de señal (`phase_changed`, `hit_proposed`, `level_loaded`…) son
conexiones de señales (4.4.3). Los componentes de la versión 2.0.0 (pieles, paisajes, logo e iconos) son
piezas de dibujo dentro de `FxRig` y de `Main/UI` y no cambian las relaciones del diagrama, por eso no se dibujan
aparte; están en la @tab:d5-componentes.

Tabla: Componentes del ejecutable y su responsabilidad {#tab:d5-componentes}

| Componente | Tipo | Responsabilidad | Script |
|---|---|---|---|
| `NetManager` | Autoload (`Node`) | Sesión de red y único punto de paso de los mensajes: peticiones (cualquier PC → anfitrión), eventos (anfitrión → todos, numerados) y estado (snapshots no fiables). Único script con `@rpc` (6 RPC) | `src/autoload/net_manager.gd` |
| `PlayerRegistry` | Autoload (`Node`) | Quién juega: 4 huecos (`player_id` 0 a 3) con color, "listo" y nombre. Solo el anfitrión cambia la tabla y la difunde entera | `src/autoload/player_registry.gd` |
| `MatchState` | Autoload (`Node`) | Estado replicado de la partida, sin reglas: fase, ronda, nivel, % de daño, vidas, reloj, invencibilidad y corona | `src/autoload/match_state.gd` |
| `GameFeel` | Autoload (`Node`) | Cámara lenta del KO que decide la partida; único sitio que toca `Engine.time_scale` | `src/autoload/game_feel.gd` |
| `DebugHarness` | Autoload (`Node`) | Corre un escenario de prueba con `--scenario=<nombre>`; sin ese argumento no hace nada | `src/autoload/debug_harness.gd` |
| `Settings` | Clase estática (`RefCounted`) | Lee, valida y guarda `user://settings.cfg`; avisa de cambios con `Settings.events` | `src/core/settings.gd` |
| `ContentDB`, `AbilityDB`, `LevelCatalog`, `MatchRules`, `Protocol`, `CmdArgs` | Clases estáticas (`RefCounted`) | Catálogos de ataques, armas, habilidades y mapas; reglas puras de la partida; formato de los mensajes; argumentos de línea de comandos | `src/core/`, `src/abilities/ability_db.gd`, `src/levels/level_catalog.gd`, `src/net/protocol.gd` |
| `Main` | `Node` (raíz de `main.tscn`) | Crea los nodos que faltan, enlaza las señales entre ellos, decide qué pantalla se ve (`_update_view`) y pone en pausa la partida local mientras el menú de la partida está abierto (`_apply_pause`) | `src/game/main.gd` |
| `ArenaLobby` | `Node` | Sala de entrada jugable (salas `LOCAL` y `ONLINE`), cajas de color, nivel y red, inicio de la partida al eliminar a un amigo | `src/lobby/arena_lobby.gd` |
| `InputRouter`, `DeviceJoin` | `Node` | Leen teclados y mandos y entregan un `PlayerInput` por jugador; unen y quitan dispositivos | `src/input/input_router.gd`, `src/input/device_join.gd` |
| `RoundFlow` | `Node` | Única máquina que cambia de fase, solo en el anfitrión; reinicia la ronda y encadena una partida con la siguiente (4.3.3) | `src/game/round_flow.gd` |
| `MatchReferee` | `Node` | KO (también los de una trampa mortal, `host_trap_ko`), vidas, reaparición, reloj, ganador y corona (en el anfitrión) | `src/game/match_referee.gd` |
| `LevelLoader` | `Node` | Carga y descarga el nivel de la ronda en `World/LevelSlot` | `src/levels/level_loader.gd` |
| `SpawnManager` | `Node` | Crea y libera los `Stickman` propios y los `StickmanPuppet` de otros PCs | `src/game/spawn_manager.gd` |
| `Stickman` | `Node2D` | El jugador: ragdoll de 11 `Segment`, músculos, carrera, salto, agachado, ataque, escudo y habilidad | `src/stickman/stickman.gd` |
| `CombatAuthority` | `Node` | Cadena del golpe: propuesta del atacante, validación del anfitrión, aplicación en el PC de la víctima y confirmación del % | `src/combat/combat_authority.gd` |
| `AbilityAuthority` | `Node` | Valida y difunde los usos de las habilidades de color | `src/abilities/ability_authority.gd` |
| `WeaponAuthority` | `Node` | Caída, recogida, disparo y lanzamiento de armas; aviso `SIN BALAS` sobre el jugador (`EmptyGunMarker`) | `src/weapons/weapon_authority.gd`, `src/weapons/empty_gun_marker.gd` |
| `TrapAuthority` | `Node` | Trampas (las mortales y las que castigan), mecánicas de mapa y guardianes del nivel cargado | `src/levels/traps/trap_authority.gd` |
| `RagdollRelay` | `Node` | Envía y reenvía los snapshots de los ragdolls (30 por segundo) | `src/net/ragdoll_relay.gd` |
| `CameraRig`, `FxRig`, `HitFeel`, `SfxPlayer`, `MusicPlayer` | `Node` y `Camera2D` | Cámara de grupo, partículas (también las manchas de color de los golpes), media luna del golpe (`StrikeTrail`), respuesta a los golpes, efectos de sonido y música | `src/game/camera_rig.gd`, `src/fx/` |
| `Main/UI` | `Control` | `Hud`, `MatchMenu`, `ResultsOverlay`, `Options`, `CreditsScreen` y el resto de pantallas | `src/ui/`, `src/lobby/lobby_menu.gd` |
| `DecisionTracker`, `AnalysisPanel` | `Node`, `Control` | Datos y panel F2 de Teoría de Decisiones | `src/decision/decision_tracker.gd`, `src/ui/analysis_panel.gd` |
| Pieles y paisajes por tema (versión 2.0.0) | `RefCounted` (pieles) y `Node2D` (paisajes, dentro de `Main/FxRig/Backdrop`) | Dibujan las plataformas y el fondo de cada tema; `LevelTheme.make_skin` elige la piel y `ThemeScenery` reúne lo común de los paisajes | `src/levels/skins/*_skin.gd`, `src/fx/*_backdrop.gd`, `src/fx/theme_scenery.gd` |
| `LogoView`, `InputPrompts`, `WeaponSheet` (versión 2.0.0) | `Control` y clases estáticas | Logo dibujado en vivo, iconos de teclas y mando de la pantalla de controles y hoja de siluetas de armas | `src/ui/logo_view.gd`, `src/ui/input_prompts.gd`, `src/fx/weapon_sheet.gd` |

## 4.2 Patrones de diseño

La @tab:d5-patrones resume los patrones que aplica el proyecto. Los cuatro primeros son los que pide la guía (máquina
de estados, autoload como singleton, observador con señales y composición de escenas); los otros tres también están
en el código y explican cómo se reparten las responsabilidades. Después de la tabla va un fragmento real de cada uno,
copiado del repositorio.

Tabla: Patrones de diseño aplicados {#tab:d5-patrones}

| Patrón | Problema que resuelve | Dónde se aplica (escena, script) | Alternativa considerada | Consecuencias (ventajas y costos) |
|---|---|---|---|---|
| Máquina de estados (Nystrom, 2014) | Que todas las pantallas, reglas y PCs estén de acuerdo en qué momento de la partida se está (sala, carga, cuenta atrás, ronda, fin) | `MatchState.Phase` (`src/autoload/match_state.gd:30-42`) y `RoundFlow._physics_process` (`src/game/round_flow.gd:98-120`); también `AttackController.Phase`, `ShieldController.State`, `MatchMenu.View` y `NetManager.Mode` | Que cada pantalla decida por su cuenta con banderas sueltas | Ventaja: un solo lugar decide (el anfitrión) y todos aplican el mismo anuncio `MATCH_PHASE`. Costo: cada cambio anuncia el estado entero |
| Autoload como singleton (Godot Engine, s. f.-i) | Estado de sesión y de partida que sobrevive a la carga de niveles y que leen HUD, reglas y red | Los 5 autoloads de `project.godot` (`[autoload]`): `NetManager`, `PlayerRegistry`, `MatchState`, `GameFeel`, `DebugHarness` | Pasar referencias de nodo en nodo; para los ajustes se eligió a propósito una clase con estado estático (`Settings`, `src/core/settings.gd:1-5`) | Ventaja: acceso global por nombre y orden de arranque fijo. Costo: acoplamiento global; se limita con la regla de que solo el anfitrión los cambia |
| Observador con señales (Godot Engine, s. f.-l) | Que la interfaz, el sonido y las reglas reaccionen a cambios sin que el emisor los conozca | Todas las conexiones se hacen por código (4.4.3). Ejemplo: `MatchState.percent_changed` → `Hud._on_percent_changed` (`src/ui/hud.gd:206-213`) | Que `MatchState` llame al HUD directamente | Ventaja: el HUD "no tiene lógica de juego" (`hud.gd:10-11`) y se prueba aparte. Costo: el flujo se sigue peor; por eso el mapa de señales de 4.4.3 |
| Composición de escenas y nodos (Godot Engine, s. f.-h) | Armar piezas reutilizables sin herencia profunda | `main.tscn` contiene a `InputRouter`, `World`, `SpawnManager`, `LevelLoader`…; `LevelLoader.load_level` instancia el nivel dentro de `World/LevelSlot`; `Stickman.create` compone 11 `Segment`, 10 `PinJoint2D`, `Hitbox` y 11 `Hurtbox` (uno por segmento) | Una escena `.tscn` por cada pieza (jugador, HUD, menús) | Ventaja: los niveles son escenas o datos intercambiables y todo el jugador se crea en una función que se prueba. Costo: el árbol del jugador no se ve en el editor; se documenta en @fig:d6-arbol-stickman |
| Estrategia | Leer teclados, mandos y jugadores simulados de la misma forma | `InputProvider` y sus subclases `KeyboardInputProvider`, `GamepadInputProvider` y `ScriptInputProvider` (`src/input/`); también `Transport` → `EnetTransport` y `EosTransport` (`src/net/`) | Un `if` por dispositivo dentro de `Stickman` | Ventaja: `Stickman` solo lee `PlayerInput`, y las pruebas sustituyen al jugador por un guion. Costo: una clase más por dispositivo |
| Método plantilla | Que las cuatro habilidades sigan el mismo ciclo (preparar, empezar, avanzar, terminar) | `Ability` define `prepare`, `start`, `tick`, `finish` y `blocks_actions` (`src/abilities/ability.gd:72-95`); `AbilityDash`, `AbilityBlink`, `AbilityStomp` y `AbilityShockwave` los redefinen; mismo esquema en `Trap` → `MechProp` → `MechBoss` (por ejemplo, `Trap.is_lethal_at`, que `MechBoss` redefine para que solo mate su ataque nuevo en la fase 3) | Una función por habilidad con su propio ciclo | Ventaja: `AbilityController.physics_update` es igual para todas. Costo: el ciclo común limita habilidades muy distintas |
| Datos como recurso (`Resource`) | Ajustar ataques, armas, habilidades y mapas sin tocar código | `AttackData`, `WeaponData`, `Ability`, `LevelDef`, `StickmanConfig`… con sus `.tres` en `data/` (4.5.1) | Constantes dentro de cada script | Ventaja: los números se ven en el Inspector y se validan al arrancar (`ContentDB.report_problems()`). Costo: un error de datos se descubre al ejecutar, no al compilar |

### 4.2.1 Máquina de estados: `RoundFlow`

Solo el anfitrión avanza las fases. Cada tick de física mira la fase actual y, cuando se cumple la condición, pasa a
la siguiente y la anuncia. Al terminar una partida, si `chain_matches` está encendido (lo enciende `Main` al jugar),
empieza la siguiente en otro nivel en lugar de volver a la sala (`src/game/round_flow.gd:98-120`):

```gdscript
func _physics_process(_delta: float) -> void:
	if not NetManager.is_host() or MatchState.phase == MatchState.Phase.LOBBY:
		return
	if PlayerRegistry.get_player_count() == 0:
		# No queda nadie que juegue: la partida no tiene sentido.
		_enter_lobby()
		return
	var now_ms: int = NetManager.now_ms()
	match MatchState.phase:
		MatchState.Phase.LOADING:
			_step_loading(now_ms)
		MatchState.Phase.ROUND_END:
			if now_ms >= _deadline_ms:
				if MatchState.round_number >= rounds_per_match:
					_announce_match_end(now_ms)
				else:
					_begin_loading(MatchState.round_number + 1)
		MatchState.Phase.MATCH_END:
			if now_ms >= _deadline_ms:
				if _can_chain():
					_chain_next_match()
				else:
					_enter_lobby()
```

### 4.2.2 Autoload como singleton: `MatchState`

Los autoloads se declaran en `project.godot`, en este orden (`NetManager` primero, porque los demás se conectan a sus
señales al arrancar):

```ini
[autoload]

NetManager="*res://src/autoload/net_manager.gd"
PlayerRegistry="*res://src/autoload/player_registry.gd"
MatchState="*res://src/autoload/match_state.gd"
GameFeel="*res://src/autoload/game_feel.gd"
DebugHarness="*res://src/autoload/debug_harness.gd"
```

`MatchState` prepara sus tablas y se suscribe a la red en su `_ready` (`src/autoload/match_state.gd:112-121`):

```gdscript
func _ready() -> void:
	_percent_tenths.resize(Protocol.MAX_PLAYERS)
	_stocks.resize(Protocol.MAX_PLAYERS)
	_ko_credits.resize(Protocol.MAX_PLAYERS)
	_invincible_until_ms.resize(Protocol.MAX_PLAYERS)
	_invincible_life.resize(Protocol.MAX_PLAYERS)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)
```

### 4.2.3 Observador: `MatchState` y `Hud`

El emisor declara la señal con un comentario de documentación (`src/autoload/match_state.gd:50-55`):

```gdscript
## Cambio el % de dano de un jugador (valor absoluto).
signal percent_changed(player_id: int, percent: float)
## Cambiaron las vidas de un jugador (valor absoluto).
signal stocks_changed(player_id: int, stocks: int)
## Llego el estado entero de vidas y reloj (MATCH_STOCKS): quien juega, limite de tiempo, reloj.
signal rules_changed
```

El HUD se suscribe y no conoce a quien emite (`src/ui/hud.gd:206-213`):

```gdscript
func _ready() -> void:
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.rules_changed.connect(rebuild)
	MatchState.stocks_changed.connect(_on_stocks_changed)
	MatchState.percent_changed.connect(_on_percent_changed)
	PlayerRegistry.changed.connect(rebuild)
	resized.connect(_place)
	rebuild()
```

### 4.2.4 Composición: el nivel dentro de `World/LevelSlot`

`LevelLoader` instancia la escena del nivel (o la construye a partir de un `LevelDef`) y la cuelga dentro de la escena
principal, sin cambiar de escena (`src/levels/level_loader.gd:137-151`):

```gdscript
## Carga el nivel `level_id` (liberando el que hubiera). Devuelve false si ese nivel no existe.
func load_level(level_id: int) -> bool:
	if not has_level(level_id):
		push_error("LevelLoader: no existe el nivel %d" % level_id)
		return false
	unload_level()
	var started_usec: int = Time.get_ticks_usec()
	var level: Level = make_level(level_id)
	level.name = "Level"
	_slot.add_child(level)
	_level = level
	_level_id = level_id
	_last_load_ms = (Time.get_ticks_usec() - started_usec) / 1000.0
	level_loaded.emit(level_id)
	return true
```

### 4.2.5 Estrategia, método plantilla y datos como recurso

`InputRouter.bind_device` elige el proveedor de entrada según el dispositivo; el resto del juego solo ve un
`PlayerInput` (`src/input/input_router.gd:109-120`):

```gdscript
func bind_device(local_index: int, kind: DeviceKind, device_id: int = 0) -> bool:
	var provider: InputProvider = null
	match kind:
		DeviceKind.KB1:
			provider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB1)
		DeviceKind.KB2:
			provider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB2)
		DeviceKind.PAD:
			provider = GamepadInputProvider.new(device_id)
		_:
			return false
	var id: int = device_id if kind == DeviceKind.PAD else 0
```

`AbilityController.physics_update` recorre el mismo ciclo para cualquier habilidad
(`src/abilities/ability_controller.gd:92-105`), y cada subclase redefine solo sus pasos; `AbilityBlink` teletransporta
al jugador en `start` y no bloquea otras acciones (`src/abilities/ability_blink.gd:62-68`):

```gdscript
func physics_update(stunned: bool) -> bool:
	_used_this_tick = false
	if ability == null or stickman == null:
		return false
	if active:
		if stunned:
			_stop(true)
		else:
			elapsed_ticks += 1
			if not ability.tick(self):
				_stop(false)
	elif not stunned and _is_pressed():
		_try_use()
	return _used_this_tick or (active and ability.blocks_actions())
```

```gdscript
func start(ctx: AbilityController) -> void:
	ctx.stickman.teleport(ctx.use_vector)
	ctx.shift_velocity(ctx.use_velocity * (velocity_keep - 1.0))


func blocks_actions() -> bool:
	return false
```

Los números de cada ataque están en un recurso de datos. Este es el principio de `data/attacks/jab.tres`:

```ini
[resource]
script = ExtResource("1_attack")
id = 1
display_name = "Jab"
damage = 5.0
base_knockback = 20.0
knockback_growth = 40.0
angle_degrees = 30.0
reach = 60.0
```

## 4.3 Modelos UML

Los diagramas siguen la notación de UML 2.5.1 (Object Management Group [OMG], 2017) y corresponden al código
entregado: cada clase es un script de GDScript, cada llamada o señal existe con ese nombre y cada estado sale de un
`enum` o de una condición del código. Cuando un estado no tiene nombre en el código (por ejemplo, LANZADO o MAREADO),
se escribe en mayúsculas y la cabecera del archivo `.puml` lo marca como descriptivo.

### 4.3.1 Diagramas de clases

Las 232 clases con `class_name` de `src/` (sin contar `src/debug/`) no caben en un diagrama legible, así que se
dibujaron tres vistas con las 28 clases núcleo y sus jerarquías. En cada clase, el estereotipo dice de qué tipo de
Godot hereda (`extends`); los atributos y métodos llevan sus tipos tal como están en el código; las señales llevan el
estereotipo «signal».

- @fig:clases, núcleo de la partida, la red y el mundo: `Main`, `RoundFlow`, `MatchReferee`, `SpawnManager`,
  `LevelLoader`, `Level` y los autoloads `MatchState`, `NetManager` y `PlayerRegistry`.
- @fig:d5-clases-jugador, el jugador y el combate: `Stickman` (compuesto por 11 `Segment`, 10 `PinJoint2D`, `Hitbox`,
  11 `Hurtbox`, `Jump`, `AttackController` y `ShieldController`), `InputRouter`, `PlayerInput`, `CombatAuthority`,
  `Knockback` y `AttackData`.
- @fig:d5-clases-2, las jerarquías de herencia: `InputProvider` y sus 3 subclases; `Ability` y sus 4 subclases;
  `Trap` → `MechProp` → `MechBoss` → `BossDoorkeeper`, `BossArmour`, `BossJester` y `BossThrone`; `Transport` →
  `EnetTransport` y `EosTransport`; y los recursos `AttackData`, `WeaponData`, `LevelDef` y `MechGuardian`.

![Diagrama de clases: núcleo de la partida, la red y el mundo](../diagramas/clases_nucleo.png){#fig:clases}

Nota. Elaboración propia. Fuente: `docs/diagramas/clases_nucleo.puml` (DIAG-05).

![Diagrama de clases: el jugador y el combate](../diagramas/clases_jugador.png){#fig:d5-clases-jugador}

Nota. Elaboración propia. Fuente: `docs/diagramas/clases_jugador.puml`.

![Diagrama de clases: jerarquías de herencia](../diagramas/clases_jerarquias.png){#fig:d5-clases-2}

Nota. Elaboración propia. Fuente: `docs/diagramas/clases_jerarquias.puml` (DIAG-06).

### 4.3.2 Diagramas de secuencia

Se dibujaron cinco flujos: los cuatro de la versión 1.0 y, en la versión 2.0 del documento, el paso de un nivel al
siguiente, que la guía del parcial final hace obligatorio junto con el guardado y la carga (el de la opción). En todos,
la flecha llena es una llamada y la flecha abierta una señal. En red, lo que el
anfitrión decide viaja como evento y cada PC lo aplica; en partida local los tres papeles (atacante, anfitrión y
víctima) son el mismo proceso.

- **Golpe fuerte que conecta** (@fig:d5-sec-golpe). Al soltar el ataque tras cargarlo 36 ticks o más,
  `AttackController` empieza el golpe fuerte; en su fase `ACTIVE` el `Hitbox` toca un `Hurtbox` y emite `victim_hit`;
  `Stickman` emite `hit_proposed`; `CombatAuthority` envía la petición `HIT` con `NetManager.send_request`. El
  anfitrión la valida (`_find_discard_reason`), calcula daño y lanzamiento con `Knockback.compute` y
  `Knockback.resolve` y difunde el evento `HIT`. El PC de la víctima la lanza con `Stickman.apply_knockback` y responde
  `HIT_RESULT`; el anfitrión confirma con `HIT_COMMIT` y el % absoluto; `MatchState` emite `percent_changed` y el `Hud`
  lo muestra.
- **KO, pérdida de vida y reaparición** (@fig:d5-sec-ko). `MatchReferee._report_own_kos` avisa con la petición `KO`
  cuando el jugador sale de la zona de muerte; el anfitrión llama a `_host_ko`, que anuncia el KO y quita al jugador
  (`host_despawn_player`); a los 1500 ms (`RESPAWN_DELAY_MS`) `_host_respawn_due` lo hace reaparecer con 2000 ms de
  invencibilidad (`INVINCIBLE_MS`). Si queda uno solo con vidas (`MatchRules.is_decided`), `RoundFlow.host_end_round`
  y `_announce_match_end` llevan a `ResultsOverlay`. Una trampa mortal sigue el mismo camino desde el anfitrión:
  `TrapAuthority._host_lethal` llama a `MatchReferee.host_trap_ko`, que anuncia el KO con la causa `KoCause.TRAP`.
- **Movimiento especial Blink** (@fig:d5-sec-blink). `AbilityController._try_use` comprueba la puerta
  (`AbilityAuthority.can_use_now`) y el enfriamiento; `AbilityBlink.prepare` busca un hueco libre y `start` llama a
  `Stickman.teleport`; el uso se predice en local (`ability_predicted`) y se envía al anfitrión, que lo acepta
  (evento `ABILITY`) o lo rechaza (`ABILITY_DENIED`).
- **Cambio y guardado de una opción** (@fig:d5-sec-opcion). `Settings.boot` lee `user://settings.cfg` al arrancar;
  en Opciones, `Options._step` llama a `Settings.set_value`, que aplica el volumen al bus `Music` y emite
  `Settings.events.changed`; al salir, `Options._save_if_dirty` llama a `Settings.save`.
- **Paso de un nivel al siguiente** (@fig:d5-sec-nivel; CU-12). Tras `MATCH_END` y sus 3000 ms de resultados,
  `RoundFlow._can_chain` decide si se encadena. Si sí, `_chain_next_match` guarda dónde quedó cada jugador, elige el
  nivel con `LevelLoader.get_round_level` y `_begin_loading` anuncia `LOADING`; cada `LevelLoader` descarga el nivel
  anterior y carga el nuevo en `World/LevelSlot` (`load_level`) y avisa con la petición `LEVEL_LOADED`; con todos
  cargados, `_begin_countdown` anuncia `COUNTDOWN` y hace aparecer a cada jugador en `get_carried_spawn`. Si no,
  `_enter_lobby` devuelve a todos a la sala. No hay `change_scene_to_file()`: el nivel cambia dentro de `Main`
  (4.4.2).

![Secuencia: golpe fuerte que conecta, validado por el anfitrión](../diagramas/sec_golpe_fuerte.png){#fig:d5-sec-golpe}

Nota. Elaboración propia. Fuente: `docs/diagramas/sec_golpe_fuerte.puml` (DIAG-07).

![Secuencia: KO, pérdida de vida, reaparición y fin de la partida](../diagramas/sec_ko_reaparicion.png){#fig:d5-sec-ko}

Nota. Elaboración propia. Fuente: `docs/diagramas/sec_ko_reaparicion.puml` (DIAG-08).

![Secuencia: movimiento especial Blink](../diagramas/sec_habilidad_blink.png){#fig:d5-sec-blink}

Nota. Elaboración propia. Fuente: `docs/diagramas/sec_habilidad_blink.puml` (DIAG-09).

![Secuencia: cambio y guardado de una opción](../diagramas/sec_guardar_opcion.png){#fig:d5-sec-opcion}

Nota. Elaboración propia. Fuente: `docs/diagramas/sec_guardar_opcion.puml` (DIAG-10).

![Secuencia: paso de un nivel al siguiente con las partidas encadenadas](../diagramas/sec_cambio_nivel.png){#fig:d5-sec-nivel}

Nota. Fuente: `docs/diagramas/sec_cambio_nivel.puml` (DIAG-32), nueva en la versión 2.0 del documento.

### 4.3.3 Diagramas de estados

La guía pide al menos tres máquinas: el jugador con sus movimientos especiales, un enemigo y el ciclo del juego. Se
entregan esas tres y dos más (el menú de la partida y la sesión de red). La @tab:d5-maquinas las resume.

Tabla: Máquinas de estado del build {#tab:d5-maquinas}

| Máquina | Estados (nombre en el código) | Dónde está | Figura |
|---|---|---|---|
| Jugador (`Stickman`), con sus movimientos especiales | Regiones concurrentes: control y aturdimiento (CONTROL, LANZADO, FLINCH, RECUPERANDO); movimiento (de pie, corriendo, agachado con `Locomotion.crouching`, en el aire); salto (`Jump.Action`: `GROUND_JUMP`, `AIR_JUMP`, `DROP`); ataque (`AttackController.Phase`: `IDLE`, `STARTUP`, `ACTIVE`, `RECOVERY`, con la carga del golpe fuerte); escudo (`ShieldController.State`: `DOWN`, `RAISING`, `UP`); habilidad (LISTA, ACTIVA, EN COOLDOWN); vida (EN JUEGO, KO, INVENCIBLE, ELIMINADO) | `src/stickman/stickman.gd:259-350`; `locomotion.gd:20-46`; `jump.gd:11-16`; `attack_controller.gd:40-45`; `shield_controller.gd:17-21`; `src/abilities/ability_controller.gd:92-107` | @fig:estados-jugador |
| Enemigo: guardián `BossDoorkeeper` (el Portero, mapa 160) | REPOSO, AVISO, ATAQUE y MAREADO, en tres fases según la hora de la ronda (FASE 1, FASE 2, FASE 3) y con el ataque nuevo en las vueltas impares desde la fase 2; todo se calcula con funciones puras de la hora (`get_stage_at`, `get_phase_at`, `is_new_attack_at`, `is_lethal_at`, `is_stunned_at`) | `src/levels/mechanics/mech_boss.gd:88-149`, `:160-162`; `boss_doorkeeper.gd:3-14` | @fig:estados-jefe |
| Ciclo del juego | `MatchState.Phase`: `LOBBY`, `LOADING`, `COUNTDOWN`, `PLAYING`, `ROUND_END`, `MATCH_END`; la pausa de la partida local no es una fase: es el árbol en pausa con la hora de la partida congelada | `src/autoload/match_state.gd:30-42`; `src/game/round_flow.gd:98-120`, `:201-213`, `:297-324`; `src/game/main.gd:679-683` | @fig:estados-juego |
| Menú de la partida | Cerrado y `MatchMenu.View`: `LIST`, `CONFIRM` (para salir o para reiniciar, `MatchMenu.Confirm`: `LEAVE`, `RESTART`), `OPTIONS` | `src/ui/match_menu.gd:29-39`, `:195-226` | @fig:d5-estados-menu |
| Sesión de red | `NetManager.Mode`: `OFFLINE`, `HOSTING`, `CONNECTING`, `CLIENT` | `src/autoload/net_manager.gd:22-27`, `:154-211` | @fig:d5-estados-red |

El stickman no tiene un `enum` único: su estado es la combinación de varias máquinas que `Stickman._physics_process`
avanza cada tick en orden fijo (entrada y salto, habilidad, escudo, ataque). Por eso la @fig:estados-jugador es un
estado compuesto con regiones concurrentes. Estando aturdido, la entrada se ignora, el escudo baja y el ataque se
corta. Los movimientos especiales del capítulo 2.4 aparecen como transiciones: el doble salto (`AIR_JUMP`, si quedan
`air_jumps`), el golpe fuerte cargado (soltar `attack` tras 36 ticks o más) y la habilidad del color (`ability`, con
su enfriamiento). Desde la sub-fase P9, `Locomotion.update` agacha al jugador cuando está en el suelo, sin moverse y
con abajo mantenido durante `crouch_delay_ticks` (15 ticks); así abajo y saltar sigue bajando de una plataforma
atravesable sin agachar.

![Máquina de estados del jugador (Stickman) con sus movimientos especiales](../diagramas/est_stickman.png){#fig:estados-jugador}

Nota. Elaboración propia. Fuente: `docs/diagramas/est_stickman.puml` (DIAG-11). Los nombres en mayúsculas sin código
son descriptivos.

El guardián no guarda su estado: lo calcula cada PC a partir de los milisegundos de red desde el inicio de la ronda
y del aguante, que replica el anfitrión. Desde la sub-fase P8a (ADR-015) pasa por tres fases según la hora de la
ronda (`get_stage_at`): la 2 empieza con la primera vuelta del patrón que arranca a partir de `stage_ms` (40 000 ms)
y la 3 a partir del doble, de modo que ninguna vuelta se corta. Cada fase va más rápida: la vuelta dura 1, 0,85 y 0,7
veces `period_ms` (4000 ms por defecto en `MechGuardian`), y `get_phase_at` devuelve el punto de la vuelta actual
(`posmod(elapsed_ms - get_stage_start(stage), get_stage_period(stage))`). Al cambiar de fase destella y ruge. Desde la
sub-fase P8b (ADR-016), en las fases 2 y 3 las vueltas impares son de su ataque nuevo (`is_new_attack_at`; en el
Portero, una lluvia de rocas marcada en rojo en el suelo), que en la fase 3 mata al tocarlo (`is_lethal_at`). Los
golpes fuertes, las balas y las explosiones le quitan aguante (`PropAuthority.host_damage`); con aguante 0 queda
MAREADO durante `stun_ms` (3000 ms), sin avisar ni atacar, y luego vuelve a su patrón.

![Máquina de estados del guardián BossDoorkeeper](../diagramas/est_guardian.png){#fig:estados-jefe}

Nota. Elaboración propia. Fuente: `docs/diagramas/est_guardian.puml` (DIAG-12).

El ciclo del juego lo decide solo `RoundFlow` en el anfitrión y lo aplica cada PC al recibir `MATCH_PHASE`. La única
transición que hace cada proceso por su cuenta es `COUNTDOWN` → `PLAYING`, con el reloj común de red. La victoria y la
derrota son `MATCH_END` con o sin `winner_id`, que `ResultsOverlay` muestra como `GANADOR`, `EMPATE` o
`FIN DE LA PARTIDA`. Tras `MATCH_END`, si `chain_matches` está encendido y quedan jugadores suficientes
(`_can_chain`), `RoundFlow._chain_next_match` anuncia `LOADING` de la ronda 1 en el nivel siguiente (el de la regla
de la sala o, sin ella, el siguiente de la lista) y cada jugador aparece en el punto libre más cerca de donde quedó
(`get_carried_spawn`); si no, se vuelve a `LOBBY` (ADR-017). `Reiniciar ronda` hace que el anfitrión vuelva a
anunciar `LOADING` con la misma ronda y el mismo nivel (`RoundFlow.host_restart_round`): el nivel se recarga y todos
empiezan con 0 % y las vidas completas. La pausa de la partida local (ADR-013) no es una fase: con el menú de la
partida abierto y sin sesión de red, `Main._apply_pause` pone el árbol en pausa (`get_tree().paused`) y congela la
hora de la partida (`NetManager.set_clock_frozen`), así que al seguir no salta ni el reloj de la ronda ni las
reapariciones, los enfriamientos o las trampas. En red el menú se abre, pero la partida sigue: el aviso del menú dice
"En linea la partida no se pausa" (`src/ui/match_menu.gd:47`).

![Máquina de estados del ciclo del juego (MatchState.Phase)](../diagramas/est_ciclo_partida.png){#fig:estados-juego}

Nota. Elaboración propia. Fuente: `docs/diagramas/est_ciclo_partida.puml` (DIAG-13).

El menú de la partida se abre con Esc (`OPEN_KEY`) o Start (`OPEN_PAD_BUTTON`) solo si `available` es verdadero, es
decir, con sesión y en `COUNTDOWN`, `PLAYING` o `ROUND_END` (`Main._update_view`). La lista tiene `Seguir`,
`Reiniciar ronda` (solo en el anfitrión o en partida local), `Opciones` y `Salir al lobby` (`Salir de la partida` en
un cliente). Reiniciar y salir pasan por la vista `CONFIRM`, con el foco en "No, seguir jugando". "Si, reiniciar"
cierra el menú y emite `restart_confirmed`, que `Main._on_match_menu_restart` convierte en
`RoundFlow.host_restart_round`. "Si, salir" cierra el menú y emite `leave_confirmed`, que `Main._on_match_menu_leave`
convierte en el fin de la partida con vuelta a la sala, aunque las partidas se encadenen (anfitrión o partida local,
`host_end_match` con `to_lobby`), o en la salida de la sesión (cliente).

![Máquina de estados del menú de la partida (MatchMenu.View)](../diagramas/est_menu_partida.png){#fig:d5-estados-menu}

Nota. Elaboración propia. Fuente: `docs/diagramas/est_menu_partida.puml` (DIAG-14).

La sesión de red empieza siempre en `OFFLINE` (partida local). `host` pasa a `HOSTING`; `join` pasa a `CONNECTING` y,
con un `WELCOME` de la misma versión de protocolo (`Protocol.VERSION` = 26), a `CLIENT`. Toda salida vuelve a
`OFFLINE` con un motivo (`REASON_*`) que lleva la señal `session_ended`: el jugador salió, la conexión falló, otra
versión, partida en curso, carga demasiado lenta, expulsión, o 4000 ms sin oír al anfitrión (`SilenceWatch`, ADR-006).

![Máquina de estados de la sesión de red (NetManager.Mode)](../diagramas/est_sesion_red.png){#fig:d5-estados-red}

Nota. Elaboración propia. Fuente: `docs/diagramas/est_sesion_red.puml` (DIAG-15).

### 4.3.4 Diagrama de actividades del core loop

La @fig:actividad-core recorre el core loop completo con dos carriles: lo que hace el jugador y lo que decide el
anfitrión (en partida local, el mismo PC). En la sala, los jugadores se unen, eligen color y el anfitrión elige el
nivel; la partida empieza cuando un jugador lleva a otro al 50 % (`ELIMINATION_PERCENT`). Durante la ronda, el jugador
se mueve y ataca, recoge armas, usa su habilidad y se enfrenta a trampas y guardianes, mientras el anfitrión valida
cada acción, deja caer armas y decide los KO, también los de las trampas mortales. La ronda se repite hasta que queda
un solo jugador con vidas o se agota el reloj de 300 s; entonces se muestran los resultados y empieza la partida
siguiente en otro nivel, con los mismos jugadores (ADR-017). Se vuelve a la sala cuando el anfitrión elige
`Salir al lobby` o quedan menos jugadores de los necesarios; al volver, en la décima victoria de un jugador de ese PC,
aparece el final oculto. El diagrama del capítulo 2 (@fig:core-loop) muestra el mismo bucle desde el punto de
vista del jugador, sin carriles.

![Diagrama de actividades del core loop, con carriles Jugador y Anfitrión](../diagramas/act_core_loop.png){#fig:actividad-core}

Nota. Elaboración propia. Fuente: `docs/diagramas/act_core_loop.puml` (DIAG-16).

# 03 — Arquitectura y diseño técnico (inventario A2)

Inventario de hechos para los capítulos 11.1–11.5 de la guía del parcial (`.out/agent/guia_parcial.txt`, líneas 676–765):
C4, patrones, UML (clases, secuencia, estados), escenas, señales, Input Map, capas y datos.

- Fuente: solo lectura del repositorio `C:/Users/Usuario/Documents/stick-brawl` el 2026-10-23, rama `main`, último commit
  `76e0963` (2026-10-21, `chore(release): version 0.2.0`). 148 commits, un solo autor en git (`git shortlog -sne`:
  KENSHIN11083012). Tags: `fase-0` … `fase-4`, `wip-abilities`, `wip-physics`, `wip-strike`, `wip-weapons`.
- **Árbol de trabajo con cambios sin commit (sub-fase P3):** `project.godot` (sección `[input]` nueva),
  `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd` y el test nuevo `tests/unit/test_input_map_actions.gd`.
  Todo lo que este documento dice del Input Map describe ese estado sin commit (`git diff --stat`: 3 archivos, +179 −27).
- Convenciones: `ruta:línea` = fuente; `[DESCONOCIDO: …]` = no se puede saber del repo; `[PENDIENTE: …]` = depende de
  personas o de trabajo aún no hecho (P1, P2). Los nombres de nodos, clases, funciones, señales y acciones se copian tal
  cual del código.
- Pendiente de construir antes de la entrega (decisión del usuario): **P1** pausa real en partida local + opción
  "Reiniciar ronda" en el menú de partida (en red no hay pausa); **P2** botón "Créditos" con su pantalla. Lo que se
  documenta aquí de menús y estados es lo que existe HOY; las filas afectadas llevan `[PENDIENTE: P1]` o `[PENDIENTE: P2]`.

---

## 0. Datos de proyecto que condicionan la arquitectura

| Dato | Valor | Fuente |
|---|---|---|
| Nombre | `Super Stick Brawl` | `project.godot:13` |
| Versión del juego | `0.2.0` | `project.godot:14`, `export_presets.cfg` (`application/file_version="0.2.0.0"`) |
| Escena principal | `res://src/game/main.tscn` | `project.godot:15` |
| Carpeta de usuario | `config/use_custom_user_dir=true`, `config/custom_user_dir_name="stick-brawl"` | `project.godot:17-18` |
| Motor y renderizador | Godot 4.7 (`config/features=PackedStringArray("4.7", "Forward Plus")`); Godot 4.7.2-stable fijado | `project.godot:19`, `VERSIONS.md` |
| Driver de render en Windows | `rendering_device/driver.windows="d3d12"`, `viewport/hdr_2d=true`, `msaa_2d=2` | `project.godot:163-165` |
| Resolución base | 1920×1080, ventana 1280×720, `stretch/mode="canvas_items"`, `aspect="expand"` | `project.godot:38-43` |
| Tick de física | `common/physics_ticks_per_second=120`, `physics_jitter_fix=0.0` | `project.godot:157-158` |
| Motor de físicas 2D | `2d/physics_engine="Rapier2D"` (Rapier 2D 0.36.0, ADR-002) | `project.godot:159`, `VERSIONS.md`, `docs/DECISIONS.md:119` |
| Tipado estático obligatorio | `untyped_declaration`, `unsafe_property_access`, `unsafe_method_access`, `unsafe_call_argument` = 2 (error) | `project.godot:31-34` |
| Única escena principal, sin `change_scene_to_*` | regla del proyecto | `CLAUDE.md` ("Una sola escena principal (`Main`); prohibido `change_scene_to_*` y `reload_current_scene`") |
| `@rpc` solo en NetManager | regla del proyecto | `CLAUDE.md`; `src/autoload/net_manager.gd:2` |
| `Input.*` solo en `src/input/`; `Engine.time_scale` solo en `game_feel.gd` | reglas del proyecto | `CLAUDE.md`; `src/autoload/game_feel.gd:2-3` |
| Scripts | 234 `.gd` en `src/` fuera de `src/debug/`; 229 con `class_name` (los 5 autoloads no lo tienen) | recuento `grep -rl "^class_name" src` |
| Escenas `.tscn` | 9 (todas listadas en §2.1). El resto de nodos se crea por código | `find src -name "*.tscn"` |

---

## 1. Autoloads

Declarados en `project.godot:21-27`, todos con `*` (singleton accesible por nombre), en este orden:

| # | Nombre global | Script | Responsabilidad | Señales que emite | Depende de (conexiones en `_ready`) | Fuente |
|---|---|---|---|---|---|---|
| 1 | `NetManager` | `res://src/autoload/net_manager.gd` | Sesión de red y único punto de paso de todos los mensajes; único script con `@rpc` (6 RPC). Peticiones (cualquier peer → host), eventos (host → todos, numerados), estado (snapshots no fiables). En local usa `OfflineMultiplayerPeer` y ejecuta el mismo código que el host. Reloj de red (`NetClock`), simulador de mala red (`NetSim`), vigilante de silencio (`SilenceWatch`), admisión (`set_join_refusal`, `host_kick_peer`). | `session_started(mode: Mode)`, `session_ended(reason: StringName)`, `peer_joined(peer_id: int)`, `peer_left(peer_id: int)`, `request_received(sender: int, kind: int, data: PackedByteArray)`, `event_received(seq: int, kind: int, data: PackedByteArray)`, `state_received(sender: int, data: PackedByteArray)` | Señales de `multiplayer` (`peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected`); `CmdArgs`; `Protocol`; `Transport`/`EnetTransport` | `net_manager.gd:1-20`, `:39-54`, `:110-123` |
| 2 | `PlayerRegistry` | `res://src/autoload/player_registry.gd` | Quién juega: 4 slots (player_id 0–3) con `peer_id`, `local_index`, color único, "listo" y nombre. Solo el host cambia la tabla y la difunde entera (evento `REGISTRY`). | `changed`, `player_added(player_id: int)`, `player_removed(player_id: int)`, `request_denied(request_kind: int)` | `NetManager.request_received`, `event_received`, `peer_joined`, `peer_left` (→ `host_remove_peer`), `session_ended` | `player_registry.gd:1-24`, `:38-44` |
| 3 | `MatchState` | `res://src/autoload/match_state.gd` | Estado replicado de la partida, sin reglas: fase (`Phase`), ronda, nivel, hora de inicio, ganador, % de daño (en décimas), vidas, reloj, invencibilidad y corona. Solo cambia al aplicar eventos del host (`MATCH_PHASE`, `HIT_COMMIT`, `PLAYER_PERCENT`, `SPAWN_PLAYER`, `MATCH_STOCKS`, `KO`, `INVINCIBLE`, `CROWN`). Excepción: `COUNTDOWN → PLAYING` la hace cada proceso con su reloj. | `phase_changed(phase: Phase, previous: Phase)`, `round_changed(round_number: int)`, `level_changed(level_id: int)`, `start_time_changed(start_time_ms: int)`, `winner_changed(winner_id: int)`, `percent_changed(player_id: int, percent: float)`, `stocks_changed(player_id: int, stocks: int)`, `rules_changed`, `player_ko(ko: Protocol.KoEvent)`, `invincibility_changed(player_id: int, until_ms: int)`, `crown_changed(player_id: int)` | `NetManager.event_received`, `peer_joined`, `session_started`, `session_ended` | `match_state.gd:1-61`, `:112-121` |
| 4 | `GameFeel` | `res://src/autoload/game_feel.gd` | Cámara lenta del KO que decide la partida; único sitio que toca `Engine.time_scale`. `process_mode = PROCESS_MODE_ALWAYS`. Datos en `data/slow_motion.tres` (`SlowMotionData`). | `slow_motion_started`, `slow_motion_finished` | `MatchState.player_ko`, `MatchState.phase_changed`, `NetManager.session_started`, `NetManager.session_ended` | `game_feel.gd:1-67` |
| 5 | `DebugHarness` | `res://src/autoload/debug_harness.gd` | Corre un escenario de prueba pedido con `--scenario=<nombre>` (carga `res://src/debug/scenarios/sc_<nombre>.gd`) y cierra con veredicto. Inerte sin `--scenario`. | ninguna | `CmdArgs` | `debug_harness.gd:1-34` |

Notas:
- El orden importa: `PlayerRegistry`, `MatchState` y `GameFeel` se conectan a `NetManager` en su `_ready`, así que
  `NetManager` va primero (`project.godot:23-27`). `SpawnManager._on_peer_joined` cuenta con que el registro le llegue
  antes al peer nuevo "PlayerRegistry se conecto primero a la misma senal" (`src/game/spawn_manager.gd:220-221`).
- **`Settings` NO es un autoload**: es una clase con estado estático (`class_name Settings extends RefCounted`), con
  sus señales en `Settings.events` (clase interna `Events`, señal `changed(key: StringName)`) (`src/core/settings.gd:1-5`,
  `:131-132`, `:596-599`). Igual de estáticas: `CmdArgs`, `ContentDB`, `AbilityDB`, `LevelCatalog`, `Layers`,
  `MatchRules`, `Protocol`, `UiTheme` (`src/core/*.gd`, `src/abilities/ability_db.gd`, `src/levels/level_catalog.gd`,
  `src/net/protocol.gd`, `src/ui/ui_theme.gd`).
- `DebugHarness` está en el juego exportado (el filtro de exportación no excluye `src/`; `export_presets.cfg`,
  `exclude_filter`), pero no hace nada sin `--scenario` (`debug_harness.gd:28-31`). Los escenarios viven en `src/debug/`
  y tampoco se excluyen del export [DESCONOCIDO: si `src/debug/*` termina dentro del `.pck`; `tools/export.ps1:85-90`
  solo prohíbe `res://tests/`, `res://addons/gut/`, `res://docs/`, `res://tools/`].

---

## 2. Escenas y árbol de nodos

### 2.1 Escenas `.tscn` del proyecto (9)

| Escena | Raíz (tipo, script) | Quién la instancia | Fuente |
|---|---|---|---|
| `src/game/main.tscn` | `Main` (`Node`, `main.gd`) | El motor (`run/main_scene`) | `project.godot:15` |
| `src/levels/level_test.tscn` | `Level` (`Node2D`, `level.gd`) | `LevelLoader.LEVELS[0]` (`LEVEL_TEST = 0`) | `src/levels/level_loader.gd:27`, `:33-40` |
| `src/levels/level_01.tscn` … `level_05.tscn` | `Level` (`Node2D`, `level.gd`) | `LevelLoader.LEVELS[1..5]` (`LEVEL_01`…`LEVEL_05`) | `level_loader.gd:28-40` |
| `src/levels/level_mech.tscn` | `Level` | `LevelLoader.TEST_LEVELS[LEVEL_MECH = 200]` (solo pruebas) | `level_loader.gd:43-49` |
| `src/levels/level_mech2.tscn` | `Level` | `LevelLoader.TEST_LEVELS[LEVEL_MECH2 = 201]` (solo pruebas) | `level_loader.gd:45-49` |

No hay conexiones de señales hechas en el editor: `grep -c "[connection"` da 0 en las 9 escenas. Todas las conexiones
son por código (§5).

### 2.2 Árbol de `src/game/main.tscn` (lo que está en la escena)

```
Main (Node)                      script res://src/game/main.gd           main.tscn:14-15
├── InputRouter (Node)           script src/input/input_router.gd        main.tscn:17-18
├── DeviceJoin (Node)            script src/input/device_join.gd         main.tscn:20-21
├── World (Node2D)                                                       main.tscn:23
│   ├── LevelSlot (Node2D)                                               main.tscn:25
│   ├── Players (Node2D)                                                 main.tscn:27
│   ├── Entities (Node2D)                                                main.tscn:29
│   └── Fx (Node2D)                                                      main.tscn:31
├── SpawnManager (Node)          script src/game/spawn_manager.gd        main.tscn:33-34
├── LevelLoader (Node)           script src/levels/level_loader.gd       main.tscn:36-37
├── RoundFlow (Node)             script src/game/round_flow.gd           main.tscn:39-40
├── CombatAuthority (Node)       script src/combat/combat_authority.gd   main.tscn:42-43
├── RagdollRelay (Node)          script src/net/ragdoll_relay.gd         main.tscn:45-46
├── WeaponAuthority (Node)       script src/weapons/weapon_authority.gd  main.tscn:48-49
├── CameraRig (Camera2D)         script src/game/camera_rig.gd           main.tscn:51-52
└── UI (CanvasLayer)                                                     main.tscn:54
```

`InputRouter` va primero a propósito: "asi procesa despues del escenario de prueba y de Main, y antes que los stickmen"
(`src/input/input_router.gd:7-8`).

### 2.3 Nodos que `Main` (y sus hijos) crean por código

Creados en `Main._ready()` (`src/game/main.gd:116-157`), hijos directos de `Main`:

| Ruta resultante | Clase | Cómo se crea | Nombre fijado en | Fuente |
|---|---|---|---|---|
| `Main/LobbyOptions` | `LobbyOptions` | `LobbyOptions.new()` | `lobby_options.gd:49` (`name = "LobbyOptions"`) | `main.gd:122-123` |
| `Main/MatchReferee` | `MatchReferee` | `MatchReferee.new()` | `match_referee.gd:125` | `main.gd:124-125` |
| `Main/SfxPlayer` | `SfxPlayer` | `SfxPlayer.create(_spawn_manager)` | `sfx_player.gd:113` | `main.gd:126` |
| `Main/MusicPlayer` | `MusicPlayer` | `MusicPlayer.create()` solo si `MusicPlayer.is_wanted_by_args()` | `music_player.gd:65` | `main.gd:127-129` |
| `Main/FxRig` | `FxRig` | `FxRig.create(_spawn_manager, _level_loader)` | `fx_rig.gd:141` | `main.gd:130` |
| `Main/HitFeel` | `HitFeel` | `HitFeel.new()` | `hit_feel.gd:119` | `main.gd:131` |
| `Main/ConnectionMarks` | `ConnectionMarks` | `ConnectionMarks.create(_spawn_manager)` | `connection_marks.gd:48` | `main.gd:132-133` |
| `Main/AbilityAuthority` | `AbilityAuthority` | `AbilityAuthority.create(_spawn_manager, _level_loader, _lobby_options)` | `ability_authority.gd:104` | `main.gd:134-135` |
| `Main/DecisionTracker` | `DecisionTracker` | `DecisionTracker.create(_spawn_manager)` | `decision_tracker.gd:71` | `main.gd:136-137` |
| `Main/TrapAuthority` | `TrapAuthority` | `TrapAuthority.create(_spawn_manager, _level_loader)` | `trap_authority.gd:164` | `main.gd:138-139` |
| `Main/ArenaLobby` | `ArenaLobby` | `ArenaLobby.create(self)` en `_begin()` si `arena_enabled` | `arena_lobby.gd:256` | `main.gd:483-485` |

Creados en `Main._begin()` (`main.gd:442-486`), hijos de `Main/UI`, en este orden de dibujo (el último encima):

| Ruta | Clase | Nombre fijado en | Fuente |
|---|---|---|---|
| `Main/UI/MainMenu` | `MainMenu` | `main_menu.gd:34` | `main.gd:446-449` |
| `Main/UI/Lobby` | `Lobby` | `lobby.gd:65` | `main.gd:450-454` |
| `Main/UI/Hud` | `Hud` | `hud.gd:190` | `main.gd:456-457` |
| `Main/UI/ResultsOverlay` | `ResultsOverlay` | `results_overlay.gd:53` | `main.gd:459-461` |
| `Main/UI/DebugOverlay` | `DebugOverlay` | `main.gd:463` | `main.gd:462-465` |
| `Main/UI/NetDebugOverlay` | `NetDebugOverlay` (`NetDebugOverlay.create(_relay)`) | `net_debug_overlay.gd:30` | `main.gd:466-467` |
| `Main/UI/AnalysisPanel` | `AnalysisPanel` (`AnalysisPanel.create(_decision)`) | `analysis_panel.gd:79` | `main.gd:468-469` |
| `Main/UI/MatchMenu` | `MatchMenu` | `match_menu.gd:73` | `main.gd:471-472` |

Otros nodos creados por código (selección, con su nombre real):

| Ruta | Quién la crea | Fuente |
|---|---|---|
| `Main/FxRig/Glow` (`WorldEnvironment`), `Main/FxRig/Backdrop` (`Backdrop`, `CanvasLayer`), `Main/FxRig/Overlay` (`CanvasLayer`) con `CountdownOverlay` dentro; `Main/World/Fx/Particles` (`FxParticles`) | `FxRig._ready()` | `fx_rig.gd:176-192`, `backdrop.gd:37`, `fx_particles.gd:103`, `countdown_overlay.gd:44` |
| `Main/AbilityAuthority/AbilityFx`, `Main/AbilityAuthority/AbilityCooldownView` | `AbilityAuthority._ready()` | `ability_authority.gd:131-134`, `ability_fx.gd:120`, `ability_cooldown_view.gd:42` |
| `Main/TrapAuthority/CrateAuthority`, `PillarAuthority`, `TrapSfx`, `BoxAuthority`, `PropAuthority` | `TrapAuthority` | `trap_authority.gd:268-275` |
| `Main/WeaponAuthority/ShotFx`, `ProjectileAuthority`, `WeaponDirectorNode` | `WeaponAuthority._ready()` | `weapon_authority.gd:315-320` |
| `Main/ArenaLobby/LanDiscovery`, `EosRoom`, `LoreProgress`; `Main/UI/LobbyMenu`, `Main/UI/JoinOverlay`, `Main/UI/CodeOverlay`, `Main/UI/IntroOverlay`, `Main/UI/EndingOverlay` | `ArenaLobby` | `arena_lobby.gd:290-349`, `:443-444`, `:472-473` |
| `Main/World/LevelSlot/Arena` (`ArenaRoom`) en el lobby jugable | `ArenaLobby` | `arena_lobby.gd:268`, `:610`, `:616`; `arena_room.gd:109` |
| `Main/World/LevelSlot/Level` (el nivel de la ronda) | `LevelLoader.load_level()` | `level_loader.gd:145-146` |
| `Main/World/Players/P<player_id>_L<life_id>` (`Stickman` propio o `StickmanPuppet` ajeno) | `SpawnManager._create()` | `spawn_manager.gd:173-195` (nombre en `:188`) |
| `…/Trap<n>` (trampas, cuelgan del nivel) | `TrapAuthority` | `trap.gd:64`, `trap.gd:7-9` |
| `…/Weapon<n>` (`LooseWeapon`) bajo `World/Entities` | `WeaponAuthority` | `loose_weapon.gd:146` [DESCONOCIDO: línea exacta del `add_child`; `weapon_authority.gd:317` recibe `_entities`] |
| Opciones dentro de cada menú: `OptionsScreen` (`Options`) con `ControlsScreen` dentro | `Options._init()` | `options.gd:94`, `:121`; `controls_screen.gd:112` |

### 2.4 Árbol de `src/levels/level_01.tscn`

```
Level (Node2D)  script level.gd; display_name = "Clasico"; blast_rect = Rect2(-1260, -1000, 2520, 1680)   :13-16
├── Floor (StaticBody2D)          position (0, 32);     collision_layer = 1; collision_mask = 0   :18-21
│   └── Shape (CollisionShape2D)  RectangleShape2D 1280×64                                      :23-24
├── PlatformLeft (StaticBody2D)   position (-320, -136); collision_layer = 2; collision_mask = 0 :26-29
│   └── Shape (CollisionShape2D)  RectangleShape2D 280×48                                       :31-32
├── PlatformRight (StaticBody2D)  position (320, -136);  collision_layer = 2; collision_mask = 0 :34-37
│   └── Shape
├── PlatformTop (StaticBody2D)    position (0, -296);    collision_layer = 2; collision_mask = 0 :42-45
│   └── Shape
├── Spawn0 (Marker2D, spawn_point.gd)  (-320, -240)                                              :50-52
├── Spawn1 (Marker2D, spawn_point.gd)  (-100, -80), index = 1                                    :54-57
├── Spawn2 (Marker2D, spawn_point.gd)  (100, -80),  index = 2                                    :59-62
├── Spawn3 (Marker2D, spawn_point.gd)  (320, -240), index = 3                                    :64-67
├── HazardCratesTop   (Marker2D, hazard_anchor.gd) (0, -352),   kind = 5, size 64×64             :69-73
├── HazardCratesLeft  (Marker2D, hazard_anchor.gd) (-568, -32), kind = 5, size 64×64             :75-79
└── HazardCratesRight (Marker2D, hazard_anchor.gd) (568, -32),  kind = 5, size 64×64             :81-85
```

Contrato de un nivel: sólidos en `world_solid` y atravesables en `world_oneway` sin `one_way_collision`, todos con
máscara 0; 4 `SpawnPoint`; `HazardAnchor` donde irán las trampas (`src/levels/level.gd:13-14`). `Level.validate()`
rechaza `one_way_collision` (`level.gd:276-277`). Los 55 mapas de datos (`LevelDef`, `data/maps/**`) se construyen con
`LevelBuilder.build(def)` con el mismo contrato y nombres `Solid<n>`, `Plat<n>`, `Spawn0..3`, `Piece<n>`
(`src/levels/level_builder.gd:1-19`).

### 2.5 Árbol de un jugador (por código)

`Stickman.create(config, p_player_id, hip_position, color)` (`src/stickman/stickman.gd:185-215`):

```
P<id>_L<vida> (Stickman, Node2D)            grupo "stickmen" (stickman.gd:29, :219)
├── Head, Chest, Hip, UpperArmNear, ForearmNear, UpperArmFar, ForearmFar,
│   ThighNear, ShinNear, ThighFar, ShinFar  (Segment, RigidBody2D) ×11       segment.gd:21-33; stickman_builder.gd:14-41
│   └── Shape (CollisionShape2D)                                            stickman_builder.gd:34-37
│   (Head, Chest, Hip llevan además HurtboxHead / HurtboxChest / HurtboxHip (Hurtbox, Area2D) con su Shape)  hurtbox.gd:33; stickman.gd:880-883
├── JointWaist, JointNeck, JointShoulderNear, JointElbowNear, JointShoulderFar, JointElbowFar,
│   JointHipNear, JointKneeNear, JointHipFar, JointKneeFar  (PinJoint2D) ×10  stickman_builder.gd:52-60; stickman_config.gd:32-43
├── View (StickmanView, Node2D)                                              stickman.gd:208-211
├── Hitbox (Hitbox, Area2D) └── Shape (CapsuleShape2D)                       hitbox.gd:40-56; stickman.gd:884-886
└── ShieldView (ShieldView, Node2D)                                          stickman.gd:212-213; shield_view.gd:37
```

El jugador de otro PC es un `StickmanPuppet` (`Node2D`) sin cuerpos físicos: `View`, `Hurtboxes` (3 `Hurtbox`) y
`ShieldView`, movido por un `PuppetDriver` llamado `Driver` (`src/stickman/stickman_puppet.gd:1-12`, `:55-61`;
`puppet_driver.gd:41`). **No hay `CharacterBody2D`** en el proyecto (decisión del usuario: el stickman es ragdoll).

### 2.6 Diagrama de escenas y cambio de nivel sin `change_scene`

- Instanciación entre escenas: `main.tscn` es la única escena que se abre; `LevelLoader` precarga las escenas de nivel
  (`preload` en `LEVELS` y `TEST_LEVELS`, `level_loader.gd:33-49`) y las instancia con `scene.instantiate()` o construye
  un mapa de datos con `LevelBuilder.build(def)` (`LevelLoader.make_level`, `level_loader.gd:99-106`). Ninguna otra
  escena instancia otra.
- **Cambio de nivel** (`level_loader.gd:137-164`, `:186-198`): `LevelLoader` escucha `MatchState.phase_changed`
  (`:71`). Al entrar en `LOADING` llama a `load_level(MatchState.level_id)`: `unload_level()` (saca el nivel anterior
  con `_slot.remove_child(old)` y `old.queue_free()`), `make_level(level_id)`, `level.name = "Level"`,
  `_slot.add_child(level)` en `World/LevelSlot` (`@onready var _slot … get_node("../World/LevelSlot")`, `:66`) y emite
  `level_loaded(level_id)`; después envía la petición `LEVEL_LOADED` al host (`_send_report`, `:201-206`). Al volver a
  `LOBBY`, `unload_level()`. `RoundFlow` espera el aviso de todos los peers antes de `COUNTDOWN` (`round_flow.gd:200-215`).
- **Cambio de pantalla**: tampoco hay escenas de menú; `Main._update_view()` (`main.gd:492-515`) muestra u oculta
  `MainMenu`, `Lobby`, `DebugOverlay` y fija `MatchMenu.available` según `MatchState.phase` y si hay sesión.
- **Vestíbulo jugable**: con `arena_enabled` (lo normal, salvo `--classic-menu` o `--scenario`; `main.gd:70-72`) no se
  ve el `MainMenu` ni el `Lobby` de paneles: el juego abre en la sala `ArenaRoom` (`Main/World/LevelSlot/Arena`) y el menú
  es `LobbyMenu` (Esc o Start) (`main.gd:47-52`, `src/lobby/arena_lobby.gd:1-58`, `src/lobby/lobby_menu.gd:1-16`,
  `play.cmd`). `MainMenu` solo aparece con `play.cmd --classic-menu` (`play.cmd:5`).
  [PENDIENTE: P2 — decidir en cuál de los dos menús va "Créditos": el que ve el jugador del juego exportado es
  `LobbyMenu`, no `MainMenu`.]

---

## 3. Clases

### 3.1 Todos los `class_name` de `src/` (fuera de `src/debug/`), agrupados por carpeta

Formato: `Clase` (extends). Fuente: línea 1–2 de cada archivo (`class_name` / `extends`).

**src/abilities/ (15):** `Ability` (Resource) · `AbilityAuthority` (Node) · `AbilityBlink` (Ability) ·
`AbilityController` (RefCounted) · `AbilityCooldownView` (Node2D) · `AbilityDash` (Ability) · `AbilityDB` (RefCounted) ·
`AbilityFx` (Node2D) · `AbilityHudView` (Control) · `AbilityLedger` (RefCounted) · `AbilityMessage` (RefCounted) ·
`AbilitySfx` (RefCounted) · `AbilityShockwave` (Ability) · `AbilityStomp` (Ability) · `AbilityTarget` (RefCounted)

**src/autoload/ (5, sin `class_name`):** `debug_harness.gd`, `game_feel.gd`, `match_state.gd`, `net_manager.gd`,
`player_registry.gd` (todos `extends Node`).

**src/combat/ (8):** `AttackData` (Resource) · `AttackLedger` (RefCounted) · `CombatAuthority` (Node) ·
`HitProposal` (RefCounted) · `Hitbox` (Area2D) · `Hurtbox` (Area2D) · `Knockback` (RefCounted) · `ShieldData` (Resource)

**src/core/ (6):** `CmdArgs` · `ContentDB` · `Layers` · `MatchRules` · `PlayerNames` · `Settings` (todas RefCounted)

**src/decision/ (16, todas RefCounted salvo una):** `ActionPredictor` · `ActionStates` · `BayesPosterior` ·
`DecisionAdvice` · `DecisionTracker` (**Node**) · `DecisionTree` · `DirectorText` · `EncounterLog` · `GameReport` ·
`MarkovChain` · `MatchChain` · `MatrixMath` · `PayoffMatrix` · `ReportText` · `UtilityFunction` · `ZeroSumGame`

**src/fx/ (22):** `Backdrop` (CanvasLayer) · `BackdropDesign` (RefCounted) · `ChargeGlow` (Node) · `ConnectionMarks`
(Node2D) · `Crown` (Node2D) · `CrownCeremony` (MuteScene) · `FxParticles` (MultiMeshInstance2D) · `FxRig` (Node) ·
`HitFeel` (Node) · `InvincibleBlink` (Node) · `MusicPlayer` (Node) · `MusicSynth` (RefCounted) · `MuteScene` (Node2D) ·
`ScenePose` (RefCounted) · `SfxGuns` (RefCounted) · `SfxLibrary` (RefCounted) · `SfxPlayer` (Node) · `SfxSpectrum`
(RefCounted) · `SfxSynth` (RefCounted) · `SfxTraps` (RefCounted) · `SlowMotionData` (Resource) · `ThemeStory` (Node2D)

**src/game/ (10):** `CameraFraming` (RefCounted) · `CameraRig` (FixedCamera) · `CameraShake` (RefCounted) ·
`FixedCamera` (Camera2D) · `LevelPicker` (RefCounted) · `LobbyOptions` (Node) · `Main` (Node) · `MatchReferee` (Node) ·
`RoundFlow` (Node) · `SpawnManager` (Node)

**src/input/ (12):** `ButtonLatch` (RefCounted) · `DebugInput` (RefCounted) · `DeviceJoin` (Node) ·
`GamepadInputProvider` (InputProvider) · `InputProvider` (RefCounted) · `InputRouter` (Node) · `KeyboardInputProvider`
(InputProvider) · `PadCalibration` (RefCounted) · `PadProbe` (RefCounted) · `PadState` (RefCounted) · `PlayerInput`
(RefCounted) · `ScriptInputProvider` (InputProvider)

**src/levels/ (9):** `HazardAnchor` (Marker2D) · `Level` (Node2D) · `LevelAudit` · `LevelBuilder` · `LevelCatalog` ·
`LevelDef` (Resource) · `LevelLoader` (Node) · `LevelSkin` · `LevelTheme` · `SpawnPoint` (Marker2D) (los no indicados,
RefCounted)

**src/levels/mechanics/ (34):** `BossArmour` · `BossDoorkeeper` · `BossJester` · `BossThrone` (los 4, MechBoss) ·
`BoxAuthority` (Node) · `MechBarrel` (MechProp) · `MechBelt` (Resource) · `MechBlink` (Resource) · `MechBoss` (MechProp) ·
`MechBoxes` (Trap) · `MechChain` (MechProp) · `MechConveyor` (Trap) · `MechCrush` (Resource) · `MechCrusher` (Trap) ·
`MechFrost` (Resource) · `MechGhost` (Trap) · `MechGuardian` (Resource) · `MechHang` (MechChain) · `MechIce` (MechProp) ·
`MechKeg` (Resource) · `MechLink` (Resource) · `MechPath` (Resource) · `MechPendulum` (Trap) · `MechPillar` (Trap) ·
`MechPlatform` (Trap) · `MechProp` (Trap) · `MechSink` (Resource) · `MechStack` (Resource) · `MechSurface` (Node2D) ·
`MechSweep` (Resource) · `MechSweepLaser` (Trap) · `MechSwing` (Resource) · `PillarAuthority` (Node) · `PropAuthority` (Node)

**src/levels/traps/ (8):** `CrateAuthority` (Node) · `Trap` (Node2D) · `TrapAuthority` (Node) · `TrapCrate` (Trap) ·
`TrapLaser` (Trap) · `TrapLava` (Trap) · `TrapSaw` (Trap) · `TrapSfx` (Node)

**src/lobby/ (10):** `ArenaLobby` (Node) · `ArenaRoom` (Node2D) · `CodeOverlay` (Control) · `CrownLoop` (MuteScene) ·
`JoinOverlay` (Control) · `LobbyBox` (Node2D) · `LobbyCrate` (Node2D) · `LobbyDoor` (Node2D) · `LobbyMenu` (Control) ·
`LoreProgress` (Node)

**src/net/ (14):** `InterpDelay` · `LanDiscovery` (Node) · `NetClock` · `NetSim` · `Protocol` · `RagdollCodec` ·
`RagdollRelay` (Node) · `SilenceWatch` · `SnapshotBuffer` · `Transport` · `EnetTransport` (Transport) · `EosRoom` (Node) ·
`EosService` (Node) · `EosTransport` (Transport) (los no indicados, RefCounted)

**src/stickman/ (18):** `AttackController` · `Balance` · `JointLimits` · `Jump` · `LimbPath` · `Locomotion` · `Muscles` ·
`PoseLibrary` · `PoseMotion` (RefCounted) · `PuppetDriver` (Node) · `Segment` (RigidBody2D) · `ShieldController`
(RefCounted) · `ShieldView` (Node2D) · `Stickman` (Node2D) · `StickmanBuilder` (RefCounted) · `StickmanConfig` (Resource) ·
`StickmanPuppet` (Node2D) · `StickmanView` (Node2D)

**src/ui/ (19):** `AnalysisPanel` (Control) · `ControlsScreen` (Control) · `CountdownOverlay` (Control) · `DebugOverlay`
(Label) · `EndingOverlay` (Control) · `Hud` (Control) · `IntroOverlay` (Control) · `LevelPreview` (Control) · `Lobby`
(Control) · `MainMenu` (Control) · `MatchMenu` (Control) · `MenuBackdrop` (Control) · `MenuBlur` (ColorRect) ·
`NetDebugOverlay` (Label) · `Options` (Control) · `ResultsOverlay` (Control) · `UiButtonBox` (StyleBox) · `UiHoverFocus`
(Node) · `UiTheme` (RefCounted)

**src/weapons/ (27):** `AmmoHud` (Control) · `BulletPath` · `DirectorModel` · `DirectorSituation` · `DirectorTree` ·
`DirectorZones` · `Explosion` · `GunHost` · `GunLooks` (RefCounted) · `HeldWeapon` (Node2D) · `Hitscan` (RefCounted) ·
`LooseWeapon` (Node2D) · `PickupArea` (Area2D) · `ProjectileAuthority` (Node) · `ProjectileData` (Resource) ·
`ProjectileFx` (Node2D) · `ProjectileMessages` · `ProjectilePath` (RefCounted) · `ShotFx` (Node2D) · `WeaponAuthority`
(Node) · `WeaponData` (Resource) · `WeaponDirector` (RefCounted) · `WeaponDirectorNode` (Node) · `WeaponMessages` ·
`WeaponProfile` · `WeaponSpawner` (RefCounted) · `WeaponView` (Node2D)

**src/debug/:** 6 clases con `class_name` de 111 scripts (escenarios de prueba; fuera del inventario del juego).

### 3.2 Clases núcleo para el diagrama de clases (28)

Para cada una: herencia, atributos y métodos principales con tipo, señales («signal») y asociaciones. Los nombres son
los del código.

**1. `Main` extends `Node`** (`src/game/main.gd`)
- Atributos: `arena_enabled: bool` (:70); `_router: InputRouter`, `_device_join: DeviceJoin`, `_spawn_manager:
  SpawnManager`, `_level_loader: LevelLoader`, `_round_flow: RoundFlow`, `_relay: RagdollRelay`, `_camera: CameraRig`,
  `_ui: CanvasLayer` (@onready, :104-111); `_menu: MainMenu`, `_lobby: Lobby`, `_hud: Hud`, `_results: ResultsOverlay`,
  `_match_menu: MatchMenu`, `_arena: ArenaLobby`, `_referee: MatchReferee`, `_abilities: AbilityAuthority`, `_music:
  MusicPlayer`, `_traps: TrapAuthority`, `_decision: DecisionTracker`, `_in_session: bool` (:74-97).
- Métodos: `start_from_args() -> void` (:194), `open_menu(reason: String = "") -> void` (:218), `start_local_game() ->
  void` (:232), `start_host_game(port: int, bind_ip: String) -> Error` (:243), `start_join_game(address: String, port:
  int) -> Error` (:262), `leave_to_menu() -> void` (:280), `refresh_input_gates() -> void` (:418), `_begin() -> void`
  (:442), `_update_view() -> void` (:492).
- Señales: ninguna. Composición: es la raíz; contiene los nodos de §2.2–2.3. Usa los autoloads.

**2. `RoundFlow` extends `Node`** (`src/game/round_flow.gd`)
- Atributos: `min_players: int = 2`, `require_ready: bool = true`, `rounds_per_match: int = 1`, `round_end_ms: int =
  3000`, `match_end_ms: int = 3000` (:48-55); constantes `COUNTDOWN_MS = 3000`, `LOAD_TIMEOUT_MS = 10000` (:38-39).
- Métodos: `get_start_problem(level_id: int) -> StringName` (:107), `can_start_match(level_id: int) -> bool` (:121),
  `host_start_match(level_id: int, next_level: Callable) -> bool` (:129), `host_end_round(winner_player_id: int) -> bool`
  (:147), `host_end_match(winner_player_id: int) -> bool` (:164), `_begin_loading(round_number: int)` (:188),
  `_step_loading(now_ms: int)` (:200), `_begin_countdown(now_ms: int)` (:229), `_enter_lobby()` (:253).
- «signal»: `start_refused(reason: StringName)`, `round_starting(round_number: int)` (:33-36).
- Asociaciones: usa `SpawnManager` y `LevelLoader` (`get_node("../…")`, :71-72); escribe en `MatchState.host_announce`.

**3. `MatchState`** (autoload, `extends Node`, `src/autoload/match_state.gd`)
- Atributos: `phase: Phase`, `round_number: int`, `level_id: int`, `start_time_ms: int`, `winner_id: int`,
  `stocks_per_player: int`, `time_limit_ms: int`, `clock_stop_ms: int`, `last_ko: Protocol.KoEvent`, `ko_count: int`,
  `crown_player_id: int` (:74-97); privados `_percent_tenths`, `_stocks: PackedInt32Array`, `_in_match_mask: int` (:100-109).
- Métodos: `host_announce(new_phase, new_round, new_level_id, new_start_time_ms, new_winner_id) -> void` (:134),
  `get_percent(player_id: int) -> float` (:156), `host_set_percent(player_id: int, percent: float)` (:169),
  `get_stocks(player_id: int) -> int` (:349), `get_alive_ids() -> PackedInt32Array` (:382), `get_time_left_ms() -> int`
  (:395), `is_invincible(player_id: int, now_ms: int) -> bool` (:407), `host_announce_stocks/ko/invincible/crown(...)`
  (:328-345, :489).
- «signal»: las 11 de §1.

**4. `NetManager`** (autoload, `extends Node`, `src/autoload/net_manager.gd`)
- Atributos: `mode: Mode`, `clock: NetClock`, `protocol_version: int = Protocol.VERSION`, `_transport: Transport =
  EnetTransport.new()` (:78-85).
- Métodos: `host(port: int, bind_ip: String) -> Error` (:149), `join(address: String, port: int) -> Error` (:166),
  `use_transport(transport: Transport) -> Error` (:183), `leave(reason: StringName)` (:191), `is_host() -> bool` (:207),
  `is_online() -> bool` (:211), `now_ms() -> int` (:231), `send_request(kind: int, data: PackedByteArray)` (:311),
  `broadcast_event(kind: int, data: PackedByteArray)` (:318), `send_event_to(peer_id: int, kind: int, data)` (:330),
  `send_state_to_host(data)` (:341), `send_state_to_peer(peer_id, data)` (:351), `host_kick_peer(peer_id: int, reason:
  int)` (:256). 6 RPC: `_rx_request`, `_rx_event`, `_rx_state_up`, `_rx_state_down`, `_rx_ping`, `_rx_pong` (:371-422).
- «signal»: las 7 de §1. Composición: `NetClock`, `NetSim`, `SilenceWatch`, `Transport`.

**5. `PlayerRegistry`** (autoload, `extends Node`, `src/autoload/player_registry.gd`)
- Atributos: `_slots: Array[Protocol.PlayerSlot]` (:35); `COLORS: Array[Color]` (:28-33).
- Métodos: `request_add_player(local_index: int, color_preference: int)` (:50), `request_remove_player(player_id)` (:58),
  `request_set_color`, `request_set_ready`, `request_set_name` (:63-84), `host_add_player(peer_id, local_index,
  color_preference) -> int` (:90), `host_remove_peer(peer_id: int)` (:115), `host_clear_ready()` (:173),
  `get_player_ids() -> PackedInt32Array` (:191), `is_local(player_id: int) -> bool` (:204), `get_color(player_id) ->
  Color` (:229), `find_player(peer_id: int, local_index: int) -> int` (:306).
- «signal»: `changed`, `player_added(player_id: int)`, `player_removed(player_id: int)`, `request_denied(request_kind: int)`.

**6. `SpawnManager` extends `Node`** (`src/game/spawn_manager.gd`)
- Atributos: `CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")` (:19); `_nodes: Dictionary[int,
  Node2D]`, `_life_ids: Dictionary[int, int]`, `_inputs: Dictionary[int, PlayerInput]` (:22-25).
- Métodos: `set_player_input(player_id: int, input: PlayerInput)` (:44), `host_spawn_player(player_id: int,
  hip_position: Vector2)` (:52), `host_despawn_player(player_id: int)` (:66), `request_respawn(player_id: int)` (:77),
  `get_stickman(player_id: int) -> Stickman` (:101), `get_life_id(player_id: int) -> int` (:106),
  `get_player_center(player_id: int) -> Vector2` (:111), `clear_world(keep_lives: bool)` (:137), `_create(...)` (:173).
- «signal»: `player_spawned(player_id: int, node: Node2D)`, `player_despawned(player_id: int)`,
  `respawn_requested(player_id: int)` (:14-17).
- Composición: crea y libera `Stickman` / `StickmanPuppet` bajo `World/Players` (:31, :191).

**7. `MatchReferee` extends `Node`** (`src/game/match_referee.gd`)
- Atributos: `stocks_per_player: int = MatchRules.DEFAULT_STOCKS`, `time_limit_s: int = MatchRules.DEFAULT_TIME_LIMIT_S`
  (:76-77), `kos_decided: int`, `respawns: int` (:87-92); `_respawn_at_ms: Dictionary[int, int]`, `_last_hits:
  Dictionary[int, HitNote]` (:103-113). Clase interna `HitNote` (:554-558).
- Métodos: `host_step(now_ms: int)` (:348), `host_update_crown()` (:496), `get_blast_rect() -> Rect2` (:194),
  `_report_own_kos()` (:201), `_host_ko(victim_id, position, cause, now_ms)` (:291), `_host_respawn_due(now_ms)` (:435).
- «signal»: `ko_decided(ko: Protocol.KoEvent)`, `ko_discarded(reason: Discard)`, `round_decided(winner_id: int, by_time:
  bool)` (:56-60).
- Asociaciones: `SpawnManager`, `LevelLoader`, `RoundFlow`, `RagdollRelay`, `CombatAuthority` (:118-122).

**8. `LevelLoader` extends `Node`** (`src/levels/level_loader.gd`)
- Atributos: `LEVELS: Array[PackedScene]`, `TEST_LEVELS: Dictionary[int, PackedScene]` (:33-49); `_level: Level`,
  `_level_id: int` (:57-58).
- Métodos: `static has_level(level_id: int) -> bool` (:86), `static make_level(level_id: int) -> Level` (:99),
  `load_level(level_id: int) -> bool` (:138), `unload_level()` (:155), `get_level() -> Level` (:168).
- «signal»: `level_loaded(level_id: int)`, `level_unloaded` (:22-23). Agregación: `Level` bajo `World/LevelSlot`.

**9. `Level` extends `Node2D`** (`src/levels/level.gd`)
- Atributos: `@export display_name: String`, `@export blast_rect: Rect2` (:65-67).
- Métodos: `get_spawn_points() -> Array[SpawnPoint]` (:148), `get_hazard_anchors() -> Array[HazardAnchor]` (:162),
  `get_camera_rect() -> Rect2` (:212), `validate() -> PackedStringArray` (:242).
- Composición: `StaticBody2D`, `SpawnPoint` ×4, `HazardAnchor` (§2.4).

**10. `Stickman` extends `Node2D`** (`src/stickman/stickman.gd`)
- Atributos: `player_id: int`, `life_id: int`, `segments: Array[Segment]`, `joints: Array[PinJoint2D]`, `facing: int`,
  `input: PlayerInput`, `ability: AbilityController`, `teleport_seq: int` (:92-110); `_attack: AttackController`,
  `_jump: Jump`, `_shield: ShieldController`, `_hitbox: Hitbox`, `_hurtboxes: Array[Hurtbox]`, `_hitstun_ticks_left: int`
  (:117-149).
- Métodos: `static create(config: StickmanConfig, p_player_id: int, hip_position: Vector2, color: Color) -> Stickman`
  (:185), `apply_knockback(velocity: Vector2, hitstun_seconds: float, hit_point: Vector2)` (:321),
  `apply_flinch(direction: int, hitstun_seconds: float)` (:366), `is_stunned() -> bool` (:389), `is_attacking() -> bool`
  (:399), `is_shield_blocking(from_point: Vector2) -> bool` (:531), `lock_attack(ticks: int)` (:544), `teleport(offset:
  Vector2)` (:1398), `get_center() -> Vector2` (:1468), `is_grounded() -> bool` (:1297).
- «signal»: `jumped(air: bool)`, `dropped`, `knocked_back(launch: Vector2)`, `flinched(direction: int)`,
  `hit_proposed(proposal: HitProposal)`, `shield_raised`, `shield_dropped`, `hit_parried(from_point: Vector2)` (:10-25).
- Composición: 11 `Segment`, 10 `PinJoint2D`, `StickmanView`, `Hitbox`, 3 `Hurtbox`, `ShieldView`; objetos de lógica
  `Muscles`, `JointLimits`, `Balance`, `Locomotion`, `PoseMotion`, `Jump`, `AttackController`, `ShieldController`.

**11. `Segment` extends `RigidBody2D`** (`src/stickman/segment.gd`)
- `enum Id { HEAD, CHEST, HIP, UPPER_ARM_NEAR, FOREARM_NEAR, UPPER_ARM_FAR, FOREARM_FAR, THIGH_NEAR, SHIN_NEAR, THIGH_FAR,
  SHIN_FAR }` (:6-18); `COUNT: int = 11`; `NAMES: Array[StringName]` (:21-33); `segment_id: Id`, `max_linear_speed: float =
  3250.0`, `max_angular_speed: float = 40.0` (:35-38).
- Método: `_integrate_forces(state: PhysicsDirectBodyState2D)` (recorta velocidades, :41-43).

**12. `InputRouter` extends `Node`** (`src/input/input_router.gd`)
- `enum DeviceKind { NONE, KB1, KB2, PAD, SCRIPT }` (:27-33); `frozen: bool`, `suspended: bool`, `aim_origin_source:
  Callable` (:46-61); `_bindings: Array[Binding]` (:64).
- Métodos: `bind_device(local_index: int, kind: DeviceKind, device_id: int) -> bool` (:109), `bind_script(...)` (:131),
  `get_player_input(player_id: int) -> PlayerInput` (:184), `reset_player(player_id: int)` (:201), `poll_tick(tick: int)`
  (:208), `set_frozen(value: bool)` (:229), `set_suspended(value: bool)` (:239).
- Composición: un `InputProvider` y un `PlayerInput` por índice local.

**13. `InputProvider` extends `RefCounted`** (`src/input/input_provider.gd`) — interfaz de estrategia:
`poll(_into: PlayerInput, _tick: int)`, `handle_event(_event: InputEvent)`, `reset()` (:10-23).
- Subclases: **`KeyboardInputProvider`**, **`GamepadInputProvider`**, `ScriptInputProvider`.

**14. `KeyboardInputProvider` extends `InputProvider`** (`src/input/keyboard_input_provider.gd`, cambio P3 sin commit)
- `enum Layout { KB1, KB2 }` (:16-19); `MOVE_ACTIONS: Array[StringName]` (:23), `ACTION_PREFIXES` (:24), `KB1_MOVE_KEYS`,
  `KB2_MOVE_KEYS`, `KB1_BUTTON_KEYS`, `KB1_BUTTON_MOUSE`, `KB2_BUTTON_KEYS` (valores por defecto, :29-53); `layout: Layout`.
- Métodos: `static get_action_name(p_layout: Layout, name: StringName) -> StringName` (:77), `static
  get_action_keys(p_layout, name) -> Array[Key]` (:82), `static get_action_mouse_buttons(p_layout, name) ->
  Array[MouseButton]` (:92), `uses_mouse() -> bool` (:110), `poll(into: PlayerInput, _tick: int)` (:114),
  `handle_event(event: InputEvent)` (:127), `reset()` (:147).

**15. `GamepadInputProvider` extends `InputProvider`** (`src/input/gamepad_input_provider.gd`)
- `DEADZONE: float = 0.25`, `BUTTONS: Dictionary[StringName, JoyButton]` (:15-22); `device: int` (:24).
- Métodos: `poll(...)` (:36), `handle_event(...)` (:57), `reset()` (:66), `static read_stick(p_device: int, first_axis:
  int) -> Vector2` (:75), `static apply_deadzone(raw: Vector2, deadzone: float) -> Vector2` (:87).

**16. `PlayerInput` extends `RefCounted`** (`src/input/player_input.gd`)
- `BUTTONS: Array[StringName] = [&"jump", &"attack", &"block", &"ability", &"throw"]` (:9); `player_id: int`, `move:
  Vector2`, `aim: Vector2` (:12-16).
- Métodos: `set_held(button: StringName, held: bool)`, `is_held(button) -> bool`, `just_pressed(button) -> bool`,
  `just_released(button) -> bool`, `end_tick()`, `clear()` (:22-56).

**17. `CombatAuthority` extends `Node`** (`src/combat/combat_authority.gd`)
- `enum Discard { MALFORMED, PHASE, NOT_OWNER, SELF, UNKNOWN_ATTACK, ATTACKER_LIFE, VICTIM_GONE, VICTIM_LIFE,
  DUPLICATE_SEQ, COOLDOWN, INVINCIBLE, DISTANCE, PARRY_LOCKOUT, ABILITY_UNUSED, WRONG_WEAPON }` (:46-78);
  `RESULT_TIMEOUT_MS = 400`, `REACH_MARGIN = 250.0` (:115-121); `lobby_hits_enabled: bool`, `ability_gate:
  AbilityAuthority`, `attack_gate: Callable` (vars en :131-196); `_ledger: AttackLedger`, `_pending: Dictionary[int,
  PendingHit]`.
- Métodos: `host_open_hit(spec: HitSpec) -> int` (:500), `host_set_invincible_until(player_id: int, time_ms: int)`
  (:250), `predict_trap_hit(...)` (:322), `host_commit_expired(now_ms: int)` (:703), `_host_handle_hit` (:474),
  `_find_discard_reason` (:527), `_build_hit_from` (:627), `_host_commit` (:713), `_resolve_own_hits` (:784), `_decide`
  (:833), `_launch` (:885).
- «signal»: `hit_proposed(proposal: HitProposal)`, `hit_confirmed(hit: Protocol.HitEvent)`, `hit_applied(hit)`,
  `hit_parried(hit)`, `hit_committed(commit: Protocol.HitCommit)`, `hit_discarded(reason: Discard)`,
  `host_hit_closed(hit: Protocol.HitEvent, result: int)` (:81-95).
- Asociaciones: `SpawnManager` (:198), `Knockback`, `ContentDB`, `AttackLedger`.

**18. `Knockback` extends `RefCounted`** (`src/combat/knockback.gd`) — funciones puras
- Constantes: `DEFAULT_WEIGHT = 100.0`, `LAUNCH_FACTOR = 3.9`, `HITSTUN_MIN = 0.1`, `HITSTUN_MAX = 1.2`, `FLINCH_KB = 30.0`.
- Métodos estáticos: `compute(percent_after, damage, weight, growth, base) -> float` (:45), `get_launch_velocity(...)`,
  `get_hitstun_seconds(kb: float) -> float`, `is_flinch(kb: float) -> bool`, `resolve(kb, angle_degrees, facing,
  max_speed, gravity) -> Result` (:98). Clase interna `Result` (`kb`, `velocity`, `flinch`, `hitstun_seconds`).

**19. `AttackData` extends `Resource`** (`src/combat/attack_data.gd`)
- `@export`: `id: int`, `display_name: String`, `damage: float`, `base_knockback: float`, `knockback_growth: float`,
  `angle_degrees: float`, `reach: float`, `hitbox_radius: float`, `lunge_speed: float`, `charge_ticks`, `startup_ticks`,
  `active_ticks`, `recovery_ticks`, `cooldown_ticks: int`, `pose: PoseLibrary.AttackPose`, … (:33-86).
- Métodos: `get_total_ticks() -> int` (:90), `get_cooldown_seconds() -> float` (:94), `compute_knockback(percent_after:
  float, weight: float) -> float` (:103), `validate() -> PackedStringArray` (:108).

**20. `Hitbox` extends `Area2D`** (`src/combat/hitbox.gd`) / **`Hurtbox` extends `Area2D`** (`src/combat/hurtbox.gd`)
- `Hitbox`: `owner_player_id`, `attack_id`, `attack_seq`, `facing: int`, `direction: Vector2` (:23-30); `static
  create(p_owner_player_id: int) -> Hitbox` (:40), `arm(attack: AttackData, p_attack_seq: int)` (:60), `place(origin,
  p_facing, aim)` (:77), `set_active(active: bool)` (:91); «signal» `victim_hit(hurtbox: Hurtbox)` (:20).
- `Hurtbox`: `SEGMENTS = [Segment.Id.HEAD, Segment.Id.CHEST, Segment.Id.HIP]`, `player_id`, `life_id`, `segment_id`
  (:11-20); `static create(...)`, `static create_set(...) -> Array[Hurtbox]`, `is_targetable() -> bool` (:25-64).

**21. `Ability` extends `Resource`** (`src/abilities/ability.gd`) y subclases `AbilityDash`, `AbilityBlink`,
`AbilityStomp`, `AbilityShockwave`
- `enum Id { NONE = 0, DASH = 1, BLINK = 2, STOMP = 3, SHOCKWAVE = 4 }`, `enum Stage { START = 0, IMPACT = 1 }` (:17-30);
  `@export id`, `display_name`, `color_id`, `cooldown_ticks`, `attack: AttackData`, `hit_window_ticks` (:41-52).
- Métodos (plantilla): `prepare(_ctx: AbilityController) -> bool` (:72), `start(_ctx)` (:77), `tick(_ctx) -> bool`
  (:83), `finish(_ctx, _interrupted: bool)` (:88), `blocks_actions() -> bool` (:94), `host_allows_hit(entry:
  AbilityLedger.Entry, now_ms: int) -> bool`, `host_get_launch(...)`, `validate()` (:121).
- `AbilityBlink`: `@export distance: float = 200.0`, `min_distance`, `search_step`, `skin`, `body_margin`, `blast_margin`,
  `velocity_keep` (:24-41); redefine `prepare` (:44), `start` (:62), `blocks_actions` (:67); `static get_body_box(...)`,
  `static find_offset(...)`.

**22. `AbilityController` extends `RefCounted`** (`src/abilities/ability_controller.gd`)
- Atributos: `stickman: Stickman`, `ability: Ability`, `gate`, `clock`, `sender`, `targets`, `space_probe`, `blast_rect:
  Callable`, `active: bool`, `elapsed_ticks: int`, `use_origin`, `use_vector`, `use_velocity: Vector2`, `use_seq: int`
  (:29-58).
- Métodos: `static create(p_stickman, p_ability) -> AbilityController` (:83), `physics_update(stunned: bool) -> bool` (:92),
  `get_cooldown_left_ms() -> int` (:109), `on_accepted(seq: int, time_ms: int)` (:130), `on_denied(seq, has_last,
  last_ms)` (:142), `shift_velocity(change: Vector2)` (:165), `propose_hit(...)` (:229), `_try_use()` (:288), `_send(...)`
  (:333).
- «signal»: `used(use: AbilityMessage)` (:25).

**23. `AbilityAuthority` extends `Node`** (`src/abilities/ability_authority.gd`)
- Métodos: `static create(spawn_manager, level_loader, options) -> AbilityAuthority` (:98), `is_enabled() -> bool`
  (:139), `can_use_now() -> bool` (:144), `get_ability_of(player_id: int) -> Ability` (:149), `host_allows_hit(...) ->
  bool` (:258), `host_get_launch(...) -> Vector2` (:270), `is_space_free(rect: Rect2) -> bool`, `get_blast_rect() -> Rect2`.
- «signal»: `ability_predicted(use: AbilityMessage)`, `ability_used(use: AbilityMessage)`, `ability_denied(denial:
  AbilityMessage.Denial)`, `request_denied(reason: Denial)` (:51-57).
- Composición: `AbilityFx`, `AbilityCooldownView`, un `AbilityController` por stickman propio; se registra como
  `CombatAuthority.ability_gate` (:127-130).

**24. `WeaponAuthority` extends `Node`** (`src/weapons/weapon_authority.gd`) y **`WeaponData` extends `Resource`**
- `enum WeaponState { PENDING, LOOSE, HELD }` (:67-74); `MAX_LOOSE: int = 3`.
- Métodos: `host_spawn_weapon(kind: int, center: Vector2, appear_ms: int) -> int` (:561), `host_remove_weapon(...)` (:576),
  `request_pickup(player_id: int, weapon_id: int)` (:664), `request_throw(player_id: int, direction: Vector2) -> bool`
  (:645), `host_can_use_attack(player_id: int, attack_id: int) -> bool` (:505).
- «signal»: `weapon_announced`, `weapon_appeared`, `weapon_rested`, `weapon_gone(weapon_id: int, reason: int)`,
  `weapon_picked(weapon_id: int, player_id: int)`, `weapon_dropped(weapon_id: int, player_id: int, thrown: bool)`,
  `weapon_safe`, `request_discarded`, `shot_triggered`, `dry_fired`, `shot_fired(shot: WeaponMessages.Shot)` (:117-137).
- `WeaponData`: `@export id`, `display_name`, `kind: Kind`, `ammo`, `damage`, `base_knockback`, `knockback_growth`,
  `fire_cooldown_ticks`, `projectile: ProjectileData`, `melee_attack_id`, `throw_*`, … ; `validate()` (:81-251).

**25. `MechBoss` extends `MechProp` (→ `Trap` → `Node2D`)** (`src/levels/mechanics/mech_boss.gd`) y
`BossDoorkeeper`, `BossArmour`, `BossJester`, `BossThrone`
- Atributo: `spec: MechGuardian` (:19) (`toughness: int = 60`, `stun_ms: int = 3000`, `min_strike_damage: float = 8.0`,
  `blast_factor: float = 2.0`, `period_ms: int = 4000`; `mech_guardian.gd:13-17`).
- Métodos (todo función pura de `elapsed_ms`): `get_phase_at(elapsed_ms: int) -> int`, `is_stunned_at(elapsed_ms: int) ->
  bool`, `get_wake_ms() -> int`, `is_active_at(elapsed_ms) -> bool`, `get_strike_loss(_part, attack: AttackData) -> int`,
  y los que redefine cada guardián: `is_attacking_at`, `get_attack_gap`, `get_attack_center_at`, `get_body_rect_at`,
  `draw_guardian` (:37-178).

**26. `Hud` extends `Control`** (`src/ui/hud.gd`)
- Atributos: `_panels: Dictionary[int, PanelView]`, `_timer: Label` (:63-64); clase interna `PanelView` (:417).
- Métodos: `rebuild()` (:330), `set_top(y: float)` (:228), `get_player_text(player_id) -> String` (:243),
  `_on_percent_changed(player_id: int, _percent: float)` (:408), `_on_stocks_changed(...)` (:404).
- Observa `MatchState` y `PlayerRegistry` (:206-213).

**27. `MatchMenu` extends `Control`** (`src/ui/match_menu.gd`) / **`MainMenu` extends `Control`** (`src/ui/main_menu.gd`)
/ **`LobbyMenu` extends `Control`** (`src/lobby/lobby_menu.gd`)
- `MatchMenu`: `enum View { LIST, CONFIRM, OPTIONS }` (:25-29), `OPEN_KEY: Key = KEY_ESCAPE`, `OPEN_PAD_BUTTON: JoyButton =
  JOY_BUTTON_START` (:33-34), `available: bool` (:54-55), `_options: Options`; `open()` (:170), `close()` (:181),
  `is_open() -> bool` (:193); «signal» `opened`, `closed`, `leave_confirmed` (:19-23).
- `MainMenu`: «signal» `play_local_pressed`, `host_pressed(port: int)`, `join_pressed(address: String, port: int)`,
  `quit_pressed` (:9-12); `open(reason: String)` (:109), `close()` (:117); botones `_play_button`, `_host_button`,
  `_join_button`, `_options_button`, `_quit_button` (:21-25). [PENDIENTE: P2 botón "Créditos"].
- `LobbyMenu`: `enum View { LIST, CONFIRM, OPTIONS }` (:29-33); «signal» `opened`, `closed`, `leave_room_pressed(kind:
  InputRouter.DeviceKind, device_id: int)`, `leave_session_confirmed`, `quit_confirmed` (:20-27).

**28. `Options` extends `Control`** + **`Settings` (RefCounted, estático)**
- `Options` (`src/ui/options.gd`): `_rows: Array[RowView]`, `_dirty: bool`, `_controls: ControlsScreen` (:81-86);
  `open()` (:166), `dismiss()` (:176), `static add_pad_actions()` (:271), `_step(index: int, direction: int)` (:296),
  `_leave()` (:313), `_save_if_dirty()` (:320); «signal» `closed`, `value_changed(key: StringName)` (:19-21).
- `Settings` (`src/core/settings.gd`): `VERSION = 1`, `DEFAULT_PATH = "user://settings.cfg"` (:32-33); `static
  boot(path: String)` (:144), `static reread()` (:162), `static save() -> Error` (:176), `static get_value(key) -> int`
  (:217), `static set_value(key: StringName, value: int)` (:226), `static get_progress/set_progress` (:550-562),
  `static apply_audio()` (:324), `static apply_window()` (:335); `static var events: Events` (señal `changed(key:
  StringName)`).

**Audio (complemento):** `SfxPlayer` extends `Node` — `static create(spawn_manager: SpawnManager) -> SfxPlayer` (:111),
`play(sound: StringName, world_x: float, volume_db: float, delay_s: float)` (:181), `knockback_sounds_enabled: bool`
(:71); «signal» `requested(sound: StringName)` (:33). `MusicPlayer` extends `Node` — `static create(deferred: bool) ->
MusicPlayer` (:63), `static is_wanted_by_args() -> bool` (:71), `static track_for_phase(phase: int) -> StringName` (:76);
«signal» `tracks_ready`, `track_changed(track: StringName)` (:15-17). Buses `Master`, `SFX`, `Music`
(`default_bus_layout.tres:4-10`; `settings.gd` `BUS_*`).

Relaciones clave para el diagrama (todas verificadas arriba): `Main` ◆— `InputRouter`, `DeviceJoin`, `SpawnManager`,
`LevelLoader`, `RoundFlow`, `CombatAuthority`, `RagdollRelay`, `WeaponAuthority`, `CameraRig` (escena) y los creados por
código; `SpawnManager` ◆— 0..4 `Stickman`/`StickmanPuppet`; `Stickman` ◆— 11 `Segment`, 10 `PinJoint2D`, 1 `Hitbox`,
3 `Hurtbox`, `AttackController`, `ShieldController`, `Jump`; `Stickman` → `PlayerInput` (asociación, la pone
`SpawnManager.set_player_input`); `InputRouter` ◆— `InputProvider` (estrategia) y `PlayerInput`; `AbilityController` →
`Ability` (estrategia/plantilla); `CombatAuthority` ..> `Knockback`, `AttackData`; `LevelLoader` ◆— `Level`; `Trap` ◁—
`MechProp` ◁— `MechBoss` ◁— `BossJester`…; `Transport` ◁— `EnetTransport`, `EosTransport`.

---

## 4. Máquinas de estado reales

### 4.1 Ciclo de la partida: `MatchState.Phase` (datos) + `RoundFlow` (decide, solo en el host)

Valores: `LOBBY, LOADING, COUNTDOWN, PLAYING, ROUND_END, MATCH_END` (`match_state.gd:30-42`; diagrama en
`match_state.gd:28` y `round_flow.gd:8-16`). Cada cambio lo anuncia el host con `MatchState.host_announce` → evento
`MATCH_PHASE`; todos lo aplican en `MatchState._apply` (`match_state.gd:261-296`), que emite `phase_changed`.

| Origen | Evento / llamada | Guarda | Acción | Destino | Dónde |
|---|---|---|---|---|---|
| `LOBBY` | `RoundFlow.host_start_match(level_id, next_level)` (botón empezar del lobby clásico; en la sala: eliminación de un amigo, `ArenaLobby._host_start_match`) | `get_start_problem` vacío: `NetManager.is_host()`, fase `LOBBY`, `LevelLoader.has_level`, `PlayerRegistry.get_player_count() >= maxi(min_players, 1)`, y `require_ready → are_all_ready()` | `_begin_loading(1)`; si no, `start_refused.emit(REFUSED_*)` | `LOADING` (ronda 1) | `round_flow.gd:107-142`; `arena_lobby.gd:716-721` |
| `LOADING` | tick de `RoundFlow._physics_process` → `_step_loading(now_ms)` | todos los peers enviaron `LEVEL_LOADED` (ronda y nivel coinciden), o pasaron `LOAD_TIMEOUT_MS` (10 s) → a quien falte, `host_kick_peer(peer_id, Protocol.Goodbye.LOAD_TIMEOUT)` | `_begin_countdown`: `round_starting.emit`, anuncia `COUNTDOWN` con `start_time_ms = now + COUNTDOWN_MS` (3 s) y `host_spawn_player` de cada jugador | `COUNTDOWN` | `round_flow.gd:200-239`, `:282-293` |
| `LOADING` | idem | el host no tiene el nivel cargado | `push_error` + `_enter_lobby()` | `LOBBY` | `round_flow.gd:210-212` |
| `COUNTDOWN` | `MatchState._physics_process` de **cada proceso** | `NetManager.clock.is_synced()` y `now_ms >= start_time_ms` | `_apply(Phase.PLAYING, …)` | `PLAYING` | `match_state.gd:124-130` |
| `PLAYING` | `MatchReferee.host_step` → `_host_end_round` → `RoundFlow.host_end_round(winner)` | ronda decidida (`MatchRules.is_decided(started, alive)`) y pasó `END_PAUSE_MS` (700 ms), o tiempo agotado (`_host_time_out`) | anuncia `ROUND_END` con `winner_id` | `ROUND_END` | `match_referee.gd:348-394`; `round_flow.gd:147-159`; `match_rules.gd:26` |
| `ROUND_END` | tick de `RoundFlow` | `now_ms >= _deadline_ms` (`round_end_ms` = 3 s) y `round_number >= rounds_per_match` (1) | `_announce_match_end` | `MATCH_END` | `round_flow.gd:93-98`, `:241-249` |
| `ROUND_END` | tick de `RoundFlow` | `now_ms >= _deadline_ms` y quedan rondas | `_begin_loading(round_number + 1)` | `LOADING` | `round_flow.gd:97-98` |
| cualquiera ≠ `LOBBY`/`MATCH_END` | `RoundFlow.host_end_match(winner)` (menú "Salir al lobby", F6/F7 de prueba) | `NetManager.is_host()` | `_announce_match_end`; desde el menú, `match_end_ms` se acorta a `LEAVE_MATCH_END_MS` (1 s) | `MATCH_END` | `round_flow.gd:164-173`; `main.gd:658-668` |
| `MATCH_END` | tick de `RoundFlow` | `now_ms >= _deadline_ms` (`match_end_ms` = 3 s) | `_enter_lobby()`: anuncia `LOBBY` y `PlayerRegistry.host_clear_ready()` | `LOBBY` | `round_flow.gd:99-101`, `:253-255` |
| cualquiera ≠ `LOBBY` | tick de `RoundFlow` | `PlayerRegistry.get_player_count() == 0` | `_enter_lobby()` | `LOBBY` | `round_flow.gd:85-88` |
| cualquiera | `NetManager.session_ended` o `session_started(CLIENT)` | — | `MatchState._reset()` | `LOBBY` | `match_state.gd:299-322` |

Efectos ligados a cada fase (observadores de `phase_changed`): `LevelLoader` carga/descarga (`level_loader.gd:186-198`);
`SpawnManager.clear_world(true)` en `LOADING`/`LOBBY` (`spawn_manager.gd:242-244`); `Main._update_view` bloquea la
entrada (`InputRouter.frozen`) en `LOADING`/`COUNTDOWN` y habilita `MatchMenu` en `COUNTDOWN`/`PLAYING`/`ROUND_END`
(`main.gd:492-515`); `RoundFlow._on_phase_changed` rechaza entradas nuevas fuera del lobby
(`set_join_refusal(Protocol.Goodbye.MATCH_IN_PROGRESS)`, `round_flow.gd:297-303`); `MusicPlayer.track_for_phase`
(`LOBBY`/`MATCH_END` → `MusicSynth.LOBBY`, `PLAYING` → `MusicSynth.PLAY`, `music_player.gd:76-81`).

**Pausa:** no existe. `MatchMenu` dice "La partida sigue: aqui no hay pausa" (`match_menu.gd:4-6`, `:37`) y no hay
ninguna asignación a `get_tree().paused` en `src/` (búsqueda `grep "\.paused"` sin resultados). El comentario de
`GameFeel._ready` ("Con el arbol en pausa (menu de la partida en local)…", `game_feel.gd:59`) anticipa algo que hoy no
pasa. **[PENDIENTE: P1 — estado `PAUSA` (solo local) y transición "Reiniciar ronda"; hoy el diagrama de la guía
"menú, jugando, pausa, victoria, derrota" no tiene `PAUSA`.]** "Victoria/derrota" = `MATCH_END` con `winner_id`
(`ResultsOverlay`), y "eliminado" = `MatchState.is_eliminated(player_id)` (`match_state.gd:377-378`).

### 4.2 Sesión de red: `NetManager.Mode`

Valores `OFFLINE, HOSTING, CONNECTING, CLIENT` (`net_manager.gd:22-27`).

| Origen | Evento | Guarda | Destino | Dónde |
|---|---|---|---|---|
| `OFFLINE` | `host(port, bind_ip)` | `_transport.create_host(...)` no es null | `HOSTING` (+ `session_started(HOSTING)`) | `net_manager.gd:149-162` |
| `OFFLINE` | `join(address, port)` | `create_client` no es null | `CONNECTING` | `:166-178` |
| `CONNECTING` | `WELCOME` del host (`_handle_welcome`) | `welcome.protocol == protocol_version` | `CLIENT` (+ `session_started(CLIENT)`) | `:586-598` |
| `CONNECTING` | `WELCOME` con otra versión | — | `OFFLINE` (`leave(REASON_VERSION_MISMATCH)`) | `:590-593` |
| `CONNECTING` | pasaron `CONNECT_TIMEOUT_MS` (8 s) / `connection_failed` | — | `OFFLINE` (`connect_failed`) | `:138-139`, `:661-662` |
| `CONNECTING`/`CLIENT` | `GOODBYE` (`MATCH_IN_PROGRESS`, `LOAD_TIMEOUT`, otro) | — | `OFFLINE` (`match_in_progress`, `load_timeout`, `kicked`) | `:602-611` |
| `CLIENT` | `server_disconnected` o 4 s sin oír al host (`SilenceWatch`) | — | `OFFLINE` (`host_closed`) | `:624-628`, `:665-666` |
| `HOSTING`/`CLIENT` | `leave()` (menú, cierre de ventana `NOTIFICATION_WM_CLOSE_REQUEST`) | `mode != OFFLINE` | `OFFLINE` (`left`) | `:142-145`, `:191-203` |

### 4.3 Pantallas (`Main`) — ciclo visible

Sin sesión → `MainMenu` (solo con `--classic-menu`) o sala local de `ArenaLobby` (lo normal); con sesión y fase `LOBBY`
→ `Lobby` (clásico) o la sala; otra fase → partida con `Hud`; `MATCH_END` → `ResultsOverlay`; Esc/Start encima →
`MatchMenu` (`main.gd:3-10`, `:218-229`, `:492-515`). En la sala, Esc/Start → `LobbyMenu` (`lobby_menu.gd:1-16`).
Primera vez: `IntroOverlay` si no se vio (`Settings.INTRO_SEEN`; `arena_lobby.gd:443-445`); final oculto
`EndingOverlay` con `LoreProgress.ending_due` a las `WINS_FOR_ENDING = 10` victorias (`lore_progress.gd:1-24`).

### 4.4 Jugador (`Stickman`) — máquina compuesta

El stickman no tiene un `enum` propio: su estado es la combinación de estas máquinas, que `Stickman._physics_process`
avanza en orden fijo cada tick (entrada → habilidad → escudo → ataque; `stickman.gd:233-318`):

**a) Control / aturdimiento** (variables `_hitstun_ticks_left`, `_stun_limp`, `_recover_ticks_left`; `stickman.gd:149-157`)

| Estado | Entra con | Sale con | Fuente |
|---|---|---|---|
| CONTROL (`_hitstun_ticks_left == 0`) | fin del aturdimiento | `apply_knockback` o `apply_flinch` | `stickman.gd:233-253` |
| LANZADO-FLOJO (`_stun_limp = true`) | `apply_knockback(velocity, hitstun_seconds, hit_point)` con hitstun > 0 | `_hitstun_ticks_left` llega a 0 → RECUPERANDO | `stickman.gd:321-346`, `:301-307` |
| FLINCH (aturdido, no flojo) | `apply_flinch(direction, hitstun_seconds)` (KB < `Knockback.FLINCH_KB` = 30) | `_hitstun_ticks_left` llega a 0 | `stickman.gd:366-373`; `knockback.gd` `FLINCH_KB` |
| RECUPERANDO (`_recover_ticks_left > 0`) | fin de un lanzamiento flojo (`compute_recover_ticks`) | `_recover_ticks_left` llega a 0 | `stickman.gd:301-309` |

Guarda: aturdido, la entrada se ignora (`move_target_speed = 0.0`), el escudo se baja y el ataque se corta
(`stickman.gd:236-242`, `:280-282`; `attack_controller.gd:111-115`; `shield_controller.gd:58`).

**b) Ataque: `AttackController.Phase { IDLE, STARTUP, ACTIVE, RECOVERY }`** (`attack_controller.gd:40-45`)

| Origen | Evento | Guarda | Destino |
|---|---|---|---|
| `IDLE` (cargando si `_held_ticks > 0`) | soltar `attack` (`PlayerInput.is_held(&"attack")` pasa a falso) | `can_start()`: `phase == IDLE`, `_cooldown_left == 0`, `_lock_left == 0` | `STARTUP` con `_pick(_held_ticks)`: jab si `< charge_ticks` (36 ticks = 0.30 s del golpe fuerte), golpe fuerte si no (`:358-361`; `data/attacks/strong_punch.tres:16`) |
| `STARTUP` | `_elapsed >= startup_ticks` | — | `ACTIVE` (hitbox encendido: `is_hitbox_active()`) |
| `ACTIVE` | `_elapsed >= startup_ticks + active_ticks` | — | `RECOVERY` |
| `RECOVERY` | `_elapsed >= get_total_ticks()` | — | `IDLE` |
| cualquiera | `update(input, blocked = true)` (aturdido, escudo arriba, habilidad en marcha, arma sin ataque) | — | `IDLE` (`_end_attack`) |

Fuente: `attack_controller.gd:104-131`, `:364-389`. El castigo tras un golpe bloqueado: `lock(ticks)` (`:173-175`).

**c) Escudo: `ShieldController.State { DOWN, RAISING, UP }`** (`shield_controller.gd:17-21`)

| Origen | Evento | Guarda | Destino |
|---|---|---|---|
| `DOWN` | pulsar `block` (flanco) | `not blocked` y `_cooldown_left == 0` | `RAISING` (o `UP` si `raise_ticks == 0`) |
| `RAISING` | `_held_ticks >= raise_ticks` (2 ticks) | sigue pulsado | `UP` |
| `RAISING`/`UP` | soltar, `_held_ticks >= max_hold_ticks` (120), o `blocked` (aturdido/atacando) | — | `DOWN` + `cooldown_ticks` (120) |

Fuente: `shield_controller.gd:42-62`; números en `data/shield.tres`.

**d) Salto: `Jump.Action { NONE, GROUND_JUMP, AIR_JUMP, DROP }`** (decisión por tick, `jump.gd:11-16`, `:30-62`):
`GROUND_JUMP` si se pulsa `jump` dentro de `coyote_ticks` (12) o con buffer (`jump_buffer_ticks` 18); `DROP` si además
está en plataforma atravesable y `input.move.y > 0.5`; `AIR_JUMP` si quedan `air_jumps` (1). `Stickman` emite `jumped(air)`
o `dropped` (`stickman.gd:1088-1100`).

**e) Vida del jugador** (SpawnManager/MatchReferee): `SIN APARECER` → `SPAWN_PLAYER` → `EN JUEGO` (vida `life_id`) →
sale de `blast_rect` → `KO` (evento `KO`, `DESPAWN_PLAYER`) → si `stocks_left > 0`, tras `RESPAWN_DELAY_MS` (1.5 s)
`SPAWN_PLAYER` + `INVINCIBLE` durante `INVINCIBLE_MS` (2 s); si `stocks_left == 0`, `ELIMINADO` hasta la ronda siguiente
(`match_referee.gd:291-306`, `:435-461`; `match_rules.gd:14-26`).

**f) Habilidad** (movimiento especial): ver §4.5.

### 4.5 Habilidades: `AbilityController` + `Ability.Stage` + validación del host

| Estado (local) | Evento | Guarda | Destino | Fuente |
|---|---|---|---|---|
| LISTA (`active = false`, cooldown 0) | `input.just_pressed(&"ability")` | no aturdido; `gate.call()` (`AbilityAuthority.can_use_now`: habilidades encendidas y fase `PLAYING`); `AbilityLedger.get_remaining_ms(...) == 0`; `ability.prepare(self)` verdadero | ACTIVA (`active = true`, `use_seq + 1`, `Stage.START` enviado) | `ability_controller.gd:92-107`, `:288-316`; `ability_authority.gd:144-145` |
| ACTIVA | cada tick `ability.tick(self)` devuelve falso | — | EN COOLDOWN (`finish(ctx, false)`) | `ability_controller.gd:97-101`, `:326-330` |
| ACTIVA | aturdido | — | EN COOLDOWN (`finish(ctx, true)`, interrumpida) | `ability_controller.gd:96-97` |
| EN COOLDOWN | pasa `cooldown_ticks` (Blink 720, Embestida 600, Pisotón 840, Onda 960) | — | LISTA | `data/abilities/*.tres` |
| — | host acepta (`ABILITY`) / rechaza (`ABILITY_DENIED`) | — | `on_accepted` ajusta la hora del cooldown / `on_denied` lo corrige | `ability_controller.gd:130-152` |

Validación del host (`AbilityAuthority._find_denial`, `ability_authority.gd:338-370`), `enum Denial`: `MALFORMED`,
`DISABLED`, `PHASE`, `NOT_OWNER`, `LIFE`, `WRONG_ABILITY`, `COOLDOWN`, `NO_START` (`ability_authority.gd:30-46`).
Blink no bloquea acciones (`blocks_actions()` falso, `ability_blink.gd:67-68`): dura un tick (`start` → `teleport`).

### 4.6 Jefes (`MechBoss`): estados derivados de funciones puras del tiempo

No hay `enum`: el estado sale de `elapsed_ms` (ms de red desde que empezó la ronda) y del aguante replicado
(`mech_boss.gd:1-13`, `:37-55`, `:100-120`).

| Estado | Condición (guarda) | Fuente |
|---|---|---|
| REPOSO / AVISO | `not is_stunned_at(t)` y `not is_attacking_at(t)`; el aviso es la parte del patrón anterior al golpe (p. ej. `BossDoorkeeper`: "reposo respira / aviso levanta los brazos (WINDUP_MS antes del golpe) / golpe") | `boss_doorkeeper.gd:3-8`; `mech_boss.gd:100-101` |
| ATACANDO | `is_active_at(t)` = `not is_stunned_at(t) and is_attacking_at(t)`; el patrón se repite cada `spec.period_ms` (`get_phase_at(t) = posmod(t, period_ms)`) | `mech_boss.gd:41-42`, `:100-101`; `boss_*.gd` `is_attacking_at` (armour :43, doorkeeper :42, jester :74, throne :26) |
| MAREADO | `get_toughness(0) <= 0 and t + MatchState.start_time_ms < last_change_ms` | `mech_boss.gd:48-50` |

Transiciones: golpes fuertes (`attack.damage >= spec.min_strike_damage`), balas y explosiones quitan aguante en el host
(`PropAuthority.host_damage`, `prop_authority.gd:257-288`); si queda en 0, el evento `PROP_STATE` lleva
`time_ms = now_ms + spec.stun_ms` (MAREADO hasta esa hora); al pasar, `PropAuthority.host_wake_bosses(now_ms)` difunde
el aguante entero (vuelve a REPOSO/ATACANDO) (`prop_authority.gd:291-306`). Datos: `data/traps/boss_*.tres` (4).

### 4.7 Menús: `MatchMenu.View` y `LobbyMenu.View`

`MatchMenu.View { LIST, CONFIRM, OPTIONS }` (`match_menu.gd:25-29`):

| Origen | Evento | Guarda | Destino | Fuente |
|---|---|---|---|---|
| CERRADO | Esc (`OPEN_KEY`) o Start (`OPEN_PAD_BUTTON`) | `available` (fase `COUNTDOWN`/`PLAYING`/`ROUND_END`) | `LIST` (+ `opened`) | `match_menu.gd:147-153`, `:170-177`; `main.gd:503-510` |
| `LIST` | "Seguir", `ui_cancel` o Start | — | CERRADO (+ `closed`) | `:116`, `:157-166`, `:181-190` |
| `LIST` | "Opciones" | — | `OPTIONS` (`_options.open()`) | `:117`, `:328-330` |
| `OPTIONS` | `Options.closed` | — | `LIST` | `:127`, `:333-337` |
| `LIST` | "Salir al lobby" / "Salir de la partida" | — | `CONFIRM` | `:118`, `:340-343` |
| `CONFIRM` | "No, seguir jugando" o `ui_cancel` | — | `LIST` | `:119`, `:162-164`, `:346-348` |
| `CONFIRM` | "Si, salir" | — | CERRADO + `leave_confirmed` → `Main._on_match_menu_leave` | `:120`, `:351-353`; `main.gd:658-668` |
| cualquiera | `available = false` | — | CERRADO | `:197-201` |

`LobbyMenu.View` tiene los mismos valores (`lobby_menu.gd:29-33`) con entradas "Seguir", "Opciones", "Salir de la sala",
"Cerrar la partida"/"Salir de la partida" y "Salir del juego" (`:35-43`).
[PENDIENTE: P1 "Reiniciar ronda" en `MatchMenu`; P2 "Créditos".]

### 4.8 Otras máquinas con `enum` (por si hacen falta más diagramas)

`WeaponAuthority.WeaponState { PENDING, LOOSE, HELD }` (`weapon_authority.gd:67-74`); `SnapshotBuffer.State { EMPTY,
EARLY, INTERPOLATED, HELD }` (`snapshot_buffer.gd:8-17`); `EosRoom.Step { IDLE, LOGGING_IN, CREATING, SEARCHING, OPEN,
FOUND }` (`eos_room.gd:24-31`); `EosService.State { IDLE, UNAVAILABLE, NO_CREDENTIALS, LOGGING_IN, READY, FAILED }`
(`eos_service.gd:24-…`); `MechCrusher.State`, `MechGhost.State`, `TrapLaser.State` (`mech_crusher.gd:18`,
`mech_ghost.gd:17`, `trap_laser.gd:12`); `DirectorModel.State` (`director_model.gd:45`).

---

## 5. Mapa de señales (conexiones reales, todas por código)

Ninguna conexión está hecha en el editor (§2.1). Sin flags salvo `CONNECT_ONE_SHOT` en las llamadas al SDK de EOS
(`eos_room.gd:204`, `:240`; `eos_service.gd:236`). `.bind(...)` donde se indica.

| # | Emisor | Señal | Parámetros | Receptor | Método | Conexión |
|---|---|---|---|---|---|---|
| 1 | `NetManager` | `request_received` | `sender: int, kind: int, data: PackedByteArray` | `PlayerRegistry`, `RoundFlow`, `SpawnManager`, `CombatAuthority`, `MatchReferee`, `AbilityAuthority` | `_on_request` | código: `player_registry.gd:40`, `round_flow.gd:76`, `spawn_manager.gd:35`, `combat_authority.gd:204`, `match_referee.gd:136`, `ability_authority.gd:119` |
| 2 | `NetManager` | `event_received` | `seq: int, kind: int, data: PackedByteArray` | `MatchState`, `PlayerRegistry`, `SpawnManager`, `CombatAuthority`, `AbilityAuthority` | `_on_event` | `match_state.gd:118`, `player_registry.gd:41`, `spawn_manager.gd:36`, `combat_authority.gd:205`, `ability_authority.gd:120` |
| 3 | `NetManager` | `session_started` | `mode: Mode` | `MatchState` / `Main` / `RoundFlow` | `_on_session_started` | `match_state.gd:120`, `main.gd:154`, `round_flow.gd:77` |
| 4 | `NetManager` | `session_ended` | `reason: StringName` | `MatchState`, `PlayerRegistry`, `SpawnManager`, `Main`, `DeviceJoin` | `_on_session_ended` | `match_state.gd:121`, `player_registry.gd:44`, `spawn_manager.gd:38`, `main.gd:155`, `device_join.gd:156` |
| 5 | `NetManager` | `peer_joined` | `peer_id: int` | `MatchState`, `PlayerRegistry`, `SpawnManager` | `_on_peer_joined` | `match_state.gd:119`, `player_registry.gd:42`, `spawn_manager.gd:37` |
| 6 | `NetManager` | `peer_left` | `peer_id: int` | `PlayerRegistry` | `host_remove_peer` | `player_registry.gd:43` |
| 7 | `NetManager` | `state_received` | `sender: int, data: PackedByteArray` | `RagdollRelay` / `WeaponAuthority` | `receive` / `_on_state` | `ragdoll_relay.gd:48`, `weapon_authority.gd:327` |
| 8 | `multiplayer` (SceneMultiplayer) | `peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected` | `peer_id: int` / — | `NetManager` | `_on_peer_connected`, `_on_peer_disconnected`, `_on_connected_to_server`, `_on_connection_failed`, `_on_server_disconnected` | `net_manager.gd:119-123` |
| 9 | `MatchState` | `phase_changed` | `phase: Phase, previous: Phase` | `Main`, `LevelLoader`, `RoundFlow`, `SpawnManager`, `CombatAuthority`, `MatchReferee`, `GameFeel`, `Hud`, `MusicPlayer`, `SfxPlayer`, `CountdownOverlay`, `CameraRig` | `_on_phase_changed` | `main.gd:148`, `level_loader.gd:71`, `round_flow.gd:78`, `spawn_manager.gd:40`, `combat_authority.gd:208`, `match_referee.gd:139`, `game_feel.gd:65`, `hud.gd:207`, `music_player.gd:91`, `sfx_player.gd:142`, `countdown_overlay.gd:51`, `camera_rig.gd:64` |
| 10 | `MatchState` | `phase_changed`, `winner_changed` | `phase, previous` / `winner_id: int` | `ResultsOverlay` | `_on_changed` | `results_overlay.gd:100-101` |
| 11 | `MatchState` | `percent_changed` | `player_id: int, percent: float` | `Hud` | `_on_percent_changed` | `hud.gd:210` |
| 12 | `MatchState` | `stocks_changed` | `player_id: int, stocks: int` | `Hud` | `_on_stocks_changed` | `hud.gd:209` |
| 13 | `MatchState` | `rules_changed` | — | `Hud` / `DecisionTracker` | `rebuild` / `_on_rules_changed` | `hud.gd:208`, `decision_tracker.gd:92` |
| 14 | `MatchState` | `player_ko` | `ko: Protocol.KoEvent` | `GameFeel`, `MatchReferee`, `DecisionTracker` | `_on_player_ko` | `game_feel.gd:64`, `match_referee.gd:140`, `decision_tracker.gd:93` |
| 15 | `MatchState` | `crown_changed` | `player_id: int` | `MatchReferee` | `_on_crown_changed` | `match_referee.gd:141` |
| 16 | `PlayerRegistry` | `changed` | — | `InputRouter` / `DeviceJoin` / `Hud` / `ResultsOverlay` / `DecisionTracker` / `ArenaLobby` | `_sync_player_ids` / `_on_registry_changed` / `rebuild` / `refresh` / `_remember_names` / `_on_registry_changed` | `input_router.gd:76`, `device_join.gd:154`, `hud.gd:211`, `results_overlay.gd:102`, `decision_tracker.gd:94`, `arena_lobby.gd:351` |
| 17 | `PlayerRegistry` | `player_added` | `player_id: int` | `Main` / `SfxPlayer` | `_on_player_added` | `main.gd:147`, `sfx_player.gd:143` |
| 18 | `PlayerRegistry` | `player_removed` | `player_id: int` | `SpawnManager`, `MatchReferee`, `SfxPlayer` | `_on_player_removed` | `spawn_manager.gd:39`, `match_referee.gd:142`, `sfx_player.gd:144` |
| 19 | `PlayerRegistry` | `request_denied` | `request_kind: int` | `DeviceJoin` | `_on_request_denied` | `device_join.gd:155` |
| 20 | `SpawnManager` | `player_spawned` | `player_id: int, node: Node2D` | `Main`, `CombatAuthority`, `MatchReferee`, `AbilityAuthority`, `RagdollRelay`, `FxRig`, `SfxPlayer`, `HitFeel`, `WeaponAuthority`, `ArenaLobby` | `_on_player_spawned` | `main.gd:144`, `combat_authority.gd:203`, `match_referee.gd:143`, `ability_authority.gd:125`, `ragdoll_relay.gd:49`, `fx_rig.gd:194`, `sfx_player.gd:140`, `hit_feel.gd:132`, `weapon_authority.gd:323`, `arena_lobby.gd:356` |
| 21 | `SpawnManager` | `player_despawned` | `player_id: int` | `SfxPlayer` (suena `SfxLibrary.KO` en plena ronda), `MatchReferee`, `RagdollRelay`, `AbilityAuthority`, `FxRig`, `HitFeel`, `WeaponAuthority` | `_on_player_despawned` | `sfx_player.gd:141` (método `:497-501`), `match_referee.gd:144`, `ragdoll_relay.gd:50`, `ability_authority.gd:126`, `fx_rig.gd:195`, `hit_feel.gd:133`, `weapon_authority.gd:324` |
| 22 | `SpawnManager` | `respawn_requested` | `player_id: int` | `RoundFlow` | `_on_respawn_requested` | `round_flow.gd:79` |
| 23 | `RoundFlow` | `round_starting` | `round_number: int` | `MatchReferee` | `_on_round_starting` | `match_referee.gd:146` |
| 24 | `RoundFlow` | `start_refused` | `reason: StringName` | `Main` | `_on_start_refused` | `main.gd:146` |
| 25 | `LevelLoader` | `level_loaded` | `level_id: int` | `Main` (encuadra la cámara), `FxRig`, `TrapAuthority` | `_on_level_loaded` | `main.gd:145`, `fx_rig.gd:197`, `trap_authority.gd:262` |
| 26 | `LevelLoader` | `level_unloaded` | — | `FxRig`, `TrapAuthority` | `_on_level_unloaded` | `fx_rig.gd:198`, `trap_authority.gd:263` |
| 27 | `Hitbox` (Area2D) | `area_entered` (de Godot) | `area: Area2D` | el propio `Hitbox` | `_on_area_entered` | `hitbox.gd:55` |
| 28 | `Hitbox` | `victim_hit` | `hurtbox: Hurtbox` | `Stickman` (dueño) | `_on_victim_hit` | `stickman.gd:886` |
| 29 | `Stickman` | `hit_proposed` | `proposal: HitProposal` | `CombatAuthority` | `_on_hit_proposed` | `combat_authority.gd:436` (al aparecer el stickman) |
| 30 | `Stickman` | `jumped` | `air: bool` | `SfxPlayer`, `FxRig` | `_on_jumped` (`.bind(stickman)` / `.bind(player_id, stickman)`) | `sfx_player.gd:482`, `fx_rig.gd:486` |
| 31 | `Stickman` | `knocked_back` | `launch: Vector2` | `SfxPlayer` (apagado por `HitFeel`), `FxRig` | `_on_knocked_back` (`.bind`) | `sfx_player.gd:483`, `fx_rig.gd:487`; `hit_feel.gd:128-130` |
| 32 | `CombatAuthority` | `hit_proposed` | `proposal: HitProposal` | `HitFeel` | `_on_hit_proposed` | `hit_feel.gd:135` |
| 33 | `CombatAuthority` | `hit_confirmed` | `hit: Protocol.HitEvent` | `HitFeel` / `DecisionTracker` / `TrapAuthority` | `_on_hit_confirmed` / `on_hit` / `_on_hit_confirmed` | `hit_feel.gd:136`, `decision_tracker.gd:97`, `trap_authority.gd:260` |
| 34 | `CombatAuthority` | `hit_committed` | `commit: Protocol.HitCommit` | `MatchReferee` / `DecisionTracker` | `_on_hit_committed` / `on_commit` | `match_referee.gd:148`, `decision_tracker.gd:98` |
| 35 | `CombatAuthority` | `host_hit_closed` | `hit: Protocol.HitEvent, result: int` | `WeaponAuthority` | `_on_host_hit_closed` | `weapon_authority.gd:321` |
| 36 | `AbilityController` | `used` | `use: AbilityMessage` | `AbilityAuthority` | `_on_controller_used` | `ability_authority.gd:462` |
| 37 | `AbilityAuthority` | `ability_predicted` / `ability_used` | `use: AbilityMessage` | `AbilityFx` | `_on_predicted` / `_on_used` | `ability_fx.gd:132-133` |
| 38 | `DeviceJoin` | `start_pressed`, `join_refused(kind, device_id)`, `back_pressed(kind, device_id)`, `level_step_pressed(direction: int)`, `abilities_toggle_pressed` | ver columna Señal | `Main` | `_on_start_pressed`, `_on_join_refused`, `_on_back_pressed`, `_on_level_step`, `_on_abilities_toggle` | `main.gd:149-153` |
| 39 | `MatchMenu` | `opened`, `closed` / `leave_confirmed` | — | `Main` | `_on_match_menu_toggled` / `_on_match_menu_leave` | `main.gd:473-475` |
| 40 | `MainMenu` | `play_local_pressed`, `host_pressed(port: int)`, `join_pressed(address: String, port: int)`, `quit_pressed` | ver columna Señal | `Main` | `start_local_game`, `_on_menu_host`, `_on_menu_join`, `_on_menu_quit` | `main.gd:476-479` |
| 41 | `Options` | `closed` | — | `MatchMenu` (y `MainMenu`, `LobbyMenu`, `SfxPlayer`) | `_on_options_closed` | `match_menu.gd:127`; `sfx_player.gd:569` |
| 42 | `Options` | `value_changed` | `key: StringName` | `SfxPlayer` | `_on_option_changed` | `sfx_player.gd:568` |
| 43 | `Settings.events` (`Settings.Events`) | `changed` | `key: StringName` | `Main` / `FxRig` / `Options` | `_on_setting_changed` / `_on_setting_changed` / `_on_settings_changed` | `main.gd:140`, `fx_rig.gd:199`, `options.gd:140` |
| 44 | `LoreProgress` | `ending_due` | — | `ArenaLobby` | `show_ending` | `arena_lobby.gd:330` |
| 45 | `EosRoom` | `room_ready(code: String)`, `owner_found(owner_id: String)`, `failed(reason: String)` | ver columna Señal | `ArenaLobby` | `_on_eos_room_ready`, `_on_eos_owner_found`, `_on_eos_failed` | `arena_lobby.gd:302-304` |
| 46 | `Input` (de Godot) | `joy_connection_changed` | `device: int, connected: bool` | `InputRouter`, `DeviceJoin` | `_on_joy_connection_changed` | `input_router.gd:79`, `device_join.gd:158` |

Señales declaradas que el código del juego no conecta (solo las usan pruebas): `Stickman.dropped`, `flinched`,
`shield_raised`, `shield_dropped`, `hit_parried` (búsqueda de `.connect` en `src/` fuera de `src/debug/`; aparecen en
`tests/unit/test_shield.gd`, `test_hitstun.gd`, `test_combat_authority.gd`).

---

## 6. Input Map y botones de mando

### 6.1 Acciones del Input Map (`project.godot` `[input]`, líneas 45–138; cambio P3 sin commit)

Todas con `"deadzone": 0.2`. Las teclas se guardan como `physical_keycode` (independientes de la distribución) y
`KeyboardInputProvider` las lee con `InputMap.action_get_events` + `Input.is_physical_key_pressed`, no con
`Input.is_action_pressed` (dos jugadores comparten el teclado, todo el teclado es el `device` 16;
`keyboard_input_provider.gd:3-14`, `:82-106`, `:152-158`). Equivalencias de códigos: 65 A, 68 D, 87 W, 83 S, 32 Espacio,
70 F, 81 Q, 66 B, 67 C, 78 N, 86 V; 4194319 `KEY_LEFT`, 4194320 `KEY_UP`, 4194321 `KEY_RIGHT`, 4194322 `KEY_DOWN`,
4194326 `KEY_CTRL` (coinciden con las constantes `KB1_*`/`KB2_*` de `keyboard_input_provider.gd:29-53`, y
`test_input_map_actions.gd` exige que coincidan).

| Acción | Teclado y ratón | Mando (`GamepadInputProvider`, no está en el Input Map) | Efecto en el juego | Requisito | Fuente |
|---|---|---|---|---|---|
| `kb1_move_left` / `kb1_move_right` / `kb1_move_up` / `kb1_move_down` | A / D / W / S (física) | stick izquierdo o cruceta | Mover (KB1); abajo + saltar = bajar de plataforma | [PENDIENTE: id RF] | `project.godot:68-87`; `gamepad_input_provider.gd:37-44` |
| `kb1_jump` | W o Espacio | A (`JOY_BUTTON_A`) | Saltar (suelo, coyote, buffer, salto aéreo) | [PENDIENTE: id RF] | `project.godot:62-67`; `gamepad_input_provider.gd:17` |
| `kb1_attack` | Clic izquierdo (`InputEventMouseButton`, `button_index` 1) | X (`JOY_BUTTON_X`) | Atacar: toque = jab; mantener ≥ 0.30 s = golpe fuerte; con arma, el arma | [PENDIENTE: id RF] | `project.godot:52-56`; `gamepad_input_provider.gd:18` |
| `kb1_block` | Clic derecho (`button_index` 2) | B (`JOY_BUTTON_B`) | Escudo (bloquea golpes; devuelve disparos) | [PENDIENTE: id RF] | `project.godot:57-61`; `gamepad_input_provider.gd:19` |
| `kb1_ability` | Q | Y (`JOY_BUTTON_Y`) | Habilidad del color | [PENDIENTE: id RF] | `project.godot:47-51`; `gamepad_input_provider.gd:20` |
| `kb1_throw` | F | RB (`JOY_BUTTON_RIGHT_SHOULDER`) | Lanzar el arma | [PENDIENTE: id RF] | `project.godot:88-92`; `gamepad_input_provider.gd:21` |
| `kb2_move_left` / `kb2_move_right` / `kb2_move_up` / `kb2_move_down` | ← / → / ↑ / ↓ | — | Mover (KB2) | [PENDIENTE: id RF] | `project.godot:114-133` |
| `kb2_jump` | ↑ o Ctrl | — | Saltar (KB2) | [PENDIENTE: id RF] | `project.godot:108-113` |
| `kb2_attack` | C | — | Atacar (KB2) | [PENDIENTE: id RF] | `project.godot:98-102` |
| `kb2_block` | V | — | Escudo (KB2) | [PENDIENTE: id RF] | `project.godot:103-107` |
| `kb2_ability` | N | — | Habilidad (KB2) | [PENDIENTE: id RF] | `project.godot:93-97` |
| `kb2_throw` | B | — | Lanzar el arma (KB2) | [PENDIENTE: id RF] | `project.godot:134-138` |
| Apuntar (sin acción) | KB1: ratón (desde el centro del torso hacia el cursor); sin ratón y KB2: última dirección de movimiento | stick derecho; suelto, última dirección | Dirección del golpe apuntado, del escudo y del arma | [PENDIENTE: id RF] | `input_router.gd:14-19`, `:333-343`; `gamepad_input_provider.gd:45-49`; `keyboard_input_provider.gd:9-10`, `:120-122` |

Zona muerta del mando: circular, ajuste `pad_deadzone` (10–50, por defecto 25 → 0.25), con calibración del reposo de cada
stick (`PadCalibration`) (`gamepad_input_provider.gd:8-15`, `:75-91`; `settings.gd:16-17`, `:70`).

### 6.2 Acciones `ui_*` ampliadas

`Options.add_pad_actions()` (llamada en `Options._init`, `options.gd:95`) añade a las acciones integradas de Godot:
`ui_accept` ← `JOY_BUTTON_A` y `ui_cancel` ← `JOY_BUTTON_B`, con `device = -1` (cualquier mando), solo si no lo tienen ya
(`options.gd:271-285`). Los menús usan además `ui_up`, `ui_down`, `ui_left`, `ui_right` (`options.gd:358-361`;
`sfx_player.gd` `NAV_ACTIONS`). [DESCONOCIDO: eventos por defecto de las acciones `ui_*` de Godot 4.7.2; no están en
`project.godot`.]

### 6.3 Teclas y botones fuera del Input Map (constantes en código)

| Uso | Teclado | Mando | Dónde vale | Fuente |
|---|---|---|---|---|
| Abrir/cerrar menú de partida | Esc (`MatchMenu.OPEN_KEY`) | Start (`OPEN_PAD_BUTTON`) | `COUNTDOWN`, `PLAYING`, `ROUND_END` | `match_menu.gd:33-34`, `:147-166` |
| Menú de la sala | Esc | Start de un mando que ya maneja a un jugador | sala (`LOBBY` con vestíbulo) | `lobby_menu.gd:4-5` |
| Unirse / listo (lobby clásico) | KB1 Espacio; KB2 Enter o Enter numérico | A o Start | `LOBBY` | `device_join.gd:18`, `:65-69` |
| Unirse (sala) | cualquier tecla de juego de su mitad (KB1 también clic) | A, Start, cruceta o stick izquierdo (visto en reposo) | sala | `device_join.gd:34-41`, `:85-105` |
| Color / nivel (lobby clásico) | KB1 A/D y W/S; KB2 flechas | stick o cruceta | `LOBBY` | `device_join.gd:19-20` |
| Salir / volver (lobby clásico) | KB1 Esc; KB2 Retroceso | Back, o B mantenido 0.5 s (`LEAVE_HOLD_TICKS = 60`) | `LOBBY` | `device_join.gd:21`, `:67-73` |
| Salir de la sala | mantener 0.7 s Tab (KB1) o Retroceso (KB2) | mantener Back | sala | `device_join.gd:42`, `:113-115` |
| Empezar (lobby clásico, anfitrión) | F5 | Y | `LOBBY` | `device_join.gd:22`, `:74-75` |
| Con / sin habilidades (anfitrión) | H | LB | `LOBBY` | `device_join.gd:23`, `:77-78` |
| Datos de red / panel de análisis | F3 / F2 | — | siempre | `debug_input.gd:22-25`; `main.gd:162-166` |
| Pruebas: golpe, reaparecer, cerrar ronda, cerrar partida | K, R, F6, F7 | — | solo `DebugInput.test_tools_enabled = OS.is_debug_build()` (no en el exportado) | `debug_input.gd:20-34`; commit `cc0e5b3` |

---

## 7. Capas y máscaras de colisión

Nombres en `project.godot:140-153`; constantes de bits en `src/core/layers.gd:8-23`. Regla del proyecto (vale para Rapier):
"lo estatico o solo-detectado lleva mask = 0; solo el lado que reacciona o detecta lleva mascara" (`layers.gd:5-6`;
`CLAUDE.md`).

| Capa | Nombre | Nodos que están en la capa (`collision_layer`) | Nodos / consultas que la detectan (`collision_mask`) | Propósito | Fuente |
|---|---|---|---|---|---|
| 1 | `world_solid` | `StaticBody2D` sólidos de los niveles (`Floor` en `level_01.tscn`, `Solid<n>` de `LevelBuilder`), `MechProp` (`Body`), `MechBoxes`, `MechSurface` sólida, `TrapCrate` (`Body`), paredes de `ArenaRoom`, `LobbyDoor` (`Body`) | `Segment` (máscara `Layers.WORLD`), `LooseWeapon` (`WORLD`), rayos de disparo (`Hitscan.SHOT_MASK = WORLD_SOLID \| HURTBOX`, `BulletPath`), `Explosion` (línea de vista), sonda de `AbilityAuthority.is_space_free` | Suelos y paredes | `level_01.tscn:20-21`; `level_builder.gd:23`, `:49-50`; `mech_prop.gd:143-144`; `mech_boxes.gd:64-65`; `trap_crate.gd:46-47`; `arena_room.gd:321-322`; `lobby_door.gd:56-57`; `stickman_builder.gd:26-27`; `loose_weapon.gd:81-82`; `hitscan.gd:11`; `bullet_path.gd:31`; `explosion.gd:184`; `ability_authority.gd:114` |
| 2 | `world_oneway` | Plataformas atravesables (`PlatformLeft/Right/Top` en `level_01.tscn`, `Plat<n>`), `MechSurface` atravesable, cajas de `MechBoxes` no sólidas | `Segment` (siempre; las atraviesa con excepciones de colisión por plataforma, `Stickman._update_oneway`), consulta `_oneway_query` del stickman, sonda de suelo de `Balance`, `LooseWeapon`, `ProjectilePath` | Plataformas que se atraviesan desde abajo sin `one_way_collision` | `level_01.tscn:28-45`; `level_builder.gd:25`; `mech_surface.gd:81`; `mech_boxes.gd:123`; `layers.gd:9-11`; `stickman.gd:1136-1270`, `:1203`; `balance.gd:90`; `projectile_path.gd:206` |
| 3–6 | `body_p1` … `body_p4` | Los 11 `Segment` del jugador 0–3 (`Layers.body(player_id)`) | Nadie: la máscara de los cuerpos es solo `WORLD` (sin autocolisión y sin chocar entre jugadores) | Cuerpos del ragdoll | `stickman_builder.gd:25-27`; `layers.gd:12-15`, `:28-29` |
| 7 | `weapon_loose` | `LooseWeapon` (cuerpo `Body`) | Rayo de `GunHost` (busca el arma que se recoge) | Armas sueltas en el suelo | `loose_weapon.gd:81`; `gun_host.gd:114-119` |
| 8 | `projectile` | Ningún nodo (declarada) | — | Reservada: los proyectiles se simulan con rayos (`ProjectilePath`) | `layers.gd:17`; búsqueda `Layers.PROJECTILE` sin usos |
| 9 | `hitbox` | `Hitbox` del stickman (`monitoring` solo en los ticks `ACTIVE`) y el hitbox de las habilidades (`AbilityHitbox`) | — (el hitbox es quien detecta) | Zona con la que golpea un ataque | `hitbox.gd:44`; `ability_controller.gd:196-199` |
| 10 | `hurtbox` | 3 `Hurtbox` por jugador (cabeza, pecho, cadera), en `Stickman` y en `StickmanPuppet`; máscara 0, `monitorable = true` | `Hitbox` (máscara `HURTBOX`), `ThrownSensor` de `LooseWeapon` (máscara `HURTBOX`), rayos de disparo y de proyectil | Zonas que reciben golpes | `hurtbox.gd:37-40`; `hitbox.gd:45`; `loose_weapon.gd:109-110`; `projectile_path.gd:250` |
| 11 | `pickup` | `Pickup` (`PickupArea`, máscara 0) | `PickupSensor` (máscara `PICKUP`) | Recoger armas | `pickup_area.gd:21-24`, `:35-37` |
| 12 | `hazard` | Ningún nodo (declarada) | — | Reservada: las trampas detectan por geometría pura (`Trap`, `TrapAuthority`), no por capas | `layers.gd:21`; `trap.gd:11-17`; búsqueda `Layers.HAZARD` sin usos |

Excepción: `BoxAuthority` crea cuerpos con `PhysicsServer2D.body_set_collision_layer(body, 1)` y máscara 0 o 1
(`box_authority.gd:487-498`).

---

## 8. Modelo de datos

### 8.1 Recursos personalizados (`extends Resource`) y sus `.tres`

| Clase | Script | Archivos en `data/` | Campos principales | Validación | Quién lo carga |
|---|---|---|---|---|---|
| `AttackData` | `src/combat/attack_data.gd` | 18 (`data/attacks/` 4: `jab`, `strong_punch`, `sword_slash`, `spear_thrust`; `data/abilities/*_attack.tres` 3; `data/traps/` 11) | `id`, `display_name`, `damage`, `base_knockback`, `knockback_growth`, `angle_degrees`, `reach`, `hitbox_radius`, `lunge_speed`, `charge_ticks`, `startup_ticks`, `active_ticks`, `recovery_ticks`, `cooldown_ticks`, `pose`, … | `validate() -> PackedStringArray` (:108) | `ContentDB.ATTACKS` (`content_db.gd:26-31`) |
| `ShieldData` | `src/combat/shield_data.gd` | `data/shield.tres` | `raise_ticks = 2`, `max_hold_ticks = 120`, `cooldown_ticks = 120`, `attacker_lockout_ticks = 60`, `cover_degrees = 100.0` | `validate()` (:55) | `ContentDB.get_shield()` |
| `WeaponData` | `src/weapons/weapon_data.gd` | 19 (`data/weapons/`) | `id`, `kind`, `ammo`, `damage`, knockback, `fire_cooldown_ticks`, `projectile: ProjectileData`, `melee_attack_id`, `throw_*`, `body_size`, `look`… | `validate()` (:251) | `ContentDB` (`content_db.gd:92-110`) |
| `ProjectileData` | `src/weapons/projectile_data.gd` | embebido en las armas lanzadoras [DESCONOCIDO: si hay `.tres` propios; `find data` no los muestra como archivo aparte] | `Contact`, `Look`… | [DESCONOCIDO: si tiene `validate`] | `WeaponData.projectile` |
| `Ability` (+ `AbilityDash`, `AbilityBlink`, `AbilityStomp`, `AbilityShockwave`) | `src/abilities/ability*.gd` | `data/abilities/dash.tres` (id 1, "Embestida", color 1 rojo), `blink.tres` (id 2, "Blink", color 0 amarillo), `stomp.tres` (id 3, "Pisoton", color 2 verde), `shockwave.tres` (id 4, "Onda de choque", color 3 azul) | `id`, `display_name`, `color_id`, `cooldown_ticks`, `attack`, `hit_window_ticks` (+ los de cada habilidad) | `validate()` (ability.gd:121 y redefiniciones) | `AbilityDB.ABILITIES` (`ability_db.gd:11-16`), `AbilityDB.report_problems()` |
| `StickmanConfig` | `src/stickman/stickman_config.gd` | `data/stickman_config.tres` | `masses`, `bone_lengths`, `radii`, `capsule_heights`, `angular_damps`, `frictions`, músculos…, `air_jumps = 1`, `coyote_ticks = 12`, `jump_buffer_ticks = 18`, `max_launch_speed = 2600.0` | [DESCONOCIDO: si tiene `validate`] | `SpawnManager.CONFIG` (`spawn_manager.gd:19`) |
| `SlowMotionData` | `src/fx/slow_motion_data.gd` | `data/slow_motion.tres` | `min_scale = 0.3`, `ramp_in_seconds = 0.08`, `hold_seconds = 0.55`, `ramp_out_seconds = 0.45` | `get_problems()` (:51) | `GameFeel.DATA` (`game_feel.gd:33`, `:61-63`) |
| `LevelDef` | `src/levels/level_def.gd` | 55 en `data/maps/` (boss 4, castle 12, factory 12, halloween 7, laser 8, lava 8, woods 4) | `id`, `theme`, `display_name`, `solids`, `platforms`, `spawns`, `blast_rect`, `pieces`, `weapons` | `validate()` (:188) | `LevelCatalog` (`MAPS_DIR = "res://data/maps"`, `level_catalog.gd:15`) |
| `MechGuardian`, `MechBelt`, `MechBlink`, `MechCrush`, `MechFrost`, `MechKeg`, `MechLink`, `MechPath`, `MechSink`, `MechStack`, `MechSweep`, `MechSwing` | `src/levels/mechanics/` | parámetros de piezas (`LevelDef.make_piece_params`, `level_def.gd:169`) | p. ej. `MechGuardian`: `toughness`, `stun_ms`, `min_strike_damage`, `blast_factor`, `period_ms` | `validate()` en `mech_belt.gd:13`, `mech_blink.gd:21`, `mech_crush.gd:32`, `mech_frost.gd:22`, `mech_guardian.gd:21`… | `HazardAnchor.params` |

Arranque: `ContentDB.report_problems()` (`main.gd:143`) y `AbilityDB.report_problems()` (`ability_authority.gd:118`)
validan los ids que viajan por red; `GameFeel` valida `slow_motion.tres` (`game_feel.gd:61-63`).

### 8.2 Constantes de configuración importantes

| Constante | Valor | Fuente |
|---|---|---|
| `Protocol.VERSION` | 23 | `src/net/protocol.gd:10` |
| `Protocol.DEFAULT_PORT` | 24565 | `protocol.gd:11` |
| `Protocol.MAX_REMOTE_PEERS` / `MAX_PLAYERS` | 3 / 4 | `protocol.gd:13`, `:23` |
| `Protocol.MAX_UNRELIABLE_BYTES` | 1000 | `protocol.gd:19` |
| `NetManager.HELLO_TIMEOUT_MS` / `CONNECT_TIMEOUT_MS` / `KICK_GRACE_MS` | 3000 / 8000 / 1000 | `net_manager.gd:58-74` |
| `RoundFlow.COUNTDOWN_MS` / `LOAD_TIMEOUT_MS` / `DEFAULT_MIN_PLAYERS` | 3000 / 10000 / 2 | `round_flow.gd:38-40` |
| `MatchRules.DEFAULT_STOCKS` / `DEFAULT_TIME_LIMIT_S` | 3 / 300 | `match_rules.gd:14-15` |
| `MatchRules.RESPAWN_DELAY_MS` / `INVINCIBLE_MS` / `END_PAUSE_MS` | 1500 / 2000 / 700 | `match_rules.gd:17-26` |
| `MatchRules.OUTSIDE_FALLBACK_MS` / `SILENCE_FALLBACK_MS` / `KO_CREDIT_WINDOW_MS` | 1000 / 3000 / 5000 | `match_rules.gd:21-24` |
| `CombatAuthority.RESULT_TIMEOUT_MS` / `REACH_MARGIN` | 400 / 250.0 | `combat_authority.gd:115-121` |
| `Knockback.LAUNCH_FACTOR` / `FLINCH_KB` / `HITSTUN_MAX` | 3.9 / 30.0 / 1.2 | `knockback.gd` |
| `RagdollRelay.SEND_INTERVAL_TICKS` | 4 (30 snapshots/s) | `ragdoll_relay.gd:16` |
| `InterpDelay.MIN_DELAY_MS` / `MAX_DELAY_MS` | 100.0 / 300.0 | `interp_delay.gd:18-19` |
| `ArenaLobby.ELIMINATION_PERCENT` / `START_DELAY_MS` | 50.0 / 500 | `arena_lobby.gd:96`, `:98` |
| `WeaponAuthority.MAX_LOOSE` | 3 | `weapon_authority.gd:140` |
| `LoreProgress.WINS_FOR_ENDING` | 10 | `lore_progress.gd:13` |
| `Settings.VERSION` | 1 | `settings.gd:32` |

### 8.3 Persistencia

- **Qué y dónde:** un solo archivo, `user://settings.cfg` (`Settings.DEFAULT_PATH`, `settings.gd:33`), formato
  **ConfigFile**; o el de `--settings-file=<ruta>`; con `--scenario` y sin `--settings-file`, solo en memoria
  (`settings.gd:27-29`, `:144-152`). Con `config/use_custom_user_dir=true` y `custom_user_dir_name="stick-brawl"`
  (`project.godot:17-18`), `user://` es una carpeta propia del juego (en Windows `%APPDATA%\stick-brawl\`, según la
  documentación de Godot [DESCONOCIDO: ruta comprobada en un PC con el exportado]).
- **Otro dato en `user://`:** `user://eosg-cache` (caché del SDK de EOS, `eos_service.gd:269`).
- **No se guardan partidas.** El progreso del lore (`intro_seen`, `wins`, `ending_seen`) va en el mismo archivo.
- **Esquema** (`settings.gd:41-123`, `save()` en `:176-200`):

| Sección | Clave | Tipo | Por defecto | Rango |
|---|---|---|---|---|
| `[meta]` | `version` | int | 1 (`VERSION`) | — |
| `[audio]` | `master_volume`, `sfx_volume`, `music_volume` | int | 80, 100, 70 | 0–100 |
| `[video]` | `fullscreen`, `vsync`, `glow` | bool | false, true, true | — |
| `[game]` | `screen_shake` | int | 100 | 0–100 |
| `[game]` | `show_help` | bool | true | — |
| `[game]` | `weapon_director` | int | 1 (Bayes) | 0–7 (`MAX_WEAPON_DIRECTOR`) |
| `[input]` | `pad_deadzone` | int | 25 | 10–50 (`RANGES`) |
| `[pad_rest]` | `g<8 letras>_<lx\|ly\|rx\|ry>` | int (milésimas) | — | −1000–1000; máx. 64 claves (`MAX_PAD_REST_KEYS`) |
| `[player]` | `name_hex` | String (UTF-8 en hexadecimal) | sin clave = "Jugador 1" | `PlayerNames.MAX_LENGTH` |
| `[progress]` | `intro_seen`, `wins`, `ending_seen` | int | 0 | 0–1 000 000 (`MAX_PROGRESS`) |

- **Control de versión:** `[meta] version` se escribe en cada `save()`; al leer, `_loaded_version` y `_migrate(config,
  from_version)` (hueco vacío en la versión 1: "un archivo sin version o de una version posterior se lee igual, clave
  a clave") (`settings.gd:360-393`).
- **Archivo ausente o corrupto:** `_parse_file` devuelve null si no existe, no se abre, está vacío o pesa más de
  `MAX_FILE_BYTES` (65536); `clean_text` deja solo cabeceras y líneas `clave=número` o `clave=true/false` (ASCII
  imprimible); cada valor pasa por `sanitize` (tipo correcto y recorte al rango; si no, el valor por defecto). "Un
  archivo que falta, ilegible o roto no es un error: lo que no se pueda leer queda con su valor por defecto"
  (`settings.gd:358-418`, `:301-316`). Si `save()` falla: `push_warning` (`settings.gd:197-199`).
- **Cuándo se guarda:** al cerrar la pantalla de opciones si hubo cambios (`Options._save_if_dirty`, `options.gd:320-323`),
  al cerrar la ventana con opciones abiertas (`options.gd:159-163`), al calibrar el mando (`pad_calibration.gd:287`), al
  contar una victoria del lore (`lore_progress.gd:57`) y al marcar vistas la introducción y el final
  (`arena_lobby.gd:453`, `:482`). Son las 5 llamadas a `Settings.save()` de `src/` fuera de `src/debug/`.
- **Credenciales EOS:** `res://data/eos/credentials.cfg` (no versionado; plantilla `data/eos/credentials.example.cfg`),
  incluido en el `.pck` por `include_filter` (`export_presets.cfg`; `eos_service.gd:12-14`, `:36`). Van dentro del juego y
  se pueden extraer (aceptado en ADR-008, `docs/ITCH.md`).

### 8.4 Contenido (ids estables, viajan por red)

- Ataques: `ATTACK_JAB = 1`, `ATTACK_STRONG_PUNCH = 2`, `ATTACK_SWORD = 3`, `ATTACK_SPEAR = 4` (`content_db.gd:17-24`);
  los de habilidad, desde el 20 (`ability_db.gd:7-8`).
- Armas (19): `WEAPON_PISTOL = 1`, `WEAPON_SWORD = 2`, `WEAPON_SPEAR = 3`, `WEAPON_UZI = 4`, `WEAPON_SHOTGUN = 5`,
  `WEAPON_SNIPER = 6`, `WEAPON_REVOLVER = 10` … `WEAPON_BOUNCER = 19`, `WEAPON_ROCKET_LAUNCHER = 20`,
  `WEAPON_GRENADE_LAUNCHER = 21`, `WEAPON_THRUSTER = 22` (`content_db.gd:47-67`).
- Niveles: escena 0 (`LEVEL_TEST`) y 1–5 del tema clásico; mapas de datos ids 10–199 por tema (`LevelCatalog`,
  `LevelTheme`); de prueba 200 y 201 (`level_loader.gd:3-8`, `:27-49`). 55 `LevelDef` + 5 niveles de escena jugables.

---

## 9. Red

### 9.1 Resumen (≈20 líneas, con referencias)

1. **Host autoritativo en estrella**: los clientes solo hablan con el host (peer 1); el host reenvía; `server_relay`
   de Godot apagado (`net_manager.gd:115-118`; `transport.gd:5`; ADR-005 `docs/DECISIONS.md:183`).
2. **Partida local = su propio host**: `OfflineMultiplayerPeer` (id 1), mismo código (`net_manager.gd:10-11`, `:207-208`).
3. **Tres clases de mensaje** (`net_manager.gd:5-7`): peticiones (`Protocol.Request`, cualquier peer → host, fiables),
   eventos (`Protocol.Event`, host → todos, numerados `seq` sin huecos, o a un peer con `seq = 0`), estado (snapshots no
   fiables).
4. **6 RPC con firmas congeladas**, únicos `@rpc` del juego (`net_manager.gd:366-422`; `docs/PROTOCOL.md:1056-1060`).
5. **Valores absolutos, nunca deltas**; % en décimas enteras (`match_state.gd:10-14`; `docs/PROTOCOL.md:1165-1168`).
6. **Saludo de versión**: `HELLO` → `WELCOME` (versión de protocolo, versión del juego, último `seq`); versión distinta →
   `version_mismatch` (`net_manager.gd:558-598`). `Protocol.VERSION = 23` (`protocol.gd:10`).
7. **Admisión**: fuera del lobby el host responde `GOODBYE(MATCH_IN_PROGRESS)`; quien no carga a tiempo,
   `GOODBYE(LOAD_TIMEOUT)` (`net_manager.gd:237-266`; `round_flow.gd:200-209`, `:297-303`).
8. **Caídas**: `SilenceWatch` da por caído a quien lleva 4 s callado (ADR-006) (`net_manager.gd:18-20`, `:624-631`).
9. **Reloj común** `NetManager.now_ms()` (`NetClock`, ping/pong; host = referencia) (`net_manager.gd:230-234`;
   `docs/PROTOCOL.md:1142-1148`).
10. **Snapshots**: 74 B por jugador (11 segmentos × x, y, rot en s16 + marcas), cada 4 ticks (30 Hz), por el canal no
    fiable; el host reenvía los de cada cliente (`ragdoll_relay.gd:1-16`, `:53-83`; `docs/PROTOCOL.md:1122-1140`).
11. **Interpolación**: el títere muestra `now_ms() − retraso` mezclando dos snapshots; retraso adaptativo 100–300 ms
    (`InterpDelay`); con `tp_seq` distinto no interpola (blink) (`puppet_driver.gd:1-8`; `interp_delay.gd:1-19`).
12. **Quién decide los golpes**: detecta el PC del atacante (su `Hitbox`), decide el host (valida y calcula daño y
    lanzamiento con el % que él lleva), aplica el PC que simula a la víctima (escudo incluido), confirma el host
    (`HIT_COMMIT`) (`combat_authority.gd:1-44`; `docs/PROTOCOL.md:170`, `:1165-1170`).
13. **KO**: lo avisa quien simula al jugador (petición `KO`), lo decide el host (`MatchReferee`), con respaldo propio si
    no llega aviso (`match_referee.gd:6-31`).
14. **Fases**: solo `RoundFlow` en el host (`round_flow.gd:3-6`).
15. **Transportes**: `Transport` (abstracto) → `EnetTransport` (IP/LAN, UDP 24565) y `EosTransport` (EOS P2P con relay
    de Epic, socket `SSBGAME`); `NetManager.use_transport(t)` elige el de la siguiente sesión (`transport.gd:1-5`;
    `net_manager.gd:181-187`; `docs/PROTOCOL.md:1526-1544`; ADR-008).
16. **Sala por internet**: `EosRoom` crea un lobby de EOS con código `SSB-` + 6 caracteres; quien se une busca el id y se
    conecta al dueño; no viaja ninguna IP (`eos_room.gd:20-37`; `docs/PROTOCOL.md:1534-1541`).
17. **LAN sin IP**: `LanDiscovery`, balizas UDP en el puerto de juego + 1 (24566) y preguntas en + 2 (24567), fuera de
    `NetManager` (`lan_discovery.gd:1-30`, `:38-40`).
18. **Simulador de mala red** `--net-sim=<lag_ms>,<jitter_ms>,<perdida_%>` (`net_manager.gd:8-9`, `:485-493`).
19. **Pruebas de red** automáticas con ENet en 127.0.0.1 (`tools/run_net_pair.ps1`; `docs/PROTOCOL.md:1542-1544`).
20. **Discrepancia**: la primera línea de `docs/PROTOCOL.md` dice "`Protocol.VERSION = 7`" y la sección EOS "sigue en 20";
    el código dice 23 (`protocol.gd:10`). Manda el código.

### 9.2 Los 6 RPC (`net_manager.gd:371-422`)

| RPC | Anotación | Canal | Sentido | Lo atiende |
|---|---|---|---|---|
| `_rx_request(kind: int, data: PackedByteArray)` | `@rpc("any_peer", "call_local", "reliable", 0)` | 0 | peer → host | `_handle_request` → `request_received` |
| `_rx_event(seq: int, kind: int, data: PackedByteArray)` | `@rpc("authority", "call_local", "reliable", 0)` | 0 | host → peer | `_handle_event` → `event_received` |
| `_rx_state_up(data: PackedByteArray)` | `@rpc("any_peer", "call_remote", "unreliable_ordered", 1)` | 1 | cliente → host | `_handle_state_up` → `state_received` |
| `_rx_state_down(data: PackedByteArray)` | `@rpc("authority", "call_remote", "unreliable_ordered", 1)` | 1 | host → cliente | `_handle_state_down` → `state_received` |
| `_rx_ping(sent_local_ms: int)` | `@rpc("any_peer", "call_remote", "unreliable", 2)` | 2 | cliente → host | `_handle_ping` |
| `_rx_pong(sent_local_ms: int, host_ms: int)` | `@rpc("authority", "call_remote", "unreliable", 2)` | 2 | host → cliente | `_handle_pong` → `clock.on_pong` |

### 9.3 Tipos de mensaje (`src/net/protocol.gd:75-290`)

- `Request`: `HELLO = 1`, `ADD_PLAYER = 2`, `REMOVE_PLAYER = 3`, `RESPAWN = 4`, `LEVEL_LOADED = 5`, `SET_COLOR = 6`,
  `SET_READY = 7`, `HIT = 8`, `HIT_RESULT = 9`, `LOBBY_OPTIONS = 40`, `KO = 70`, `SET_NAME = 71`, `WEAPON_PICKUP = 80`,
  `WEAPON_THROW = 81`, `WEAPON_FIRE = 82`, `WEAPON_LAUNCH = 87`, `ABILITY = 90`, `TRAP_HIT = 120`, `TRAP_STRIKE = 121`,
  `BOX_STRIKE = 150`, `PROP_STRIKE = 151` [DESCONOCIDO: si hay más valores entre las líneas 116–142 que no se listaron].
- `Event`: `WELCOME = 1`, `REGISTRY = 2`, `DENIED = 3`, `SPAWN_PLAYER = 4`, `DESPAWN_PLAYER = 5`, `MATCH_PHASE = 6`,
  `GOODBYE = 7`, `HIT = 8`, `HIT_COMMIT = 9`, `PLAYER_PERCENT = 10`, `LOBBY_OPTIONS = 40`, `KO = 70`, `MATCH_STOCKS = 71`,
  `INVINCIBLE = 72`, `CROWN = 73`, `WEAPON_SPAWN = 80` … `WEAPON_SHOT = 86`, `PROJECTILE_FIRED = 87`, `PROJECTILE_BOUNCE =
  88`, `PROJECTILE_END = 89`, `ABILITY = 90`, `ABILITY_DENIED = 91`, `PROJECTILE_STUCK = 92`, `LOBBY_KO = 100`,
  `TRAP_STATE = 120`, `MECH_STATE = 140`, `BOX_REST = 150`, `BOX_GONE = 151`, `PROP_STATE = 152`.
- `HitSource { ATTACK, THROWN_WEAPON, SHOT, REFLECTED_SHOT, EXPLOSION }`; `KoCause { REPORTED, HOST_OUTSIDE,
  HOST_SILENCE }`; `HitResult { HIT = 1, PARRIED = 2, REFLECTED = 3, VOID = 4 }`; `Goodbye { MATCH_IN_PROGRESS = 1,
  LOAD_TIMEOUT = 2 }`.

---

## 10. Patrones de diseño con evidencia de código

### 10.1 Máquina de estados (ciclo de la partida)

`src/game/round_flow.gd:82-101`:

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
```

Otros: `AttackController._phase_at` (`attack_controller.gd:382-389`), `ShieldController.update`
(`shield_controller.gd:42-62`), `MatchMenu._show_view` (`match_menu.gd:252-256`).
Problema: un solo lugar decide las fases y todos aplican el mismo anuncio. Alternativa: cada pantalla decidiendo por su
cuenta. Coste: hay que anunciar el estado entero en cada cambio (`MATCH_PHASE`).

### 10.2 Autoload como singleton

`project.godot:21-27` y `src/autoload/match_state.gd:112-121`:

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

Problema: estado global de sesión y partida que sobrevive al cambio de nivel y lo leen HUD, reglas y red. Alternativa
usada a propósito para ajustes: clase con estado estático (`Settings`, "no un autoload", `settings.gd:3-5`).

### 10.3 Observador con señales

Emisor `src/autoload/match_state.gd:50-57` y receptor `src/ui/hud.gd:206-213`:

```gdscript
## Cambio el % de dano de un jugador (valor absoluto).
signal percent_changed(player_id: int, percent: float)
## Cambiaron las vidas de un jugador (valor absoluto).
signal stocks_changed(player_id: int, stocks: int)
## Llego el estado entero de vidas y reloj (MATCH_STOCKS): quien juega, limite de tiempo, reloj.
signal rules_changed
```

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

El HUD "No tiene logica de juego: todo lo que muestra sale de MatchState y de PlayerRegistry" (`hud.gd:10-11`). 46
conexiones en §5.

### 10.4 Composición de escenas y nodos

`src/game/main.tscn:14-54` (§2.2) y composición por código en `src/stickman/stickman.gd:185-215`:

```gdscript
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> Stickman:
	var stickman: Stickman = Stickman.new()
	stickman.player_id = p_player_id
	stickman.position = hip_position
	stickman._config = config
	stickman._total_mass = config.get_total_mass()
	stickman.segments = StickmanBuilder.build_segments(stickman, config, p_player_id)
	stickman.joints = StickmanBuilder.build_joints(stickman, config, stickman.segments)
```

Matiz para la guía ("cada escena es reutilizable y se instancia dentro de otras"): las escenas reutilizables son los
niveles (`level_*.tscn`, instanciados por `LevelLoader` dentro de `World/LevelSlot`); el resto de piezas (stickman,
títere, hitbox, HUD, menús) se componen por código con fábricas `static func create(...)` en vez de `.tscn`.

### 10.5 Estrategia: proveedores de entrada

`src/input/input_provider.gd:1-23` (interfaz) y `src/input/input_router.gd:109-120`:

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

`Stickman` solo lee `PlayerInput` (`player_input.gd:3-4`); `ScriptInputProvider` sustituye al jugador en las pruebas.
Mismo patrón con `Transport` → `EnetTransport` / `EosTransport` (`transport.gd:1-5`).

### 10.6 Método plantilla: habilidades y trampas

`src/abilities/ability.gd:72-95` define `prepare`, `start`, `tick`, `finish`, `blocks_actions`; `AbilityBlink` redefine
(`src/abilities/ability_blink.gd:62-68`):

```gdscript
func start(ctx: AbilityController) -> void:
	ctx.stickman.teleport(ctx.use_vector)
	ctx.shift_velocity(ctx.use_velocity * (velocity_keep - 1.0))


func blocks_actions() -> bool:
	return false
```

`AbilityController.physics_update` llama siempre a la misma secuencia (`ability_controller.gd:92-107`). Igual en la
jerarquía `Trap` → `MechProp` → `MechBoss` → `BossJester` (`mech_boss.gd:139-163`: "Lo que define cada guardian").

### 10.7 Datos como Resource (data-driven)

`src/combat/attack_data.gd:36-62` y `data/attacks/jab.tres`:

```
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

Con `validate() -> PackedStringArray` al arrancar (`ContentDB.report_problems()`, `main.gd:143`). 114 `.tres` en `data/`
(§8.1).

### 10.8 Funciones puras

`src/combat/knockback.gd:45-55`:

```gdscript
static func compute(
	percent_after: float,
	damage: float,
	weight: float,
	growth: float,
	base: float,
) -> float:
	var scaled: float = percent_after / 10.0 + percent_after * damage / 20.0
	scaled *= 200.0 / (weight + 100.0)
	scaled = scaled * 1.4 + 18.0
	return scaled * growth / 100.0 + base
```

También `MatchRules` (`match_rules.gd:32-137`) y las trampas y jefes, "FUNCION PURA de `elapsed_ms`" (`trap.gd:11-14`):
host y clientes calculan lo mismo sin enviar estado.

### 10.9 Comando / RPC (peticiones como mensajes)

`src/autoload/net_manager.gd:311-326`:

```gdscript
func send_request(kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if mode == Mode.CONNECTING and kind != Protocol.Request.HELLO:
		return
	_rx_request.rpc_id(HOST_PEER_ID, kind, data)


## (Host) Difunde un evento numerado a todos, incluido el propio host.
func broadcast_event(kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if not is_host():
		push_error("NetManager: solo el host difunde eventos")
		return
	_last_event_seq += 1
	for peer_id: int in _accepted_peers:
		if _can_send_to(peer_id):
			_rx_event.rpc_id(peer_id, _last_event_seq, kind, data)
	_handle_event(_last_event_seq, kind, data)
```

Cada intención del jugador es un comando serializado (`Protocol.encode_*`) que el host valida y descarta con motivo
(`CombatAuthority.Discard`, `MatchReferee.Discard`, `AbilityAuthority.Denial`).

### 10.10 Fábrica estática (`static func create`)

`Hitbox.create` (`hitbox.gd:40-56`), `Stickman.create`, `SfxPlayer.create`, `MusicPlayer.create`, `FxRig.create`,
`AbilityAuthority.create`, `TrapAuthority.create` (§2.3).

---

## 11. Flujos reales para diagramas de secuencia

### 11.a Golpe fuerte que conecta (red: atacante en PC A, víctima en PC B, host H; en local los tres son el mismo proceso)

1. **PC A** `InputRouter._physics_process` → `poll_tick(tick)` → `KeyboardInputProvider.poll(into, tick)` →
   `PlayerInput.set_held(&"attack", …)` (clic izquierdo mantenido) (`input_router.gd:87-88`, `:208-228`;
   `keyboard_input_provider.gd:114-124`).
2. `Stickman._physics_process` → `_update_attack(stunned, standing_still)` → `AttackController.update(input, blocked)`:
   al soltar con `_held_ticks >= 36`, `_start(_pick(_held_ticks))` = golpe fuerte (`attack_seq + 1`, fase `STARTUP`)
   (`stickman.gd:286`, `:453-474`; `attack_controller.gd:104-125`, `:358-373`).
3. `Stickman`: `_hitbox.arm(attack, attack_seq)` y `_apply_lunge(attack)`; en fase `ACTIVE`, `_hitbox.place(...)` y
   `_hitbox.set_active(true)` (`monitoring`) (`stickman.gd:462-469`).
4. Física (Rapier): `Hitbox.area_entered(area)` → `Hitbox._on_area_entered` → `victim_hit.emit(hurtbox)` (una vez por
   víctima) → `Stickman._on_victim_hit(hurtbox)` → `hit_proposed.emit(proposal: HitProposal)` (`hitbox.gd:116-126`;
   `stickman.gd:865-875`).
5. `CombatAuthority._on_hit_proposed` → `hit_proposed.emit` (→ `HitFeel._on_hit_proposed`: chispa y sonido predichos) y
   `_outbox.append`; en su `_physics_process`, `_send_proposals()` → `NetManager.send_request(Protocol.Request.HIT,
   Protocol.encode_hit_request(request))` → `_rx_request.rpc_id(1, …)` (`combat_authority.gd:440-464`).
6. **Host** `NetManager._rx_request` → `_handle_request` → `request_received.emit(sender, kind, data)` →
   `CombatAuthority._on_request` → `_host_handle_hit` → `_find_discard_reason(sender, request, now_ms)` (15 motivos:
   fase, dueño, vida, ledger, cooldown, invencible, distancia…) → `_ledger.record(...)` (`net_manager.gd:371-437`;
   `combat_authority.gd:467-497`, `:527-586`).
7. Host `_build_hit(request, attack)` → `_build_hit_from(spec, request)` → `_fill_launch`: `Knockback.compute(...)` y
   `Knockback.resolve(...)` con el % de la víctima (+ golpes pendientes) → `_host_broadcast_hit(hit, now_ms)` →
   `NetManager.broadcast_event(Protocol.Event.HIT, …)` (`combat_authority.gd:594-674`, `:518-524`).
8. Todos: `NetManager._rx_event` → `_handle_event` → `event_received` → `CombatAuthority._on_event` (`HIT`) →
   `hit_confirmed.emit(hit)` (→ `HitFeel._on_hit_confirmed`: chispas, `SfxPlayer.play(...)`, pausa `hold_for`, sacudida
   `CameraRig.add_trauma`; → `DecisionTracker.on_hit`) (`combat_authority.gd:743-757`; `hit_feel.gd:264-291`,
   `:294-321`, `:353`, `:410`).
9. **PC B** (dueño de la víctima): `_resolve_own_hits()` → `_decide(hit)` (`is_shield_blocking` → `PARRIED`/`REFLECTED`;
   si no, `HIT`) → `_apply(own)` → `_launch(victim, hit)` → `Stickman.apply_knockback(hit.velocity, hitstun_seconds,
   hit.hit_position)` → `knocked_back.emit(launch)`; `hit_applied.emit(hit)`; responde
   `NetManager.send_request(Protocol.Request.HIT_RESULT, …)` (`combat_authority.gd:784-831`, `:833-849`, `:876-894`;
   `stickman.gd:321-346`).
10. **Host** `_host_handle_answer` (o `host_commit_expired` a los 400 ms) → `_host_commit(hit_id, result, now_ms)` →
    `host_hit_closed.emit(hit, result)` → `NetManager.broadcast_event(Protocol.Event.HIT_COMMIT, …)` con el % ABSOLUTO
    (`combat_authority.gd:676-738`).
11. Todos: `MatchState._on_event` (`HIT_COMMIT` con `HIT`) → `_set_percent_tenths` → `percent_changed.emit(player_id,
    percent)` → `Hud._on_percent_changed` → `_refresh_player` + `PanelView.start_pop()`; `CombatAuthority.hit_committed`
    → `MatchReferee._on_hit_committed` (apunta crédito de KO) (`match_state.gd:219-223`, `:253-257`; `hud.gd:408-413`;
    `match_referee.gd:318-327`).
12. Sonido de golpe: lo pide `HitFeel._play_contact` → `SfxPlayer.play(sound, at.x)` (el sonido por `knocked_back` está
    apagado: `hit_feel.gd:128-130`).

### 11.b KO, pérdida de vida, reaparición y fin de partida

1. **PC dueño** `MatchReferee._physics_process` → `_report_own_kos()`: el centro del stickman sale de
   `get_blast_rect()` → `NetManager.send_request(Protocol.Request.KO, Protocol.encode_ko_report(player_id, life_id,
   center))` (una vez por vida) (`match_referee.gd:160-164`, `:201-222`).
2. **Host** `request_received` → `MatchReferee._on_request` → `_find_discard_reason` (`MALFORMED`, `PHASE`, `DECIDED`,
   `NOT_OWNER`, `GONE`, `LIFE`) → `_host_ko(victim_id, position, Protocol.KoCause.REPORTED, now_ms)`
   (`match_referee.gd:259-286`). Respaldo sin aviso: `_host_check_fallbacks` (`HOST_OUTSIDE` 1 s, `HOST_SILENCE` 3 s)
   (`:399-431`).
3. `_host_ko`: `ko.stocks_left = MatchRules.stocks_after_ko(...)`, `ko.attacker_id = _get_credit(...)` →
   `MatchState.host_announce_ko(ko)` (evento `KO`) → `_spawner.host_despawn_player(victim_id)` (evento
   `DESPAWN_PLAYER`) → si quedan vidas, `_respawn_at_ms[victim_id] = now_ms + RESPAWN_DELAY_MS` → `ko_decided.emit(ko)`
   (`match_referee.gd:291-306`).
4. Todos: `MatchState._apply_ko(ko)` → `_set_stocks` → `stocks_changed.emit` (→ `Hud._on_stocks_changed`) y
   `player_ko.emit(ko)` (→ `MatchReferee._on_player_ko` → `FxRig.burst(FxParticles.KIND_KO, …)`; → `GameFeel._on_player_ko`
   → cámara lenta si `SlowMotionData.decides_match(...)`; → `DecisionTracker._on_player_ko`) (`match_state.gd:239-242`,
   `:462-475`; `match_referee.gd:227-238`; `game_feel.gd:112-118`).
5. Todos: `SpawnManager._on_event(DESPAWN_PLAYER)` → `_remove(player_id)` → `player_despawned.emit` →
   `SfxPlayer._on_player_despawned` → `play(SfxLibrary.KO, last_x)` (`spawn_manager.gd:162-207`; `sfx_player.gd:497-501`).
6. **Host** `MatchReferee.host_step` → `_host_respawn_due(now_ms)` → `MatchRules.pick_farthest_spawn(...)` →
   `_spawner.host_spawn_player(player_id, points[index])` (evento `SPAWN_PLAYER`) →
   `CombatAuthority.host_set_invincible_until(player_id, now + INVINCIBLE_MS)` →
   `MatchState.host_announce_invincible(...)` (evento `INVINCIBLE`) (`match_referee.gd:435-461`).
7. Todos: `SpawnManager._create(...)` → `Stickman.create(...)`/`StickmanPuppet.create(...)` → `player_spawned.emit`
   (→ `MatchReferee._on_player_spawned` → `InvincibleBlink.attach`, `Crown.apply_to`); `MatchState` pone el % a 0
   (`SPAWN_PLAYER`) (`spawn_manager.gd:173-195`; `match_referee.gd:241-248`; `match_state.gd:228-234`).
8. Sin vidas: el jugador queda `is_eliminated` y no reaparece. **Host** `host_step`: con
   `MatchRules.is_decided(_started_players, alive.size())` → `_decided = true`, `_winner =
   MatchRules.get_last_standing(...)`, reloj parado (`_host_announce_state`), `round_decided.emit(_winner, false)`; tras
   `END_PAUSE_MS` → `_host_end_round()` → `RoundFlow.host_end_round(_winner)` → `MatchState.host_announce(ROUND_END, …)`
   (`match_referee.gd:348-394`; `round_flow.gd:147-159`).
9. **Host** `RoundFlow._physics_process`: a los `round_end_ms` y con `round_number >= rounds_per_match` →
   `_announce_match_end` (`MATCH_END` con ganador) → `ResultsOverlay._on_changed` (banda del ganador) y
   `MatchReferee._on_phase_changed` (corona al ganador) → a los `match_end_ms`, `_enter_lobby()` (`LOBBY`,
   `host_clear_ready`) (`round_flow.gd:93-101`, `:241-255`; `match_referee.gd:516-524`; `results_overlay.gd:100-101`).

### 11.c Uso de una habilidad especial (Blink, amarillo)

1. `Stickman._physics_process` → `ability.physics_update(stunned)` (`AbilityController`) → `_is_pressed()`
   (`input.just_pressed(&"ability")`, tecla Q / botón Y) → `_try_use()` (`stickman.gd:263-264`;
   `ability_controller.gd:92-107`, `:284-316`).
2. Guardas: `_is_gate_open()` → `gate.call()` = `AbilityAuthority.can_use_now()` (habilidades encendidas y `PLAYING`);
   `AbilityLedger.get_remaining_ms(...) == 0` (cooldown 720 ticks = 6 s) (`ability_controller.gd:288-297`, `:319-323`;
   `ability_authority.gd:144-145`; `data/abilities/blink.tres`).
3. `AbilityBlink.prepare(ctx)` → `get_body_box(...)`, `ctx.get_blast_rect()`, `find_offset(box, ctx.get_aim(),
   distance, search_step, fits)` con `ctx.is_space_free(candidate)` (→ `AbilityAuthority.is_space_free` →
   `intersect_shape` con máscara `WORLD_SOLID`); si el hueco < `min_distance`, no hay uso (`ability_blink.gd:44-59`;
   `ability_authority.gd:483-489`).
4. `ability.start(self)` → `AbilityBlink.start(ctx)` → `Stickman.teleport(ctx.use_vector)` (los 11 cuerpos con
   `PhysicsServer2D.body_set_state(..., BODY_STATE_TRANSFORM, ...)`, `teleport_seq + 1`) → `ctx.shift_velocity(...)`
   (`ability_blink.gd:62-64`; `stickman.gd:1398-1413`).
5. `_send(Ability.Stage.START, use_origin, use_vector, now_ms)` → `used.emit(message)` (→
   `AbilityAuthority._on_controller_used` → `ability_predicted.emit` → `AbilityFx._on_predicted`: efecto inmediato) →
   `sender.call(message)` = `AbilityAuthority._send_use` → `NetManager.send_request(Protocol.Request.ABILITY, …)`
   (`ability_controller.gd:333-347`; `ability_authority.gd:462`, `:471-477`; `ability_fx.gd:205-210`).
6. **Host** `AbilityAuthority._on_request` → `_find_denial(sender, use, now_ms)` → si vale, `_host_ledger.record(accepted)`
   → `NetManager.broadcast_event(Protocol.Event.ABILITY, …)`; si no, `_send_denial` → `send_event_to(sender,
   Protocol.Event.ABILITY_DENIED, …)` (`ability_authority.gd:313-397`).
7. Todos: `AbilityAuthority._on_event` → `_apply_use(use)` → `controller.on_accepted(use_seq, time_ms)` (dueño) →
   `ability_used.emit(use)` → `AbilityFx._on_used` (los demás ven el efecto; en el dueño se descarta por repetido)
   (`ability_authority.gd:400-424`; `ability_fx.gd:213-225`).
8. Los demás PCs ven el salto por el snapshot: `RagdollRelay` envía `teleport_seq` como `tp_seq` y el títere no interpola
   entre `tp_seq` distintos (`stickman.gd:1416-1425`; `docs/PROTOCOL.md:1129`, `:1157`).
   (Para "dash" el flujo es el mismo con `AbilityDash.prepare/start/tick/finish`, `ability_dash.gd:37-72`, y su golpe
   pasa por la cadena de 11.a con `Discard.ABILITY_UNUSED` si no hay uso aceptado.)

### 11.d Cambio y guardado de una opción (persistencia)

1. Arranque: `Main._ready()` → `Settings.boot()` → `reread()` → `_read_file(_path)` → `_parse_file` → `clean_text` →
   `ConfigFile.parse` → `sanitize` por clave → `apply_all()` (`apply_audio`, `apply_window`) →
   `events.changed.emit(&"")` (→ `Main._on_setting_changed`, `FxRig._on_setting_changed`) (`main.gd:117`;
   `settings.gd:144-173`, `:318-322`, `:360-418`).
2. El jugador abre Opciones: Esc/Start → `MatchMenu.open()` → "Opciones" → `_on_options()` → `_show_view(View.OPTIONS)`
   + `Options.open()` (`match_menu.gd:328-330`; `options.gd:166-172`).
3. Flecha derecha sobre "Volumen de musica": `Options._on_row_input(event, index)` → `event.is_action_pressed(&"ui_right",
   true)` → `_step(index, 1)` → `Settings.set_value(&"music_volume", before + 5)` (`options.gd:348-372`, `:296-310`).
4. `Settings.set_value`: `clampi` al rango → `apply_audio()` (`AudioServer.set_bus_volume_db(bus, volume_to_db(percent))`
   del bus `Music`) → `events.changed.emit(key)` (`settings.gd:226-237`, `:324-332`).
5. `Options._step`: `_dirty = true`, `_rows[index].show_value()`, `value_changed.emit(key)` (→
   `SfxPlayer._on_option_changed`) (`options.gd:306-310`; `sfx_player.gd:568`).
6. Esc/B: `Options._unhandled_input` (`ui_cancel`) → `_leave()` → `dismiss()` → `_save_if_dirty()` → `Settings.save()`
   → `ConfigFile.set_value(...)` por sección → `config.save("user://settings.cfg")` → `closed.emit()` (→
   `MatchMenu._on_options_closed` → `_show_view(View.LIST)`) (`options.gd:153-157`, `:176-185`, `:313-323`;
   `settings.gd:176-200`; `match_menu.gd:333-337`).
7. Próximo arranque: paso 1 lee el valor guardado.

---

## 12. C4: contexto (nivel 1), contenedores (nivel 2) y pistas para componentes (nivel 3)

### 12.1 Nivel 1 — contexto

| Elemento | Tipo | Relación con el sistema | Fuente |
|---|---|---|---|
| Jugador local (1–4 por PC: KB1, KB2, mandos) | Persona | Juega en el mismo PC | `input_router.gd:11-13` |
| Jugador remoto | Persona | Juega desde otro PC con el juego | `docs/PROTOCOL.md` |
| **Super Stick Brawl** (ejecutable de Windows) | Sistema | — | `project.godot:13` |
| Otro PC con Super Stick Brawl | Sistema externo | ENet UDP 24565 por IP/LAN; balizas LAN UDP 24566/24567 | `protocol.gd:11`; `lan_discovery.gd:14-15`, `:38-40` |
| Epic Online Services (EOS) | Sistema externo | Login anónimo con Device ID (Connect), salas ("lobbies") y P2P con relay de Epic | `eos_service.gd:1-17`; `docs/PROTOCOL.md:1526-1541`; ADR-008 |
| itch.io | Sistema externo | Distribución gratuita; builds subidas con butler (`tools/publish_itch.ps1`), canal `windows` | ADR-009 `docs/DECISIONS.md:291-306`; `docs/ITCH.md` [PENDIENTE: URL pública y si la página ya es pública] |

### 12.2 Nivel 2 — contenedores

| Contenedor | Tecnología | Qué hace / qué guarda | Fuente |
|---|---|---|---|
| `super-stick-brawl.exe` | Godot 4.7.2 (plantilla de exportación release, Windows x86_64, D3D12) | Ejecuta el juego; carga el `.pck` y las GDExtension | `export_presets.cfg` (`export_path=".out/build/super-stick-brawl.exe"`, `binary_format/architecture="x86_64"`, `application/export_d3d12=2`); `VERSIONS.md` |
| `super-stick-brawl.pck` | Paquete de recursos de Godot (`embed_pck=false`, `encrypt_pck=false`, `script_export_mode=2`) | Escenas, scripts, `data/*.tres`, los `.gdextension`, `data/eos/credentials.cfg`; excluye `tests/`, `addons/gut/`, `tools/`, `docs/`, `.out/`, `*.md`, `*.cmd` | `export_presets.cfg` (`include_filter`, `exclude_filter`); `tools/export.ps1:59`, `:82-90` |
| `libgodot_rapier.windows.x86_64-pc-windows-msvc.dll` | GDExtension Rapier 2D 0.36.0 | Motor de físicas 2D (`2d/physics_engine="Rapier2D"`) | `addons/godot-rapier2d/godot-rapier2d.gdextension`; `project.godot:159`; `tools/export.ps1:61` |
| `libeosg.windows.template_release.x86_64.dll` | GDExtension EOSG 2.3.1 | Puente Godot ↔ EOS SDK | `addons/epic-online-services-godot/eosg.gdextension` (`windows.release.x86_64`) |
| `EOSSDK-Win64-Shipping.dll`, `x64/xaudio2_9redist.dll` | EOS SDK 1.19.1.2 y su dependencia | SDK de Epic | `eosg.gdextension` `[dependencies]`; `VERSIONS.md` |
| DLL de D3D12 (si el export las pone) | Agility SDK de D3D12 | Render | `export_presets.cfg` (`application/d3d12_agility_sdk_multiarch=true`); `tools/export.ps1:2`, `:100-110` [DESCONOCIDO: nombres exactos de esas DLL; no hay build en `.out/build/`] |
| `user://` (carpeta `stick-brawl`) | Sistema de archivos local | `settings.cfg` (ConfigFile: ajustes, reposo de mandos, nombre, progreso del lore); `eosg-cache/` (caché EOS) | `project.godot:17-18`; `settings.gd:33`; `eos_service.gd:269` |
| Zip de distribución | `super-stick-brawl-win64.zip` | exe + pck + todas las DLL de la carpeta + licencias | `tools/export.ps1:1-2`, `:100-117` |

Comunicaciones entre contenedores y sistemas: exe ↔ otro PC por ENet/UDP (`EnetTransport`) o por EOS P2P
(`EosTransport`, socket `SSBGAME`); exe → EOS por el SDK (login, lobby); exe → `user://` por `ConfigFile`
(`Settings.save`/`_read_file`).

### 12.3 Pistas para el nivel 3 (componentes del ejecutable)

Autoloads (`NetManager`, `PlayerRegistry`, `MatchState`, `GameFeel`, `DebugHarness`); servicios estáticos (`Settings`,
`ContentDB`, `AbilityDB`, `LevelCatalog`, `CmdArgs`, `MatchRules`, `Protocol`); en `Main`: entrada (`InputRouter`,
`DeviceJoin`), mundo (`LevelLoader`, `SpawnManager`), reglas (`RoundFlow`, `MatchReferee`, `LobbyOptions`), autoridades
(`CombatAuthority`, `WeaponAuthority`, `AbilityAuthority`, `TrapAuthority`), red (`RagdollRelay`, transportes),
presentación (`CameraRig`, `FxRig`, `HitFeel`, `SfxPlayer`, `MusicPlayer`, `UI/*`), vestíbulo (`ArenaLobby` con
`LanDiscovery`, `EosRoom`, `LoreProgress`), análisis (`DecisionTracker`, `AnalysisPanel`). Dependencias: §5 y §11.

---

## 13. Discrepancias y avisos encontrados

- `docs/PROTOCOL.md:3` dice `Protocol.VERSION = 7` y `docs/PROTOCOL.md:1526` "sigue en 20"; el código tiene 23
  (`protocol.gd:10`). ADR-009 menciona "`Protocol.VERSION` (20)" (`docs/DECISIONS.md:305-306`).
- `docs/PROTOCOL.md:1056-1070` muestra constantes antiguas (`PROTOCOL_VERSION := 1`, `CUSTOM_CHANNELS`,
  `INTERP_DELAY_MS`) que el propio documento declara obsoletas (`docs/PROTOCOL.md:79-81`, ADR-005).
- `GameFeel._ready` habla de "arbol en pausa (menu de la partida en local)" (`game_feel.gd:59`), pero hoy no hay pausa
  (`match_menu.gd:4-6`). Se resolverá con P1.
- En el juego exportado el menú que se ve es `LobbyMenu` (sala); `MainMenu` solo con `--classic-menu` (§2.6). Afecta a
  dónde poner "Créditos" (P2).
- Capas `projectile` (8) y `hazard` (12) tienen nombre pero ningún nodo las usa (§7).
- `src/debug/` (escenarios) no está en el `exclude_filter` del export (§1).
- Recuento de mapas: el repo tiene 55 `LevelDef` en `data/maps/` + 5 niveles de escena del tema clásico (`level_01`…`05`)
  + `level_test` + 2 de prueba; el contexto de la tarea habla de "56 mapas" [DESCONOCIDO: de dónde sale 56].

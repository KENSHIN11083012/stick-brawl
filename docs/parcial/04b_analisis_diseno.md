## 4.4 Escenas, señales, entradas y colisiones

### 4.4.1 Escenas y árbol de nodos

El proyecto tiene 9 escenas `.tscn` (@tab:d6-escenas). Solo una la abre el motor: `src/game/main.tscn`. Las demás son
los niveles del tema clásico y dos niveles de prueba, que `LevelLoader` instancia dentro de la escena principal. El
resto de nodos (jugadores, menús, HUD, trampas, efectos) se crea por código. Es una composición de nodos (Godot
Engine, s. f.-h): `Main` arma su árbol con los nodos de `main.tscn` y con los que crea en `_ready` y en `_begin`.

Tabla: Escenas del proyecto {#tab:d6-escenas}

| Escena | Raíz (tipo, script) | Quién la instancia |
|---|---|---|
| `src/game/main.tscn` | `Main` (`Node`, `src/game/main.gd`) | El motor (`run/main_scene` en `project.godot:15`) |
| `src/levels/level_test.tscn` | `Level` (`Node2D`, `src/levels/level.gd`) | `LevelLoader.LEVELS[0]` (`LEVEL_TEST`) |
| `src/levels/level_01.tscn` a `level_05.tscn` | `Level` (`Node2D`, `level.gd`) | `LevelLoader.LEVELS[1]` a `LEVELS[5]` (tema `Clasico`) |
| `src/levels/level_mech.tscn` | `Level` | `LevelLoader.TEST_LEVELS` (nivel 200, solo pruebas) |
| `src/levels/level_mech2.tscn` | `Level` | `LevelLoader.TEST_LEVELS` (nivel 201, solo pruebas) |

Nota. Ninguna escena tiene conexiones de señales hechas en el editor: todas las conexiones del juego se hacen por
código (4.4.3). Fuente: `src/levels/level_loader.gd:27-49`.

Los 55 mapas de datos (`LevelDef` en `data/maps/`) no son escenas: `LevelBuilder.build(def)` construye un nodo `Level`
con el mismo contrato que las escenas clásicas: sólidos en la capa `world_solid`, plataformas atravesables en
`world_oneway`, cuatro `SpawnPoint` y anclas `HazardAnchor` para las trampas (`src/levels/level_builder.gd:1-19`).

La @fig:d6-escenas muestra qué abre el motor, qué instancia `LevelLoader` y cómo se cambia de nivel sin
`change_scene_to_*` ni `reload_current_scene`, que el proyecto prohíbe. Al entrar en la fase `LOADING`,
`LevelLoader._on_phase_changed` llama a `load_level(MatchState.level_id)`, que libera el nivel anterior
(`unload_level`), crea el nuevo (`make_level`), lo cuelga de `World/LevelSlot`, emite `level_loaded` y avisa al
anfitrión con la petición `LEVEL_LOADED`. Al volver a `LOBBY` se descarga. Las pantallas tampoco son escenas:
`Main._update_view` muestra u oculta los nodos de `Main/UI` según la fase y la sesión.

![Diagrama de escenas y cambio de nivel sin cambiar de escena](../diagramas/escenas.png){#fig:d6-escenas}

Nota. Elaboración propia. Fuente: `docs/diagramas/escenas.puml` (DIAG-18).

La @fig:d6-arbol-main es el árbol de `Main`: los 14 nodos de `main.tscn` (`InputRouter`, `DeviceJoin`, `World` con
`LevelSlot`, `Players`, `Entities` y `Fx`, `SpawnManager`, `LevelLoader`, `RoundFlow`, `CombatAuthority`,
`RagdollRelay`, `WeaponAuthority`, `CameraRig` y `UI`) y los que se crean por código, con quién los crea. `InputRouter`
va el primero a propósito, para leer la entrada antes que los stickmen (`src/input/input_router.gd:7-8`).

![Árbol de nodos de Main](../diagramas/arbol_main.png){#fig:d6-arbol-main}

Nota. Elaboración propia. Fuente: `docs/diagramas/arbol_main.puml` (DIAG-19).

La @fig:d6-arbol-stickman es el árbol de un jugador, que no tiene escena: lo arma `Stickman.create` con 11 `Segment`
(`RigidBody2D`), 10 `PinJoint2D`, la vista `View`, un `Hitbox` con dos cápsulas (`Shape`, a la altura del pecho, y
`LowShape`, a la altura de los tobillos, que solo se enciende con un golpe casi horizontal para alcanzar a un rival
tumbado), once `Hurtbox` (uno por segmento, colgado de su cuerpo: cabeza, pecho, cadera, brazos y piernas) y el
`ShieldView`. Su nombre es `P<player_id>_L<life_id>` y cuelga de `Main/World/Players`. El jugador de otro PC es un
`StickmanPuppet` sin cuerpos físicos, movido por los snapshots de la red. En el proyecto no hay ningún
`CharacterBody2D` (ADR-010).

![Árbol de nodos de un jugador (Stickman)](../diagramas/arbol_stickman.png){#fig:d6-arbol-stickman}

Nota. Elaboración propia. Fuente: `docs/diagramas/arbol_stickman.puml` (DIAG-20).

### 4.4.2 Cambio de pantalla y de nivel

Como todo vive en una sola escena, los cambios de pantalla y de nivel son cambios de visibilidad o de hijos dentro de
`Main`, siempre a raíz de una fase de `MatchState` (@fig:estados-juego):

- **Arranque.** Se abre la sala `ArenaLobby` (`Main/World/LevelSlot/Arena`) con su menú `LobbyMenu`; la primera vez,
  antes, la introducción `IntroOverlay`. Desde `LobbyMenu` se abren `Opciones` (y de ahí `Controles`) y `Creditos`
  (`CreditsScreen`). `MainMenu` solo aparece con `play.cmd --classic-menu` (`src/game/main.gd:49-52`, `:72-74`).
- **Partida.** `LOADING` carga el nivel; en `COUNTDOWN`, `PLAYING` y `ROUND_END` se ve el `Hud` y se puede abrir
  `MatchMenu`, que en partida local pone la partida en pausa; en `MATCH_END`, `ResultsOverlay`. Después, la partida
  siguiente vuelve a `LOADING` con otro nivel (partidas encadenadas) o, en `LOBBY`, se descarga el nivel y se vuelve
  a la sala.
- **Final oculto.** `LoreProgress` emite `ending_due` en la décima victoria de un jugador de este PC y `ArenaLobby`
  muestra `EndingOverlay` al volver a la sala (`src/lobby/lore_progress.gd:11-13`).

### 4.4.3 Mapa de señales

Las señales aplican el patrón observador (Nystrom, 2014; Godot Engine, s. f.-l): quien emite no conoce a quien
escucha. Todas las conexiones del juego se hacen por código con `connect` (ninguna en el editor). La @tab:d6-senales
recoge las principales, agrupadas por emisor y señal. Solo las llamadas al SDK de EOS usan el flag `CONNECT_ONE_SHOT` (`src/net/transports/eos_room.gd:204`,
`:240`; `src/net/transports/eos_service.gd:236`); el resto se conecta sin flags, y algunas con `.bind(...)`.

Tabla: Mapa de señales {#tab:d6-senales}

| # | Emisor | Señal | Parámetros | Receptor | Método | Conexión |
|---|---|---|---|---|---|---|
| 1 | `NetManager` | `request_received` | `sender: int, kind: int, data: PackedByteArray` | `PlayerRegistry`, `RoundFlow`, `SpawnManager`, `CombatAuthority`, `MatchReferee`, `AbilityAuthority` | `_on_request` | Código: `player_registry.gd:40`, `round_flow.gd:92`, `spawn_manager.gd:35`, `combat_authority.gd:204`, `match_referee.gd:136`, `ability_authority.gd:119` |
| 2 | `NetManager` | `event_received` | `seq: int, kind: int, data: PackedByteArray` | `MatchState`, `PlayerRegistry`, `SpawnManager`, `CombatAuthority`, `AbilityAuthority` | `_on_event` | Código: `match_state.gd:118`, `player_registry.gd:41`, `spawn_manager.gd:36`, `combat_authority.gd:205`, `ability_authority.gd:120` |
| 3 | `NetManager` | `session_started` | `mode: Mode` | `MatchState`, `Main`, `RoundFlow` | `_on_session_started` | Código: `match_state.gd:120`, `main.gd:163`, `round_flow.gd:93` |
| 4 | `NetManager` | `session_ended` | `reason: StringName` | `MatchState`, `PlayerRegistry`, `SpawnManager`, `Main`, `DeviceJoin` | `_on_session_ended` | Código: `match_state.gd:121`, `player_registry.gd:44`, `spawn_manager.gd:38`, `main.gd:164`, `device_join.gd:156` |
| 5 | `NetManager` | `peer_joined` | `peer_id: int` | `MatchState`, `PlayerRegistry`, `SpawnManager` | `_on_peer_joined` | Código: `match_state.gd:119`, `player_registry.gd:42`, `spawn_manager.gd:37` |
| 6 | `NetManager` | `peer_left` | `peer_id: int` | `PlayerRegistry` | `host_remove_peer` | Código: `player_registry.gd:43` |
| 7 | `NetManager` | `state_received` | `sender: int, data: PackedByteArray` | `RagdollRelay`, `WeaponAuthority` | `receive`, `_on_state` | Código: `ragdoll_relay.gd:48`, `weapon_authority.gd:329` |
| 8 | `multiplayer` (`SceneMultiplayer`) | `peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected` | `peer_id: int` o ninguno | `NetManager` | `_on_peer_connected`, `_on_peer_disconnected`, `_on_connected_to_server`, `_on_connection_failed`, `_on_server_disconnected` | Código: `net_manager.gd:124-128` |
| 9 | `MatchState` | `phase_changed` | `phase: Phase, previous: Phase` | `Main`, `LevelLoader`, `RoundFlow`, `SpawnManager`, `CombatAuthority`, `MatchReferee`, `GameFeel`, `Hud`, `MusicPlayer`, `SfxPlayer`, `CountdownOverlay`, `CameraRig` | `_on_phase_changed` | Código: `main.gd:157`, `level_loader.gd:71`, `round_flow.gd:94`, `spawn_manager.gd:40`, `combat_authority.gd:208`, `match_referee.gd:139`, `game_feel.gd:65`, `hud.gd:207`, `music_player.gd:91`, `sfx_player.gd:142`, `countdown_overlay.gd:51`, `camera_rig.gd:64` |
| 10 | `MatchState` | `phase_changed`, `winner_changed` | `phase, previous`; `winner_id: int` | `ResultsOverlay` | `_on_changed` | Código: `results_overlay.gd:100-101` |
| 11 | `MatchState` | `percent_changed` | `player_id: int, percent: float` | `Hud` | `_on_percent_changed` | Código: `hud.gd:210` |
| 12 | `MatchState` | `stocks_changed` | `player_id: int, stocks: int` | `Hud` | `_on_stocks_changed` | Código: `hud.gd:209` |
| 13 | `MatchState` | `rules_changed` | — | `Hud`, `DecisionTracker` | `rebuild`, `_on_rules_changed` | Código: `hud.gd:208`, `decision_tracker.gd:92` |
| 14 | `MatchState` | `player_ko` | `ko: Protocol.KoEvent` | `GameFeel`, `MatchReferee`, `DecisionTracker` | `_on_player_ko` | Código: `game_feel.gd:64`, `match_referee.gd:140`, `decision_tracker.gd:93` |
| 15 | `MatchState` | `crown_changed` | `player_id: int` | `MatchReferee` | `_on_crown_changed` | Código: `match_referee.gd:141` |
| 16 | `PlayerRegistry` | `changed` | — | `InputRouter`, `DeviceJoin`, `Hud`, `ResultsOverlay`, `DecisionTracker`, `ArenaLobby` | `_sync_player_ids`, `_on_registry_changed`, `rebuild`, `refresh`, `_remember_names`, `_on_registry_changed` | Código: `input_router.gd:76`, `device_join.gd:154`, `hud.gd:211`, `results_overlay.gd:102`, `decision_tracker.gd:94`, `arena_lobby.gd:351` |
| 17 | `PlayerRegistry` | `player_added` | `player_id: int` | `Main`, `SfxPlayer` | `_on_player_added` | Código: `main.gd:156`, `sfx_player.gd:143` |
| 18 | `PlayerRegistry` | `player_removed` | `player_id: int` | `SpawnManager`, `MatchReferee`, `SfxPlayer` | `_on_player_removed` | Código: `spawn_manager.gd:39`, `match_referee.gd:142`, `sfx_player.gd:144` |
| 19 | `PlayerRegistry` | `request_denied` | `request_kind: int` | `DeviceJoin` | `_on_request_denied` | Código: `device_join.gd:155` |
| 20 | `SpawnManager` | `player_spawned` | `player_id: int, node: Node2D` | `Main`, `CombatAuthority`, `MatchReferee`, `AbilityAuthority`, `RagdollRelay`, `FxRig`, `SfxPlayer`, `HitFeel`, `WeaponAuthority`, `ArenaLobby` | `_on_player_spawned` | Código: `main.gd:153`, `combat_authority.gd:203`, `match_referee.gd:143`, `ability_authority.gd:125`, `ragdoll_relay.gd:49`, `fx_rig.gd:226`, `sfx_player.gd:140`, `hit_feel.gd:136`, `weapon_authority.gd:325`, `arena_lobby.gd:356` |
| 21 | `SpawnManager` | `player_despawned` | `player_id: int` | `SfxPlayer` (suena `SfxLibrary.KO`), `MatchReferee`, `RagdollRelay`, `AbilityAuthority`, `FxRig`, `HitFeel`, `WeaponAuthority` | `_on_player_despawned` | Código: `sfx_player.gd:141`, `match_referee.gd:144`, `ragdoll_relay.gd:50`, `ability_authority.gd:126`, `fx_rig.gd:227`, `hit_feel.gd:137`, `weapon_authority.gd:326` |
| 22 | `SpawnManager` | `respawn_requested` | `player_id: int` | `RoundFlow` | `_on_respawn_requested` | Código: `round_flow.gd:95` |
| 23 | `RoundFlow` | `round_starting` | `round_number: int` | `MatchReferee` | `_on_round_starting` | Código: `match_referee.gd:146` |
| 24 | `RoundFlow` | `start_refused` | `reason: StringName` | `Main` | `_on_start_refused` | Código: `main.gd:155` |
| 25 | `LevelLoader` | `level_loaded` | `level_id: int` | `Main`, `FxRig`, `TrapAuthority` | `_on_level_loaded` | Código: `main.gd:154`, `fx_rig.gd:229`, `trap_authority.gd:268` |
| 26 | `LevelLoader` | `level_unloaded` | — | `FxRig`, `TrapAuthority` | `_on_level_unloaded` | Código: `fx_rig.gd:230`, `trap_authority.gd:269` |
| 27 | `Hitbox` (`Area2D`) | `area_entered` (de Godot) | `area: Area2D` | El propio `Hitbox` | `_on_area_entered` | Código: `hitbox.gd:75` |
| 28 | `Hitbox` | `victim_hit` | `hurtbox: Hurtbox` | `Stickman` (dueño) | `_on_victim_hit` | Código: `stickman.gd:979` |
| 29 | `Stickman` | `hit_proposed` | `proposal: HitProposal` | `CombatAuthority` | `_on_hit_proposed` | Código, al aparecer el stickman: `combat_authority.gd:436` |
| 30 | `Stickman` | `jumped` | `air: bool` | `SfxPlayer`, `FxRig` | `_on_jumped` | Código con `.bind(...)`: `sfx_player.gd:482`, `fx_rig.gd:585` |
| 31 | `Stickman` | `knocked_back` | `launch: Vector2` | `SfxPlayer`, `FxRig` | `_on_knocked_back` | Código con `.bind(...)`: `sfx_player.gd:483`, `fx_rig.gd:586` |
| 32 | `CombatAuthority` | `hit_proposed` | `proposal: HitProposal` | `HitFeel` | `_on_hit_proposed` | Código: `hit_feel.gd:139` |
| 33 | `CombatAuthority` | `hit_confirmed` | `hit: Protocol.HitEvent` | `HitFeel`, `DecisionTracker`, `TrapAuthority` | `_on_hit_confirmed`, `on_hit`, `_on_hit_confirmed` | Código: `hit_feel.gd:140`, `decision_tracker.gd:97`, `trap_authority.gd:266` |
| 34 | `CombatAuthority` | `hit_committed` | `commit: Protocol.HitCommit` | `MatchReferee`, `DecisionTracker` | `_on_hit_committed`, `on_commit` | Código: `match_referee.gd:148`, `decision_tracker.gd:98` |
| 35 | `CombatAuthority` | `host_hit_closed` | `hit: Protocol.HitEvent, result: int` | `WeaponAuthority` | `_on_host_hit_closed` | Código: `weapon_authority.gd:323` |
| 36 | `AbilityController` | `used` | `use: AbilityMessage` | `AbilityAuthority` | `_on_controller_used` | Código: `ability_authority.gd:462` |
| 37 | `AbilityAuthority` | `ability_predicted`, `ability_used` | `use: AbilityMessage` | `AbilityFx` | `_on_predicted`, `_on_used` | Código: `ability_fx.gd:132-133` |
| 38 | `DeviceJoin` | `start_pressed`, `join_refused`, `back_pressed`, `level_step_pressed`, `abilities_toggle_pressed` | `kind, device_id` o `direction: int` | `Main` | `_on_start_pressed`, `_on_join_refused`, `_on_back_pressed`, `_on_level_step`, `_on_abilities_toggle` | Código: `main.gd:158-162` |
| 39 | `MatchMenu` | `opened`, `closed`, `leave_confirmed`, `restart_confirmed` | — | `Main` | `_on_match_menu_toggled`, `_on_match_menu_leave`, `_on_match_menu_restart` | Código: `main.gd:489-492` |
| 40 | `MainMenu` | `play_local_pressed`, `host_pressed`, `join_pressed`, `quit_pressed` | `port: int`; `address: String, port: int` | `Main` | `start_local_game`, `_on_menu_host`, `_on_menu_join`, `_on_menu_quit` | Código: `main.gd:493-496` |
| 41 | `Options` | `closed` | — | `MatchMenu` (y `MainMenu`, `LobbyMenu`, `SfxPlayer`) | `_on_options_closed` | Código: `match_menu.gd:153`, `sfx_player.gd:569` |
| 42 | `Options` | `value_changed` | `key: StringName` | `SfxPlayer` | `_on_option_changed` | Código: `sfx_player.gd:568` |
| 43 | `Settings.events` (`Settings.Events`) | `changed` | `key: StringName` | `Main`, `FxRig`, `Options` | `_on_setting_changed`, `_on_settings_changed` | Código: `main.gd:149`, `fx_rig.gd:231`, `options.gd:140` |
| 44 | `LoreProgress` | `ending_due` | — | `ArenaLobby` | `show_ending` | Código: `arena_lobby.gd:330` |
| 45 | `EosRoom` | `room_ready`, `owner_found`, `failed` | `code: String`; `owner_id: String`; `reason: String` | `ArenaLobby` | `_on_eos_room_ready`, `_on_eos_owner_found`, `_on_eos_failed` | Código: `arena_lobby.gd:302-304` |
| 46 | `Input` (de Godot) | `joy_connection_changed` | `device: int, connected: bool` | `InputRouter`, `DeviceJoin` | `_on_joy_connection_changed` | Código: `input_router.gd:79`, `device_join.gd:158` |
| 47 | `SceneTree` (de Godot) | `physics_frame` | — | `Main` | `_poll_view_keys` (F2 y F3, también con la partida en pausa) | Código: `main.gd:165` |
| 48 | `WeaponAuthority` | `dry_fired` | `player_id: int` | `EmptyGunMarker` | `_on_dry_fired` | Código: `empty_gun_marker.gd:56` |
| 49 | `LobbyMenu` (botón `Creditos`) y `CreditsScreen` | `pressed`; `closed` | — | `LobbyMenu` | `_on_credits`, `_on_credits_closed` | Código: `lobby_menu.gd:134`, `:153` |

Nota. Las rutas son relativas a `src/`. El sonido por `knocked_back` está apagado mientras `HitFeel` hace sonar los
golpes (`src/fx/hit_feel.gd:132-134`). Las señales `Stickman.dropped`, `flinched`, `shield_raised`, `shield_dropped` y
`hit_parried` no las conecta el juego: las usan las pruebas (`tests/unit/test_shield.gd`, `test_hitstun.gd`,
`test_combat_authority.gd`). Tampoco conecta el juego `TrapAuthority.trap_ko`, que se emite cuando una trampa mortal
cuesta una vida (`src/levels/traps/trap_authority.gd:525`).

### 4.4.4 Input Map

Las 18 acciones de los dos teclados están en el Input Map del proyecto (Project › Project Settings › Input Map;
sección `[input]` de `project.godot`, líneas 45 a 138, añadidas en la sub-fase P3). Cada tecla se guarda como
`physical_keycode`, así que no depende de la distribución del teclado. `KeyboardInputProvider` lee las teclas de cada
acción con `InputMap.action_get_events` y mira cada tecla con `Input.is_physical_key_pressed`: dos jugadores
comparten el mismo teclado y Godot 4.7 trata todo el teclado como un solo dispositivo, así que
`Input.is_action_pressed` no sabría de quién es la pulsación (ADR-012). El mando no está en el Input Map: sus botones
son constantes de `GamepadInputProvider` (`src/input/gamepad_input_provider.gd:15-22`). La prueba
`tests/unit/test_input_map_actions.gd` comprueba que las 18 acciones existen y que sus teclas coinciden con las
constantes por defecto de `KeyboardInputProvider`. La @tab:input-map es la Tabla 21 de la guía.

Tabla: Input Map y botones del mando {#tab:input-map}

| Acción | Teclado y ratón | Mando | Efecto en el juego | Requisito |
|---|---|---|---|---|
| `kb1_move_left`, `kb1_move_right`, `kb1_move_up`, `kb1_move_down` | A, D, W, S | Stick izquierdo o cruceta | Mover al jugador del teclado 1; abajo y saltar sobre una plataforma atravesable la deja atrás; abajo mantenido 15 ticks, de pie y sin moverse, agacha | RF-17, RF-47 |
| `kb1_jump` | W o Espacio | A (`JOY_BUTTON_A`) | Saltar desde el suelo y, en el aire, doble salto | RF-17, RF-18, RF-47 |
| `kb1_attack` | Clic izquierdo (`button_index` 1) | X (`JOY_BUTTON_X`) | Atacar: toque = jab; mantener 0,30 s o más y soltar = golpe fuerte; con arma, usa el arma | RF-19, RF-28, RF-29, RF-47 |
| `kb1_block` | Clic derecho (`button_index` 2) | B (`JOY_BUTTON_B`) | Escudo hacia donde se apunta | RF-20, RF-47 |
| `kb1_ability` | Q | Y (`JOY_BUTTON_Y`) | Habilidad del color (Embestida, Blink, Pisoton u Onda de choque) | RF-22, RF-23, RF-24, RF-25, RF-47 |
| `kb1_throw` | F | RB (`JOY_BUTTON_RIGHT_SHOULDER`) | Lanzar el arma que se lleva | RF-27, RF-47 |
| `kb2_move_left`, `kb2_move_right`, `kb2_move_up`, `kb2_move_down` | Flechas izquierda, derecha, arriba y abajo | — | Mover al jugador del teclado 2 (también bajar de una plataforma y agacharse) | RF-17, RF-47 |
| `kb2_jump` | Flecha arriba o Ctrl | — | Saltar y doble salto (teclado 2) | RF-17, RF-18, RF-47 |
| `kb2_attack` | C | — | Atacar (teclado 2) | RF-19, RF-47 |
| `kb2_block` | V | — | Escudo (teclado 2) | RF-20, RF-47 |
| `kb2_ability` | N | — | Habilidad del color (teclado 2) | RF-22 a RF-25, RF-47 |
| `kb2_throw` | B | — | Lanzar el arma (teclado 2) | RF-27, RF-47 |
| Apuntar (sin acción) | Teclado 1: ratón, del torso al cursor; teclado 2 y teclado 1 sin ratón: última dirección de movimiento | Stick derecho; suelto, la última dirección | Dirección del golpe, del escudo, de la habilidad y del arma | RF-21 |

Nota. Todas las acciones tienen `"deadzone": 0.2`. Códigos de tecla en `project.godot`: 65 A, 68 D, 87 W, 83 S,
32 Espacio, 70 F, 81 Q, 66 B, 67 C, 78 N, 86 V, 4194319 izquierda, 4194320 arriba, 4194321 derecha, 4194322 abajo y
4194326 Ctrl. La zona muerta del mando es circular, ajustable en Opciones (`pad_deadzone`, de 10 a 50, por defecto 25)
y con calibración del reposo de cada stick (`PadCalibration`).

Los menús usan las acciones integradas `ui_up`, `ui_down`, `ui_left`, `ui_right`, `ui_accept` y `ui_cancel`;
`Options.add_pad_actions` les añade el botón A del mando a `ui_accept` y el B a `ui_cancel`
(`src/ui/options.gd:271-285`). Otras teclas son fijas en el código porque solo valen en una pantalla
(@tab:d6-teclas-fijas).

Tabla: Teclas y botones fijos en el código {#tab:d6-teclas-fijas}

| Uso | Teclado | Mando | Dónde vale | Fuente |
|---|---|---|---|---|
| Abrir y cerrar el menú de la partida (en partida local, además, pausa) | Esc (`MatchMenu.OPEN_KEY`) | Start (`OPEN_PAD_BUTTON`) | `COUNTDOWN`, `PLAYING`, `ROUND_END` | `src/ui/match_menu.gd:43-44` |
| Menú de la sala (`LobbyMenu`) | Esc | Start de un mando que ya maneja a un jugador | Sala de entrada | `src/lobby/lobby_menu.gd:4-5` |
| Unirse en la sala | Cualquier tecla de juego de su disposición (el teclado 1 también con clic) | A, Start, cruceta o stick izquierdo | Sala de entrada | `src/input/device_join.gd:34-41` |
| Salir de la sala | Mantener 0,7 s Tab (teclado 1) o Retroceso (teclado 2) | Mantener Back | Sala de entrada | `src/input/device_join.gd:42` |
| Con o sin habilidades (anfitrión) | H | LB | `LOBBY` | `src/input/device_join.gd:23` |
| Panel de análisis y datos de red | F2 y F3 | — | Siempre | `src/input/debug_input.gd:22-25` |
| Herramientas de prueba (golpe, reaparecer, cerrar ronda o partida) | K, R, F6, F7 | — | Solo en builds de depuración (`OS.is_debug_build()`), no en el exportado | `src/input/debug_input.gd:20-34` |

### 4.4.5 Capas y máscaras de colisión

Las 12 capas de física 2D tienen nombre en Project › Project Settings › General › Layer Names › 2D Physics
(`project.godot`, sección `[layer_names]`, líneas 140 a 153) y su máscara de bits en `src/core/layers.gd`. Un cuerpo
está en las capas de su `collision_layer` y detecta las de su `collision_mask` (Godot Engine, s. f.-o). Rapier, a
diferencia del motor de Godot, hace chocar a dos cuerpos si cualquiera de los dos enmascara al otro (ADR-002); por eso
el proyecto sigue una regla fija: lo estático o lo que solo se detecta lleva máscara 0, y solo el lado que reacciona o
detecta lleva máscara (`src/core/layers.gd:5-6`). La @tab:capas es la Tabla 22 de la guía.

Tabla: Capas y máscaras de colisión {#tab:capas}

| Capa | Nombre | Nodos que están en la capa (`collision_layer`) | Nodos que la detectan (`collision_mask`) | Propósito |
|---|---|---|---|---|
| 1 | `world_solid` | `StaticBody2D` sólidos de los niveles (`Floor` en `level_01.tscn`, `Solid<n>` de `LevelBuilder`), cuerpo de `MechProp`, `MechBoxes`, `MechSurface` sólida, `TrapCrate`, paredes de `ArenaRoom`, `LobbyDoor` | `Segment` (máscara `Layers.WORLD`), `LooseWeapon`, rayos de disparo (`Hitscan.SHOT_MASK`, `BulletPath`), línea de vista de `Explosion`, sonda de `AbilityAuthority.is_space_free` | Suelos y paredes |
| 2 | `world_oneway` | Plataformas atravesables (`PlatformLeft`, `PlatformRight`, `PlatformTop`, `Plat<n>`), `MechSurface` atravesable | `Segment` (las atraviesa desde abajo con excepciones de colisión, `Stickman._update_oneway`), sonda de suelo de `Balance`, `LooseWeapon`, `ProjectilePath` | Plataformas que se cruzan desde abajo, sin `one_way_collision` |
| 3 a 6 | `body_p1`, `body_p2`, `body_p3`, `body_p4` | Los 11 `Segment` del jugador 0 a 3 (`Layers.body(player_id)`) | Nadie: la máscara de los cuerpos es solo `WORLD` | Cuerpos del ragdoll; sin choque entre jugadores ni con uno mismo |
| 7 | `weapon_loose` | Cuerpo de `LooseWeapon` | Rayo de `GunHost` que busca el arma que se recoge | Armas sueltas |
| 8 | `projectile` | Ninguno (reservada) | — | Los proyectiles se simulan con rayos (`ProjectilePath`) |
| 9 | `hitbox` | `Hitbox` del stickman, con sus cápsulas `Shape` y `LowShape` (detecta solo en la fase `ACTIVE` del ataque), y el de las habilidades (`AbilityHitbox`) | — (el hitbox es quien detecta) | Zona con la que golpea un ataque |
| 10 | `hurtbox` | Once `Hurtbox` por jugador (uno por segmento: cabeza, pecho, cadera, brazos y piernas), en `Stickman` y en `StickmanPuppet`; máscara 0 | `Hitbox` (máscara `HURTBOX`), `ThrownSensor` de `LooseWeapon`, rayos de disparo y de proyectil | Zonas que reciben golpes |
| 11 | `pickup` | `PickupArea` del arma (máscara 0) | `PickupSensor` del jugador (máscara `PICKUP`) | Recoger armas |
| 12 | `hazard` | Ninguno (reservada) | — | Las trampas detectan por geometría (`Trap`, `TrapAuthority`), no por capas |

Nota. Las capas 8 y 12 tienen nombre pero ningún nodo las usa (deuda técnica DT-10, capítulo 5.5). `BoxAuthority` crea sus cajas
directamente en el `PhysicsServer2D` con capa 1 y máscara 0 o 1 (`src/levels/mechanics/box_authority.gd:487-498`).
Fuentes: `src/levels/level_01.tscn:18-45`; `src/stickman/stickman_builder.gd:25-27`; `src/combat/hitbox.gd:58-59`;
`src/combat/hurtbox.gd:50-51`; `src/weapons/loose_weapon.gd:81-82`, `:109-110`; `src/weapons/pickup_area.gd:21-37`.

## 4.5 Modelo de datos y persistencia

### 4.5.1 Recursos personalizados

Los números del juego están en recursos de datos: clases que extienden `Resource` y se guardan como `.tres` en
`data/` (@tab:d6-recursos). Al arrancar, `ContentDB.report_problems()` (`src/game/main.gd:152`) y
`AbilityDB.report_problems()` (`src/abilities/ability_authority.gd:118`) llaman al `validate()` de cada recurso y
avisan de los valores fuera de rango.

Tabla: Recursos personalizados del juego {#tab:d6-recursos}

| Clase | Script | Archivos | Campos principales | Quién lo carga |
|---|---|---|---|---|
| `AttackData` | `src/combat/attack_data.gd` | 18: `data/attacks/` (4: `jab`, `strong_punch`, `sword_slash`, `spear_thrust`), 3 de habilidades y 11 de trampas | `id`, `display_name`, `damage`, `base_knockback`, `knockback_growth`, `angle_degrees`, `reach`, `hitbox_radius`, `lunge_speed`, `charge_ticks`, `startup_ticks`, `active_ticks`, `recovery_ticks`, `cooldown_ticks` | `ContentDB` |
| `ShieldData` | `src/combat/shield_data.gd` | `data/shield.tres` | `raise_ticks` = 2, `max_hold_ticks` = 120, `cooldown_ticks` = 120, `cover_degrees` = 100.0 | `ContentDB.get_shield()` |
| `WeaponData` | `src/weapons/weapon_data.gd` | 19 en `data/weapons/` | `id`, `kind`, `ammo`, `damage`, empuje, `fire_cooldown_ticks`, `projectile`, `melee_attack_id` | `ContentDB` |
| `Ability` y sus subclases | `src/abilities/ability.gd` y `ability_*.gd` | `data/abilities/`: `dash.tres` (Embestida, rojo), `blink.tres` (Blink, amarillo), `stomp.tres` (Pisoton, verde), `shockwave.tres` (Onda de choque, azul) | `id`, `display_name`, `color_id`, `cooldown_ticks`, `attack`, `hit_window_ticks` y los propios de cada habilidad | `AbilityDB` |
| `StickmanConfig` | `src/stickman/stickman_config.gd` | `data/stickman_config.tres` | Masas, largos y radios de los 11 huesos, músculos, `air_jumps` = 1, `coyote_ticks` = 12, `jump_buffer_ticks` = 18, `max_launch_speed` = 2600.0, `crouch_drop` = 32.0, `crouch_delay_ticks` = 15 | `SpawnManager.CONFIG` |
| `SlowMotionData` | `src/fx/slow_motion_data.gd` | `data/slow_motion.tres` | `min_scale` = 0.3, `ramp_in_seconds`, `hold_seconds`, `ramp_out_seconds` | `GameFeel` |
| `LevelDef` | `src/levels/level_def.gd` | 55 en `data/maps/` (por tema: `boss` 4, `castle` 12, `factory` 12, `halloween` 7, `laser` 8, `lava` 8, `woods` 4) | `id`, `theme`, `display_name`, `solids`, `platforms`, `spawns`, `blast_rect`, `pieces`, `weapons` | `LevelCatalog` |
| `MechGuardian` y otros parámetros de piezas (`MechBelt`, `MechBlink`, `MechCrush`, `MechFrost`, `MechKeg`, `MechLink`, `MechPath`, `MechSink`, `MechStack`, `MechSweep`, `MechSwing`) | `src/levels/mechanics/` | Dentro de las piezas de cada `LevelDef` | `MechGuardian`: `toughness` = 60, `stun_ms` = 3000, `min_strike_damage` = 8.0, `period_ms` = 4000, `stage_ms` = 40000 | `HazardAnchor.params` |

### 4.5.2 Constantes de configuración

Las reglas y los tiempos que no son de un recurso están como constantes tipadas en su script (@tab:d6-constantes).

Tabla: Constantes de configuración principales {#tab:d6-constantes}

| Constante | Valor | Script |
|---|---|---|
| `Protocol.VERSION` | 26 | `src/net/protocol.gd:10` |
| `Protocol.DEFAULT_PORT` | 24565 | `src/net/protocol.gd:11` |
| `MatchRules.DEFAULT_STOCKS` y `DEFAULT_TIME_LIMIT_S` | 3 vidas y 300 s | `src/core/match_rules.gd:14-15` |
| `MatchRules.RESPAWN_DELAY_MS`, `INVINCIBLE_MS` y `END_PAUSE_MS` | 1500, 2000 y 700 ms | `src/core/match_rules.gd:17-26` |
| `RoundFlow.COUNTDOWN_MS` y `LOAD_TIMEOUT_MS` | 3000 y 10000 ms | `src/game/round_flow.gd:45-46` |
| `Main.LEAVE_MATCH_END_MS` | 1000 ms (`MATCH_END` tras `Salir al lobby`) | `src/game/main.gd:66` |
| `NetManager.CONNECT_TIMEOUT_MS` | 8000 ms | `src/autoload/net_manager.gd:62` |
| `SilenceWatch.WARN_MS` y `TIMEOUT_MS` | 2000 y 4000 ms | `src/net/silence_watch.gd:17-20` |
| `CombatAuthority.RESULT_TIMEOUT_MS` y `REACH_MARGIN` | 400 ms y 250.0 px | `src/combat/combat_authority.gd:115-121` |
| `RagdollRelay.SEND_INTERVAL_TICKS` | 4 (30 snapshots por segundo) | `src/net/ragdoll_relay.gd:16` |
| `ArenaLobby.ELIMINATION_PERCENT` | 50.0 % | `src/lobby/arena_lobby.gd:96` |
| `WeaponAuthority.MAX_LOOSE` | 3 armas sueltas | `src/weapons/weapon_authority.gd:140` |
| `LoreProgress.WINS_FOR_ENDING` | 10 victorias | `src/lobby/lore_progress.gd:13` |
| `MechBoss.STAGES` y `STAGE_PACE` | 3 fases; vuelta de 1, 0,85 y 0,7 veces `period_ms` | `src/levels/mechanics/mech_boss.gd:31-32` |
| `Settings.VERSION` | 1 | `src/core/settings.gd:32` |

### 4.5.3 Persistencia

El juego no guarda partidas, ni progreso de niveles, ni puntuaciones (desviaciones D-05 y D-06, 1.9; ADR-019):
guarda la configuración y el progreso del lore en un solo archivo, `user://settings.cfg`,
con el formato `ConfigFile` de Godot (Godot Engine, s. f.-g). Como `project.godot` fija
`config/use_custom_user_dir=true` y `config/custom_user_dir_name="stick-brawl"`, `user://` es una carpeta propia del
juego dentro de la carpeta de datos del usuario (Godot Engine, s. f.-n). La clase `Settings` (`src/core/settings.gd`) es la única que lee y escribe ese archivo; no es
un autoload sino una clase con estado estático. La @tab:persistencia es el esquema del archivo.

Tabla: Esquema de user://settings.cfg {#tab:persistencia}

| Sección | Clave | Tipo | Por defecto | Rango |
|---|---|---|---|---|
| `[meta]` | `version` | `int` | 1 (`Settings.VERSION`) | — |
| `[audio]` | `master_volume`, `sfx_volume`, `music_volume` | `int` | 80, 100 y 70 | 0 a 100 |
| `[video]` | `fullscreen`, `vsync`, `glow` | `bool` | `false`, `true` y `true` | — |
| `[game]` | `screen_shake` | `int` | 100 | 0 a 100 |
| `[game]` | `show_help` | `bool` | `true` | — |
| `[game]` | `weapon_director` | `int` | 1 (Bayes) | 0 a 7 (`MAX_WEAPON_DIRECTOR`) |
| `[input]` | `pad_deadzone` | `int` | 25 | 10 a 50 |
| `[pad_rest]` | `g<8 letras>_<lx\|ly\|rx\|ry>` (reposo de cada stick de cada mando) | `int` (milésimas) | — | −1000 a 1000; como mucho 64 claves (`MAX_PAD_REST_KEYS`) |
| `[player]` | `name_hex` | `String` (UTF-8 en hexadecimal) | Sin clave: "Jugador 1" | Largo máximo `PlayerNames.MAX_LENGTH` |
| `[progress]` | `intro_seen`, `wins`, `ending_seen` | `int` | 0 | 0 a 1 000 000 (`MAX_PROGRESS`) |

Nota. Fuente: `src/core/settings.gd:32-123` (claves, rangos y valores por defecto) y `:176-200` (`save`).

- **Cuándo se lee.** Al arrancar, `Main._ready` llama a `Settings.boot()`, que lee el archivo, aplica el audio y la
  ventana y emite `Settings.events.changed` (@fig:d5-sec-opcion). Con `--settings-file=<ruta>` se usa otro archivo, y
  los escenarios de prueba trabajan solo en memoria.
- **Cuándo se guarda.** `Settings.save()` se llama en cinco sitios de `src/`: al cerrar la pantalla de opciones si hubo
  cambios, o al cerrar la ventana con las opciones abiertas (los dos por `Options._save_if_dirty`,
  `src/ui/options.gd:320-323`), al calibrar un mando (`src/input/pad_calibration.gd:287`), al contar una victoria del lore
  (`src/lobby/lore_progress.gd:57`) y al marcar como vistas la introducción y el final
  (`src/lobby/arena_lobby.gd:453`, `:482`).
- **Control de versión del formato.** Cada `save()` escribe `[meta] version`. Al leer, `_migrate(_config, _from_version)`
  es el hueco para convertir archivos antiguos; con la versión 1 no hay nada que convertir: "un archivo sin version o
  de una version posterior se lee igual, clave a clave" (`src/core/settings.gd:386-389`).
- **Archivo ausente o corrupto.** `_parse_file` devuelve `null` si el archivo no existe, no se abre, está vacío o pasa
  de `MAX_FILE_BYTES` (65 536 bytes); `clean_text` deja pasar solo cabeceras de sección y líneas `clave=número` o
  `clave=true/false`, y `sanitize` corrige el tipo y recorta cada valor a su rango. Lo que no se puede leer queda con
  su valor por defecto: "Un archivo que falta, ilegible o roto no es un error" (`src/core/settings.gd:358`). Si no se
  puede guardar, solo se avisa con `push_warning` (`src/core/settings.gd:198`). Lo verifica RNF-16.
- **Credenciales de EOS.** `res://data/eos/credentials.cfg` no se versiona (plantilla
  `data/eos/credentials.example.cfg`) y va dentro del `.pck` al exportar (ADR-008).

### 4.5.4 Arquitectura de audio

El esquema de buses es el de la @tab:d3-buses (capítulo 2.7.4): `Master`, `SFX` y `Music`, los dos últimos enviados
a `Master`, guardados en `default_bus_layout.tres`, más los cuatro buses de panorama que crea `SfxPlayer` al arrancar.
Cada `AudioStreamPlayer` indica su bus en la propiedad `bus`: `Main/MusicPlayer/Voice` en `Music` y las 12 voces de
`Main/SfxPlayer` en `SFX` o en uno de panorama. El volumen se ajusta en `OPCIONES` con
`AudioServer.set_bus_volume_db()`, convirtiendo el valor lineal del deslizador (0 a 100) con `linear_to_db()`
(`Settings.volume_to_db`), y se guarda en la sección `[audio]` de `user://settings.cfg` (@tab:persistencia). El bus
de música se llama `Music` y no `Musica` (desviación D-07).

## 4.6 Registros de decisiones de arquitectura (ADR)

Las decisiones de arquitectura se registraron mientras se construía el juego, en `docs/DECISIONS.md`. Para el parcial
se pasan al formato de Nygard (2011): título, estado, contexto, decisión, consecuencias y alternativas descartadas
(Tabla 23 de la guía). Los ADR-001 a ADR-009 se escribieron durante un desarrollo dirigido con agentes de IA
(Anthropic, s. f.) y los aprobó Erick Ocampo; los ADR-010 a ADR-013 recogen las decisiones del equipo para el parcial
y los ADR-014 a ADR-017, las decisiones de Erick en las sub-fases P7, P8a, P8b y P10 (en `docs/DECISIONS.md` con los
nombres ADR-010b, ADR-010c, ADR-010d y ADR-011). Los ADR-018 a ADR-020 son los nuevos de la versión 2.0.0: el arte
definitivo de la fase 10, el alcance del parcial final sin campaña ni récords y la introducción de la primera vez.
Los 20 tienen su archivo Markdown en `docs/adr/`, con su índice en `docs/adr/README.md`. La @tab:adr es el índice.

Tabla: Índice de los registros de decisiones de arquitectura {#tab:adr}

| ID | Título | Fecha | Estado | Archivo |
|---|---|---|---|---|
| ADR-001 | Cómo se detectan los errores de Godot por línea de comandos | 2026-10-07 | Aceptada | `docs/adr/ADR-001-deteccion-errores-godot.md` |
| ADR-002 | Motor de físicas 2D: Rapier 2D 0.36.0 | 2026-10-07 | Aceptada | `docs/adr/ADR-002-motor-fisicas-rapier.md` |
| ADR-003 | Umbral de separación de articulaciones del ragdoll | 2026-10-07 | Aceptada | `docs/adr/ADR-003-umbral-articulaciones-ragdoll.md` |
| ADR-004 | Músculos y límites con PD implícito | 2026-10-07 | Aceptada | `docs/adr/ADR-004-musculos-pd-implicito.md` |
| ADR-005 | Ajustes obligatorios de ENet y de la red de Godot | 2026-10-07 | Aceptada | `docs/adr/ADR-005-ajustes-enet.md` |
| ADR-006 | Las caídas bruscas las detecta el juego, no solo ENet | 2026-10-07 | Aceptada | `docs/adr/ADR-006-deteccion-caidas.md` |
| ADR-007 | Reintento de pares de red intermitentes en el gate | 2026-10-14 | Aceptada | `docs/adr/ADR-007-reintento-pares-red.md` |
| ADR-008 | Epic Online Services con la parte nativa de EOSG | 2026-10-18 | Aceptada | `docs/adr/ADR-008-eos-eosg.md` |
| ADR-009 | Publicar en itch.io con butler | 2026-10-19 | Aceptada | `docs/adr/ADR-009-itch-butler.md` |
| ADR-010 | Ragdoll activo con `RigidBody2D` y articulaciones en lugar de `CharacterBody2D` | 2026-10-23 (origen 2026-10-07) | Aceptada | `docs/adr/ADR-010-ragdoll-sin-characterbody2d.md` |
| ADR-011 | Godot 4.7.2 en lugar de 4.5 | 2026-10-23 (origen 2026-10-07) | Aceptada | `docs/adr/ADR-011-godot-4-7-2.md` |
| ADR-012 | Teclado leído del Input Map por tecla física | 2026-10-23 | Aceptada | `docs/adr/ADR-012-input-map-tecla-fisica.md` |
| ADR-013 | Pausa solo en partida local con el árbol en pausa | 2026-10-23/24 | Aceptada | `docs/adr/ADR-013-pausa-local.md` |
| ADR-014 | Las trampas pueden matar | 2026-10-24 | Aceptada | `docs/adr/ADR-014-trampas-mortales.md` |
| ADR-015 | Los guardianes cambian de fase con el tiempo y castigan más | 2026-10-25 | Aceptada | `docs/adr/ADR-015-fases-guardianes.md` |
| ADR-016 | Un ataque nuevo por guardián, mortal en la fase 3 | 2026-10-25 | Aceptada | `docs/adr/ADR-016-ataque-nuevo-guardianes.md` |
| ADR-017 | Las partidas se encadenan sin volver a la sala | 2026-10-26 | Aceptada | `docs/adr/ADR-017-partidas-encadenadas.md` |
| ADR-018 | Arte definitivo dibujado por código, con dos fuentes libres y los iconos de Kenney | 2026-10-24/28 (registrado el 2026-12-04) | Aceptada | `docs/adr/ADR-018-arte-por-codigo.md` |
| ADR-019 | La versión 2.0.0 conserva la rotación de niveles y no añade campaña, progreso ni récords | 2026-12-04 | Aceptada por el equipo; a criterio del docente | `docs/adr/ADR-019-alcance-sin-campana.md` |
| ADR-020 | La introducción completa sale solo la primera vez; la historia se repite en el mural de la sala | 2026-12-04 | Aceptada por el equipo; a criterio del docente | `docs/adr/ADR-020-introduccion-primera-vez.md` |

Nota. Ningún ADR está reemplazado. ADR-014 reemplaza una regla del plan, no un ADR: "una trampa nunca mata por sí
sola". Los nueve primeros no tenían campo "Estado" en `docs/DECISIONS.md`: se registran como aceptados porque siguen
vigentes en el código.

Tabla: ADR-001. Cómo se detectan los errores de Godot por línea de comandos {#tab:d6-adr-001}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-001. Cómo se detectan los errores de Godot por línea de comandos. 2026-10-07 (sub-fase 0d) |
| Estado | Aceptada |
| Contexto | Las pruebas y los escenarios corren Godot 4.7.2 sin ventana (`--headless`). Medido con sondas: Godot sale con código 0 aunque haya un error de parseo en un script, un `push_error` o clases de GUT sin importar |
| Decisión | Una corrida es verde solo si no hay tiempo agotado, el código de salida es 0, el log existe, no hay líneas `^(SCRIPT ERROR\|SHADER ERROR\|ERROR):` y aparece el centinela (`HARNESS_DONE ok`, o `gut.xml` con pruebas y 0 fallos). La prueba `tests/unit/test_scripts_compile.gd` carga todos los `.gd` de `src/`, porque el import no compila los scripts sin `class_name` |
| Consecuencias | Los scripts de `tools/` aplican el mismo veredicto. `push_error` en el juego hace fallar el gate, así que solo se usa para errores reales |
| Alternativas descartadas | Fiarse del código de salida de Godot (da 0 en varios casos de error) |

Tabla: ADR-002. Motor de físicas 2D: Rapier 2D 0.36.0 {#tab:d6-adr-002}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-002. Motor de físicas 2D: Rapier 2D 0.36.0. 2026-10-07 (sub-fase 1e) |
| Estado | Aceptada |
| Contexto | El ragdoll lanzado a hasta 2600 px/s no puede separar sus articulaciones más de 6 px (ADR-003). Se comparó el motor de Godot con Rapier 2D (appsinacup, s. f.; Dimforge, s. f.-a) en la misma escena, a 120 Hz y con 3 semillas por prueba |
| Decisión | Usar Rapier 2D 0.36.0 (`2d/physics_engine="Rapier2D"`), versionado en `addons/godot-rapier2d/` con solo la DLL de Windows x64. El motor de Godot falla el choque oblicuo contra el suelo (picos de 12,9 a 38,8 px a 2600 px/s) tras dos sesiones de ajuste; Rapier pasa las doce pruebas (picos de 0,7 a 1,0 px) |
| Consecuencias | Dependencia de un addon en versión 0.x, fijada y sin actualizar. Unos 20 % más de coste por tick (0,78 frente a 0,63 ms con la carga máxima, sobre un presupuesto de 8,33 ms). Rapier choca si cualquiera de los dos cuerpos enmascara al otro: lo estático lleva máscara 0 (4.4.5). Rapier exige Godot 4.7 o posterior (ADR-011) |
| Alternativas descartadas | Godot Physics 2D (falla `impulse_stress`); ajustar su solver (32 o 64 iteraciones, `default_constraint_bias`, fricción, sin CCD: ninguna variante deja los cuatro casos bajo 6 px) |

Tabla: ADR-003. Umbral de separación de articulaciones del ragdoll {#tab:d6-adr-003}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-003. Umbral de separación de articulaciones del ragdoll. 2026-10-07 (sub-fase 1c) |
| Estado | Aceptada |
| Contexto | El plan fijaba sobre el papel que las articulaciones no se separaran más de 3 px. Medido con un ragdoll que cae 150 px (impacto a unos 575 px/s), el pico llega a 4,4 px durante 1 o 2 ticks: es el error de un tick del solver |
| Decisión | Decisión de Erick: pico de 6 px o menos, nunca más de 3 ticks seguidos por encima de 3 px y 0,5 px o menos en reposo |
| Consecuencias | El mismo criterio vale para las pruebas de knockback y para elegir motor (ADR-002). Con Rapier, a 2600 px/s el pico queda entre 1 y 5,8 px: se cumple con menos del 20 % de margen en el caso extremo |
| Alternativas descartadas | Mantener 3 px (no se cumple con ningún ajuste del solver); más iteraciones o más `default_constraint_bias` (no reducen el pico) |

Tabla: ADR-004. Músculos y límites con PD implícito {#tab:d6-adr-004}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-004. Músculos y límites con PD implícito. 2026-10-07 (sub-fase 1d) |
| Estado | Aceptada |
| Contexto | El plan pedía un controlador PD explícito (`τ = Kp·error − Kd·velocidad`). Medido sin gravedad, el stickman diverge en menos de 1 s: la cuenta de estabilidad suponía una inercia mucho mayor que la real de cada hueso |
| Decisión | Mismas ganancias, pero el torque se resuelve de forma implícita para un tick con la inercia propia del cuerpo (`ω_fin = (ω + Kp·error·dt·invI) / (1 + g)`). El resorte de los límites usa la misma fórmula, solo fuera del rango |
| Consecuencias | Estable con cualquier ganancia (probado con ×1, ×100 y ×10 000). Error medio de 0,05 rad en el tick 120 y separación de articulaciones de 0,42 px. `docs/TUNING.md` conserva la fórmula explícita en un bloque: manda este ADR |
| Alternativas descartadas | PD explícito (diverge); un servo puro por velocidad angular (pierde la respuesta de PD cuando el personaje está apoyado) |

Tabla: ADR-005. Ajustes obligatorios de ENet y de la red de Godot {#tab:d6-adr-005}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-005. Ajustes obligatorios de ENet y de la red de Godot. 2026-10-07 (sub-fase 2e1) |
| Estado | Aceptada |
| Contexto | Tres comportamientos por defecto rompían la sincronización de los ragdolls: el anfitrión recibía 121 de 152 snapshots y el títere se congelaba 104 frames |
| Decisión | El servidor y el cliente ENet se crean sin número de canales; el limitador de paquetes no fiables se desactiva en cada conexión (`throttle_configure(5000, 32, 0)`); `SceneMultiplayer.server_relay = false` y no se envía a peers ya cerrados. Está en `src/net/transports/enet_transport.gd` y `src/autoload/net_manager.gd` |
| Consecuencias | Un cliente solo conoce al anfitrión (peer 1): todo lo demás lo reenvía el juego. No se cambia ninguno de los tres ajustes sin repetir `net_sync/basic` y `net_sync/three` |
| Alternativas descartadas | Dejar los valores por defecto de ENet y el reenvío automático de Godot |

Tabla: ADR-006. Las caídas bruscas las detecta el juego, no solo ENet {#tab:d6-adr-006}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-006. Las caídas bruscas las detecta el juego, no solo ENet. 2026-10-07 (sub-fase 2f) |
| Estado | Aceptada |
| Contexto | El plan pide que un PC que se cae sin despedirse se detecte en 6 s o menos. Solo con ENet se midieron entre 5,40 y 5,92 s: pasa con un 2 a 4 % de margen, y según el ping el corte puede caer después de 6,5 s |
| Decisión | `NetManager` lleva su propia cuenta (`SilenceWatch`): 4000 ms sin recibir nada de un peer es una caída (con un ping cada 0,5 s, son ocho pings perdidos seguidos). Además, 8 s como mucho para conectar (`CONNECT_TIMEOUT_MS`) |
| Consecuencias | Medido después: entre 3,99 y 4,00 s en los dos sentidos. Un proceso parado más de 4 s (carga larga o depurador) pierde la sesión. El motivo `host_closed` no distingue "cerró" de "dejó de responder" |
| Alternativas descartadas | Depender solo del tiempo de espera de ENet |

Tabla: ADR-007. Reintento de pares de red intermitentes en el gate {#tab:d6-adr-007}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-007. Reintento de pares de red intermitentes en el gate. 2026-10-14 (decisión de Erick) |
| Estado | Aceptada |
| Contexto | Los pares de red del gate (M2) corren en tiempo real, uno tras otro. Con unos 130 pares y un 1 % de fallo por azar en cada uno, un gate limpio sale solo el 27 % de las veces, y repetir un par borraba los logs del fallo |
| Decisión | Solo para M2: se corren todos los pares, se guardan los logs de cada fallo en `.out\failures\` y cada par fallido se repite 5 veces. Si las 5 pasan es un intermitente y la línea `Gate:` lo nombra; si falla alguna, es un fallo real. Con más de 2 intermitentes, el gate falla |
| Consecuencias | No se esconde nada: los intermitentes salen en la línea final y en `.out\failures\resumen.txt`. Un gate con fallos tarda más. Los umbrales de las pruebas no se tocan |
| Alternativas descartadas | Parar en el primer fallo (gate casi nunca verde); bajar umbrales o quitar pares |

Tabla: ADR-008. Epic Online Services con la parte nativa de EOSG {#tab:d6-adr-008}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-008. Epic Online Services con la parte nativa de EOSG. 2026-10-18 (sub-fase 11b) |
| Estado | Aceptada |
| Contexto | Jugar por internet sin abrir puertos necesita un servicio con salas y relay. Steam cuesta 100 USD; EOS es gratis (Epic Games, s. f.) |
| Decisión | Usar EOS con EOSG 2.3.1 (Lourenco, s. f.), solo su parte nativa (`eosg.gdextension` y las DLL), sin el plugin del editor ni sus scripts. `src/net/transports/eos_service.gd` habla con el singleton `IEOS` por su nombre. Entrada anónima con el Device ID del PC: no hace falta cuenta de Epic |
| Consecuencias | El build crece unos 21 MB. Las credenciales de cliente van dentro del juego y se pueden extraer (aceptado para un juego gratis). Hace falta una política de privacidad publicada (`docs/PRIVACIDAD.md`) |
| Alternativas descartadas | Steam (de pago); el plugin completo de EOSG (registra 10 autoloads y `eos.gd`, de 140 KB y sin tipos, no compila con el tipado estricto); solo IP y red local |

Tabla: ADR-009. Publicar en itch.io con butler {#tab:d6-adr-009}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-009. Publicar en itch.io con butler. 2026-10-19 (sub-fase 11d) |
| Estado | Aceptada |
| Contexto | El juego necesita una página de descarga gratuita y una forma repetible de subir cada build |
| Decisión | Publicar en itch.io y subir las builds con butler 15.32.0 (itch.io, s. f.) mediante `tools\publish_itch.ps1`, que solo sube un commit concreto, al canal `windows`, con la versión `config/version` más el commit. La sesión de butler la abre Erick en el navegador |
| Consecuencias | butler solo sube lo que cambia entre builds. El script nunca pide ni escribe claves. La página la gestiona Erick (`docs/ITCH.md`) |
| Alternativas descartadas | Subir el zip a mano en la web de itch.io |

Tabla: ADR-010. Ragdoll activo con RigidBody2D y articulaciones en lugar de CharacterBody2D {#tab:d6-adr-010}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-010. Ragdoll activo con `RigidBody2D` y articulaciones en lugar de `CharacterBody2D`. Origen 2026-10-07 (decisión C1 y ADR-003 y ADR-004); ratificada por el equipo el 2026-10-23 |
| Estado | Aceptada |
| Contexto | La Tabla 3 de la guía pide, para el elemento Física, cuerpos `CharacterBody2D` con `move_and_slide()` y además cuerpos rígidos, áreas o articulaciones. La seña del juego es el ragdoll blando: los luchadores tropiezan, salen volando y caen como muñecos |
| Decisión | Cada jugador son 11 `Segment` (`extends RigidBody2D`, `src/stickman/segment.gd:2`) unidos por 10 `PinJoint2D`, movidos por músculos (ADR-004) sobre Rapier 2D (ADR-002). No se añade ningún `CharacterBody2D`. El elemento Física se cumple con cuerpos rígidos con los que se interactúa, áreas (`Hitbox`, `Hurtbox`, `PickupArea`) y articulaciones, y con las capas documentadas en 4.4.5 |
| Consecuencias | El movimiento sale de fuerzas y no de `move_and_slide()`, lo que da el estilo del juego pero exige afinar músculos y equilibrio (`docs/TUNING.md`). Riesgo R-02: el elemento Física puede darse por incompleto; se mitiga con este ADR, que documenta con qué nodos se cumple |
| Alternativas descartadas | Un `CharacterBody2D` que mueve al jugador con un ragdoll solo visual (pierde la física de los golpes y los lanzamientos); un `CharacterBody2D` añadido solo para cumplir la guía, sin uso real (la guía no cuenta lo que no tiene efecto en el juego) |

Tabla: ADR-011. Godot 4.7.2 en lugar de 4.5 {#tab:d6-adr-011}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-011. Godot 4.7.2 en lugar de 4.5. Origen 2026-10-07 (commit `2097a68`, "initialize godot 4.7.2 project"); ratificada por el equipo el 2026-10-23 |
| Estado | Aceptada |
| Contexto | La guía pide Godot 4.5 o una versión 4.5.x. El proyecto empezó con Godot 4.7.2 y depende de Rapier 2D 0.36.0 (appsinacup, s. f.), cuyo `godot-rapier2d.gdextension` declara `compatibility_minimum = 4.7` |
| Decisión | Mantener Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`), con plantillas de exportación de la misma versión (`VERSIONS.md`; `config/features` con "4.7" en `project.godot`) |
| Consecuencias | El proyecto no abre en Godot 4.5: Rapier no carga y el juego usaría el motor de física de Godot sin avisar (por eso `engine_probe` es el primer escenario del gate). Riesgo R-01: la guía dice que un proyecto que no abre en 4.5 no se califica; se mitiga con este ADR, que explica por qué el proyecto necesita Godot 4.7 |
| Alternativas descartadas | Bajar a Godot 4.5 (obliga a cambiar de motor de física, contra ADR-002, y a repetir todas las mediciones); una versión antigua de Rapier compatible con 4.5 (no probada y con los fallos que ADR-002 midió) |

Tabla: ADR-012. Teclado leído del Input Map por tecla física {#tab:d6-adr-012}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-012. Teclado leído del Input Map por tecla física. 2026-10-23 (sub-fase P3) |
| Estado | Aceptada. Entró en `main` con el pull request #1 (sub-fase P3) |
| Contexto | La guía pide que cada movimiento tenga su acción en el Input Map. Hasta la versión 0.2.0 las teclas eran constantes de `KeyboardInputProvider`. Dos jugadores comparten el teclado y en Godot 4.7 todo el teclado es un solo dispositivo, así que `Input.is_action_pressed` no distingue a quién pertenece la pulsación |
| Decisión | Declarar 18 acciones `kb1_*` y `kb2_*` en el Input Map, con las mismas teclas de antes guardadas como `physical_keycode`. `KeyboardInputProvider` lee las teclas de cada acción con `InputMap.action_get_events` y mira cada una con `Input.is_physical_key_pressed`. El mando sigue con las constantes de `GamepadInputProvider` |
| Consecuencias | Las teclas se ven y se cambian en el editor y no dependen de la distribución del teclado. `ControlsScreen` muestra lo que dice el Input Map. `test_input_map_actions.gd` comprueba que las acciones existen y coinciden con las constantes. Sigue sin haber remapeo dentro del juego (Won't) |
| Alternativas descartadas | `Input.is_action_pressed` (mezcla a los dos jugadores del teclado); dejar las teclas como constantes (no cumple la guía) |

Tabla: ADR-013. Pausa solo en partida local con el árbol en pausa {#tab:d6-adr-013}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-013. Pausa solo en partida local con el árbol en pausa. 2026-10-23/24 (sub-fase P1, commit `07e82af`, pull request #2) |
| Estado | Aceptada |
| Contexto | La guía pide pausa y reinicio en el nivel completo. Hasta la versión 0.2.0, `MatchMenu` decía "La partida sigue: aqui no hay pausa". El plan prohibía `paused` durante la partida (`docs/PLAN.md:251-252`) y la decisión D11 dice "Pausa: solo offline; en online no hay pausa" (`docs/DECISIONS.md:30`) |
| Decisión | En una partida en este PC, sin sesión de red, Esc o Start abren `MatchMenu` y `Main._apply_pause` pone el árbol en pausa (`get_tree().paused`) y congela la hora de la partida (`NetManager.set_clock_frozen`), porque el reloj de la ronda, las reapariciones, los enfriamientos y las trampas se calculan con ella. El menú, los sonidos, la música, `NetManager`, `GameFeel` y `DebugHarness` siguen (`PROCESS_MODE_ALWAYS`). Se añade `Reiniciar ronda` (partida local o anfitrión), con confirmación: `RoundFlow.host_restart_round` vuelve a anunciar `LOADING` con la misma ronda y el mismo nivel, y todos empiezan con 0 % y las vidas completas. En red no hay pausa y el menú dice "En linea la partida no se pausa" |
| Consecuencias | `docs/PLAN.md` anota el cambio junto a la regla que lo prohibía, que sigue valiendo para el *hit-stop* y para las partidas en red. F2 y F3 se leen con la señal `physics_frame` del árbol para que funcionen también en pausa. Lo comprueban `test_pause_clock.gd` (5 pruebas) y el escenario `pause_local`: con la pausa, ningún cuerpo se mueve más de 1 px en 240 ticks y la hora no avanza; al seguir, el jugador vuelve a moverse en 2 ticks o menos; `Reiniciar ronda` deja a todos con 0 % y las vidas completas |
| Alternativas descartadas | Pausa también en red (va contra D11 y RN-17); detener solo la física con `Engine.time_scale` (la regla del proyecto lo reserva a `GameFeel`); pausar el árbol sin congelar la hora de la partida (al seguir saltarían el reloj de la ronda, las reapariciones, los enfriamientos y las trampas) |

Tabla: ADR-014. Las trampas pueden matar {#tab:d6-adr-014}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-014. Las trampas pueden matar. 2026-10-24 (sub-fase P7, pull request #8); en `docs/DECISIONS.md`, ADR-010b |
| Estado | Aceptada |
| Contexto | Caer en una trampa castigaba muy poco (10 a 15 %), y en el juego de referencia casi todas las trampas matan. El plan decía que "una trampa nunca mata por sí sola" |
| Decisión | Decisión de Erick, un término medio ("mixto"): la lava, los dos láseres y las paredes que aplastan matan al tocarlos (`Trap.LETHAL_KINDS`); los pinchos, la sierra y la bola de pinchos hacen 35, 30 y 40 % y lanzan más, de modo que sacan del nivel a partir de un 80 % aproximado y nunca con menos del 30 %. El PC de la víctima detecta el toque pero no predice el lanzamiento; el anfitrión lo valida y decide el KO (`MatchReferee.host_trap_ko`, causa `KoCause.TRAP`) |
| Consecuencias | `Protocol.VERSION` sube a 24. El KO se acredita a quien golpeó a la víctima hace poco, como cualquier KO. El escudo no salva de una trampa mortal. Las paredes avisan antes de cerrarse: los dientes parpadean en rojo y tiemblan, y el hueco se marca en rojo. Lo comprueban `test_trap_lethal.gd` y los escenarios de trampas del gate |
| Alternativas descartadas | Mantener la regla del plan, en la que ninguna trampa mata; que todas maten, como en el juego de referencia |

Tabla: ADR-015. Los guardianes cambian de fase con el tiempo y castigan más {#tab:d6-adr-015}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-015. Los guardianes cambian de fase con el tiempo y castigan más. 2026-10-25 (sub-fase P8a, pull request #9); en `docs/DECISIONS.md`, ADR-010c |
| Estado | Aceptada |
| Contexto | Erick pidió jefes mejorados: más castigo y fases según el tiempo. El pedido se partió en dos sub-fases, también por decisión suya: P8a (fases, castigo y avisos) y P8b (ataque nuevo, ADR-016) |
| Decisión | Los guardianes del tema Jefes (mapas 160 a 163) pasan por tres fases según la hora de la ronda: de 0 a 40 s, de 40 a 80 s y desde 80 s (`MechBoss.get_stage_at`, `MechGuardian.stage_ms` = 40000). Cada fase va más rápida (la vuelta dura 1, 0,85 y 0,7 veces `period_ms`), lleva los ojos y un aura del color de la fase y se anuncia con un destello y un rugido. Sus golpes castigan de 25 a 30 % y no matan al tocarlos: sacan del nivel desde un 75 % aproximado y nunca con menos del 30 %. Mientras avisa, cada guardián marca en rojo dónde va a pegar |
| Consecuencias | Todo sigue siendo función pura de la hora de la ronda (`get_stage_at`, `get_turn_at`): el anfitrión y los clientes calculan lo mismo sin enviar nada. `Protocol.VERSION` sube a 25 porque una build anterior calcularía otro patrón. Una fase empieza con la primera vuelta que arranca a partir de su hora, así que la fase 3 puede llegar una vuelta más tarde (a los 80,8 s con 4000 ms). Los avisos duran lo mismo en todas las fases. El golpe de un guardián aturde como el de un jugador (hasta 1,2 s) |
| Alternativas descartadas | Aturdir con el tope de 0,3 s de las trampas fijas: con ese tope nadie lanzado de lado salía del nivel |

Tabla: ADR-016. Un ataque nuevo por guardián, mortal en la fase 3 {#tab:d6-adr-016}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-016. Un ataque nuevo por guardián, mortal en la fase 3. 2026-10-25 (sub-fase P8b, pull request #12); en `docs/DECISIONS.md`, ADR-010d |
| Estado | Aceptada |
| Contexto | Segunda parte del pedido de jefes mejorados (ADR-015): cada guardián del trono necesitaba un ataque nuevo, con aviso, que pudiera costar la vida |
| Decisión | Desde la fase 2, las vueltas impares del patrón son del ataque nuevo (`MechBoss.is_new_attack_at`): lluvia de rocas del Portero (cuadros rojos en el suelo 900 ms antes), tajo bajo de la Armadura (franja roja baja 700 ms antes; se esquiva saltando), bomba gigante del Bufon (doble de radio, círculo rojo mientras vuela) y rayo de los ojos del Trono a la altura del pecho (línea roja 900 ms antes). En la fase 2 castiga como el ataque de siempre; en la fase 3 mata al tocarlo (`MechBoss.is_lethal_at`, que redefine `Trap.is_lethal_at`). El ataque de siempre nunca mata |
| Consecuencias | Matar depende de la hora del toque: el PC de la víctima no predice el lanzamiento de un toque mortal y el anfitrión decide el KO con la hora del aviso (`MatchReferee.host_trap_ko`, `KoCause.TRAP`). El escudo no salva. `Protocol.VERSION` sube a 26. Lo comprueban `test_boss_attacks.gd` (9 pruebas), el escenario `boss_attacks` y el par de red `boss_attacks/lethal_client` |
| Alternativas descartadas | `docs/DECISIONS.md` no registra alternativas para esta decisión |

Tabla: ADR-017. Las partidas se encadenan sin volver a la sala {#tab:d6-adr-017}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-017. Las partidas se encadenan sin volver a la sala. 2026-10-26 (sub-fase P10, pull request #14); en `docs/DECISIONS.md`, ADR-011 |
| Estado | Aceptada |
| Contexto | Pedido de Erick: "partidas que se encadenan al siguiente nivel sin volver al menú, con cada jugador apareciendo cerca de donde quedó" |
| Decisión | Al acabar una partida (`MATCH_END`, con los resultados y la ceremonia de siempre), el anfitrión no vuelve a la sala: empieza la partida siguiente en el nivel siguiente (el de la regla de la sala o, sin ella, el siguiente de la lista) con los mismos jugadores. Cada uno aparece en el punto de aparición libre más cerca de su sitio a lo ancho del nivel anterior (`RoundFlow.get_carried_spawn`). Se vuelve a la sala si quedan menos jugadores de los necesarios o si alguien lo pide con `Salir al lobby` (`host_end_match` con `to_lobby`) |
| Consecuencias | Lo decide el anfitrión y los clientes siguen lo que anuncia, así que el protocolo no cambia. `RoundFlow.chain_matches` lo enciende `Main` al jugar; con `--scenario` queda apagado salvo que el escenario lo encienda, porque 24 escenarios esperan volver a la sala. El final oculto, que sale al volver a la sala, sale cuando se vuelve a ella. Lo comprueban `test_chained_matches.gd` (3 pruebas) y el escenario `chained_matches` |
| Alternativas descartadas | `docs/DECISIONS.md` no registra alternativas para esta decisión |

Tabla: ADR-018. Arte definitivo dibujado por código, con dos fuentes libres y los iconos de Kenney {#tab:d6-adr-018}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-018. Arte definitivo dibujado por código, con dos fuentes libres y los iconos de Kenney. Rumbo fijado el 2026-10-24; sub-fases 10a a 10j (2026-10-27 y 2026-10-28); registrado el 2026-12-04 |
| Estado | Aceptada |
| Contexto | Hasta la versión 1.0.0 todos los temas usaban la misma piel lisa y los títulos pedían Impact al sistema. El plan preveía packs de Kenney, jsfxr y una herramienta de imagen con IA; el 2026-10-24 Erick fijó «todo por código, sin IA». Los fondos debían seguir oscuros por el contraste de RNF-05 |
| Decisión | Piel de plataforma y paisaje con paralaje por tema, dibujados por código y sin azar (`src/levels/skins/`, `src/fx/*_backdrop.gd`, `ThemeScenery`); Anton y Barlow SemiBold (SIL OFL 1.1) en `assets/fonts/`; 27 iconos de Kenney Input Prompts (CC0) en una imagen; logo y siluetas de armas por código |
| Consecuencias | Se ve igual en cualquier PC; licencias en el zip, en `CREDITOS` y en `CREDITS.md`; contraste de 3:1 o más y p95 de 2,27 a 2,52 ms por frame en el PC de referencia; sin arte para los temas sin mapas |
| Alternativas descartadas | Imágenes con IA; packs de texturas de terceros; Impact del sistema; un PNG por icono |

Tabla: ADR-019. La versión 2.0.0 conserva la rotación de niveles y no añade campaña, progreso ni récords {#tab:d6-adr-019}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-019. La versión 2.0.0 conserva la rotación de niveles y no añade campaña, progreso ni récords. 2026-12-04 |
| Estado | Aceptada por el equipo; su aceptación frente a la guía queda a criterio del docente |
| Contexto | La Tabla 4 de la guía del parcial final pide tres niveles con desbloqueo y dificultad creciente, `Continuar`, progreso guardado y tabla de puntuaciones, propios de un juego de un jugador. Super Stick Brawl es un juego de lucha para 2 a 4 jugadores con 60 niveles elegidos en la sala y partidas encadenadas |
| Decisión | No se construye una campaña: se conserva la rotación de la versión 1.0.0 y `user://settings.cfg` sigue guardando ajustes y progreso narrativo. Cada requisito no cumplido se declara en la sección 1.9 (D-03 a D-06) y como *Won't* en 3.2.3 |
| Consecuencias | Se entrega el juego diseñado, probado y documentado; el criterio B1 puede bajar (R-16); tabla de puntuaciones y recorrido de los Jefes en orden quedan como trabajo futuro |
| Alternativas descartadas | Una campaña sobre los mapas de Jefes con desbloqueo y récords (un modo nuevo sin probar); presentar la rotación como progresión (afirmación falsa) |

Tabla: ADR-020. La introducción completa sale solo la primera vez; la historia se repite en el mural de la sala {#tab:d6-adr-020}

| Campo | Contenido |
|---|---|
| ID, título y fecha | ADR-020. La introducción completa sale solo la primera vez; la historia se repite en el mural de la sala. Introducción desde L1 (2026-10-19); decisión de no cambiarla, 2026-12-04 |
| Estado | Aceptada por el equipo; su aceptación frente a la guía queda a criterio del docente |
| Contexto | La introducción (16 s de escena) sale la primera vez que se abre el juego (`intro_seen`). La revisión del parcial anterior lo señaló (G1-02) y la guía del parcial final pide la historia en cada partida nueva |
| Decisión | Se mantiene. La historia se ve en cada vuelta a la sala con el mural `CrownLoop` (bucle de 9 s), en la ceremonia de cada partida con ganador, en el fondo de cada tema y en el final oculto. El juego no se modifica |
| Consecuencias | Las partidas encadenadas no se retrasan; si se considera que falta el elemento Historia, la guía prevé 0,0 en build y sustentación (D-02) |
| Alternativas descartadas | Mostrar la introducción, que se puede saltar, al empezar cada partida nueva |


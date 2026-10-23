# Hechos A1: reglas y jugador

Inventario de hechos del repositorio para el GDD (cap. 2), los requisitos (cap. 3) y el manual de usuario (cap. 7).
No va en el PDF. Cada dato lleva su fuente (`ruta:línea`, o el archivo de datos `.tres`).

- Base: commit `76e0963` (2026-10-21, "chore(release): version 0.2.0") más los cambios sin commit de la sub-fase P3
  (`project.godot` sección `[input]`, `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd`,
  `tests/unit/test_input_map_actions.gd`). Inventario hecho el 2026-10-23 leyendo el árbol de trabajo.
- Versión del proyecto: `config/version="0.2.0"` (`project.godot:14`). Escena principal:
  `res://src/game/main.tscn` (`project.godot:15`).
- Unidades: 1 tick = 1/120 s (`physics/common/physics_ticks_per_second=120`, `project.godot:157`). "px" = píxeles del
  mundo (resolución base 1920 x 1080, `project.godot:38-39`). Gravedad: `project.godot` no fija
  `physics/2d/default_gravity`, así que vale el valor por defecto de Godot, 980 px/s²; el código lo lee con ese
  respaldo (`src/combat/combat_authority.gd:657`) y calibra el knockback con `BASE_GRAVITY = 980.0`
  (`src/combat/knockback.gd:24`).

## 1. Modos de juego y flujo de pantallas

### 1.1 Modos de juego

| Modo | Cómo se entra en el build | Fuente |
|---|---|---|
| Local (mismo PC, hasta 4 jugadores: 2 teclados + mandos) | Es lo que abre el juego: una sesión local en la sala `LOCAL` del vestíbulo jugable (`ArenaLobby`) | `src/game/main.gd:47-50`, `main.gd:218-229` (`open_menu` llama a `start_local_game`), `src/input/input_router.gd:11-13` |
| Red local: crear partida | Meterse (quieto 0,4 s) en la caja `CREAR PARTIDA` de la sala `ONLINE`; a los 0,3 s este PC pasa a hostear y se anuncia en la red local | `src/lobby/arena_lobby.gd:35-38`, `arena_lobby.gd:76` (`DWELL_TICKS = 48`), `arena_lobby.gd:80` (`HOST_DELAY_TICKS = 36`), `arena_lobby.gd:1288` (`_host_from_box`) |
| Red local: buscar partida | Meterse en la caja `BUSCAR PARTIDA`; busca 4 s (`SEARCH_TICKS = 480`) una partida en el lobby y con hueco y se une a la primera | `arena_lobby.gd:32-34`, `arena_lobby.gd:72-73`, `arena_lobby.gd:1259` (`_search_from_box`) |
| Red por IP | Golpear la caja `UNIRSE POR IP` (abre `JoinOverlay`: campos `Direccion` y `Puerto`) | `arena_lobby.gd:39-42`, `arena_lobby.gd:1038` (`_on_join_ip_crate`), `src/lobby/join_overlay.gd:1-30` |
| Internet (Epic Online Services) | Golpear la caja `INTERNET` (abre `CodeOverlay`: `Crear partida`, o código de 6 letras y números + `Unirse`). Si la extensión EOS no está cargada, la caja dice `SIN EOS EN ESTA BUILD` | `arena_lobby.gd:138-146`, `arena_lobby.gd:1054-1063` (`_on_internet_crate`), `src/lobby/code_overlay.gd:1-30` |
| Arranque por argumentos (pruebas y `host.cmd`/`join.cmd`) | `--host [--port=N] [--bind=IP]`, `--join=IP [--port=N]`, `--quick[=N]`, `--level=N`; `--classic-menu` abre el menú y el lobby de paneles antiguos | `src/game/main.gd:10-18`, `main.gd:194-205` (`start_from_args`), `play.cmd:4-6` |

- Puerto por defecto: `DEFAULT_PORT = 24565` (`src/net/protocol.gd:11`). Máximo de jugadores por sesión:
  `MAX_PLAYERS = 4` (`protocol.gd:23`).
- Una partida = una ronda: `rounds_per_match = 1` ("el modo por rondas queda fuera de v1",
  `src/game/round_flow.gd:18`, `round_flow.gd:52`).

### 1.2 Pantallas que existen en el build

Todo cuelga de la única escena `src/game/main.tscn` (nodo raíz `Main`; hijos `InputRouter`, `DeviceJoin`, `World`
con `LevelSlot`/`Players`/`Entities`/`Fx`, `SpawnManager`, `LevelLoader`, `RoundFlow`, `CombatAuthority`,
`RagdollRelay`, `WeaponAuthority`, `CameraRig`, `UI` (`CanvasLayer`): `src/game/main.tscn:14-54`). Las pantallas
son nodos creados por código bajo `Main/UI`.

| Pantalla (texto visible) | Clase / nodo | Cuándo se ve | Fuente |
|---|---|---|---|
| Introducción muda (16 s, termina con el título `SUPER STICK BRAWL`) | `IntroOverlay` | La primera vez en este PC (`progress/intro_seen == 0`), nunca con `--scenario`, `--quick`, `--host`, `--join`, `--no-intro` | `src/ui/intro_overlay.gd:1-21`, `src/lobby/arena_lobby.gd:91`, `arena_lobby.gd:429-447` |
| Sala de entrada (vestíbulo jugable): salas `LOCAL` y `ONLINE` con cajas `COLOR`, `NIVEL`, `BUSCAR PARTIDA`, `CREAR PARTIDA`, `UNIRSE POR IP`, `INTERNET` y la puerta entre salas | `ArenaLobby` (`Main/ArenaLobby`), `ArenaRoom`, `LobbyCrate`, `LobbyBox`, `LobbyDoor` | Con sesión abierta y fase `LOBBY` (es el lobby del juego) | `arena_lobby.gd:1-56`, `arena_lobby.gd:605-618` (`_sync_room`) |
| Mural del lore (bucle mudo en la pared de la sala local) | `CrownLoop` | Siempre en la sala local | `src/lobby/crown_loop.gd:1-8`, `arena_lobby.gd:319-326` |
| Menú de la sala (`MENU`) | `LobbyMenu` | Esc, o Start de un mando que ya maneja a un jugador, en la sala | `src/lobby/lobby_menu.gd:1-17` |
| Opciones (`OPCIONES`) | `Options` (`OptionsScreen`) | Desde `LobbyMenu`, `MatchMenu` o `MainMenu` | `src/ui/options.gd:1-16`, `options.gd:94` |
| Controles (`CONTROLES`) | `ControlsScreen` | Fila `Controles` de Opciones | `src/ui/controls_screen.gd:1-20` |
| Unirse por IP (`UNIRSE POR IP`) | `JoinOverlay` | Caja `UNIRSE POR IP` | `src/lobby/join_overlay.gd` |
| Jugar por internet (`JUGAR POR INTERNET`) | `CodeOverlay` | Caja `INTERNET` | `src/lobby/code_overlay.gd` |
| Cuenta atrás `3`, `2`, `1`, `¡YA!` y `FIN DE RONDA` | `CountdownOverlay` (lo crea `FxRig`) | `COUNTDOWN`, inicio de `PLAYING` y `ROUND_END` | `src/ui/countdown_overlay.gd:1-20`, `src/fx/fx_rig.gd:191` |
| HUD de la partida | `Hud` (+ `AbilityHudView`, `AmmoHud`) | `COUNTDOWN`, `PLAYING`, `ROUND_END` | `src/ui/hud.gd:1-15`, `hud.gd:383-386` |
| Menú de la partida (`MENU`, nota "La partida sigue: aqui no hay pausa") | `MatchMenu` | Esc o Start de cualquier mando en `COUNTDOWN`, `PLAYING`, `ROUND_END` | `src/ui/match_menu.gd:1-16`, `match_menu.gd:36`, `src/game/main.gd:507-513` |
| Resultados: `GANADOR` + nombre y ceremonia de la corona; `EMPATE`; `FIN DE LA PARTIDA` | `ResultsOverlay` + `CrownCeremony` | Fase `MATCH_END` | `src/ui/results_overlay.gd:1-18`, `results_overlay.gd:108`, `src/fx/crown_ceremony.gd:1-6` |
| Final oculto mudo (15 s) | `EndingOverlay` | Al volver al lobby tras la 10.ª victoria de este PC; después, golpeando la corona sin rótulo de la sala local | `src/ui/ending_overlay.gd:1-15`, `src/lobby/lore_progress.gd:1-13` |
| Ayuda en pantalla (texto de controles arriba a la izquierda) | `DebugOverlay` | En partida (no en el lobby ni en `MATCH_END`) si Opciones > `Ayuda en pantalla` = Si | `src/game/main.gd:503-506`, `src/ui/debug_overlay.gd:1-20` |
| Datos de red | `NetDebugOverlay` | F3, en cualquier pantalla | `src/ui/net_debug_overlay.gd:1-6`, `main.gd:162-163` |
| Panel de análisis (teoría de decisiones), 5 páginas | `AnalysisPanel` | F2, en cualquier pantalla | `src/ui/analysis_panel.gd:1-14`, `main.gd:165-166` |
| Menú principal clásico (`SUPER STICK BRAWL`: `Jugar en este PC`, `Crear partida`, `Unirse por IP` + campos `IP`/`Puerto`, `Opciones`, `Salir`) | `MainMenu` | **Solo con `--classic-menu` o en escenarios de prueba**: en el juego normal no se ve | `src/ui/main_menu.gd:1-80`, `main.gd:70-72`, `docs/STATUS.md:1876-1879` |
| Lobby de paneles clásico (`Empezar  (F5 o Y)`, `Volver al menu`) | `Lobby` | Solo con `--classic-menu` (con la sala, `_lobby.visible` es siempre falso) | `src/ui/lobby.gd:1-14`, `lobby.gd:96-97`, `main.gd:500` |

No existe pantalla de créditos en el código (`grep` de "creditos/credits" en `src/` solo da `_ko_credits`). Es la
tarea pendiente P2. Tampoco existe pausa real (pendiente P1): `MatchMenu` lo dice en su nota (`match_menu.gd:36`).

### 1.3 Fases de la partida (`MatchState.Phase`)

`LOBBY -> LOADING -> COUNTDOWN -> PLAYING -> ROUND_END -> (LOADING | MATCH_END) -> LOBBY`
(`src/autoload/match_state.gd:28-42`). Las decide `RoundFlow` en el anfitrión (en local, este PC es su propio
anfitrión) y las anuncia con el evento `MATCH_PHASE` (`match_state.gd:1-8`, `src/game/round_flow.gd:1-16`).
Señal: `MatchState.phase_changed(phase, previous)` (`match_state.gd:45`).

### 1.4 Transiciones de pantalla y lo que las produce

| De | A | Evento / tecla | Archivo y función |
|---|---|---|---|
| Arranque | Sala `LOCAL` (+ introducción la 1.ª vez) | Sin argumentos: `open_menu()` con la sala activa abre una sesión local | `src/game/main.gd:194-205` (`start_from_args`), `main.gd:218-229` (`open_menu`), `src/lobby/arena_lobby.gd:360-361` (`should_show_intro`/`show_intro` en `_ready`) |
| Introducción | Sala | Cualquier tecla, botón del ratón o del mando (`skip`), o fin de los 16 s | `src/ui/intro_overlay.gd:687-705` (`_input`, `skip`), `intro_overlay.gd:716-721` (`_close`), `arena_lobby.gd:450-454` (`_on_intro_closed`: guarda `intro_seen = 1`) |
| Sala (sin jugador) | Sala (con jugador) | Unirse: KB1 cualquiera de W A S D Espacio F Q o clic izq./der.; KB2 flechas, Enter, Ctrl, C, V, B, N; mando A, Start o cruceta (o stick izquierdo empujado tras verse en reposo) | `src/input/device_join.gd:84-111`, `device_join.gd:389-428` (`_input_arena`, `_note_stick`), `device_join.gd:450-453` (`_process_arena` -> `join_device`) |
| Sala (con jugador) | Sala (sin él) | Mantener 0,7 s (`ARENA_LEAVE_HOLD_TICKS = 84`) Tab (KB1), Retroceso (KB2) o Back (mando); o `LobbyMenu` > `Salir de la sala` | `device_join.gd:112-116`, `device_join.gd:454-475`, `src/lobby/lobby_menu.gd:387-391` (`_on_leave_room`), `arena_lobby.gd:1379-1380` |
| Sala | `LOADING` (partida) | "Elimina a un amigo": con 2 jugadores o más, cuando el % de uno llega a `ELIMINATION_PERCENT = 50.0` el anfitrión lo elimina (evento `LOBBY_KO`) y a los `START_DELAY_MS = 500` llama a `RoundFlow.host_start_match` | `arena_lobby.gd:12-18`, `arena_lobby.gd:96-98`, `arena_lobby.gd:578-594` (`host_eliminate`), `arena_lobby.gd:690-721` (`_host_step`, `_host_start_match`) |
| `LOADING` | `COUNTDOWN` | Todos los PC avisan "nivel cargado" (`LEVEL_LOADED`) o pasan `LOAD_TIMEOUT_MS = 10000` (al que falte se le echa con `load_timeout`) | `round_flow.gd:39`, `round_flow.gd:200-214` (`_step_loading`), `round_flow.gd:229-238` (`_begin_countdown`) |
| `COUNTDOWN` | `PLAYING` | Cada PC, cuando su reloj de red llega a `start_time_ms` (= ahora + `COUNTDOWN_MS = 3000`) | `round_flow.gd:38`, `src/autoload/match_state.gd:124-130` (`_physics_process`) |
| `PLAYING` | `ROUND_END` | Ronda decidida por vidas (tras `END_PAUSE_MS = 700`) o tiempo agotado (en el acto) | `src/game/match_referee.gd:348-378` (`host_step`), `match_referee.gd:378-389` (`_host_time_out`), `round_flow.gd:147-159` (`host_end_round`) |
| `ROUND_END` | `MATCH_END` | A los `round_end_ms = 3000` (como `rounds_per_match = 1`, siempre va a `MATCH_END`) | `round_flow.gd:54`, `round_flow.gd:93-98` |
| `MATCH_END` | `LOBBY` (sala) | A los `match_end_ms = 3000`; nadie queda "listo" | `round_flow.gd:55`, `round_flow.gd:99-101`, `round_flow.gd:253-255` (`_enter_lobby`) |
| Sala (`LOBBY`) | Final oculto | Al volver a `LOBBY` con la 10.ª victoria contada y el final sin ver (`ending_due`) | `src/lobby/lore_progress.gd:36-59`, `arena_lobby.gd:330` (conexión), `arena_lobby.gd:469-476` (`show_ending`) |
| Final oculto | Sala | Cualquier tecla/botón o fin de los 15 s; guarda `ending_seen = 1` y añade la corona sin rótulo a la sala | `src/ui/ending_overlay.gd:9-15`, `arena_lobby.gd:479-485` (`_on_ending_closed`) |
| Partida (`COUNTDOWN`/`PLAYING`/`ROUND_END`) | `MatchMenu` | Esc (`OPEN_KEY = KEY_ESCAPE`) o Start (`OPEN_PAD_BUTTON = JOY_BUTTON_START`) de cualquier mando | `src/ui/match_menu.gd:33-34`, `match_menu.gd:147-153` (`_unhandled_input`) |
| `MatchMenu` | Partida | `Seguir`, Esc, B o Start | `match_menu.gd:116`, `match_menu.gd:155-166` |
| `MatchMenu` | `MATCH_END` corto (1 s) y sala, para todos | `Salir al lobby` + `Si, salir` (anfitrión o partida en este PC) | `match_menu.gd:39`, `src/game/main.gd:658-668` (`_on_match_menu_leave`), `main.gd:64` (`LEAVE_MATCH_END_MS = 1000`) |
| `MatchMenu` | Sala local propia | `Salir de la partida` + `Si, salir` (cliente): deja la sesión | `match_menu.gd:40`, `main.gd:667` -> `main.gd:280-290` (`leave_to_menu`) -> `main.gd:753-776` (`_on_session_ended`) -> `open_menu` |
| `LobbyMenu` | Opciones | `Opciones` | `lobby_menu.gd:127`, `lobby_menu.gd:375-377` (`_on_options`) |
| `LobbyMenu` | Sala local | `Cerrar la partida` (anfitrión en red) o `Salir de la partida` (cliente) + `Si, salir` | `lobby_menu.gd:10-11`, `arena_lobby.gd:1384-1385` (`_on_leave_session`) |
| `LobbyMenu` | Cierre del juego | `Salir del juego` + `Si, salir` | `lobby_menu.gd:12`, `arena_lobby.gd:1388-1389` (`_on_quit`: `get_tree().quit()`) |
| Opciones | Controles | Fila `Controles` | `src/ui/options.gd:120-123` |
| Opciones / Controles | Pantalla anterior | `Volver`, Esc o B (Controles también Enter o A); al salir de Opciones se guarda | `options.gd:12-15`, `options.gd:313-323`, `src/ui/controls_screen.gd:13` |
| Sesión de red | Sala local | Fin de sesión no pedido (el anfitrión cerró, otra versión, partida ya empezada, carga lenta, expulsado); la sala dice el motivo y "HAS VUELTO A TU SALA" | `arena_lobby.gd:164-171` (`REASON_TEXTS`), `arena_lobby.gd:156`, `arena_lobby.gd:672-685` (`_on_session_ended`) |

### 1.5 Menús y sus entradas exactas

`LobbyMenu` (título `MENU`; `src/lobby/lobby_menu.gd:35-48`):

| Entrada | Cuándo se ve | Qué hace |
|---|---|---|
| `Seguir` | Siempre | Cierra el menú |
| `Opciones` | Siempre | Abre `Options` |
| `Salir de la sala` | Si quien abrió el menú maneja a un jugador | Da de baja a ese jugador (con Esc cuenta el de KB1 o, si no hay, el de KB2: `lobby_menu.gd:285-292`) |
| `Cerrar la partida` / `Salir de la partida` | Solo con sesión de red (anfitrión / cliente) | Pide confirmar ("La partida se cierra para todos y cada uno vuelve a su sala." / "Dejas la partida y vuelves a tu sala.") |
| `Salir del juego` | Siempre | Pide confirmar ("Se cierra el juego.") |
| Confirmación | — | `No, seguir aqui` (con el foco) / `Si, salir` |

Fuente de visibilidad: `lobby_menu.gd:264-271` (`_refresh_entries`).

`MatchMenu` (título `MENU`; `src/ui/match_menu.gd:35-47`): `Seguir`, `Opciones`, `Salir al lobby` (anfitrión o
local) o `Salir de la partida` (cliente); confirmación `No, seguir jugando` / `Si, salir`, con los textos
"La partida termina para todos y se vuelve al lobby." / "Dejas la partida y vuelves al menu principal.". Mientras
está abierto los jugadores de este PC no reciben entrada (`InputRouter.suspended`, `src/game/main.gd:418-423`) y la
partida sigue.

`Options` (título `OPCIONES`; filas en este orden: `Settings.KEYS` + 3 filas, `src/ui/options.gd:105-108`):

| Fila (texto) | Clave | Tipo y rango | Paso | Defecto | Fuente |
|---|---|---|---|---|---|
| `Volumen general` | `master_volume` | entero 0-100 (bus `Master`) | 5 | 80 | `options.gd:32`, `options.gd:47`, `src/core/settings.gd:64`, `settings.gd:116-120` |
| `Volumen de efectos` | `sfx_volume` | entero 0-100 (bus `SFX`) | 5 | 100 | `options.gd:33`, `settings.gd:65` |
| `Volumen de musica` | `music_volume` | entero 0-100 (bus `Music`) | 5 | 70 | `options.gd:34`, `settings.gd:66` |
| `Pantalla completa` | `fullscreen` | interruptor Si/No | — | No | `options.gd:35`, `settings.gd:67` |
| `Sincronizacion vertical` | `vsync` | interruptor | — | Si | `options.gd:36`, `settings.gd:68` |
| `Sacudida de pantalla` | `screen_shake` | entero 0-100 | 10 | 100 | `options.gd:37`, `options.gd:50`, `settings.gd:69` |
| `Ayuda en pantalla` | `show_help` | interruptor | — | Si | `options.gd:38`, `settings.gd:70` |
| `Brillo (glow)` | `glow` | interruptor | — | Si | `options.gd:39`, `settings.gd:71` |
| `Zona muerta del mando` | `pad_deadzone` | entero 10-50 | 5 | 25 | `options.gd:40`, `options.gd:51`, `settings.gd:72`, `settings.gd:87` |
| `Calibrar mando` | `calibrate_pad` (no es ajuste) | acción: toma el reposo de los sticks | — | — | `options.gd:27`, `options.gd:41`, `options.gd:56-59` |
| `Controles` | `controls` (no es ajuste) | abre `ControlsScreen` | — | — | `options.gd:26`, `options.gd:42` |
| `Volver` | `back` | cierra (y guarda) | — | — | `options.gd:24`, `options.gd:43` |

Fuera de la lista, a la derecha y solo con ratón: campo `Nombre` (placeholder `Jugador 1`, `options.gd:70-71`) y
selector `Director de armas (anfitrion)` con los modos `Azar`, `Bayes`, `Wald`, `Maximax`, `Hurwicz`, `Savage`,
`Laplace`, `Posibilidad` (clic izquierdo = siguiente, derecho = anterior; `options.gd:77`, `options.gd:487-525`,
`src/weapons/weapon_director.gd:32-41`). Los porcentajes se muestran como `<  N  >` y los interruptores como
`Si`/`No` (`options.gd:288-291`). Navegación: arriba/abajo cambia de fila, izquierda/derecha cambia el valor,
Enter/Espacio/A alterna, Esc/B sale, clic izquierdo sube o alterna y clic derecho baja (`options.gd:8-14`). Cada
cambio se aplica al momento (`Settings.set_value`) y se guarda al salir (`options.gd:15`, `options.gd:320-323`).

`ControlsScreen` (título `CONTROLES`, solo lectura): columnas `Teclado 1 + raton`, `Teclado 2`, `Mando`; filas
`Mover`, `Apuntar`, `Saltar`, `Atacar`, `Bloquear`, `Lanzar`, `Habilidad`, `Menu`; nota "Bajar de una plataforma:
abajo + saltar     Golpe fuerte: mantener atacar y soltar" (`src/ui/controls_screen.gd:25-52`, `controls_screen.gd:95`).
Tras P3 las teclas de teclado se leen del Input Map (`KeyboardInputProvider.get_action_keys`,
`controls_screen.gd:236-261` en el árbol de trabajo); el menú, de `MatchMenu.OPEN_KEY` y `OPEN_PAD_BUTTON`.

### 1.6 Textos de la sala de entrada

Rótulos (`src/lobby/arena_lobby.gd:111-162`): `LOCAL`, `TU PARTIDA`, `PARTIDA DE %s`, `ONLINE`, `ONLINE >`,
`< LOCAL`, `JUGAR ONLINE` / `METETE EN UNA CAJA`, `MUEVETE PARA ENTRAR` / `CON DOS JUGADORES, ELIMINA A UN AMIGO
PARA EMPEZAR`, `FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`, `ELIMINA A UN AMIGO PARA EMPEZAR` / `PEGALE HASTA EL
%d %%`, `ELIMINADO` / `EMPIEZA LA PARTIDA`, `NIVEL` (con "GOLPE FUERTE: OTRA LISTA"), `COLOR`. La caja `NIVEL` solo
responde a los jugadores del anfitrión ("SOLO EL ANFITRION"): un golpe normal pasa a la opción siguiente de la lista
de mapas y un golpe fuerte a la lista siguiente; `COLOR` da el siguiente color libre ("NO HAY OTRO LIBRE" si no
queda) (`arena_lobby.gd:19-25`, `arena_lobby.gd:990-1018`). Sobre la cabeza de cada jugador de la sala se dibuja su
% (`arena_lobby.gd:104`, `arena_lobby.gd:923-932`).

## 2. Reglas

| Regla | Valor exacto | Fuente |
|---|---|---|
| Vidas por jugador | `DEFAULT_STOCKS = 3` (argumento `--stocks=N`, recortado a 1-99) | `src/core/match_rules.gd:14`, `src/game/match_referee.gd:126-130`, `src/net/protocol.gd:59` (`MAX_STOCKS = 99`) |
| Límite de tiempo de la ronda | `DEFAULT_TIME_LIMIT_S = 300` (5:00; `--time-limit=S`, 0 = sin límite) | `match_rules.gd:15`, `match_referee.gd:131` |
| % de daño | Empieza en 0 en cada vida; se guarda en décimas; tope 999,9 % (`MAX_PERCENT_TENTHS = 9999`) | `src/autoload/match_state.gd:10-14`, `match_state.gd:228-232`, `protocol.gd:40-42`, `src/combat/combat_authority.gd:656` |
| Zona de muerte (KO) | Pierde una vida el jugador cuya cadera (`Stickman.get_center()`, centro del segmento `HIP`) sale de `Level.blast_rect`. Por defecto `Rect2(-1260, -1000, 2520, 1680)`; en mapas generados, geometría + 600 px a los lados, 700 arriba y 600 abajo | `src/levels/level.gd:66-67`, `src/stickman/stickman.gd:1467-1469`, `src/levels/level_def.gd:18-20`, `level_def.gd:137-145`, `match_referee.gd:201-222` (`_report_own_kos`) |
| Márgenes válidos de la zona de muerte | 300-700 px a los lados y abajo; 500-1000 px arriba | `level.gd:28-34` |
| Respaldo del anfitrión | KO si lo ve fuera de la zona `OUTSIDE_FALLBACK_MS = 1000` sin aviso, o si no recibe datos `SILENCE_FALLBACK_MS = 3000` | `match_rules.gd:19-22`, `match_referee.gd:399-431` (`_host_check_fallbacks`) |
| Reaparición | A los `RESPAWN_DELAY_MS = 1500`, en el punto de aparición más alejado de los demás, con 0 % | `match_rules.gd:16-17`, `match_rules.gd:101-119` (`pick_farthest_spawn`), `match_referee.gd:435-461` (`_host_respawn_due`) |
| Invencibilidad al reaparecer | `INVINCIBLE_MS = 2000`; el anfitrión descarta los golpes (`Discard.INVINCIBLE`) y el jugador parpadea (`InvincibleBlink`) | `match_rules.gd:18`, `match_referee.gd:458-461`, `combat_authority.gd:67-68`, `src/fx/invincible_blink.gd:1-3` |
| Sin vidas | Queda eliminado hasta la ronda siguiente; su panel del HUD dice `ELIMINADO` | `match_rules.gd:8`, `src/ui/hud.gd:7`, `hud.gd:48` |
| Crédito del KO | A quien dio el último golpe confirmado a esa vida en los últimos `KO_CREDIT_WINDOW_MS = 5000` | `match_rules.gd:23-24`, `match_rules.gd:122-130` (`credit_ko`) |
| Rondas por partida | 1 (`rounds_per_match = 1`) | `src/game/round_flow.gd:18`, `round_flow.gd:52` |
| Victoria por vidas | La ronda acaba cuando queda uno con vidas (gana ese) | `match_rules.gd:9`, `match_rules.gd:45-58` (`is_decided`, `get_last_standing`) |
| Victoria por tiempo | Al llegar a 0:00 gana quien tenga más vidas; a igualdad, el de menor %; si empatan en las dos cosas, nadie | `match_rules.gd:9-10`, `match_rules.gd:61-89` (`pick_time_winner`) |
| Empate | Sin ganador (tiempo empatado, o todos sin vidas a la vez): resultados dicen `EMPATE`; si se cerró a mano (`Salir al lobby`), `FIN DE LA PARTIDA` | `src/ui/results_overlay.gd:16-18`, `results_overlay.gd:136` |
| Derrota | Quedarse sin vidas, o no ganar la ronda | `match_rules.gd:8-10` |
| Partida de un solo jugador (solo `--quick`/pruebas) | No termina por "queda uno": acaba al quedarse sin vidas o por tiempo, y no la gana nadie | `match_rules.gd:11-12` |
| Mínimo de jugadores | `DEFAULT_MIN_PLAYERS = 2`; en la sala, la eliminación también exige 2 o más | `round_flow.gd:40`, `round_flow.gd:114-115`, `src/lobby/arena_lobby.gd:581`, `arena_lobby.gd:706` |
| Máximo de jugadores | 4 por sesión; como mucho 2 de teclado por PC | `protocol.gd:23`, `src/input/input_router.gd:11-13` |
| Listo para empezar | En la sala no hace falta marcar "listo" (`require_ready = false`) | `round_flow.gd:49-51`, `arena_lobby.gd:271-273` |
| Pausa tras el KO decisivo | `END_PAUSE_MS = 700` hasta cerrar la ronda, con cámara lenta (`min_scale = 0.3`, entrada 0,08 s, mantener 0,55 s, salida 0,45 s) | `match_rules.gd:25-26`, `src/autoload/game_feel.gd:1-7`, `data/slow_motion.tres` |
| Tiempos de cierre | `ROUND_END` 3000 ms (texto `FIN DE RONDA` 2,4 s); `MATCH_END` 3000 ms; con "Salir al lobby", `MATCH_END` 1000 ms | `round_flow.gd:54-55`, `src/ui/countdown_overlay.gd:13-15`, `src/game/main.gd:64` |
| Cuenta atrás | `COUNTDOWN_MS = 3000` (se ven `3`, `2`, `1` y `¡YA!` 0,8 s); entrada bloqueada en `LOADING` y `COUNTDOWN` (`InputRouter.frozen`) | `round_flow.gd:38`, `countdown_overlay.gd:12-17`, `main.gd:496` |
| Entrada a mitad de partida | No se admite: fuera de `LOBBY` el anfitrión rechaza con `match_in_progress` | `round_flow.gd:28-30`, `round_flow.gd:296-303` |
| Corona | La lleva el ganador de la **partida anterior** (no el líder de la partida en curso), sobre la cabeza y en la sala; la fija el anfitrión con el evento `CROWN` al acabar cada partida; si nadie ganó, nadie la lleva; si quien la lleva se va, se queda sin dueño | `match_state.gd:24-26`, `match_referee.gd:32-33`, `match_referee.gd:487-490`, `match_referee.gd:496-501` (`host_update_crown`), `match_referee.gd:518-523` (`_on_phase_changed`), `src/fx/crown.gd:1-4` |
| Habilidades | Solo en `PLAYING` y con la opción del lobby `abilities_enabled` | `src/abilities/ability_authority.gd:144-145`, `src/game/lobby_options.gd:1-2` |
| Armas | Solo caen durante `PLAYING`, como mucho 3 sueltas a la vez | `src/weapons/weapon_authority.gd:16-21`, `weapon_authority.gd:140` |
| % en la sala | En la sala los golpes también suben el %; cada aparición lo pone a 0 y la partida empieza con todos a 0 % | `arena_lobby.gd:12-18`, `arena_lobby.gd:273` (`lobby_hits_enabled = true`) |

### 2.1 Desconexiones

- Un cliente que se va a mitad: sus jugadores desaparecen y la partida sigue; si con eso queda uno con vidas, la
  ronda termina igual; si no queda ningún jugador, se vuelve a `LOBBY` (`src/game/round_flow.gd:28-30`,
  `round_flow.gd:85-88`, `src/game/match_referee.gd:30-31`, `match_referee.gd:481-490` (`_on_player_removed`)).
- Silencio de red: marca "sin señal" sobre el jugador remoto a los `WARN_MS = 2000`; se da por caído a los
  `TIMEOUT_MS = 4000` (`src/net/silence_watch.gd:17-20`, `src/fx/connection_marks.gd:1-4`). En `PLAYING` el
  anfitrión además da KO por silencio a los 3000 ms (`match_rules.gd:22`).
- Si se va el anfitrión: los clientes vuelven a su sala local con "EL ANFITRION CERRO LA PARTIDA"
  (`src/lobby/arena_lobby.gd:164-171`, `src/autoload/net_manager.gd:63-72` motivos `left`, `connect_failed`,
  `host_closed`, `version_mismatch`, `match_in_progress`, `load_timeout`, `kicked`). Sin migración de anfitrión ni
  pausa en red (`docs/PLAN.md:329`).
- Mando desconectado: su jugador se da de baja (`src/input/device_join.gd:26-28`).

## 3. Movimiento del stickman

El stickman es un ragdoll activo: 11 `RigidBody2D` y 10 articulaciones (`src/stickman/stickman.gd:3`), motor
`Rapier2D` (`project.godot:159`). No hay `CharacterBody2D` (decisión del usuario). Parámetros en
`data/stickman_config.tres` (clase `StickmanConfig`, `src/stickman/stickman_config.gd`):

| Parámetro | Valor | Unidad | Qué hace | Fuente (dato / documentación) |
|---|---|---|---|---|
| `run_speed` | 420.0 | px/s | Velocidad de carrera con el mando a fondo | `data/stickman_config.tres:59` / `stickman_config.gd:233-234` |
| `move_deadzone` | 0.2 | 0-1 | Por debajo de esta entrada no se mueve | `.tres:60` / `stickman_config.gd:235-236` |
| `move_gain` | 12.0 | 1/s | aceleración = clamp((objetivo - actual) * gain, ±accel) | `.tres:43` / `stickman_config.gd:194-195` |
| `move_accel_ground` | 2800.0 | px/s² | Tope de aceleración en el suelo | `.tres:44` / `stickman_config.gd:196` |
| `move_accel_air` | 1400.0 | px/s² | Tope en el aire (solo mientras se empuja) | `.tres:45` / `stickman_config.gd:197-198` |
| `jump_speed` | 652.0 | px/s | Velocidad vertical del salto desde el suelo (ápice ~200 px) | `.tres:50` / `stickman_config.gd:211-213` |
| `air_jump_speed` | 560.0 | px/s | Velocidad del salto aéreo (doble salto) | `.tres:51` / `stickman_config.gd:214` |
| `air_jumps` | 1 | saltos | Saltos en el aire por vuelo; se recargan al tocar suelo | `.tres:52` / `stickman_config.gd:215-216`, `src/stickman/jump.gd:8` |
| `coyote_ticks` | 12 | ticks (0,1 s) | Margen para saltar "desde el suelo" tras dejar un borde | `.tres:53` / `stickman_config.gd:217-218` |
| `jump_buffer_ticks` | 18 | ticks (0,15 s) | Una pulsación de salto sigue valiendo si se aterriza después | `.tres:54` / `stickman_config.gd:219-220` |
| `drop_ticks` | 42 | ticks (0,35 s) | Abajo + salto apaga la plataforma atravesable | `.tres:55` / `stickman_config.gd:223-224` |
| `oneway_probe_length` | 300.0 | px | Alcance del barrido que busca plataforma atravesable | `.tres:56` / `stickman_config.gd:225-226` |
| `oneway_rest_tolerance` | 3.0 | px | Holgura para volverla sólida viniendo de abajo | `.tres:57` / `stickman_config.gd:227-228` |
| `oneway_release_depth` | 24.0 | px | Profundidad para soltarla | `.tres:58` / `stickman_config.gd:229-230` |
| `stand_height` | 56.0 | px | Altura de la cadera sobre el suelo de pie | `.tres:33` / `stickman_config.gd:172-176` |
| `ground_enter_margin` / `ground_exit_margin` | 6.0 / 12.0 | px | Histéresis de "hay suelo" | `.tres:41-42` / `stickman_config.gd:191-193` |
| `max_launch_speed` | 2600.0 | px/s | Tope de la velocidad de lanzamiento | `.tres:97` / `stickman_config.gd:322-323` |
| `max_linear_speed` / `max_angular_speed` | 3250.0 / 40.0 | px/s / rad/s | Topes de seguridad de cada cuerpo | `.tres:95-96` / `stickman_config.gd:318-319` |
| `knockback_carry` | 0.2 | fracción | Parte de la velocidad previa que se conserva al ser lanzado | `.tres:98` / `stickman_config.gd:324-325` |
| `knockback_spin` | 6.0 | rad/s | Giro del torso al ser lanzado | `.tres:99` / `stickman_config.gd:326-327` |
| `knockback_hit_bonus` | 0.15 | fracción | Extra para el cuerpo más cercano al impacto | `.tres:100` / `stickman_config.gd:328-329` |
| `knockback_ground_bounce` | 0.8 | fracción | Rebote de un golpe hacia abajo en el suelo | `.tres:101` / `stickman_config.gd:330-331` |
| `flinch_recoil_speed` | 360.0 | px/s | Empujón del pecho en un golpe que no lanza | `.tres:102` / `stickman_config.gd:332-336` |
| `hitstun_strength` | 0.15 | 0-1 | Fuerza muscular durante el aturdimiento de un lanzamiento | `.tres:104` / `stickman_config.gd:339-343` |
| `limp_min_speed` / `limp_full_speed` | 110.0 / 220.0 | px/s | Lanzamiento a partir del cual se tambalea / cae flojo | `.tres:107-108` / `stickman_config.gd:349-354` |
| `hitstun_recover_ticks` | 72 | ticks (0,6 s) | Recuperación tras quedar flojo del todo | `.tres:109` / `stickman_config.gd:355-357` |
| `hitstun_light_recover_ticks` | 30 | ticks (0,25 s) | Recuperación tras solo tambalearse | `.tres:110` / `stickman_config.gd:358-359` |
| `recover_max_error` | 0.15 | rad | Saturación del error muscular al recuperarse | `.tres:111` / `stickman_config.gd:360-364` |
| `recover_brake_accel` | 1000.0 | px/s² | Freno horizontal al acabar el aturdimiento | `.tres:112` / `stickman_config.gd:365-367` |

Otros: `Jump.LIFTOFF_LOCKOUT_TICKS = 8` (ignora el suelo tras saltar) y `DROP_STICK_THRESHOLD = 0.5` (cuánto hay que
empujar abajo para bajar de plataforma) (`src/stickman/jump.gd:20-21`). El aturdimiento (hitstun) en segundos lo da
la fórmula de knockback (sección 4.3).

### 3.1 Estados del stickman

No hay una única enumeración de estado del jugador: el estado se compone de varias máquinas pequeñas, cada una con su
`enum`, que `Stickman._physics_process` (`src/stickman/stickman.gd:233-314`) recorre en este orden: aturdimiento,
salto/locomoción, habilidad, escudo, ataque.

| Máquina | Estados (nombre exacto) | Transiciones | Fuente |
|---|---|---|---|
| Aturdimiento | `is_stunned()` (= `_hitstun_ticks_left > 0`); flojo (`_stun_limp`) si fue lanzado, no flojo si fue flinch; recuperándose (`_recover_ticks_left > 0`) | `apply_knockback` o `apply_flinch` lo ponen; baja 1 por tick; al llegar a 0 empieza la recuperación (si estaba flojo). Aturdido se ignora toda la entrada | `stickman.gd:236-244`, `stickman.gd:305-314`, `stickman.gd:321-345`, `stickman.gd:366-374`, `stickman.gd:389-390` |
| Salto (`Jump.Action`) | `NONE`, `GROUND_JUMP`, `AIR_JUMP`, `DROP` | Pulsar salto (o buffer) con suelo/coyote -> `GROUND_JUMP` (o `DROP` si está sobre plataforma atravesable y empuja abajo > 0,5); en el aire con saltos aéreos -> `AIR_JUMP` | `src/stickman/jump.gd:11-16`, `jump.gd:30-60` |
| Animación (`PoseMotion.Mode`) | `IDLE`, `RUN`, `AIR` | Según suelo y velocidad pedida; mezcla `pose_blend_ticks = 8` | `src/stickman/pose_motion.gd:3-27`, `data/stickman_config.tres:89` |
| Ataque (`AttackController.Phase`) | `IDLE`, `STARTUP`, `ACTIVE`, `RECOVERY` (+ "cargando" mientras se mantiene el botón; `PoseStage`: `NONE`, `PREP`, `STRIKE`, `CHAMBER`) | Soltar atacar -> `STARTUP` -> `ACTIVE` -> `RECOVERY` -> `IDLE`; aturdido o con escudo se corta | `src/stickman/attack_controller.gd:6-53` |
| Escudo (`ShieldController.State`) | `DOWN`, `RAISING`, `UP` | Pulsar bloquear sin cooldown -> `RAISING` (2 ticks) -> `UP`; se baja al soltar, a los 120 ticks o aturdido; luego 120 ticks de cooldown | `src/stickman/shield_controller.gd:7-21`, `data/shield.tres` |
| Habilidad | `AbilityController.active` (uso en marcha) | Pulsar habilidad con la puerta abierta y sin cooldown -> `prepare`/`start`/`tick` hasta terminar o ser aturdido | `src/abilities/ability_controller.gd:288-316` |
| Invencible | `MatchState.is_invincible(player_id, now_ms)` | 2000 ms tras reaparecer | `src/autoload/match_state.gd` (`is_invincible`), `match_rules.gd:18` |

Señales del `Stickman`: `jumped(air)`, `dropped`, `knocked_back(launch)`, `flinched(direction)`,
`hit_proposed(proposal)`, `shield_raised`, `shield_dropped`, `hit_parried(from_point)` (`stickman.gd:9-25`).

## 4. Combate

### 4.1 Ataques (`data/attacks/*.tres`, clase `AttackData`, `src/combat/attack_data.gd`)

Ticks a 120 Hz. El ataque sale al **soltar** el botón atacar: antes de `charge_ticks` del golpe fuerte (36 ticks =
0,30 s) sale el jab; manteniendo eso o más, el golpe fuerte (`src/stickman/attack_controller.gd:6-11`).

| Archivo | id | `display_name` | `damage` (%) | `base_knockback` | `knockback_growth` | `angle_degrees` | `reach` (px) | `hitbox_radius` (px) | `lunge_speed` (px/s) | `charge_ticks` | `startup`/`active`/`recovery` | `cooldown_ticks` |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `jab.tres` | 1 | Jab | 5.0 | 20.0 | 40.0 | 30.0 | 60.0 | 14.0 | 220.0 | 0 | 8 / 6 / 18 | 36 |
| `strong_punch.tres` | 2 | Golpe fuerte | 13.0 | 30.0 | 100.0 | 40.0 | 70.0 | 16.0 | 380.0 | 36 | 8 / 8 / 18 | 72 |
| `sword_slash.tres` | 3 | Espadazo (con la `Espada`) | 12.0 | 30.0 | 90.0 | 35.0 | 90.0 | 16.0 | 100.0 | 0 | 10 / 6 / 20 | 48 |
| `spear_thrust.tres` | 4 | Lanzazo (con la `Lanza`) | 8.0 | 20.0 | 140.0 | 25.0 | 140.0 | 12.0 | 140.0 | 0 | 12 / 6 / 24 | 60 |

Pose de preparación visible a partir de `CHARGE_POSE_DELAY_TICKS = 12` (0,1 s) manteniendo
(`attack_controller.gd:56-58`); el brazo que golpea brilla mientras se carga (`ChargeGlow`,
`src/fx/charge_glow.gd:1-5`). Con un arma en la mano, atacar dispara o da el ataque del arma; el host descarta un
puñetazo llevando arma (`src/combat/combat_authority.gd:75-76`).

Cadena del golpe (4 pasos con valores absolutos: propuesta `HIT`, validación del host, decisión del PC de la víctima
`HIT`/`PARRIED`/`REFLECTED`/`VOID`, `HIT_COMMIT` con el % absoluto): `src/combat/combat_authority.gd:1-15`,
`src/net/protocol.gd:272-279`.

### 4.2 Escudo / bloqueo (`data/shield.tres`, clase `ShieldData`, `src/combat/shield_data.gd`)

| Campo | Valor | Significado | Fuente |
|---|---|---|---|
| `raise_ticks` | 2 | Ticks desde que se pulsa hasta que protege | `data/shield.tres`, `shield_data.gd:17-18` |
| `max_hold_ticks` | 120 (1 s) | Lo más que aguanta levantado | `shield_data.gd:19-20` |
| `cooldown_ticks` | 120 (1 s) | Sin poder levantarlo tras bajarlo | `shield_data.gd:21-22` |
| `attacker_lockout_ticks` | 60 (0,5 s) | Castigo al atacante de un golpe bloqueado | `shield_data.gd:23-24`, `combat_authority.gd:33-37` |
| `cover_degrees` | 100.0 | A cada lado de la dirección del escudo (cubre 200°) | `shield_data.gd:27-29` |

El escudo se levanta hacia donde se apunta; un golpe bloqueado no cambia el % (`PARRIED`); un disparo bloqueado se
devuelve (`REFLECTED`, `src/weapons/weapon_authority.gd:51-54`). No se puede atacar con el escudo arriba
(`shield_controller.gd:14-15`).

### 4.3 Fórmula de knockback (`src/combat/knockback.gd:5-16`)

```
KB = ((p/10 + p*d/20) * 200/(w+100) * 1.4 + 18) * kbg/100 + bkb
```

- `p` = % de la víctima después de sumar el daño; `d` = daño del golpe; `w` = peso (`DEFAULT_WEIGHT = 100.0`);
  `kbg` = `knockback_growth`; `bkb` = `base_knockback` (`knockback.gd:6-7`, `knockback.gd:22`, `knockback.gd:45-55`).
- Velocidad de lanzamiento = `min(KB * LAUNCH_K, max_launch_speed)`, con `LAUNCH_K = LAUNCH_FACTOR * sqrt(g/980)` y
  `LAUNCH_FACTOR = 3.9` (`knockback.gd:10`, `knockback.gd:31`, `knockback.gd:59-65`).
- Dirección: `angle_degrees` sobre la horizontal hacia donde mira el atacante (`knockback.gd:71-74`).
- Aturdimiento = `clamp(KB * 0.4/60, 0.1, 1.2)` s (`knockback.gd:12`, `knockback.gd:33-39`, `knockback.gd:88-89`).
- Flinch: con `KB < 30` (`FLINCH_KB`) no lanza; aturdimiento mínimo 0,1 s (`knockback.gd:14-16`, `knockback.gd:41`).
- Lo calcula el anfitrión con el % que él lleva (`combat_authority.gd:654-670`, `_fill_launch`).
- Ejemplos calculados con la fórmula (no medidos): jab a 0 % -> KB 28,2 (flinch); jab a 10 % -> KB 30,1, 118 px/s
  (coincide con `stickman_config.gd:351`); golpe fuerte a 0 % -> KB 61,7, 240 px/s, 0,41 s de aturdimiento. Según el
  comentario de afinado, el golpe fuerte empieza a matar hacia el 115 % en el nivel de referencia
  (`knockback.gd:26-30`; tabla medida en `docs/TUNING.md`).

### 4.4 Apuntado

- KB1 apunta con el ratón: desde el centro del torso de su jugador hacia el cursor, en coordenadas del mundo; con el
  cursor a menos de `MOUSE_AIM_DEADZONE = 4.0` px no cambia. Hasta que el ratón se mueve por primera vez, apunta como
  KB2 (`src/input/input_router.gd:15-20`, `input_router.gd:40`).
- KB2 (y KB1 sin ratón) apunta hacia la última dirección de movimiento (`src/input/keyboard_input_provider.gd:9-10`,
  `keyboard_input_provider.gd:120-122`).
- Mando: stick derecho; suelto, la última dirección de movimiento (`src/input/gamepad_input_provider.gd:6`,
  `gamepad_input_provider.gd:45-49`).
- El golpe apuntado inclina el torso según `pitch_degrees` (`attack_controller.gd:30-38`).

### 4.5 Lanzar arma

Botón lanzar (`throw`): pide `WEAPON_THROW` con la dirección de apuntado; el anfitrión crea el arma suelta con
velocidad `throw_speed`; mientras va lanzada golpea al primer otro jugador que toca (`throw_damage`,
`throw_base_knockback`, `throw_knockback_growth`, `throw_angle_degrees`) por la misma cadena de golpes; deja de dañar
al tocar a alguien, al tocar el mundo o a los `THROWN_MAX_MS = 1500` (`src/weapons/weapon_authority.gd:28-36`,
`weapon_authority.gd:176`, `weapon_authority.gd:208`, `weapon_authority.gd:631`, `src/weapons/weapon_data.gd`
grupo "Lanzada").

## 5. Habilidades por color

El color decide la habilidad (`AbilityDB.get_for_color`, `src/abilities/ability_db.gd:20-21`); los colores son
únicos por sesión (`src/autoload/player_registry.gd:7-9`). Colores: 0 amarillo, 1 rojo, 2 verde, 3 azul
(`player_registry.gd:27-33`, `src/abilities/ability.gd:41`). Acción de entrada: botón `ability` (`kb1_ability` = Q,
`kb2_ability` = N, mando Y). La dispara `AbilityController.physics_update` -> `_try_use`
(`src/abilities/ability_controller.gd:27`, `ability_controller.gd:92`, `ability_controller.gd:284-316`), que llama a
`prepare`, `start` y `tick` del recurso; el anfitrión la valida (`AbilityAuthority`). Solo en `PLAYING`
(`ability_authority.gd:144-145`). Enfriamiento visible: línea en el panel del HUD (`AbilityHudView`) y arco sobre la
cabeza para los jugadores de este PC (`AbilityCooldownView`).

| Habilidad (`display_name`) | Color | Recurso / script | id | `cooldown_ticks` | Efecto | Parámetros | Golpe |
|---|---|---|---|---|---|---|---|
| Blink | 0 amarillo | `data/abilities/blink.tres` / `src/abilities/ability_blink.gd` (`AbilityBlink`) | 2 | 720 (6 s) | Teletransporte instantáneo hacia donde se apunta, sin atravesar sólidos ni salir de la zona de muerte | `distance = 200.0` px, `min_distance = 40.0`, `search_step = 4.0`, `skin = 3.0`, `body_margin = 16.0`, `blast_margin = 60.0`, `velocity_keep = 0.3` | No golpea (`hit_window_ticks = 0`); no bloquea acciones (`ability_blink.gd:67-68`) |
| Embestida | 1 rojo | `data/abilities/dash.tres` / `ability_dash.gd` (`AbilityDash`) | 1 | 600 (5 s) | Arranque horizontal muy rápido hacia el lado apuntado que golpea a quien pilla delante | `duration_ticks = 24`, `ground_speed = 1250.0` px/s, `air_speed = 875.0`, `exit_speed = 320.0`, `lean_degrees = 24.0` | `dash_attack.tres` (id 20): daño 10.0, bkb 30.0, kbg 60.0, ángulo 35.0, alcance 70.0, radio 28.0 |
| Pisoton | 2 verde | `data/abilities/stomp.tres` / `ability_stomp.gd` (`AbilityStomp`) | 3 | 840 (7 s) | Solo en el aire, con el suelo a más de 76 px de la cadera (`ability_stomp.gd:49-56`): picado y onda al aterrizar (dos tiempos `START` e `IMPACT`) | `dive_speed = 1500.0`, `landing_speed = 240.0`, `horizontal_keep = 0.15`, `min_clearance = 76.0`, `max_dive_ticks = 240`, `radius = 150.0`, `reach_above = 120.0`, `reach_below = 40.0` | `stomp_attack.tres` (id 21): daño 8.0, bkb 55.0, kbg 70.0, ángulo 60.0 |
| Onda de choque | 3 azul | `data/abilities/shockwave.tres` / `ability_shockwave.gd` (`AbilityShockwave`) | 4 | 960 (8 s) | Empujón instantáneo en cono hacia donde se apunta; poco daño, empuja lejos | `cone_range = 170.0`, `half_angle_degrees = 35.0`, `lift = 0.35`, `active_ticks = 18` | `shockwave_attack.tres` (id 22): daño 5.0, bkb 114.0, kbg 30.0, ángulo 19.0 |

Fuentes del efecto: cabeceras `ability_dash.gd:3-19`, `ability_blink.gd:3-19`, `ability_stomp.gd:3-23`,
`ability_shockwave.gd:3-15`. `hit_window_ticks = 60` en las tres que golpean. Una pulsación no se guarda si no se
puede (aturdido, cooldown, habilidades apagadas, `prepare` falso) (`ability_controller.gd:13-15`).

## 6. Armas

19 armas dadas de alta en `ContentDB` (`src/core/content_db.gd:92-110`). Familias (`WeaponData.Kind`,
`src/weapons/weapon_data.gd:18-25`): `HITSCAN` (0, rayo instantáneo), `MELEE` (1, ataque propio), `LAUNCHER` (2,
proyectil que explota). Cadencia = `fire_cooldown_ticks` (ticks entre disparos; segundos = ticks/120). Retroceso:
`recoil_degrees` (solo visual), `recoil_push` (empujón, escopeta) y `recoil_thrust`/`recoil_thrust_max_speed`
(empuje por bala) (`weapon_data.gd:102-111`, `weapon_data.gd:131-135`).

| Archivo | id | Nombre visible | Familia | `ammo` | `damage` | bkb / kbg | `angle_degrees` | `fire_cooldown_ticks` (s) | `auto_fire` | `max_range` (px) | Retroceso | Otras mecánicas | `spawn_weight` |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `pistol.tres` | 1 | Pistola | HITSCAN | 15 | 6.0 | 15 / 30 | 20 | 30 (0,25) | no | 2600 | 14° | — | 1.0 |
| `sword.tres` | 2 | Espada | MELEE | 0 | 12.0 | 30 / 90 | 35 | 48 (0,40) | no | — | — | `melee_attack_id = 3` (Espadazo); lanzada 14 de daño | 1.0 |
| `spear.tres` | 3 | Lanza | MELEE | 0 | 8.0 | 20 / 140 | 25 | 60 (0,50) | no | — | — | `melee_attack_id = 4` (Lanzazo); `throw_spin = 0` | 1.0 |
| `uzi.tres` | 4 | Uzi | HITSCAN | 40 | 2.5 | 8 / 12 | 15 | 12 (0,10) | sí | 2200 | 5° | — | 1.0 |
| `shotgun.tres` | 5 | Escopeta | HITSCAN | 6 | 3.0 | 14 / 24 | 25 | 72 (0,60) | no | 520 | 30°, `recoil_push = 800` | `pellets = 6`, `spread_degrees = 18` | 1.0 |
| `sniper.tres` | 6 | Sniper | HITSCAN | 5 | 18.0 | 60 / 70 | 20 | 150 (1,25) | no | 5000 | 36° | `laser_sight = true` | 1.0 |
| `revolver.tres` | 10 | Revolver | HITSCAN | 6 | 8.5 | 20 / 45 | 20 | 8 (0,07) | no | 2600 | 40° | — | 0.8 |
| `desert_eagle.tres` | 11 | Desert Eagle | HITSCAN | 15 | 17.0 | 30 / 70 | 22 | 12 (0,10) | no | 2600 | 44° | — | 0.8 |
| `ak47.tres` | 12 | AK-47 | HITSCAN | 30 | 5.5 | 10 / 25 | 18 | 14 (0,12) | sí | 2400 | 10°, `recoil_thrust = 180` (máx. 260) | `inaccuracy_degrees = 1.5` | 1.0 |
| `m1.tres` | 13 | M1 | HITSCAN | 8 | 9.5 | 20 / 45 | 20 | 6 (0,05) | no | 3200 | 18° | — | 0.9 |
| `military_shotgun.tres` | 14 | Escopeta militar | HITSCAN | 10 | 1.5 | 6 / 12 | 25 | 54 (0,45) | no | 760 | 12° | `pellets = 5`, `spread_degrees = 8` | 0.9 |
| `m16.tres` | 15 | M16 | HITSCAN | 90 | 3.5 | 8 / 15 | 20 | 30 (0,25) | no | 2600 | 12°, `recoil_thrust = 60` (máx. 140) | ráfaga `burst_count = 3`, `burst_interval_ticks = 4`; `inaccuracy_degrees = 0.5` | 0.7 |
| `gold_pistol.tres` | 16 | Pistola dorada | HITSCAN | 99 | 8.5 | 15 / 35 | 20 | 8 (0,07) | no | 2600 | 16°, `recoil_thrust = 120` (máx. 240) | `infinite_ammo = true`; explosión `blast_radius = 70`, `blast_damage = 3.0`; `inaccuracy_degrees = 0.5` | 0.25 |
| `minigun.tres` | 17 | Minigun | HITSCAN | 200 | 3.0 | 6 / 12 | 18 | 4 (0,03) | sí | 2200 | 4°, `recoil_thrust = 55` (máx. 480) | `inaccuracy_degrees = 7.0` | 0.5 |
| `laser.tres` | 18 | Laser | HITSCAN | 60 | 2.5 | 110 / 20 | 25 | 6 (0,05) | sí | 3000 | 3° | `object_push = 700` (empuja armas sueltas) | 0.5 |
| `bouncer.tres` | 19 | Bouncer | HITSCAN | 30 | 8.5 | 20 / 45 | 20 | 14 (0,12) | no | 3000 | 14° | `bounces = 6` | 0.7 |
| `rocket_launcher.tres` | 20 | Lanzacohetes | LAUNCHER | 3 | 16.0 | 85 / 125 | 45 | 120 (1,00) | no | — | 30° | proyectil `speed = 1300`, `blast_radius = 170`, explota al contacto (`contact = 0`) | 0.5 |
| `grenade_launcher.tres` | 21 | Lanzagranadas | LAUNCHER | 5 | 16.0 | 70 / 105 | 45 | 60 (0,50) | no | — | 18° | granada `speed = 760`, rebota (`restitution = 0.45`), `fuse_ticks = 180`, `blast_radius = 180` | 0.7 |
| `thruster.tres` | 22 | Propulsor | LAUNCHER | 20 | 2.0 | 10 / 15 | 45 | 14 (0,12) | sí | — | 6° | `speed = 1000`, `blast_radius = 70`, `push_acceleration = 800`, `push_ticks = 150` | 0.7 |

Notas: valores de cada `data/weapons/<archivo>.tres`. Daño de lanzarla: 9.0 en todas salvo la `Espada` (14.0), con
bkb 25 / kbg 60 / 35° (Espada 30 / 70); `throw_speed` entre 700 y 900 px/s. Las armas cuerpo a cuerpo usan los
tiempos de su `AttackData` (sección 4.1). Sin balas no dispara (clic en seco) y solo queda lanzarla
(`weapon_authority.gd:43-48`). Topes de validación en `weapon_data.gd:53-75`.

### 6.1 Recoger, lanzar, caer

| Qué | Regla | Fuente |
|---|---|---|
| Caer del cielo | Solo en `PLAYING`: primera a los `FIRST_DELAY_MS = 8000` de empezar la ronda, después un intento cada `MIN_INTERVAL_MS = 8000` a `MAX_INTERVAL_MS = 12000`; cae `DROP_HEIGHT = 450` px por encima de la pieza más alta, sobre suelo y a más de `EDGE_MARGIN = 40` px del borde; se anuncia `SPAWN_LEAD_MS = 400` antes; como mucho `MAX_LOOSE = 3` sueltas | `src/weapons/weapon_spawner.gd:1-22`, `weapon_authority.gd:16-21`, `weapon_authority.gd:140`, `weapon_authority.gd:143` |
| Cuál cae | Modo `Azar`: sorteo por `spawn_weight`; los demás modos: `WeaponDirectorNode` (teoría de decisiones) | `weapon_spawner.gd:7`, `src/weapons/weapon_director_node.gd:1-12` |
| Recoger | Automático: si no lleva arma y su sensor de cadera (`PickupArea`) toca una suelta, pide `WEAPON_PICKUP`; el anfitrión la da a la primera petición válida (a menos de `PICKUP_MAX_DISTANCE = 150` px) | `weapon_authority.gd:24-27`, `weapon_authority.gd:204` |
| Lanzar / soltar | Botón `throw` (sección 4.5); es también la única forma de soltarla | `weapon_authority.gd:28-36` |
| Al perder la vida o irse | El anfitrión suelta el arma donde estaba (`WEAPON_DROPPED` sin marca de lanzada) | `weapon_authority.gd:37` |
| Desaparecer | Un arma suelta que sale de la zona de muerte se quita (`GoneReason.OUT_OF_BOUNDS`) | `src/weapons/weapon_messages.gd:42-47` |
| Al cargar ronda o volver al lobby | Cada PC vacía sus armas | `weapon_authority.gd:22` |

### 6.2 Director de armas

`WeaponDirectorNode` (`Main/WeaponAuthority/WeaponDirectorNode`) decide en el anfitrión qué arma y dónde
(`host_attempt`, `src/weapons/weapon_director_node.gd:125`), con `WeaponDirector.decide`
(`src/weapons/weapon_director.gd:166`): matriz de pagos (arma, zona) x 4 estados de la partida; criterios
`RANDOM` ("Azar"), `BAYES` (por defecto), `WALD`, `MAXIMAX`, `HURWICZ`, `SAVAGE`, `LAPLACE`, `LIKELIHOOD`
("Posibilidad") (`weapon_director.gd:1-41`). El modo lo elige el anfitrión en Opciones (`weapon_director` en
`settings.cfg`, defecto 1 = Bayes; `src/core/settings.gd:96-101`); `--director=<modo>` lo fuerza; con `--scenario`
es Azar (`weapon_director_node.gd:8-12`). La última decisión se ve en la página 5 del panel F2
(`weapon_director_node.gd:22`, `src/ui/analysis_panel.gd:6-10`). Detalle de la teoría en `docs/DECISIONES.md`.

## 7. Controles completos

### 7.1 Input Map (acciones `kb1_*` y `kb2_*`, `project.godot:45-138`, árbol de trabajo P3)

Se leen por tecla física (`physical_keycode`). `KeyboardInputProvider` no usa `Input.is_action_pressed()`: mira
cada tecla de la acción por separado (`src/input/keyboard_input_provider.gd:1-14`, `keyboard_input_provider.gd:82-107`).
Si falta una acción: `push_error("Input Map: falta la accion ...")` (`keyboard_input_provider.gd:104`).

| Acción (nombre exacto) | Botón de `PlayerInput` | Evento en `project.godot` | Tecla | Línea |
|---|---|---|---|---|
| `kb1_move_left` | — (eje) | `physical_keycode` 65 | A | `project.godot:73` |
| `kb1_move_right` | — | 68 | D | `:78` |
| `kb1_move_up` | — | 87 | W | `:83` |
| `kb1_move_down` | — | 83 | S | `:68` |
| `kb1_jump` | `jump` | 87 y 32 | W o Espacio | `:62` |
| `kb1_attack` | `attack` | `InputEventMouseButton` `button_index` 1 | Clic izquierdo | `:52` |
| `kb1_block` | `block` | `button_index` 2 | Clic derecho | `:57` |
| `kb1_ability` | `ability` | 81 | Q | `:47` |
| `kb1_throw` | `throw` | 70 | F | `:88` |
| `kb2_move_left` | — | 4194319 | Flecha izquierda | `:119` |
| `kb2_move_right` | — | 4194321 | Flecha derecha | `:124` |
| `kb2_move_up` | — | 4194320 | Flecha arriba | `:129` |
| `kb2_move_down` | — | 4194322 | Flecha abajo | `:114` |
| `kb2_jump` | `jump` | 4194320 y 4194326 | Flecha arriba o Ctrl | `:108` |
| `kb2_attack` | `attack` | 67 | C | `:98` |
| `kb2_block` | `block` | 86 | V | `:103` |
| `kb2_ability` | `ability` | 78 | N | `:93` |
| `kb2_throw` | `throw` | 66 | B | `:134` |

Las teclas por defecto también están como constantes (`KB1_MOVE_KEYS`, `KB2_MOVE_KEYS`, `KB1_BUTTON_KEYS`,
`KB1_BUTTON_MOUSE`, `KB2_BUTTON_KEYS`, `keyboard_input_provider.gd:26-53`) y `tests/unit/test_input_map_actions.gd`
comprueba que coinciden con el Input Map. Botones de `PlayerInput`: `jump`, `attack`, `block`, `ability`, `throw`
(`src/input/player_input.gd:9`). El `deadzone` 0.2 de cada acción no se usa con teclas.

### 7.2 Mando (no está en el Input Map; constantes de `GamepadInputProvider`)

| Uso | Botón / eje | Fuente |
|---|---|---|
| Mover | Stick izquierdo o cruceta (abajo + saltar = bajar de plataforma) | `src/input/gamepad_input_provider.gd:5`, `gamepad_input_provider.gd:36-44` |
| Apuntar | Stick derecho | `gamepad_input_provider.gd:6` |
| `jump` | A (`JOY_BUTTON_A`) | `gamepad_input_provider.gd:17` |
| `attack` | X | `:18` |
| `block` | B | `:19` |
| `ability` | Y | `:20` |
| `throw` | RB (`JOY_BUTTON_RIGHT_SHOULDER`) | `:21` |
| Zona muerta circular | `DEADZONE = 0.25` por defecto; ajuste `pad_deadzone` 10-50 | `gamepad_input_provider.gd:8-15`, `gamepad_input_provider.gd:86-91` |
| Menús (foco) | A añadido a `ui_accept`, B a `ui_cancel` para todos los mandos | `src/ui/options.gd:268-285` (`add_pad_actions`) |

### 7.3 Sala, menús y otras teclas

| Acción | KB1 | KB2 | Mando | Fuente |
|---|---|---|---|---|
| Unirse en la sala | W A S D, Espacio, F, Q o clic izq./der. | Flechas, Enter, Enter numérico, Ctrl, C, V, B, N | A, Start, cruceta o stick izq. | `src/input/device_join.gd:84-106`, `device_join.gd:400-415` |
| Salir de la sala | Mantener Tab 0,7 s | Mantener Retroceso 0,7 s | Mantener Back 0,7 s | `device_join.gd:112-116` |
| Empezar la partida | Eliminar a un amigo (50 %) | igual | igual | `src/lobby/arena_lobby.gd:12-18` |
| Cambiar color / nivel | Golpear la caja `COLOR` / `NIVEL` (nivel: golpe normal = opción siguiente, golpe fuerte = lista siguiente) | igual | igual | `arena_lobby.gd:19-25` |
| Abrir menú de la sala | Esc | Esc | Start (si ya maneja a un jugador; si no, Start une) | `src/lobby/lobby_menu.gd:4-5`, `lobby_menu.gd:156-167` |
| Abrir menú de la partida | Esc | Esc | Start de cualquier mando | `src/ui/match_menu.gd:33-34`, `match_menu.gd:147-153` |
| Moverse por menús | Flechas / Enter / Esc | igual | Cruceta / A / B; Start cierra | `lobby_menu.gd:15-17`, `match_menu.gd:14-16` |
| Saltar intro / final | Cualquier tecla o botón del ratón | igual | Cualquier botón | `src/ui/intro_overlay.gd:11`, `src/ui/ending_overlay.gd:10-11` |
| Datos de red | F3 (todas las builds) | | | `src/input/debug_input.gd:23`, `debug_input.gd:30-35` |
| Panel de análisis | F2 (todas las builds): abre, pasa de página, la última cierra | | | `debug_input.gd:24-25`, `src/ui/analysis_panel.gd:140-141` |
| Pruebas (solo builds de depuración) | K golpe de prueba, R reaparecer, F6 cerrar ronda, F7 cerrar partida (anfitrión) | | | `debug_input.gd:21-35` (`test_tools_enabled = OS.is_debug_build()`), `src/game/main.gd:182-189`, `main.gd:576-584`; commit `cc0e5b3` |

Con `--classic-menu` (lobby de paneles) los botones son otros: unirse/listo Espacio (KB1), Enter (KB2), A o Start;
color izquierda/derecha; nivel arriba/abajo; salir Esc / Retroceso / Back o B mantenido 0,5 s; empezar F5 o Y;
habilidades H o LB (`device_join.gd:19-24`, `device_join.gd:65-78`). En la sala (`arena_mode`) H/LB y F5/Y no hacen
nada (`device_join.gd:170-172`, `device_join.gd:389-415`, `device_join.gd:221-224`).

## 8. HUD y ayudas en pantalla

`Hud` (`src/ui/hud.gd:1-15`): una fila de paneles abajo, uno por jugador de la ronda, centrados y por número de
jugador, con color, nombre (por defecto "Jugador N", hasta 16 caracteres: `src/core/player_names.gd:12`,
`player_names.gd:42`), vidas (un punto por vida, las perdidas apagadas; con más de 5, "xN": `hud.gd:36-37`) y % en
cifras grandes con un decimal (`format_percent`, `hud.gd:91-96`) que pasan de blanco (0) a amarillo (50), naranja
(100) y rojo oscuro (150+) (`hud.gd:54-61`) y saltan al cambiar (`POP_SCALE = 1.28`, 0,2 s: `hud.gd:41-43`). Sin vidas,
panel apagado y `ELIMINADO`. Arriba en el centro, reloj `m:ss` redondeado hacia arriba (`format_clock`,
`hud.gd:99-108`) que parpadea en rojo los últimos 10 s (`TIMER_WARNING_MS = 10000`, `hud.gd:44-47`). Visible en
`COUNTDOWN`, `PLAYING`, `ROUND_END` (`hud.gd:383-386`).

Añadidos al HUD: línea de enfriamiento de la habilidad en el borde inferior de cada panel (`AbilityHudView`,
`src/abilities/ability_hud_view.gd:1-10`); munición del arma junto al panel, en rojo con 0 y `INF` con la pistola
dorada (`AmmoHud`, `src/weapons/ammo_hud.gd:1-7`, `ammo_hud.gd:19`). En el mundo: arco de enfriamiento sobre la cabeza
de los jugadores de este PC (`AbilityCooldownView`), corona del ganador anterior (`Crown`), parpadeo de invencibilidad
(`InvincibleBlink`), brillo de carga (`ChargeGlow`), marca de conexión perdida (`ConnectionMarks`).

Ayuda en pantalla (`DebugOverlay`, `src/ui/debug_overlay.gd`): en el juego exportado muestra solo `PLAYER_HELP`
(controles de Teclado 1, Teclado 2 y Mando, "Abajo + saltar bajar de una plataforma", "F3 datos de red", "Esc o
Start menu") y los avisos cortos (8 s, `NOTICE_MS`) (`debug_overlay.gd:7-24`, `debug_overlay.gd:71-76`). En builds de
depuración añade `HELP`, velocidad, estado (en suelo, en el aire, aturdido, atacando, cargando, escudo), fps,
dispositivos y % (`debug_overlay.gd:77-118`). Se quita con Opciones > `Ayuda en pantalla` (`src/game/main.gd:503-506`).
El texto de `PLAYER_HELP` está escrito a mano, no sale del Input Map.

Panel de análisis F2 (`AnalysisPanel`, `src/ui/analysis_panel.gd:1-14`): apagado por defecto; 5 páginas (cadenas de
Markov de las acciones de cada jugador, cadena de la partida con probabilidad de victoria, juego de suma cero
atacar/cubrirse/esperar, decisión de cada finalista con criterios de incertidumbre, última decisión del director de
armas). Solo lee; no para la partida; vale en cualquier pantalla; se rehace cada 250 ms (`REFRESH_MS`). Datos de
`DecisionTracker` (`src/game/main.gd:32-35`). En resultados puede salir una línea con la probabilidad estimada antes
del último KO (`src/ui/results_overlay.gd:10-12`, `SHOW_ODDS = true`, `results_overlay.gd:32`).

`NetDebugOverlay` (F3): modo (`local (sin red)`, `host`, `conectando`, `cliente`), ping, subida, simulador de mala red
y estado de cada títere (`src/ui/net_debug_overlay.gd:1-19`); nace oculto (`net_debug_overlay.gd:40`).

## 9. Persistencia

| Aspecto | Hecho | Fuente |
|---|---|---|
| Clase | `Settings` (`class_name Settings`, `RefCounted` con estado estático; no es autoload) | `src/core/settings.gd:1-5` |
| Formato | `ConfigFile` | `settings.gd:27`, `settings.gd:179` |
| Ruta | `user://settings.cfg` (`DEFAULT_PATH`); con `config/use_custom_user_dir=true` y `config/custom_user_dir_name="stick-brawl"`, en Windows queda en `%APPDATA%\stick-brawl\settings.cfg` | `settings.gd:33`, `project.godot:17-18`, `docs/PRIVACIDAD.md:31` |
| Otras rutas | `--settings-file=<ruta absoluta>`; con `--scenario` y sin ese argumento no hay archivo (solo memoria) | `settings.gd:27-29`, `settings.gd:144-151` (`boot`) |
| Versión de formato | `[meta] version = 1` (`VERSION = 1`); se lee y se pasa a `_migrate`, que con la v1 no hace nada | `settings.gd:32-36`, `settings.gd:364-368`, `settings.gd:386-389` |
| Carga | `Settings.boot()` al arrancar `Main._ready` | `src/game/main.gd:117` (`_ready`, primera línea) |
| Cuándo se guarda | Al salir de Opciones si hubo cambios; al calibrar el mando; al cerrar la intro; al cerrar el final; al contar una victoria | `src/ui/options.gd:320-323`, `src/input/pad_calibration.gd:287`, `src/lobby/arena_lobby.gd:450-454`, `arena_lobby.gd:479-483`, `src/lobby/lore_progress.gd:55-57` |

Esquema (`settings.gd:40-110`, `save` en `settings.gd:176-199`):

| Sección | Clave | Tipo en el archivo | Rango | Defecto |
|---|---|---|---|---|
| `meta` | `version` | int | — | 1 |
| `audio` | `master_volume` | int | 0-100 | 80 |
| `audio` | `sfx_volume` | int | 0-100 | 100 |
| `audio` | `music_volume` | int | 0-100 | 70 |
| `video` | `fullscreen` | bool | true/false | false |
| `video` | `vsync` | bool | | true |
| `video` | `glow` | bool | | true |
| `game` | `screen_shake` | int | 0-100 | 100 |
| `game` | `show_help` | bool | | true |
| `game` | `weapon_director` | int | 0-7 (`WeaponDirector.Mode`) | 1 (Bayes) |
| `input` | `pad_deadzone` | int | 10-50 | 25 |
| `pad_rest` | `g<8 letras>_<lx\|ly\|rx\|ry>` (por mando y eje) | int (milésimas) | -1000 a 1000; máx. 64 claves | (no se escribe) |
| `player` | `name_hex` | String (UTF-8 en hexadecimal) | hasta 128 cifras hex | (no se escribe si no hay nombre) |
| `progress` | `intro_seen` | int | 0 a 1 000 000 | (no se escribe hasta usarse; se lee como 0) |
| `progress` | `wins` | int | 0 a 1 000 000 | ídem; a las 10 (`WINS_FOR_ENDING`) se desbloquea el final |
| `progress` | `ending_seen` | int | 0 a 1 000 000 | ídem |

Fuentes del esquema: secciones `settings.gd:74-84`, defectos `settings.gd:63-73`, rangos `settings.gd:85-87` y
`settings.gd:448-456`, `pad_rest` `settings.gd:88-93` y `settings.gd:464-472`, nombre `settings.gd:94-95`,
`settings.gd:110`, `progress` `settings.gd:102-109`, `lore_progress.gd:13`.

Archivo ausente o corrupto (`settings.gd:358-359`, `settings.gd:360-446`):

- Si no existe, no se puede abrir, está vacío o pasa de `MAX_FILE_BYTES = 65536`: se ignora y todo queda por defecto
  (`settings.gd:38`, `settings.gd:396-404`).
- Antes de `ConfigFile.parse` el texto se limpia (`clean_text`): solo pasan cabeceras `[seccion]` y líneas
  `clave=número`, `clave=true/false` o `name_hex="hex"`; una línea con bytes no ASCII imprimibles se descarta; se
  ignoran espacios y tabuladores (`settings.gd:416-445`).
- Si `parse` falla: se ignora el archivo (`settings.gd:410-412`).
- Valor de tipo equivocado: el de por defecto; número fuera de rango: se recorta (`sanitize`, `settings.gd:298-315`;
  `sanitize_progress` `settings.gd:566-570`; `sanitize_weapon_director` `settings.gd:574-578`; `decode_name_hex`
  `settings.gd:583-591`).
- Error al guardar: `push_warning("Settings: no se pudo guardar ...")` y se devuelve el error (`settings.gd:196-199`).
- No hay copia de seguridad ni archivo de partida: el juego no guarda partidas, solo ajustes y el progreso del lore.

Otros datos en esa carpeta: caché de EOS `user://eosg-cache` (`src/net/transports/eos_service.gd:269`,
`docs/PRIVACIDAD.md:31`).

## 10. Observaciones de coherencia documento-build (para decidir)

1. **No hay menú principal en el juego normal.** El build abre en la sala jugable; `MainMenu` solo aparece con
   `--classic-menu` (`src/game/main.gd:47-50`, `main.gd:70-72`, `main.gd:218-225`). La guía pide "menú principal" y
   la P2 habla de un botón "Créditos" "en el menú principal": habrá que decidir si P2 va en `LobbyMenu` (lo que ve el
   jugador con Esc en la sala) o si se documenta la sala como menú principal.
2. **Sin pausa ni reinicio** (P1 pendiente): `MatchMenu` dice "La partida sigue: aqui no hay pausa"
   (`src/ui/match_menu.gd:3-7`, `match_menu.gd:36`). La guía exige "pausa y reinicio" (Tabla 3).
3. **Texto de `MatchMenu` para el cliente**: "Dejas la partida y vuelves al menu principal." (`match_menu.gd:43`),
   pero con la sala activa el cliente vuelve a su sala local (`main.gd:280-290` -> `main.gd:753-776` -> `open_menu`
   -> `start_local_game`).
4. **Opción "sin habilidades" inalcanzable en el build normal**: solo se cambia con H / LB del lobby de paneles; en la
   sala esas pulsaciones se ignoran (`src/input/device_join.gd:170-172`, `device_join.gd:389-415`) y no hay caja para
   ello (cajas creadas en `src/lobby/arena_lobby.gd:285-298`). Si se documenta como función del juego, no existiría en el build.
5. **Teclas fuera del Input Map tras P3**: las de unirse en la sala (`ARENA_KB1_KEYS`, `ARENA_KB2_KEYS`,
   `device_join.gd:85-98`), salir (Tab/Retroceso, `device_join.gd:113-114`), menús (Esc fijo,
   `match_menu.gd:33`, `lobby_menu.gd:363-366`) y la ayuda `PLAYER_HELP` (`debug_overlay.gd:12-20`) están escritas a
   mano. Hoy coinciden con el Input Map; si alguien cambia una tecla en Project Settings, esas no la siguen.
6. **El mando no tiene acciones en el Input Map** (`GamepadInputProvider.BUTTONS`, constantes). La Tabla 21 de la
   guía tiene columna "Mando": se puede rellenar desde las constantes, pero no son acciones de Project Settings.
7. **La "corona" no es del líder en curso**: la lleva el ganador de la partida anterior (`match_state.gd:24-26`).
8. **Estados del jugador**: no hay un `enum` único; el diagrama de estados tendrá que componer las máquinas de la
   sección 3.1.
9. **Ronda = partida**: con `rounds_per_match = 1` el `ROUND_END` siempre lleva a `MATCH_END`.
10. **Habilidades por color, no por jugador**: cada jugador solo tiene la habilidad de su color; dash y blink solo
    existen para quien juegue de rojo y amarillo (`src/abilities/ability_db.gd:20-21`).

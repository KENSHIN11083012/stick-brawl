# Hechos A3: pruebas, calidad y build

Inventario de hechos del repositorio para el capítulo 6 (calidad y pruebas), la gestión de configuración y la deuda
técnica (cap. 5) y el despliegue (cap. 7). No va en el PDF. Cada dato lleva su fuente (`ruta:línea`, commit o archivo
de `.out\`).

- Base: commit `76e0963` (2026-10-21, "chore(release): version 0.2.0") más los cambios sin commit de la sub-fase P3
  (`project.godot` sección `[input]`, `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd`,
  `tests/unit/test_input_map_actions.gd`). Inventario hecho el 2026-10-23 leyendo el árbol de trabajo, sin ejecutar
  Godot ni ningún script de `tools\`.
- `.out\` no se versiona (`.gitignore:8`): lo que se cita de ahí (`.out\gut.xml`, `.out\gate_times.txt`,
  `.out\failures\`) es el estado de este PC el 2026-10-23 y no existe en el repositorio.
- Los ID `PU-xx` y `DF-xx` de este archivo son **provisionales**: hay que pasarlos por `docs/parcial/_ids.md`
  antes de usarlos en el documento.

## 0. Cifras

| Dato | Valor | Fuente |
|---|---|---|
| Archivos de prueba unitaria | 140 (`tests/unit/test_*.gd`) | `ls tests/unit` |
| Funciones `test_` | 1968 | `grep -c "^func test_"` sobre los 140 archivos; `.out\gut.xml` (2026-10-23 13:16): `tests="1968" failures="0"`, 140 `testsuite`, 0 `skipped` |
| Complemento de pruebas | GUT 9.7.1 | `addons/gut/plugin.cfg` (`version="9.7.1"`), `VERSIONS.md:9` |
| Escenarios M1 del gate (un proceso, headless) | 98 escenarios, 262 corridas (suma de semillas) | `tools/gate.ps1:68-350` |
| Pares de red M2 del gate (2-3 procesos, tiempo real) | 176 pares de 56 escenarios | `tools/gate.ps1:354-646` |
| Archivos de escenario | 105 `src/debug/scenarios/sc_*.gd` (98 en M1, `arena_online` y `net_smoke` solo en M2, 5 manuales) | `ls src/debug/scenarios` |
| Commits | 148; 121 con línea `Gate:` | `git log` |
| Último gate completo en un commit | `Gate: import OK \| lint OK \| fmt OK \| gut 1961/1961 \| M1 262/262 \| M2 176/176` | commit `76e0963` (2026-10-21) |
| Scripts de juego revisados por el lint | 345 `.gd` en `src/` | `find src -name "*.gd"` |
| Reglas de lint | 9 (R1-R9) | `tools/check_rules.ps1:9-28` |
| Marcas TODO/FIXME reales en `src/` | 0 (las 7 coincidencias son la palabra "TODO(S)" en comentarios en español) | `grep -rn "TODO\|FIXME\|HACK\|XXX" src/` |

## 1. Pruebas unitarias (GUT)

### 1.1 Cómo se ejecutan

- Por línea de comandos solo con `tools\run_tests.ps1` (`CLAUDE.md:27`). Lanza el Godot de consola fijado
  (`.tools\godot\Godot_v4.7.2-stable_win64_console.exe`, `tools/_godot.ps1:7`) con estos argumentos
  (`tools/run_tests.ps1:12-13` y `tools/_godot.ps1:48`):

  ```powershell
  Godot_v4.7.2-stable_win64_console.exe --path <proyecto> --log-file .out\logs\tests.log `
      --headless --fixed-fps 120 -s addons/gut/gut_cmdln.gd -gexit -gdisable_colors `
      -gjunit_xml_file=<proyecto>/.out/gut.xml
  ```

- `run_tests.ps1` no pasa `-gdir`: los directorios salen de `.gutconfig.json` (`"dirs": ["res://tests/unit/"]`,
  `include_subdirs`, prefijo `test_`, sufijo `.gd`, `should_exit`, `log_level 1`, `disable_colors`;
  `.gutconfig.json:1-9`).
- Reporte JUnit XML en `.out\gut.xml` (`tools/run_tests.ps1:8-10`). El script lee `testsuites.tests` y
  `testsuites.failures` del XML (`run_tests.ps1:18-22`) y escribe `gut: tests=N failures=M xml=True`.
- Verde = corrida limpia (sin timeout, exit 0, log existente, sin líneas `SCRIPT ERROR|SHADER ERROR|ERROR:`
  salvo `tools/log_allowlist.txt`) **y** `gut.xml` existe **y** tests ≥ 1 **y** fallos = 0 (`run_tests.ps1:2`,
  `:25-28`; `tools/_godot.ps1:10`; ADR-001 en `docs/DECISIONS.md:44-67`). Timeout por defecto 300 s
  (`run_tests.ps1:4`).
- Convenciones: `tests\unit\test_*.gd`, `extends GutTest`; física con `await wait_physics_frames(n)`, nunca
  `wait_seconds`; solo umbrales sobre ventanas de ticks (`CLAUDE.md:64-65`).
- Tests en cuarentena: ninguno (`docs/STATUS.md:3499-3501`).
- `test_scripts_compile.gd` carga todos los `.gd` de `src/` porque `--import` no compila los scripts sin
  `class_name` (`tests/unit/test_scripts_compile.gd:1-13`; ADR-001, `docs/DECISIONS.md:62-63`).
- Desde el editor: panel GUT. [DESCONOCIDO: no hay en el repo una captura ni instrucciones del panel GUT del editor;
  todo lo documentado es por línea de comandos].

### 1.2 Inventario por área

Agrupación hecha para este inventario (no existe en el repo); los números salen de contar `^func test_`.

| Área | Archivos | Funciones `test_` |
|---|---|---|
| A. Reglas de partida y fases | 6 | 110 |
| B. Combate: golpes, %, knockback, escudo | 16 | 248 |
| C. Stickman: ragdoll, músculos, movimiento, dibujo | 10 | 115 |
| D. Habilidades por color | 6 | 69 |
| E. Armas | 13 | 222 |
| F. Niveles, mapas, trampas, mecánicas y jefes | 24 | 261 |
| G. Entrada y dispositivos | 9 | 135 |
| H. Red, registro de jugadores y nombres | 14 | 206 |
| I. Vestíbulo jugable | 2 | 27 |
| J. Interfaz y ajustes | 7 | 132 |
| K. Audio | 7 | 76 |
| L. Efectos visuales, cámara e icono | 8 | 85 |
| M. Lore (escenas mudas) | 4 | 23 |
| N. Teoría de decisiones | 12 | 256 |
| O. Infraestructura de pruebas | 2 | 3 |
| **Total** | **140** | **1968** |

Qué verifica cada archivo (resumen de su cabecera `##` o, si no tiene, de sus nombres de test):

**A. Reglas de partida y fases**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_match_rules.gd` | 19 | `MatchRules` como funciones puras: valores por defecto (3 vidas, 300 s, reaparición 1500 ms, invencible 2000 ms), un KO quita una vida, quién gana (último en pie; por tiempo: más vidas, luego menos %, si no empate), punto de aparición más lejano, crédito del KO |
| `test_match_state.gd` | 13 | `MatchState` (host): el estado solo cambia al aplicar el evento del host; `COUNTDOWN` pasa a `PLAYING` cuando el reloj llega; solo el host pone el %; cada aparición empieza a 0 % |
| `test_match_stocks.gd` | 17 | Vidas, reloj e invencibilidad en `MatchState` y los mensajes que los llevan (ida y vuelta, datos rotos); un cliente no puede anunciar |
| `test_match_referee.gd` | 30 | `MatchReferee`: reparto de vidas y tiempo, KO válido quita una vida, descartes, reaparición a 1,5 s lejos de los demás e invencible, KO forzado fuera de la zona (1 s) o por silencio (3 s), crédito del KO, ganador, tiempo agotado, corona |
| `test_round_flow.gd` | 19 | `RoundFlow` y `LevelLoader`: empezar exige 2 jugadores y todos listos, carga y cuenta atrás, fin de ronda solo en `PLAYING`, la última ronda termina la partida, vuelta al lobby, el host rechaza peers fuera del lobby |
| `test_slow_motion.gd` | 12 | Cámara lenta del KO final: curva de `data/slow_motion.tres`, cuándo toca y `GameFeel` con `MatchState` |

**B. Combate**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_knockback.gd` | 15 | `Knockback`: la fórmula contra la tabla de `docs/PLAN.md` 5.8; crece con el %, el peso, velocidad de lanzamiento con tope, dirección, hitstun acotado, flinch |
| `test_hitstun.gd` | 13 | Aturdimiento: fuerza mínima mientras dura y recuperación; la misma velocidad en todos los cuerpos; tope; flinch |
| `test_combat_authority.gd` | 33 | `CombatAuthority` (host): golpe en cuatro pasos en un tick, 5 jabs = 25 %, números de la fórmula, descartes (malformado, fuera de `PLAYING`, atacante ajeno, a sí mismo, otra vida, invencible, duplicado, cooldown, demasiado lejos), víctima remota, plazo de 400 ms |
| `test_attack_controller.gd` | 24 | `AttackController`: un toque da el jab al soltar, mantener `charge_ticks` da el golpe fuerte, fases y ventana activa de `AttackData`, cooldown, el aturdimiento cancela, `attack_seq` de 16 bits, poses |
| `test_attack_data.gd` | 10 | Validación de `AttackData` (id 1-255, nombre, rangos) y tiempos derivados |
| `test_attack_ledger.gd` | 13 | `AttackLedger`: el host descarta golpes repetidos y ataques más rápidos que el cooldown |
| `test_attack_lunge.gd` | 9 | Impulso del golpe: el atacante avanza, el alcance efectivo crece, no se sale de la plataforma ni estira articulaciones |
| `test_attack_lunge_world.gd` | 6 | Impulso en el aire recortado hacia arriba (decisión de Erick, 2026-10-13) y sobre plataforma móvil |
| `test_attack_style.gd` | 12 | Animación del golpe (preparación, arco, seguimiento, alternancia de brazos) sin cambiar daños ni tiempos |
| `test_aimed_attack.gd` | 18 | Ataques apuntados: hitbox orientado al apuntado, poses del puñetazo, etapas, `PlayerInput.aim` |
| `test_hit_detection.gd` | 20 | Montaje de hitbox y hurtbox en el stickman simulado y en el títere; a quién avisa el hitbox |
| `test_hit_feel.gd` | 18 | `HitFeel`: qué efectos pide cada golpe (chispas, sonido, pausa de golpe, sacudida) |
| `test_shield.gd` | 23 | Escudo fuera de su máquina de estados: snapshot (marca `BLOCKING`, byte 7), títere, decisión de `CombatAuthority` con el escudo levantado |
| `test_shield_controller.gd` | 16 | Máquina de estados `ShieldController` y `ShieldData`: levantar en 2 ticks, máximo 120 ticks, cooldown 120, castigo al atacante 60 ticks, cobertura 100° |
| `test_charge_glow.gd` | 6 | Brillo del brazo mientras se carga el golpe, también en títeres (marca `CHARGING`) |
| `test_content_db.gd` | 12 | `ContentDB` válido; ids únicos y estables; números del jab y del golpe fuerte del plan |

**C. Stickman**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_stickman_config.gd` | 8 | `data/stickman_config.tres`: medidas, proporción de masas ≤ 5:1, inercias, juntas; el stickman construido tiene 11 cuerpos y 10 juntas |
| `test_muscles.gd` | 7 | Músculos con PD implícito: inercias efectivas, estabilidad a 120 Hz, ejemplo de 5 Hz resuelto |
| `test_balance.gd` | 7 | `Balance`: sustentación de la cadera, tope, hundimiento < 1 px, freno, histéresis de "en el suelo" |
| `test_locomotion.gd` | 10 | Carrera: velocidad y orientación, zona muerta del stick, cadencia, ciclo de carrera dentro de los límites |
| `test_jump.gd` | 10 | Salto: uno en el suelo, coyote, saltos aéreos limitados que se recargan al aterrizar, buffer, abajo + salto atraviesa la plataforma |
| `test_softness.gd` | 13 | "Cuerpos de gelatina": blandura al recibir un golpe y levantarse sin tirones |
| `test_pose_library.gd` | 9 | Geometría de las poses de la biblioteca |
| `test_pose_motion.gd` | 26 | `PoseMotion`: respiración, inclinación y mezclas (solo cuentas) |
| `test_limb_path.gd` | 15 | `LimbPath` y `StickmanView`: cada miembro es una línea por sus articulaciones; mismo color |
| `test_stickman_view.gd` | 10 | `StickmanView`: dibuja la pose, `hold_for`, destello |

**D. Habilidades**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_ability_authority.gd` | 17 | `AbilityAuthority` (host): controlador por color, uso válido difundido, segundo uso antes del cooldown denegado, horas acotadas, opción "sin habilidades", el aturdimiento corta la embestida, golpe de la embestida 10 % |
| `test_ability_blink.gd` | 13 | Blink: sitio libre en 8 direcciones, para antes de una pared, sin sitio no sale, mueve los 11 cuerpos una vez, no sale de la zona, contador con la pose |
| `test_ability_hud_view.gd` | 6 | Línea de cooldown del HUD (`AbilityHudView`) |
| `test_ability_ledger.gd` | 18 | `AbilityLedger` (cooldown), `AbilityMessage`, `AbilityDB`, números de la embestida, sonidos y partículas |
| `test_ability_shockwave.gd` | 7 | Onda de choque: cono en 8 direcciones, lanzamiento, a quién da |
| `test_ability_stomp.gd` | 8 | Pisotón: radio de la onda, números, picado recto, aterrizaje; no desde el suelo |

**E. Armas**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_weapon_data.gd` | 9 | Armas en `ContentDB`: ids estables, válidas, pistola con los números del plan 5.7 |
| `test_weapon_holding.gd` | 25 | Recoger, lanzar y soltar (host): mensajes, el primero que la pide se la queda, descartes, el arma lanzada vuela hacia el apuntado |
| `test_weapon_messages.gd` | 10 | Bytes de los mensajes de armas: ida y vuelta, tamaños exactos, datos rotos |
| `test_weapon_spawner.gd` | 18 | `WeaponSpawner`: cuándo, cuál y dónde cae un arma; nunca sobre una caja; `LooseWeapon.Track` |
| `test_weapon_support.gd` | 2 | Un arma que pierde el apoyo se despierta y cae (`WeaponAuthority._host_wake_unsupported`) |
| `test_weapon_director.gd` | 25 | `WeaponDirector` (teoría de decisiones) sobre un ejemplo resuelto a mano |
| `test_armed_strike.gd` | 6 | Con arma: brazo cercano, sin carga, disparar no impulsa, espada y lanza hacia el apuntado |
| `test_melee_weapons.gd` | 16 | Espada y lanza: números del plan, ataque del arma, quién puede darlo, descartes del host |
| `test_pistol.gd` | 17 | Disparos de pistola (host): munición, cadencia, descartes, tirador remoto comprobado contra su último snapshot |
| `test_guns.gd` | 12 | Uzi, escopeta (abanico fijo de perdigones) y sniper (línea de mira) |
| `test_guns2.gd` | 34 | Armas de fuego ids 10-19: números, dibujo, ráfaga, munición infinita, explosión de la bala, retroceso, rebotes |
| `test_launchers.gd` | 21 | Lanzacohetes, lanzagranadas y propulsor en el host |
| `test_projectiles.gd` | 27 | Trayectoria como fórmula, pasos fijos, rebote, caída del daño con la distancia, mecha, mensajes |

**F. Niveles, mapas, trampas, mecánicas y jefes**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_levels.gd` | 32 | Tabla de niveles y reglas de diseño de `Level.validate()` (niveles rotos fabricados a mano) |
| `test_level_def.gd` | 12 | `LevelDef`, `LevelBuilder`, `LevelTheme`, `LevelSkin` |
| `test_level_catalog.gd` | 13 | Todo el catálogo de mapas: carga, `LevelDef.validate`, `Level.validate`, `LevelAudit`; ids únicos; < 250 ms por mapa (`MAX_MS_PER_MAP`, `:11`) |
| `test_level_rotation.gd` | 17 | Rotación de mapas: al azar, por tema, en orden, concreto, temas excluidos |
| `test_level_select.gd` | 20 | Elección de nivel: `LevelPicker`, `LobbyOptions`, mensaje de opciones, permisos |
| `test_trap_spikes.gd` | 20 | Marco de trampas (`Trap`, `TrapAuthority`) y pinchos del nivel 4 (15 %, cooldown, invencible) |
| `test_trap_lava.gd` | 6 | Lava del nivel 5: 12 % recto hacia arriba, nunca muerte instantánea |
| `test_trap_saw.gd` | 10 | Sierra del nivel 2: 14 %, vaivén y giro función de la hora de la ronda |
| `test_trap_laser.gd` | 10 | Láser del nivel 3: 10 % cada 0,25 s y ciclo apagado/aviso/encendido |
| `test_trap_crates.gd` | 14 | Cajas rompibles del nivel 1: sólidas, sin daño, aguante que decide el host |
| `test_trap_prediction.gd` | 9 | El PC de la víctima aplica el lanzamiento de la trampa al detectar el toque (`CombatAuthority.predict_trap_hit`); el host confirma |
| `test_mech_barrels.gd` | 10 | Barriles (`MechBarrel`, `MechKeg`, `PropAuthority`): golpe, bala o explosión lo enciende; explota a la hora del host; cadena |
| `test_mech_belt.gd` | 4 | Cinta transportadora (`MechConveyor`, `MechBelt`) |
| `test_mech_boxes.gd` | 18 | Cajas físicas (`MechBoxes`, `MechStack`, `BoxAuthority`): simulación del host en su mundo aparte |
| `test_mech_chains.gd` | 6 | Cadenas (`MechChain`, `MechHang`, `MechLink`): las balas quitan aguante; la plataforma cae con todas rotas |
| `test_mech_crusher.gd` | 7 | Paredes que aplastan (`MechCrusher`, `MechCrush`) |
| `test_mech_ghost.gd` | 5 | Plataforma fantasma (`MechGhost`, `MechBlink`): firme / aviso / fuera |
| `test_mech_ice.gd` | 6 | Hielo rompible (`MechIce`, `MechFrost`) |
| `test_mech_pendulum.gd` | 6 | Péndulo (`MechPendulum`, `MechSwing`) |
| `test_mech_pillar.gd` | 7 | Pilar que se hunde (`MechPillar`, `MechSink`, `PillarAuthority`) |
| `test_mech_platform.gd` | 9 | Plataformas móviles (`MechPlatform`, `MechPath`) |
| `test_mech_surface.gd` | 6 | `MechSurface`: suelo que se mueve |
| `test_mech_sweep.gd` | 6 | Láser de barrido (`MechSweepLaser`, `MechSweep`) |
| `test_bosses.gd` | 8 | Guardianes del trono: patrón función de la hora, mareo, qué quita aguante; Portero, Armadura, Bufón y Trono |

**G. Entrada y dispositivos**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_player_input.gd` | 10 | `PlayerInput`: `just_pressed`/`just_released` duran un tick, bits, proveedor de guion |
| `test_input_devices.gd` | 21 | Teclado y mando por el camino real (Input → `InputRouter` → proveedor), `ButtonLatch`, zona muerta |
| `test_input_router.gd` | 14 | `InputRouter`: qué dispositivo maneja a cada jugador local |
| `test_input_map_actions.gd` | 7 | **Sin commit (P3).** Acciones `kb1_*`/`kb2_*` declaradas en el Input Map con las teclas por defecto de `KeyboardInputProvider`; el proveedor lee esas teclas; los dos teclados no comparten tecla; ratón solo en `kb1_attack` y `kb1_block` |
| `test_mouse_aim.gd` | 14 | Ratón de KB1 (clic izquierdo atacar, derecho bloquear) y apuntado al cursor en coordenadas del mundo |
| `test_pad_calibration.gd` | 35 | Deriva del stick: aprender el reposo, compensarlo, guardarlo por GUID, aislar las pruebas de los mandos reales |
| `test_pad_menus.gd` | 3 | Pantallas que un mando maneja solo; un stick con deriva no mueve el foco |
| `test_device_join.gd` | 28 | `DeviceJoin`: unirse y salir pulsando, 4 dispositivos, quinto rechazado, desconexión de mando, listo, color |
| `test_cmd_args.gd` | 3 | `CmdArgs`: clave=valor, banderas y argumentos mal formados |

**H. Red, registro y nombres**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_protocol.gd` | 29 | `Protocol`: mensajes de ida y vuelta, datos rotos rechazados, tipos únicos y nunca cero |
| `test_net_clock.gd` | 8 | Desfase entre el reloj del cliente y la hora del host |
| `test_net_sim.gd` | 18 | El simulador de mala red respeta lo fiable y lo ordenado |
| `test_offline_rpc.gd` | 7 | En local el juego usa el mismo camino de mensajes que el host |
| `test_snapshot_buffer.gd` | 12 | El buffer de snapshots da la pose de cualquier instante intermedio |
| `test_interp_delay.gd` | 19 | Retraso de interpolación del títere adaptado a la latencia |
| `test_ragdoll_codec.gd` | 12 | Codec de la pose: repetible en todo el rango |
| `test_silence_watch.gd` | 13 | Un peer se da por caído tras `TIMEOUT_MS` de silencio |
| `test_connection_marks.gd` | 9 | Marca "sin señal" a los 2 s sin datos |
| `test_lan_discovery.gd` | 20 | `LanDiscovery`: baliza, filtro, de punta a punta por 127.0.0.1 |
| `test_eos_room.gd` | 7 | Códigos de sala de EOS; sin credenciales no se toca EOS; `NetManager` vuelve a ENet si falla |
| `test_eos_service.gd` | 5 | La extensión EOSG carga; credenciales buenas, rotas e incompletas |
| `test_player_registry.gd` | 16 | Registro: 4 huecos en orden, quinto rechazado, colores únicos |
| `test_player_names.gd` | 31 | Nombres: limpieza (16 caracteres), viaje por red, permisos, guardado, corona |

**I. Vestíbulo jugable**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_arena_lobby.gd` | 12 | Geometría del golpe a las cajas y reglas de `DeviceJoin` en la sala (`arena_mode`) |
| `test_arena_rooms.gd` | 15 | Sala online: geometría, puerta, caja de meterse, recuadro de unirse por IP, dirección de red local |

**J. Interfaz y ajustes**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_hud.gd` | 34 | `Hud` (color del %, textos, iconos de vidas, paneles), `ResultsOverlay` y `Crown`, a 1280x720 y 1920x1080 |
| `test_options.gd` | 16 | Opciones: filas, foco, acciones `ui_*`, guardado al salir |
| `test_settings.gd` | 19 | `Settings`: defectos, guardar y leer, archivos rotos, volumen de los buses (archivos en `.out/tests/settings/`) |
| `test_controls_screen.gd` | 15 | Pantalla "Controles": su tabla sale de los proveedores de entrada; se abre desde Opciones y se cierra con "Volver", Esc o B |
| `test_match_menu.gd` | 18 | `MatchMenu`: Esc/Start, entradas de host y cliente, confirmación al salir, entrada en suspenso de `InputRouter` |
| `test_ui_theme.gd` | 13 | `UiTheme` único, foco visible, contraste, fondos de menú |
| `test_analysis_panel.gd` | 17 | `ReportText` y `AnalysisPanel` (F2) |

**K. Audio**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_music_player.gd` | 9 | `MusicPlayer`: bus Music, volumen de Opciones, pista por fase, fundidos |
| `test_music_synth.gd` | 15 | `MusicSynth`: dos bucles de duración exacta, sin saturar ni clic, deterministas (`MAX_RENDER_MS` 8000, `:13`) |
| `test_sfx_events.gd` | 13 | Qué sonido pide cada evento de armas (las 19), trampas y mecánicas |
| `test_sfx_export.gd` | 2 | Deja los efectos como WAV en `.out\sfx\` y comprueba los archivos |
| `test_sfx_player.gd` | 14 | `SfxPlayer`: contadores, límite de voces, panorama, bus |
| `test_sfx_synth.gd` | 12 | `SfxSynth` y `SfxLibrary`: duración, sin saturar ni clic, determinista y rápido (`MAX_RENDER_ALL_MS` 500, `:9`) |
| `test_sfx_world.gd` | 11 | `SfxGuns` y `SfxTraps`: picos por categoría, familias distinguibles |

**L. Efectos visuales, cámara e icono**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_fx_backdrop.gd` | 10 | Fondos generados (`BackdropDesign`, `Backdrop`) |
| `test_fx_look.gd` | 11 | Cuenta atrás, figura del stickman, entorno del glow, colores del nivel |
| `test_fx_particles.gd` | 13 | `FxParticles`: tipos, tope de partículas vivas, caducidad, semilla |
| `test_fx_rig.gd` | 13 | `FxRig` con `SpawnManager`: ráfagas por señales |
| `test_camera_framing.gd` | 20 | `CameraFraming` y fases en que se enciende `CameraRig` |
| `test_camera_shake.gd` | 10 | `CameraShake` por trauma |
| `test_shot_image.gd` | 3 | `ShotImage`: color lineal a sRGB de 8 bits |
| `test_app_icon.gd` | 5 | Icono declarado en `project.godot`, PNG igual al de `IconMaker`, dibujo determinista |

**M. Lore**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_mute_scenes.gd` | 11 | `ScenePose`, `MuteScene` (función pura de la hora), introducción y mural, lo que guarda `Settings` del lore; los golpes declarados tocan |
| `test_lore_ending.gd` | 5 | `LoreProgress`: una victoria por partida ganada en este PC; la décima desbloquea el final; la escena del final |
| `test_crown_ceremony.gd` | 4 | Ceremonia de la corona en `ResultsOverlay` |
| `test_theme_story.gd` | 3 | Dibujo del viaje de la corona por tema en `Backdrop` |

**N. Teoría de decisiones**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_action_predictor.gd` | 24 | `ActionStates` y `ActionPredictor` (cadena de Markov de acciones) |
| `test_bayes_posterior.gd` | 12 | `BayesPosterior` (ejemplo Goferbroke) |
| `test_decision_tracker.gd` | 21 | `DecisionTracker`: observación de la partida y probabilidad de victoria |
| `test_decision_tree.gd` | 14 | `DecisionTree` (Goferbroke) |
| `test_encounter_log.gd` | 17 | `EncounterLog`: cruces y daño neto |
| `test_game_report.gd` | 22 | `GameReport` (suma cero) y `DecisionAdvice` |
| `test_markov_chain.gd` | 30 | `MarkovChain`: estimación, n pasos, estacionaria, absorción |
| `test_match_chain.gd` | 20 | `MatchChain`: la partida por vidas como cadena absorbente |
| `test_matrix_math.gd` | 18 | `MatrixMath` |
| `test_payoff_matrix.gd` | 27 | `PayoffMatrix`: criterios con matriz de pagos |
| `test_utility_function.gd` | 22 | `UtilityFunction` |
| `test_zero_sum_game.gd` | 29 | `ZeroSumGame`: dominancia, punto de silla, estrategias mixtas |

**O. Infraestructura**

| Archivo | `test_` | Qué verifica |
|---|---|---|
| `test_smoke.gd` | 2 | El runner funciona y la física corre al tick fijado |
| `test_scripts_compile.gd` | 1 | Todos los `.gd` de `src/` compilan |

### 1.3 Pruebas candidatas a PU-xx (40)

Pruebas sobre lógica del juego (no triviales). La columna "regla" copia lo que la prueba afirma; el RF o la regla de
negocio del capítulo 3 se asigna al trazar ([PENDIENTE: ID de RF/RN de cada una en `_ids.md`]).

| PU (prov.) | Archivo::función (línea) | Regla que verifica | Fuente de la regla |
|---|---|---|---|
| PU-01 | `test_match_rules.gd::test_defaults_are_the_ones_of_the_plan` (:7) | 3 vidas, 300 s, reaparición 1500 ms, invencible 2000 ms, KO forzado fuera 1000 ms, por silencio 3000 ms | `docs/PLAN.md:249` |
| PU-02 | `test_match_rules.gd::test_a_ko_takes_exactly_one_stock_and_never_goes_below_zero` (:16) | Un KO quita exactamente una vida; nunca baja de 0 | `MatchRules.stocks_after_ko` |
| PU-03 | `test_match_rules.gd::test_last_standing_wins_only_if_the_round_started_with_several` (:44) | Gana el último en pie solo si la ronda empezó con varios | `MatchRules` |
| PU-04 | `test_match_rules.gd::test_time_out_same_stocks_lower_percent_wins` (:63) | Tiempo agotado con las mismas vidas: gana el de menor % | `docs/PLAN.md:249` |
| PU-05 | `test_match_rules.gd::test_time_out_same_stocks_and_percent_is_a_draw` (:71) | Mismas vidas y mismo %: empate | `MatchRules` |
| PU-06 | `test_match_rules.gd::test_ko_credit_goes_to_a_recent_attacker_only` (:155) | El KO se acredita al último atacante dentro de `KO_CREDIT_WINDOW_MS`; nunca a sí mismo | `MatchRules.credit_ko` |
| PU-07 | `test_knockback.gd::test_formula_matches_the_plan_table` (:16) | Fórmula del knockback = tabla de `docs/PLAN.md` 5.8 (tolerancia 0,05) | `tests/unit/test_knockback.gd:5-13` |
| PU-08 | `test_knockback.gd::test_knockback_grows_strictly_with_percent` (:32) | A más %, más knockback | Reglas tipo Smash |
| PU-09 | `test_knockback.gd::test_low_knockback_is_only_a_flinch` (:166) | Un knockback bajo solo sacude (flinch), no lanza | `Knockback` |
| PU-10 | `test_combat_authority.gd::test_five_jabs_add_up_to_exactly_25` (:104) | El jab suma 5 %: cinco jabs = 25,0 %; golpes numerados sin huecos | `docs/STATUS.md:15-16` |
| PU-11 | `test_combat_authority.gd::test_invincible_victim_is_not_hit` (:279) | Un jugador invencible no recibe golpes | `MatchRules.INVINCIBLE_MS` |
| PU-12 | `test_combat_authority.gd::test_attack_faster_than_the_cooldown_is_discarded` (:269) | El host descarta ataques más rápidos que el cooldown | `AttackLedger` |
| PU-13 | `test_match_state.gd::test_countdown_becomes_playing_when_the_clock_reaches_the_start` (:83) | Máquina de fases: `COUNTDOWN` → `PLAYING` cuando el reloj llega a la hora | `RoundFlow` (fases `LOBBY`, `LOADING`, `COUNTDOWN`, `PLAYING`, `ROUND_END`, `MATCH_END`; commit `edb2c1c`) |
| PU-14 | `test_round_flow.gd::test_start_needs_two_players` (:73) | La partida necesita 2 jugadores | `RoundFlow` |
| PU-15 | `test_round_flow.gd::test_start_needs_everyone_ready` (:88) | Todos deben estar listos para empezar | `RoundFlow` |
| PU-16 | `test_round_flow.gd::test_last_round_ends_the_match` (:183) | La última ronda termina la partida (`MATCH_END`) | `RoundFlow` |
| PU-17 | `test_match_referee.gd::test_valid_report_takes_one_stock_and_despawns` (:102) | Un KO válido quita una vida y hace desaparecer al jugador | `MatchReferee` |
| PU-18 | `test_match_referee.gd::test_respawn_after_the_delay_far_from_the_others_and_invincible` (:163) | Reaparece a los 1,5 s, en el punto más alejado, con 0 % e invencible 2 s | `docs/PLAN.md:249` |
| PU-19 | `test_match_referee.gd::test_player_without_stocks_does_not_respawn` (:193) | Sin vidas no reaparece (eliminado) | `MatchReferee` |
| PU-20 | `test_match_referee.gd::test_last_one_standing_wins_after_a_short_pause` (:283) | Condición de victoria: el último en pie gana tras una pausa corta | `MatchReferee` |
| PU-21 | `test_match_referee.gd::test_match_winner_gets_the_crown_and_wears_it` (:390) | El ganador de la partida recibe la corona | `MatchReferee` |
| PU-22 | `test_jump.gd::test_coyote_allows_a_ground_jump_shortly_after_leaving_a_ledge` (:26) | Tiempo de coyote | `data/stickman_config.tres` |
| PU-23 | `test_jump.gd::test_air_jumps_are_limited_per_flight_and_refill_on_landing` (:42) | Saltos aéreos (doble salto) limitados por vuelo; se recargan al aterrizar | `CONFIG.air_jumps` |
| PU-24 | `test_jump.gd::test_down_plus_jump_drops_through_a_oneway_platform` (:72) | Abajo + salto atraviesa una plataforma atravesable | `Jump` |
| PU-25 | `test_attack_controller.gd::test_hold_length_picks_the_attack` (:71) | Toque = jab; mantener `charge_ticks` (36) = golpe fuerte (ataque cargado) | `AttackController` |
| PU-26 | `test_shield_controller.gd::test_shield_numbers_are_the_documented_defaults` (:19) | Escudo: 2 ticks en levantarse, 120 de máximo, 120 de cooldown, 60 de castigo al atacante (0,5 s, plan 5.4), 100° | `data/shield.tres` |
| PU-27 | `test_ability_ledger.gd::test_dash_has_the_plan_numbers` (:249) | Embestida (rojo): 250 px en 0,2 s, cooldown 5 s, ataque 20, 10 % | commit `7db44a8` |
| PU-28 | `test_ability_authority.gd::test_second_use_before_the_cooldown_is_denied_and_answered` (:163) | El host deniega una habilidad antes del cooldown y lo contesta | `AbilityAuthority` |
| PU-29 | `test_ability_blink.gd::test_stops_at_the_last_free_position_before_a_wall` (:56) | Blink nunca acaba dentro de la geometría | `AbilityBlink` |
| PU-30 | `test_weapon_data.gd::test_pistol_has_the_plan_numbers` (:33) | Pistola: 15 balas, 6 %, 0,25 s, semiautomática; arma lanzada 9 % | plan 5.7 (`test_weapon_data.gd`, cabecera) |
| PU-31 | `test_melee_weapons.gd::test_sword_and_spear_have_the_plan_numbers` (:84) | Espada 12 % (lanzada 14 %); lanza 8 % (lanzada 9 %), alcance ≥ 1,5 veces | plan 5.7 |
| PU-32 | `test_weapon_holding.gd::test_two_requests_for_the_same_weapon_give_it_to_the_first` (:235) | Dos piden la misma arma: se la queda el primero | `WeaponAuthority` |
| PU-33 | `test_trap_lava.gd::test_lava_burns_exactly_twelve_percent_and_launches_straight_up` (:140) | Lava: 12 % y lanzamiento recto hacia arriba | `test_trap_lava.gd` (cabecera) |
| PU-34 | `test_trap_spikes.gd::test_valid_touch_opens_a_hit_without_attacker_for_exactly_fifteen_percent` (:240) | Pinchos: 15 % sin atacante | `test_trap_spikes.gd` |
| PU-35 | `test_bosses.gd::test_without_toughness_it_is_stunned_until_it_wakes_up` (:78) | Jefe sin aguante: mareado (no ataca) hasta la hora de despertar | `docs/LORE.md`; `docs/STATUS.md:4466-4474` |
| PU-36 | `test_settings.gd::test_save_and_load_round_trip_for_every_setting` (:65) | Guardado y carga de todos los ajustes | `Settings` |
| PU-37 | `test_options.gd::test_changes_apply_at_once_and_are_saved_on_leaving` (:111) | Los cambios de Opciones se aplican al momento y se guardan al salir | `Options` |
| PU-38 | `test_input_map_actions.gd::test_every_keyboard_action_is_declared_in_project_settings` (:32) | Todas las acciones `kb1_*`/`kb2_*` existen en el Input Map (`project.godot` `[input]`) | `src/input/keyboard_input_provider.gd:22-24` |
| PU-39 | `test_input_map_actions.gd::test_the_two_layouts_never_share_a_key` (:103) | KB1 y KB2 no comparten ninguna tecla | `KeyboardInputProvider` |
| PU-40 | `test_lore_ending.gd::test_the_tenth_win_unlocks_the_ending_when_back_in_the_lobby` (:51) | La décima victoria en este PC desbloquea el final oculto al volver al lobby | `docs/STATUS.md:4451-4457` |

Reserva (si hace falta cambiar alguna):
`test_level_catalog.gd::test_every_map_is_well_written_valid_and_passes_the_audit` (:83, los 56 mapas válidos),
`test_stickman_config.gd::test_built_stickman_has_eleven_bodies_and_ten_joints` (:68, física del ragdoll),
`test_hitstun.gd::test_knockback_is_capped` (:41), `test_settings.gd::test_binary_garbage_gives_defaults` (:103),
`test_player_registry.gd::test_fifth_player_is_rejected` (:38).

### 1.4 Última ejecución conocida

- **2026-10-23 13:16** (árbol con P3, sin commit): `.out\gut.xml` dice `testsuites name="GutTests" failures="0"
  tests="1968"`; 140 `testsuite`, `skipped="0"` en todos; suma de los tiempos de las suites 104,3 s. La misma
  corrida en `.out\gate_times.txt`: `gut 121.2` s (reloj de pared, dentro de un gate; ver 3.3).
- El log de esa corrida (`.out\logs\tests.log`) tiene 34 líneas `WARNING: Nodes with non-equal opposite anchors will
  have their size overridden after _ready().`, todas durante `res://tests/unit/test_hud.gd`. Un `WARNING:` no cuenta
  como fallo (el patrón de error es `^\s*(SCRIPT ERROR|SHADER ERROR|ERROR):`, `tools/_godot.ps1:10`).
- Último gate completo en un commit: `gut 1961/1961` (`76e0963`). La diferencia (+7) son las 7 pruebas de
  `test_input_map_actions.gd` (sin commit).
- [PENDIENTE: ejecutar sobre el tag `v1.0.0`, guardar el XML y una captura en `docs/` como pide la guía, 13.2].

## 2. Pruebas de escenario (casos funcionales automatizados)

### 2.1 Cómo funcionan

- Un escenario es `src/debug/scenarios/sc_<nombre>.gd`; lo lanza el autoload `DebugHarness` con
  `--scenario=<nombre> --seed=<n>` dentro de la escena `Main` de verdad (`project.godot:27`; `tools/run_scene.ps1:1-4`,
  `:37`). Termina solo, con el centinela `HARNESS_DONE ok` o `HARNESS_DONE fail: <motivo>` y una línea
  `SCENARIO_RESULT {json}` (ej.: `.out\failures\20261023-131657_perf4_s1\salida_lanzador.txt`).
- **M1** (`tools\run_scene.ps1`): un proceso, `--headless --fixed-fps 120`, la hora de la partida contada en ticks
  (`--tick-clock`), por eso es determinista (`run_scene.ps1:29-40`). Con `-Visual` abre ventana 1280x720 y guarda un
  PNG en `.out\shots\` (`run_scene.ps1:2-3`, `:31-33`).
- **M2** (`tools\run_net_pair.ps1`): host y clientes como procesos en 127.0.0.1, en tiempo real, nunca
  `--fixed-fps` (`run_net_pair.ps1:1-3`); `--headless --max-fps 120` (`run_net_pair.ps1:1176`). Límites del títere
  frente al real: media ≤ 2 px, p95 ≤ 6 px, retraso ≤ 150 ms (`:21`); con mala red `--net-sim=50,10,3`
  (50 ms ± 10 ms y 3 % de pérdida): ≤ 4 px / ≤ 15 px (`:23-24`); tres procesos con mala red, títere retransmitido
  ≤ 250 ms (`:31`); variantes `_late`: `--net-sim=120,0,0` (`:26`).
- Cada sub-fase añade sus escenarios al gate y nunca se quitan: el gate es también la regresión de todas las fases
  (`tools/gate.ps1:66-67`; `CLAUDE.md:32`).

### 2.2 M1: 98 escenarios, 262 corridas (`tools/gate.ps1:68-350`)

Semillas pares = espejado salvo que se diga. Línea = línea de `tools/gate.ps1`.

| Escenario | Semillas | Qué comprueba | Línea |
|---|---|---|---|
| `engine_probe` | 1 | Que el motor de físicas que corre de verdad es el configurado (Rapier2D); corre solo y primero | 70 |
| `empty` | 1 | El harness arranca, cuenta ticks y cierra | 71 |
| `level_smoke` | 1 | Carga el nivel de prueba, lo encuadra, es válido y sus capas de colisión funcionan | 72 |
| `ragdoll_drop` | 1-3 | Un ragdoll flojo cae sin romperse (articulaciones, valores no finitos, autocolisión, no atraviesa el suelo) | 73 |
| `pose_hold` | 1-3 | Músculos y límites sin gravedad: alcanza la pose y se aquieta | 74 |
| `impulse_stress` | 1-3 | Aturdido lanzado a 1080 y 2600 px/s contra pared y suelo: articulaciones aguantan, nadie atraviesa, tope de velocidad | 75 |
| `area_events` | 1 | Hitbox a 1200 px/s contra hurtbox: exactamente 1 detección por pasada | 76 |
| `respawn` | 1 | 50 reapariciones: sin tirón, sin nodos colgando, coste por tick sin crecer | 77 |
| `oneway` | 1-3 | Plataforma atravesable: subir saltando, quedar encima, bajar con abajo + salto | 78 |
| `pause` | 1 | `get_tree().paused = true` 1 s en plena caída: nada se mueve; al reanudar, misma velocidad y articulaciones intactas (`sc_pause.gd:44`) | 79 |
| `teleport` | 1 | Teletransporte de 200 px quieto y en movimiento (base del Blink) | 80 |
| `perf4` | 1 | Coste por tick con 4 stickmen + 12 cuerpos sueltos (ver sección 7); corre solo | 81 |
| `stand` | 1-3 | De pie 10 s con un empujón lateral: cadera a su altura, torso vertical, se recupera | 82 |
| `run` | 1-3 | Corre 2 s a cada lado y frena: distancia, frenado, simetría, inclinación, orientación | 83 |
| `jump` | 1 | Salto en seis fases: ápice, salto aéreo, coyote, buffer... | 84 |
| `knockback` | 1-3 | Lanzado a 1080/2600 px/s, aturdido 0,9 s ignorando la entrada, se levanta solo | 85 |
| `boot_local` | 1, 2 | Partida rápida local (como `play.cmd --quick`) con teclas simuladas; semilla 2 como el juego exportado | 86 |
| `net_spawn` | 1 | Registro y aparición decidida por el host (en local) | 87 |
| `codec_mirror` | 1 | La pose empaquetada en 74 bytes y reconstruida en un títere: error y marcas | 88 |
| `net_sync` | 1 | Sincronización de ragdolls en local: no se envía nada | 89 |
| `net_drop` | 1 | Bajas bruscas en local | 90 |
| `net_play` | 1 | Partida rápida por `Main` en local | 91 |
| `input_router` | 1 | 4 jugadores locales (KB1, KB2, mando 0, mando 1) por el camino completo de entrada | 92 |
| `device_join` | 1 | Unirse y salir pulsando con KB1, KB2 y tres mandos | 93 |
| `match_flow` | 1 | Fases de partida y carga de nivel sincronizada | 94 |
| `lobby_flow` | 1 | Del menú a la partida y vuelta solo con teclas y botones | 95 |
| `lobby_shot` | 1, 2 | Menú (1) y lobby con 3 huecos (2): nada se sale de la pantalla ni se pisa | 97 |
| `punch` | 1-3 | Puñetazos sin arma: quién detecta, cuántas veces y a quién | 99 |
| `camera_group` | 1-3 | Cámara de grupo: los 4 a la vista con margen | 100 |
| `levels_all` | 1-3 | Los 6 niveles: válidos, de pie en los 4 puntos, todas las plataformas, caída por los lados | 102 |
| `options` | 1-3 | Cambiar todos los ajustes y guardarlos (1), otro proceso los encuentra (2), la pantalla cabe (3) | 105 |
| `sfx` | 1 | Efectos de sonido en una partida: qué se pide y cuándo | 106 |
| `level_select` | 1, 2 | Elegir nivel en el lobby y jugar 5 partidas (1); lobby quieto con nivel elegido (2) | 108 |
| `match_menu` | 1-3 | Menú de la partida de principio a fin (1); lista y confirmación (2, 3) | 110 |
| `hit_pipeline` | 1-4 | Golpes validados por el host; semilla 4: el dueño de la víctima no responde (400 ms) | 113 |
| `knockback_sweep` | 1-3 | Barrido de % (golpe fuerte y jab): tabla de KO, flinch y aturdimiento | 116 |
| `knockback_net` | 1 | Knockback (en local) | 117 |
| `fx_showcase` | 1 | Glow, fondos, partículas y cuenta atrás en una partida de 4 (sin pantalla) | 119 |
| `ui_style` | 1 | Tema común de los menús, pantalla por pantalla: tema, foco, sitio y contraste | 121 |
| `aim_punch` | 1-3 | Ratón: botones, apuntado en coordenadas del mundo, golpes en 8 direcciones | 124 |
| `controls_shot` | 1, 2 | Pantalla "Controles" desde el menú principal (1) y desde el menú de la partida (2) | 126 |
| `shield` | 1, 2 | Escudo: de frente bloquea, por la espalda no, tiempos, castigo al atacante | 129 |
| `hit_feel` | 1 | Chispas, sonidos, pausa de golpe, destello y sacudida, contados | 131 |
| `jelly` | 1-3 | Cuerpos de gelatina: vaivenes, brazos con retraso, aterrizaje, levantarse sin tirones | 134 |
| `attack_smoke` | 1-3 | Una bocanada de humo por ataque, en el puño que golpea | 137 |
| `oneway_probe` | 1 | Sonda de Rapier: excepciones de colisión cuerpo-plataforma | 140 |
| `oneway_stack` | 1-3 | Dos plataformas atravesables apiladas (150, 180, 220 y 300 px) | 143 |
| `pad_drift` | 1-3 | Mando simulado con deriva (-0,88): no se une ni corre solo; se aprende y guarda el reposo | 148 |
| `ko_stocks` | 1, 2 | Zonas de muerte, vidas, reaparición y fin de partida (2 y 3 jugadores) | 150 |
| `hud_crown` | 1-3 | HUD, nombres, resultado y corona (2, 3 y 4 jugadores) | 152 |
| `arena_lobby` | 1-3, 101-105 | Vestíbulo jugable: entrar moviéndose, cajas a golpes, eliminar a un amigo para empezar, dos partidas y vuelta; 101-105 capturas | 156 |
| `arena_rooms` | 1-3, 101-104 | Puerta entre salas, cámara, caja `CREAR PARTIDA`, recuadro `UNIRSE POR IP`; 101-104 capturas | 160 |
| `arena_search` | 1, 101 | `BUSCAR PARTIDA` en red local (127.0.0.1): buscar, cancelar, rendirse a los 4 s | 164 |
| `ability_dash` | 1-4 | Embestida: movimiento en el tick de la pulsación, distancia, cooldown, peticiones falsas; 4 = sin habilidades | 167 |
| `ability_blink` | 1-3 | Blink 200 px en 8 direcciones, nunca dentro de geometría, zona de muerte, cooldown | 170 |
| `ability_stomp` | 1-3 | Pisotón: no en el suelo, caída, onda (a quién da), cooldown | 173 |
| `ability_shockwave` | 1-3 | Onda de choque: +5,0 % y empujón, cono, escudo, cooldown | 177 |
| `final_slowmo` | 1 | Cámara lenta solo en el KO que decide la partida, una vez; el motor vuelve a 1,0 | 180 |
| `ui_cycle` | 1, 101-103 | Menú, opciones y controles solo con mando; 3 ciclos sala > partida > resultados > sala sin crecer nodos, huérfanos ni objetos | 184 |
| `motion` | 1-3 | Cuerpo vivo: respira en reposo, se inclina corriendo, se echa atrás al frenar, se estira en el salto | 188 |
| `decision` | 1, 101-105 | Teoría de decisiones en una partida guionizada (matrices, probabilidad de victoria, panel F2) | 194 |
| `trap_spikes` | 1, 2 | Pinchos (nivel 4): +15,0 % y lanzado; un golpe cada 0,5 s; invencible no | 198 |
| `trap_lava` | 1, 2 | Lava (nivel 5): +12,0 % recto hacia arriba; tres rebotes sin perder la vida | 202 |
| `trap_saw` | 1, 2 | Sierra (nivel 2): posición del reloj; +14,0 % a 45° | 206 |
| `trap_laser` | 1, 2 | Láser (nivel 3): +10,0 % cada 0,25 s | 210 |
| `trap_crates` | 1, 2 | Cajas rompibles (nivel 1): sólidas; cuatro jabs la rompen; nadie recibe daño | 214 |
| `weapon_drops` | 1-4, 501-510, 601-610 | Armas que caen del cielo; 500 + N pistolas y 600 + N las 19 armas por tema del catálogo | 224 |
| `weapon_pickup` | 1-3 | Recoger, soltar y lanzar (9 %), una sola arma para dos | 228 |
| `pistol` | 1-3 | Cargador de 15, 6 % por disparo, cadencia, 8 direcciones, escudo que devuelve la bala | 231 |
| `weapon_shot` | 1, 2, 4, 5, 7 | Capturas de las armas (sin ventana, solo que la escena se monta) | 233 |
| `melee_weapons` | 1-3 | Espada 12 % y lanza 8 %; a 125 px la lanza llega y la espada no; lanzadas 14 % y 9 % | 237 |
| `weapon_rules` | 1 | Un KO suelta el arma; contra un invencible no cuentan bala ni arma lanzada | 240 |
| `guns` | 1-3 | Uzi ≥ 10 disparos/s; escopeta 6 perdigones = 18 %; empujón al tirador ≥ 80 px; sniper 18 % | 244 |
| `mech_probe` | 1 | Sonda de Rapier: qué forma de mover un cuerpo arrastra lo que lleva encima | 247 |
| `mech_platform` | 1, 2 | Plataforma móvil y ascensor | 250 |
| `mech_spin` | 1, 2 | Plataforma giratoria | 254 |
| `mech_belt` | 1, 2 | Cinta transportadora | 257 |
| `mech_ghost` | 1, 2 | Plataforma fantasma | 260 |
| `mech_crusher` | 1, 2 | Paredes que aplastan: +30,0 % y lanzado hacia arriba | 264 |
| `mech_pillar` | 1, 2 | Pilar que se hunde (4 cambios) | 267 |
| `mech_sweep` | 1, 2 | Láser de barrido: +10,0 % | 271 |
| `mech_pendulum` | 1, 2 | Bola de pinchos en péndulo: +20,0 % | 275 |
| `maps_smoke` | 101, 103, 104, 106, 108, 109, 110 | Todo el catálogo por tema: carga, cuatro de pie, a la vista, sin daño ni KO, fondo del tema, mismos nodos al volver | 285 |
| `rocket` | 1-3 | Lanzacohetes: 16,0 % en el centro, borde, pared, autodaño, impacto directo, salto con cohete | 290 |
| `grenade` | 1-3 | Lanzagranadas: rebotes, explota a 180 ± 2 ticks, daño por distancia | 294 |
| `thruster` | 1-3 | Propulsor: se pega, empuja, explota (2 %) | 298 |
| `explosive_levels` | 1-5 | Explosivas en los niveles 1 a 5 de verdad | 302 |
| `guns2` | 1-3 | Revólver, Desert Eagle, AK-47, M1, escopeta militar: %, munición, cadencia, retroceso | 305 |
| `director` | 1-8, 12-18, 101-103 | Director de armas: modos Azar, Bayes, Wald, Maximax, Hurwicz, Savage, Laplace y Posibilidad | 313 |
| `weapon_mix` | 1, 2 | Cruces entre explosivas y armas de fuego | 317 |
| `mech_boxes` | 1, 2 | Cajas físicas: pila, torre, 40 cajas con coste por tick medido | 322 |
| `mech_barrels` | 1, 2 | Barriles: 25,0 % en el centro, cadena a 250 ms | 327 |
| `mech_ice` | 1, 2 | Hielo: 26 de aguante | 331 |
| `mech_chains` | 1, 2 | Cadenas: 12 de aguante por cadena | 335 |
| `lore_intro` | 1 | Mural y la introducción muda (sin entrada mientras dura, se salta con una tecla, queda vista) | 339 |
| `lore_ceremony` | 1, 2 | Ceremonia de la corona en los resultados | 342 |
| `lore_ending` | 1 | Final oculto: la décima victoria lo desbloquea | 345 |
| `boss` | 1, 2 | Guardianes en "La puerta del castillo" (160): la onda del Portero, cinco golpes fuertes lo marean | 349 |

### 2.3 M2: 176 pares de 56 escenarios (`tools/gate.ps1:354-646`)

| Escenario | Casos | Qué comprueba (comentario de `gate.ps1`) |
|---|---|---|
| `net_smoke` | `basic`, `version_mismatch`, `host_leaves` | Conexión entre dos procesos; versión distinta; el host se va |
| `net_spawn` | `basic` | Aparición decidida por el host |
| `net_sync` | `basic`, `three`, `lag`, `three_lag`, `basic_late` | Títere frente al real con los límites de 2.1 |
| `net_drop` | `client_killed`, `host_killed` | Un proceso muere y los demás se enteran solos |
| `net_play` | `basic`, `host_killed`, `no_host`, `basic_late` | Partida rápida por `host.cmd`/`join.cmd` |
| `device_join` | `basic` | Unirse en red |
| `match_flow` | `basic`, `basic_late`, `lag`, `late_join`, `load_timeout` | Fases y carga sincronizada |
| `lobby_flow` | `m3`, `m3_late` | Host con 2 jugadores locales + 1 cliente |
| `level_select` | `basic`, `basic_late`, `denied_late` | Elección de nivel en red |
| `match_menu` | `basic` | Menú de la partida en red |
| `hit_pipeline` | `client_attacks`, `host_attacks`, `m3`, `mute`, `lag`, `forge_late`, `place_late` | Golpes validados por el host |
| `knockback_net` | `host_attacks`, `client_attacks` | La víctima vuela en su proceso y su títere la sigue |
| `shield` | `host_attacks`, `client_attacks`, `lag`, `strong_late`, `stall_late` | Defensa decidida por quien se defiende; mismo % en todos |
| `hit_feel` | `host_attacks`, `lag` | Mismos efectos en los dos procesos |
| `attack_smoke` | `basic` | El títere echa una bocanada por golpe |
| `ko_stocks` | `client_victim`, `host_victim`, `m3`, `lag`, `lag_split` | Vidas y KO en red |
| `hud_crown` | `host_wins`, `client_wins`, `m3` | HUD y corona en red |
| `arena_online` | `basic`, `m3`, `crates`, `no_host`, `in_progress`, `version` | Vestíbulo replicado, cajas de crear y unirse, fallos escritos en la sala |
| `arena_search` | `found`, `full`, `match`, `version` | Buscar partida en la red local |
| `ability_dash` | `user_host`, `user_client`, `lag`, `off`, `user_client_late`, `rival_late` | Embestida en red y opción "sin habilidades" |
| `ability_blink` | `user_host`, `user_client` | El títere nunca se dibuja a medio camino |
| `ability_stomp` | `user_host`, `user_client` | Mismos golpes de onda y mismo % |
| `ability_shockwave` | `user_host`, `user_client` | Mismos golpes y mismo % |
| `final_slowmo` | `client_victim`, `host_victim`, `host_victim_late`, `lag` | Cámara lenta del KO final en red |
| `decision` | `basic`, `lag` | Mismo historial de probabilidad de victoria en host y cliente |
| `trap_spikes` | `victim_host`, `victim_client` | Mismo %, mismos golpes confirmados |
| `trap_lava` | `victim_host`, `victim_client`, `victim_client_late`, `lag` | Mismos rebotes (12,0, 24,0, 36,0 %); con lag la víctima no se hunde más |
| `trap_saw` | `victim_host`, `victim_client` | Misma posición de la sierra a la misma hora de red |
| `trap_laser` | `victim_host`, `victim_client` | Mismo ciclo a la misma hora de red |
| `trap_crates` | `puncher_host`, `puncher_client` | Mismas cajas rotas |
| `weapon_drops` | `basic`, `lag`, `basic_late` | Armas sueltas simuladas por el host |
| `weapon_pickup` | `host_throws`, `client_throws`, `client_throws_late`, `client_throws_host_late`, `m3`, `contest_late` | Mismo dueño de cada arma |
| `pistol` | `host_shoots`, `client_shoots`, `m3`, `lag`, `lag_late` | Misma munición, % y registros |
| `melee_weapons` | `host_attacks`, `client_attacks`, `m3`, `lag`, `lag_late` | Mismo % y registros |
| `weapon_rules` | `host_holder`, `client_holder`, `lag`, `host_holder_late`, `lag_late` | Armas con las reglas de partida |
| `guns` | `host_shoots`, `client_shoots`, `lag`, `lag_late`, `host_shoots_late` | Uzi, escopeta y sniper en red |
| `mech_platform` | `rider_host`, `rider_client` | Misma posición a la misma hora de red |
| `mech_spin` | `rider_host`, `rider_client` | Mismo centro y giro |
| `mech_belt` | `rider_host`, `rider_client` | El títere viaja a la velocidad de la cinta |
| `mech_ghost` | `rider_host`, `rider_client` | Mismo ciclo |
| `mech_crusher` | `victim_host`, `victim_client`, `victim_host_late` | Mismo hueco, golpes y % |
| `mech_pillar` | `rider_host`, `rider_client` | Misma lista de cambios |
| `mech_sweep` | `victim_host`, `victim_client` | Mismo ángulo |
| `mech_pendulum` | `victim_host`, `victim_client` | Misma posición de la bola |
| `maps_smoke` | `rotation` | Cuatro reglas de rotación; mismo mapa en cada ronda |
| `rocket` | `host_shoots`, `client_shoots`, `lag` | Lanzacohetes en red |
| `grenade` | `host_shoots`, `client_shoots`, `lag` | Lanzagranadas en red |
| `thruster` | `host_shoots`, `client_shoots`, `lag`, `lag_late` | Propulsor en red |
| `explosive_levels` | `crates` | Mismas cajas rotas (nivel 1) |
| `guns2` | `host_shoots`, `client_shoots`, `lag`, `lag_late` | Segunda tanda de armas de fuego en red |
| `director` | `basic`, `lag` | El cliente ve las mismas armas en los mismos sitios y horas |
| `mech_boxes` | `puncher_host`, `puncher_client`, `lag`, `puncher_host_late` | Misma lista de reposos y pose final |
| `mech_barrels` | `lighter_host`, `lighter_client`, `lag`, `lighter_host_late` | Mismas explosiones a la misma hora |
| `mech_ice` | `breaker_host`, `breaker_client`, `lag`, `breaker_host_late` | Mismos cambios de aguante |
| `mech_chains` | `shooter_host`, `shooter_client`, `lag`, `shooter_host_late` | Mismos cambios y plataforma en el mismo sitio |
| `boss` | `striker_host`, `striker_client`, `lag`, `striker_host_late` | El host decide el aguante y la hora de despertar; igual en todos |

### 2.4 Escenarios fuera del gate (manuales)

| Escenario | Por qué no va en el gate | Fuente |
|---|---|---|
| `app_icon` | Herramienta: dibuja el icono con `IconMaker` y lo guarda como PNG | `sc_app_icon.gd`, cabecera |
| `eos_login` | Necesita internet y `data/eos/credentials.cfg` | `sc_eos_login.gd`, cabecera |
| `eos_room` | Dos procesos con EOS; internet y credenciales | `sc_eos_room.gd`, cabecera |
| `pad_live` | Mando de verdad; sin ventana el motor no ve mandos | `sc_pad_live.gd`, cabecera |
| `pad_probe` | Sonda de mandos reales | `sc_pad_probe.gd`, cabecera |

## 3. Historial del gate

### 3.1 Qué es y su línea final

- Orden: import → lint → formato → GUT → escenarios M1 → pares M2 (`tools/gate.ps1:1`, `:1010-1034`). Import,
  lint, formato, GUT y M1 paran al primer fallo sin reintentos (`:2`).
- Regla de commit: ningún commit sin gate verde; la última línea `Gate: ...` va en el cuerpo del mensaje
  (`tools/gate.ps1:40`; `CLAUDE.md:31`).
- M2 según ADR-007 (decisión de Erick, 2026-10-14): corre todos los pares; cada par fallido se repite 5 veces; si pasan
  las 5 es *intermitente* (cuenta como OK y se nombra en la línea final); si falla alguna es *fallo real*; más de 2
  intermitentes o más de 2 fallos en la primera pasada = FAIL (`tools/gate.ps1:3-29`, `:662-664`;
  `docs/DECISIONS.md:226`; commit `9998b97`).
- `-SkipM2` y `-Only` dan líneas `Gate (sin M2): ...` / `Gate (parcial: ...): ...` que no valen para un commit
  (`gate.ps1:54-58`).
- M1 corre 4 corridas a la vez por defecto (`-Jobs 4`); `engine_probe` y `perf4` corren solos y primero
  (`gate.ps1:43-53`, `:653`). Tiempos en `.out\gate_times.txt`; fallos en `.out\failures\` y
  `.out\failures\resumen.txt` (`gate.ps1:30-32`).
- Duración: "Un gate completo tarda ~80 min (M2 = 134 pares en tiempo real)" (`docs/HANDOFF.md:142`).
  [DESCONOCIDO: duración medida con los 176 pares actuales].

### 3.2 Líneas `Gate:` de los commits (orden del historial, del más reciente al más antiguo)

121 de los 148 commits tienen línea `Gate:`. Los 27 sin ella son 26 commits `docs:` y `4ef070d` (build: solo
`VERSIONS.md` y `docs/HANDOFF.md`). Varios commits integrados a la vez llevan el gate "del árbol final del lote".
Fuente: `git log --format=%H%n%B`.

| Fecha | Commit(s) | Línea `Gate:` (sin "Gate: ") |
|---|---|---|
| 2026-10-21 | `76e0963`, `7000834` | import OK \| lint OK \| fmt OK \| gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| 2026-10-20 | `cc0e5b3` | ... gut 1958/1958 \| M1 262/262 \| M2 176/176 |
| 2026-10-20 | `900bc8a` | ... gut 1958/1958 \| M1 261/261 \| M2 176/176 |
| 2026-10-20 | `4043c66` | ... gut 1957/1957 \| M1 259/259 \| M2 172/172 (intermitentes: weapon_pickup/host_throws 5/5) |
| 2026-10-20 | `14cd0b8` | ... gut 1954/1954 \| M1 259/259 \| M2 172/172 |
| 2026-10-19 | `eb3d160` | ... gut 1950/1950 \| M1 256/256 \| M2 172/172 (intermitentes: melee_weapons/lag_late 5/5) |
| 2026-10-19 | `352e5cf` | ... gut 1947/1947 \| M1 256/256 \| M2 172/172 |
| 2026-10-19 | `e3d1605` | ... gut 1942/1942 \| M1 255/255 \| M2 172/172 (intermitentes: hit_feel/host_attacks 5/5, melee_weapons/lag_late 5/5) |
| 2026-10-19 | `b9f5cc8` | ... gut 1938/1938 \| M1 253/253 \| M2 172/172 |
| 2026-10-19 | `a2f084f` | ... gut 1930/1930 \| M1 252/252 \| M2 172/172 (intermitentes: guns2/client_shoots 5/5, melee_weapons/lag_late 5/5) |
| 2026-10-19 | `30a1ed5` | ... gut 1930/1930 \| M1 252/252 \| M2 172/172 (intermitentes: weapon_pickup/client_throws_late 5/5) |
| 2026-10-18 | `050a679` | ... gut 1923/1923 \| M1 252/252 \| M2 172/172 (intermitentes: weapon_pickup/m3 5/5) |
| 2026-10-18 | `fcc4f63` | ... gut 1922/1922 \| M1 252/252 \| M2 172/172 |
| 2026-10-18 | `9a85923` | ... gut 1918/1918 \| M1 252/252 \| M2 172/172 |
| 2026-10-18 | `4ee6ef5` | ... gut 1918/1918 \| M1 252/252 \| M2 172/172 (intermitentes: ko_stocks/m3 5/5, melee_weapons/client_attacks 5/5) |
| 2026-10-17 | `c09ad33` | ... gut 1914/1914 \| M1 252/252 \| M2 172/172 (intermitentes: guns2/host_shoots 5/5) |
| 2026-10-16 | `9e07bd7` | ... gut 1911/1911 \| M1 252/252 \| M2 172/172 |
| 2026-10-15 | `19b0aa4` | ... gut 1905/1905 \| M1 250/250 \| M2 168/168 |
| 2026-10-15 | `057ca91` | ... gut 1899/1899 \| M1 248/248 \| M2 164/164 |
| 2026-10-15 | `5b69fdd` | ... gut 1886/1886 \| M1 246/246 \| M2 160/160 |
| 2026-10-15 | `9b1591d`, `e6ba154` | ... gut 1871/1871 \| M1 244/244 \| M2 156/156 |
| 2026-10-15 | `789288e`, `2e94b87` | ... gut 1871/1871 \| M1 244/244 \| M2 149/149 (intermitentes: thruster/lag 5/5) |
| 2026-10-14 | `07aa126`, `a40be12`, `0103447`, `6b2968b` | ... gut 1862/1862 \| M1 244/244 \| M2 134/134 |
| 2026-10-14 | `03b9a93`, `d6ec2a0`, `ad8379b`, `cfada0c` | ... gut 1826/1826 \| M1 244/244 \| M2 134/134 |
| 2026-10-14 | `9998b97`, `e3d09a1`, `4f476ca`, `c33e0ae`, `92837cc`, `153131a`, `4390012` | ... gut 1825/1825 \| M1 229/229 \| M2 134/134 |
| 2026-10-14 | `c0c79b9`, `f40f661`, `8a6f5a0`, `050c4b6`, `f500f35`, `291d785` | ... gut 1716/1716 \| M1 191/191 \| M2 118/118 |
| 2026-10-13 | `06f10e5`, `c442ae3`, `b532b2b` | ... gut 1583/1583 \| M1 171/171 \| M2 97/97 |
| 2026-10-13 | `916f900`, `35d5c5a`, `9aee1c1`, `ecb2eaf`, `63a3a3f`, `bbe6634`, `63b1358`, `ef6e52a`, `d8224bc`, `d664ee6`, `10f1a6c`, `c1790af` | ... gut 1477/1477 \| M1 150/150 \| M2 76/76 |
| 2026-10-13 | `b980b1a`, `0adef87`, `611123b`, `9c634dd` | ... gut 1144/1144 \| M1 134/134 \| M2 64/64 |
| 2026-10-12 | `b4440ea`, `f9057a5` | ... gut 1103/1103 \| M1 131/131 \| M2 64/64 |
| 2026-10-12 | `1ca38bf`, `62e47ef`, `c440798`, `25d1760` | ... gut 1088/1088 \| M1 126/126 \| M2 61/61 |
| 2026-10-08 | `deff375` | ... gut 1048/1048 \| M1 126/126 \| M2 61/61 |
| 2026-10-08 | `034c83c` | ... gut 816/816 \| M1 91/91 \| M2 43/43 |
| 2026-10-08 | `1113c47` | ... gut 809/809 \| M1 88/88 \| M2 41/41 |
| 2026-10-08 | `bbd11d5` | ... gut 801/801 \| M1 85/85 \| M2 39/39 |
| 2026-10-08 | `7db44a8` | ... gut 788/788 \| M1 82/82 \| M2 37/37 |
| 2026-10-08 | `20919de` | ... gut 979/979 \| M1 113/113 \| M2 51/51 |
| 2026-10-08 | `2492a21` (tag `fase-4`) | ... gut 939/939 \| M1 96/96 \| M2 41/41 |
| 2026-10-08 | `0537b38` | ... gut 810/810 \| M1 91/91 \| M2 34/34 |
| 2026-10-08 | `762bd95` | ... gut 775/775 \| M1 88/88 \| M2 34/34 |
| 2026-10-08 | `40118ca` | ... gut 766/766 \| M1 81/81 \| M2 33/33 |
| 2026-10-08 | `d88b2ea` | ... gut 753/753 \| M1 78/78 \| M2 33/33 |
| 2026-10-08 | `968cfb1` | ... gut 729/729 \| M1 77/77 \| M2 31/31 |
| 2026-10-08 | `9efe1c9` | ... gut 648/648 \| M1 70/70 \| M2 28/28 |
| 2026-10-07/08 | `052504e`, `b5622b4` | ... gut 635/635 \| M1 69/69 \| M2 28/28 |
| 2026-10-07 | `b33791e` | ... gut 588/588 \| M1 68/68 \| M2 28/28 |
| 2026-10-07 | `ca03e4c` | ... gut 522/522 \| M1 60/60 \| M2 21/21 |
| 2026-10-07 | `9ff3c15`, `157ad58` | ... gut 484/484 \| M1 55/55 \| M2 19/19 |
| 2026-10-07 | `b3e9de5` | ... gut 428/428 \| M1 51/51 \| M2 19/19 |
| 2026-10-07 | `3b53864` | ... gut 398/398 \| M1 48/48 \| M2 19/19 |
| 2026-10-07 | `6424e8c` | ... gut 368/368 \| M1 45/45 \| M2 19/19 |
| 2026-10-07 | `133c01a` | ... gut 326/326 \| M1 42/42 \| M2 19/19 |
| 2026-10-07 | `9472dec` | ... gut 301/301 \| M1 42/42 \| M2 19/19 |
| 2026-10-07 | `a713496` | ... gut 287/287 \| M1 42/42 \| M2 19/19 |
| 2026-10-07 | `edb2c1c` | ... gut 271/271 \| M1 39/39 \| M2 18/18 |
| 2026-10-07 | `cfb408f` | ... gut 239/239 \| M1 38/38 \| M2 14/14 |
| 2026-10-07 | `5ca950d` | ... gut 218/218 \| M1 37/37 \| M2 13/13 |
| 2026-10-07 | `89f4652` | ... gut 183/183 \| M1 36/36 \| M2 13/13 |
| 2026-10-07 | `ac0a5d0` | ... gut 171/171 \| M1 34/34 \| M2 8/8 |
| 2026-10-07 | `6ae891c` | ... gut 152/152 \| M1 34/34 \| M2 7/7 |
| 2026-10-07 | `11f8059` | ... gut 134/134 \| M1 34/34 \| M2 6/6 |
| 2026-10-07 | `de2df7b` | ... gut 120/120 \| M1 33/33 \| M2 4/4 |
| 2026-10-07 | `b7240d5` | ... gut 110/110 \| M1 32/32 \| M2 4/4 |
| 2026-10-07 | `cfc474b` | ... gut 95/95 \| M1 31/31 \| M2 3/3 (primer M2) |
| 2026-10-07 | `65869ef` | ... gut 95/95 \| M1 31/31 |
| 2026-10-07 | `c7e9515` | ... gut 74/74 \| M1 31/31 |
| 2026-10-07 | `2f1df03` | ... gut 74/74 \| M1 30/30 |
| 2026-10-07 | `fd77c27` | ... gut 64/64 \| M1 27/27 |
| 2026-10-07 | `42e9f7e` | ... gut 54/54 \| M1 26/26 |
| 2026-10-07 | `1ff3203` | ... gut 44/44 \| M1 23/23 |
| 2026-10-07 | `4b064fa` | ... gut 37/37 \| M1 20/20 |
| 2026-10-07 | `1834c5c` | ... gut 37/37 \| M1 8/8 |
| 2026-10-07 | `ec953b5` | ... gut 24/24 \| M1 5/5 |
| 2026-10-07 | `a3a9517` | ... gut 16/16 \| M1 2/2 |
| 2026-10-07 | `e78d13a` | ... gut 16/16 \| M1 1/1 |
| 2026-10-07 | `e0d2148` | import OK \| lint OK \| fmt OK \| gut 6/6 \| M1 1/1 (primer gate con lint) |
| 2026-10-07 | `805300a` | import OK \| fmt OK \| gut 5/5 \| scene empty OK \| capture 1280x720 OK |
| 2026-10-07 | `ac4393b` | import OK \| fmt OK \| gut 2/2 |
| 2026-10-07 | `2097a68` | import OK \| branch main \| no .import/.uid inside .out, .tools or tools |

Nota: las fechas de autor de `0537b38`, `2492a21` y `20919de` (2026-10-08 07:38-16:50) son posteriores a las de
`7db44a8`-`034c83c` aunque van antes en el historial (trabajo hecho en copias aparte e integrado después; ver
"Developed in a separate worktree" en los cuerpos de `052504e`, `762bd95`, `968cfb1`).

Tags (`git tag`): `fase-0` (`0bda757`), `fase-1` (`a1f43cf`), `fase-2` (`eaac8e8`), `fase-3` (`70bb734`), `fase-4`
(`2492a21`), y `wip-abilities`, `wip-physics`, `wip-strike`, `wip-weapons`. No hay tag `v0.1.0`, `v0.2.0` ni
`v1.0.0`.

### 3.3 Último gate completo conocido y estado de hoy

- Último gate completo en verde: `Gate: import OK | lint OK | fmt OK | gut 1961/1961 | M1 262/262 | M2 176/176`,
  commits `7000834` (2026-10-21 02:17) y `76e0963` (2026-10-21 09:07).
- Hoy, 2026-10-23, árbol con P3 (sin commit): un gate empezó a las 13:14-13:16 y **falló en M1 `perf4` semilla 1**.
  `.out\gate_times.txt`: `import 12.6`, `lint 9.2`, `fmt 0.9`, `gut 121.2` (gut 1968/1968 en `.out\gut.xml`),
  `m1_run 5.8 engine_probe seed 1 ... solo`, `m1_run 12.1 perf4 seed 1 ... solo`, `total 162.5`.
  `.out\failures\resumen.txt`: `2026-10-23 13:16:57 | M1 perf4 seed 1 | real (M1, sin reintento) |
  .out\failures\20261023-131657_perf4_s1`. Motivo (`salida_lanzador.txt` de esa carpeta): `media 1.75 ms por tick
  (max 1.5)`; métricas `mean_ms_per_tick 1.745`, `p99_ms_per_tick 3.688`, `max_ms_per_tick 7.086`,
  `max_joint_separation_px 0.58`, `samples 3480`. [DESCONOCIDO: si la máquina estaba cargada; `perf4` es sensible a
  la carga (sección 7) y había "pruebas corriendo" según el encargo de este inventario. No hay un gate posterior en
  `.out\`].
- [PENDIENTE: gate completo en verde del árbol con P1, P2 y P3 antes del commit y del tag `v1.0.0`].

### 3.4 Intermitentes de M2 registrados (pasaron 5/5 al repetir)

`thruster/lag` (`789288e`, `2e94b87`); `guns2/host_shoots` (`c09ad33`); `ko_stocks/m3` y
`melee_weapons/client_attacks` (`4ee6ef5`); `weapon_pickup/m3` (`050a679`); `weapon_pickup/client_throws_late`
(`30a1ed5`); `guns2/client_shoots` y `melee_weapons/lag_late` (`a2f084f`); `hit_feel/host_attacks` y
`melee_weapons/lag_late` (`e3d1605`); `melee_weapons/lag_late` (`eb3d160`); `weapon_pickup/host_throws` (`4043c66`).
13 líneas `Gate:` con intermitentes. Además: L5 y L6 necesitaron 2 y 3 intentos de gate por fallos de M2 "de tiempos
ajenos" (`docs/STATUS.md:4473-4481`). Ver DF-29.

## 4. Herramientas de calidad

### 4.1 Scripts de `tools\`

Todos solo ASCII (`CLAUDE.md:66`); se lanzan con `powershell -NoProfile -ExecutionPolicy Bypass -File tools\<x>.ps1`.

| Script | Líneas | Qué hace | Fuente |
|---|---|---|---|
| `_godot.ps1` | 151 | Librería: `Start-Godot`, `Complete-Godot`, `Invoke-Godot`, `Stop-Godot`, `Complete-KilledGodot`, `Write-GodotResult`; ruta del Godot fijado; patrón de error; `log_allowlist.txt` | `tools/_godot.ps1:1-33` |
| `_traces.ps1` | 115 | Cruza las trazas de red (pose real frente a títere a la misma hora de red; media, p95, retraso) | `tools/_traces.ps1:1-8` |
| `import.ps1` | 29 | `--headless --import`; falla si Godot escaneó `.out`, `.tools` o `tools` (archivos `.import`/`.uid`) | `tools/import.ps1:1-29` |
| `check_rules.ps1` | 59 | Lint de arquitectura R1-R9 sobre `src\*.gd` (4.2) | `tools/check_rules.ps1` |
| `fmt.ps1` | 19 | GDScript-formatter 0.27.0 sobre `src\` y `tests\` (nunca `addons\`); sin argumentos solo comprueba (`--check`), con `-Write` reescribe | `tools/fmt.ps1:1-19` |
| `run_tests.ps1` | 34 | GUT en headless con reporte JUnit (1.1) | `tools/run_tests.ps1` |
| `run_scene.ps1` | 71 | Un escenario M1 (o con `-Visual`, ventana y PNG) | `tools/run_scene.ps1:1-4` |
| `run_net_pair.ps1` | 1417 | Un par M2: host + clientes en 127.0.0.1, casos y límites | `tools/run_net_pair.ps1:1-36` |
| `gate.ps1` | 1190 | Encadena todo (sección 3) | `tools/gate.ps1` |
| `set_physics.ps1` | 25 | Cambia el motor de físicas solo para pruebas locales escribiendo `override.cfg` (ignorado por git) | `tools/set_physics.ps1:1-8` |
| `export.ps1` | 139 | Export de Windows y zip (sección 8) | `tools/export.ps1` |
| `smoke_build.ps1` | 144 | Prueba de humo del exe exportado (sección 8) | `tools/smoke_build.ps1` |
| `publish_itch.ps1` | 89 | Sube el zip a itch.io con butler (sección 8) | `tools/publish_itch.ps1:1-12` |
| `build_docs.ps1` | 74 | **Sin commit.** Arma el documento del parcial: PlantUML → PNG, Markdown → `.docx` (`tools/docs/build_doc.py`), Word actualiza índices y exporta PDF (`tools/docs/word_update.js`). No lanza Godot | `tools/build_docs.ps1:1-3` |
| `log_allowlist.txt` | — | Regex de errores benignos que se ignoran; hoy solo tiene sus 2 líneas de comentario (ninguna excepción) | `tools/log_allowlist.txt` |

### 4.2 Lint: reglas R1-R9 (`tools/check_rules.ps1:9-28`)

Patrón prohibido en `src\*.gd` (sensible a mayúsculas, `-cnotmatch`, `:43`; las líneas de comentario no cuentan,
`:40`) salvo en las rutas permitidas. Salida verde: `lint: OK <n> archivos, 9 reglas` (`:58`).

| Regla | Motivo (texto del script) | Patrón | Permitido en |
|---|---|---|---|
| R1 | `Input.* solo en src/input/ (el resto lee PlayerInput)` | `(?<![A-Za-z0-9_])Input\.` | `src/input/` |
| R2 | `multiplayer.is_server() y multiplayer_peer solo en NetManager y src/net/` | `multiplayer\.is_server\(\|multiplayer_peer\s*=` | `src/autoload/net_manager.gd`, `src/net/` |
| R3 | `get_remote_sender_id() solo en NetManager` | `get_remote_sender_id\(` | `src/autoload/net_manager.gd` |
| R4 | `azar global solo en efectos y UI (el gameplay usa el rng con semilla)` | `(?<![A-Za-z0-9_.])(randf\|randi\|randf_range\|randi_range\|randomize)\(` | `src/fx/`, `src/ui/` |
| R5 | `una sola escena Main: prohibido cambiar o recargar de escena` | `change_scene_to_\|reload_current_scene` | ninguna |
| R6 | `@rpc solo en NetManager` | `@rpc` | `src/autoload/net_manager.gd` |
| R7 | `Engine.time_scale solo en GameFeel` | `Engine\.time_scale` | `src/autoload/game_feel.gd` |
| R8 | `argumentos de linea de comandos solo en CmdArgs` | `OS\.get_cmdline` | `src/core/cmd_args.gd` |
| R9 | `limites y motor de PinJoint2D estan rotos en Godot Physics: van por script` | `angular_limit_enabled\|motor_enabled` | ninguna |

### 4.3 Formato y estilo de archivos

- GDScript-formatter 0.27.0 (GDQuest), en `.tools\gdscript-formatter\gdscript-formatter.exe` (`VERSIONS.md:10`;
  `tools/fmt.ps1:8`). Antes del gate: `fmt.ps1 -Write` (`CLAUDE.md:33`).
- `.editorconfig`: `charset = utf-8`, `end_of_line = lf`, `insert_final_newline = true`,
  `trim_trailing_whitespace = true`; `[*.gd]` `indent_style = tab`, `max_line_length = 100`; `[*.{cmd,bat}]`
  `end_of_line = crlf` (`.editorconfig:1-14`).
- `.gitattributes`: `* text=auto eol=lf`, `*.cmd`/`*.bat` CRLF, binarios (`png`, `wav`, `ogg`, `ttf`, `dll`...)
  (`.gitattributes`). `.gitignore` excluye `.godot/`, `.tools/`, `.out/`, `/override.cfg`,
  `/data/eos/credentials.cfg` (`.gitignore:2-19`).

### 4.4 Avisos de GDScript elevados a error

`project.godot:29-34`, sección `[debug]`: `gdscript/warnings/untyped_declaration=2`,
`unsafe_property_access=2`, `unsafe_method_access=2`, `unsafe_call_argument=2` (2 = error). Regla del proyecto:
"GDScript con tipado estático: los avisos `untyped_declaration` y `unsafe_*` son errores. Excepciones puntuales con
`@warning_ignore` en la línea" (`CLAUDE.md:46-47`). En `src/` hay 34 `@warning_ignore`, todos
`"integer_division"` (`grep -rn "@warning_ignore" src`). [DESCONOCIDO: si el resto de avisos del analizador
(los que no están en `[debug]`) salen en el log; el gate solo mira líneas `ERROR:`].

### 4.5 GUT

GUT 9.7.1, tag `v9.7.1`, versionado en `addons\gut\` (`VERSIONS.md:9`, `:16-17`; `addons/gut/plugin.cfg`). Lo
añadió el commit `ac4393b` (2026-10-07, "test: add gut 9.7.1 and headless runner"). La guía pide 9.5.0 porque es la
serie para Godot 4.5 (guía 13.2); el proyecto usa Godot 4.7.2 (decisión aceptada) y su GUT correspondiente.

### 4.6 Cómo se detectan los errores (ADR-001, `docs/DECISIONS.md:44-67`)

El exit code de Godot no sirve como veredicto (un error de parseo o un `push_error` salen con 0). Verde = sin timeout
**y** exit 0 **y** log existente **y** ninguna línea `^(SCRIPT ERROR|SHADER ERROR|ERROR):` **y** centinela
(`HARNESS_DONE ok`, o `gut.xml` con tests ≥ 1 y fallos = 0). Un escenario que no termina lo corta el vigilante del
harness a `max_ticks() + 600` (sale con 3).

## 5. Defectos

Severidad según la guía (13.6): crítica = cierre o bloqueo; alta = impide una funcionalidad; media = funciona con
error visible; baja = cosmética. **La severidad de esta sección es estimada** a partir de lo que cuentan los commits
y `docs/STATUS.md`; no la dio nadie. [PENDIENTE: que el equipo confirme severidad y prioridad].

### 5.1 `docs/PRUEBAS.md` (pruebas a mano de Erick, 4 entradas)

Contexto: dos PCs distintos, build `stick-brawl-win64.zip` del 2026-10-15 (`docs/PRUEBAS.md:13`).

| # | Fecha | Qué vio Erick | Causa probable (del archivo) | Estado (del archivo) | Fuente |
|---|---|---|---|---|---|
| 1 | 2026-10-15 | Siempre sale arriba el texto de ayuda | "Ayuda en pantalla" activada por defecto | Resuelto por Erick desde Opciones; no quiere cambiar el defecto | `docs/PRUEBAS.md:8` |
| 2 | 2026-10-15 | La escopeta empuja al que dispara pero no a quien le da | Cada perdigón es un golpe de 3 % con empuje calculado sobre 3 % (`data/weapons/shotgun.tres`: `damage = 3.0` :12, `base_knockback = 14.0` :13, `knockback_growth = 24.0` :14, `pellets = 6` :20) | Pendiente | `docs/PRUEBAS.md:9` |
| 3 | 2026-10-15 | La granada atraviesa al rival en vez de explotar | Hecho a propósito en 6d: solo choca con el mundo y explota al acabar la mecha (180 ticks) | Pendiente de que Erick elija | `docs/PRUEBAS.md:10` |
| 4 | 2026-10-15 | Con la espada, saltando, no consigue atacar | No está hecho a propósito; probable fallo; reproducir con un escenario | Pendiente: probable error | `docs/PRUEBAS.md:11` |

No hay commits que cierren 2, 3 o 4: los únicos que los nombran son `f9d3639` y `065552e` (`docs:`, que solo los
anotan) y `shotgun.tres` sigue con los mismos números. [PENDIENTE: decidir 2 y 3; reproducir y corregir 4 antes de
v1.0.0 o declararlo abierto].

### 5.2 Defectos corregidos del historial (DF provisionales)

| DF (prov.) | Título | Cómo se manifestaba | Sev. (estimada) | Corrección (commit, fecha) | Fuente |
|---|---|---|---|---|---|
| DF-01 | La intro "se partía por la mitad" | Al caer, el muñeco se doblaba en dos (pose `LIE` con torso y piernas hacia el mismo lado) y Verde tiraba a Rojo sin tocarlo | Media | `7000834` (2026-10-21): poses tumbadas rectas, giro entero (`tilt`); pruebas: cada `mark_contact` toca y ninguna `mark_fall` dobla el cuerpo | `docs/STATUS.md:4501-4515`; cuerpo de `7000834` |
| DF-02 | Teclas de prueba activas en el juego exportado | K (golpe de prueba) lanzaba al propio stickman una y otra vez y volaba, también online; R, F6 y F7 funcionaban | Alta | `cc0e5b3` (2026-10-20): requieren `DebugInput.test_tools_enabled` (solo en builds de depuración) | cuerpo de `cc0e5b3`; `src/game/main.gd:28`, `:184` |
| DF-03 | Cerrar con el login de EOS a medias | Líneas ERROR (`s_connectInterface is null`) y el mediador P2P registrándose sobre una plataforma liberada | Baja | `050a679` (2026-10-18) | cuerpo de `050a679`; `docs/STATUS.md:4392-4395` |
| DF-04 | Cerrar con la sala de EOS creándose | Líneas ERROR `s_lobbyInterface is null` | Baja | Antes del commit `30a1ed5` (2026-10-19) | `docs/STATUS.md:4411-4413` |
| DF-05 | El lobby mostraba una IP inalcanzable | En un PC con WSL salía la `172.20.64.1` del vEthernet en vez de `192.168.20.45`; unirse por esa IP fallaba | Alta | `c09ad33` (2026-10-17): `LanDiscovery.pick_lan_address` salta adaptadores virtuales | cuerpo de `c09ad33` |
| DF-06 | Buscar partida no encontraba al host entre cable y Wi-Fi | Los broadcast no llegaban (por IP sí funcionaba) | Alta | `4ee6ef5` (2026-10-18): el buscador pregunta directamente a cada dirección de la /24 | cuerpo de `4ee6ef5` |
| DF-07 | La víctima de la lava se hundía de más con mala red | Con 50 ms el rebote llegaba una ida y vuelta tarde: y = 231 en vez de 156; primer rebote 141 px en vez de 196 | Media | `2e94b87` (2026-10-15): el PC de la víctima aplica el lanzamiento de la trampa al detectar el toque | cuerpo de `2e94b87`; `docs/STATUS.md:4091-4100` |
| DF-08 | Balas de más con mala red | Disparos fantasma y balas de más; `guns2/lag` fallaba 5 de 5 | Media | `07aa126` (2026-10-14): el tirador predice su munición y reconcilia con la del host | cuerpo de `07aa126` |
| DF-09 | Armas junto a trampas y armas "que nunca reposan" | Armas caían junto a trampas que hacen daño; una pistola sobre un ascensor (mapa 37, El montacargas) nunca "reposaba" y el escenario fallaba | Media | `03b9a93` (2026-10-14) | cuerpo de `03b9a93`; `docs/STATUS.md:4021-4025` |
| DF-10 | Alcance espada/lanza tras el impulso del golpe | La lanza debía llegar 1,5 veces más que la espada | Baja | `8a6f5a0` (2026-10-14): espada `lunge_speed` 100 (108 px), lanza 140 (167 px) | cuerpo de `8a6f5a0` |
| DF-11 | La ayuda se colaba en los resultados | El texto de ayuda de arriba se veía por detrás de la banda de resultados | Baja | `b4440ea` (2026-10-12): oculto durante `MATCH_END` (`Main._update_view`) | `docs/STATUS.md:2491`; cuerpo de `b4440ea` |
| DF-12 | Plataformas atravesables apiladas | No se podía bajar a una plataforma inferior ni subir a través de varias | Alta | `762bd95` (2026-10-08): decisión por plataforma con excepciones de colisión | cuerpo de `762bd95` |
| DF-13 | Humo del ataque fuera del puño | La bocanada no salía del puño que golpea | Baja | `762bd95` (2026-10-08) | cuerpo de `762bd95` |
| DF-14 | Sonido de salto molesto | Barrido de onda cuadrada con pico 0,68 | Baja | `9ff3c15` (2026-10-07): tono suave de 80 ms, pico 0,30 | cuerpo de `9ff3c15` |
| DF-15 | ENet perdía snapshots al conectar | El host recibía 121 de 152 snapshots y el títere se quedaba 104 frames congelado; limitador de paquetes no fiables; `Unable to send packet on channel 0` | Alta | `11f8059` (2026-10-07), ADR-005 | `docs/DECISIONS.md:183-202`; cuerpo de `11f8059` |
| DF-16 | Títere de otro cliente sin datos con latencia | Con lag en los dos tramos el títere estaba casi siempre en *underrun* (100 ms de interpolación < latencia de dos tramos) | Media | Anotado en `6ae891c`; arreglado en `ac0a5d0` (2026-10-07) con el retraso adaptativo | `docs/STATUS.md:1407`; cuerpos de `6ae891c` y `ac0a5d0` |
| DF-17 | Snapshots con reloj sin sincronizar | Las horas sin sincronizar envenenaban la estimación del retraso | Media | `ac0a5d0` (2026-10-07) | cuerpo de `ac0a5d0` |
| DF-18 | Pulsaciones cortas perdidas | Una pulsación de menos de un tick se perdía en el teclado y en el guion | Media | `5ca950d` (2026-10-07): `ButtonLatch` | cuerpo de `5ca950d` |
| DF-19 | El golpeado "saltaba" al levantarse | Si el aturdimiento acababa resbalando, la fuerza que lo pone de pie lo levantaba de golpe | Media | `40118ca` (2026-10-08): "getting up no longer pops" | `docs/STATUS.md:1382-1385`; cuerpo de `40118ca` |
| DF-20 | El títere del Blink cruzaba el hueco | 1 de cada 4 blinks se veía al stickman a medio camino (78,8 px de los dos extremos) | Media | `1113c47` (2026-10-08): el contador viaja con su pose (`Stickman.get_pose_teleport_seq`) | `docs/STATUS.md:2236-2242`; cuerpo de `1113c47` |
| DF-21 | La embestida hacía de pértiga | Embistiendo hacia atrás un pie se clavaba y salía 82-128 px hacia arriba, por encima del rival | Media | En la sub-fase de la embestida (`7db44a8`, 2026-10-08: "no height gain") | `docs/STATUS.md:2210-2212` |
| DF-22 | El stickman resbalaba parado | Sin tocar el mando se iba 10 px cada 5 s; ahora 0,8 px | Baja | `611123b` (2026-10-13): "ancla de reposo" en `Balance` | `docs/STATUS.md:3525-3526`; cuerpo de `611123b` |
| DF-23 | Opciones: el ratón no pulsaba "Volver" | La fila aceptaba el clic como cambio de valor y el botón no se pulsaba | Media | En el lote de controles [DESCONOCIDO: commit exacto; probable `968cfb1`, 2026-10-08] | `docs/STATUS.md:1556`, `:1672-1673` |
| DF-24 | Godot 4.7.2 se cuelga con `Array[PackedStringArray]` | Una constante así con literales cuelga el motor al recorrerla (código -1073741819) | Crítica (del motor; evitada) | Rodeo: la tabla de controles es una `PackedStringArray` plana [DESCONOCIDO: commit exacto; lote de controles] | `docs/STATUS.md:1674-1675` |
| DF-25 | `pistol/m3` fallaba siempre | El host descartaba con `ORIGIN` un disparo bueno tras un teletransporte del tirador (miraba la mano del títere con 0,1 s de retraso) | Alta | `b532b2b` (2026-10-13): "El host comprueba el origen del disparo tambien contra el ultimo snapshot del tirador" (`PuppetDriver.get_newest_pose`) | `docs/STATUS.md:3199-3214`; cuerpo de `b532b2b` |
| DF-26 | Armas flotando sobre cajas rompibles | Las armas caían sobre las cajas del nivel 1 y quedaban a 64 px del suelo al romperse | Media | `b532b2b` (2026-10-13): "las armas no caen sobre cajas rompibles" | `docs/STATUS.md:3215-3217`; cuerpo de `b532b2b` |
| DF-27 | Armas sueltas mal dibujadas con mala red | Al perderse el paquete del choque, el cliente iba en línea recta: p95 13,1 px, máximo 27,6 | Baja | `LooseWeapon.Track` sigue la caída [DESCONOCIDO: commit exacto; trabajo de la copia `weapons`] | `docs/STATUS.md:3131-3136` |
| DF-28 | Jugador despegado de una caja que cae (cliente) | El reloj de dibujo de las cajas avanzaba 7-10 ms por tick: `mech_boxes/lag` 60-72 px (límite 60) | Media | `057ca91` (2026-10-15): avanza un tick exacto (`BoxAuthority.next_render_ms`); después 27-36 px. Queda deuda (DT-01) | cuerpo de `057ca91`; `docs/STATUS.md:4228-4236` |
| DF-29 | Pares de red intermitentes (M2) | Fallos de tiempo distintos en cada gate que solos pasan; desde el 2026-10-19, 9 al día frente a 1-4 (avisos a −13/−15 ms, granada a 183 ticks en vez de 180 ± 2, esperas agotadas) | Media (del banco de pruebas) | **Abierto.** Mitigado con ADR-007 (`9998b97`, 2026-10-14). "No es potencia (Ryzen 7 7800X3D)" | `docs/STATUS.md:4491-4494`; sección 3.4 |
| DF-30 | Pruebas de red frágiles (carreras del guion, no del juego) | Escenarios que leían a una hora fija algo que cambia por red | Media (del banco de pruebas) | `06f10e5`, `c442ae3` (2026-10-13); `f40f661`, `c0c79b9`, `e3d09a1` (2026-10-14); `789288e`, `e6ba154`, `9b1591d` (2026-10-15); cada arreglo con su variante `_late` | cuerpos de esos commits; `docs/HANDOFF.md` 4.3 |
| DF-31 | Otras carreras de escenarios | `hud_crown` en red; reapariciones guionizadas de las habilidades contra el evento del host; `lobby_flow/m3` perdía el estado "nadie listo" (~0,1 s; fallaba 2 de cada 4 gates con carga) | Baja (del banco de pruebas) | `20919de`, `bbd11d5`, `052504e` (2026-10-08) | cuerpos de esos commits; `docs/STATUS.md:1499-1500` |
| DF-32 | Escenarios de rendimiento que fallan con la máquina cargada | `perf4`: 1,87 ms por tick con 16 procesos de Godot (límite 1,5), hoy 1,745 ms; `mech_boxes` s2 falló "por rendimiento con Atomic Heart y Roblox abiertos: sola, 2,1-2,3 ms" (2026-10-18) | Media (del banco de pruebas) | **Abierto.** "Pendiente proponer a Erick una medida que no dependa de la carga" | cuerpo de `762bd95`; `docs/STATUS.md:1542-1545`, `:4396`; sección 3.3 |
| DF-33 | `maps_smoke` no cabía en su tiempo | Con 31 mapas la corrida se cortaba sin centinela (120 s) | Baja (del banco de pruebas) | `d6ec2a0` (2026-10-14): una semilla por tema | `docs/STATUS.md:3953-3958`; cuerpo de `d6ec2a0` |
| DF-34 | Gate verde sin el escenario nuevo | El primer gate de L3 salió verde sin `lore_ending` en la lista (la edición de `gate.ps1` no se aplicó); se añadió y se repitió | Baja (de proceso) | `352e5cf` (2026-10-19) | `docs/STATUS.md:4455-4457` |

Severidad "del banco de pruebas" = el defecto está en las pruebas o en la máquina, no en el juego.

## 6. Deuda técnica conocida

| DT (prov.) | Descripción | Ubicación | Causa / impacto | Plan o estado | Fuente |
|---|---|---|---|---|---|
| DT-01 | "Los 60 px de las cajas": quien va sobre una caja que cae, en un cliente, se separa hasta ~45 px (host: 22) | `BoxAuthority`, `LooseWeapon.Track` | El cliente arranca la caja con ~26 px/s (`WAKE_LEAD_MS`) y no modela el `LINEAR_DAMP` 0.2 del host | Aceptado por Erick el 2026-10-15; se arreglaría mandando la velocidad en el paquete 0xF1 o modelando el freno en `Track` | `docs/HANDOFF.md` 4.3; `docs/STATUS.md:4228-4242` |
| DT-02 | Pares M2 intermitentes por granularidad del reloj (15,6 ms de Windows) | escenarios M2 | Fallos que solos pasan; gates repetidos | Propuesto como tarea aparte: pruebas tolerantes al reloj sin bajar umbrales sin OK de Erick | `docs/STATUS.md:4491-4494` |
| DT-03 | Jab del paso 5 de `sc_shield` sin variante `_late` | `src/debug/scenarios/sc_shield.gd` | No se pudo provocar sin romper los pasos siguientes | Abierto | `docs/HANDOFF.md` 4.3 |
| DT-04 | `weapon_drops` admite 40 ms de desajuste de reloj en el cierre de ronda del cliente (antes 0) | `sc_weapon_drops.gd` | 0 no se puede cumplir | Abierto | `docs/HANDOFF.md` 4.3 |
| DT-05 | Con 120 ms en cada sentido `guns2` falla en `bouncer` y `military` por motivos del guion | `sc_guns2.gd` | No se añadió ese caso | Abierto | `docs/HANDOFF.md` 4.3 |
| DT-06 | Con mala red el sonido y las chispas de un golpe de trampa salen del `HIT` del host, una ida y vuelta tarde | `HitFeel` | El lanzamiento ya se predice; los efectos no | "Adelantarlos en `HitFeel` sería pequeño" | `docs/HANDOFF.md` 4.3 |
| DT-07 | Un arma quieta bajo un ascensor que baja se queda dentro de la plataforma hasta que sube | armas sueltas | — | Abierto | `docs/HANDOFF.md` 4.3 |
| DT-08 | La espada y la lanza de otros jugadores no suenan al atacar, solo al conectar | títere | El ataque del títere no viaja | Abierto | `docs/HANDOFF.md` 4.3 |
| DT-09 | `perf4` mide con reloj de pared y depende de la carga | `src/debug/scenarios/sc_perf4.gd` | Falsos fallos (DF-32) | "Pendiente proponer a Erick una medida que no dependa de la carga" | `docs/STATUS.md:1542-1545` |
| DT-10 | 6 nodos huérfanos al arrancar (no crecen) | arranque | "no se ha buscado cuales son" | Abierto | `docs/STATUS.md:2497-2499` |
| DT-11 | `src/debug/` va entero en la build | `export_presets.cfg` | `DebugHarness` (autoload) usa `Scenario`; `smoke_build.ps1` usa `net_smoke` dentro de la build; cientos de KB y `--scenario=` disponible | Excluir `src/debug/scenarios/*` y usar `smoke_build.ps1 -Normal` si se quiere quitar | `docs/STATUS.md:2562-2567` |
| DT-12 | Las propiedades del `.exe` dicen "Godot Engine" y no lleva icono | `export_presets.cfg` (`application/modify_resources=false`, `application/icon=""`) | Hace falta `rcedit` (descarga sin aprobar) | Abierto | `docs/STATUS.md:2569-2570`, `:4357-4359`; `docs/HANDOFF.md:33-35` |
| DT-13 | El zip no lleva `D3D12Core.dll`; arranque con ventana en otro PC sin comprobar | build | `project.godot:163` pide `d3d12`; si faltan las DLL del Agility SDK puede caer a Vulkan o no arrancar | Abierto | `docs/HANDOFF.md:32-34`; `docs/STATUS.md:2604-2606` |
| DT-14 | Credenciales de cliente de EOS dentro del juego, extraíbles; el juego usa el sandbox **Live** | `data/eos/credentials.cfg` (incluido por `export_presets.cfg:10`) | ADR-008 | Aceptado "para un juego gratis entre amigos"; separar un sandbox de desarrollo antes de publicar | `docs/ITCH.md:21-24`; `docs/STATUS.md:4397` |
| DT-15 | 34 avisos `WARNING: Nodes with non-equal opposite anchors ...` en la corrida de GUT | `tests/unit/test_hud.gd` (o el `Hud` que monta) | No hace fallar (solo cuenta `ERROR:`) | [PENDIENTE: decidir si se corrige] | `.out\logs\tests.log` (2026-10-23) |
| DT-16 | 34 `@warning_ignore("integer_division")` en `src/` | varios | Excepción puntual permitida | — | `CLAUDE.md:46-47`; `grep` |
| DT-17 | `CLAUDE.md` tiene rutas de otro PC (`C:\Users\erick\Documents\stick-brawl`) | `CLAUDE.md` | No se edita por regla | — | `docs/HANDOFF.md:27-28` |
| DT-18 | P1 (pausa real) choca con una regla del plan: "`Engine.time_scale ≠ 1` y `paused` prohibidos durante la partida" | `docs/PLAN.md:251-252` | La pausa en local es requisito de la guía (Tabla 3) | [PENDIENTE: registrar la decisión (ADR) al construir P1]. Dato a favor: `sc_pause` ya comprueba que `get_tree().paused` no rompe el ragdoll (`sc_pause.gd:44`; umbrales `MAX_DRIFT` 0,01 px y `MAX_RESUME_SEPARATION` 1,0 px, `:13-14`) | `docs/PLAN.md:251-252`; `src/debug/scenarios/sc_pause.gd` |
| DT-19 | P1 y P2 sin pruebas todavía | — | No hay ningún test ni escenario de pausa en partida, "Reiniciar ronda" ni "Créditos" (`grep` en `tests/unit` y `test_match_menu.gd`) | [PENDIENTE: añadirlos al construir P1/P2] | — |
| DT-20 | Defectos 2-4 de `docs/PRUEBAS.md` abiertos | escopeta, granada, espada en el aire | Ver 5.1 | [PENDIENTE] | `docs/PRUEBAS.md:9-11` |

Marcas TODO/FIXME/HACK en `src/`: ninguna (las 7 coincidencias de `grep` son la palabra española "TODO(S)" en
comentarios, p. ej. `src/debug/scenarios/sc_maps_smoke.gd:2`, `src/weapons/weapon_authority.gd:9`).

## 7. Rendimiento

### 7.1 Datos de la configuración

| Dato | Valor | Fuente |
|---|---|---|
| Tick de física | 120 Hz (`physics/common/physics_ticks_per_second=120`); presupuesto 8,33 ms por tick; `physics_jitter_fix=0.0` | `project.godot:157-158`; `sc_perf4.gd:5`; "El tick de física es 120 Hz y no se cambia" (`CLAUDE.md:52`) |
| Motor de físicas 2D | `Rapier2D` (Godot Rapier Physics 2D 0.36.0) | `project.godot:159`; `VERSIONS.md:11`; ADR-002 (`docs/DECISIONS.md:119`) |
| Renderizador | Forward+ (`config/features=PackedStringArray("4.7", "Forward Plus")`), `rendering_device/driver.windows="d3d12"`, `viewport/hdr_2d=true`, `anti_aliasing/quality/msaa_2d=2` | `project.godot:19`, `:163-165` |
| Resolución | lienzo 1920x1080 estirado (`canvas_items`, `expand`), ventana 1280x720 | `project.godot:38-43` |
| Cuerpos físicos por stickman | 11 `RigidBody2D` (`Segment`, `extends RigidBody2D`; `Segment.COUNT = 11`) y 10 `PinJoint2D` | `src/stickman/segment.gd:1-2`, `:20`; `src/stickman/stickman.gd:97`; `test_stickman_config.gd:68-71` |
| Carga máxima prevista | 4 stickmen (44 cuerpos) + 12 cuerpos sueltos (armas) | `sc_perf4.gd:2`, `:12` |
| Tope de velocidad de lanzamiento | 2600 px/s | `src/stickman/stickman_config.gd:323` |

### 7.2 Escenarios y pruebas que miden rendimiento (umbrales)

| Medida | Umbral | Dónde | En el gate |
|---|---|---|---|
| Coste por tick, 4 stickmen + 12 cuerpos, 3600 ticks (120 de calentamiento), reloj de pared | media ≤ 1,5 ms (`MAX_MEAN_MS`), p99 ≤ 4,0 ms (`MAX_P99_MS`), articulaciones ≤ 6 px | `src/debug/scenarios/sc_perf4.gd:9-16`, `:89-94` | Sí (`perf4`, solo) |
| Respawn × 50: coste por tick sin crecer | ≤ 2,0 veces (`MAX_COST_RATIO`) | `sc_respawn.gd:17` | Sí |
| Cajas físicas en movimiento: coste medio por tick | `BoxAuthority` ≤ 1,0 ms; tick entero ≤ 6,0 ms | `sc_mech_boxes.gd:83-86` | Sí |
| Carga de un nivel | ≤ 50 ms | `sc_levels_all.gd:42`; `sc_maps_smoke.gd:63` | Sí |
| Carga de nivel sincronizada en red | ≤ 500 ms | `sc_match_flow.gd:45` | Sí |
| Decisión del director de armas | ≤ 12000 µs (`MAX_DECISION_USEC`) | `sc_director.gd:48` | Sí |
| Revisión de un mapa del catálogo | < 250 ms (`MAX_MS_PER_MAP`) | `test_level_catalog.gd:11` | Sí (GUT) |
| Generar todos los efectos de sonido | ≤ 500 ms | `test_sfx_synth.gd:9`; `sc_sfx.gd:31` | Sí |
| Ciclo de pantallas ×3 | mismos nodos, huérfanos y objetos tras cada ciclo (`Performance.get_monitor`) | `sc_ui_cycle.gd:107`, `:330-332` | Sí |
| Tiempo de frame con ventana, 4 jugadores, ráfagas | p95 < 8,3 ms (`PERF_MAX_P95_MS`), frame máximo 33 ms | `sc_fx_showcase.gd:81-82` (semilla 30, solo con `-Visual`); `sc_ui_style.gd:73`; `docs/PLAN.md:497` | **No** (la semilla 30 solo corre con ventana; en el gate `fx_showcase` va con la semilla 1) |

### 7.3 Mediciones registradas

| Medición | Resultado | Equipo | Fuente |
|---|---|---|---|
| `perf4`, Godot Physics vs Rapier (elección de motor, 2026-10-07) | Godot Physics 0,60-0,69 ms (p99 0,9-1,1); Rapier 0,74-0,83 ms (p99 1,0-1,4); "~20 % más de coste por tick (0.78 frente a 0.63 ms)" | [DESCONOCIDO: equipo] | `docs/DECISIONS.md:161`, `:170` |
| `perf4` según la carga | media 0,95 ms solo, 1,14 ms con 4 corridas a la vez, máx. 1,5 | [DESCONOCIDO: equipo] | `tools/gate.ps1:651-652` |
| `perf4` según la carga | 1,14 ms con 6 procesos de Godot, 1,26-1,44 con 8, 1,68-1,87 con 12-16; en reposo ~1,1 | [DESCONOCIDO: equipo] | `docs/STATUS.md:1542-1545` |
| `perf4` hoy (2026-10-23 13:16) | media 1,745 ms, p99 3,688, máx 7,086 → **FAIL** | PC de este inventario | `.out\failures\20261023-131657_perf4_s1\` |
| Frame con ventana, 4 jugadores | media 1,6 ms, p95 2,9 ms, máx 6,9 ms | "RTX 4050 del portátil" | `docs/STATUS.md:1486-1487` |
| Frame con ventana (p95) | `fx_showcase` s30: 1,914 ms (media 1,223); `ui_style` s2: 2,459 y 2,525 ms; límite 8,3 | "RTX 5070 Ti; hay otros Godot corriendo a la vez en este PC: son cifras ruidosas" | `docs/TUNING.md:1301-1307` |
| Procesador citado | "No es potencia (Ryzen 7 7800X3D)" | — | `docs/STATUS.md:4493` |

- [PENDIENTE: equipo de referencia completo para el plan de pruebas (procesador, memoria, gráfica, Windows): el repo
  solo nombra el Ryzen 7 7800X3D, una RTX 5070 Ti y una RTX 4050 de portátil, en sitios distintos y sin decir cuál
  es el de referencia]. Dato del entorno (no del repo): el PC de este inventario corre Windows 10 Pro 10.0.19045.
- [PENDIENTE: medición de FPS con el panel Debugger > Monitors en el build o en el editor, nivel 1, 3 repeticiones
  por escenario y al menos 2 escenarios (guía 13.4 y nota de la Tabla 4). No hay ninguna en el repo: todo está medido
  con el reloj de pared desde los escenarios].

## 8. Build y exportación

### 8.1 Preset (`export_presets.cfg`)

| Opción | Valor | Línea |
|---|---|---|
| `name` / `platform` | `"Windows Desktop"` / `"Windows Desktop"` | 3-4 |
| `runnable`, `dedicated_server` | `true`, `false` | 5, 7 |
| `export_filter` | `"all_resources"` | 9 |
| `include_filter` | `addons/godot-rapier2d/*.gdextension, addons/epic-online-services-godot/*.gdextension, data/eos/credentials.cfg` | 10 |
| `exclude_filter` | `tests/*, addons/gut/*, tools/*, docs/*, .out/*, .tools/*, .godot/*, *.md, *.cmd, .gutconfig.json, .editorconfig, .gitattributes, .gitignore, export_presets.cfg` | 11 |
| `export_path` | `".out/build/super-stick-brawl.exe"` | 12 |
| `encrypt_pck`, `encrypt_directory` | `false`, `false` | 17-18 |
| `script_export_mode` | `2` (tokens binarios comprimidos, según `docs/STATUS.md:2608`) | 19 |
| `debug/export_console_wrapper` | `1` (solo en export de depuración) | 25 |
| `binary_format/embed_pck` | `false` (exe + `.pck` aparte) | 26 |
| `texture_format/s3tc_bptc` / `etc2_astc` | `true` / `false` | 27-28 |
| `binary_format/architecture` | `"x86_64"` | 29 |
| `codesign/enable`, `application/modify_resources` | `false`, `false` | 30-31 |
| `application/icon` | `""` | 32 |
| `application/file_version`, `product_version` | `"0.2.0.0"` (los subió `76e0963`) | 35-36 |
| `application/product_name`, `file_description` | `"Super Stick Brawl"` | 38-39 |
| `application/export_d3d12` | `2` | 43 |
| `application/d3d12_agility_sdk_multiarch` | `true` | 44 |

### 8.2 `tools\export.ps1`

- Necesita las plantillas `4.7.2.stable` en `%APPDATA%\Godot\export_templates\4.7.2.stable\`; si faltan, no lanza
  Godot, dice qué descargar (`Godot_v4.7.2-stable_export_templates.tpz`, 1 281 349 702 bytes) y sale con 2
  (`tools/export.ps1:19-54`).
- `--headless --export-release "Windows Desktop" <exe>` (o `--export-debug` con `-Debug`) (`:69-70`).
- Comprueba exe, pck y la DLL de Rapier no vacíos; el pck contiene `src/game/main.tscn` y
  `godot-rapier2d.gdextension` y no contiene `res://tests/`, `res://addons/gut/`, `res://docs/`, `res://tools/`
  (`:73-92`).
- Zip `.out\build\super-stick-brawl-win64.zip` (o `-debug.zip`): `super-stick-brawl.exe`, `super-stick-brawl.pck`,
  todas las `*.dll` de la carpeta, `CREDITS.md`, `licenses/godot-rapier2d-LICENSE.txt`,
  `licenses/godot-rapier2d-THIRDPARTY.txt`, `licenses/eosg-LICENSE.txt`; escribe tamaño y SHA-256 (`:100-134`).
- Con EOS el zip lleva además `EOSSDK-Win64-Shipping.dll`, `libeosg` (release) y `xaudio2_9redist.dll`, y pasó de
  44,5 a 53,5 MB (`docs/STATUS.md:4379-4380`).

### 8.3 `tools\smoke_build.ps1`

- Lanza el exe exportado (no el Godot de `.tools\`) como host y cliente en 127.0.0.1 (`tools/smoke_build.ps1:1-3`).
- Por defecto corre `net_smoke` dentro de la build: verde = los dos procesos salen con 0, log sin errores, centinela
  `HARNESS_DONE ok`, el host cuenta 1 peer y el cliente sincronizó el reloj (`:6-8`).
- `-Normal`: argumentos normales (`--host --quick` / `--join=127.0.0.1 --quick`); prueba débil: siguen vivos, el
  host escucha, sin errores (`:9-11`). Sale con 2 si no hay build (`:22-31`).

### 8.4 Versiones y plantillas

- Editor: Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`), exe estándar y de consola con SHA-256
  (`VERSIONS.md:7-8`). Plantillas 4.7.2-stable, tpz SHA-256 `F298490B...248011`, "descarga aprobada por Erick el
  2026-10-15", SHA-512 comprobado contra `SHA512-SUMS.txt` (`VERSIONS.md:12`; commit `dbb16c2`).
- Complementos: Rapier 2D 0.36.0 (`VERSIONS.md:11`), EOSG 2.3.1 con EOS SDK 1.19.1.2 (`VERSIONS.md:13`), GUT 9.7.1
  (`VERSIONS.md:9`). butler 15.32.0 (no va en la build) (`VERSIONS.md:14`).

### 8.5 Exportaciones comprobadas

| Fecha | Qué | Fuente |
|---|---|---|
| 2026-10-15 | Primera build de Windows: `export.ps1` EXPORT OK y `smoke_build.ps1` SMOKE OK | commit `4ef070d`; `docs/HANDOFF.md:30-32` |
| 2026-10-15 | Build usada por Erick en dos PCs (`stick-brawl-win64.zip`) | `docs/PRUEBAS.md:13` |
| 2026-10-18 | Tras el cambio de nombre: `export.ps1` y `smoke_build.ps1` (los dos modos) en verde | `docs/STATUS.md:4361-4362` |
| 2026-10-18 | Con la extensión EOSG: `smoke_build` en verde | `docs/STATUS.md:4380` |
| 2026-10-19 | Erick jugó por internet con la build del día entre dos redes distintas | `docs/STATUS.md:4421-4423` |
| 2026-10-21 | `76e0963` sube la versión a 0.2.0 ("second public build") | cuerpo de `76e0963` |

### 8.6 itch.io (ADR-009, `docs/ITCH.md`)

- Decisión de Erick (2026-10-18/19): publicar gratis en itch.io con butler 15.32.0 mediante
  `tools\publish_itch.ps1`, que solo sube un commit concreto (repo limpio, build posterior al último commit), canal
  `windows`, versión `config/version` + commit (`docs/DECISIONS.md:291-306`; `docs/ITCH.md:6-13`). La sesión de
  butler la abre Erick; el script nunca pide claves (`tools/publish_itch.ps1:4-5`).
- Lista antes de hacer pública la página (todas sin marcar en `docs/ITCH.md:17-25`): marcas (USPTO, EUIPO),
  política de privacidad (borrador `docs/PRIVACIDAD.md`), sandbox de desarrollo en Epic, credenciales extraíbles,
  probar la build descargada en otro PC.

### 8.7 No comprobado o ausente (estado del 2026-10-23 en este PC)

- `%APPDATA%\Godot\export_templates\` existe pero está **vacío**: aquí `export.ps1` saldría con 2.
- No hay `.out\build\` en esta copia (ninguna build exportada aquí).
- `data/eos/credentials.cfg` no existe en esta copia (solo `credentials.example.cfg`): sin él `EosService` queda en
  `NO_CREDENTIALS` y no toca el SDK (`src/net/transports/eos_service.gd:12-14`).
- No hay `.tools\butler\` en esta copia (`ls .tools`: `gdscript-formatter`, `godot`, `plantuml`).
- [DESCONOCIDO: si la 0.1.0 o la 0.2.0 se subieron de verdad a itch.io; no hay registro de una subida en el repo].
- [DESCONOCIDO: export y `smoke_build` de la 0.2.0; el commit `76e0963` no los menciona].
- Sin comprobar: el arranque con ventana en otro PC (renderer d3d12, sin `D3D12Core.dll` en el zip) y el icono del
  `.exe` (`docs/HANDOFF.md:32-35`); la build descargada desde itch.io en otro PC (`docs/ITCH.md:25`).
- [PENDIENTE: release `v1.0.0` en GitHub con el zip adjunto y sus notas; hay remoto
  `https://github.com/KENSHIN11083012/stick-brawl.git` (`git remote -v`) pero ningún tag `v*`].

## 9. Puntos a cuidar frente a la guía

- La guía usa `test/unit` y `res://test/reporte_gut.xml`; el repo usa `tests/unit/` (`.gutconfig.json:2`) y
  `.out\gut.xml`, que no se versiona. Para la entrega hay que copiar el XML (y una captura) a `docs/` y citar las
  rutas reales.
- La guía cita GUT 9.5.0 y Godot 4.5; el proyecto usa GUT 9.7.1 con Godot 4.7.2 (aceptado). En la Tabla 24 van las
  versiones reales de `VERSIONS.md`.
- Los "casos de prueba funcionales" (guía 13.3, mínimo 20) son sobre el build. Los escenarios M1/M2 corren dentro de
  `Main` desde el proyecto, no sobre el exe (salvo `net_smoke` en `smoke_build.ps1`): sirven de evidencia
  automatizada, pero cada CP necesita además su ejecución en el build con versión, fecha y quién lo ejecutó
  [PENDIENTE].
- El RNF de tasa de cuadros necesita una captura del monitor FPS del Debugger (nota de la Tabla 4): no existe
  [PENDIENTE].
- Playtesting con 5 testers externos (guía 13.5): en el repo solo hay las pruebas a mano de Erick
  (`docs/PRUEBAS.md`) [PENDIENTE: testers, sesiones, SUS].

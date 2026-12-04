## 2.5 Niveles y progresión

El build tiene 60 niveles jugables: 5 escenas del tema `Clasico` hechas a mano (`src/levels/level_01.tscn` …
`level_05.tscn`) y 55 mapas de datos (recursos `LevelDef` en `data/maps/<tema>/*.tres`) que `LevelBuilder.build(def)`
construye por código. `LevelLoader` (`src/levels/level_loader.gd`) pone el nivel elegido dentro de `World/LevelSlot`
sin cambiar de escena (RF-32). Todos los niveles tienen 4 puntos de aparición y una zona de muerte (`blast_rect`).

El objetivo es el mismo en todos: quedar el último con vidas o, si el reloj llega a 0:00, tener más vidas y, a
igualdad, menos % (RN-06, RN-07; @fig:core-loop). Lo que cambia de un nivel a otro es el terreno: plataformas,
trampas, mecánicas y, en el tema `Jefes`, un guardián.

### 2.5.1 Catálogo

Tabla: Niveles jugables por tema {#tab:d3-catalogo}

| Tema (nombre visible) | Clave e ids | Niveles | Nombres (id) | Trampas y mecánicas que introduce | Fondo del tema (`ThemeStory`) |
|---|---|---|---|---|---|
| Clasico | `classic`, 1-5 | 5 | Clasico (1), Dos islas (2), La torre (3), El puente (4), Islotes (5) | Una trampa por nivel: cajas rompibles (1), sierra (2), láser (3), pinchos (4) y lava (5) | Ninguno |
| Bosque | `woods`, 10-19 | 4 | El claro (10), La loma (11), Dos orillas (12), El hoyo (13) | Ninguna: solo bloques sólidos y plataformas atravesables | El hoyo que dejó la corona al caer |
| Fabrica | `factory`, 35-54 | 12 | La nave (35), Cinta de carga (36), El montacargas (37), La turbina (38), Las dos cabinas (39), La lanzadera (40), Linea de montaje (41), La esclusa (42), El almacen (43), Los engranajes (44), La trituradora (45), Sala de maquinas (46) | Cintas transportadoras; plataformas móviles, ascensores y giratorias; pinchos, láser y cajas rompibles | Una cinta con coronas falsas |
| Castillo | `castle`, 55-79 | 12 | La muralla (55), El patio de armas (56), El puente levadizo (57), La sala del verdugo (58), Los dientes del foso (59), El engranaje (60), Las campanas (61), El calabozo (62), La torre del homenaje (63), Las mazmorras (64), El puente roto (65), Las tres pruebas (66) | Péndulo con bola de pinchos, paredes que aplastan, sierras, plataformas móviles y giratorias, pinchos | El trono vacío |
| Laser | `laser`, 100-114 | 8 | Primera luz (100), Tijeras (101), El faro (102), Cuenta atras (103), Cruce a tiempo (104), Pozo de luz (105), Doble filo (106), Travesia (107) | Láser de barrido (también giratorio), láseres que se encienden y plataformas móviles | Un pedestal vacío entre dos láseres |
| Lava | `lava`, 130-144 | 8 | El lago de fuego (130), Pilares de ceniza (131), La caldera (132), Camino de brasas (133), Las dos columnas (134), El volcan (135), La pasarela (136), El pozo de fuego (137) | Lava, pilares que se hunden con peso encima y pinchos | Una corona derretida |
| Halloween | `halloween`, 145-159 | 7 | La cripta (145), Paso en falso (146), El campanario (147), Fuego fatuo (148), La red de seda (149), Luna nueva (150), El aquelarre (151) | Plataformas fantasma que avisan, desaparecen y vuelven | Fantasmas de antiguos dueños, con corona |
| Jefes | `boss`, 160-169 | 4 | La puerta del castillo (160), La armeria (161), La sala del bufon (162), El salon del trono (163) | Un guardián por mapa: el Portero, la Armadura Vacia, el Bufon y el Trono | Las siluetas de los cuatro guardianes |
| **Total** | | **60** | | | |

Nota. Temas y rangos de id: `src/levels/level_theme.gd:24-68`; escenas clásicas: `src/levels/level_loader.gd:33-40`;
mapas: `data/maps/<tema>/*.tres`; dibujos de fondo: `src/fx/theme_story.gd:7-17`. Los temas Desierto, Invierno y Oeste
existen en `LevelTheme`, pero no tienen ningún mapa y no salen en el juego (`LevelCatalog.get_themes_with_levels`,
`src/levels/level_catalog.gd:85-90`). Los niveles de prueba 0, 200 y 201 no entran en la rotación (RF-35).
`docs/HANDOFF.md:68` y `docs/ITCH.md:42` dicen "56 mapas": se escribieron antes de los mapas de Jefes (DT-18).

El golpe de cada trampa está en `data/traps/*.tres` y los parámetros de cada mecánica, en su recurso (`MechPath`,
`MechBelt`, `MechBlink`, `MechCrush`, `MechSink`, `MechSweep`, `MechSwing`; RF-33, RF-34).
La lava, el láser, el láser de barrido y las paredes que aplastan matan al tocarlos; los pinchos, la sierra y la bola
de pinchos suman mucho % y lanzan como un golpe sin atacante (RN-16, ADR-014). El juego no impone una curva de
dificultad entre niveles, porque por defecto el nivel sale al azar (2.5.2). Como referencia, el tema Bosque no tiene
piezas peligrosas y es el más sencillo; los mapas de Jefes añaden un enemigo que ataca a todos y que aprieta a medida
que avanza la ronda.

La guía del parcial final pide tres niveles completos con progresión por desbloqueo, selección o continuación,
dificultad creciente y un elemento nuevo por nivel (Tabla 4). El build tiene 60 niveles con selección en la sala y un
elemento nuevo por tema, pero no tiene desbloqueo ni una curva de dificultad fija, porque el nivel sale al azar por
defecto. Es la desviación D-03 (1.9; ADR-019). Para recorrer una subida de dificultad, el orden recomendado es el de
los cuatro mapas de Jefes: 160 (el Portero, un patrón que se esquiva saltando), 161 (la Armadura Vacía), 162 (el
Bufón) y 163 (el Trono), que se eligen en la caja `NIVEL` con la lista `Jefes`.

Un mapa nuevo entra en el juego con dejar su `.tres` en la carpeta del tema: `LevelCatalog` lo encuentra solo y
`tests/unit/test_level_catalog.gd` comprueba que no hubo problemas de carga. `sc_levels_all` y `sc_maps_smoke` cargan
todos los niveles en el gate (CP-34).

### 2.5.2 Rotación y elección del nivel

Solo el anfitrión elige el nivel; en una partida local, el anfitrión es el propio PC. En la sala se golpea la caja
`NIVEL` (RF-03): un golpe normal pasa a la opción siguiente de la lista elegida y un golpe fuerte (cargado) pasa a la
lista siguiente: `Todos`, `En orden` y cada tema con mapas (`ArenaLobby._on_level_crate`,
`src/lobby/arena_lobby.gd:990-998`). Si un cliente la golpea, la caja dice `SOLO EL ANFITRION`. Encima de la caja,
`LevelPreview` dibuja el nivel elegido, o un símbolo (`?` al azar, `1 2 3` en orden, `X` con el tema fuera), con el
nombre de la lista arriba y la pista `GOLPE FUERTE: OTRA LISTA` abajo (@fig:d3-wf-sala).

Al empezar cada partida, `LevelPicker.pick(choice, theme, excluded)` (`src/game/level_picker.gd:52-63`) convierte la
elección en un número de nivel (@tab:d3-rotacion). Una partida es una sola ronda (`rounds_per_match = 1`,
`src/game/round_flow.gd`), así que cada partida nueva vuelve a elegir. Con las partidas encadenadas, el anfitrión
aplica la misma regla al pasar de una partida a la siguiente, sin volver a la sala (RF-57).

Tabla: Modos de rotación de niveles {#tab:d3-rotacion}

| Modo | Lista y opción en la caja `NIVEL` | Qué nivel sale |
|---|---|---|
| Al azar entre todos (por defecto) | `Todos` + `Aleatorio` | Uno al azar entre los niveles de todos los temas no excluidos. Todos tienen la misma probabilidad y nunca sale el de la partida anterior |
| Al azar dentro de un tema | nombre del tema + `Aleatorio` | Uno al azar de ese tema, sin repetir el anterior |
| Fijo | nombre de un nivel | Siempre ese nivel |
| En orden | `En orden` | Todos los niveles de los temas no excluidos, por número, y vuelta a empezar |
| Tema fuera | en la lista de un tema, la opción `Fuera` | Ese tema no entra en `Todos` ni en `En orden`. Si todo queda fuera, las exclusiones no cuentan |

Nota. Constantes y comportamiento: `src/game/level_picker.gd:7-34`, `:52-93`; valores por defecto: `src/game/lobby_options.gd:31-36`.
La serie del azar sale de la hora del sistema; `--level-seed=N` la fija y `--level=N` arranca en un nivel concreto
(RF-12).

### 2.5.3 Nivel completo: 160 «La puerta del castillo»

El nivel que cumple los cinco elementos de la Tabla 3 de la guía es el mapa 160, «La puerta del castillo», del tema
Jefes (HU-35, CU-08). Su guardián es el Portero (`BossDoorkeeper`), el primero de los cuatro guardianes del trono. Se
eligió porque su patrón se lee bien (levanta los brazos 800 ms antes de golpear y sus ondas se esquivan saltando) y
porque es el nivel con más pruebas: el escenario de red `sc_boss` se juega en él (CP-38) y `tests/unit/test_bosses.gd`
prueba sus funciones. Se juega directo con `play.cmd --quick=2 --level=160`; en la sala, con la lista `Jefes` y la
opción `La puerta del castillo` de la caja `NIVEL`.

Tabla: Datos del nivel 160 en el código {#tab:d3-nivel160}

| Elemento | Valor | Fuente |
|---|---|---|
| Recurso | `LevelDef`, `id = 160`, `theme = &"boss"`, `display_name = "La puerta del castillo"` | `data/maps/boss/la_puerta_del_castillo.tres` |
| Suelo sólido (`world_solid`) | `Rect2(-1040, 0, 2080, 64)` | `solids` |
| Plataformas atravesables (`world_oneway`) | `Rect2(-560, -200, 280, 48)`, `Rect2(280, -200, 280, 48)` y `Rect2(-140, -470, 280, 48)` | `platforms` |
| Puntos de aparición | (-940, 0), (-780, 0), (780, 0) y (940, 0); el jugador aparece con la cadera 80 px más arriba | `spawns`; `SPAWN_HIP_HEIGHT`, `src/levels/level_def.gd:15` |
| Zona de muerte | x de -1640 a 1640, y de -1170 a 664: la geometría más 600 px a los lados, 700 arriba y 600 abajo | `LevelDef.get_blast_rect`, `level_def.gd:17-20`, `:137` |
| Guardián | Pieza `boss_doorkeeper` en `Rect2(-480, -400, 960, 400)`; clase `BossDoorkeeper` | `pieces`; `src/levels/mechanics/boss_doorkeeper.gd` |
| Números del guardián | `toughness` 60, `stun_ms` 3000, `min_strike_damage` 8.0, `blast_factor` 2.0, `period_ms` 4000, `stage_ms` 40000 (valores por defecto: el mapa no fija ninguno) | `src/levels/mechanics/mech_guardian.gd:15-20` |
| Ataque del guardián | Dos ondas a ras de suelo, una a cada lado, a 700 px/s, de 70 × 46 px, hasta 550 px del centro; golpe 47 «Onda del Portero»: 30 %, `base_knockback` 10, `knockback_growth` 140, 70°, `cooldown_ticks` 90 (0,75 s) | `src/levels/mechanics/boss_doorkeeper.gd` (`WAVE_SPEED`, `WAVE_WIDTH`, `WAVE_HEIGHT`); `data/traps/boss_doorkeeper.tres` |
| Ataque nuevo | Lluvia de rocas: tres rocas de 70 px caen del techo en sitios fijos de la zona, marcados en rojo en el suelo 900 ms antes; desde la fase 2, en las vueltas impares; en la fase 3 matan al tocarlas | `boss_doorkeeper.gd` (`ROCKS`, `ROCK_WINDUP_MS`, `ROCK_SPOTS`); `MechBoss.is_new_attack_at`, `is_lethal_at` |
| Fases | Fase 1 de 0 a 40 s (vuelta de 4000 ms), fase 2 desde los 40 s (3400 ms) y fase 3 desde los 80,8 s (2800 ms); `stage_ms` 40000 | `src/levels/mechanics/mech_boss.gd` (`STAGES`, `STAGE_PACE`); `mech_guardian.gd` |
| Armas | Caen del cielo durante la ronda; el mapa no tiene armas fijas (`weapons` está reservado) | `src/weapons/weapon_spawner.gd:1-22`; `level_def.gd:71-73` |
| Fondo | Matiz del tema Jefes y el dibujo de las siluetas de los cuatro guardianes | `src/levels/level_theme.gd:74-99`; `src/fx/theme_story.gd:16` |
| Música | Pista `play` durante la ronda | `src/fx/music_player.gd:76-82` |

Nota. Coordenadas en píxeles del mundo; y crece hacia abajo (`level_def.gd:8-10`).

#### Mapa del recorrido

@fig:mapa-nivel muestra el mapa: dónde está cada pieza, dónde aparecen los jugadores, hasta dónde llegan las ondas del
Portero y desde dónde caen las armas. No hay puntos de control: quien pierde una vida reaparece a los 1500 ms en el punto
de aparición más alejado de los demás, con 0 % y 2000 ms de invencibilidad (RN-05). Los cuatro puntos de aparición
quedan fuera del alcance de las ondas.

![Mapa del nivel 160 «La puerta del castillo»](../diagramas/mapa_nivel_160.png){#fig:mapa-nivel}

Nota. Esquema sin escala: cada columna es una franja de x y cada fila, una altura. Datos de
`data/maps/boss/la_puerta_del_castillo.tres`, `src/levels/mechanics/boss_doorkeeper.gd` y
`src/weapons/weapon_spawner.gd` (`DROP_HEIGHT` 450, `EDGE_MARGIN` 40). Fuente: `docs/diagramas/mapa_nivel_160.puml`
(DIAG-24).

#### Curva de dificultad

La dificultad sube dentro de la ronda por dos vías. La primera es el %: cada golpe y cada onda suman, y con más % el
mismo golpe lanza más lejos (RN-03). La segunda es el propio Portero, que pasa por tres fases según la hora de la
ronda (`MechBoss.get_stage_at`, RN-21): cada fase repite el patrón más deprisa y, desde la fase 2, alterna su golpe
de siempre con la lluvia de rocas, que en la fase 3 mata al tocarla (ADR-015 y ADR-016). Las armas, que aparecen desde
los 8 s, añaden golpes más fuertes y ataques a distancia.

Tabla: Curva de dificultad del nivel 160 dentro de una ronda {#tab:d3-curva160}

| Momento | Qué pasa | Qué exige al jugador |
|---|---|---|
| Cuenta atrás (3 s) | Los jugadores aparecen con 0 % y 3 vidas, fuera del alcance de las ondas; la entrada está bloqueada | Ver el mapa y al rival |
| 0 s (`¡YA!`) | Empieza `PLAYING` y suena la pista `play`. Fase 1: vuelta de 4000 ms | Acercarse al rival sin quedarse cerca del Portero |
| 1,6 s de cada vuelta de la fase 1 | El Portero levanta los brazos y el suelo que van a recorrer las ondas se marca en rojo (aviso de 800 ms) | Prepararse para saltar o subir a una plataforma |
| 2,4 s a unos 3,2 s de cada vuelta de la fase 1 | Golpea el suelo y salen dos ondas a 700 px/s; quien está de pie donde pasa una onda recibe 30 % y sale lanzado a 70° | Saltar a tiempo o estar en una plataforma |
| 8 s | Cae la primera arma; luego, un intento cada 8 a 12 s, con 3 sueltas como máximo | Llegar antes que el rival a cada arma |
| 40 s | Fase 2: destello, rugido, ojos y aura naranjas; la vuelta baja a 3400 ms y las vueltas impares son la lluvia de rocas, marcada en rojo 900 ms antes, que castiga como las ondas | Leer el aviso de cada vuelta y apartarse de las marcas |
| 80,8 s | Fase 3: ojos y aura rojos; la vuelta baja a 2800 ms y la lluvia de rocas mata al tocarla; las ondas siguen sin matar | No quedarse bajo las marcas rojas |
| Toda la ronda | El % sube con cada golpe; quien acumula más % sale despedido más lejos; los golpes del Portero sacan del nivel desde un 75 % aproximado | Evitar daño y marear al Portero cuando conviene |
| Cada KO | El jugador pierde una vida y reaparece a 1,5 s con 2 s de invencibilidad | Volver a la pelea |
| 290 s | El reloj del HUD parpadea en rojo | Cerrar la ronda |
| 300 s | Se acaba el tiempo: gana quien tenga más vidas y, a igualdad, menos %; si empatan en las dos cosas, `EMPATE` | — |

Nota. Tiempos de `src/levels/mechanics/boss_doorkeeper.gd` (`SLAM_AT` 0,6 y `WINDUP_MS` 800 de cada vuelta;
`ROCK_WINDUP_MS` 900), de `src/levels/mechanics/mech_boss.gd` (`STAGE_PACE` 1, 0,85 y 0,7), de
`src/weapons/weapon_spawner.gd`, de `src/core/match_rules.gd` y de `src/ui/hud.gd`. La fase 3 empieza con la primera
vuelta que arranca a partir de los 80 s: con vueltas de 3400 ms desde los 40 s, a los 80,8 s. La ventana de 2,4 a 3,2 s
es un cálculo: 550 px a 700 px/s son unos 786 ms. En las fases 2 y 3 el golpe llega antes dentro de cada vuelta,
porque la vuelta es más corta y el aviso dura lo mismo.

#### Mecánicas que introduce

- **Un enemigo que ataca a todos.** El Portero es una trampa viva (`MechBoss`): ataca a todos los jugadores por igual
  con un patrón que es función de la hora de la ronda. No tiene vida, no se le mata y no es sólido: los jugadores le
  pasan por delante (RF-36).
- **Esquivar saltando.** Las ondas van a ras de suelo y miden 46 px de alto: el salto y el doble salto las esquivan, y
  las tres plataformas atravesables quedan por encima de ellas.
- **Leer los avisos en rojo.** Antes de cada ataque se marca en rojo lo que va a alcanzar: el suelo de las ondas o el
  sitio de cada roca. Desde la fase 3, una roca que toca a un jugador le quita la vida; lo decide el anfitrión con la
  hora del toque y el escudo no salva (RF-55).
- **Marear al guardián.** Los golpes de 8 o más de daño, las balas y las explosiones (que cuentan doble) le quitan
  aguante; el jab (5) no le quita nada. Con el golpe fuerte (13) hacen falta cinco golpes: 60, 47, 34, 21, 8 y 0 (RN-15).
  Sin aguante queda mareado 3000 ms: cierra los ojos, giran tres estrellas sobre su cabeza y no ataca. Su reloj sigue
  corriendo durante el mareo, así que al despertar no empieza de cero. Cada golpe que le cuenta suena `ui_move` y el que
  lo marea, `ui_back`; su ataque, al dar a un jugador, suena `trap_boss_hit`, y el cambio de fase, `trap_boss_roar`.

Los estados del guardián (reposo, aviso, ataque y mareado) están en @fig:estados-jefe.

#### Por qué cumple la Tabla 3

Tabla: Elementos de la Tabla 3 de la guía en el nivel 160 {#tab:d3-tabla3}

| Elemento (Tabla 3) | Cómo se cumple en el nivel 160 | RF | Prueba | Estado |
|---|---|---|---|---|
| Música | Suena `play` en la ronda y `lobby` en la sala y en los menús (`Main/MusicPlayer/Voice`, un `AudioStreamPlayer` en el bus `Music`). Cada acción principal tiene su efecto (@tab:d3-sfx), reproducido por `Main/SfxPlayer`. Todos los recursos de audio son propios y están registrados en @tab:licencias | RF-37, RF-38 | CP-40, CP-41 | Implementado |
| Física | Los stickmen son ragdolls de 11 `Segment` (`RigidBody2D`) unidos por 10 `PinJoint2D` sobre Rapier 2D a 120 ticks/s; las armas sueltas son `RigidBody2D` (`LooseWeapon`) que se recogen y se lanzan; las capas de colisión tienen nombre (@tab:capas). No hay `CharacterBody2D` con `move_and_slide()`: es una decisión de diseño (ADR-010) | RF-26, RF-27 | CP-28, CP-29 | Implementado |
| Movimientos especiales | Doble salto (`kb1_jump`, `kb2_jump`; A en el mando), golpe fuerte cargado (`kb1_attack`, `kb2_attack`; X), habilidad del color (`kb1_ability`, `kb2_ability`; Y), bajar de una plataforma y agacharse (`kb1_move_down`, `kb2_move_down`). En el 160, el doble salto esquiva las ondas y el golpe fuerte marea al Portero. Parámetros en @tab:movimientos y estados en @fig:estados-jugador | RF-17 a RF-19, RF-22 a RF-25, RF-47, RF-56 | CP-19, CP-21, CP-24 a CP-27, CP-52, CP-68 | Implementado |
| Dinámica de juego | Objetivo: quedar el último con vidas. Enemigo con comportamiento propio: el Portero. Obstáculos: las ondas, la lluvia de rocas y el vacío a los lados del suelo. Puntaje y recursos: % de daño, 3 vidas y armas con munición. HUD: @fig:d3-wf-hud. Victoria: `GANADOR`. Derrota: `ELIMINADO` en el panel y la victoria de otro, o `EMPATE`. Pausa y reinicio: Esc o Start abre `MatchMenu`, que en partida local pausa el juego, y `Reiniciar ronda` vuelve a empezar la ronda | RF-04, RF-13 a RF-16, RF-27, RF-36, RF-55; RF-06, RF-07 | CP-16, CP-17, CP-38, CP-67; CP-07, CP-08 | Implementado |
| Historia implementada | La introducción muda plantea el conflicto: cae la corona y empieza la pelea. El fondo del tema Jefes dibuja las siluetas de los cuatro guardianes. La corona va sobre la cabeza del ganador anterior. La ceremonia de la corona cierra cada partida con ganador | RF-39, RF-40, RF-41 | CP-42, CP-43, CP-44 | Implementado |

Nota. La introducción sale la primera vez que se abre el juego, no al empezar cada nivel (`progress/intro_seen`). Para
mostrarla otra vez se pone `intro_seen = 0` en la sección `[progress]` de `user://settings.cfg`. Además de la Tabla 3,
la guía (sección 4) pide menú principal (la sala y `LobbyMenu`, 2.6), pantalla de créditos (`CreditsScreen`, 2.6) y
flujo completo de pantallas (@fig:flujo-pantallas). Las pruebas citadas corren en el gate de la versión 1.0.0
(capítulo 6).

### 2.5.4 Progresión

No hay desbloqueo de niveles ni de personajes. Los 60 niveles y los cuatro colores, cada uno con su habilidad, están
disponibles desde la primera partida; la variedad sale de la rotación (2.5.2). La progresión que hay es narrativa y
muda, en la línea del referente *Untitled Goose Game* (House House, 2019):

- **Corona.** El ganador de una partida lleva la corona en la sala y en la partida siguiente. Con `EMPATE` nadie la
  lleva (RN-19, RF-40).
- **Final oculto.** `LoreProgress` (`src/lobby/lore_progress.gd`) cuenta las victorias de los jugadores de este PC y las
  guarda en `wins`, sección `[progress]` de `user://settings.cfg`. En partida local cuentan todas las que tienen
  ganador; en red, solo si gana un jugador de este PC. Un empate o una partida cerrada a mano no cuentan (RN-18). Tras
  la décima victoria, la siguiente vez que se vuelve a la sala se ve el final oculto `EndingOverlay` (15 s, mudo), se
  guarda `ending_seen` y aparece en la sala local una corona sin rótulo que lo repite al golpearla (RF-42, CP-45). Como
  las partidas se encadenan, eso ocurre al salir con `Salir al lobby`. Para enseñarlo sin jugar diez partidas basta con
  poner `wins = 9` en ese archivo, ganar una partida y volver a la sala.
- **Partidas encadenadas.** Tras los resultados, la partida siguiente empieza sola en el nivel que toca según la caja
  `NIVEL`, con los mismos jugadores, la corona sobre el último ganador y cada jugador en el punto de aparición libre
  más cerca de donde quedó (RF-57, RN-22, ADR-017).

No hay botón `Continuar` ni progreso de niveles guardado: no hay una partida en curso que continuar ni niveles que
desbloquear (desviaciones D-04 y D-05, 1.9). Lo que el juego guarda entre sesiones es el progreso narrativo (`wins`,
`intro_seen` y `ending_seen`) y los ajustes (4.5).

\newpage

## 2.6 Interfaz y experiencia de usuario

Toda la interfaz cuelga de `src/game/main.tscn`: cada pantalla es un nodo creado por código bajo `Main/UI`; la cuenta
atrás va en `Main/FxRig/Overlay`. Todas comparten el aspecto de `UiTheme` (`src/ui/ui_theme.gd`), un `Theme` hecho por
código.

El juego no abre en un menú de botones. Abre en la sala de entrada `ArenaLobby`, una sala jugable que hace de menú
principal junto con su menú `LobbyMenu` (Esc o Start): allí se une cada jugador, se elige color y nivel y se empieza
la partida (RF-01, RF-02). `MainMenu` y el lobby de paneles `Lobby` solo salen con el argumento `--classic-menu`
(`src/game/main.gd:70-72`) y no forman parte del recorrido del jugador.

### 2.6.1 Pantallas y wireframes

Tabla: Pantallas del build {#tab:d3-pantallas}

| Pantalla (lo que pide la guía) | Clase y nodo | Cuándo se ve | Wireframe |
|---|---|---|---|
| Introducción muda | `IntroOverlay` (`Main/UI/IntroOverlay`) | La primera vez que se abre el juego | @fig:d3-wf-intro |
| Sala de entrada (menú principal) | `ArenaLobby`, `ArenaRoom` | Fase `LOBBY` | @fig:d3-wf-sala |
| Menú de la sala `MENU` (menú principal) | `LobbyMenu` (`Main/UI/LobbyMenu`) | Esc, o Start de un mando que ya maneja a un jugador, en la sala | @fig:d3-wf-menu-principal |
| Opciones `OPCIONES` | `Options` (nodo `OptionsScreen`) | Desde `LobbyMenu` o `MatchMenu` | @fig:d3-wf-opciones |
| Controles `CONTROLES` | `ControlsScreen`, hija de `Options` | Fila `Controles` de Opciones | @fig:d3-wf-controles |
| Unirse por IP | `JoinOverlay` (`Main/UI/JoinOverlay`) | Golpe a la caja `UNIRSE POR IP` | @fig:d3-wf-unirse-ip |
| Jugar por internet | `CodeOverlay` (`Main/UI/CodeOverlay`) | Golpe a la caja `INTERNET` | @fig:d3-wf-internet |
| Cuenta atrás y fin de ronda | `CountdownOverlay` (`Main/FxRig/Overlay`) | `COUNTDOWN`, inicio de `PLAYING` y `ROUND_END` | @fig:d3-wf-cuenta-atras |
| HUD | `Hud` (`Main/UI/Hud`), `AbilityHudView`, `AmmoHud`, `EmptyGunMarker`, `DebugOverlay` | `COUNTDOWN`, `PLAYING` y `ROUND_END` | @fig:d3-wf-hud |
| Menú de la partida (pausa en partida local) | `MatchMenu` (`Main/UI/MatchMenu`) | Esc o Start en la partida | @fig:d3-wf-menu-partida |
| Resultados (victoria y derrota) | `ResultsOverlay` (`Main/UI/ResultsOverlay`) con `CrownCeremony` | `MATCH_END`, antes de la partida siguiente o de volver a la sala | @fig:d3-wf-resultados |
| Final oculto | `EndingOverlay` (`Main/UI/EndingOverlay`) | Al volver a la sala tras la décima victoria de este PC | @fig:d3-wf-final |
| Panel de análisis | `AnalysisPanel` (`Main/UI/AnalysisPanel`) | F2, en cualquier pantalla | @fig:d3-wf-panel-f2 |
| Datos de red | `NetDebugOverlay` (`Main/UI/NetDebugOverlay`) | F3, en cualquier pantalla | Sin wireframe: texto de depuración (RF-49) |
| Créditos `CREDITOS` | `CreditsScreen`, hija de `LobbyMenu` | `LobbyMenu` > `Creditos` | @fig:d3-wf-creditos |

Nota. Nombres de nodo: `name` de cada clase en `src/ui/`, `src/lobby/` y `src/fx/fx_rig.gd:188`. Cuándo se ve cada una:
`src/game/main.gd` y `src/lobby/arena_lobby.gd`. Los wireframes reproducen los textos del código, sin tildes como en el
juego. Los nombres, cifras y valores que no son textos fijos son ejemplos.

![Wireframe de la sala de entrada (ArenaLobby): salas LOCAL y ONLINE](../diagramas/wf_sala.png){#fig:d3-wf-sala}

Nota. Los rótulos grandes y apagados forman parte del fondo de cada sala y cambian según el estado: con un jugador,
`FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`; con dos o más, `ELIMINA A UN AMIGO PARA EMPEZAR` / `PEGALE HASTA EL 50 %`;
al empezar, `ELIMINADO` / `EMPIEZA LA PARTIDA` (`src/lobby/arena_lobby.gd:111-162`, `:793-846`). Las salas se unen por
una puerta (`LobbyDoor`) que se abre empujándola. Fuente: `docs/diagramas/wf_sala.puml` (DIAG-25).

![Wireframe del menú de la sala (LobbyMenu)](../diagramas/wf_menu_principal.png){#fig:d3-wf-menu-principal}

Nota. Textos de `src/lobby/lobby_menu.gd:37-51`. Entradas: `Seguir`, `Opciones`, `Creditos` (sub-fase P2, debajo de
`Opciones`; RF-11), `Salir de la sala`, `Cerrar la partida` o `Salir de la partida` (solo en red) y `Salir del juego`.
El encabezado de la confirmación es siempre `SALIR DEL JUEGO` (`lobby_menu.gd:122`), también cuando se confirma cerrar
o dejar una partida en red. Fuente:
`docs/diagramas/wf_menu_principal.puml` (DIAG-26).

![Wireframe de la pantalla de opciones (Options)](../diagramas/wf_opciones.png){#fig:d3-wf-opciones}

Nota. Filas en el orden de `Settings.KEYS` más `Calibrar mando`, `Controles` y `Volver` (`src/ui/options.gd:105-118`),
con sus valores por defecto (`src/core/settings.gd:63-73`). Los porcentajes se escriben `<  N  >` y los interruptores
`Si` / `No`. Cada cambio se aplica en el acto y se guarda al salir (RF-09, CU-04). `Nombre` y `Director de armas
(anfitrion)` solo se cambian con el ratón. Fuente: `docs/diagramas/wf_opciones.puml` (DIAG-29).

![Wireframe de la pantalla de controles (ControlsScreen)](../diagramas/wf_controles.png){#fig:d3-wf-controles}

Nota. Las celdas de teclado salen del Input Map (`kb1_*`, `kb2_*`) con `KeyboardInputProvider.get_action_keys`; las del
mando, de `GamepadInputProvider.BUTTONS`; la fila `Menu`, de `MatchMenu.OPEN_KEY` y `OPEN_PAD_BUTTON`
(`src/ui/controls_screen.gd`, sub-fase P3). Debajo de la tabla, la nota `Agacharse: abajo`, `Bajar de una plataforma:
abajo + saltar` y `Golpe fuerte: mantener atacar y soltar` (constante `NOTE`). Es de solo lectura (RF-10). Desde la versión 2.0.0 cada celda pinta, además
del texto, el icono de Kenney Input Prompts de cada tecla, botón del ratón o botón del mando (`InputPrompts`,
`ControlsScreen.get_cell_icons`; RF-61); el texto queda como ayuda al pasar el ratón. El wireframe muestra la
disposición, que no cambió. La tabla de controles completa está en @tab:controles y el Input Map en @tab:input-map.
Fuente: `docs/diagramas/wf_controles.puml`.

![Wireframe de los recuadros para unirse por IP (JoinOverlay)](../diagramas/wf_unirse_ip.png){#fig:d3-wf-unirse-ip}

Nota. Se abre con la dirección de `--join` (por defecto `127.0.0.1`) y el puerto 24565 (`src/lobby/join_overlay.gd:94-101`).
`Direccion` y `Puerto` son los textos de ayuda de los campos vacíos (RF-44). Fuente: `docs/diagramas/wf_unirse_ip.puml`.

![Wireframe del recuadro para jugar por internet (CodeOverlay)](../diagramas/wf_internet.png){#fig:d3-wf-internet}

Nota. `Crear partida` muestra después el código de la sala en la sala `ONLINE`; quien se une escribe ese código de
6 letras y números (RF-45). Sin la extensión EOS cargada, la caja dice `SIN EOS` / `EN ESTA BUILD` y no abre el
recuadro. Fuente: `docs/diagramas/wf_internet.puml`.

![Wireframe de la cuenta atrás y del fin de ronda (CountdownOverlay)](../diagramas/wf_cuenta_atras.png){#fig:d3-wf-cuenta-atras}

Nota. Cada texto entra grande, se encoge y se apaga (`src/ui/countdown_overlay.gd:12-29`). Durante la cuenta atrás la
entrada está bloqueada (RF-04). Fuente: `docs/diagramas/wf_cuenta_atras.puml`.

![Wireframe del HUD de la partida](../diagramas/wf_hud.png){#fig:d3-wf-hud}

Nota. Paneles de 212 × 70 px abajo y centrados, uno por jugador; reloj `m:ss` arriba en el centro, que parpadea en rojo
los últimos 10 s; % con un decimal que pasa de blanco (0) a amarillo (50), naranja (100) y rojo oscuro (150 o más) y da
un salto al cambiar (`src/ui/hud.gd:16-61`, `:91-108`). La ayuda de arriba a la izquierda es `DebugOverlay.PLAYER_HELP` y
se quita con `Ayuda en pantalla` (RF-16, RF-49). Con un arma de fuego vacía, sobre la cabeza del jugador de este PC se
lee `SIN BALAS` y debajo la tecla o el botón para lanzarla, y el contador del panel es un 0 rojo más grande
(`EmptyGunMarker`, `AmmoHud.FONT_SIZE_EMPTY`; RF-52). Fuente: `docs/diagramas/wf_hud.puml` (DIAG-27).

![Wireframe del menú de la partida (MatchMenu)](../diagramas/wf_menu_partida.png){#fig:d3-wf-menu-partida}

Nota. El menú se abre sobre el juego oscurecido y desenfocado (`MenuBlur`) y los jugadores de este PC dejan de recibir
entrada (RF-05). En partida local la partida queda en pausa y la nota dice `Partida en pausa`; en red la partida sigue y
la nota dice `En linea la partida no se pausa` (RF-06, RN-17, ADR-013). Entradas: `Seguir`, `Reiniciar ronda` (solo
anfitrión o partida local; RF-07), `Opciones` y `Salir al lobby` o, en un cliente, `Salir de la partida`. Reiniciar y
salir piden confirmar una vez: `REINICIAR` con `Si, reiniciar` y `SALIR` con `Si, salir`; el foco va a `No, seguir
jugando` (`src/ui/match_menu.gd:45-62`). Fuente: `docs/diagramas/wf_menu_partida.puml` (DIAG-28).

![Wireframe de los resultados (ResultsOverlay)](../diagramas/wf_resultados.png){#fig:d3-wf-resultados}

Nota. La victoria es la pantalla `GANADOR` con la ceremonia de la corona (`CrownCeremony`, 2,4 s, RF-40); la derrota de
cada jugador se ve antes en su panel del HUD (`ELIMINADO`) y aquí, en la victoria de otro. `EMPATE` sale cuando la
deciden las reglas sin ganador y `FIN DE LA PARTIDA` cuando se cerró a mano (`src/ui/results_overlay.gd`). A los
3000 ms empieza la partida siguiente (RF-57). La
línea pequeña de abajo es la probabilidad estimada antes del último KO (`DecisionTracker.get_results_line`, RF-48).
Fuente: `docs/diagramas/wf_resultados.puml` (DIAG-30).

![Wireframe de la introducción muda (IntroOverlay)](../diagramas/wf_intro.png){#fig:d3-wf-intro}

Nota. Escena dibujada por código, sin más texto que el título; dura 16 s de escena (unos 18,7 s reales por las dos
cámaras lentas). Los tiempos de cada momento están en `src/ui/intro_overlay.gd:59-89` (RF-39). Fuente:
`docs/diagramas/wf_intro.puml`.

![Wireframe del final oculto (EndingOverlay)](../diagramas/wf_final.png){#fig:d3-wf-final}

Nota. Escena muda de 15 s en la sala del trono; los tiempos son los de `src/ui/ending_overlay.gd:59-92` (RF-42).
Fuente: `docs/diagramas/wf_final.puml`.

![Wireframe del panel de análisis F2 (AnalysisPanel)](../diagramas/wf_panel_f2.png){#fig:d3-wf-panel-f2}

Nota. Cinco páginas que pasan con cada pulsación de F2; tras la última se cierra. Solo lee: no recibe ratón ni foco y no
para la partida (RF-48, CU-11). Títulos y notas de `src/decision/report_text.gd:15-28`. Fuente:
`docs/diagramas/wf_panel_f2.puml`.

![Wireframe de la pantalla de créditos (CreditsScreen)](../diagramas/wf_creditos.png){#fig:d3-wf-creditos}

Nota. Pantalla fija `CREDITOS`, sin animación, con cinco apartados: `Equipo` (los tres integrantes y su rol),
`Motor y bibliotecas` (Godot Engine 4.7.2, Godot Rapier Physics 2D 0.36.0, Rapier y Salva, EOSG 2.3.1, EOS SDK
1.19.1.2 y `xaudio2_9redist.dll`, cada uno con su licencia), `Fuentes` (Anton, Barlow y Open Sans, SIL Open Font
License 1.1), `Arte, musica y sonido` (los iconos de Kenney Input Prompts, CC0, y el resto generado por código) e
`Inteligencia artificial`. Las líneas de fuentes y de Kenney son de la versión 2.0.0 (sub-fases 10h y 10j). Debajo, la nota `Textos completos de las
licencias: carpeta licenses del juego y CREDITS.md` y el botón `Volver`; `Volver`, Enter, Esc o B la cierran
(`src/ui/credits_screen.gd`; RF-11, CU-10). Su contenido es el de @tab:licencias. Fuente:
`docs/diagramas/wf_creditos.puml` (DIAG-31).

### 2.6.2 Flujo de pantallas

@fig:flujo-pantallas muestra el recorrido completo: arranque, introducción, sala, partida, pausa, resultados, partida
siguiente y vuelta a la sala. @fig:d3-flujo-menus detalla los menús de la sala y los recuadros de red. @tab:d3-transiciones da el evento exacto
de cada transición y la función que la produce. Las fases de partida (`MatchState.Phase`) están en @fig:estados-juego.

![Flujo de pantallas del build](../diagramas/flujo_pantallas.png){#fig:flujo-pantallas}

Nota. Fuente: `docs/diagramas/flujo_pantallas.puml` (DIAG-17).

![Flujo de los menús de la sala y de los recuadros de red](../diagramas/flujo_menus.png){#fig:d3-flujo-menus}

Nota. Fuente: `docs/diagramas/flujo_menus.puml`.

Tabla: Transiciones entre pantallas y el evento que las produce {#tab:d3-transiciones}

| De | A | Evento | Código |
|---|---|---|---|
| Arranque | Sala `LOCAL` | Sin argumentos, `open_menu()` abre una sesión local | `main.gd` (`start_from_args`, `open_menu`) |
| Arranque | Introducción | Primera vez (`progress/intro_seen = 0`); nunca con `--scenario`, `--quick`, `--host`, `--join` ni `--no-intro` | `arena_lobby.gd:91`, `:429-447` |
| Introducción | Sala | Cualquier tecla, botón del ratón o del mando, o fin de los 16 s; guarda `intro_seen = 1` | `intro_overlay.gd:687-721`; `arena_lobby.gd:450-454` |
| Sala sin jugador | Sala con jugador | Moverse o pulsar un botón de juego en un dispositivo libre | `device_join.gd:84-111`, `:389-453` |
| Sala con jugador | Sala sin él | Mantener 0,7 s Tab (KB1), Retroceso (KB2) o Back (mando), o `LobbyMenu` > `Salir de la sala` | `device_join.gd:112-116`; `lobby_menu.gd` (`_on_leave_room`) |
| Sala | `LobbyMenu` | Esc, o Start de un mando que ya maneja a un jugador | `lobby_menu.gd` (`_unhandled_input`, `open`) |
| `LobbyMenu` | Sala | `Seguir`, Esc, B o Start | `lobby_menu.gd` (`close`) |
| `LobbyMenu` | `Options` | `Opciones` | `lobby_menu.gd` (`_on_options`) |
| `Options` | `ControlsScreen` | Fila `Controles` | `options.gd:120-123` |
| `ControlsScreen` | `Options` | `Volver`, Enter, Esc, A o B | `controls_screen.gd` (`_leave`) |
| `Options` | Menú que la abrió | `Volver`, Esc o B; guarda `user://settings.cfg` si hubo cambios | `options.gd:12-15`, `:313-323` |
| `LobbyMenu` | `CreditsScreen` | `Creditos` | `lobby_menu.gd` (`_on_credits`) |
| `CreditsScreen` | `LobbyMenu` | `Volver`, Enter, Esc o B; Start cierra todo el menú | `credits_screen.gd` (`_unhandled_input`, `_leave`); `lobby_menu.gd` (`_on_credits_closed`) |
| `LobbyMenu` | Cierre del juego | `Salir del juego` + `Si, salir` | `arena_lobby.gd:1388-1389` (`_on_quit`) |
| `LobbyMenu` | Sala local propia | `Cerrar la partida` (anfitrión en red) o `Salir de la partida` (cliente) + `Si, salir` | `arena_lobby.gd:1384-1385` |
| Sala | `JoinOverlay` / `CodeOverlay` | Golpe a la caja `UNIRSE POR IP` / `INTERNET` | `arena_lobby.gd:1038`, `:1054-1063` |
| Sala | Carga del nivel (`LOADING`) | Con 2 jugadores o más, el % de uno llega a 50 (`ELIMINATION_PERCENT`): el anfitrión lo elimina y a los 500 ms empieza la partida | `arena_lobby.gd:578-594`, `:690-721` |
| `LOADING` | `COUNTDOWN` | Todos los PC avisan `LEVEL_LOADED`, o pasan 10 000 ms | `round_flow.gd` (`_step_loading`, `_begin_countdown`) |
| `COUNTDOWN` | `PLAYING` | El reloj de red llega a `start_time_ms` (3000 ms después) | `match_state.gd:124-130` |
| `PLAYING` | `ROUND_END` | Queda un solo jugador con vidas (tras 700 ms) o se acaba el tiempo | `match_referee.gd` (`host_step`, `_host_time_out`) |
| `ROUND_END` | `MATCH_END` | A los 3000 ms | `round_flow.gd` (`round_end_ms`, `_announce_match_end`) |
| `MATCH_END` | `LOADING` de la partida siguiente | A los 3000 ms, con las partidas encadenadas y al menos 2 jugadores: el nivel siguiente, con los mismos jugadores | `round_flow.gd` (`match_end_ms`, `_can_chain`, `_chain_next_match`) |
| `MATCH_END` | Sala | A los 3000 ms, si quedan menos de 2 jugadores o se pidió volver a la sala | `round_flow.gd` (`_enter_lobby`) |
| Partida | `MatchMenu` (en partida local, en pausa) | Esc o Start de cualquier mando en `COUNTDOWN`, `PLAYING` o `ROUND_END` | `match_menu.gd` (`_unhandled_input`, `open`); `main.gd` (`_apply_pause`) |
| `MatchMenu` | Partida | `Seguir`, Esc, B o Start; en partida local la pausa se quita | `match_menu.gd` (`close`); `main.gd` (`_apply_pause`) |
| `MatchMenu` | `LOADING` de la misma ronda | `Reiniciar ronda` + `Si, reiniciar` (anfitrión o partida local): mismo nivel, todos al 0 % y con las vidas completas | `main.gd` (`_on_match_menu_restart`); `round_flow.gd` (`host_restart_round`) |
| `MatchMenu` | `MATCH_END` (1 s) y sala | `Salir al lobby` + `Si, salir` (anfitrión o partida local), aunque las partidas se encadenen | `main.gd` (`LEAVE_MATCH_END_MS`, `_on_match_menu_leave`); `round_flow.gd` (`host_end_match`) |
| `MatchMenu` | Sala local propia | `Salir de la partida` + `Si, salir` (cliente) | `main.gd` (`_on_match_menu_leave`, `leave_to_menu`) |
| Sala | Final oculto | Vuelta a `LOBBY` con la décima victoria contada (`ending_due`), o golpe a la corona sin rótulo | `lore_progress.gd:36-59`; `arena_lobby.gd:469-503` |
| Final oculto | Sala | Cualquier tecla o botón, o fin de los 15 s; guarda `ending_seen = 1` | `ending_overlay.gd:9-15`; `arena_lobby.gd:479-485` |
| Sesión de red | Sala local | Fin de sesión no pedido: el rótulo dice el motivo y `HAS VUELTO A TU SALA` | `arena_lobby.gd:156`, `:164-171`, `:672-685` |

Nota. Rutas relativas a `src/` (`src/game/`, `src/lobby/`, `src/ui/`, `src/input/`, `src/autoload/`). F2 (`AnalysisPanel`) y
F3 (`NetDebugOverlay`) se abren encima de cualquier pantalla, también con la partida en pausa, y no cambian de pantalla
(`src/input/debug_input.gd`).

### 2.6.3 Decisiones de usabilidad

#### Legibilidad

- **Una base fija.** La resolución base es 1920 × 1080 con estirado `canvas_items` y aspecto `expand`
  (`project.godot:38-43`). Los tamaños de letra de `UiTheme` son para esa base: título 112, encabezado 72, botón 52,
  fila 44, texto 34 y pista 28 (`src/ui/ui_theme.gd:61-69`). La ventana de 1280 × 720 lo ve todo a 2/3.
- **Títulos condensados.** Desde la versión 2.0.0 (sub-fase 10h) los títulos, rótulos, botones y el HUD usan Anton, y
  las ayudas y notas, Barlow SemiBold; las dos van con el juego en `assets/fonts/` (`UiTheme.get_title_font()`,
  `UiTheme.get_text_font()`), así que se ven igual en cualquier PC. Anton lleva la caja vertical ajustada para que
  los menús quepan en 1080 px. En la versión 1.0.0 los títulos pedían Impact al sistema.
- **Contraste.** Los fondos son oscuros a propósito: la luminancia del centro de la viñeta no pasa de 0,048
  (`MAX_LUMINANCE`), para que los cuatro colores de jugador tengan un contraste de 3:1 o más con cualquier punto del
  fondo (`MIN_CONTRAST`, `src/fx/backdrop_design.gd:15-26`), el umbral de WCAG para elementos gráficos y texto grande
  (World Wide Web Consortium [W3C], 2023). Lo comprueban PU-88 y `test_ui_theme.gd` (RNF-05). El botón con foco (#F0EDE6) mantiene un contraste de
  4,5:1 con su texto (#1F1F24) aun con el glow encendido, medido por el escenario `ui_style` (`ui_theme.gd:74-78`).
- **HUD de lectura rápida.** Los paneles van abajo, uno por jugador, con el % en cifras grandes, como en *Super Smash
  Bros.* (HAL Laboratory, 1999). El color del % avisa del peligro antes de leer la cifra, y
  el reloj parpadea en rojo los últimos 10 s.
- **La sala explica qué hacer.** Sus rótulos dicen el siguiente paso (`MUEVETE PARA ENTRAR`, `ELIMINA A UN AMIGO PARA
  EMPEZAR`, `PEGALE HASTA EL 50 %`) y cada menú lleva abajo su pista de teclas (`HINT`).

#### Retroalimentación visual

- **Golpes.** `HitFeel` (`src/fx/hit_feel.gd:1-38`) da chispas en el color del atacante hacia donde sale la víctima. Un
  golpe fuerte (8 % o más, sin flinch) añade una pausa de golpe de 60 a 120 ms (85 ms el golpe fuerte de 13 %), un
  destello blanco de la víctima y una sacudida de cámara regulada por `Sacudida de pantalla`. Mientras el golpe sale,
  una media luna blanca va del hombro al puño y se apaga en 0,1 s (`StrikeTrail`); cada golpe que conecta lanza
  manchas del color del golpeado que caen (`FxParticles.KIND_SPLAT`).
- **Estado del jugador.** El brazo brilla mientras se carga el golpe fuerte (`ChargeGlow`), el jugador invencible
  parpadea (`InvincibleBlink`) y el enfriamiento de la habilidad se ve en la línea del panel (`AbilityHudView`) y en un
  arco sobre la cabeza de los jugadores de este PC (`AbilityCooldownView`). Con un arma de fuego vacía, `SIN BALAS` y la
  tecla para lanzarla salen sobre la cabeza y laten con cada clic en vacío (`EmptyGunMarker`).
- **Cámara.** `CameraRig` encuadra a todos los jugadores; la cámara lenta solo llega con el KO que decide la partida
  (escala mínima 0,3, `GameFeel`; RF-50).
- **Avisos del nivel.** Cada guardián marca en rojo lo que va a alcanzar mientras avisa, y al cambiar de fase destella y
  cambia el color de sus ojos y de su aura; el láser parpadea 800 ms antes de encenderse; las paredes que aplastan
  avisan con dientes rojos que tiemblan y el hueco en rojo; la plataforma fantasma parpadea antes de irse.
- **Sala.** Las cajas saltan al golpearlas y, si se niegan, dicen por qué (`SOLO EL ANFITRION`, `NO HAY OTRO LIBRE`);
  sobre cada jugador se ve su %; un jugador remoto sin señal lleva una marca (`ConnectionMarks`).

#### Retroalimentación sonora

- Cada acción principal tiene su efecto (@tab:d3-sfx): saltar, golpear, conectar un golpe flojo o fuerte, recoger un
  arma, recibir daño de una trampa o del guardián, perder una vida, reaparecer y cerrar la ronda.
- Los menús suenan al mover el foco (`ui_move`), al aceptar (`ui_accept`) y al volver (`ui_back`).
- Los efectos se colocan a la izquierda o a la derecha según la x del mundo, con los buses de panorama de @tab:d3-buses.
  Los de las mecánicas que cambian con el reloj bajan con la distancia: suenan enteros hasta 500 px y bajan hasta -15 dB
  a 1500 px (`src/levels/traps/trap_sfx.gd:28-30`).
- La música calla en la carga, la cuenta atrás y el fin de ronda, para que se oigan los pitidos, el `go` y el
  `round_end`; nada en ella pasa de 2 kHz, para no tapar los efectos (`src/fx/music_synth.gd:14-16`).

#### Accesibilidad y control

Tabla: Opciones de accesibilidad y control del build {#tab:d3-accesibilidad}

| Necesidad | Qué ofrece el build | Dónde | Límite |
|---|---|---|---|
| Volumen | `Volumen general` (80), `Volumen de efectos` (100) y `Volumen de musica` (70), de 0 a 100 en pasos de 5, aplicados en el acto | `Options`; `Settings.apply_audio` (`src/core/settings.gd:226-238`) | — |
| Molestias por movimiento o brillo | `Sacudida de pantalla` de 0 a 100 en pasos de 10; `Brillo (glow)` Si / No | `Options`; `FxRig` | La cámara lenta del último KO no tiene ajuste |
| Parar un momento | En partida local, el menú de la partida pausa el juego y el reloj de la ronda | `MatchMenu`; `Main._apply_pause` | En red no hay pausa (RN-17) |
| Aprender los controles | `Ayuda en pantalla` (Si por defecto) con los controles de los tres dispositivos; pantalla `CONTROLES` | `DebugOverlay.PLAYER_HELP`; `ControlsScreen` | El texto de la ayuda está escrito a mano y no sale del Input Map (DT-08) |
| Jugar con mando | Todos los menús se manejan con mando (RNF-06, CP-02); `Zona muerta del mando` de 10 a 50 y `Calibrar mando` para sticks con desvío | `GamepadInputProvider`; `PadCalibration` | El código de internet necesita teclado |
| Varios jugadores en un PC | Dos teclados (KB1 con ratón) y mandos, hasta 4 jugadores | `InputRouter` (RF-47) | — |
| Reasignar teclas | No hay remapeo dentro del juego (Won't). Las teclas del teclado son acciones del Input Map (`kb1_*`, `kb2_*`) que se cambian en Project Settings (ADR-012) | `project.godot:45-138` | El mando no tiene acciones en el Input Map (DT-09) |
| Evitar errores | Salir de la partida o del juego y reiniciar la ronda piden confirmar, con el foco en la opción de quedarse | `LobbyMenu`, `MatchMenu` | — |
| Ver la pantalla | `Pantalla completa` y `Sincronizacion vertical` | `Options` | — |
| Distinguir jugadores | Cada jugador tiene color y nombre en su panel del HUD | `Hud` | No hay modo para daltonismo: los cuatro colores son fijos |

Nota. Valores por defecto de `src/core/settings.gd:63-73`; filas de `src/ui/options.gd:32-51`.

\newpage

## 2.7 Arte, audio y licencias

### 2.7.1 Estilo visual

Todo lo que se ve lo dibuja el juego por código, sin IA generativa de imagen (`CREDITS.md`). Las únicas piezas de
terceros son dos fuentes (Anton y Barlow SemiBold, SIL OFL 1.1) y los iconos de teclas y mando de Kenney (CC0), que
llegaron con la versión 2.0.0. La referencia visual son capturas de *Stick Fight: The Game*
(Landfall Games, 2017) que aportó Erick y que están fuera del repositorio; la regla es parecerse en estilo, no copiar
(`docs/ESTILO.md:3-9`).

- **Fondo:** azul marino oscuro con una viñeta fuerte, más claro en el centro y casi negro en los bordes
  (`BackdropDesign`, `Backdrop`). Cada tema tiene su matiz.
- **Personajes:** stickman fino, plano y de color saturado (`src/stickman/stickman_view.gd`). Las escenas mudas usan
  el mismo dibujo con poses de guion (`ScenePose`).
- **Geometría:** en el tema `Clasico`, bloques sólidos lisos con una línea más clara arriba y plataformas atravesables
  como un listón fino y más claro (`src/levels/level.gd:3-6`). En los otros siete temas, desde la versión 2.0.0, cada
  tema tiene su piel de plataforma dibujada por código (@tab:d3-arte-temas). La colisión es la misma en todos.
- **Interfaz:** rótulos en mayúsculas condensadas (Anton) y botones claros que crecen y brillan con el foco
  (`UiTheme`). El logo `SUPER STICK BRAWL` se dibuja en vivo con Anton y la corona (`LogoView`, `src/ui/logo_view.gd`)
  en el menú y al final de la introducción. La pantalla `CONTROLES` pinta cada tecla, botón del ratón y botón del mando
  con su icono de Kenney Input Prompts (`InputPrompts`, `src/ui/input_prompts.gd`).
- **Efectos:** partículas (`FxParticles`, cuya única textura es un disco degradado creado al arrancar): chispas, humo,
  manchas del color del golpeado y bocanadas de polvo al correr; la media luna blanca del golpe (`StrikeTrail`); y el
  glow del motor (`FxRig`).
- **Narrativa ambiental:** detrás de cada mapa de un tema, un dibujo tenue y sin texto del viaje de la corona
  (`ThemeStory`, opacidad 0,035).
- **Icono:** `icon.png`, de 256 × 256 px, lo dibuja `src/debug/icon_maker.gd`: un stickman rojo que lanza un puñetazo,
  con la corona. El `.exe` exportado no lleva icono propio (DT-05).

En la versión 1.0.0 los temas no tenían arte propio: todos usaban la misma piel lisa y el tema solo cambiaba el matiz
del fondo y el dibujo de `ThemeStory`. La versión 2.0.0 cierra la fase 10 del plan (sub-fases 10a a 10g): cada tema
con mapas tiene su piel de plataforma y su paisaje de fondo en capas con paralaje, dibujados por código, sin azar (el
mismo mapa se ve siempre igual) y oscuros a propósito, para que los colores de los jugadores mantengan el contraste
(@tab:d3-arte-temas). Lo común de los paisajes está en `ThemeScenery` (`src/fx/theme_scenery.gd`).

Tabla: Arte por tema de la versión 2.0.0 {#tab:d3-arte-temas}

| Tema (mapas) | Plataformas | Fondo | Sub-fase y commit |
|---|---|---|---|
| Bosque (10-13) | Tablones de madera a tresbolillo con vetas y musgo arriba; tabla clavada en las atravesables (`WoodSkin`) | Tres capas de pinos y árboles sobre lomas, con paralaje del 5, 10 y 18 % (`WoodsBackdrop`) | 10a, `60707fb` |
| Fábrica (35-46) | Chapa remachada (`MetalSkin`) | Nave industrial (`FactoryBackdrop`) | 10b, `49a3856` |
| Castillo (55-66) | Sillares de piedra (`StoneSkin`) | Castillo (`CastleBackdrop`) | 10c, `8f101d0` |
| Láser (100-107) | Paneles de laboratorio (`LabSkin`) | Laboratorio (`LaserBackdrop`) | 10d, `922f531` |
| Lava (130-137) | Basalto (`BasaltSkin`) | Paisaje volcánico (`LavaBackdrop`) | 10e, `081363f` |
| Halloween (145-151) | Piedra de cripta (`GraveSkin`) | Cementerio (`HalloweenBackdrop`) | 10f, `df8099d` |
| Jefes (160-163) | Plataformas del salón del trono (`ThroneSkin`) | Salón del trono (`BossBackdrop`) | 10g, `13618e1` |
| Clásico (1-5) | Sin cambios: bloques lisos | Viñeta con matiz | — (se queda plano a propósito) |

Nota. Pieles en `src/levels/skins/` y fondos en `src/fx/*_backdrop.gd`. Medido en la sub-fase de cada tema: contraste
mínimo de 3:1 entre el pecho de cada jugador y el fondo (`fx_showcase --seed=20 --level=N`) y p95 por frame entre 2,27
y 2,52 ms con 4 jugadores en el PC de referencia (`docs/STATUS.md`, cierre de la fase 10).

### 2.7.2 Paleta de colores

Tabla: Paleta de colores del juego {#tab:d3-paleta}

| Uso | Constante (archivo) | Color en el código (RGB de 0 a 1) | Hex | Muestra |
|---|---|---|---|---|
| Jugador amarillo (Blink) | `PlayerRegistry.COLORS[0]` (`src/autoload/player_registry.gd:28-33`) | (1.0, 0.85, 0.2) | #FFD933 | {bg:FFD933} |
| Jugador rojo (Embestida) | `PlayerRegistry.COLORS[1]` | (0.95, 0.3, 0.25) | #F24C40 | {bg:F24C40} |
| Jugador verde (Pisoton) | `PlayerRegistry.COLORS[2]` | (0.35, 0.85, 0.4) | #59D966 | {bg:59D966} |
| Jugador azul (Onda de choque) | `PlayerRegistry.COLORS[3]` | (0.3, 0.6, 1.0) | #4C99FF | {bg:4C99FF} |
| Corona | `Crown.COLOR` (`src/fx/crown.gd:16`) | (1.0, 0.8, 0.2) | #FFCC33 | {bg:FFCC33} |
| Banda de la corona | `Crown.COLOR_BAND` (`crown.gd:17`) | (0.86, 0.6, 0.1) | #DB991A | {bg:DB991A} |
| Fondo de la sala y de los menús (centro) | `BackdropDesign.CENTER[0]` (`src/fx/backdrop_design.gd:29`) | (0.180, 0.196, 0.227) | #2E323A | {bg:2E323A} |
| Fondo de la sala y de los menús (borde) | `BackdropDesign.EDGE[0]` (`backdrop_design.gd:37`) | (0.000, 0.020, 0.100) | #00051A | {bg:00051A} |
| Fondo Bosque (centro) | `LevelTheme.CENTER` (`src/levels/level_theme.gd:74-86`) | (0.150, 0.215, 0.185) | #26372F | {bg:26372F} |
| Fondo Fabrica (centro) | `LevelTheme.CENTER` | (0.195, 0.195, 0.205) | #323234 | {bg:323234} |
| Fondo Castillo (centro) | `LevelTheme.CENTER` | (0.190, 0.185, 0.235) | #302F3C | {bg:302F3C} |
| Fondo Laser (centro) | `LevelTheme.CENTER` | (0.215, 0.165, 0.235) | #372A3C | {bg:372A3C} |
| Fondo Lava (centro) | `LevelTheme.CENTER` | (0.245, 0.170, 0.160) | #3E2B29 | {bg:3E2B29} |
| Fondo Halloween (centro) | `LevelTheme.CENTER` | (0.205, 0.170, 0.245) | #342B3E | {bg:342B3E} |
| Fondo Jefes (centro) | `LevelTheme.CENTER` | (0.210, 0.160, 0.190) | #362930 | {bg:362930} |
| Fondo Jefes (borde) | `LevelTheme.EDGE` (`level_theme.gd:87-99`) | (0.060, 0.000, 0.050) | #0F000D | {bg:0F000D} |
| Texto de los botones | `UiTheme.COLOR_INK` (`src/ui/ui_theme.gd:72`) | (0.12, 0.12, 0.14) | #1F1F24 | {bg:1F1F24} |
| Relleno de botón | `UiTheme.COLOR_FILL` | (0.8, 0.79, 0.76) | #CCC9C2 | {bg:CCC9C2} |
| Relleno de botón con foco; texto sobre fondo oscuro | `COLOR_FILL_FOCUS`, `COLOR_TEXT` | (0.94, 0.93, 0.9) | #F0EDE6 | {bg:F0EDE6} |
| Botón pulsado | `COLOR_FILL_PRESSED` | (1.0, 0.85, 0.36) | #FFD95C | {bg:FFD95C} |
| Títulos | `COLOR_TITLE` | (1.0, 0.99, 0.95) | #FFFCF2 | {bg:FFFCF2} |
| Texto apagado | `COLOR_TEXT_DIM` | (0.64, 0.66, 0.72) | #A3A8B8 | {bg:A3A8B8} |
| Avisos | `COLOR_NOTE` | (1.0, 0.72, 0.3) | #FFB84C | {bg:FFB84C} |
| Valores y acento | `COLOR_ACCENT` | (1.0, 0.85, 0.2) | #FFD933 | {bg:FFD933} |
| Rótulos del fondo de la sala | `COLOR_BACKDROP_TEXT` (`ui_theme.gd:88`) | (0.25, 0.26, 0.3) | #40424C | {bg:40424C} |
| Paneles de menú (alfa 0,62) | `COLOR_PANEL` (`ui_theme.gd:91`) | (0.03, 0.05, 0.1) | #080D1A | {bg:080D1A} |
| % del HUD a 0, 50, 100 y 150 o más | `Hud.PERCENT_COLORS` (`src/ui/hud.gd:56-61`) | (0.96, 0.96, 0.93); (1.0, 0.86, 0.25); (1.0, 0.52, 0.14); (0.8, 0.1, 0.08) | #F5F5ED, #FFDB40, #FF8524, #CC1A14 | {bg:FF8524} |
| Reloj en los últimos 10 s | `Hud.COLOR_TIMER_WARNING` (`hud.gd:52`) | (1.0, 0.3, 0.22) | #FF4C38 | {bg:FF4C38} |
| Piedra del Portero | `BossDoorkeeper.STONE` (`src/levels/mechanics/boss_doorkeeper.gd:22`) | (0.36, 0.37, 0.41) | #5C5E69 | {bg:5C5E69} |
| Ojos del Portero al avisar | `BossDoorkeeper.EYES` (`boss_doorkeeper.gd:24`) | (1.0, 0.55, 0.2) | #FF8C33 | {bg:FF8C33} |
| Ondas del Portero (alfa 0,85) | `BossDoorkeeper.WAVE` (`boss_doorkeeper.gd:25`) | (0.85, 0.82, 0.7) | #D9D1B2 | {bg:D9D1B2} |
| Estrellas del mareo | `MechBoss.COLOR_STAR` (`src/levels/mechanics/mech_boss.gd:19`) | (1.0, 0.92, 0.4) | #FFEB66 | {bg:FFEB66} |
| Lava | `TrapLava.COLOR_BODY` (`src/levels/traps/trap_lava.gd:12`) | (0.95, 0.36, 0.07) | #F25C12 | {bg:F25C12} |

Nota. El hex es cada canal × 255, redondeado, como `Color.to_html()` de Godot. La columna Muestra de la fila del HUD
enseña solo el color de 100 %. Hay colores por encima de 1, como el núcleo del láser `TrapLaser.COLOR_CORE`
(1.5, 0.4, 0.5) (`src/levels/traps/trap_laser.gd:30`): con HDR 2D se ven más brillantes que el blanco y el glow los
hace resplandecer, así que no tienen hex. Los colores de los demás temas y de las piezas están en `level_theme.gd:74-99`
y en las constantes `COLOR_*` de cada script.

### 2.7.3 Resolución y tratamiento

Tabla: Resolución y tratamiento de la imagen {#tab:d3-render}

| Ajuste | Valor | Fuente |
|---|---|---|
| Resolución base | 1920 × 1080 (`window/size/viewport_width` y `viewport_height`) | `project.godot:38-39` |
| Ventana al abrir | 1280 × 720 | `project.godot:40-41` |
| Estirado | `canvas_items`, aspecto `expand` | `project.godot:42-43` |
| Renderizador | Forward Plus (`config/features`), con `d3d12` en Windows | `project.godot:19`, `:163` |
| HDR 2D | `viewport/hdr_2d=true` | `project.godot:164` |
| Antialiasing | `anti_aliasing/quality/msaa_2d=2` (MSAA 4×) | `project.godot:165` |
| Glow | `WorldEnvironment` con fondo de canvas; resplandece lo que pasa de 0,5 (`GLOW_THRESHOLD`) con intensidad 0,7 (`GLOW_INTENSITY`); se apaga con `Brillo (glow)` o con `--no-glow` | `src/fx/fx_rig.gd:38-49` |
| Texturas | No hay: todo es dibujo vectorial por código, suavizado con MSAA | `CREDITS.md` |
| Fuentes | Títulos, botones y HUD: Anton (`assets/fonts/Anton-Regular.ttf`); ayudas y notas: Barlow SemiBold (`assets/fonts/Barlow-SemiBold.ttf`); datos de depuración: la fuente por defecto de Godot (Open Sans) | `UiTheme.get_title_font()`, `UiTheme.get_text_font()` (`src/ui/ui_theme.gd`) |

### 2.7.4 Dirección de audio

Toda la música y los efectos los genera el juego al arrancar, con código del proyecto: no hay archivos de audio
(`CREDITS.md`). Solo hay dos reproductores: `Main/MusicPlayer` (un `AudioStreamPlayer`) y
`Main/SfxPlayer` (12 `AudioStreamPlayer`). No se usa `AudioStreamPlayer2D` ni `AudioStreamPlayer3D`; el lado de cada
sonido lo dan los buses de panorama.

Tabla: Buses de audio {#tab:d3-buses}

| Bus | Envía a | Efectos | Nodos y escenas que lo usan | Control en opciones (por defecto) | Requisito |
|---|---|---|---|---|---|
| `Master` | — | Ninguno | Todo el audio | `Volumen general` (80) | RF-09, RF-37, RF-38 |
| `SFX` | `Master` | Ninguno | Las 12 voces `AudioStreamPlayer` de `Main/SfxPlayer` (60 efectos) | `Volumen de efectos` (100) | RF-38 |
| `Music` | `Master` | Ninguno | `Main/MusicPlayer/Voice` (`AudioStreamPlayer`) | `Volumen de musica` (70) | RF-37 |
| `SFX_L2`, `SFX_L1`, `SFX_R1`, `SFX_R2` | `SFX` | `AudioEffectPanner` (panorama -0,6, -0,3, 0,3 y 0,6) | Voces de `Main/SfxPlayer` cuando el sonido cae a la izquierda o a la derecha | Los sigue el volumen de efectos | RF-38 |

Nota. `Master`, `SFX` y `Music` están en `default_bus_layout.tres`; los cuatro de panorama los crea `SfxPlayer` al
arrancar (`src/fx/sfx_player.gd:6-9`, `:48`, `:344-353`). Los volúmenes son enteros de 0 a 100 en amplitud lineal; los
deslizadores de `OPCIONES` los aplican con `AudioServer.set_bus_volume_db()` después de convertirlos con
`linear_to_db()` (`Settings.apply_audio` y `Settings.volume_to_db`, `src/core/settings.gd`): 100 = 0 dB, 50 = -6 dB y
0 = bus en silencio. La guía del parcial final llama `Musica` al bus de música; en el proyecto se llama `Music`
(desviación D-07, 1.9).

Tabla: Pistas de música {#tab:d3-musica}

| Pista (`StringName`) | Cuándo suena | Cómo es | Duración del bucle |
|---|---|---|---|
| `lobby` (`MusicSynth.LOBBY`) | Fase `LOBBY`: la sala, sus menús, la intro y el final oculto; y fase `MATCH_END`: los resultados | La menor, 60 pulsos por minuto; colchón Am, F, C, G, bajo largo y notas sueltas agudas | 16 s |
| `play` (`MusicSynth.PLAY`) | Fase `PLAYING`: la ronda | Re menor, 90 pulsos por minuto; colchón Dm, Bb, F, C, bajo corto de tres golpes, latido grave en los pulsos 1 y 3 y arpegio lento | 21,3 s |
| Ninguna | `LOADING`, `COUNTDOWN` y `ROUND_END` | Silencio, para oír los pitidos, el `go` y el `round_end` | — |

Nota. `MusicSynth` (`src/fx/music_synth.gd:1-38`) genera las dos pistas con senos a 11 025 Hz, sin azar, en un hilo al
arrancar. `MusicPlayer.track_for_phase` (`src/fx/music_player.gd:76-82`) elige la pista; los cambios son fundidos de
0,8 s de salida y 1,5 s de entrada (RF-37, HU-36).

Tabla: Efectos de sonido por acción {#tab:d3-sfx}

| Acción | Efecto (`StringName`) | Cuándo suena | Quién lo pide |
|---|---|---|---|
| Salto | `jump` | Salto desde el suelo | Señal `Stickman.jumped` → `SfxPlayer._on_jumped` (`sfx_player.gd:504-505`) |
| Doble salto | `air_jump` | Salto en el aire | Igual |
| Aterrizaje | `land` | Tras 12 ticks o más en el aire cayendo a 150 px/s o más | `SfxPlayer` |
| Golpe lanzado | `punch_whoosh` (-12 dB); con espada o lanza, `sword_swing` o `spear_thrust` (-3 dB) | Al soltar el ataque, conecte o no | `HitFeel` |
| Golpe flojo que conecta | `hit_light` | Daño por debajo de 8 % o flinch | `HitFeel` |
| Golpe fuerte que conecta | `hit_heavy` | Daño de 8 % o más sin flinch; también la explosión de un barril | `HitFeel`, `PropAuthority` |
| Recoger arma | `weapon_pick` | Un jugador coge un arma suelta | `WeaponAuthority` |
| Lanzar y soltar arma | `weapon_throw`, `weapon_drop` | Se lanza un arma; un arma cae al suelo | `WeaponAuthority` |
| Disparar | `pistol_shot` y 13 `shot_*` (uno por familia de arma); `bouncer_ping` en cada rebote; `pistol_click` sin munición | Cada disparo | `WeaponAuthority` |
| Lanzadores y explosiones | `rocket_launch`, `grenade_launch`, `thruster_launch`, `grenade_bounce`, `thruster_stick`, `thruster_push`, `explosion_big`, `explosion_small` | Lanzar, rebotar, pegarse, empujar y explotar | `ProjectileAuthority` |
| Daño de una trampa o del guardián | `trap_spikes`, `trap_lava`, `trap_saw`, `trap_laser_hit`, `trap_pendulum_hit`, `trap_boss_hit` | La trampa o el guardián golpea a un jugador | `HitFeel` (`SfxTraps.get_hit_sound`) |
| Cambio de fase de un guardián | `trap_boss_roar` | El guardián pasa a la fase 2 o a la fase 3 | `TrapSfx` |
| Aviso de una mecánica | `trap_laser_on`, `trap_ghost_warn`, `trap_crush`, `trap_pendulum_whoosh` | El láser se enciende, la plataforma fantasma avisa, las paredes se cierran, el péndulo pasa cerca | `TrapSfx` |
| Cajas rompibles | `trap_crate_hit`, `trap_crate_break` | Golpear o romper una caja | `CrateAuthority` |
| Guardián golpeado | `ui_move`; `ui_back` al marearlo | Un golpe le quita aguante; el que lo deja a 0 | `PropAuthority` |
| Habilidades | `ability_dash`, `ability_blink`, `ability_stomp`, `ability_wave` | Embestida, Blink (al llegar), Pisotón (al aterrizar) y Onda de choque | `AbilityFx` |
| KO (pérdida de una vida) | `ko` | Un jugador sale de la zona de muerte en plena ronda; también en la sala | `SfxPlayer`, `ArenaLobby` |
| Reaparición | `respawn` | Reaparecer en plena ronda o aparecer en la sala | `SfxPlayer`, `ArenaLobby` |
| Cuenta atrás | `countdown_beep` | A -3, -2 y -1 s del inicio | `SfxPlayer` |
| Inicio de la ronda | `go` | Entrada en `PLAYING` | `SfxPlayer` |
| Fin de ronda (victoria o derrota) | `round_end` | Entrada en `ROUND_END`; también el título de la intro | `SfxPlayer`, `IntroOverlay.IntroScene` |
| Interfaz | `ui_move`, `ui_accept`, `ui_back` | Mover el foco o cambiar un valor; pulsar un botón o entrar un jugador; volver, salir un jugador o negarse una caja | `SfxPlayer`, `ArenaLobby` |

Nota. Todos los suena `Main/SfxPlayer` por una de sus 12 voces (`Voice0` … `Voice11`, `AudioStreamPlayer` en el bus
`SFX`; `src/fx/sfx_player.gd`). Son 60 recetas: 16 en `SfxLibrary` (`src/fx/sfx_library.gd:7-22`), 27 en `SfxGuns`
(`src/fx/sfx_guns.gd:24-50`), 13 en `SfxTraps` (`src/fx/sfx_traps.gd:24-36`) y 4 en `AbilitySfx`
(`src/abilities/ability_sfx.gd:8-11`). `play.cmd --sfx-demo` los reproduce todos con su nombre en pantalla. No tienen
sonido propio el escudo, las cajas físicas, los pilares, las plataformas móviles ni la cinta, y no hay un sonido de
victoria de la partida distinto de `round_end`: en `MATCH_END` solo cambia la música (RF-38, HU-37). Las pruebas miden
cada sonido por código (pico, duración y espectro) y comprueban qué efecto se pide en cada acción (`sc_sfx`).

### 2.7.5 Recursos y licencias

@tab:licencias registra cada recurso de terceros que usa el proyecto y marca como propios los que hizo el equipo. Se
respeta la licencia del propio motor (Godot Engine, s. f.-a). Las licencias MIT de Godot, Godot Rapier Physics, EOSG y
GUT exigen conservar el aviso de copyright y el texto de la licencia; la Apache 2.0 de rapier y salva exige además
conservar sus avisos de atribución (Apache Software Foundation, 2004); la SIL OFL 1.1 de Open Sans, Anton y Barlow exige
conservar el aviso y la licencia al redistribuir la fuente (SIL International, 2007), y la CC0 de los iconos de Kenney no
exige atribución, aunque se da igual. La atribución se da en tres sitios: la
pantalla `CREDITOS` del juego (`CreditsScreen`, RF-11), la carpeta `licenses` del zip y `CREDITS.md`.

Tabla: Recursos y licencias {#tab:licencias}

| Recurso (ruta en el proyecto) | Tipo | Autor | Fuente (URL) | Licencia | Atribución exigida y dónde se da |
|---|---|---|---|---|---|
| Godot Engine 4.7.2-stable (el runtime del `.exe` exportado; editor en `.tools\godot\`, fuera del repo) | Motor | Juan Linietsky, Ariel Manzur y colaboradores de Godot Engine | https://godotengine.org/license | MIT | Aviso de copyright y licencia: pantalla `CREDITOS` y `licenses/godot-LICENSE.txt` en el zip (`tools/export.ps1`) |
| Godot Rapier Physics 2D 0.36.0 (`addons/godot-rapier2d/`; va en el build como `libgodot_rapier.windows.x86_64-pc-windows-msvc.dll`) | Extensión de física | Fabrice Cipolla, Sp3ctralCat y Dragos Daian (appsinacup, s. f.) | https://github.com/appsinacup/godot-rapier-physics | MIT (`addons/godot-rapier2d/LICENSE`) | Aviso MIT: pantalla `CREDITOS` y `licenses/godot-rapier2d-LICENSE.txt` en el zip |
| rapier, dentro de la DLL de Godot Rapier (`THIRDPARTY.txt:49-63`) | Biblioteca de física | Sébastien Crozet (Dimforge, s. f.-a) | https://github.com/dimforge/rapier | Apache 2.0 | Aviso de copyright y licencia Apache 2.0: pantalla `CREDITOS`, `licenses/godot-rapier2d-THIRDPARTY.txt` en el zip y `CREDITS.md` |
| salva, dentro de la DLL de Godot Rapier (`THIRDPARTY.txt:87-90`) | Biblioteca de fluidos | Dimforge (s. f.-b) | https://github.com/dimforge/salva | Apache 2.0 | Igual que rapier |
| godot-cpp y Godot Jolt, dentro de la DLL de Godot Rapier (`THIRDPARTY.txt:26-47`, `:66-85`) | Bibliotecas | Colaboradores de Godot Engine y Mikael Hermansson; Mikael Hermansson y colaboradores de Godot Jolt | https://github.com/godotengine/godot-cpp; https://github.com/godot-jolt/godot-jolt | MIT | Aviso MIT: `licenses/godot-rapier2d-THIRDPARTY.txt` en el zip |
| EOSG 2.3.1 (`addons/epic-online-services-godot/`; va en el build como `libeosg.windows.template_release.x86_64.dll`) | Extensión de red por internet | Delano Lourenco (3ddelano) (Lourenco, s. f.) | https://github.com/3ddelano/epic-online-services-godot | MIT (`LICENSE.md`) | Aviso MIT: pantalla `CREDITOS` y `licenses/eosg-LICENSE.txt` en el zip |
| EOS SDK 1.19.1.2 (`addons/epic-online-services-godot/bin/windows/EOSSDK-Win64-Shipping.dll`) | Biblioteca de servicios en línea | Epic Games (Epic Games, s. f.) | https://dev.epicgames.com/docs | Licencia del EOS SDK de Epic, aceptada al crear la organización en el Epic Developer Portal | Nombre del SDK, de Epic Games y de su licencia: pantalla `CREDITOS` y `CREDITS.md` |
| `xaudio2_9redist.dll` (`addons/epic-online-services-godot/bin/windows/x64/`) | Biblioteca redistribuible | Microsoft (viene con el EOS SDK) | — | Redistribuible del EOS SDK | Nombre y autor: pantalla `CREDITOS` y `CREDITS.md` |
| Open Sans (fuente por defecto de Godot, dentro del motor) | Fuente | The Open Sans Project Authors (2020) | https://github.com/googlefonts/opensans | SIL OFL 1.1 | Aviso de copyright y licencia: pantalla `CREDITOS` |
| Anton 2.116 (`assets/fonts/Anton-Regular.ttf`, con la caja vertical ajustada; va en el build) | Fuente | The Anton Project Authors (2020) | https://github.com/googlefonts/AntonFont | SIL OFL 1.1 (`licenses/OFL-Anton.txt`) | Aviso y licencia: pantalla `CREDITOS`, `licenses/OFL-Anton.txt` en el zip y `CREDITS.md` |
| Barlow SemiBold 1.408 (`assets/fonts/Barlow-SemiBold.ttf`; va en el build) | Fuente | The Barlow Project Authors (2017) | https://github.com/jpt/barlow | SIL OFL 1.1 (`licenses/OFL-Barlow.txt`) | Aviso y licencia: pantalla `CREDITOS`, `licenses/OFL-Barlow.txt` en el zip y `CREDITS.md` |
| Kenney Input Prompts 1.5A, 27 iconos juntos en `assets/ui/input_prompts.png` (va en el build) | Imágenes | Kenney (www.kenney.nl) | https://kenney.nl/assets/input-prompts | CC0 1.0 (`licenses/Kenney-Input-Prompts.txt`) | No exige; se cita en la pantalla `CREDITOS`, en `CREDITS.md` y con la licencia en el zip |
| GUT 9.7.1 (`addons/gut/`) | Pruebas unitarias (solo desarrollo) | Tom "Butch" Wesley (Bitwes, s. f.) | https://github.com/bitwes/Gut | MIT (`addons/gut/LICENSE.md`) | No va en el build (`exclude_filter`, `export_presets.cfg:11`); se cita en `CREDITS.md` y en `README.md` |
| Fuentes de GUT (`addons/gut/fonts/*.ttf`: Anonymous Pro, Courier Prime y Lobster Two) | Fuentes (solo desarrollo) | Mark Simonson (Anonymous Pro, `OFL.txt:1`) y los autores de Courier Prime y Lobster Two, distribuidas con GUT | — | SIL OFL 1.1 (`addons/gut/fonts/OFL.txt`) | No van en el build; se citan en `CREDITS.md` |
| Iconos de editor de Godot Rapier (`addons/godot-rapier2d/logo_square_2d.png`, `Radial2D.svg`, `icons/*.svg`) | Imágenes del editor | Autores de Godot Rapier Physics | https://github.com/appsinacup/godot-rapier-physics | MIT | Las cubre el aviso MIT del addon. El juego no los muestra |
| Efectos de sonido (60): `src/fx/sfx_library.gd`, `sfx_guns.gd`, `sfx_traps.gd`, `src/abilities/ability_sfx.gd`, con el sintetizador `src/fx/sfx_synth.gd` | Audio | **Propio**: Erick Ocampo, generado por código | https://github.com/KENSHIN11083012/stick-brawl | — | Se declara como propio en la pantalla `CREDITOS` y en `CREDITS.md` |
| Música (2 pistas): `src/fx/music_synth.gd` | Audio | **Propio**: Erick Ocampo, generada por código | Igual | — | Igual |
| Gráficos: stickmen, plataformas y sus pieles por tema, fondos y paisajes, trampas, guardianes, corona, efectos, escenas mudas, logo, siluetas de armas e interfaz (`src/stickman/stickman_view.gd`, `src/levels/`, `src/levels/skins/`, `src/fx/`, `src/ui/`) | Gráficos | **Propio**: Erick Ocampo, dibujo por código | Igual | — | Igual |
| Icono `icon.png` (lo genera `src/debug/icon_maker.gd`) | Imagen | **Propio**: generado por código | Igual | — | Igual |
| Mapas (`data/maps/**/*.tres`, `src/levels/level_0N.tscn`) | Datos de niveles | **Propio**: Erick Ocampo | Igual | — | No exige |
| Código fuente (`src/`, `tests/`, `tools/`) | Código | **Propio**: Erick Ocampo, con asistencia de IA (2.7.6) | Igual | — | Declaración de IA en 2.7.6, en la pantalla `CREDITOS` y en `README.md` |
| Uso de IA generativa en recursos | — | — | — | — | Ninguno: arte, sonido, música e icono se generan con código del proyecto, sin IA generativa (`CREDITS.md`) |

Nota. Licencias y autores tomados de `CREDITS.md`, de los archivos `LICENSE` de cada addon, de
`addons/godot-rapier2d/THIRDPARTY.txt`, de `VERSIONS.md` y del aviso de copyright que lleva Godot 4.7.2 (Open Sans:
"2020, The Open Sans Project Authors"). Los textos de la pantalla `CREDITOS` son los de `src/ui/credits_screen.gd`
(constante `LINES`); `tools/export.ps1` copia al zip las licencias de Godot, Godot Rapier Physics (con su
`THIRDPARTY.txt`), EOSG, Anton, Barlow y Kenney Input Prompts en la carpeta `licenses`. Ninguna licencia queda por
confirmar. Las herramientas que no van en el build (GDScript-formatter 0.27.0,
butler 15.32.0 y PlantUML 1.2025.4) no se registran como recursos.

### 2.7.6 Uso de inteligencia artificial

- **Recursos.** No se usó IA generativa para el arte, el sonido, la música ni el icono: todo se genera con código del
  proyecto (`CREDITS.md`). El plan preveía packs de Kenney, jsfxr y una herramienta de imagen con IA
  (`docs/PLAN.md:78-80`); en la versión 2.0.0 se usa un solo pack de Kenney (Input Prompts, CC0, hecho a mano por su
  autor) y ninguna herramienta de IA generativa. La introducción se hizo por código en vez de con un video generado
  (`docs/STATUS.md`, sección L1). `CREDITS.md` obliga a anotar en el mismo commit cualquier recurso generado con IA.
- **Código.** El código se escribió con asistencia de agentes de IA (Claude Code, de Anthropic; Anthropic, s. f.).
  Hasta el commit `a383a78` (2026-10-26), `main` tiene 170 commits, todos del mismo autor en git (Erick Ocampo,
  `KENSHIN11083012`): 168 llevan la línea `Co-Authored-By: Claude Opus 5.5` y 2, `Co-Authored-By: Claude Fable 5.1`
  (`git log`). Además hay 14 commits de integración, uno por pull request (#1 a #14). La regla del proyecto es que
  ningún commit entra sin el gate automático en verde (`tools/gate.ps1`: importación, reglas, formato, pruebas GUT y
  escenarios; `CLAUDE.md:31-32`); 139 de esos 170 commits llevan en su mensaje la línea `Gate:` con el resultado.
  Después de v1.0.0 hay 16 commits más con `Co-Authored-By: Claude Opus 5.5` (I5), y los dos primeros del
  2026-12-04 (`993cd7c` y `ff5a8ba`) lo declaran igual. Desde la actualización de contribuciones de ese día, por
  decisión de Erick, los commits ya no llevan esa línea; el trabajo sigue hecho con agentes de IA, como se declara
  aquí.
- **Documento.** Este documento, en sus versiones 1.0 y 2.0, lo redactaron agentes de IA a partir del repositorio,
  con las decisiones y los datos de personas aportados por Erick Ocampo. Lo generado con IA debe poder explicarlo y
  defenderlo quien lo integró (guía, sección 17.7).

\newpage

## 2.8 Game feel y pulido

El game feel es la sensación de control y de respuesta que transmite el juego. La guía del parcial final pide al
grupo de 3 al menos tres técnicas documentadas con sus parámetros (Tabla 16). El build tiene nueve, todas desde la
versión 1.0.0 (la fase 10 solo cambió el aspecto de los temas); la @tab:game-feel las recoge con los valores que
tiene el código entregado, para que se puedan comprobar en el script. Ninguna es nueva en la versión 2.0.0, así que no
cambian los requisitos que las trazan.

Tabla: Técnicas de game feel {#tab:game-feel}

| Técnica | Propósito en la experiencia | Parámetros (valor y unidad) | Script y función | Requisito | Evidencia |
|---|---|---|---|---|---|
| Tiempo de coyote | Que un salto pulsado justo después de dejar un borde siga valiendo, en lugar de perderse por un tick | `coyote_ticks` = 12 ticks (0,1 s a 120 ticks/s) | `src/stickman/jump.gd`, `update()`; valor en `data/stickman_config.tres` | RF-17 | `test_jump.gd` |
| Búfer de salto | Que un salto pulsado justo antes de tocar el suelo salga al aterrizar | `jump_buffer_ticks` = 18 ticks (0,15 s) | `src/stickman/jump.gd`, `update()`; `data/stickman_config.tres` | RF-17 | `test_jump.gd` |
| Pausa de golpe (*hit-stop*) visual | Que el impacto de un golpe fuerte se sienta: el atacante y la víctima se quedan clavados un instante | De 0,06 s con 8 % de daño a 0,12 s con 20 % o más, en línea recta (0,085 s el golpe fuerte de 13 %); solo de dibujo, la física sigue | `src/fx/hit_feel.gd`, `get_hitstop_seconds()`; `src/stickman/stickman_view.gd`, `hold_for()` | RF-50 | `test_hit_feel.gd` |
| Sacudida de cámara por trauma | Reforzar los golpes fuertes sin marear | Trauma 0,25 con 8 % de daño + 0,02 por punto de más, tope 0,5; desplazamiento máximo 28 px por el cuadrado del trauma, 22 Hz, se apaga en 0,5 s; el jugador la escala con `Sacudida de pantalla` (0 a 100) | `src/fx/hit_feel.gd`, `get_trauma()`; `src/game/camera_rig.gd`, `add_trauma()` (`CameraShake`); se aplica en `Camera2D.offset` | RF-50 | `test_camera_shake.gd`, `test_hit_feel.gd` |
| Cámara lenta del KO decisivo | Subrayar el golpe que decide la partida | Escala mínima 0,3; entrada 0,08 s, mantenida 0,55 s y salida 0,45 s | `src/autoload/game_feel.gd`, `_start()` y `_process()` (único sitio que toca `Engine.time_scale`); valores en `data/slow_motion.tres` | RF-15, RF-50 | `test_slow_motion.gd` |
| Destello de la víctima | Que se vea a quién le dio un golpe fuerte | Destello blanco de 0,05 s (6 frames a 120 fps) | `src/fx/hit_feel.gd`, `FLASH_SECONDS`, en `_on_hit_confirmed()` | RF-50 | `test_hit_feel.gd` |
| Partículas de impacto y de movimiento | Dar respuesta visual a golpes, saltos y carreras | Chispas en el color del atacante (`hit_light`, `hit_heavy`); manchas del color del golpeado: 7 por ráfaga, una ráfaga si es flojo y dos si es fuerte, vida de 1,0 a 1,4 s; polvo (4) y humo (5) al correr y aterrizar | `src/fx/fx_particles.gd`, `burst()`; `src/fx/hit_feel.gd`, `get_splat_bursts()` | RF-50, RF-54 | `test_fx_particles.gd` |
| Media luna del golpe | Que se lea la trayectoria del puño | Arco de 80° y 12 px de ancho del hombro al puño, que se apaga en 12 ticks (0,1 s) | `src/fx/strike_trail.gd`, `track()` | RF-54 | `test_strike_trail.gd` |
| Sonido diferenciado | Que el oído distinga un golpe flojo de uno fuerte y un ataque al aire | `hit_light` con daño por debajo de 8 % o flinch; `hit_heavy` con 8 % o más; silbido del puñetazo a -12 dB en cada ataque | `src/fx/hit_feel.gd`, `get_contact_sound()`; `src/fx/sfx_player.gd` | RF-38 | `test_hit_feel.gd`, `test_sfx_events.gd` |

Nota. Constantes de `src/fx/hit_feel.gd` (`HEAVY_MIN_DAMAGE`, `HITSTOP_MIN_SECONDS`, `HITSTOP_MAX_SECONDS`,
`HITSTOP_FULL_DAMAGE`, `TRAUMA_BASE`, `TRAUMA_PER_DAMAGE`, `TRAUMA_MAX`, `FLASH_SECONDS`, `WHOOSH_VOLUME_DB`), de
`CameraShake` (`MAX_OFFSET_PX`, `DECAY_SECONDS`, `FREQUENCY_HZ`), de `src/fx/fx_particles.gd` (`DUST_COUNT`,
`SMOKE_COUNT`, `SPLAT_COUNT`, `SPLAT_MIN_LIFE`, `SPLAT_MAX_LIFE`), de `src/fx/strike_trail.gd` (`FADE_TICKS`, `WIDTH`,
`SWEEP_DEGREES`) y de `data/slow_motion.tres`. La sacudida va en `Camera2D.offset`, nunca en la posición de un ancestro
del stickman (`CLAUDE.md`). La pausa de golpe es solo de dibujo para no romper la red: la física, la entrada y el reloj
de la partida siguen debajo (ADR-013 explica por qué `Engine.time_scale` queda reservado a `GameFeel`).

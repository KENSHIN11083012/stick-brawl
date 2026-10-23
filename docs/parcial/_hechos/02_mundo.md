# 02 — Mundo: niveles, trampas, jefes, narrativa, arte, audio y licencias (inventario A1b)

Hechos sacados del repositorio para el GDD (secciones 9.2, 9.5 y 9.7 de la guía) y para la matriz de trazabilidad.
Todo dato lleva su fuente (`ruta:línea` o commit). Lo que no se puede saber del repo va como `[DESCONOCIDO: ...]`;
lo que depende de personas, como `[PENDIENTE: ...]`.

- Base: commit `76e0963` (2026-10-21, "chore(release): version 0.2.0") más los cambios sin commit de la sub-fase P3
  (Input Map del teclado: `project.godot`, `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd`,
  `tests/unit/test_input_map_actions.gd`). Ninguno de esos archivos toca lo de este inventario, salvo `project.godot`,
  del que aquí solo se citan las secciones `[application]`, `[display]`, `[layer_names]`, `[physics]` y `[rendering]`.
- Unidad de tiempo: el tick de física es de 120 por segundo (`project.godot:157`, `CLAUDE.md:52`). Para pasar ticks a
  segundos se divide entre 120 (60 ticks = 0,5 s).
- Lo que sale en este documento son nombres del código copiados tal cual: clases (`class_name`), constantes, claves
  de datos (`"kind"`), `StringName` de los sonidos y nombres que ve el jugador (`display_name`). Los nombres visibles
  van **sin tilde**, igual que en el código (p. ej. `"El salon del trono"`).
- En todo el juego hay una sola escena `.tscn` de juego, `src/game/main.tscn`, más las de los niveles hechos a mano
  (`src/levels/*.tscn`). Las demás piezas (intro, mural, ceremonia, final, trampas, jefes) son nodos que se crean
  por código. Por eso su "escena de Godot" es el nodo y el script que se indican en cada caso.

---

## 1. Niveles

### 1.1 Cómo existe un nivel

- `LevelLoader` (`src/levels/level_loader.gd`) es el único que pone y quita el nivel activo. El nivel cuelga de
  `World/LevelSlot` y se llama siempre `"Level"` (`level_loader.gd:9-10`, `:145-146`). Un nivel se pide por un número
  (`level_id`) que viaja por la red en un byte y no cambia nunca (`level_loader.gd:3-4`, `:26`).
- Hay tres clases de nivel (`level_loader.gd:4-8`, `make_level` en `:99-106`):
  1. **Escenas del tema clásico**, hechas a mano: `LEVELS` (`:33-40`). Su número es su posición en la lista.
  2. **Mapas de datos**: recursos `LevelDef` en `data/maps/<tema>/*.tres`, ids 10-199. Se construyen por código con
     `LevelBuilder.build(def)` (`:103-105`).
  3. **Niveles de prueba**: `TEST_LEVELS`, números del 200 en adelante (`:41-49`).
- Raíz de todo nivel: `Level` (`src/levels/level.gd`, `extends Node2D`). Su geometría son `StaticBody2D` con
  `CollisionShape2D` rectangulares. Los sólidos van en la capa `world_solid` y las atravesables en `world_oneway`,
  todos con máscara 0. Lleva 4 `SpawnPoint` y un `HazardAnchor` por cada trampa o mecánica (`level.gd:1-15`).
  Propiedades exportadas: `display_name` (nombre visible) y `blast_rect` (zona de muerte; por defecto
  `Rect2(-1260, -1000, 2520, 1680)`, `level.gd:64-67`).
- Un mapa de datos (`LevelDef`, `src/levels/level_def.gd`) tiene `id`, `theme`, `display_name`, `solids`, `platforms`,
  `spawns` (4), `blast_rect` (si no tiene área, se calcula con márgenes de 600 px a los lados, 700 arriba y 600 abajo:
  `level_def.gd:18-20`, `:137-145`), `pieces` (trampas y mecánicas: `"kind"`, `"rect"` y parámetros) y `weapons`.
  `weapons` está **RESERVADO**: se guarda y se valida, pero no hace nada (`level_def.gd:71-73`). Ningún mapa lo usa
  (ninguno tiene `"weapon":`).
- Las claves de `"kind"` válidas son las de `LevelDef.PIECE_KINDS` (`level_def.gd:26-48`): `spikes`, `lava`, `laser`,
  `saw`, `crates`, `platform`, `conveyor`, `ghost`, `crusher`, `pillar`, `sweep_laser`, `pendulum`, `boxes`, `barrel`,
  `ice`, `chain`, `chain_platform`, `boss_doorkeeper`, `boss_armour`, `boss_jester`, `boss_throne`. Cada una
  corresponde a un valor de `HazardAnchor.Kind` (`src/levels/hazard_anchor.gd:10-33`).

### 1.2 Temas (`LevelTheme`, `src/levels/level_theme.gd`)

Enum `LevelTheme.Id` (`:24-36`), claves `KEYS` (`:40-52`), nombres visibles `NAMES` (`:53-65`), rangos de id
`FIRST_ID`/`LAST_ID` (`:67-68`) y mapas previstos `TARGET_MAPS` ("solo informativo", `:11`, `:70`). La última columna es
lo que hay de verdad en el repo (recuento de `data/maps/<tema>/*.tres` y de `LevelLoader.LEVELS`).

| `LevelTheme.Id` | Clave | Nombre visible | Ids | Previstos | Hay en el repo |
|---|---|---|---|---|---|
| `CLASSIC` | `classic` | Clasico | 0-9 | 5 | 5 escenas de juego (1-5) + la de prueba (0) |
| `WOODS` | `woods` | Bosque | 10-19 | 4 | 4 |
| `DESERT` | `desert` | Desierto | 20-34 | 10 | **0** |
| `FACTORY` | `factory` | Fabrica | 35-54 | 12 | 12 |
| `CASTLE` | `castle` | Castillo | 55-79 | 18 | 12 |
| `WINTER` | `winter` | Invierno | 80-99 | 13 | **0** |
| `LASER` | `laser` | Laser | 100-114 | 8 | 8 |
| `WESTERN` | `western` | Oeste | 115-129 | 10 | **0** |
| `LAVA` | `lava` | Lava | 130-144 | 10 | 8 |
| `HALLOWEEN` | `halloween` | Halloween | 145-159 | 7 | 7 |
| `BOSS` | `boss` | Jefes | 160-169 | 4 | 4 |
| (prueba) | — | — | 200-254 | — | 200 y 201 |

Del aspecto de cada tema (matiz del fondo) se habla en §5.3.

**Recuento real:** 5 niveles clásicos de juego + 55 mapas de datos = **60 niveles jugables**. `docs/HANDOFF.md:68` y
`docs/ITCH.md:42` dicen "56 mapas" (5 + 51) porque se escribieron antes de que entraran los 4 mapas de Jefes (commits
`14cd0b8`, `4043c66` y `900bc8a`, 2026-10-20). `docs/MAPAS.md:219` dice aún que los jefes "no existen aun" (0 mapas).
Los temas Desierto, Invierno y Oeste existen en el código, pero **no tienen ningún mapa**, así que no salen en el
juego: `LevelCatalog.get_themes_with_levels()` solo devuelve los temas con algún nivel (`level_catalog.gd:85-90`).

### 1.3 Niveles clásicos (escenas hechas a mano)

Todos usan `src/levels/level.gd` y sus trampas son `HazardAnchor` sin `params`, es decir, con los valores por
defecto. Cuentas: `collision_layer = 1` es sólido y `collision_layer = 2` es atravesable, en cada `.tscn`.

| id (`LevelLoader`) | Escena | `display_name` | Sólidos | Atravesables | Trampas (nodo → tipo) | `blast_rect` |
|---|---|---|---|---|---|---|
| 1 `LEVEL_01` | `src/levels/level_01.tscn` | "Clasico" (`:15`) | 1 (`Floor`) | 3 (`PlatformLeft`, `PlatformRight`, `PlatformTop`) | `HazardCratesTop`, `HazardCratesLeft`, `HazardCratesRight` → `kind = 5` (CRATES, cajas rompibles) | `Rect2(-1260, -1000, 2520, 1680)` |
| 2 `LEVEL_02` | `src/levels/level_02.tscn` | "Dos islas" (`:18`) | 2 | 3 | `HazardSaw` → `kind = 4` (SAW, sierra) | `Rect2(-1360, -850, 2720, 1550)` |
| 3 `LEVEL_03` | `src/levels/level_03.tscn` | "La torre" (`:27`) | 4 | 4 | `HazardLaser` → `kind = 3` (LASER) | `Rect2(-1000, -1200, 2000, 1880)` |
| 4 `LEVEL_04` | `src/levels/level_04.tscn` | "El puente" (`:27`) | 7 | 2 | `HazardSpikesTop`, `HazardSpikesLeft`, `HazardSpikesRight` → `kind = 1` (SPIKES, pinchos) | `Rect2(-1530, -880, 3060, 1560)` |
| 5 `LEVEL_05` | `src/levels/level_05.tscn` | "Islotes" (`:21`) | 5 | 1 | `HazardLava` → `kind = 2` (LAVA) | `Rect2(-1300, -980, 2540, 1680)` |

Commits de origen: el trazado de los cinco es de `b3e9de5` (2026-10-07). Cada trampa entra en un commit propio del
2026-10-13: `63a3a3f` (nivel 04 y el marco de trampas), `ecb2eaf` (05), `9aee1c1` (02), `35d5c5a` (03) y `916f900` (01).

### 1.4 Mapas de datos (`data/maps/<tema>/*.tres`)

Columnas: id, archivo, `display_name`, número de rectángulos en `solids` y `platforms`, y piezas de `pieces` con los
parámetros que fija el mapa. Lo que no se fija toma el valor por defecto de su recurso de parámetros (§2). Ningún
mapa fija `blast_rect` ni `weapons`.

**Bosque (`woods`)** — commit `050c4b6` (2026-10-14). Sin trampas ni mecánicas.

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 10 | `woods/el_claro.tres` | El claro | 1 | 5 | — |
| 11 | `woods/la_loma.tres` | La loma | 3 | 5 | — |
| 12 | `woods/dos_orillas.tres` | Dos orillas | 4 | 3 | — |
| 13 | `woods/el_hoyo.tres` | El hoyo | 3 | 3 | — |

**Fábrica (`factory`)** — commit `cfada0c` (2026-10-14).

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 35 | `factory/la_nave.tres` | La nave | 3 | 4 | spikes |
| 36 | `factory/cinta_de_carga.tres` | Cinta de carga | 1 | 4 | conveyor(speed=-180); conveyor(speed=180) |
| 37 | `factory/el_montacargas.tres` | El montacargas | 1 | 1 | platform(travel=(0,-432), period_ms=6000, phase_ms=0); platform(ídem, phase_ms=3000) |
| 38 | `factory/la_turbina.tres` | La turbina | 2 | 3 | platform(period_ms=0, spin_period_ms=6000) |
| 39 | `factory/las_dos_cabinas.tres` | Las dos cabinas | 1 | 4 | platform(travel=(0,-312), period_ms=6000, phase_ms=0); platform(ídem, phase_ms=3000) |
| 40 | `factory/la_lanzadera.tres` | La lanzadera | 2 | 3 | platform(travel=(500,0), period_ms=6000); platform(travel=(-500,0), period_ms=6000) |
| 41 | `factory/linea_de_montaje.tres` | Linea de montaje | 1 | 2 | conveyor(150); conveyor(-150); conveyor(130) |
| 42 | `factory/la_esclusa.tres` | La esclusa | 2 | 5 | conveyor(150); laser |
| 43 | `factory/el_almacen.tres` | El almacen | 1 | 4 | crates ×6 |
| 44 | `factory/los_engranajes.tres` | Los engranajes | 3 | 1 | platform(period_ms=0, spin_period_ms=8000); platform(period_ms=0, spin_period_ms=-8000, spin_phase_ms=2000) |
| 45 | `factory/la_trituradora.tres` | La trituradora | 1 | 4 | conveyor(170); conveyor(-170); spikes |
| 46 | `factory/sala_de_maquinas.tres` | Sala de maquinas | 1 | 1 | laser; conveyor(-140); platform(travel=(0,-312), period_ms=6000, phase_ms=0); spikes |

**Castillo (`castle`)** — commit `ad8379b` (2026-10-14).

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 55 | `castle/la_muralla.tres` | La muralla | 3 | 3 | — |
| 56 | `castle/el_patio_de_armas.tres` | El patio de armas | 2 | 4 | pendulum(swing_degrees=45, period_ms=3600, ball_radius=36) |
| 57 | `castle/el_puente_levadizo.tres` | El puente levadizo | 2 | 3 | platform(travel=(500,0), period_ms=5200) |
| 58 | `castle/la_sala_del_verdugo.tres` | La sala del verdugo | 1 | 3 | crusher |
| 59 | `castle/los_dientes_del_foso.tres` | Los dientes del foso | 3 | 3 | saw ×2 |
| 60 | `castle/el_engranaje.tres` | El engranaje | 1 | 4 | platform(period_ms=0, spin_period_ms=7000) |
| 61 | `castle/las_campanas.tres` | Las campanas | 1 | 3 | pendulum(32°, 3600, r=36); pendulum(32°, 3600, phase_ms=1800, r=36) |
| 62 | `castle/el_calabozo.tres` | El calabozo | 2 | 3 | spikes ×2 |
| 63 | `castle/la_torre_del_homenaje.tres` | La torre del homenaje | 2 | 3 | platform(travel=(0,-252), period_ms=6000); platform(ídem, phase_ms=3000) |
| 64 | `castle/las_mazmorras.tres` | Las mazmorras | 3 | 3 | pendulum(40°, 3200, r=36) |
| 65 | `castle/el_puente_roto.tres` | El puente roto | 4 | 0 | platform(travel=(400,0), period_ms=6000); spikes |
| 66 | `castle/las_tres_pruebas.tres` | Las tres pruebas | 2 | 3 | crusher; saw |

**Láser (`laser`)** — commit `cfada0c` (2026-10-14).

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 100 | `laser/primera_luz.tres` | Primera luz | 1 | 3 | sweep_laser(half_angle_degrees=40, period_ms=5000) |
| 101 | `laser/tijeras.tres` | Tijeras | 1 | 4 | sweep_laser(40°, 5000, phase_ms=0); sweep_laser(40°, 5000, phase_ms=2500) |
| 102 | `laser/el_faro.tres` | El faro | 1 | 5 | sweep_laser(spin=true, period_ms=6000) |
| 103 | `laser/cuenta_atras.tres` | Cuenta atras | 1 | 5 | laser ×3 |
| 104 | `laser/cruce_a_tiempo.tres` | Cruce a tiempo | 2 | 2 | laser; platform(travel=(560,0), period_ms=8000, phase_ms=3000); platform(ídem, phase_ms=7000) |
| 105 | `laser/pozo_de_luz.tres` | Pozo de luz | 1 | 3 | sweep_laser(45°, 4500); platform(travel=(0,-392), period_ms=7000, phase_ms=0); platform(ídem, phase_ms=3500) |
| 106 | `laser/doble_filo.tres` | Doble filo | 1 | 3 | sweep_laser(50°, 5000); laser ×2 |
| 107 | `laser/travesia.tres` | Travesia | 3 | 3 | sweep_laser(50°, 5000); platform(travel=(220,0), period_ms=4000, phase_ms=0); platform(travel=(-220,0), 4000, phase_ms=2000) |

**Lava (`lava`)** — commit `ad8379b` (2026-10-14). Todos los pilares llevan `sink_depth=110, sink_speed=60, rise_speed=45`.

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 130 | `lava/el_lago_de_fuego.tres` | El lago de fuego | 3 | 3 | lava |
| 131 | `lava/pilares_de_ceniza.tres` | Pilares de ceniza | 2 | 3 | lava; pillar ×3 |
| 132 | `lava/la_caldera.tres` | La caldera | 3 | 1 | lava; pillar ×2; spikes |
| 133 | `lava/camino_de_brasas.tres` | Camino de brasas | 4 | 2 | lava; pillar; spikes |
| 134 | `lava/las_dos_columnas.tres` | Las dos columnas | 2 | 1 | lava; pillar ×3 |
| 135 | `lava/el_volcan.tres` | El volcan | 3 | 1 | lava; pillar ×4 |
| 136 | `lava/la_pasarela.tres` | La pasarela | 2 | 3 | lava; pillar; spikes ×2 |
| 137 | `lava/el_pozo_de_fuego.tres` | El pozo de fuego | 3 | 3 | lava; pillar ×2; spikes |

**Halloween (`halloween`)** — commit `050c4b6` (2026-10-14). Solo plataformas fantasma.

| id | Archivo | Nombre | Sól. | Atr. | Piezas |
|---|---|---|---|---|---|
| 145 | `halloween/la_cripta.tres` | La cripta | 3 | 1 | ghost; ghost(phase_ms=2500) ×2; ghost |
| 146 | `halloween/paso_en_falso.tres` | Paso en falso | 2 | 1 | ghost; ghost(phase_ms=2500) |
| 147 | `halloween/el_campanario.tres` | El campanario | 1 | 2 | ghost; ghost(2500) ×2; ghost |
| 148 | `halloween/fuego_fatuo.tres` | Fuego fatuo | 2 | 3 | ghost; ghost(phase_ms=1666); ghost(phase_ms=3333) |
| 149 | `halloween/la_red_de_seda.tres` | La red de seda | 3 | 2 | ghost; ghost(2500) ×2; ghost |
| 150 | `halloween/luna_nueva.tres` | Luna nueva | 3 | 2 | ghost(solid_ms=3000, gone_ms=1300); ghost(ídem, phase_ms=2600); ghost(phase_ms=1250) |
| 151 | `halloween/el_aquelarre.tres` | El aquelarre | 3 | 3 | ghost; ghost(phase_ms=2500) |

**Jefes (`boss`)** — commits `14cd0b8`, `4043c66` y `900bc8a` (2026-10-20). Un guardián por mapa, siempre en
`"rect": Rect2(-480, -400, 960, 400)` y sin parámetros: llevan los de `MechGuardian` por defecto (§3).

| id | Archivo | Nombre | Sól. | Atr. | Piezas | `spawns` |
|---|---|---|---|---|---|---|
| 160 | `boss/la_puerta_del_castillo.tres` | La puerta del castillo | 1 | 3 | boss_doorkeeper | (-940,0) (-780,0) (780,0) (940,0) |
| 161 | `boss/la_armeria.tres` | La armeria | 1 | 3 | boss_armour | (-940,0) (-780,0) (780,0) (940,0) |
| 162 | `boss/la_sala_del_bufon.tres` | La sala del bufon | 3 | 3 | boss_jester | (-940,-64) (-780,0) (780,0) (940,-64) |
| 163 | `boss/el_salon_del_trono.tres` | El salon del trono | 3 | 3 | boss_throne | (-940,-96) (-780,0) (780,0) (940,-96) |

**Ningún mapa de datos usa las mecánicas físicas** (`boxes`, `barrel`, `ice`, `chain`, `chain_platform`): solo salen
en el nivel de prueba 201 (`docs/HANDOFF.md:65-67` y §1.5).

### 1.5 Niveles de prueba

| id | Constante | Escena | `display_name` | Contenido | Cómo se llega |
|---|---|---|---|---|---|
| 0 | `LevelLoader.LEVEL_TEST` | `src/levels/level_test.tscn` | "Nivel de prueba" (`:14`) | `Floor`, `PlatformLeft`, `PlatformRight`, 4 apariciones. Sin trampas | Solo sale en el selector con `--dev` o `--scenario` (`src/game/lobby_options.gd:23`, `:50`). Nunca entra en "automático" (`level_picker.gd:80-81`). Es el nivel por defecto de `--quick` sin `--level` (`src/game/main.gd`, cabecera) |
| 200 | `LevelLoader.LEVEL_MECH` | `src/levels/level_mech.tscn` | "Mecanicas (prueba)" (`:29`) | `Shuttle`, `Lift`, `Spinner` (kind 6, PLATFORM), `Belt` (7), `Ghost` (8), `Crusher` (9), `Pillar` (10), `Sweep` (11), `Pendulum` (12) | Solo por número (`--level=200` o escenario). No sale en el selector ni en la rotación (`level_loader.gd:41-42`) |
| 201 | `LevelLoader.LEVEL_MECH2` | `src/levels/level_mech2.tscn` | "Mecanicas 2 (prueba)" (`:32`) | `QuietStack`, `Tower`, `RiderSupport`, `RiderTop`, `Field` (kind 13, BOXES); `BarrelA`-`BarrelD` (14, BARREL); `IceSlab`, `IceBlock` (15, ICE); `Hang` (17, CHAIN_PLATFORM); `LooseChain` (16, CHAIN) | Igual: `play.cmd --quick --level=201` (`docs/HANDOFF.md:67`) |

### 1.6 Catálogo y rotación

- **Catálogo:** `LevelCatalog` (`src/levels/level_catalog.gd`). Para añadir un mapa basta con dejar su `.tres` en la
  carpeta del tema; no hay lista que tocar (`:3-5`). La primera consulta lee todas las carpetas en orden de nombre de
  archivo (`_ensure_loaded`, `:99-112`; `_load_theme`, `:115-144`). Un mapa solo entra si su `theme` coincide con la
  carpeta, su `id` cae en el rango del tema y ningún otro mapa tiene ese id. Lo que no entra queda en
  `get_load_problems()`, que debe estar vacío; lo comprueba `tests/unit/test_level_catalog.gd` (`:7-9`). Los
  clásicos no están en el catálogo, pero `get_theme_levels()` y `get_playable_ids()` los incluyen (`:11-13`, `:58-81`).
- **Quién elige:** `LevelPicker` (`src/game/level_picker.gd`) convierte la elección del lobby en un número de nivel con
  `pick(choice, theme, excluded)` (`:52-63`). Solo elige el host; a los demás el nivel les llega en el evento de fase
  (`:16-17`). La elección se guarda en `LobbyOptions` (`src/game/lobby_options.gd`): `theme_choice` (por defecto
  `LevelPicker.THEME_ALL`, `:34`), `level_choice` (por defecto `LevelPicker.RANDOM`, `:31`) y `excluded_themes`
  (por defecto 0, `:36`).
- **Modos** (`level_picker.gd:7-15`, constantes `:26-34`):

| Modo | Cómo se pide | Nombre visible | Qué sale |
|---|---|---|---|
| Al azar entre todos | lista `THEME_ALL` (-1) + `RANDOM` | "Todos" + "Aleatorio" | Uno al azar entre todos los niveles de juego de los temas no excluidos. Todos tienen la misma probabilidad y **nunca repite el de la vez anterior** (`:59-61`) |
| Al azar dentro de un tema | lista = un `LevelTheme.Id` + `RANDOM` | nombre del tema + "Aleatorio" | Uno al azar del tema. Si el tema está excluido, cuenta como `THEME_ALL` |
| En orden | lista `THEME_ORDER` (-2) | "En orden" | Todos los de los temas no excluidos, uno detrás de otro por número, y vuelta a empezar (`get_next_in_order`, `:73-77`) |
| Fija | `level_choice` = un número de nivel | `display_name` del nivel | Siempre el mismo |
| Tema fuera | bit del tema en `excluded_themes` | "Fuera" (`EXCLUDED_NAME`, `:29`) | Ese tema no entra en las listas de todos. Si todo queda excluido, las exclusiones no cuentan (`:15`, `:90-93`) |

- **Orden de las listas** en el selector (`get_theme_choices`, `:142-145`): Todos, En orden y cada tema que tenga
  mapas (en el build: Clasico, Bosque, Fabrica, Castillo, Laser, Lava, Halloween, Jefes).
- **En la sala jugable** (`ArenaLobby`): la caja `"NIVEL"` (`TEXT_LEVEL`, `src/lobby/arena_lobby.gd:157`;
  `CRATE_LEVEL`, `:61`; `add_crate`, `:286`). Un golpe normal pasa a la siguiente opción de nivel
  (`request_step_map`). Un golpe fuerte (`ContentDB.ATTACK_STRONG_PUNCH`) pasa a la siguiente lista
  (`request_step_theme`; `_on_level_crate`, `:990-998`). La pista que se ve encima es "GOLPE FUERTE: OTRA LISTA"
  (`:159`). Si quien la golpea no es el host, la caja se niega (`:991-993`).
- **Semilla del azar:** `--level-seed=N`. Sin ese argumento, con `--scenario` se usa `--seed`, y en el juego normal
  sale de la hora: cada vez una serie distinta (`lobby_options.gd:21-22`).
- **Rondas:** una partida es `rounds_per_match` rondas, 1 por defecto (`src/game/round_flow.gd:17-18`, `:52`). Con 1
  ronda, cada partida nueva vuelve a llamar a `pick`.

### 1.7 Nivel propuesto como "nivel completo" (Tabla 3 de la guía)

**Propuesta: el mapa 160, "La puerta del castillo"** (`data/maps/boss/la_puerta_del_castillo.tres`, guardián
`boss_doorkeeper`). Se juega con `play.cmd --quick=2 --level=160` (`docs/STATUS.md`, sección "Lore y jefes",
"Pendiente de Erick").

Por qué este y no otro:

1. **Enemigo con comportamiento propio**: es el único tipo de mapa con uno, y este es el primero de los cuatro
   guardianes (`docs/LORE.md:65-67`). Su patrón se lee bien: levanta los brazos 800 ms antes del golpe y luego dos
   ondas corren a ras de suelo, que **se esquivan saltando**, así que el salto y los movimientos especiales sirven
   para algo (`boss_doorkeeper.gd:3-10`, `:16-21`). Tiene un estado claro de "mareado" (§3).
2. **Es el que más evidencia tiene**: el escenario de red `boss` (`src/debug/scenarios/sc_boss.gd`) se juega en el
   160 y comprueba que la onda da una vez, que cinco golpes fuertes lo marean (aguante 47, 34, 21, 8, 0), que mareado
   no da y que al pasar la hora vuelve entero (60). Casos `striker_host`, `striker_client`, `lag` y
   `striker_host_late` (`docs/STATUS.md`, L7; `tools/gate.ps1:349`, `:642-644`). Además está la prueba unitaria
   `tests/unit/test_bosses.gd`.
3. **Historia**: el fondo del tema Jefes dibuja "las siluetas de los cuatro guardianes del trono"
   (`src/fx/theme_story.gd:16`). Al abrir el juego por primera vez sale la intro, que plantea el conflicto (§4.3), y
   al acabar la partida la ceremonia de la corona cierra la ronda (§4.5).
4. **Música, física y movimientos especiales**: no dependen del mapa. Suena la pista `play` en toda ronda (§6.2), los
   stickmen son ragdolls (`Segment extends RigidBody2D`, `src/stickman/segment.gd:2`, unidos con `PinJoint2D`,
   `src/stickman/stickman_builder.gd:50-54`), las armas sueltas son `RigidBody2D` (`src/weapons/loose_weapon.gd:76`) y
   caen también en los mapas de Jefes (semillas `weapon_drops` 510 y 610 del tema Jefes, `docs/STATUS.md`, L5). Las
   balas y las explosiones también le quitan aguante al guardián (`mech_boss.gd:5-6`).

Alternativa: **163 "El salon del trono"** (`boss_throne`). Cierra mejor la narrativa, porque el Trono "es lo único del
castillo que no quiere la corona (el final del lore)" (`boss_throne.gd:6`) y el final oculto pasa en la sala del trono
(`src/ui/ending_overlay.gd:3-7`). Pero no tiene escenario de red propio, y su ataque (aplastar el centro, 260 ms) se
ve menos en un video.

Lo que le falta a **cualquier** nivel para cumplir la Tabla 3 (no es del mapa): pausa y reinicio en partida local
(`[PENDIENTE: sub-fase P1]`) y pantalla de créditos (`[PENDIENTE: sub-fase P2]`). Además, la guía pide un
`CharacterBody2D` con `move_and_slide()` y el juego no tiene ninguno: los stickmen son ragdoll, y el usuario ya decidió
aceptarlo así.

---

## 2. Trampas y mecánicas de mapa

### 2.1 Marco común

- Cada `HazardAnchor` del nivel produce un `Trap` (`src/levels/traps/trap.gd`, `extends Node2D`). Los crea
  `TrapAuthority` (`src/levels/traps/trap_authority.gd`, nodo `Main/TrapAuthority`) al cargarse el nivel, en el orden
  de los anclajes, y cuelgan del nivel (`trap_authority.gd:3-7`). La clase concreta de cada tipo se elige en el
  `match kind` de `trap_authority.gd:172-213`. El nodo de cada trampa se llama `"Trap%d"` (`trap.gd:64`).
- **Una trampa nunca mata por sí sola**: suma % y lanza, como un golpe sin atacante (`trap.gd:3-4`). Los números del
  golpe son un `AttackData` de `data/traps/*.tres` (`trap.gd:20-22`; tabla `ATTACKS`, `trap_authority.gd:106-118`).
  `cooldown_ticks` es lo que tarda la misma trampa en volver a dañar al mismo jugador. El aturdimiento de un golpe de
  trampa está topado a 36 ticks (0,3 s) (`MAX_HITSTUN_TICKS`, `trap.gd:27-31`).
- Lo que cambia con el tiempo es **función pura** de los ms de la ronda (`NetManager.now_ms() -
  MatchState.start_time_ms`). No se envía estado y nada usa azar (`trap.gd:11-14`, `:54-55`).
- Reparto en red: detecta quien simula a la víctima, valida el host y aplica el PC de la víctima. Mensaje
  `TRAP_HIT` (`trap_authority.gd:8-16`). El host descarta los avisos por estos motivos (`enum Discard`, `:47-66`):
  `MALFORMED`, `PHASE`, `NOT_OWNER`, `LIFE`, `UNKNOWN_TRAP`, `INACTIVE`, `COOLDOWN`, `INVINCIBLE`, `DISTANCE`.
- Las trampas **no** usan `Area2D` ni la capa de colisión `hazard`: la capa 12 `"hazard"` está declarada
  (`project.godot:153`; `Layers.HAZARD`, `src/core/layers.gd:21`), pero ningún script la usa (búsqueda de
  `Layers.HAZARD` en `src/`: solo aparece su definición). El contacto se calcula con geometría (`get_gap_at`,
  `trap.gd:117-119`).
- Las piezas con estado tienen autoridades propias, hijas de `TrapAuthority` (`trap_authority.gd:21-26`):
  `CrateAuthority` (cajas rompibles), `PillarAuthority` (pilares), `BoxAuthority` (cajas físicas) y `PropAuthority`
  (barriles, hielo, cadenas y guardianes).

Golpes de trampa (`data/traps/*.tres`; ids en `trap_authority.gd:93-103`):

| Archivo | `id` | `display_name` | `damage` (%) | `base_knockback` | `knockback_growth` | `angle_degrees` | `cooldown_ticks` (s) |
|---|---|---|---|---|---|---|---|
| `spikes.tres` | 40 | Pinchos | 15.0 | 60 | 60 | 60 | 60 (0,5) |
| `lava.tres` | 41 | Lava | 12.0 | 150 | 40 | 90 | 60 (0,5) |
| `saw.tres` | 42 | Sierra | 14.0 | 70 | 80 | 45 | 60 (0,5) |
| `laser.tres` | 43 | Laser | 10.0 | 45 | 50 | 25 | 30 (0,25) |
| `crusher.tres` | 44 | Paredes | 30.0 | 120 | 80 | 80 | 180 (1,5) |
| `sweep_laser.tres` | 45 | Laser de barrido | 10.0 | 120 | 50 | 30 | 30 (0,25) |
| `pendulum.tres` | 46 | Bola de pinchos | 20.0 | 110 | 100 | 35 | 60 (0,5) |
| `boss_doorkeeper.tres` | 47 | Onda del Portero | 16.0 | 100 | 90 | 70 | 90 (0,75) |
| `boss_armour.tres` | 48 | Espada de la Armadura | 14.0 | 90 | 85 | 35 | 60 (0,5) |
| `boss_jester.tres` | 49 | Bomba del Bufon | 12.0 | 110 | 80 | 80 | 60 (0,5) |
| `boss_throne.tres` | 50 | Aplastamiento del Trono | 15.0 | 120 | 80 | 55 | 60 (0,5) |

### 2.2 Las 5 trampas

| Trampa | `"kind"` / `Kind` | Clase y script | Parámetros (valor exacto) | Efecto en el jugador |
|---|---|---|---|---|
| Pinchos | `spikes` / `SPIKES` (1) | `Trap` (la clase base), `src/levels/traps/trap.gd` | Zona fija = rectángulo del anclaje, siempre activa (`is_active_at` → `true`, `trap.gd:108-109`). Dibujo: `SPIKE_WIDTH` 16, `SPIKE_BASE_HEIGHT` 8 (`:36-37`) | 15 % y lanza a 60°, hacia el lado de la trampa donde está la víctima (`trap.gd:22`) |
| Lava | `lava` / `LAVA` (2) | `TrapLava`, `src/levels/traps/trap_lava.gd` | Zona fija, siempre activa. Brillo que "respira" con `PULSE_PERIOD_MS` 3200 y `PULSE_DEPTH` 0.12 (`:18-19`) | 12 % y **lanza recto hacia arriba** (90°): quien cae rebota y puede volver a una plataforma (`:3-6`) |
| Sierra | `saw` / `SAW` (4) | `TrapSaw`, `src/levels/traps/trap_saw.gd` | Va y viene entre `TRAVEL_FROM` (0,-60) y `TRAVEL_TO` (0,150) con un coseno de `TRAVEL_PERIOD_MS` 4000 y gira una vuelta cada `SPIN_PERIOD_MS` 900 (`:14-17`). El radio es el que cabe en el anclaje | 14 % y lanza hacia fuera a 45° (`:3`) |
| Láser | `laser` / `LASER` (3) | `TrapLaser`, `src/levels/traps/trap_laser.gd` | Ciclo `OFF_MS` 2200, `WARNING_MS` 800 (línea fina que parpadea cada `BLINK_MS` 160) y `ON_MS` 1000: 4000 ms en total (`:18-23`). El primer rayo llega a los 3 s de ronda (`:8-9`). Estados `STATE_NAMES = ["off", "warning", "on"]` (`:24`) | Encendido: 10 % cada 0,25 s a quien siga dentro, y empuja fuera de la columna. Apagado no hace nada (`:3-5`) |
| Cajas rompibles | `crates` / `CRATES` (5) | `TrapCrate`, `src/levels/traps/trap_crate.gd`, con `CrateAuthority` | `MAX_TOUGHNESS` 20 (cuatro jabs de 5 o dos golpes fuertes de 13, `:16-18`), `STRIKE_MARGIN` 16 (`:21`). Cuerpo `StaticBody2D` en `world_solid` y grupo `not_level_geometry` | **No hace daño.** Es un bloque sólido: se pisa y para a quien va lanzado. Con el aguante a 0 se rompe y desaparece hasta la ronda siguiente (`:3-6`). Lo decide el host (mensajes `TRAP_STRIKE` / `TRAP_STATE`, `:8-10`) |

### 2.3 Las 8 mecánicas de mapa

`docs/HANDOFF.md:63-64` cuenta 8 mecánicas. En el código son 7 valores de `Kind`, porque la plataforma "móvil o
ascensor" y la "giratoria" son el mismo tipo `PLATFORM` con distintos `MechPath`. Cada mecánica lleva su recurso de
parámetros (`LevelDef.make_params`, `level_def.gd:78-106`); los valores de abajo son los de por defecto.

| Mecánica | `"kind"` / `Kind` | Clase (script) | Parámetros: recurso y valores por defecto | Efecto en el jugador |
|---|---|---|---|---|
| Plataforma móvil / ascensor | `platform` / `PLATFORM` (6) | `MechPlatform` (`src/levels/mechanics/mech_platform.gd`) | `MechPath` (`mech_path.gd:13-26`): `travel` (240, 0), `period_ms` 4000, `phase_ms` 0, `spin_period_ms` 0, `spin_phase_ms` 0, `swing_degrees` 0.0, `oneway` true. Un `travel` (0, -240) es un ascensor (`:12`) | No hace daño. Quien está de pie encima viaja con ella (`mech_platform.gd:3-5`). Cuerpo `AnimatableBody2D` con `sync_to_physics` (`mech_surface.gd:13-16`) |
| Plataforma giratoria | `platform` con `spin_period_ms` ≠ 0 | `MechPlatform` | `MechPath.spin_period_ms` (negativo = gira al revés, `mech_path.gd:18`). Si gira, es siempre sólida (`:24-25`) | No hace daño. Gira con quien va encima |
| Cinta transportadora | `conveyor` / `CONVEYOR` (7) | `MechConveyor` (`mech_conveyor.gd`) | `MechBelt` (`mech_belt.gd:7-9`): `speed` 140 px/s (positivo, hacia la derecha), `oneway` true. Tope `MAX_SPEED` 360 (`mech_conveyor.gd:17`) | Arrastra a velocidad constante a quien tiene encima. Corriendo en contra se avanza a la velocidad de carrera menos la de la cinta (`:3-10`). Es un `StaticBody2D` con `constant_linear_velocity` |
| Plataforma fantasma | `ghost` / `GHOST` (8) | `MechGhost` (`mech_ghost.gd`) | `MechBlink` (`mech_blink.gd:7-13`): `solid_ms` 2600, `warning_ms` 900, `gone_ms` 1500, `phase_ms` 0. Estados `["solid", "warning", "gone"]` (`mech_ghost.gd:23`). Color crema `COLOR_GHOST` (0.94, 0.9, 0.74) | No hace daño. Avisa parpadeando, desaparece y quien estaba encima cae. Luego vuelve (`:3-6`). Es atravesable (`world_oneway`) |
| Paredes que aplastan | `crusher` / `CRUSHER` (9) | `MechCrusher` (`mech_crusher.gd`) | `MechCrush` (`mech_crush.gd:7-24`): `block_width` 90, `closed_gap` 120, `crush_gap` 150, `spike_depth` 28, `open_ms` 2000, `warning_ms` 800, `close_ms` 350, `hold_ms` 500, `reopen_ms` 900, `phase_ms` 0. Estados `["open", "warning", "closing", "held", "reopening"]` (`mech_crusher.gd:26`) | A quien pilla entre los bloques le da un golpe de trampa de 30 % que lo lanza hacia arriba: **nunca muerte instantánea** (`:3-5`) |
| Pilar que se hunde | `pillar` / `PILLAR` (10) | `MechPillar` (`mech_pillar.gd`), con `PillarAuthority` | `MechSink` (`mech_sink.gd:7-14`): `sink_depth` 140, `sink_speed` 70, `rise_speed` 50, `load_delay_ms` 150, `release_delay_ms` 400. Topes `MAX_DEPTH` 2000 y `MAX_SPEED` 240 (`mech_pillar.gd:22-23`) | No hace daño. Baja mientras hay alguien encima y sube cuando no hay nadie. Es la única de estas piezas que no es función pura del reloj: lo decide el host (evento `MECH_STATE`, `:7-12`) |
| Láser de barrido | `sweep_laser` / `SWEEP_LASER` (11) | `MechSweepLaser` (`mech_sweep_laser.gd`) | `MechSweep` (`mech_sweep.gd:7-18`): `half_angle_degrees` 40, `center_degrees` 0 (0 = hacia abajo), `period_ms` 5000, `phase_ms` 0, `spin` false, `beam_width` 14 | Rayo siempre encendido que va y viene (o da vueltas con `spin`): 10 % cada 0,25 s y empuja hacia donde barre. Atraviesa las plataformas (`:3-5`, `:13-14`) |
| Péndulo (bola de pinchos) | `pendulum` / `PENDULUM` (12) | `MechPendulum` (`mech_pendulum.gd`) | `MechSwing` (`mech_swing.gd:7-13`): `swing_degrees` 55, `period_ms` 3200, `phase_ms` 0, `ball_radius` 34. Topes `MAX_SWING_DEGREES` 85 (`mech_pendulum.gd:14`) y `MIN_PERIOD_MS` 800 | 20 % y lanza hacia donde va la bola. No es sólida (`:3-4`) |

### 2.4 Mecánicas físicas (segunda tanda)

Entraron en `main` el 2026-10-16 (commits `5b69fdd` cajas, `057ca91` barriles, `19b0aa4` hielo y `9e07bd7` cadenas;
`docs/HANDOFF.md:65-67`). **Solo existen en el nivel de prueba 201.** Los temas que nombran sus scripts (Desierto,
Oeste, Invierno) no tienen mapas. Los números son "a ojo, por afinar jugando" (`docs/TUNING.md`; citado en
`mech_stack.gd:7`, `mech_keg.gd:6`, `mech_frost.gd:4-5` y `mech_link.gd:6`).

| Mecánica | `"kind"` / `Kind` | Clase (script) | Parámetros (valores por defecto) | Efecto en el jugador |
|---|---|---|---|---|
| Cajas físicas | `boxes` / `BOXES` (13) | `MechBoxes` (`mech_boxes.gd`), con `BoxAuthority` | `MechStack` (`mech_stack.gd:18-33`): `box_size` (0, 0) (cero = una sola caja del tamaño del rectángulo), `density` 1.0, `friction` 0.5, `bounce` 0.0, `hit_speed` 70 (golpe fuerte de 13 → 910 px/s; jab de 5 → 350), `bullet_speed` 12, `blast_speed` 900. Topes: lado de 32 a 640 px, `MAX_PUSH_SPEED` 2000 | No hacen daño. Se apilan, se empujan a golpes, balazos o explosiones, vuelcan y sirven de plataforma. Las simula el host en un espacio aparte, y para los jugadores son un suelo que se mueve: no se empujan andando. Mientras se mueven son atravesables (`world_oneway`) para no aplastar al ragdoll (`mech_boxes.gd:3-18`) |
| Barril explosivo | `barrel` / `BARREL` (14) | `MechBarrel` (`mech_barrel.gd`, `extends MechProp`), con `PropAuthority` | `MechKeg` (`mech_keg.gd:12-26`): `fuse_ms` 1200, `chain_fuse_ms` 250, `blast_radius` 170, `blast_inner_radius` 56, `center_damage` 25, `edge_damage` 8, `base_knockback` 80, `knockback_growth` 115, `edge_knockback_scale` 0.45, `lift` 0.45 | Un golpe, una bala o una explosión lo enciende (parpadea entre `FLASH_SLOW_MS` 260 y `FLASH_FAST_MS` 70) y explota a los `fuse_ms`, como un cohete. Daña y empuja según la distancia, enciende otros barriles en cadena, empuja cajas y rompe lo rompible. No vuelve hasta la ronda siguiente (`mech_barrel.gd:3-13`) |
| Hielo rompible | `ice` / `ICE` (15) | `MechIce` (`mech_ice.gd`, `extends MechProp`) | `MechFrost` (`mech_frost.gd:9-18`): `toughness` 26, `min_strike_damage` 8.0 (el jab no lo rompe), `strike_factor` 1.0, `bullet_factor` 1.0, `blast_factor` 3.0 | Bloque sólido de suelo. Para lanzados, balas y explosiones. Roto deja de ser sólido y quien está encima cae. Se deshace en trozos (`SHARDS_MS` 500) y no vuelve hasta la ronda siguiente (`mech_ice.gd:3-9`). Según `docs/HANDOFF.md:107`, "el hielo no resbala" |
| Cadena suelta | `chain` / `CHAIN` (16) | `MechChain` (`mech_chain.gd`, `extends MechProp`) | `MechLink` (`mech_link.gd:12-27`): `toughness` 12, `min_strike_damage` 8.0, `blast_factor` 2.0. Las demás claves son de la plataforma | No es sólida y las balas la atraviesan, pero le quitan aguante. A 0 cae el trozo de abajo (`mech_chain.gd:3-7`) |
| Plataforma colgada | `chain_platform` / `CHAIN_PLATFORM` (17) | `MechHang` (`mech_hang.gd`, `extends MechChain`) | `MechLink`: `chains` 2, `chain_length` 260, `oneway` true, `toughness` 12 por cadena, `sway_px` 8, `sway_ms` 1800. `SWAY_PERIOD_MS` 900 y `GRAVITY` 980 (`mech_hang.gd:20-21`) | Se balancea un poco cuando alguien cae encima y **cae con quien esté encima** cuando se rompen todas sus cadenas (`mech_hang.gd:3-6`) |

`MechProp` (`src/levels/mechanics/mech_prop.gd`) es la base común de barriles, hielo, cadenas y guardianes. Cada pieza
tiene partes con aguante de 0 a 255 (`MAX_TOUGHNESS` 255, `:17`). Quien pega avisa con `PROP_STRIKE`, y el host
decide y difunde el estado absoluto con `PROP_STATE` (`:3-7`). Lo que quita cada cosa, por defecto: un golpe quita
`round(damage)`, una bala `round(damage)` y una explosión `round(damage * factor)`, con mínimo 1 (`:54-66`).

### 2.5 Estados de las piezas (para diagramas de estados)

| Pieza | Estados (nombres del código si los hay) | Transición |
|---|---|---|
| `TrapLaser` | `off` → `warning` → `on` → `off` (`trap_laser.gd:24`) | Por reloj: 2200 / 800 / 1000 ms |
| `MechGhost` | `solid` → `warning` → `gone` → `solid` (`mech_ghost.gd:23`) | Por reloj: `solid_ms` / `warning_ms` / `gone_ms` |
| `MechCrusher` | `open` → `warning` → `closing` → `held` → `reopening` → `open` (`mech_crusher.gd:26`) | Por reloj: `open_ms` / `warning_ms` / `close_ms` / `hold_ms` / `reopen_ms`. Daña en `closing` y `held` cuando el hueco baja de `crush_gap` |
| `MechPillar` | arriba (quieto) → bajando → abajo (tope `sink_depth`) → subiendo → arriba | Lo decide el host con un retraso de `load_delay_ms` 150 o `release_delay_ms` 400 [no hay `STATE_NAMES`: los estados son descriptivos, sacados de `mech_pillar.gd:7-12`] |
| `TrapCrate` | entera (20) → dañada (1-19) → rota (0, hasta la ronda siguiente) | Golpes cuerpo a cuerpo; lo decide el host |
| `MechBarrel` | intacto → encendido (parpadea) → explotado (hasta la ronda siguiente) | Golpe, bala o explosión. Una explosión cercana puede adelantar la hora de explotar |
| `MechIce`, `MechChain` | entero → dañado → roto | Aguante a 0 |
| `MechHang` | colgada → se balancea (alguien cae encima) → colgada; o cayendo (todas las cadenas rotas) → fuera o sobre el suelo fijo de debajo | Host (`PROP_STATE`; la parte `SWAY_PART` 254 es "alguien cayó encima", `mech_hang.gd:18-19`) |

---

## 3. Jefes: los guardianes del trono

### 3.1 Clases y datos

- **`MechBoss`** (`src/levels/mechanics/mech_boss.gd`, `extends MechProp`): la base de los cuatro. Es una **trampa
  viva**: ataca a todos por igual con un patrón que es función pura de la hora de la ronda. **No tiene vida ni se le
  mata.** Los golpes fuertes, las balas y las explosiones le quitan aguante; sin aguante queda mareado hasta la hora
  de red que anuncia el host, y mareado no ataca y se ve con estrellas (`:3-8`). **No es sólido**: los jugadores le
  pasan por delante (`:10`).
  - Funciones comunes: `configure(params)` (`:24`), `get_phase_at` (`:39-40`, fase = `posmod(elapsed_ms,
    period_ms)`), `is_stunned_at` (`:46-47`), `get_wake_ms` (`:51`), `get_max_toughness` (`:57`), `get_strike_loss`
    (`:61-64`: 0 si `attack.damage < min_strike_damage`, si no `round(damage)`), `get_blast_loss` (`:67-68`:
    `round(damage * factor * blast_factor)`), `find_bullet_part` (`:87-92`: la bala le da si su recorrido le cruza el
    cuerpo), `is_active_at` (`:101-102`: `not is_stunned_at and is_attacking_at`) y `draw_trap` (`:128-137`: dibuja el
    guardián y, mareado, `STARS` 3 estrellas que giran sobre la cabeza).
  - Lo que define cada guardián: `get_body_rect_at`, `get_head_point`, `is_attacking_at`, `get_attack_gap`,
    `get_attack_center_at` y `draw_guardian` (`:139-170`).
- **`MechGuardian`** (`src/levels/mechanics/mech_guardian.gd`, `extends Resource`): los números de un guardián. Son
  los `params` de las piezas `boss_*` (`level_def.gd:102-105`). Valores por defecto, que son **los que usan los cuatro
  mapas**, porque ninguno fija parámetros:

| Campo | Valor | Línea | Rango válido (`validate`, `:21-33`) |
|---|---|---|---|
| `toughness` (aguante) | 60 | `:13` | 1-255 |
| `stun_ms` (duración del mareo) | 3000 | `:14` | 500-10000 |
| `min_strike_damage` | 8.0 (el jab de 5 no le quita nada) | `:15` | ≥ 0 |
| `blast_factor` | 2.0 | `:16` | ≥ 0 |
| `period_ms` (ritmo del patrón) | 4000 | `:17` | 1500-12000 |

- **Mareo en red** (`src/levels/mechanics/prop_authority.gd`): cuando un golpe deja a un guardián sin aguante, el
  host pone en el `PROP_STATE` la hora de despertar, `now_ms + boss.spec.stun_ms` (`:284-287`). Mareado
  (`is_part_broken`), los golpes no cuentan (`:280-281`). En cada tick de física del host, `host_wake_bosses(now_ms)`
  (`:128`, `:293-308`) vuelve a poner entero (aguante 60) a todo guardián cuya hora de despertar ya pasó. Con el
  golpe fuerte (13 de daño) hacen falta 5 golpes: 60 → 47 → 34 → 21 → 8 → 0 (`docs/STATUS.md`, L7).
- **Sonidos y reacciones**: cada golpe que les cuenta suena a `ui_move` y el golpe que los marea suena a `ui_back`
  (`prop_authority.gd:448-454`; vale para toda `MechProp` que no sea barril). Su ataque, al dar a un jugador, suena a
  `trap_boss_hit` (`SfxTraps.get_hit_sound`, `src/fx/sfx_traps.gd:75-78`).
- Todos los guardianes están en `Rect2(-480, -400, 960, 400)`: la zona mide 960 × 400 y su lado de abajo (y = 0) es el
  suelo del mapa. De ahí salen los alcances calculados abajo.

### 3.2 Los cuatro guardianes

| | El Portero | La Armadura Vacia | El Bufon | El Trono |
|---|---|---|---|---|
| Nombre en el código (`HazardAnchor.KIND_NAMES`, `hazard_anchor.gd:54-57`) | "el Portero" | "la Armadura Vacia" | "el Bufon" | "el Trono" |
| `"kind"` / `Kind` | `boss_doorkeeper` / `BOSS_DOORKEEPER` (18) | `boss_armour` / `BOSS_ARMOUR` (19) | `boss_jester` / `BOSS_JESTER` (20) | `boss_throne` / `BOSS_THRONE` (21) |
| Clase / script | `BossDoorkeeper`, `src/levels/mechanics/boss_doorkeeper.gd` | `BossArmour`, `boss_armour.gd` | `BossJester`, `boss_jester.gd` | `BossThrone`, `boss_throne.gd` |
| Mapa | 160 "La puerta del castillo" | 161 "La armeria" | 162 "La sala del bufon" | 163 "El salon del trono" |
| Cómo es (`docs/LORE.md:65-70`) | un stickman de piedra enorme en la puerta del castillo | una armadura que se mueve sola, sin nadie dentro | el único que se ríe de todo | el propio trono cobra vida: no quiere a nadie sentado |
| Cuerpo (lo que recibe golpes) | `BODY_SIZE` 150 × 230 + cabeza de radio `HEAD_RADIUS` 52 (`:13-14`) | `BODY_SIZE` 110 × 250 + casco `HELMET_SIZE` 76 × 70 (`:10-11`, `get_body_rect_at`, `:66-69`) | `BODY_SIZE` 120 × 130 + cabeza de radio 40 (`:18-19`, `:109-112`) | `THRONE_SIZE` 200 × 300 (`:9`, `:52-54`) |
| Patrón por vuelta (`period_ms` 4000) | **Reposo** (respira) → **aviso** (levanta los brazos `WINDUP_MS` 800 antes) → **golpe** a `SLAM_AT` 0.6 del periodo (ms 2400): dos ondas a ras de suelo, una a cada lado, a `WAVE_SPEED` 700 px/s, de `WAVE_HEIGHT` 46 × `WAVE_WIDTH` 70, hasta el borde de la zona (`:3-8`, `:16-21`, `get_wave_reach_at`, `:34-39`) | **Aviso** (levanta la espada, `WINDUP_MS` 700) → **lanza** a `THROW_AT` 0.35 (ms 1400) la espada a `SWORD_HEIGHT` 130 px del suelo, de `SWORD_SIZE` 120 × 26. Va y vuelve como un bumerán en `FLIGHT_MS` 1800 (frena en el extremo). **Alterna el lado**: hacia la derecha en las vueltas pares y hacia la izquierda en las impares (`get_throw_side_at`, `:26-28`; `:12-17`) | En cada vuelta tira `THROWS` 3 cosas en arco (`ARC_HEIGHT` 260) a `THROW_AT` [0.2, 0.4, 0.6] (ms 800, 1600 y 2400). Cada una tarda `FLIGHT_MS` 900 en caer y se ve una sombra donde cae. Son **tartas** (no hacen nada) o **bombas** (`is_bomb`: `(turn + index) % 2 == 0`, `:35-36`) que explotan al caer durante `BLAST_MS` 220 con `BLAST_RADIUS` 95. El punto de caída sale de una cuenta fija, sin azar (`get_target_x`, `:41-46`) | **Aviso** (abre los ojos tallados, `WINDUP_MS` 900) → **aplasta** a `SLAM_AT` 0.55 (ms 2200) durante `CRUSH_MS` 260 la zona `CRUSH_SIZE` 340 × 190 a ras del asiento (`SEAT_HEIGHT` 110), y lanza hacia fuera, lejos del centro (`:3-6`, `:9-15`, `get_crush_rect`, `:32-39`) |
| Ventana de ataque con la zona de 960 px (calculada) | De 2400 a ~3186 ms: las ondas recorren hasta 480 + 70 = 550 px a 700 px/s ≈ 786 ms | De 1400 a 3200 ms. Alcance de la espada: 480 − 60 = 420 px desde la mano (`get_sword_center_at`, `:48-52`) | De 1700 a 1920, de 2500 a 2720 y de 3300 a 3520 ms, solo las que son bomba | De 2200 a 2460 ms |
| Cómo se esquiva (`docs/MAPAS.md:129-132`) | saltando | desde las plataformas, o agachado en el aire | apartándose de la sombra | alejándose del centro |
| Golpe (§2.1) | 47 "Onda del Portero": 16 %, 70°, cooldown 0,75 s | 48 "Espada de la Armadura": 14 %, 35° | 49 "Bomba del Bufon": 12 %, 80° | 50 "Aplastamiento del Trono": 15 %, 55° |
| Mareado se ve | estrellas | **se le cae el casco al suelo** (`:7`; `draw_guardian`, `:94-95`: el casco se dibuja junto a los pies) + estrellas | estrellas | estrellas |
| Funciones propias | `get_slam_phase` (:29), `get_wave_reach_at` (:34), `is_attacking_at` (:42), `get_wave_rects_at` (:47), `get_attack_gap` (:62), `get_attack_center_at` (:70), `get_source_point` (:75), `get_body_rect_at` (:86), `get_head_point` (:96), `draw_guardian` (:100) | `get_throw_side_at` (:26), `get_throw_phase` (:31), `get_flight_at` (:36), `is_attacking_at` (:43), `get_sword_center_at` (:48), `get_attack_gap` (:55), `get_attack_center_at` (:62), `get_body_rect_at` (:66), `get_head_point` (:72), `draw_guardian` (:76) | `get_turn_at` (:30), `is_bomb` (:35), `get_target_x` (:41), `get_since_throw` (:50), `get_flying_point` (:55), `get_blast_point` (:66), `is_attacking_at` (:74), `get_attack_gap` (:81), `get_attack_center_at` (:90), `get_source_point` (:98), `get_body_rect_at` (:109), `get_head_point` (:115), `draw_guardian` (:119) | `get_slam_phase` (:22), `is_attacking_at` (:26), `get_crush_rect` (:32), `get_attack_gap` (:42), `get_attack_center_at` (:48), `get_body_rect_at` (:52), `get_head_point` (:57), `draw_guardian` (:61) |
| Commit | `14cd0b8` (L5) | `4043c66` (L6) | `4043c66` (L6) | `900bc8a` (L7) |

### 3.3 Diagrama de estados del guardián (común a los cuatro)

Los nombres de los estados son descriptivos. El código **no** tiene un enum de estados del jefe: los saca de funciones
puras de la hora.

```
            fase en [0, inicio_aviso)          fase en [inicio_aviso, inicio_ataque)
 [REPOSO] ------------------------------> [AVISO] ------------------------------> [ATAQUE]
    ^                                                                                |
    |  fase sale de la ventana de ataque (y la vuelta vuelve a empezar cada period_ms) |
    +----------------------------------------------------------------------------------+

 Desde cualquiera de los tres: el aguante llega a 0 (golpes fuertes ≥ 8 de daño, balas o explosiones;
 lo decide el host)  ---> [MAREADO]  (is_stunned_at = true: is_active_at = false, no hace daño,
                                      estrellas; la Armadura además pierde el casco)
 [MAREADO] --- pasa la hora de red now + stun_ms (3000 ms); host_wake_bosses lo pone a toughness 60 --->
             el estado que toque por la fase de ese momento (el reloj del patrón no se para durante el mareo)
```

- REPOSO, AVISO y ATAQUE salen de `get_phase_at` y de las constantes de cada guardián (`SLAM_AT`/`THROW_AT` y
  `WINDUP_MS`). ATAQUE es `is_attacking_at(elapsed_ms) == true`. Al Bufón no le hace falta AVISO: lo que avisa es la
  sombra del lanzamiento en vuelo.
- MAREADO es `get_toughness(0) <= 0 and elapsed_ms + MatchState.start_time_ms < last_change_ms`
  (`mech_boss.gd:46-47`). El patrón sigue en marcha durante el mareo porque es función de `elapsed_ms`: al despertar
  no empieza de cero (deducido de `get_phase_at`, `mech_boss.gd:39-40`).

### 3.4 Diferencias entre el lore y el código

- `docs/LORE.md:61` dice que al jefe "se le puede golpear para aturdirlo un momento **o empujarlo**". El código no lo
  empuja: no es sólido (`mech_boss.gd:10`) y los golpes solo le quitan aguante.
- `docs/LORE.md:68` dice que a la Armadura "a veces se le cae la cabeza". En el código se le cae el casco **solo
  cuando está mareada** (`boss_armour.gd:7`).

---

## 4. Narrativa

### 4.1 Premisa, conflicto y tono (`docs/LORE.md`)

- Lo decidió Erick el 2026-10-19. **En el juego no hay ni una palabra del lore**: se cuenta solo con lo que se ve, como
  narrativa ambiental. El referente es *Untitled Goose Game* (`docs/LORE.md:3-5`). El usuario ya dio por válida esta
  narrativa muda.
- Premisa: "un día cae del cielo una corona en el mundo de los stickmen, y desde entonces todos se pegan por ella.
  Nadie la conserva mucho tiempo, y la pelea no se acaba nunca" (`:9-10`). El tono es cómico y absurdo (`:14-15`).
- La corona es la protagonista; no hay héroe. Cae del cielo y nunca se ve quién la tiró; lo mismo pasa con las armas,
  que caen durante la partida (`:19-22`).
- Estructura: el inicio es la intro (la corona cae y empieza la pelea). El desarrollo son las partidas, con el viaje
  de la corona en los fondos de cada tema y los guardianes. El cierre es la ceremonia al ganar cada partida y, con 10
  victorias, el final oculto: "la pelea nunca acaba" (`:74-97`).

### 4.2 Piezas implementadas

| Pieza | Clase / script | Nodo en el árbol | Cuándo sale | Duración | Cómo se salta | Sonido |
|---|---|---|---|---|---|---|
| Introducción | `IntroOverlay` (`src/ui/intro_overlay.gd`), con la escena interna `IntroOverlay.IntroScene extends MuteScene` | `Main/UI/IntroOverlay` (hijos `Scene`, `Shade` y `Title`; `:652-668`) | La **primera vez** que se abre el juego, encima de la sala (`ArenaLobby._ready` llama a `show_intro()` si `should_show_intro()`, `src/lobby/arena_lobby.gd:360-361`, `:429-435`). No sale con `--scenario`, `--quick`, `--host`, `--join` ni `--no-intro` (`NO_INTRO_FLAGS`, `:91`). Al cerrarse se guarda `intro_seen = 1` (`_on_intro_closed`, `:450-454`) | `DURATION` 16.0 s de escena (`:17`). Con la cámara lenta y los parones salen ~18,7 s reales (calculado abajo; `docs/LORE.md:76` y `docs/STATUS.md` dicen "unos 19 s") | Cualquier tecla, botón del ratón o botón del mando (`_input`, `:687-700`) → `skip()` → emite `closed` y se quita | **Sí**: `plays_sounds = true` (`:97`). Suena por `SfxPlayer` (`mute_scene.gd:1133-1143`). Debajo suena la música `lobby` (la fase es LOBBY) |
| Mural en bucle | `CrownLoop` (`src/lobby/crown_loop.gd`, `extends MuteScene`) | `CrownLoop`, en la sala local (`arena_lobby.gd:319-326`), a `CROWN_LOOP_HEIGHT` 0.31 del alto desde el techo (`:89`) | Siempre en la sala local, detrás de los jugadores (`z_index` `BEHIND` -1) | Bucle de `LOOP_SECONDS` 9.0 s, con fundidos de `FADE_SECONDS` 0.4 (`:12-13`) | No se salta: es decorado, sin cuerpos ni entrada (`:9-10`) | **No** (no activa `plays_sounds`; `docs/STATUS.md`: "solo la intro: el mural es mudo") |
| Ceremonia de la corona | `CrownCeremony` (`src/fx/crown_ceremony.gd`, `extends MuteScene`) | `Ceremony`, dentro de `CeremonySlot` de `ResultsOverlay` (`src/ui/results_overlay.gd:84-89`, `_start_ceremony`, `:179-191`) | Al acabar una partida **con ganador** (fase `MATCH_END`), una vez por partida (`results_overlay.gd:110-118`) | `SECONDS` 2.4 s (`:10`). La corona pasa a la cabeza a `CROWNED_AT` 1.3 (`:13`). Cabe en `MATCH_END`, que dura `match_end_ms` 3000 (`round_flow.gd:55`) | No se salta (dura menos que la fase) | No (`plays_sounds` sin activar). Al entrar en `ROUND_END` suena `round_end` (§6.4) |
| Final oculto | `EndingOverlay` (`src/ui/ending_overlay.gd`), con `EndingOverlay.EndingScene extends MuteScene` | `Main/UI/EndingOverlay` (hijos `Scene` y `Shade`; `:196-209`) | Al volver al lobby después de la **décima victoria** de un jugador de este PC (`LoreProgress.WINS_FOR_ENDING` 10, `src/lobby/lore_progress.gd:13`; señal `ending_due`, `:11`, `:36-59`; `ArenaLobby.show_ending`, `arena_lobby.gd:469`). Después se puede volver a ver golpeando **la corona sin rótulo** de la sala local (`CRATE_ENDING` `&"ending"`, `:66`; `_add_ending_crate`, `:488-499`; `_on_ending_crate`, `:501-503`) | `DURATION` 15.0 s, con fundido de entrada `FADE_IN` 0.8 y fundido a negro desde `FADE_OUT_AT` 13.6 (`:15-18`) | Cualquier tecla, botón del ratón o del mando (`_input`, `:229-242`) | No (`plays_sounds` sin activar) |
| El viaje de la corona en los fondos | `ThemeStory` (`src/fx/theme_story.gd`, `extends Node2D`) | `Backdrop/ThemeStory` (`src/fx/backdrop.gd:44-46`). `Backdrop` es la `CanvasLayer` de capa -10 | En toda partida en un mapa de un tema que no sea el clásico (`has_story`, `:53-54`; `Backdrop.show_design` pone el tema del nivel, `backdrop.gd:59`) | Fijo mientras dura el nivel | — | — |
| Corona en partida | `Crown` (`src/fx/crown.gd`) | Nodo `"Crown"` encima de la cabeza del stickman | La lleva **el ganador de la partida anterior** (`MatchState.crown_player_id`, `crown.gd:2-5`) | — | — | — |

Todas las escenas mudas usan el mismo dibujo de stickman del juego (`StickmanView`) con poses de guion (`ScenePose`,
`src/fx/scene_pose.gd`; poses `STAND`, `RUN_A`, `RUN_B`, `PUNCH`, `REACH_UP`, `CHEER`, `CROUCH`, `LIE`, `LOOK_UP`,
`STOMP`, `SIT`, `WALK_A`, `WALK_B`, `KICK`, `UPPERCUT`, `DUCK`, `DASH`, `SKID`, `BLAST`, `CROSSED`, `LAND`, `TAUNT`,
`ANGRY`, `ANGRY_B`, `PUNCH_WINDUP`, `HURT`, `FLY`, `STOMP_WINDUP`, `LIE_FRONT`, `SIT_GROUND`, `:20-66`). Van sin
física: lo que se ve es función pura de la hora (`mute_scene.gd:1-22`; `docs/LORE.md:102-104`).

El progreso del lore se guarda en `settings.cfg`, sección `[progress]`, con las claves `intro_seen`, `wins` y
`ending_seen` (`src/core/settings.gd:23-25`, `:103-107`). El archivo es `user://settings.cfg` (`settings.gd:27`, `:33`).
Con `config/use_custom_user_dir=true` y `config/custom_user_dir_name="stick-brawl"` (`project.godot:17-18`), según la
documentación de Godot queda en `%APPDATA%\stick-brawl\` en Windows. Para volver a ver la intro en una demo hay que
poner `intro_seen` a 0 o borrar la sección. En el juego no hay ningún botón para volver a ver la intro: `show_intro()`
solo se llama desde `ArenaLobby._ready` (`arena_lobby.gd:360-361`) y desde el escenario `sc_lore_intro.gd` (búsqueda
de `show_intro` en `src/`).

### 4.3 La introducción, tiempo a tiempo

Tiempos de escena en segundos (constantes de `IntroOverlay.IntroScene`, `intro_overlay.gd:59-89`):

| t (s) | Qué pasa | Fuente |
|---|---|---|
| 0-1.4 | La corona cae del cielo en el claro del Bosque, de noche, golpea el suelo y bota. Hay cráter, polvo y grietas, sacudida, parón de 0,08 s y sonido `explosion_small` | `_crown_falls`, `:122-134` |
| 2.2 | Amarillo aparece de un Blink (`ability_blink`) y coge la corona (`weapon_pick` a 3.05) | `_yellow_arrives`, `:138-143` |
| 3.62-3.93 | Rojo llega con su Embestida (`ability_dash`) y Amarillo la esquiva con otro Blink | `RED_DASH`, `DODGE`; `:158-167` |
| 4.9-5.44 | Rojo falla un puñetazo y mete un uppercut con **cámara lenta** (0,3 s de escena a 0,25 de velocidad) | `UPPER_HIT`, `slowmo`, `:186-216` |
| 6.52-6.84 | Verde pisa (`ability_stomp`) y su onda lanza a Rojo dando una voltereta | `STOMP_LANDS`, `WAVE_HITS`, `:232-250` |
| 7.25-7.95 | Azul, de brazos cruzados, frena a Verde con su Onda de choque (`ability_wave`) y la corona le cae en la mano | `SHOCK_AT`, `SHOCK_HITS`, `BLUE_CATCH`, `:259-271` |
| 8.92-9.02 | Rojo atraviesa otra Onda de Azul con una Embestida y la corona sale disparada al cielo (`ko`, **cámara lenta** de 0,35 s a 0,2) | `CLASH`, `DASH_HIT`, `:299-341` |
| 11.9 | Todos miran arriba y salen corriendo tras ella, cada uno a su manera | `CHASE`, `_everyone_chases`, `:345-366` |
| 13.8-14.6 | Fundido al título `"SUPER STICK BRAWL"` (el único texto de la escena) y sonido `round_end` | `TITLE_AT`, `FADE_SECONDS`, `TITLE`, `:19-21`, `:366`, `_process`, `:678-684` |
| 16.0 | Fin: emite `closed` | `DURATION` |

Cálculo de la duración real: 16.0 s de escena. La primera cámara lenta añade 0,3/0,25 − 0,3 = 0,9 s y la segunda
0,35/0,2 − 0,35 = 1,4 s. Los parones suman 0,08 + 0,06 + 0,07 + 0,05 + 0,05 + 0,1 = 0,41 s (`:132`, `:215`, `:246`,
`:250`, `:324`, `:327`). Total ≈ **18,7 s**. Rehecha el 2026-10-21 en el commit `7000834`, "con los principios de
animación de Alan Becker [...] sin copiar sus personajes ni escenas" (`docs/LORE.md:83-85`).

### 4.4 El mural, la ceremonia y el final

- **Mural (`CrownLoop`, `crown_loop.gd:3-7`)**: la corona está en el suelo. Amarillo aparece de un Blink y la coge,
  Rojo entra corriendo y le pega (la corona sale volando), Verde pisa y su onda lanza a Rojo, la corona cae en la
  cabeza de Azul y Rojo se la quita de otro golpe. Se ve con un tinte `TINT` (1, 1, 1, 0.38) (`:14`).
- **Ceremonia (`CrownCeremony`, `crown_ceremony.gd:3-5`, `_compose`, `:37-52`)**: el ganador, en su color, levanta la
  corona por encima de la cabeza (`REACH_UP`), se la pone a 1.3 s y lo celebra (`CHEER`). Los demás, hasta
  `MAX_LOSERS` 3, quedan tirados (`LIE`) a los lados en `LOSER_X` [-150, 150, -260, 260] × 1.6. Encima del texto
  "GANADOR" y del nombre del ganador (`results_overlay.gd:3-7`, `:16`). Sin ganador no hay ceremonia: sale "EMPATE", o
  "FIN DE LA PARTIDA" si se cerró a mano (`:17-18`).
- **Final oculto (`EndingOverlay`, `ending_overlay.gd:3-7`)**: en la sala del trono, con los cuatro guardianes
  dormidos, Rojo entra con la corona en la mano entre 0.6 y 5.4 s y la deja en el trono a `PLACED_AT` 6.4. Se
  arrodilla (`CROUCH`, de 7.4 a 9.9) y la corona brilla. Amarillo aparece de un Blink a `THIEF_AT` 9.6, la coge y sale
  corriendo; Rojo sale detrás desde 10.6. Fundido a negro desde 13.6 (`:59-92`).
- **Cuenta de victorias (`LoreProgress`, `lore_progress.gd:3-9`, `_count_win`, `:46-59`)**: suma una por partida
  ganada por un jugador **de este PC**. En partida local cuentan todas las que tienen ganador; en red, solo si ganó uno
  de los de aquí. Una partida cerrada a mano o en empate no cuenta. `is_unlocked()` es verdadero con `wins ≥ 10` o
  con el final ya visto (`:24-28`).
- Lo que dice `docs/LORE.md:95-96` no cuadra del todo con lo que se ve: el doc dice que "la corona vuelve [...] y
  llega otro stickman", y en el código **Rojo** la lleva y **Amarillo** la roba.

### 4.5 Fondos por tema (`ThemeStory`)

Un dibujo tenue y lejano, sin texto, por encima de la viñeta y por detrás del mundo. Opacidad `ALPHA` 0.035, tinta
`INK` (0.78, 0.8, 0.88) y corona `CROWN_INK` (1.0, 0.82, 0.3), en un lienzo `REFERENCE` de 1920 × 1080 escalado al
alto de la pantalla (`theme_story.gd:3-29`). La excepción de estilo está anotada en `docs/ESTILO.md` (fila "Fondo").
Commit `eb3d160`.

| Tema | Lo que se dibuja (`theme_story.gd:7-17`) | ¿Se ve en el build? |
|---|---|---|
| Bosque | el hoyo que dejó la corona al caer, con ella encima | Sí (4 mapas) |
| Desierto | huellas que se pierden en un montón de cajas derrumbadas | **No**: el tema no tiene mapas |
| Oeste | un cartel de "se busca" con el dibujo de la corona, sin letras | **No**: el tema no tiene mapas |
| Fábrica | una cinta con coronas falsas | Sí |
| Láser | un pedestal vacío entre dos láseres | Sí |
| Invierno | un bloque de hielo con el hueco de la corona | **No**: el tema no tiene mapas |
| Lava | una corona derretida | Sí |
| Halloween | fantasmas de antiguos dueños, con corona | Sí |
| Castillo | el trono vacío | Sí |
| Jefes | las siluetas de los cuatro guardianes del trono | Sí |
| Clásico | nada ("los niveles de siempre no son parte del viaje") | — |

El orden del viaje en `docs/LORE.md:42-53` es Bosque, Desierto, Oeste, Fábrica, Láser, Invierno, Lava, Halloween,
Castillo y Jefes. En el juego no se impone ningún orden: depende de la rotación (§1.6).

### 4.6 Personajes

**Los cuatro clanes** (`docs/LORE.md:25-35`) no tienen nombre: se llaman por su color. El color es
`PlayerRegistry.COLORS[color_id]` (`src/autoload/player_registry.gd:27-33`) y la habilidad sale de
`data/abilities/*.tres` (`AbilityDB.ABILITIES`, `src/abilities/ability_db.gd:12-17`).

| `color_id` | Clan | Color (RGB) | Habilidad (`display_name`, `id`) | `cooldown_ticks` (s) | Carácter (`docs/LORE.md:32-35`) |
|---|---|---|---|---|---|
| 0 | Amarillo | (1.0, 0.85, 0.2) | "Blink", id 2 (`blink.tres`) | 720 (6 s) | nervioso y escurridizo |
| 1 | Rojo | (0.95, 0.3, 0.25) | "Embestida", id 1 (`dash.tres`) | 600 (5 s) | cabezota: va siempre de frente |
| 2 | Verde | (0.35, 0.85, 0.4) | "Pisoton", id 3 (`stomp.tres`) | 840 (7 s) | grandón y pesado |
| 3 | Azul | (0.3, 0.6, 1.0) | "Onda de choque", id 4 (`shockwave.tres`) | 960 (8 s) | el listillo: pelea de lejos |

- **La corona** (`docs/LORE.md:17-23`) es la protagonista. En el código se dibuja por código (`Crown`, `COLOR`
  (1.0, 0.8, 0.2), `COLOR_BAND` (0.86, 0.6, 0.1), `crown.gd:13-15`). `docs/LORE.md:23` dice que "quien va ganando lleva
  la corona", pero en el código la lleva **el ganador de la partida anterior** (`crown.gd:2-5`).
- **Los guardianes** (`docs/LORE.md:55-72`) llevan siglos protegiendo un trono vacío y no saben muy bien por qué: el
  chiste es que guardan algo que no está. Detalle técnico en §3.
- [PENDIENTE: la guía (9.2) pide una ficha de cada personaje con boceto o sprite. No hay bocetos en el repo; habría
  que hacer capturas del build.]

---

## 5. Arte

### 5.1 Estilo

- **Todo se dibuja por código.** No hay imágenes, texturas ni archivos de fuente de terceros, y no se usó IA generativa
  de imagen (`CREDITS.md:30-36`). Los stickmen los dibuja `src/stickman/stickman_view.gd`, las plataformas
  `src/levels/level.gd` y `LevelSkin`, los fondos `src/fx/backdrop_design.gd` y `src/fx/backdrop.gd`, las partículas
  `src/fx/fx_particles.gd` (su única "textura" es un disco degradado creado al arrancar) y el resplandor es el glow del
  motor (`src/fx/fx_rig.gd`).
- Referencia visual: capturas de *Stick Fight: The Game* que aportó Erick, guardadas fuera del repo. La regla es
  "parecerse en estilo, no copiar" (`docs/ESTILO.md:3-9`). Fondo azul marino oscuro con viñeta, stickman fino y plano
  de color saturado, rótulos en mayúsculas condensadas y botones blancos con brillo (`docs/ESTILO.md:13-40`).
- Geometría: los sólidos son bloques lisos con una línea algo más clara arriba y las atravesables un listón fino y más
  claro (`level.gd:3-6`). Por defecto `COLOR_SOLID` (0.62, 0.62, 0.68) y `COLOR_ONEWAY` (0.42, 0.55, 0.72)
  (`level.gd:53-54`). En partida los colores salen del fondo de cada nivel (§5.3).
- Todavía no hay arte definitivo por tema: todos usan `LevelSkin.new()` (`level_theme.gd:141-144`).
- [PENDIENTE: la guía (9.7) pide un moodboard. No hay ninguno en el repo; las capturas de referencia están fuera
  (`docs/ESTILO.md:3-5`).]

### 5.2 Resolución y render (`project.godot`)

| Ajuste | Valor | Línea |
|---|---|---|
| Resolución base | 1920 × 1080 (`window/size/viewport_width`/`height`) | `:38-39` |
| Ventana al abrir | 1280 × 720 (`window_width_override`/`height_override`) | `:40-41` |
| Estirado | `canvas_items`, aspecto `expand` | `:42-43` |
| Renderizador | `"Forward Plus"` (`config/features`), `d3d12` en Windows | `:19`, `:163` |
| HDR 2D | `viewport/hdr_2d=true` | `:164` |
| MSAA 2D | `anti_aliasing/quality/msaa_2d=2` (en el enum de Godot, 2 = 4×) | `:165` |
| Glow | `WorldEnvironment` `"Glow"` con fondo "canvas"; `GLOW_THRESHOLD` 0.5 y `GLOW_INTENSITY` 0.7. Lo controla el ajuste `glow` y `--no-glow` lo apaga | `src/fx/fx_rig.gd:4`, `:42-49`, `:175-176` |
| Texturas | No hay (todo es dibujo vectorial por código) | `CREDITS.md:30-36` |

### 5.3 Paleta

**Jugadores** (`PlayerRegistry.COLORS`, `player_registry.gd:28-33`): amarillo (1.0, 0.85, 0.2), rojo (0.95, 0.3, 0.25),
verde (0.35, 0.85, 0.4) y azul (0.3, 0.6, 1.0).

**Fondos**: una viñeta (más clara en el centro, casi negra en los bordes). Los colores son siempre oscuros, para que
cualquier color de jugador tenga un contraste de luminancia de al menos 3:1 (`MIN_CONTRAST` 3.0, `MAX_LUMINANCE` 0.048,
`backdrop_design.gd:15-26`).

- Niveles clásicos: seis matices por id (`BackdropDesign.CENTER` / `EDGE`, `backdrop_design.gd:29-44`; `id % 6`,
  `:11`):

| i | Centro | Borde |
|---|---|---|
| 0 | (0.180, 0.196, 0.227) | (0.000, 0.020, 0.100) |
| 1 | (0.160, 0.190, 0.250) | (0.000, 0.020, 0.130) |
| 2 | (0.150, 0.210, 0.230) | (0.000, 0.050, 0.100) |
| 3 | (0.200, 0.180, 0.250) | (0.040, 0.010, 0.110) |
| 4 | (0.220, 0.190, 0.200) | (0.070, 0.020, 0.060) |
| 5 | (0.160, 0.210, 0.200) | (0.000, 0.050, 0.070) |

- Mapas de datos: un matiz por tema (`LevelTheme.CENTER` / `EDGE`, `level_theme.gd:74-99`). Las plataformas se
  aclaran sobre el centro del fondo: `PLATFORM_LIGHTEN` 0.14, `PLATFORM_EDGE_LIGHTEN` 0.24 y `ONEWAY_LIGHTEN` 0.34
  (`backdrop_design.gd:59-61`).

| Tema | Centro | Borde |
|---|---|---|
| Bosque | (0.150, 0.215, 0.185) | (0.000, 0.055, 0.045) |
| Desierto | (0.235, 0.205, 0.160) | (0.075, 0.045, 0.010) |
| Fábrica | (0.195, 0.195, 0.205) | (0.020, 0.020, 0.030) |
| Castillo | (0.190, 0.185, 0.235) | (0.030, 0.015, 0.090) |
| Invierno | (0.165, 0.215, 0.255) | (0.000, 0.045, 0.120) |
| Láser | (0.215, 0.165, 0.235) | (0.060, 0.000, 0.100) |
| Oeste | (0.240, 0.195, 0.165) | (0.085, 0.035, 0.015) |
| Lava | (0.245, 0.170, 0.160) | (0.100, 0.015, 0.010) |
| Halloween | (0.205, 0.170, 0.245) | (0.050, 0.010, 0.120) |
| Jefes | (0.210, 0.160, 0.190) | (0.060, 0.000, 0.050) |

**Interfaz** (`UiTheme`, `src/ui/ui_theme.gd`; un único `Theme` hecho por código, `:1-4`): texto de los botones
`COLOR_INK` (0.12, 0.12, 0.14); relleno `COLOR_FILL` (0.8, 0.79, 0.76), con foco `COLOR_FILL_FOCUS` (0.94, 0.93, 0.9),
pulsado `COLOR_FILL_PRESSED` (1.0, 0.85, 0.36) y desactivado `COLOR_FILL_DISABLED` (0.17, 0.18, 0.23, 0.92). Texto
`COLOR_TEXT` (0.94, 0.93, 0.9), título `COLOR_TITLE` (1.0, 0.99, 0.95), texto apagado `COLOR_TEXT_DIM`
(0.64, 0.66, 0.72), aviso `COLOR_NOTE` (1.0, 0.72, 0.3), acento `COLOR_ACCENT` (1.0, 0.85, 0.2) y rótulo de fondo
`COLOR_BACKDROP_TEXT` (0.25, 0.26, 0.3). Panel `COLOR_PANEL` (0.03, 0.05, 0.1, 0.62) (`:72-97`). Tamaños de letra para
la base de 1920 × 1080: título 112, encabezado 72, botón 52, fila 44, texto 34, pista 28 y rótulo de fondo 230
(`:61-69`).

**Trampas y guardianes**: cada script define sus colores como constantes `COLOR_*` (p. ej. lava `COLOR_BODY`
(0.95, 0.36, 0.07), `trap_lava.gd:12`; núcleo del láser `COLOR_CORE` (1.5, 0.4, 0.5), que pasa de 1 a propósito para
que deslumbre con HDR, `trap_laser.gd:29-30`; Portero `STONE` (0.36, 0.37, 0.41), `boss_doorkeeper.gd:22`).

### 5.4 Fuentes

- No hay archivos de fuente del juego. Los rótulos grandes usan `UiTheme.get_title_font()`: una `SystemFont` que pide
  al sistema la primera fuente que tenga de `TITLE_FONT_NAMES = ["Impact", "Haettenschweiler", "Arial Black"]`
  (`ui_theme.gd:48`, `:121`). Vienen con Windows y no se redistribuyen. El resto del texto, o si no hay ninguna de
  esas, usa la fuente por defecto de Godot (Open Sans, incluida en el motor, licencia SIL OFL 1.1) (`CREDITS.md:38-40`).
- Sí hay fuentes en el repo **dentro de GUT** (`addons/gut/fonts/`: Anonymous Pro, Courier Prime y Lobster Two, con
  `OFL.txt`; además `addons/gut/source_code_pro.fnt`). Son solo de desarrollo y no entran en la exportación
  (`exclude_filter` incluye `addons/gut/*`, `export_presets.cfg:11`). `CREDITS.md:38` dice "no hay ningún archivo de
  fuente en el repo": habría que matizarlo.

### 5.5 Icono

- `icon.png` en la raíz, de 256 × 256 px (cabecera del PNG), es `config/icon` (`project.godot:16`). Lo dibuja por
  código `src/debug/icon_maker.gd`: un azulejo de esquinas redondeadas con el fondo azul marino y la viñeta, y encima
  un stickman rojo (0.95, 0.3, 0.25) lanzando un puñetazo, con la corona y rayitas de impacto (`:3-8`, `:15-18`). Se
  regenera con el escenario `app_icon` (`:10-11`). Commit `c440798` (2026-10-12).
- En la exportación, `application/icon=""` (`export_presets.cfg:32`). [DESCONOCIDO: si el `.exe` exportado lleva
  incrustado `icon.png` cuando ese campo está vacío; hay que comprobarlo en el build.]

---

## 6. Audio

### 6.1 Buses (`default_bus_layout.tres`)

| Bus | Envía a | Volumen | Quién lo usa |
|---|---|---|---|
| `Master` | — | 0 dB | Volumen general |
| `SFX` (bus 1) | `Master` | 0.0 dB | Todos los efectos (`SfxPlayer`) |
| `Music` (bus 2) | `Master` | 0.0 dB | La música (`MusicPlayer`) |
| `SFX_L2`, `SFX_L1`, `SFX_R1`, `SFX_R2` | `SFX` | — | Buses de panorama que **crea `SfxPlayer` al arrancar** (no están en el `.tres`), con posiciones -0.6, -0.3, 0.3 y 0.6 (`src/fx/sfx_player.gd:6-9`, `:48-49`) |

Nombres en el código: `Settings.BUS_MASTER` `&"Master"`, `BUS_SFX` `&"SFX"` y `BUS_MUSIC` `&"Music"`
(`src/core/settings.gd:112-114`).

### 6.2 Música

- Generador: `MusicSynth` (`src/fx/music_synth.gd`). Son dos bucles hechos solo con senos (algunos con un segundo
  armónico), sin archivos, sin azar y sin ruido, a `SAMPLE_RATE` 11025 Hz. Nada pasa de 2 kHz, para no tapar los
  efectos (`:3-20`, `:25`). Se generan en un hilo al arrancar (`WorkerThreadPool`) y tardan del orden de un segundo
  (`:22-23`; `music_player.gd:93-97`). Commit `25d1760` (2026-10-12).
- Reproductor: `MusicPlayer` (`src/fx/music_player.gd`), nodo `Main/MusicPlayer`, con **un solo `AudioStreamPlayer`**
  llamado `"Voice"` en el bus `Music` (`:3-4`, `:85-90`). Los cambios de pista son fundidos: sale en
  `FADE_OUT_SECONDS` 0.8 y entra en `FADE_IN_SECONDS` 1.5 (`:26-27`). Con `--scenario` no hay música, salvo que se pida
  con `--music` (`:20-23`, `:71-72`).

| Pista (`StringName`) | Constante | Cuándo suena (`track_for_phase`, `music_player.gd:76-82`) | Cómo es (`music_synth.gd:6-12`, `:32-38`) |
|---|---|---|---|
| `&"lobby"` | `MusicSynth.LOBBY` | Fases `LOBBY` (la sala de entrada y el menú; también debajo de la intro y del final oculto) y `MATCH_END` (los resultados) | La menor, 60 pulsos por minuto, 4 compases (16 s). Colchón Am–F–C–G, bajo largo y notas sueltas agudas. Pico `PEAK_LOBBY` 0.26 |
| `&"play"` | `MusicSynth.PLAY` | Fase `PLAYING` (la ronda) | Re menor, 90 pulsos por minuto, 8 compases (21,3 s). Colchón Dm–Bb–F–C, bajo corto de tres golpes, latido grave en los pulsos 1 y 3 y arpegio. Pico `PEAK_PLAY` 0.3 |
| (nada) | `NO_TRACK` | `LOADING`, `COUNTDOWN` y `ROUND_END`: así se oyen los pitidos y el "ya" (`:8-9`) | — |

### 6.3 Cómo suenan los efectos

- `SfxPlayer` (`src/fx/sfx_player.gd`), nodo `Main/SfxPlayer` (`src/game/main.gd:126`). Al arrancar genera todos los
  sonidos con las recetas de `SfxSynth`. Tiene **un grupo de `POOL_SIZE` 12 `AudioStreamPlayer`**, llamados
  `"Voice0"` … `"Voice11"`, en el bus `SFX` (`:35`, `:133-138`). Un mismo sonido ocupa como mucho `MAX_SAME_SOUND` 3
  voces (`:37`). Cada vez sale con el tono un poco cambiado, ±4 % (`PITCH_SPREAD`, `:39`), salvo `countdown_beep`,
  `go` y `round_end`, que siempre suenan igual (`FIXED_PITCH`, `:41-45`). Con la x del mundo, el sonido se coloca a
  la izquierda o a la derecha mandándolo a uno de los buses de panorama.
- **No se usa `AudioStreamPlayer2D` ni `AudioStreamPlayer3D` en ningún sitio**: la búsqueda de `AudioStreamPlayer` en
  `src/` solo encuentra `music_player.gd` y `sfx_player.gd`. La guía admite `AudioStreamPlayer`, así que esto cumple.
- Quien pide los sonidos: `SfxPlayer` mismo para lo que se deduce del juego (`:11-23`), `HitFeel` (golpes,
  `src/fx/hit_feel.gd:9-22`), `TrapSfx` (trampas que cambian con el reloj, `src/levels/traps/trap_sfx.gd`),
  `CrateAuthority`, `PropAuthority`, `WeaponAuthority`, `ProjectileAuthority`, `AbilityFx`, `ArenaLobby` (la sala) y
  `MuteScene` (solo la intro).
- Todos los sonidos son recetas: `SfxLibrary` (16), `SfxGuns` (27), `SfxTraps` (12) y `AbilitySfx` (4), **59 en
  total**. Ninguno viene de un archivo (`CREDITS.md:19-27`). Los WAV que deja `test_sfx_export` en `.out\sfx\` no se
  distribuyen. `play.cmd --sfx-demo` los reproduce todos con su nombre en pantalla (`sfx_player.gd:24`).

### 6.4 Efectos de sonido: nombre, receta y qué acción los dispara

**`SfxLibrary`** (`src/fx/sfx_library.gd:7-22`; la receta es el comentario de su función):

| `StringName` | Receta | Qué lo dispara | Quién lo pide |
|---|---|---|---|
| `jump` | "bup" corto, grave y suave (`:121`) | **Salto** desde el suelo | Señal `jumped` del `Stickman` → `SfxPlayer._on_jumped` (`sfx_player.gd:504-505`) |
| `air_jump` | igual de discreto, algo más agudo (`:130`) | **Salto en el aire** (doble salto) | ídem |
| `land` | golpe grave y sordo (`:139`) | **Aterrizaje** tras al menos 12 ticks en el aire cayendo a 150 px/s o más, con 24 ticks entre dos (`:53-55`, `:447-466`). También la puerta de la sala (`arena_lobby.gd:1150`) y los pasos pesados de la intro | `SfxPlayer`, `ArenaLobby`, `IntroScene` |
| `punch_whoosh` | ruido filtrado que se abre y se cierra (`:149`) | **Lanzar un ataque** al aire, sin arma o con un arma de fuego, a −12 dB (`hit_feel.gd:10`, `:54`, `:326-335`) | `HitFeel._play_whoosh` |
| `hit_light` | chasquido corto con algo de cuerpo (`:172`) | **Golpe que conecta** flojo: daño por debajo de 8 % o flinch (`hit_feel.gd:21-22`, `:185`) | `HitFeel` |
| `hit_heavy` | más largo, más grave y con crujido (`:183`) | **Golpe fuerte que conecta** (daño de 8 % o más, `HEAVY_MIN_DAMAGE`, `hit_feel.gd:38`). También la **explosión de un barril** (`prop_authority.gd:383`) | `HitFeel`, `PropAuthority` |
| `ko` | caída larga de tono con un estallido (`:204`) | **KO**: un jugador desaparece en plena ronda al salir de la zona de muerte y pierde una vida (`sfx_player.gd:497-501`; `match_referee.gd:10`). También en la sala (`arena_lobby.gd:779`) | `SfxPlayer`, `ArenaLobby` |
| `respawn` | tono que sube con brillo (`:227`) | **Reaparición** en plena ronda (las de la cuenta atrás no suenan, `sfx_player.gd:485-489`). Aparecer en la sala (`arena_lobby.gd:790`) | `SfxPlayer`, `ArenaLobby` |
| `ui_move` | un toque muy corto (`:248`) | **Interfaz**: mover el foco con las teclas (`:572`), cambiar una opción (`:591`), cambiar de color en el lobby (`:553`), golpear una caja de la sala (`arena_lobby.gd:984`). También un golpe que **cuenta** a hielo, cadena o guardián sin romperlo (`prop_authority.gd:454`) | `SfxPlayer`, `ArenaLobby`, `PropAuthority` |
| `ui_accept` | dos notas que suben, 660 → 990 Hz (`:103-104`) | **Interfaz**: pulsar un botón (`:586`), un jugador entra (`:527`), un jugador se marca listo (`:555`) y la sala (`arena_lobby.gd:1229`) | `SfxPlayer`, `ArenaLobby` |
| `ui_back` | dos notas que bajan, 620 → 415 Hz (`:105-106`) | **Interfaz**: cerrar Opciones (`:596`), un jugador sale (`:535`), una caja de la sala se niega (`arena_lobby.gd:1207-1297`). También **romper** hielo o cadena, o **marear** a un guardián (`prop_authority.gd:452`) | `SfxPlayer`, `ArenaLobby`, `PropAuthority` |
| `countdown_beep` | pitido de 440 Hz y 130 ms (`:107-108`) | **Cuenta atrás**: a −3, −2 y −1 s (`sfx_player.gd:432-443`) | `SfxPlayer` |
| `go` | el pitido una octava más arriba y más largo (`:281`) | **Empieza la ronda** (entra en `PLAYING`, `:515-517`) | `SfxPlayer` |
| `round_end` | tres notas que bajan (`:288`) | **Fin de ronda** (entra en `ROUND_END`, `:518-519`), que es el sonido de **victoria o derrota** de la ronda. También el título de la intro (`intro_overlay.gd:366`) | `SfxPlayer`, `IntroScene` |
| `pistol_shot` | un "pop" seco y corto (`:317`) | **Disparo** de la pistola (y de cualquier arma sin sonido propio, `sfx_guns.gd:126-158`) | `WeaponAuthority` (`weapon_authority.gd:893`, `:924`) |
| `pistol_click` | un clic pequeño y seco (`:329`) | **Gatillo sin munición** (`weapon_authority.gd:727`) | `WeaponAuthority` |

**`SfxGuns`** (`src/fx/sfx_guns.gd:24-50`; recetas en las funciones `_revolver` … `_weapon_drop`, `:268-565`):

| `StringName` | Receta | Qué lo dispara |
|---|---|---|
| `shot_revolver`, `shot_deagle`, `shot_m1`, `shot_sniper`, `shot_uzi`, `shot_ak`, `shot_m16`, `shot_minigun`, `shot_shotgun`, `shot_shotgun_military`, `shot_laser`, `shot_bouncer`, `shot_gold` | uno por familia de arma: pop con ladrido (revólver), estampido grave (Desert Eagle), chasquido con "ping" (M1), cola larga (sniper), 34-50 ms y flojas (automáticas), estampido ancho (escopetas), barrida eléctrica (láser), "bloop" (bouncer), pop con campanilla (dorada) (`:7-14`) | **Disparar** esa arma. `get_shot_sound` elige según `WeaponData.look` (`:126-155`; `weapon_authority.gd:893`, `:924`) |
| `bouncer_ping` | campanilla fina (`:402`) | Cada **rebote** de una bala del Bouncer (`weapon_authority.gd:917`) |
| `rocket_launch`, `grenade_launch`, `thruster_launch` | soplido, "tonk" hueco, "pff" (`:443`, `:452`, `:470`) | **Lanzar** un cohete, una granada o el propulsor (`get_launch_sound`; `projectile_authority.gd:828`) |
| `grenade_bounce` | "tok" metálico (`:461`) | **Rebote de la granada** (`projectile_authority.gd:882`) |
| `thruster_stick`, `thruster_push` | golpe metálico; siseo corto (`:478`, `:487`) | El propulsor **se pega** y **empuja** (`projectile_authority.gd:902`, `:904`) |
| `explosion_big`, `explosion_small` | golpe muy grave con rugido; lo mismo más corto (`:494`, `:505`) | **Explosión** de un proyectil: la pequeña si su radio es menor de `SMALL_BLAST_RADIUS` 100 (`:172-173`; `projectile_authority.gd:937`). La pequeña también con la bala de la pistola dorada (`weapon_authority.gd:930`) y al caer la corona en la intro |
| `sword_swing`, `spear_thrust` | tajo; estocada (`:517`, `:539`) | **Atacar con espada o lanza** en la mano, a −3 dB (`get_swing_sound`, `:177-189`; `hit_feel.gd:331-332`) |
| `weapon_pick` | "clic-clac" (`:549`) | **Recoger un arma** (`weapon_authority.gd:1893`). También cuando Amarillo y Azul cogen la corona en la intro |
| `weapon_throw` | soplido corto (`:558`) | **Lanzar un arma** (`weapon_authority.gd:1922`) |
| `weapon_drop` | golpe sordo y traqueteos (`:565`) | Un arma **cae al suelo** (`weapon_authority.gd:1851`) |

**`SfxTraps`** (`src/fx/sfx_traps.gd:22-33`; recetas en `:125-292`):

| `StringName` | Receta | Qué lo dispara |
|---|---|---|
| `trap_spikes` | "tsk" metálico con un golpe sordo (`:125`) | Golpe de **pinchos** a un jugador (`get_hit_sound`, `:63-79`, pedido por `HitFeel`, `hit_feel.gd:191-193`) |
| `trap_lava` | siseo con estallidos pequeños (`:134`) | Golpe de **lava** |
| `trap_saw` | rasgado metálico (`:158`) | Golpe de **sierra** |
| `trap_laser_on` | zumbido eléctrico corto (`:170`) | Un **láser se enciende** (pasa a `on`), a −4 dB (`trap_sfx.gd:70-73`) |
| `trap_laser_hit` | chasquido eléctrico (`:191`) | Golpe de **láser** o de **láser de barrido** |
| `trap_crate_hit`, `trap_crate_break` | golpe de madera; crujido con astillas (`:212`, `:221`) | Golpear o **romper una caja rompible** (`crate_authority.gd:330-343`) |
| `trap_crush` | golpe sordo y grave (`:245`) | Las **paredes se cierran** (pasan a `held`, `trap_sfx.gd:74-77`). Su golpe al jugador no tiene sonido propio (`sfx_traps.gd:61-62`) |
| `trap_pendulum_whoosh` | silbido bajo (`:265`) | La bola del **péndulo pasa** por abajo con un jugador a menos de `WHOOSH_NEAR_PX` 320 px, a −6 dB (`trap_sfx.gd:24`, `:82-87`) |
| `trap_pendulum_hit` | golpe seco con "clonc" (`:273`) | Golpe del **péndulo** |
| `trap_ghost_warn` | dos notas suaves que bajan (`:292`) | Una **plataforma fantasma avisa** de que se va (pasa a `warning`, `trap_sfx.gd:78-81`) |
| `trap_boss_hit` | piedra grave que cae, con cascajo (`:282-283`) | El ataque de **cualquier guardián** da a un jugador (`:75-78`) |

Los sonidos de mecánicas que cambian con el reloj bajan con la distancia al jugador más cercano: suenan enteros hasta
`HEARD_FULL_PX` 500, bajan hasta −15 dB a `HEARD_FAR_PX` 1500 y más lejos no suenan (`trap_sfx.gd:28-30`).

**`AbilitySfx`** (`src/abilities/ability_sfx.gd:8-11`; pico `PEAK` 0.45, `:15`). Los da de alta `AbilityFx` en
`SfxPlayer` (`:3-4`):

| `StringName` | Receta | Qué lo dispara |
|---|---|---|
| `ability_dash` | soplo de aire corto con cuerpo grave (`:46`) | **Embestida** (Rojo) (`src/abilities/ability_fx.gd:296`) |
| `ability_blink` | "zip" corto que sube (`:58`) | **Blink** (Amarillo), en el punto de llegada (`ability_fx.gd:315`) |
| `ability_stomp` | golpe grave contra el suelo (`:79`) | **Pisotón** (Verde), al aterrizar (`ability_fx.gd:364`) |
| `ability_wave` | empujón de aire con un grave corto (`:90`) | **Onda de choque** (Azul) (`ability_fx.gd:383`) |

### 6.5 Las acciones de la Tabla 3 de la guía y su sonido

| Acción de la guía | Sonido o sonidos | Nodo que lo reproduce |
|---|---|---|
| Salto | `jump`, `air_jump` | `Main/SfxPlayer` (`AudioStreamPlayer` `VoiceN`) |
| Golpe | `punch_whoosh`, `sword_swing`, `spear_thrust` (al lanzarlo); `hit_light` o `hit_heavy` (al conectar) | ídem |
| Recolección | `weapon_pick` | ídem |
| Daño | `hit_light`, `hit_heavy` y los `trap_*` del golpe de cada trampa o guardián | ídem |
| Victoria o derrota | `ko` (pierde una vida), `round_end` (fin de ronda). En resultados la música vuelve a `lobby` | ídem; `Main/MusicPlayer/Voice` |
| Música en el nivel y en el menú | `play` (nivel) y `lobby` (sala y menú) | `Main/MusicPlayer/Voice` (`AudioStreamPlayer`, bus `Music`) |

Lo que **no** tiene sonido propio (búsqueda en `src/stickman`, `src/combat`, `hit_feel.gd`, `sfx_player.gd`,
`box_authority.gd`, `pillar_authority.gd`, `hud.gd`, `countdown_overlay.gd` y `match_menu.gd`): el escudo o bloqueo,
las cajas físicas, los pilares, las plataformas móviles, la cinta y el menú de partida (más allá de los `ui_*` del
foco). **No hay un sonido de "victoria de la partida"** distinto de `round_end`; en `MATCH_END` solo cambia la música.
`docs/HANDOFF.md:83` y `docs/STATUS.md:4045` dicen que nadie ha oído los sonidos: se midieron (pico, duración,
espectro), pero no se juzgaron. [PENDIENTE: que alguien los escuche y dé el visto bueno.]

### 6.6 Volúmenes en Opciones

| Ajuste (`Settings`) | Texto en Opciones (`src/ui/options.gd:32-34`) | Bus (`VOLUME_BUSES`, `settings.gd:116-119`) | Por defecto (`settings.gd:64-66`) | Paso (`options.gd:46-49`) |
|---|---|---|---|---|
| `master_volume` | "Volumen general" | `Master` | 80 | 5 |
| `sfx_volume` | "Volumen de efectos" | `SFX` | 100 | 5 |
| `music_volume` | "Volumen de musica" | `Music` | 70 | 5 |

Son enteros de 0 a 100 en amplitud lineal: 100 = 0 dB, 50 = −6 dB, 25 = −12 dB y 0 = bus silenciado
(`settings.gd:8`, `:30`). Se aplican en el acto (`set_value` → `apply_audio`, `:226-238`, `:324`) y se guardan en
`user://settings.cfg`, sección `audio` (`:75-77`).

---

## 7. Licencias y uso de IA

### 7.1 Recursos de terceros (para la Tabla 13 de la guía)

| Recurso (ruta) | Tipo | Autor | Fuente (URL) | Licencia | ¿Va en la build? | Atribución exigida y dónde se da |
|---|---|---|---|---|---|---|
| Godot Engine 4.7.2-stable (`.tools\godot\`, fuera del repo; SHA-256 en `VERSIONS.md:7-8`) | Motor | Juan Linietsky, Ariel Manzur y colaboradores de Godot (`CREDITS.md:10`) | https://godotengine.org/license | MIT | Sí (el ejecutable es el runtime de Godot) | La MIT exige el aviso de copyright. [PENDIENTE: pantalla de Créditos, sub-fase P2] |
| Godot Rapier Physics 2D 0.36.0 (`addons/godot-rapier2d/`; `plugin.info.cfg`: `author="appsinacup"`, `version="0.36.0"`) | Extensión (motor de físicas) | `LICENSE`: "Copyright (c) 2023 Fabrice Cipolla, Sp3ctralCat and Dragos Daian" (`addons/godot-rapier2d/LICENSE:3`); `CREDITS.md:11` dice "appsinacup y colaboradores; Rapier de Dimforge" | https://github.com/appsinacup/godot-rapier-physics | MIT (`LICENSE`) | Sí (`libgodot_rapier.windows.x86_64-pc-windows-msvc.dll`; `include_filter`, `export_presets.cfg:10`) | MIT: aviso de copyright. [PENDIENTE: Créditos, P2] |
| — terceros que lleva Rapier (`addons/godot-rapier2d/THIRDPARTY.txt`) | Bibliotecas | Godot Engine (`:3-6`); godot-cpp, colaboradores de Godot y Mikael Hermansson (`:26-29`); **rapier, Sébastien Crozet** (`:49-51`); Godot Jolt, Mikael Hermansson (`:66-68`); **salva** (`:87`) | las URL de cada entrada | MIT (Godot, godot-cpp, Godot Jolt) y **Apache 2.0 (rapier, salva)** (`:53-57`, `:88-90`) | Sí (compilados dentro de la DLL) | La Apache 2.0 exige conservar el aviso de licencia y de atribución. **`CREDITS.md` solo dice "MIT"**: falta mencionar la Apache 2.0. [PENDIENTE: añadirla a CREDITS y a la pantalla de Créditos] |
| EOSG 2.3.1 (`addons/epic-online-services-godot/`: `eosg.gdextension`, `bin/windows/libeosg.windows.template_release.x86_64.dll` y `…template_debug.dev…`) | Extensión (red por internet) | Delano Lourenco (3ddelano) (`LICENSE.md:3`) | https://github.com/3ddelano/epic-online-services-godot | MIT (`LICENSE.md`) | Sí | MIT: aviso. [PENDIENTE: Créditos, P2] |
| EOS SDK 1.19.1.2 (`bin/windows/EOSSDK-Win64-Shipping.dll`) | Biblioteca | Epic Games | https://dev.epicgames.com/docs | Licencia del EOS SDK de Epic, que acepta quien crea la organización en el Epic Developer Portal (`CREDITS.md:13`) | Sí | [DESCONOCIDO: qué atribución exige exactamente la licencia del EOS SDK; no hay copia del texto en el repo] |
| `xaudio2_9redist.dll` (`bin/windows/x64/`) | Biblioteca redistribuible | Microsoft (viene con el EOS SDK) | — | Redistribuible del SDK (`CREDITS.md:13`) | Sí | [DESCONOCIDO: términos exactos; no hay texto de licencia en el repo] |
| GUT 9.7.1 (`addons/gut/`; `plugin.cfg`: `author="Butch Wesley"`, `version="9.7.1"`) | Pruebas (solo desarrollo) | Tom "Butch" Wesley (`LICENSE.md:4`) | https://github.com/bitwes/Gut | MIT | **No** (`exclude_filter`, `export_presets.cfg:11`) | No hace falta en la build |
| Fuentes de GUT (`addons/gut/fonts/*.ttf`: Anonymous Pro, Courier Prime, Lobster Two) | Fuente (solo desarrollo) | [DESCONOCIDO: autores; vienen con GUT] | — | SIL OFL (`addons/gut/fonts/OFL.txt`) | **No** | No hace falta en la build. No salen en `CREDITS.md` |
| Imágenes de los addons (`addons/godot-rapier2d/logo_square_2d.png`, `Radial2D.svg`, `icons/*.svg`; `addons/gut/icon.png`, `gui/*.png`, `images/*`) | Iconos de editor | autores de cada addon | — | la del addon | Rapier: [DESCONOCIDO: el `exclude_filter` no los excluye, así que pueden ir en la build aunque el juego no los use]. GUT: no | Bajo la licencia de su addon |
| Fuentes del sistema Impact, Haettenschweiler y Arial Black | Fuente | Microsoft (vienen con Windows) | — | La de Windows (no se redistribuyen) (`CREDITS.md:38-39`) | **No** (se piden al sistema) | — |
| Open Sans (fuente por defecto de Godot) | Fuente | [DESCONOCIDO: autor; viene dentro del motor] | — | SIL OFL 1.1 (`CREDITS.md:40`) | Sí (dentro del motor) | La OFL exige conservar el aviso de copyright y la licencia si se redistribuye. [PENDIENTE: Créditos, P2] |
| Herramientas que no van en la build: GDScript-formatter 0.27.0 y butler 15.32.0 (`VERSIONS.md:10`, `:14`) | Herramientas | GDQuest; itch corp. | las URL de `VERSIONS.md` | [DESCONOCIDO: licencias; no se anotan en el repo] | No | — |

### 7.2 Recursos propios (los marca como tales la Tabla 13)

| Recurso | Ruta | Tipo | Cómo se hizo |
|---|---|---|---|
| Efectos de sonido (59) | `src/fx/sfx_library.gd`, `sfx_guns.gd`, `sfx_traps.gd`, `src/abilities/ability_sfx.gd`; sintetizador `src/fx/sfx_synth.gd` | Audio | Recetas de osciladores, ruido, filtros y envolventes; la misma receta y semilla dan siempre los mismos bytes (`CREDITS.md:17-27`) |
| Música (2 pistas) | `src/fx/music_synth.gd` | Audio | Senos y nada de azar (`CREDITS.md:42-46`) |
| Stickmen, plataformas, fondos, trampas, jefes, corona, escenas mudas e interfaz | `src/stickman/stickman_view.gd`, `src/levels/`, `src/fx/`, `src/ui/` | Gráficos | Dibujo por código (`CREDITS.md:30-34`) |
| Icono | `icon.png` (lo genera `src/debug/icon_maker.gd`) | Imagen | Por código (`CREDITS.md:34`) |
| Mapas | `data/maps/**/*.tres`, `src/levels/*.tscn` | Datos | Hechos a mano en el proyecto |

### 7.3 Uso de inteligencia artificial

- **Código**: escrito con ayuda de agentes Claude Code. Todos los commits son de un único autor git
  (`KENSHIN11083012`, 148 commits del 2026-10-07 al 2026-10-21: `git log`). 146 llevan
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` y 2 llevan `Co-Authored-By: Claude Fable 5.1
  <noreply@anthropic.com>` (búsqueda de `Co-Authored-By` en `git log --format=%b`). `docs/PLAN.md:7` dice que el plan
  lo investigaron "9 agentes [...] con verificación adversarial".
- **Recursos (arte y audio)**: **no se usó IA generativa** (`CREDITS.md:26`, `:31`, `:46`). `docs/PLAN.md:80` tenía
  previsto Higgsfield MCP (IA de imagen y video) para la fase 10, junto con jsfxr y packs Kenney (`:78-79`). Según
  `CREDITS.md`, no se usó ninguno: no hay ningún recurso de esa procedencia en el repo (la lista de archivos de imagen,
  audio y fuente de `git ls-files` solo da `icon.png`, generado por código, y los archivos de los addons). En L1 Erick
  preguntó por un video hecho con IA para la intro y se decidió hacerla por código; "la IA se dejó para un tráiler"
  (`docs/STATUS.md`, sección L1).
- `CREDITS.md:3-4` obliga a anotar en el mismo commit cualquier asset que se genere con IA (herramienta y plan).

### 7.4 Huecos de documentación de licencias

- No hay `README.md` en la raíz (`ls` del repo). La guía pide que el README lleve los créditos de terceros. [PENDIENTE]
- La pantalla de Créditos con las licencias no existe todavía. [PENDIENTE: sub-fase P2]
- Hay que corregir en `CREDITS.md` la licencia Apache 2.0 de rapier y salva y la frase "no hay ningún archivo de
  fuente en el repo" (§5.4).

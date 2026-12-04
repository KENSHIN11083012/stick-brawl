# 6. Calidad y pruebas

Este capítulo describe cómo se comprueba que Super Stick Brawl hace lo que dicen los capítulos 2 a 4: el plan de
pruebas, las pruebas unitarias automatizadas, los casos de prueba funcionales, las mediciones de rendimiento, las
sesiones de juego con las que se evaluó la usabilidad, el registro de defectos y la matriz de trazabilidad. Las tablas
largas (pruebas unitarias, casos funcionales y matriz) están en los anexos C, D y E.

## 6.1 Plan de pruebas

El plan sigue la estructura de documentación de pruebas de ISO/IEC/IEEE 29119-3:2021 (International Organization for
Standardization [ISO], 2021): objetivo y alcance, elementos de prueba, tipos de prueba y técnica, entorno, criterios
de entrada y de salida, roles y calendario.

### 6.1.1 Objetivo y alcance

El objetivo es demostrar que cada requisito funcional y no funcional del capítulo 3 se cumple en la versión entregada,
la 1.0.0, y evitar que un cambio rompa algo que ya funcionaba. Desde la sub-fase 0d, ningún commit entra sin pasar el
gate (`tools\gate.ps1`), que encadena todas las pruebas automáticas: es la prueba de regresión de todas las fases y
de las sub-fases P1 a P10 del parcial.

Se prueba:

- la lógica del juego (reglas, daño y knockback, vidas, máquinas de estado, cálculos de movimiento, guardado y carga)
  con pruebas unitarias;
- cada funcionalidad del juego, dentro de la escena `Main` real, con escenarios automáticos de uno o varios procesos;
- la partida en red, con dos o tres procesos en 127.0.0.1, con red buena y con mala red simulada;
- el rendimiento de la física y de la carga de niveles;
- la sensación de juego frente al juego de referencia, *Stick Fight: The Game*, en las sesiones de juego de Erick
  Ocampo (6.5).

No se prueba:

- el código de terceros por dentro (Godot, Rapier 2D, EOSG, el EOS SDK, GUT): solo su integración;
- otros sistemas operativos ni la versión web, que están fuera del alcance (capítulo 1);
- la red real entre países: la partida por internet la probó Erick a mano una vez, entre dos redes distintas
  (hito H-04, 2026-10-19).

### 6.1.2 Elementos de prueba

- **Proyecto:** el repositorio en la versión 1.0.0 (tag `v1.0.0`), con Godot 4.7.2-stable (ADR-011) y Rapier 2D
  0.36.0 (ADR-002). Es la rama `main` con las sub-fases P1 a P10 integradas por los pull requests #1 a #14.
- **Build:** `super-stick-brawl-win64.zip` (51,3 MB, SHA-256 `2d8fba6cf818b2cb64e27ad8dbb85c8f984a0b9777a48ce6949b993b1ceb7c66`), exportado con `tools\export.ps1`
  a partir del tag de la versión y adjunto a la release `v1.0.0` de GitHub.
- **Escenas y scripts:** `src/game/main.tscn` (la única escena principal, 4.4.1), los niveles `src/levels/*.tscn`, los
  55 mapas de `data/maps/` y los 362 scripts `.gd` de `src/`.

### 6.1.3 Tipos de prueba y técnica

Tabla: Tipos de prueba, técnica y herramienta {#tab:d8-tipos}

| Tipo | Qué comprueba | Técnica | Herramienta | Cuándo corre |
|---|---|---|---|---|
| Unitaria | Funciones puras y clases sueltas: reglas, fórmulas, máquinas de estado, validación de datos, lectura de ajustes | Partición de equivalencia y valores límite sobre las entradas; tablas de casos (por ejemplo, la tabla de knockback por %) | GUT 9.7.1 (Bitwes, s. f.): `tests/unit/test_*.gd` con `tools\run_tests.ps1` | En cada gate (2042 pruebas en 152 archivos) |
| Integración | Varios sistemas juntos dentro de `Main`: entrada, física, combate, reglas, interfaz | Guion por pasos con umbrales sobre ventanas de ticks, nunca trayectorias exactas | Escenarios M1: `src/debug/scenarios/sc_<nombre>.gd` con `tools\run_scene.ps1`, sin ventana y a 120 ticks fijos por segundo | En cada gate (112 escenarios, 290 corridas) |
| Funcional | Cada requisito tal como lo vería el jugador | Casos con pasos y resultado esperado (Tabla 26 de la guía), cada uno cubierto por pruebas automáticas | Escenarios M1 y M2 y pruebas GUT | En cada gate |
| Red | Que todos los PCs vean lo mismo, con red buena y mala | Pares de procesos en 127.0.0.1; mala red simulada con `--net-sim=50,10,3` (50 ms ± 10 ms y 3 % de pérdida); variantes `_late` con un proceso retrasado | Escenarios M2 con `tools\run_net_pair.ps1`, en tiempo real | En cada gate (177 pares de 57 escenarios) |
| Regresión | Que nada de lo anterior se rompa | Todas las pruebas anteriores en cada commit; los escenarios se añaden al gate y nunca se quitan | `tools\gate.ps1`, con su línea `Gate:` en el mensaje del commit | Antes de cada commit |
| Estática | Tipado, reglas de arquitectura y formato | Avisos del analizador elevados a error; 9 reglas de lint; formateador | `project.godot` (`[debug]`), `tools\check_rules.ps1`, `tools\fmt.ps1` | En cada gate |
| Rendimiento | Coste de la física y carga de niveles (RNF-02, RNF-03); tiempo por frame (RNF-01) | Umbrales dentro de los escenarios; mediciones repetidas | Escenarios `perf4`, `levels_all` y `match_flow` (en el gate); `fx_showcase` semilla 30, con ventana (fuera del gate) | En cada gate; la medición con ventana, una vez (6.4) |
| Usabilidad y sensación de juego | Que el juego se sienta como el de referencia y se entienda al jugar | Sesiones de juego de Erick en cada sub-fase, comparando con *Stick Fight: The Game*, también con videos de los dos juegos | Build de cada sub-fase | En las sub-fases P6a a P10 y en el video demo (6.5) |

Nota. Las cifras de escenarios y pares salen de las listas `$scenarios` y `$netPairs` de `tools/gate.ps1`
(líneas 68 a 685).

### 6.1.4 Entorno de prueba

Tabla: Equipos de prueba {#tab:d8-entorno}

| Equipo | Procesador | Memoria | Gráfica | Sistema operativo | Uso |
|---|---|---|---|---|---|
| Equipo de referencia | AMD Ryzen 7 7800X3D | — | NVIDIA GeForce RTX 5070 Ti | Windows 11 | Gate completo, releases y mediciones de rendimiento |
| Equipo secundario | AMD Ryzen 3 PRO 4350G (4 núcleos) | 8 GB (7,3 GB utilizables) | AMD Radeon Graphics integrada; monitor a 59 Hz | Windows 10 Pro 10.0.19045 | Documentación, gate de la sub-fase P3 y, en la versión 2.0.0, pruebas GUT, gate y mediciones de rendimiento |

Nota. Datos de los equipos según `docs/STATUS.md` y `docs/TUNING.md`. Software en los dos equipos: Godot 4.7.2-stable
de consola en `.tools\godot\`, GUT 9.7.1, Rapier 2D 0.36.0 y GDScript-formatter 0.27.0 (versiones y hashes en
`VERSIONS.md`). Las pruebas de red usan 127.0.0.1 y el puerto UDP 24565. No hay pruebas en navegador porque no hay
versión web.

### 6.1.5 Criterios de entrada y de salida

Criterios de entrada (se puede empezar a probar una versión cuando):

1. El commit está en la rama que se va a entregar y el árbol no tiene cambios sin commit.
2. `tools\import.ps1` termina sin errores.
3. `tools\fmt.ps1 -Write` dejó el código con el formato del proyecto.

Criterios de salida (una versión se puede entregar cuando):

1. El gate completo está en verde: import, lint y formato sin fallos, el 100 % de las pruebas unitarias aprobadas, todas
   las corridas M1 y todos los pares M2 en verde, con 2 intermitentes como mucho (ADR-007).
2. Al menos el 95 % de los casos funcionales aprobados sobre la versión.
3. Ningún defecto de severidad crítica o alta abierto.
4. Cada requisito de la matriz de trazabilidad (Anexo E) tiene al menos una prueba con resultado.

La versión 1.0.0 cumple los criterios 1 y 2: su gate está en verde (6.2) y pasan los 63 casos funcionales (6.3). No
cumple del todo los criterios 3 y 4: DF-04 (alta) sigue abierto (6.6) y RNF-07 no tiene una prueba sobre esta versión
(6.7).

La versión 2.0.0 se evalúa igual. El 100 % de las pruebas unitarias pasa (2067 de 2067, 6.2) y los casos funcionales
se apoyan en las mismas pruebas automáticas, más las de la fase 10 (6.3). El criterio 1 completo depende del gate,
cuyo resultado en el equipo secundario está en 6.2. Los criterios 3 y 4 siguen como en la versión 1.0.0: DF-04 sigue
abierto y RNF-07 sigue sin prueba en otro PC.

### 6.1.6 Roles y calendario

El grupo tiene tres integrantes: Erick Ocampo (líder técnico y desarrollo), Daniel Arteaga (calidad y pruebas) y
Andres Rodriguez (diseño y documentación). Erick escribió las pruebas unitarias y los escenarios junto con el código,
corrió el gate antes de cada commit y jugó cada sub-fase en las sesiones de 6.5.

Tabla: Calendario de pruebas por iteración {#tab:d8-calendario}

| Iteración | Fechas | Pruebas |
|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 | Gate desde la sub-fase 0d: pruebas unitarias y escenarios del ragdoll, la red y el combate; hito H1 (control del stickman) validado por Erick |
| I2 | 2026-10-12 a 2026-10-16 | Gate en cada commit; reintento de pares intermitentes (ADR-007); primera build y primeras pruebas a mano de Erick en dos PCs (`docs/PRUEBAS.md`) |
| I3 | 2026-10-17 a 2026-10-21 | Gate en cada commit; partida por internet probada a mano por Erick entre dos redes (H-04); gate completo de la versión 0.2.0 |
| I4 | 2026-10-23 a 2026-10-26 | Gate completo de cada sub-fase P1 a P10 (pull requests #1 a #14) y de las herramientas del video demo; sesiones de juego de Erick (6.5); gate de la versión 1.0.0 |
| I5 | 2026-10-27 a 2026-10-28 | Gate completo de cada sub-fase 10a a 10j, con escenarios nuevos (`woods_art`, `brand_art`, `controls_icons`) y la medición de contraste y rendimiento de cada tema |
| I6 | 2026-12-04 | Pruebas GUT con reporte JUnit sobre el código de la versión 2.0.0; mediciones de rendimiento 2 × 3 (6.4); gate completo en el equipo secundario |

## 6.2 Pruebas unitarias automatizadas

El proyecto usa GUT 9.7.1 (Bitwes, s. f.), instalado en `addons/gut/` (versión en `addons/gut/plugin.cfg` y en
`VERSIONS.md`). La guía cita la 9.5.0, que es la de Godot 4.5; con Godot 4.7.2 se usa la 9.7.1 (ADR-011). En la versión 2.0.0 hay
**156 archivos de prueba con 2067 funciones `test_`** en `tests/unit/` (152 y 2042 en la versión 1.0.0) (la guía usa `test/unit`; la ruta real la fija
`.gutconfig.json`). Cada archivo extiende `GutTest`; la física se espera con `await wait_physics_frames(n)` y solo se
comprueban umbrales sobre ventanas de ticks, nunca trayectorias exactas.

Las pruebas se ejecutan por línea de comandos con el script del proyecto, que lanza el Godot de consola fijado con GUT
y exporta el resultado en formato JUnit XML:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
```

Por dentro, `tools\run_tests.ps1` llama a `Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 120 -s
addons/gut/gut_cmdln.gd -gexit -gjunit_xml_file=<proyecto>/.out/gut.xml`, y los directorios salen de
`.gutconfig.json` (`res://tests/unit/`). El script da verde solo si no hay líneas de error en el log, el XML existe y
tiene al menos una prueba y 0 fallos (ADR-001).

La @tab:pu (Anexo C) es la lista de las 108 pruebas unitarias que cita el documento, con el requisito o la regla que
verifica cada una; cubren reglas de negocio, daño y knockback, vidas, máquinas de estado, movimiento, habilidades,
armas, trampas, guardianes, niveles, pausa, créditos, partidas encadenadas, guardado y carga (también con el archivo
ausente o dañado), red y entrada. PU-109 a PU-112 son las de la fase 10. Todas pasan en la versión 2.0.0.

**Reporte de la última ejecución.** El 2026-12-04, sobre el código de la versión 2.0.0 (`main` en `a3985e3`; los
commits de I6 solo cambian documentación y el número de versión), `tools\run_tests.ps1` dio `tests=2067 failures=0`,
sin líneas de error en el log. El XML JUnit está en `docs/pruebas/reporte_gut_v2.0.0.xml`: 2067 pruebas aprobadas y 0
fallidas, en 156 suites.

**Gate completo sobre la versión 2.0.0.** El 2026-12-04, en el equipo secundario, `tools\gate.ps1` dio
`Gate: FAIL en M1 perf4 seed 1 | import OK | lint OK | fmt OK | gut 2067/2067`: import, reglas, formato y GUT en verde,
y fallo en `perf4` con 1,695 ms por tick (umbral 1,5 ms), el mismo fallo de procesador de DF-27. El gate para en el
primer fallo de M1, así que no corrieron los demás escenarios ni los pares de red. El umbral no se tocó. El último
gate completo en verde sobre el mismo código del juego es el de `91e964a` (10j), corrido en el PC de referencia.

La @tab:d8-pu-resultado muestra cómo creció el conjunto de pruebas en las sub-fases del parcial. Cada fila es la línea
`Gate:` del commit que cerró la sub-fase, todas en verde. La línea del gate completo sobre la versión 1.0.0 es
`import OK | lint OK | fmt OK | gut 2042/2042 | M1 290/290 | M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)`.

Tabla: Resultado del gate en cada sub-fase del parcial {#tab:d8-pu-resultado}

| Sub-fase o versión | Pull request | Commit | Pruebas GUT aprobadas | Corridas M1 | Pares M2 |
|---|---|---|---|---|---|
| Versión 0.2.0 | — | `76e0963` | 1961 de 1961 | 262 de 262 | 176 de 176 |
| P3 Input Map | #1 | `0115940` | 1968 de 1968 | 262 de 262 | 176 de 176 |
| P1 Pausa y `Reiniciar ronda` | #2 | `07e82af` | 1975 de 1975 | 263 de 263 | 176 de 176 (1 intermitente) |
| P2 Créditos | #3 | `a45d4a9` | 1980 de 1980 | 265 de 265 | 176 de 176 |
| P4 Golpes en todo el cuerpo | #4 | `892d3e0` | 1983 de 1983 | 267 de 267 | 176 de 176 |
| P5 Aviso `SIN BALAS` | #5 | `c25eac7` | 1987 de 1987 | 268 de 268 | 176 de 176 |
| P6a Cuerpo como el original | #6 | `bf2c90b` | 1996 de 1996 | 270 de 270 | 176 de 176 (1 intermitente) |
| P6b Media luna y manchas | #7 | `9aa367b` | 1999 de 1999 | 271 de 271 | 176 de 176 |
| P7 Trampas mortales | #8 | `887e005` | 2002 de 2002 | 271 de 271 | 176 de 176 |
| P8a Fases de los guardianes | #9 | `203c407` | 2012 de 2012 | 275 de 275 | 176 de 176 |
| P6c Golpe con todo el cuerpo | #10 | `cbe9634` | 2020 de 2020 | 277 de 277 | 176 de 176 |
| P6d Correr como el original | #11 | `14c5885` | 2024 de 2024 | 279 de 279 | 176 de 176 |
| P8b Ataque nuevo de los guardianes | #12 | `1cfdede` | 2033 de 2033 | 283 de 283 | 177 de 177 |
| P9 Agacharse | #13 | `2067f0a` | 2038 de 2038 | 285 de 285 | 177 de 177 |
| P10 Partidas encadenadas | #14 | `4dc40ea` | 2041 de 2041 | 287 de 287 | 177 de 177 |
| Herramientas del video demo | — | `add8273` | 2042 de 2042 | 290 de 290 | 177 de 177 |
| 10a Bosque | — | `60707fb` | 2051 de 2051 | 291 de 291 | 177 de 177 (1 intermitente) |
| 10b Fábrica | — | `49a3856` | 2054 de 2054 | 292 de 292 | 177 de 177 |
| 10c Castillo | — | `8f101d0` | 2054 de 2054 | 293 de 293 | 177 de 177 |
| 10d Láser | — | `922f531` | 2054 de 2054 | 294 de 294 | 177 de 177 |
| 10e Lava | — | `081363f` | 2054 de 2054 | 295 de 295 | 177 de 177 (1 intermitente) |
| 10f Halloween | — | `df8099d` | 2054 de 2054 | 296 de 296 | 177 de 177 |
| 10g Jefes | — | `13618e1` | 2054 de 2054 | 297 de 297 | 177 de 177 |
| 10h Fuentes | — | `96747fa` | 2054 de 2054 | 297 de 297 | 177 de 177 |
| 10i Logo y siluetas | — | `d581c42` | 2060 de 2060 | 298 de 298 | 177 de 177 |
| 10j Iconos de mando | — | `91e964a` | 2067 de 2067 | 299 de 299 | 177 de 177 |
| Versión 2.0.0 (solo GUT) | — | `a3985e3` | 2067 de 2067 | — | — |

Nota. Fuente: la línea `Gate:` de cada commit; la de P3, de `docs/STATUS.md` (sección "P3 integrada en el PC de
referencia"). Un intermitente es un par M2 que falló una vez y pasó las 5 repeticiones (ADR-007): `ko_stocks/m3` en P1,
`mech_platform/rider_host` en P6a, `guns2/lag_late` en 10a y `guns/host_shoots_late` en 10e. Las sub-fases 10a a 10j
no tienen pull request: se hicieron en `main` (5.3.6).

## 6.3 Casos de prueba funcionales

Se especificaron **63 casos de prueba funcionales** (la guía pide 20), trazados a los requisitos y a las historias de
usuario (Anexo E). Ninguno se ejecutó a mano: cada caso está respaldado por las pruebas automáticas que lo cubren, que
corren en el gate. Casi todos son escenarios (`src/debug/scenarios/sc_<nombre>.gd`) que corren dentro de la escena
`Main` real, con entrada simulada por el mismo camino que un teclado o un mando, y terminan con `HARNESS_DONE ok` o con
el motivo del fallo; algunos son pruebas GUT, y CP-61 es el gate entero. Los escenarios se ejecutan desde el proyecto
con el Godot de consola, no desde el `.exe` exportado. La @tab:cp-resumen (Anexo D) los lista con su tipo, técnica,
prueba automática que lo cubre y resultado.

Resultado en la versión 1.0.0: **63 de 63 casos pasan**, porque todas sus pruebas pasaron en el gate de esa versión.

Resultado en la versión 2.0.0: **67 de 67 casos pasan**. Los 63 de la versión 1.0.0 y CP-70 a CP-73 están cubiertos
por pruebas que pasaron en el último gate completo, el de la sub-fase 10j (`91e964a`, 2026-10-28:
`import OK | lint OK | fmt OK | gut 2067/2067 | M1 299/299 | M2 177/177`). Después de ese commit solo cambiaron archivos
de `docs/` (`git diff --name-only 91e964a a3985e3`) y, en la versión 2.0.0, el número de versión, así que el código
del juego que se entrega es el que pasó ese gate. Las pruebas GUT se repitieron el 2026-12-04 sobre ese código con el
mismo resultado (2067 de 2067). La guía pide 30 casos ejecutados sobre el build; aquí se ejecutan como escenarios
dentro del juego desde el proyecto, no a mano sobre el `.exe` exportado.

Las tablas siguientes muestran tres casos con todos los campos de la Tabla 26 de la guía: uno de un movimiento
especial, uno de persistencia y uno de la pausa local.

Tabla: CP-25. Movimiento especial Blink {#tab:d8-cp-25}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-25. Movimiento especial Blink |
| Requisito y HU que verifica | RF-23 / HU-22 |
| Tipo y técnica | Funcional y de regresión, automático; partición de equivalencia por dirección (8 direcciones) y valores límite (sin sitio, junto al canto del suelo, junto a la zona de muerte) |
| Precondiciones y datos | Nivel de prueba con suelo de 1200 × 48 px; jugador amarillo con la habilidad `Blink` (`data/abilities/blink.tres`: 200 px, `cooldown_ticks` 720) y un rival verde |
| Pasos | 1. De pie, blink en horizontal. 2. A mitad del enfriamiento, pulsar otra vez y enviar una petición falsa al anfitrión. 3. Machacar el botón hasta que vuelva a salir. 4. En el aire, un blink hacia cada una de las 8 direcciones. 5. Blink hacia abajo sobre el suelo, de pie (sin sitio) y en diagonal. 6. Blink hacia el canto del suelo y hacia fuera de la zona de muerte |
| Resultado esperado | 1. Recorre 200 px en un tick sin separar articulaciones, y el títere de otro PC nunca se ve a medio camino. 2. No hace nada y el anfitrión rechaza la petición. 3. El siguiente blink sale a los 6,0 s del primero. 4. 200 px en la dirección apuntada. 5. Se queda en el último sitio libre, nunca dentro del suelo; sin sitio no sale y el enfriamiento no empieza. 6. Se queda pegado al canto y dentro del margen de la zona de muerte |
| Prueba automática que lo cubre | Escenario `ability_blink` (M1, semillas 1, 2 y 3; M2 `user_host` y `user_client`); guion en `src/debug/scenarios/sc_ability_blink.gd` |
| Resultado obtenido | Igual que el esperado en las tres semillas y en los dos pares de red |
| Estado y versión | Pasa en la versión 1.0.0 (gate de la versión, 6.2) |
| Defecto asociado | DF-19, corregido en `1113c47` |

Tabla: CP-10. Cambiar todos los ajustes y guardarlos {#tab:d8-cp-10}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-10. Cambiar todos los ajustes y guardarlos |
| Requisito y HU que verifica | RF-09, RF-43 / HU-09 |
| Tipo y técnica | Funcional y de regresión, automático; valores límite (extremos de cada rango) y persistencia entre dos procesos |
| Precondiciones y datos | Archivo de ajustes de prueba (`--settings-file`), borrado al empezar; valores por defecto `master_volume=80 sfx_volume=100 music_volume=70 fullscreen=0 vsync=1 screen_shake=100 show_help=1 glow=1 pad_deadzone=25` |
| Pasos | 1. Comprobar los valores por defecto y los tres buses de audio. 2. Abrir el menú, entrar en `Opciones` y recorrer todas las filas con teclado y después con la cruceta de un mando. 3. Cambiar todos los valores y salir de tres formas (Esc, B y `Volver`). 4. En otro proceso, arrancar con el mismo archivo. 5. Abrir la pantalla y comprobar que nada se sale ni se pisa |
| Resultado esperado | 1. Valores y buses por defecto. 2 y 3. Cada cambio se aplica al momento y se guarda al salir: `master_volume=65 sfx_volume=90 music_volume=85 fullscreen=0 vsync=0 screen_shake=70 show_help=0 glow=1 pad_deadzone=25`. 4. El segundo proceso encuentra esos valores en los ajustes, en los buses y en la pantalla. 5. Todo cabe |
| Prueba automática que lo cubre | Escenario `options` (M1, semillas 1, 2 y 3); guion en `src/debug/scenarios/sc_options.gd` |
| Resultado obtenido | Igual que el esperado en las tres semillas |
| Estado y versión | Pasa en la versión 1.0.0 (gate de la versión, 6.2) |
| Defecto asociado | DF-29, corregido en `968cfb1` |

Tabla: CP-07. Pausar la partida local {#tab:d8-cp-07}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-07. Pausar la partida local |
| Requisito y HU que verifica | RF-06 / HU-06 |
| Tipo y técnica | Funcional y de regresión, automático; partición de equivalencia (partida local frente a partida en red) y valores límite (movimiento máximo en pausa, ticks para volver a moverse) |
| Precondiciones y datos | Partida en este PC, sin sesión de red, con un jugador de teclado (KB1) corriendo; para la parte de red, un anfitrión y un cliente en 127.0.0.1 |
| Pasos | 1. Con el jugador corriendo, pulsar Esc. 2. Esperar 240 ticks con el menú abierto. 3. Cerrar el menú. 4. Abrir el menú durante la cuenta atrás y en el fin de ronda. 5. En red, abrir el menú en el cliente y después en el anfitrión |
| Resultado esperado | 1 y 2. Se abre `MatchMenu`; ningún cuerpo del stickman se mueve más de 1 px, la hora de la partida y el reloj de la ronda no avanzan y la fase no cambia. 3. El stickman vuelve a moverse en 2 ticks o menos, sin salto en la hora. 4. La cuenta atrás y el fin de ronda no avanzan hasta cerrar el menú. 5. El menú se abre, pero la partida sigue en el otro proceso |
| Prueba automática que lo cubre | Escenarios `pause_local` (M1, semilla 1) y `match_menu` (M1, semillas 1, 2 y 3; M2 `basic`); `tests/unit/test_pause_clock.gd` (5 pruebas) |
| Resultado obtenido | Igual que el esperado |
| Estado y versión | Pasa en la versión 1.0.0 (gate de la versión, 6.2) |
| Defecto asociado | Ninguno |

## 6.4 Pruebas de rendimiento

Los requisitos de eficiencia de desempeño son tres: la tasa de cuadros con 4 jugadores (RNF-01), el coste de la
física con la carga máxima (RNF-02) y la carga de un nivel (RNF-03). Se miden con tres escenarios:

- **La carga máxima de física** (`perf4`, en el gate): 4 stickmen y 12 cuerpos sueltos durante 3600 ticks (los 120
  primeros son de calentamiento). Mide con el reloj de la máquina cuánto tarda cada tick de física, que tiene un
  presupuesto de 8,33 ms a 120 Hz, y falla si la media pasa de 1,5 ms, el p99 de 4,0 ms o alguna articulación se
  separa más de 6 px. Corre solo, sin otros procesos de Godot a la vez.
- **La transición entre niveles** (`levels_all` y `match_flow`, en el gate): `levels_all` carga y descarga los 6
  niveles de escena (el de prueba y los 5 del tema clásico) y falla si una carga pasa de 50 ms; `match_flow` falla si
  la carga sincronizada en red pasa de 500 ms.
- **El tiempo por frame con ventana** (`fx_showcase` semilla 30, fuera del gate porque necesita ventana): el nivel más
  ancho con 4 jugadores moviéndose y ráfagas de partículas, sin sincronización vertical; falla si el p95 del tiempo
  entre frames llega a 8,3 ms o si algún frame pasa de 33 ms.

La @tab:rendimiento es la Tabla 27 de la guía.

Tabla: Resultados de rendimiento {#tab:rendimiento}

| RNF | Escenario | Métrica | Umbral | Medición | Cumple | Evidencia |
|---|---|---|---|---|---|---|
| RNF-02 | `perf4`: 4 stickmen y 12 cuerpos, 3600 ticks | Media de ms por tick de física | ≤ 1,5 ms | 0,83 ms de media en tres corridas sueltas (equipo de referencia, 2026-10-23) | Sí | `docs/STATUS.md`, sección "P3 integrada en el PC de referencia" |
| RNF-02 | `perf4` | p99 de ms por tick y separación máxima de articulaciones | ≤ 4,0 ms; ≤ 6 px | Dentro del umbral: el escenario falla si no lo está, y pasa en el gate de la versión 1.0.0 | Sí | Línea `Gate:` de la versión (6.2) |
| RNF-03 | `levels_all`: los 6 niveles de escena; `match_flow`: carga en red | Carga de un nivel | ≤ 50 ms en local; ≤ 500 ms sincronizada en red | Dentro del umbral: los dos escenarios fallan si no lo está, y pasan en el gate de la versión 1.0.0 | Sí | Línea `Gate:` de la versión (6.2) |
| RNF-01 | `fx_showcase` semilla 30: nivel más ancho, 4 jugadores, ráfagas, ventana sin sincronización vertical | Tiempo por frame (media y p95) | p95 < 8,3 ms; promedio ≥ 60 FPS (≤ 16,7 ms por frame) | Media 1,223 ms (unos 818 FPS); p95 1,914 ms (equipo de referencia, RTX 5070 Ti, 2026-10-13) | Sí, para el promedio y el p95; el mínimo no se registró | `docs/TUNING.md`, sección "Dibujo del stickman", tabla de rendimiento |

Nota. `perf4` mide con el reloj de la máquina, así que depende del procesador y de lo que corra a la vez: el
2026-10-23, en el equipo secundario, dio una media de 1,745 ms y no pasó (DF-27); en el equipo de referencia pasa con
un 45 % de margen. La medición de `fx_showcase` es una sola corrida, con el proyecto del 2026-10-13 (commit
`9c634dd`) y con otros procesos de Godot abiertos en el mismo equipo, como anota `docs/TUNING.md`.

Lectura: la física de la carga máxima usa un 10 % del presupuesto de un tick y cargar un nivel es casi instantáneo,
así que el cuello de botella posible es el dibujo. La única medición con ventana deja el p95 del tiempo por frame en
menos de un cuarto del límite de 8,3 ms. No hay mediciones de FPS con el panel Debugger de Godot (Godot Engine,
s. f.-b), que es el método que propone la guía: los escenarios miden el tiempo por frame con su propio reloj.

### 6.4.1 Mediciones de la versión 2.0.0 (2 escenarios × 3 mediciones)

La guía del parcial final pide al menos dos escenarios reproducibles con tres mediciones cada uno, en el equipo de
referencia, con el estado de la sincronización vertical declarado, y una optimización integrada por un pull request
`perf` con sus tres mediciones de después (sección 13.4). El 2026-12-04 se midieron los dos escenarios tres veces cada
uno, uno detrás de otro y sin otros procesos de Godot abiertos, en el **equipo secundario** (@tab:d8-entorno), porque
es el equipo donde se preparó la versión 2.0: Ryzen 3 PRO 4350G, gráficos integrados AMD Radeon, 7,3 GB de RAM
utilizables, Windows 10 Pro, monitor a 59 Hz, Godot 4.7.2-stable de consola y el código de `main` en `a3985e3`.

- **E1, carga máxima de física.** `tools\run_scene.ps1 -Scenario perf4 -Seconds 40`: 4 stickmen con músculos y 12
  cuerpos sueltos en el nivel de prueba, 3600 ticks (los 120 primeros de calentamiento), sin ventana y con
  `--fixed-fps 120`. Mide con el reloj de la máquina lo que cuesta cada tick (física y scripts). La sincronización
  vertical no aplica porque no hay ventana.
- **E2, dibujo con 4 jugadores.** `tools\run_scene.ps1 -Scenario fx_showcase -Seed 30 -Visual -Seconds 40`: ventana de
  1280 × 720 en el nivel 4 («El puente», el más ancho de los hechos a mano), 4 jugadores moviéndose y ráfagas de
  partículas durante 2640 ticks (22 s). **Sincronización vertical desactivada** por el propio escenario
  (`DisplayServer.window_set_vsync_mode(VSYNC_DISABLED)`), para medir lo que cuesta el frame y no la frecuencia del
  monitor. Lee los monitores de `Performance` y los tiempos de dibujo de `RenderingServer`.

Tabla: Resultados de rendimiento de la versión 2.0.0 {#tab:rendimiento-2x3}

| RNF | Escenario | Métrica (monitor) | Umbral | Medición 1 / 2 / 3 (promedio) | Después | PR de optimización | Cumple | Evidencia |
|---|---|---|---|---|---|---|---|---|
| RNF-02 | E1 `perf4` | Media de ms por tick (reloj de la máquina) | ≤ 1,5 ms (presupuesto del tick: 8,33 ms) | 1,861 / 1,723 / 1,828 (1,804 ms) | No hubo | No hubo | No en este equipo (sí en el de referencia: 0,83 ms) | `docs/rendimiento/perf4_run1.json` a `_run3.json` |
| RNF-02 | E1 `perf4` | p99 de ms por tick | ≤ 4,0 ms | 3,184 / 2,396 / 2,982 (2,854 ms) | No hubo | No hubo | Sí | Igual |
| RNF-01 | E2 `fx_showcase` | Media del tiempo entre frames y FPS equivalentes | ≥ 60 FPS de media (≤ 16,7 ms) | 11,842 / 11,140 / 11,082 ms; 84,4 / 89,8 / 90,2 FPS (11,355 ms; 88,1 FPS) | No hubo | No hubo | Sí | `docs/rendimiento/fx_showcase_run1.json` a `_run3.json`; captura `fx_showcase_s30.png` |
| RNF-01 | E2 `fx_showcase` | Peor frame y frames de más de 33 ms (nunca menos de 30 FPS) | 0 frames de más de 33,3 ms | 70,8 ms y 9 frames / 20,8 ms y 0 / 19,0 ms y 0 | No hubo | No hubo | No en la medición 1; sí en la 2 y la 3 | Igual |
| RNF-01 | E2 `fx_showcase` | p95 del tiempo entre frames (umbral interno del escenario) | < 8,3 ms | 16,092 / 14,049 / 13,898 (14,680 ms) | No hubo | No hubo | No | Igual |
| — | E2 `fx_showcase` | Tiempo de dibujo en la GPU y en la CPU por frame (`RenderingServer`) | — (diagnóstico) | GPU 9,641 / 9,383 / 9,314 (9,446 ms); CPU 0,650 / 0,644 / 0,622 (0,639 ms) | — | — | — | Igual |

Nota. Los promedios son la media de las tres mediciones; los FPS equivalentes son 1000 dividido entre los ms por frame.
El JSON de cada corrida guarda también otros monitores (`TIME_PROCESS`, `TIME_PHYSICS_PROCESS`, partículas vivas);
la tabla usa el tiempo entre frames que mide el escenario, que es lo que ve el jugador.

**Lectura.** Con la sincronización vertical desactivada, el juego corre de media a 88 FPS en el equipo secundario, por
encima del umbral de 60 FPS de RNF-01. De los 11,4 ms que dura un frame de media, unos 9,4 ms son de dibujo en la GPU
integrada y 0,6 ms de dibujo en la CPU: el cuello de botella es la GPU (glow del motor, HDR 2D y MSAA 4×, 2.7.3), no el
código del juego. En el PC de referencia, con una RTX 5070 Ti, el mismo escenario da un p95 de 2,3 a 2,5 ms por frame
en cada tema (`docs/STATUS.md`, cierre de la fase 10). La física de E1 usa un 22 % del presupuesto de un tick en este
procesador. Los 9 frames lentos solo aparecieron en la medición 1; el escenario no guarda en qué momento de la corrida.

**Optimización.** No se hizo: Erick decidió medir sin optimizar (desviación D-08, 1.9). El análisis indica dónde
estaría la mejora en un equipo como este: apagar `Brillo (glow)` en `OPCIONES` (el escenario acepta `-Extra 'no-glow'`
para medirlo) o bajar el MSAA. Ninguno de los dos se aplicó ni se midió, así que no hay columna de «después» y no hay
pull request `perf`.

Las mediciones no usan el panel Profiler del editor: leen los mismos monitores de `Performance` desde el escenario,
para que se puedan repetir con un comando. La ficha del Anexo E de la guía queda cubierta por los dos escenarios
descritos arriba y los JSON de `docs/rendimiento/`.

## 6.5 Usabilidad y playtesting

**Parcial final.** La guía pide al menos una ronda con cinco testers externos, con protocolo, consentimiento,
tareas, métricas, cuestionario SUS y hallazgos enlazados a pull requests (sección 13.5). No hubo una ronda así. Lo
que hubo fueron partidas informales con la versión publicada del juego: en el salón de clase, con compañeros, y en
casa de Erick Ocampo, con su familia, jugando de a 4 jugadores en el mismo PC y en línea. Según Erick, el juego fue
bien recibido. De esas partidas no quedó registro: no hay protocolo escrito, ni consentimiento, ni hojas de sesión,
ni tiempos por tarea, ni número de testers anotado, ni SUS. Por eso no se presentan como una ronda de playtesting, no se
calcula ningún SUS y no se derivan hallazgos ni cambios de ellas (desviación D-10). Las plantillas del Anexo D de la
guía (hoja de sesión con las tareas T1 a T4 y el SUS adaptado) son el plan para una ronda formal futura (7.5).

**Parcial anterior (versión 1.0.0).** No hubo sesiones con testers externos. El playtesting lo hizo Erick Ocampo:
jugó la build de cada sub-fase y la comparó con el juego de referencia, *Stick Fight: The Game*. En las sub-fases P6a y P6c, además, grabó los dos juegos y
los comparó con un modelo de IA (Gemini), y el resultado se revisó fotograma a fotograma; los videos no se versionan.
Antes, el 2026-10-15, Erick probó a mano la primera build en dos PCs (`docs/PRUEBAS.md`), de donde salen los defectos
DF-01 a DF-04 (6.6).

### 6.5.1 Método

- **Objetivo:** que el juego se sienta como el de referencia (el cuerpo, el golpe, la carrera, el castigo de las
  trampas y de los guardianes) y que el flujo de la partida se entienda al jugar.
- **Participante:** Erick Ocampo, autor del proyecto y jugador del juego de referencia.
- **Build:** la de cada sub-fase, con su gate en verde; los mapas de Jefes (160 a 163) para los guardianes.
- **Registro:** cada hallazgo pasó a ser el pedido de una sub-fase, con su pull request, y su resultado quedó en
  `docs/STATUS.md`, `docs/DECISIONS.md` y `docs/TUNING.md`.

### 6.5.2 Métricas

Las sesiones no tienen métricas cuantitativas: la evaluación es cualitativa, y cada hallazgo se cierra cuando el
cambio está en la versión y, en los casos que lo indican, con la aprobación de Erick. La parte medible de RNF-04 (tres
ciclos completos sala > partida > resultados > sala hechos solo con las entradas del juego, y un rótulo en cada estado
de la sala) la comprueban los escenarios `ui_cycle` y `arena_lobby` (CP-01, CP-02, CP-04 y CP-09).

### 6.5.3 Hallazgos

Tabla: Hallazgos del playtesting {#tab:d8-hallazgos}

| ID | Hallazgo de Erick | Cambio realizado | Sub-fase, pull request y commit | Resultado |
|---|---|---|---|---|
| PT-01 | Las animaciones se veían "planas" frente a *Stick Fight* | De pie, recto y quieto; en el aire el cuerpo gira libre; aterrizaje más hondo; un golpe hace girar el cuerpo entero y uno fuerte deja 0,5 s de peso muerto | P6a, #6, `bf2c90b` | Integrado en la versión 1.0.0 |
| PT-02 | Faltaban los efectos de golpe del original | Media luna blanca del golpe (`StrikeTrail`) y manchas del color del golpeado (`FxParticles.KIND_SPLAT`) | P6b, #7, `9aa367b` | Integrado en la versión 1.0.0 |
| PT-03 | Caer en una trampa castigaba muy poco (10 a 15 %); en el original casi todas matan | Lava, láseres y paredes que aplastan matan; pinchos, sierra y bola de pinchos hacen 35, 30 y 40 % (ADR-014) | P7, #8, `887e005` | Integrado en la versión 1.0.0 |
| PT-04 | Pidió jefes más castigadores, con fases según el tiempo | Tres fases por la hora de la ronda, golpes de 25 a 30 % y avisos en rojo (ADR-015); un ataque nuevo por guardián, mortal en la fase 3 (ADR-016) | P8a, #9, `203c407`; P8b, #12, `1cfdede` | Integrado en la versión 1.0.0 |
| PT-05 | El puñetazo no parecía del original: el cuerpo no acompañaba | El jab tumba el pecho unos 73° y el golpe fuerte unos 85°, con los pies abiertos en zancada | P6c, #10, `cbe9634` | Erick lo aprobó |
| PT-06 | Correr era "totalmente diferente al original" | El pecho va a 41° de media, los pies se abren a 0,66 de la altura, los brazos ±55° y sale polvo hacia atrás | P6d, #11, `14c5885` | Erick: "ya me parece bien, me gusta cómo quedó" |
| PT-07 | Pidió poder agacharse con abajo | De pie, sin moverse y con abajo mantenido 15 ticks, el jugador se agacha; lo más alto del cuerpo queda a 64 px del suelo | P9, #13, `2067f0a` | Integrado en la versión 1.0.0 |
| PT-08 | Pidió encadenar partidas sin volver a la sala | Tras los resultados empieza la partida siguiente en otro nivel; cada jugador aparece cerca de donde quedó (ADR-017) | P10, #14, `4dc40ea` | Integrado en la versión 1.0.0 |
| PT-09 | El primer tráiler del video demo le pareció aburrido | Se rehízo tres veces hasta la versión final, una pelea de cuatro jugadores en mapas de temas distintos | Herramientas del video demo, `740df26` y `add8273` | Video final de 3:19 |

Nota. Fuentes: `docs/STATUS.md` (secciones de P6a a P10 y "Video demo del parcial") y `docs/DECISIONS.md`. Erick
descartó la comparación del reposo y del salto con el original (2026-10-26).

## 6.6 Registro de defectos

Se registran los defectos encontrados en las pruebas automáticas, en las pruebas a mano de Erick y en la revisión,
también los ya corregidos. La severidad mide el efecto en el juego (crítica: cierre o bloqueo; alta: impide una
funcionalidad; media: funciona con un error visible; baja: cosmética). Un defecto "resuelto" está corregido en el
commit indicado, que forma parte de la versión 1.0.0. La @tab:d8-defectos es la Tabla 33 de la guía del parcial
final. En I5 e I6 no apareció ningún defecto nuevo del juego; DF-27 volvió a darse el 2026-12-04 (6.4.1).

Tabla: Registro de defectos {#tab:d8-defectos}

| ID | Título | Cómo se detectó (fuente) | Esperado / obtenido | Severidad | Estado | Versión y fecha | Commit de corrección |
|---|---|---|---|---|---|---|---|
| DF-01 | Texto de ayuda siempre arriba | `docs/PRUEBAS.md:8` | Que no estorbe / sale siempre arriba en partida | Baja | Cerrado: no es defecto (`Ayuda en pantalla` = `Si` por defecto; Erick lo quitó desde Opciones y no quiere cambiar el valor por defecto) | Build del 2026-10-15 | — |
| DF-02 | La escopeta empuja al que dispara pero no a quien le da | `docs/PRUEBAS.md:9`; `data/weapons/shotgun.tres:12-20` | Que empuje al rival / cada perdigón es un golpe de 3 % con empuje calculado sobre 3 % | Media | Abierto | Build del 2026-10-15 | — |
| DF-03 | La granada atraviesa al rival en vez de explotar | `docs/PRUEBAS.md:10` | Explotar al tocarlo / solo choca con el mundo y explota al acabar la mecha (hecho a propósito en 6d) | Media | Abierto (Erick no ha elegido el comportamiento) | Build del 2026-10-15 | — |
| DF-04 | Con la espada, saltando, no consigue atacar | `docs/PRUEBAS.md:11` | Atacar en el aire / no ataca | Alta | Abierto (probable error; no reproducido con un escenario) | Build del 2026-10-15 | — |
| DF-05 | La intro "se partía por la mitad" | `docs/STATUS.md:4516-4528` | Caídas creíbles / el muñeco se doblaba en dos y Verde tiraba a Rojo sin tocarlo | Media | Resuelto | 0.2.0, 2026-10-21 | `7000834` |
| DF-06 | Teclas de prueba activas en el juego exportado | Cuerpo de `cc0e5b3` | Sin herramientas de prueba / K lanzaba al propio stickman, también en red | Alta | Resuelto | 2026-10-20 | `cc0e5b3` |
| DF-07 | Errores al cerrar con el login de EOS a medias | Cuerpo de `050a679` | Cierre limpio / líneas `ERROR` (`s_connectInterface is null`) | Baja | Resuelto | 2026-10-18 | `050a679` |
| DF-08 | La sala mostraba una IP inalcanzable | Cuerpo de `c09ad33` | La IP de la red local / la `172.20.64.1` del adaptador de WSL | Alta | Resuelto | 2026-10-17 | `c09ad33` |
| DF-09 | Buscar partida no encontraba al anfitrión entre cable y Wi-Fi | Cuerpo de `4ee6ef5` | Encontrarlo / los broadcast no llegaban | Alta | Resuelto | 2026-10-18 | `4ee6ef5` |
| DF-10 | La víctima de la lava se hundía de más con mala red | `docs/STATUS.md:4106-4126` | Rebotar igual que sin lag / la cadera bajaba hasta y = 216-231 en vez de 156 | Media | Resuelto | 2026-10-15 | `2e94b87` |
| DF-11 | Balas de más con mala red | Cuerpo de `07aa126` | Munición exacta / disparos fantasma (`guns2/lag` fallaba 5 de 5) | Media | Resuelto | 2026-10-14 | `07aa126` |
| DF-12 | Armas junto a trampas y armas que nunca reposan | `docs/STATUS.md:4036-4050` | Caer en sitio seguro / caían junto a trampas; una pistola sobre el ascensor del mapa 37 nunca reposaba | Media | Resuelto | 2026-10-14 | `03b9a93` |
| DF-13 | La ayuda se colaba en los resultados | `docs/STATUS.md:2506` | Banda limpia / el texto de ayuda se veía detrás | Baja | Resuelto | 2026-10-12 | `b4440ea` |
| DF-14 | Plataformas atravesables apiladas | Cuerpo de `762bd95` | Bajar o subir entre varias / no se podía | Alta | Resuelto | 2026-10-08 | `762bd95` |
| DF-15 | ENet perdía snapshots al conectar | `docs/DECISIONS.md:183-202` | Recibir todos / 121 de 152 y el títere 104 frames congelado | Alta | Resuelto | 2026-10-07 | `11f8059` (ADR-005) |
| DF-16 | Títere sin datos con latencia en dos tramos | Cuerpo de `ac0a5d0` | Interpolación continua / 98 a 99 % de frames sin datos con dos tramos y mala red | Media | Resuelto | 2026-10-07 | `ac0a5d0` |
| DF-17 | Pulsaciones cortas perdidas | Cuerpo de `5ca950d` | Contar toda pulsación / una de menos de un tick se perdía | Media | Resuelto | 2026-10-07 | `5ca950d` (`ButtonLatch`) |
| DF-18 | El golpeado "saltaba" al levantarse | `docs/STATUS.md:1397-1398` | Levantarse suave / lo ponía de pie de golpe | Media | Resuelto | 2026-10-08 | `40118ca` |
| DF-19 | El títere del Blink se veía a medio camino | `docs/STATUS.md:2250-2255` | Desaparecer y aparecer / 1 de cada 4 se veía a 78,8 px de los extremos | Media | Resuelto | 2026-10-08 | `1113c47` |
| DF-20 | La embestida hacía de pértiga | `docs/STATUS.md:2225-2227` | Avance horizontal / salía 82-128 px hacia arriba | Media | Resuelto | 2026-10-08 | `7db44a8` |
| DF-21 | El stickman resbalaba parado | `docs/STATUS.md:3540-3541` | Quieto / 10 px cada 5 s (ahora 0,8 px) | Baja | Resuelto | 2026-10-13 | `611123b` |
| DF-22 | Godot 4.7.2 se cuelga con `Array[PackedStringArray]` | `docs/STATUS.md:1689-1690` | Recorrer la tabla / cuelgue (código -1073741819) | Crítica (del motor; evitada) | Resuelto con un rodeo (tabla plana `PackedStringArray`) | 2026-10-08 | `968cfb1` |
| DF-23 | El anfitrión descartaba un disparo bueno tras un teletransporte (`pistol/m3`) | `docs/STATUS.md:3214-3229` | Aceptarlo / descartado con `ORIGIN` | Alta | Resuelto | 2026-10-13 | `b532b2b` |
| DF-24 | Armas flotando sobre cajas rompibles | `docs/STATUS.md:3230-3231` | Caer al suelo / quedaban a 64 px del suelo al romperse la caja | Media | Resuelto | 2026-10-13 | `b532b2b` |
| DF-25 | Jugador despegado de una caja que cae (cliente) | `docs/STATUS.md:4243-4249` | Seguir encima / 60-72 px (límite 60) | Media | Resuelto en parte (27-36 px); queda DT-01 | 2026-10-15 | `057ca91` |
| DF-26 | Pares de red intermitentes en M2 | `docs/STATUS.md:4506-4507` | Gate estable / fallos de tiempos distintos en cada gate; desde el 2026-10-19, 9 al día | Media (del banco de pruebas) | Abierto (mitigado con ADR-007) | Desde 2026-10-14 | `9998b97` (mitigación) |
| DF-27 | `perf4` falla en el equipo secundario | `docs/STATUS.md:4556-4559` | Media ≤ 1,5 ms / 1,745 ms el 2026-10-23; 1,861, 1,723 y 1,828 ms el 2026-12-04 | Media (del banco de pruebas) | Abierto (depende del procesador: pasa en el equipo de referencia) | Árbol con P3, 2026-10-23; v2.0.0 | — |
| DF-28 | Gate verde sin el escenario nuevo | `docs/STATUS.md:4468-4470` | Escenario `lore_ending` en el gate / la edición de `gate.ps1` no se aplicó | Baja (de proceso) | Resuelto | 2026-10-19 | `352e5cf` |
| DF-29 | Opciones: el ratón no pulsaba `Volver` | `docs/STATUS.md:1687-1688` | Volver / la fila tomaba el clic como cambio de valor | Media | Resuelto | 2026-10-08 | `968cfb1` |
| DF-30 | La espada de la Armadura pasaba por encima de un jugador de pie | `docs/STATUS.md:4743-4744` | Dar a quien está de pie / volaba a 130 px del suelo y no daba a nadie | Alta | Resuelto (ahora va a 90 px) | 2026-10-25 | `203c407` |
| DF-31 | Par `boss_attacks/lethal_client` intermitente | `docs/STATUS.md:4826-4830` | Mismo número de eventos en los dos procesos / a veces (1 de 5) `last_event_seq` 13 frente a 12 | Media (del banco de pruebas) | Resuelto: el paso del escenario acaba a la misma hora de la ronda en los dos procesos | 2026-10-26 | `4dc40ea` |

Nota. Las fuentes dan los pasos para reproducir cada defecto: `docs/PRUEBAS.md` (pruebas a mano de Erick), el cuerpo
del commit de corrección o la sección de `docs/STATUS.md` indicada.

Resumen: 31 defectos. De ellos, 25 resueltos (DF-25 solo en parte y DF-22 con un rodeo de un fallo del motor), 1
cerrado porque no era un defecto (DF-01) y 5 abiertos: DF-02, DF-03 y DF-04 (de las pruebas a mano de Erick) y DF-26 y
DF-27 (del banco de pruebas). Ninguno de los abiertos es crítico. DF-04 (la espada no ataca en el aire) es de severidad
alta: la versión 1.0.0 se entregó con él abierto, sin cumplir el criterio de salida 3, y sigue registrado en
`docs/PRUEBAS.md`.

## 6.7 Matriz de trazabilidad

La matriz de trazabilidad (@tab:trazabilidad, Anexo E) tiene una fila por cada uno de los 61 requisitos funcionales y
los 16 no funcionales de la versión 2.0.0, en el mismo orden y con el mismo ID que @tab:rf y @tab:rnf. Cada fila recorre la cadena completa que se demuestra en la sustentación: el requisito, su
historia de usuario o caso de uso, su diseño (diagrama del capítulo 4, patrón o ADR), la escena o el nodo, el script y
la función, la prueba unitaria, el caso funcional y el resultado con su versión. La columna de código da la ruta y el
nombre de la función tal como están en el repositorio, para abrirlos en vivo en el editor.

Estado de las cuatro condiciones de la guía:

1. **Todo requisito tiene al menos una prueba.** 74 de los 77 requisitos tienen una prueba automática que pasa sobre
   el código de la versión 2.0.0 (6.2 y 6.3). RNF-01 tiene una medición de rendimiento fuera del gate (6.4.1) y RNF-15,
   una inspección del repositorio. RNF-07 (el build en dos PCs con Windows 10 y 11) no tiene una prueba sobre la
   versión 2.0.0: su evidencia sigue siendo la primera build, que arrancó en dos PCs (H-03). RNF-02 pasa en el PC de
   referencia y no en el equipo secundario (6.4.1).
2. **Toda prueba remite a un requisito.** Cada una de las 112 pruebas unitarias del Anexo C y cada uno de los 67 casos
   funcionales del Anexo D nombra los requisitos que verifica.
3. **Todo script y escena principal aparece en una fila.** `main.tscn` y los niveles, los 5 autoloads y los nodos de
   `Main` de la @tab:d5-componentes están en las filas de sus requisitos.
4. **Toda funcionalidad observable del build tiene su fila.** Los requisitos salen del GDD y de un recorrido del build
   (capítulo 3); lo que añadieron las sub-fases P4 a P10 tiene sus propios requisitos, RF-51 a RF-57, y lo de la fase 10, RF-58 a RF-61.

Tabla: Resumen de cobertura de la matriz de trazabilidad {#tab:cobertura}

| Medida | Valor |
|---|---|
| Requisitos en la matriz | 77 (61 RF y 16 RNF) |
| Requisitos con al menos una prueba automática aprobada sobre el código de la versión 2.0.0 | 74 (96 %) |
| Requisitos verificados por otra vía | 2: RNF-01 (medición con ventana, 6.4.1) y RNF-15 (inspección del repositorio) |
| Requisitos sin prueba sobre la versión 2.0.0 | 1: RNF-07 (build en dos PCs) |
| Pruebas unitarias citadas y aprobadas | 112 de 112 (en total: 2067 de 2067) |
| Casos funcionales aprobados | 67 de 67 (100 %) |
| Cobertura de requisitos (con prueba o verificación) | 76 de 77 (98,7 %) |

Nota. Cifras contadas sobre los anexos C, D y E.

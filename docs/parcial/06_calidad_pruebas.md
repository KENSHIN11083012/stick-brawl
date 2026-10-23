# 6. Calidad y pruebas

Este capítulo describe cómo se comprueba que Super Stick Brawl hace lo que dicen los capítulos 2 a 4: el plan de
pruebas, las pruebas unitarias automatizadas, los casos de prueba funcionales, las mediciones de rendimiento, el
protocolo de usabilidad con testers externos, el registro de defectos y la matriz de trazabilidad. Las tablas largas
(pruebas unitarias, casos funcionales y matriz) están en los anexos C, D y E.

<!-- Fuente de los hechos: docs/parcial/_ids.md (§5.1, §9, §10, §13.3) y docs/parcial/_hechos/04_calidad.md.
     Referencias del capítulo: docs/parcial/_refs/d8.md. Las tablas de los anexos C, D y E y la de defectos se generan
     desde _ids.md. -->

## 6.1 Plan de pruebas

El plan sigue la estructura de documentación de pruebas de ISO/IEC/IEEE 29119-3:2021 (International Organization for
Standardization [ISO], 2021): objetivo y alcance, elementos de prueba, tipos de prueba y técnica, entorno, criterios
de entrada y de salida, roles y calendario.

### 6.1.1 Objetivo y alcance

El objetivo es demostrar que cada requisito funcional y no funcional del capítulo 3 se cumple en el build entregado, y
evitar que un cambio rompa algo que ya funcionaba. Desde el primer día, ningún commit entra sin pasar el gate
(`tools\gate.ps1`), que encadena todas las pruebas automáticas: es la prueba de regresión de todas las fases.

Se prueba:

- la lógica del juego (reglas, daño y knockback, vidas, máquinas de estado, cálculos de movimiento, guardado y carga)
  con pruebas unitarias;
- cada funcionalidad del build, dentro de la escena `Main` real, con escenarios automáticos de uno o varios procesos;
- la partida en red, con dos o tres procesos en 127.0.0.1, con red buena y con mala red simulada;
- el rendimiento de la física y de la carga de niveles;
- el build exportado, su arranque y su uso por personas externas al grupo.

No se prueba:

- el código de terceros por dentro (Godot, Rapier 2D, EOSG, el EOS SDK, GUT): solo su integración;
- otros sistemas operativos ni la versión web, que están fuera del alcance (capítulo 1);
- la red real entre países: la partida por internet se probó a mano una vez, entre dos redes distintas (hito H-04).

### 6.1.2 Elementos de prueba

- **Proyecto:** el repositorio en el commit evaluado, con Godot 4.7.2-stable (ADR-011) y Rapier 2D 0.36.0 (ADR-002).
  Los resultados de este capítulo son de la versión 0.2.0 (commit `76e0963`, cuyo último gate completo es el de
  `7000834`) y, para la sub-fase P3, de la rama `feat/p3-input-map`.
- **Build:** `super-stick-brawl-win64.zip`, exportado con `tools\export.ps1` a partir del tag de la versión.
  [PENDIENTE: build y tag `v1.0.0`].
- **Escenas y scripts:** `src/game/main.tscn` (la única escena principal, 4.4.1), los niveles `src/levels/*.tscn`, los
  55 mapas de `data/maps/` y los 345 scripts `.gd` de `src/`.

### 6.1.3 Tipos de prueba y técnica

Tabla: Tipos de prueba, técnica y herramienta {#tab:d8-tipos}

| Tipo | Qué comprueba | Técnica | Herramienta | Cuándo corre |
|---|---|---|---|---|
| Unitaria | Funciones puras y clases sueltas: reglas, fórmulas, máquinas de estado, validación de datos, lectura de ajustes | Partición de equivalencia y valores límite sobre las entradas; tablas de casos (por ejemplo, la tabla de knockback por %) | GUT 9.7.1 (Bitwes, s. f.): `tests/unit/test_*.gd` con `tools\run_tests.ps1` | En cada gate |
| Integración | Varios sistemas juntos dentro de `Main`: entrada, física, combate, reglas, interfaz | Guion por pasos con umbrales sobre ventanas de ticks, nunca trayectorias exactas | Escenarios M1: `src/debug/scenarios/sc_<nombre>.gd` con `tools\run_scene.ps1`, sin ventana y a 120 ticks fijos por segundo | En cada gate (98 escenarios, 262 corridas) |
| Funcional | Cada requisito tal como lo vería el jugador | Casos con pasos y resultado esperado (Tabla 26 de la guía); automáticos o manuales en el build | Escenarios M1 y M2; build exportado | En cada gate (automáticos); en el build candidato (manuales) |
| Red | Que todos los PCs vean lo mismo, con red buena y mala | Pares de procesos en 127.0.0.1; mala red simulada con `--net-sim=50,10,3` (50 ms ± 10 ms y 3 % de pérdida); variantes `_late` con un proceso retrasado | Escenarios M2 con `tools\run_net_pair.ps1`, en tiempo real | En cada gate (176 pares de 56 escenarios) |
| Regresión | Que nada de lo anterior se rompa | Todas las pruebas anteriores en cada commit; los escenarios se añaden al gate y nunca se quitan | `tools\gate.ps1`, con su línea `Gate:` en el mensaje del commit | Antes de cada commit |
| Estática | Tipado, reglas de arquitectura y formato | Avisos del analizador elevados a error; 9 reglas de lint; formateador | `project.godot` (`[debug]`), `tools\check_rules.ps1`, `tools\fmt.ps1` | En cada gate |
| Rendimiento | Coste de la física y carga de niveles (RNF-02, RNF-03); tasa de cuadros (RNF-01) | 3 mediciones por escenario; comparación con el umbral del RNF | Escenarios `perf4` y `levels_all`; panel Debugger de Godot para FPS | En cada gate (`perf4` corre solo); FPS en el build candidato |
| Usabilidad | Que un jugador nuevo complete una partida sin ayuda (RNF-04) | Playtesting con pensamiento en voz alta, tareas cronometradas y cuestionario SUS (Brooke, 1996) | Build exportado; protocolo de 6.5 | Una vez con el build candidato |
| Aceptación e instalación | Que el build exportado arranca en un PC sin Godot y tiene los cinco elementos de la Tabla 3 | Casos manuales sobre el build; prueba de humo | `tools\smoke_build.ps1`; CP-39, CP-58 | En cada release |

Nota. Las cifras de escenarios y pares salen de `tools/gate.ps1:68-646`.

### 6.1.4 Entorno de prueba

Tabla: Equipos de prueba {#tab:d8-entorno}

| Equipo | Procesador | Memoria | Gráfica | Sistema operativo | Uso |
|---|---|---|---|---|---|
| Equipo de referencia | AMD Ryzen 7 7800X3D (8 núcleos) | 31 GB utilizables | NVIDIA GeForce RTX 5070 Ti | Windows 11 Pro 10.0.26200 | Gate completo, releases y mediciones de rendimiento |
| Equipo secundario | AMD Ryzen 3 PRO 4350G (4 núcleos) | 8 GB | [PENDIENTE: gráfica] | Windows 10 Pro 10.0.19045 | Documentación; prueba del build en Windows 10 |

Nota. Software en los dos equipos: Godot 4.7.2-stable de consola en `.tools\godot\`, GUT 9.7.1, Rapier 2D 0.36.0 y
GDScript-formatter 0.27.0 (versiones y hashes en `VERSIONS.md`). Las pruebas de red usan 127.0.0.1 y el puerto UDP
24565. Las pruebas no tienen navegador porque no hay versión web.

### 6.1.5 Criterios de entrada y de salida

Criterios de entrada (se puede empezar a probar una versión cuando):

1. El commit está en la rama que se va a entregar y el árbol no tiene cambios sin commit.
2. `tools\import.ps1` termina sin errores.
3. Para los casos manuales y el playtesting: el build se exportó desde el tag de la versión con `tools\export.ps1` y
   `tools\smoke_build.ps1` da verde.

Criterios de salida (una versión se puede entregar cuando):

1. El gate completo está en verde: import, lint y formato sin fallos, el 100 % de las pruebas unitarias aprobadas, todas
   las corridas M1 y todos los pares M2 en verde, con 2 intermitentes como mucho (ADR-007).
2. Al menos el 95 % de los casos funcionales aprobados en el build de la versión.
3. Ningún defecto de severidad crítica o alta abierto.
4. Cada requisito de la matriz de trazabilidad (Anexo E) tiene al menos una prueba con resultado.

### 6.1.6 Roles y calendario

- **Daniel Arteaga (calidad y pruebas):** ejecuta los casos manuales en el build, dirige las sesiones de playtesting y
  mantiene el registro de defectos.
- **Erick Ocampo (líder técnico y desarrollo):** escribe las pruebas unitarias y los escenarios junto con el código, y
  corre el gate antes de cada commit.
- **Andres Rodriguez (diseño y documentación):** prepara las tareas y el cuestionario del playtesting y comprueba que
  el documento coincide con los resultados.
- [PENDIENTE: que el equipo confirme el reparto de roles de prueba y los nombres de los testers externos].

Tabla: Calendario de pruebas por iteración {#tab:d8-calendario}

| Iteración | Fechas | Pruebas |
|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 | Gate desde la sub-fase 0d: pruebas unitarias y escenarios del ragdoll, la red y el combate; hito H1 (control del stickman) validado por Erick |
| I2 | 2026-10-12 a 2026-10-16 | Gate en cada commit; reintento de pares intermitentes (ADR-007); primera build y primeras pruebas a mano en dos PCs (`docs/PRUEBAS.md`) |
| I3 | 2026-10-17 a 2026-10-21 | Gate en cada commit; partida por internet probada a mano entre dos redes (H-04); gate completo de la versión 0.2.0 |
| I4 | 2026-10-23 a [PENDIENTE: fecha de entrega] | Gate de P1, P2 y P3; mediciones de rendimiento en el equipo de referencia (6.4); casos manuales en el build v1.0.0 y playtesting [PENDIENTE] |

## 6.2 Pruebas unitarias automatizadas

El proyecto usa GUT 9.7.1 (Bitwes, s. f.), instalado en `addons/gut/` (versión en `addons/gut/plugin.cfg` y en
`VERSIONS.md`). La guía cita la 9.5.0, que es la de Godot 4.5; con Godot 4.7.2 se usa la 9.7.1 (ADR-011). Hay **140
archivos de prueba con 1968 funciones `test_`** en `tests/unit/` (la guía usa `test/unit`; la ruta real la fija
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

La @tab:pu (Anexo C) es la lista de las 92 pruebas unitarias que cita el documento, con el requisito o la regla que
verifica cada una; cubren reglas de negocio, daño y knockback, vidas, máquinas de estado, movimiento, habilidades,
armas, niveles, guardado y carga, red y entrada. Todas pasan.

Tabla: Resultado de las pruebas unitarias {#tab:d8-pu-resultado}

| Ejecución | Pruebas | Aprobadas | Fallidas | Fuente |
|---|---|---|---|---|
| Último gate completo en verde (versión 0.2.0, commits `7000834` y `76e0963`, 2026-10-21) | 1961 | 1961 | 0 | Línea `Gate:` de los commits |
| Árbol con P3 (rama `feat/p3-input-map`, 2026-10-23 13:16) | 1968 | 1968 | 0 | `.out\gut.xml` (`tests="1968" failures="0"`, 140 suites, 0 omitidas) |
| Tag `v1.0.0` | [PENDIENTE] | [PENDIENTE] | [PENDIENTE] | [PENDIENTE: copiar el XML y una captura a `docs/`] |

## 6.3 Casos de prueba funcionales

Se especificaron **62 casos de prueba funcionales** (la guía pide 20), trazados a los requisitos y a las historias de
usuario: todo RF tiene al menos uno (Anexo E). La @tab:cp-resumen (Anexo D) los lista con su tipo, técnica, forma de
ejecución y estado.

- **52 son automáticos** y corren en cada gate. Casi todos son escenarios (`src/debug/scenarios/sc_<nombre>.gd`) que
  corren dentro de la escena `Main` real, con entrada simulada por el mismo camino que un teclado o un mando, y terminan
  con `HARNESS_DONE ok` o con el motivo del fallo; CP-52 son pruebas GUT y CP-61 es el gate entero.
- **10 son manuales**, sobre el build exportado: los de P1 y P2 (CP-07, CP-08, CP-12), el nivel completo de principio a
  fin (CP-39), la música (CP-40), la partida por internet (CP-49, que necesita las credenciales de EOS), los FPS
  (CP-57), la prueba de humo en otro PC (CP-58), el playtesting (CP-59) y la inspección de las credenciales (CP-62).

Estado al 2026-10-23: **53 aprobados y 9 pendientes**; ninguno fallido. Los aprobados pasaron en el último gate completo
(versión 0.2.0) y CP-62 se comprobó en el árbol de trabajo. Los 9 pendientes son CP-07, CP-08, CP-12, CP-39, CP-40,
CP-49, CP-57, CP-58 y CP-59. Los casos automáticos se ejecutan desde el proyecto, no desde el `.exe`: para la entrega
hay que repetirlos sobre el build v1.0.0, con fecha, quién los ejecuta y su evidencia E-xx [PENDIENTE: ejecutar en
v1.0.0].

Las tablas siguientes muestran tres casos con todos los campos de la Tabla 26 de la guía: uno automático de un
movimiento especial, uno de persistencia y uno manual de P1.

Tabla: CP-25. Movimiento especial Blink {#tab:d8-cp-25}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-25. Movimiento especial Blink |
| Requisito y HU que verifica | RF-23 / HU-22 |
| Tipo y técnica | Funcional y de regresión, automático; partición de equivalencia por dirección (8 direcciones) y valores límite (sin sitio, junto al canto del suelo, junto a la zona de muerte) |
| Precondiciones y datos | Nivel de prueba con suelo de 1200 × 48 px; jugador amarillo con la habilidad `Blink` (`data/abilities/blink.tres`: 200 px, `cooldown_ticks` 720) y un rival verde |
| Pasos | 1. De pie, blink en horizontal. 2. A mitad del enfriamiento, pulsar otra vez y enviar una petición falsa al anfitrión. 3. Machacar el botón hasta que vuelva a salir. 4. En el aire, un blink hacia cada una de las 8 direcciones. 5. Blink hacia abajo sobre el suelo, de pie (sin sitio) y en diagonal. 6. Blink hacia el canto del suelo y hacia fuera de la zona de muerte |
| Resultado esperado | 1. Recorre 200 px en un tick sin separar articulaciones, y el títere de otro PC nunca se ve a medio camino. 2. No hace nada y el anfitrión rechaza la petición. 3. El siguiente blink sale a los 6,0 s del primero. 4. 200 px en la dirección apuntada. 5. Se queda en el último sitio libre, nunca dentro del suelo; sin sitio no sale y el enfriamiento no empieza. 6. Se queda pegado al canto y dentro del margen de la zona de muerte |
| Resultado obtenido | Igual que el esperado en las tres semillas (M1) y en los dos pares de red (`user_host`, `user_client`) |
| Estado, versión y fecha | Pasa. Gate de `7000834` (versión 0.2.0), 2026-10-21; repetido en el equipo de referencia el 2026-10-23 con las semillas 1, 2 y 3. Ejecutó: gate automático [PENDIENTE: ejecutar en v1.0.0 y anotar quién] |
| Evidencia y defecto asociado | `SCENARIO_RESULT` de `tools\run_scene.ps1 -Scenario ability_blink`; guion en `src/debug/scenarios/sc_ability_blink.gd`. Defecto relacionado ya corregido: DF-19. [PENDIENTE: E-xx] |

Tabla: CP-10. Cambiar todos los ajustes y guardarlos {#tab:d8-cp-10}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-10. Cambiar todos los ajustes y guardarlos |
| Requisito y HU que verifica | RF-09, RF-43 / HU-09 |
| Tipo y técnica | Funcional y de regresión, automático; valores límite (extremos de cada rango) y persistencia entre dos procesos |
| Precondiciones y datos | Archivo de ajustes de prueba (`--settings-file`), borrado al empezar; valores por defecto `master_volume=80 sfx_volume=100 music_volume=70 fullscreen=0 vsync=1 screen_shake=100 show_help=1 glow=1 pad_deadzone=25` |
| Pasos | 1. Comprobar los valores por defecto y los tres buses de audio. 2. Abrir el menú, entrar en `Opciones` y recorrer todas las filas con teclado y después con la cruceta de un mando. 3. Cambiar todos los valores y salir de tres formas (Esc, B y `Volver`). 4. En otro proceso, arrancar con el mismo archivo. 5. Abrir la pantalla y comprobar que nada se sale ni se pisa |
| Resultado esperado | 1. Valores y buses por defecto. 2 y 3. Cada cambio se aplica al momento y se guarda al salir: `master_volume=65 sfx_volume=90 music_volume=85 fullscreen=0 vsync=0 screen_shake=70 show_help=0 glow=1 pad_deadzone=25`. 4. El segundo proceso encuentra esos valores en los ajustes, en los buses y en la pantalla. 5. Todo cabe |
| Resultado obtenido | Igual que el esperado en las semillas 1, 2 y 3 |
| Estado, versión y fecha | Pasa. Gate de `7000834` (versión 0.2.0), 2026-10-21; repetido en el equipo de referencia el 2026-10-23. Ejecutó: gate automático [PENDIENTE: ejecutar en v1.0.0 y anotar quién] |
| Evidencia y defecto asociado | `SCENARIO_RESULT` de `tools\run_scene.ps1 -Scenario options`; guion en `src/debug/scenarios/sc_options.gd`. Defecto relacionado ya corregido: DF-29. [PENDIENTE: E-xx] |

Tabla: CP-07. Pausar la partida local {#tab:d8-cp-07}

| Campo | Contenido |
|---|---|
| ID y nombre | CP-07. Pausar la partida local |
| Requisito y HU que verifica | RF-06 / HU-06 |
| Tipo y técnica | Aceptación, manual en el build; partición de equivalencia (partida local frente a partida en red) |
| Precondiciones y datos | Build v1.0.0 descomprimido en un PC sin Godot; dos jugadores en el mismo teclado; nivel 160 |
| Pasos | 1. Empezar una partida local. 2. En plena ronda, pulsar Esc. 3. Esperar 5 s mirando a los jugadores, las armas y el guardián. 4. Elegir `Seguir`. 5. Repetir los pasos 1 y 2 en una partida en red por IP |
| Resultado esperado | 2 y 3. Se abre `MatchMenu` y nada se mueve ni cambia el reloj. 4. Todo sigue desde donde estaba. 5. En red se abre el menú, pero la partida sigue |
| Resultado obtenido | [PENDIENTE: P1 sin construir] |
| Estado, versión y fecha | [PENDIENTE: ejecutar en v1.0.0] |
| Evidencia y defecto asociado | [PENDIENTE: E-xx; DF si falla] |

## 6.4 Pruebas de rendimiento

Los requisitos de eficiencia de desempeño son tres: la tasa de cuadros en el nivel completo (RNF-01), el coste de la
física con la carga máxima (RNF-02) y la carga de un nivel (RNF-03). Se definieron dos escenarios automáticos y una
medición manual:

- **Escenario 1, la carga máxima de física** (`perf4`): 4 stickmen y 12 cuerpos sueltos durante 3600 ticks (los 120
  primeros son de calentamiento). Mide con el reloj de la máquina cuánto tarda cada tick de física, que tiene un
  presupuesto de 8,33 ms a 120 Hz. Corre solo, sin otros procesos de Godot a la vez.
- **Escenario 2, la transición entre niveles** (`levels_all`): carga y descarga los 6 niveles de escena (el de prueba y
  los 5 del tema clásico) y mide cuánto tarda cada carga.
- **Medición manual, la tasa de cuadros** (CP-57): el monitor FPS del panel Debugger de Godot (Godot Engine, s. f.-b) en
  el nivel 160 con 4 jugadores, 3 repeticiones de 60 s.

Las mediciones se hicieron el 2026-10-23 en el equipo de referencia (@tab:d8-entorno), con el proyecto de la versión
0.2.0 y sin otros procesos de Godot abiertos, con `tools\run_scene.ps1`. La @tab:rendimiento es la Tabla 27 de la guía.

Tabla: Resultados de rendimiento {#tab:rendimiento}

| RNF | Escenario | Métrica | Umbral | Medición 1 / 2 / 3 | Promedio | Cumple | Evidencia |
|---|---|---|---|---|---|---|---|
| RNF-02 | `perf4`: 4 stickmen y 12 cuerpos, 3600 ticks | Media de ms por tick de física | ≤ 1,5 ms | 0,839 / 0,829 / 0,824 ms | 0,831 ms | Sí | `SCENARIO_RESULT` de `perf4` (`mean_ms_per_tick`) |
| RNF-02 | `perf4` | p99 de ms por tick | ≤ 4,0 ms | 1,174 / 1,132 / 1,127 ms | 1,144 ms | Sí | `p99_ms_per_tick` |
| RNF-02 | `perf4` | Separación máxima de articulaciones | ≤ 6 px | 0,58 / 0,58 / 0,58 px | 0,58 px | Sí | `max_joint_separation_px` |
| RNF-03 | `levels_all`: los 6 niveles de escena | Carga más lenta de un nivel | ≤ 50 ms | 0,48 / 0,47 / 0,48 ms | 0,48 ms | Sí | `SCENARIO_RESULT` de `levels_all` (`load_ms` de cada nivel) |
| RNF-03 | `levels_all` | Carga de los 6 niveles, en total | — | 1,07 / 1,07 / 1,10 ms | 1,08 ms | — | `load_ms_total` |
| RNF-01 | Nivel 160 con 4 jugadores, 60 s | FPS promedio y mínimo (monitor FPS del Debugger) | Promedio ≥ 60; mínimo ≥ 30 | [PENDIENTE] | [PENDIENTE] | [PENDIENTE] | [PENDIENTE: captura del monitor FPS, CP-57] |

Nota. `perf4` mide con el reloj de la máquina, así que depende del procesador y de lo que corra a la vez: el
2026-10-23, en el equipo secundario y dentro de un gate, dio una media de 1,745 ms y no pasó (DF-27). En el equipo de
referencia pasa con un 45 % de margen.

Lectura: la física de la carga máxima usa un 10 % del presupuesto de un tick, y cargar un nivel es casi
instantáneo, así que el cuello de botella posible es el dibujo, que mide RNF-01. Esa medición falta: los escenarios
miden con su propio reloj y no con el panel Debugger, que es lo que pide la guía para la tasa de cuadros. Como grupo de
3, si no se entrega este informe completo, el RNF-01 se verifica con una captura del monitor FPS registrada como caso de
prueba (CP-57) [PENDIENTE: CP-57; usar el Profiler y el Visual Profiler (Godot Engine, s. f.-k) si el FPS no llega al
umbral].

## 6.5 Usabilidad y playtesting

Hasta el 2026-10-23 solo hay pruebas a mano del propio equipo: las de Erick con la primera build en dos PCs
(`docs/PRUEBAS.md`), que dieron los defectos DF-01 a DF-04. Las sesiones con testers externos están por hacer con el
build v1.0.0 y seguirán este protocolo.

### 6.5.1 Protocolo

- **Objetivo:** comprobar que un jugador nuevo se une, juega una partida completa y vuelve a la sala sin ayuda
  (RNF-04), y encontrar lo que confunde o molesta.
- **Participantes:** al menos 5 personas externas al grupo, de 12 años o más (el público objetivo de 2.1.1), con y sin
  experiencia en juegos de lucha. Juegan de dos en dos en el mismo PC; si falta pareja, juega con un integrante que no
  da indicaciones.
- **Consentimiento:** antes de empezar, cada participante acepta por escrito que se tomen notas y tiempos y, si se
  graba, la pantalla. Los datos se guardan sin nombre (T1 a T5). Para menores de edad, firma un adulto responsable.
- **Equipo y build:** el equipo de referencia con el build v1.0.0 descomprimido, teclado y ratón y un mando.
- **Guion del observador:** presentarse, explicar que se prueba el juego y no a la persona, pedir que piense en voz alta
  y no ayudar salvo que el participante lleve 2 minutos bloqueado en una tarea (cuenta como "con ayuda"). Al final,
  pasar el cuestionario SUS y preguntar qué cambiaría.

Tabla: Tareas del playtesting {#tab:d8-tareas}

| Tarea | Qué tiene que hacer el participante | Éxito si | Requisitos |
|---|---|---|---|
| T-01 | Abrir el juego y unirse a la sala con su teclado o mando | Su muñeco aparece y se mueve | RF-01, RF-47 |
| T-02 | Elegir un color golpeando la caja `COLOR` | Su muñeco cambia de color | RF-03 |
| T-03 | Empezar una partida en el nivel 160 | Aparece la cuenta atrás | RF-03, RF-04 |
| T-04 | Usar el golpe fuerte cargado y la habilidad de su color | Los dos salen al menos una vez | RF-19, RF-22 a RF-25 |
| T-05 | Recoger un arma, usarla y lanzarla | El arma sale de su mano | RF-27 |
| T-06 | Terminar la partida y volver a la sala | Se ve la pantalla de resultados y después la sala | RF-08, RF-15 |
| T-07 | Bajar el volumen de la música en `Opciones` | El valor cambia y la música baja | RF-09 |

### 6.5.2 Métricas

- Tasa de éxito por tarea (sin ayuda del observador) y tiempo por tarea, cronometrado desde que se lee la tarea.
- Errores por tarea (por ejemplo, abrir un menú que no era o caer de la plataforma sin querer).
- KO por zona del mapa 160, contados por el observador (zona del Portero, plataformas, bordes).
- Puntuación SUS de cada participante y media del grupo (Brooke, 1996). El umbral de RNF-04 es que el 80 % o más
  complete las tareas sin ayuda y que la media SUS sea 68 o más.

Los datos de cada sesión, sin nombres, van en un anexo [PENDIENTE: anexo con los datos de las sesiones].

### 6.5.3 Hallazgos

Tabla: Hallazgos del playtesting {#tab:d8-hallazgos}

| ID | Hallazgo (observación o comentario) | Testers que lo reportan | Severidad | Cambio realizado | Commit o PR |
|---|---|---|---|---|---|
| PT-01 | [PENDIENTE: sesiones con testers externos] | [PENDIENTE] | [PENDIENTE] | [PENDIENTE] | [PENDIENTE] |

## 6.6 Registro de defectos

Se registran todos los defectos encontrados en pruebas automáticas, pruebas a mano y revisión, también los ya
corregidos. La severidad mide el efecto en el juego (crítica: cierre o bloqueo; alta: impide una funcionalidad; media:
funciona con un error visible; baja: cosmética) y es una estimación del equipo [PENDIENTE: el equipo confirma severidad
y prioridad]. Un defecto "resuelto" está corregido en el commit indicado y pasa a "verificado" y "cerrado" solo cuando
se comprueba en el build v1.0.0. La @tab:d8-defectos es la Tabla 29 de la guía.

<!-- GEN:DEFECTOS -->
Tabla: Registro de defectos {#tab:d8-defectos}

| ID | Título | Cómo se detectó (fuente) | Esperado / obtenido | Severidad | Estado | Versión y fecha | Commit de corrección |
|---|---|---|---|---|---|---|---|
| DF-01 | Texto de ayuda siempre arriba | `docs/PRUEBAS.md:8` | Que no estorbe / sale siempre arriba en partida | Baja | Cerrado: no es defecto (`Ayuda en pantalla` = `Si` por defecto; Erick lo quitó desde Opciones y no quiere cambiar el defecto) | Build del 2026-10-15 | — |
| DF-02 | La escopeta empuja al que dispara pero no a quien le da | `docs/PRUEBAS.md:9`; `data/weapons/shotgun.tres:12-20` | Que empuje al rival / cada perdigón es un golpe de 3 % con empuje calculado sobre 3 % | Media | Abierto | Build del 2026-10-15 | — |
| DF-03 | La granada atraviesa al rival en vez de explotar | `docs/PRUEBAS.md:10` | Explotar al tocarlo / solo choca con el mundo y explota al acabar la mecha (hecho a propósito en 6d) | Media | Abierto (pendiente de que Erick decida) | Build del 2026-10-15 | — |
| DF-04 | Con la espada, saltando, no consigue atacar | `docs/PRUEBAS.md:11` | Atacar en el aire / no ataca | Alta | Abierto (probable error; falta reproducirlo con un escenario) | Build del 2026-10-15 | — |
| DF-05 | La intro "se partía por la mitad" | `docs/STATUS.md:4501-4515` | Caídas creíbles / el muñeco se doblaba en dos y Verde tiraba a Rojo sin tocarlo | Media | Resuelto | 0.2.0, 2026-10-21 | `7000834` |
| DF-06 | Teclas de prueba activas en el juego exportado | Cuerpo de `cc0e5b3` | Sin herramientas de prueba / K lanzaba al propio stickman, también online | Alta | Resuelto | 2026-10-20 | `cc0e5b3` |
| DF-07 | Errores al cerrar con el login de EOS a medias | Cuerpo de `050a679` | Cierre limpio / líneas `ERROR` (`s_connectInterface is null`) | Baja | Resuelto | 2026-10-18 | `050a679` |
| DF-08 | La sala mostraba una IP inalcanzable | Cuerpo de `c09ad33` | La IP de la red local / la `172.20.64.1` del adaptador de WSL | Alta | Resuelto | 2026-10-17 | `c09ad33` |
| DF-09 | Buscar partida no encontraba al anfitrión entre cable y Wi-Fi | Cuerpo de `4ee6ef5` | Encontrarlo / los broadcast no llegaban | Alta | Resuelto | 2026-10-18 | `4ee6ef5` |
| DF-10 | La víctima de la lava se hundía de más con mala red | `docs/STATUS.md:4091-4100` | Rebotar igual que sin lag / y = 231 en vez de 156 | Media | Resuelto | 2026-10-15 | `2e94b87` |
| DF-11 | Balas de más con mala red | Cuerpo de `07aa126` | Munición exacta / disparos fantasma (`guns2/lag` fallaba 5 de 5) | Media | Resuelto | 2026-10-14 | `07aa126` |
| DF-12 | Armas junto a trampas y armas que nunca reposan | `docs/STATUS.md:4021-4025` | Caer en sitio seguro / caían junto a trampas; una pistola sobre el ascensor del mapa 37 nunca reposaba | Media | Resuelto | 2026-10-14 | `03b9a93` |
| DF-13 | La ayuda se colaba en los resultados | `docs/STATUS.md:2491` | Banda limpia / el texto de ayuda se veía detrás | Baja | Resuelto | 2026-10-12 | `b4440ea` |
| DF-14 | Plataformas atravesables apiladas | Cuerpo de `762bd95` | Bajar o subir entre varias / no se podía | Alta | Resuelto | 2026-10-08 | `762bd95` |
| DF-15 | ENet perdía snapshots al conectar | `docs/DECISIONS.md:183-202` | Recibir todos / 121 de 152 y el títere 104 frames congelado | Alta | Resuelto | 2026-10-07 | `11f8059` (ADR-005) |
| DF-16 | Títere sin datos con latencia en dos tramos | `docs/STATUS.md:1407` | Interpolación continua / casi siempre sin datos (100 ms de retraso fijo) | Media | Resuelto | 2026-10-07 | `ac0a5d0` |
| DF-17 | Pulsaciones cortas perdidas | Cuerpo de `5ca950d` | Contar toda pulsación / una de menos de un tick se perdía | Media | Resuelto | 2026-10-07 | `5ca950d` (`ButtonLatch`) |
| DF-18 | El golpeado "saltaba" al levantarse | `docs/STATUS.md:1382-1385` | Levantarse suave / lo ponía de pie de golpe | Media | Resuelto | 2026-10-08 | `40118ca` |
| DF-19 | El títere del Blink se veía a medio camino | `docs/STATUS.md:2236-2242` | Desaparecer y aparecer / 1 de cada 4 se veía a 78,8 px de los extremos | Media | Resuelto | 2026-10-08 | `1113c47` |
| DF-20 | La embestida hacía de pértiga | `docs/STATUS.md:2210-2212` | Avance horizontal / salía 82-128 px hacia arriba | Media | Resuelto | 2026-10-08 | `7db44a8` |
| DF-21 | El stickman resbalaba parado | `docs/STATUS.md:3525-3526` | Quieto / 10 px cada 5 s (ahora 0,8 px) | Baja | Resuelto | 2026-10-13 | `611123b` |
| DF-22 | Godot 4.7.2 se cuelga con `Array[PackedStringArray]` | `docs/STATUS.md:1674-1675` | Recorrer la tabla / cuelgue (código -1073741819) | Crítica (del motor; evitada) | Resuelto con un rodeo (tabla plana `PackedStringArray`) | 2026-10-08 [DESCONOCIDO: commit exacto] | [DESCONOCIDO: commit exacto del lote de controles] |
| DF-23 | El anfitrión descartaba un disparo bueno tras un teletransporte (`pistol/m3`) | `docs/STATUS.md:3199-3214` | Aceptarlo / descartado con `ORIGIN` | Alta | Resuelto | 2026-10-13 | `b532b2b` |
| DF-24 | Armas flotando sobre cajas rompibles | `docs/STATUS.md:3215-3217` | Caer al suelo / quedaban a 64 px del suelo al romperse la caja | Media | Resuelto | 2026-10-13 | `b532b2b` |
| DF-25 | Jugador despegado de una caja que cae (cliente) | `docs/STATUS.md:4228-4236` | Seguir encima / 60-72 px (límite 60) | Media | Resuelto en parte (27-36 px); queda DT-01 | 2026-10-15 | `057ca91` |
| DF-26 | Pares de red intermitentes en M2 | `docs/STATUS.md:4491-4494` | Gate estable / fallos de tiempos distintos en cada gate; desde el 2026-10-19, 9 al día | Media (del banco de pruebas) | Abierto (mitigado con ADR-007) | Desde 2026-10-14 | `9998b97` (mitigación) |
| DF-27 | `perf4` falla con la máquina cargada | `.out/failures/resumen.txt`; `04` §3.3 | Media ≤ 1,5 ms / 1,745 ms el 2026-10-23 13:16 (p99 3,688) | Media (del banco de pruebas) | Abierto | Árbol con P3, 2026-10-23 | — |
| DF-28 | Gate verde sin el escenario nuevo | `docs/STATUS.md:4455-4457` | Escenario `lore_ending` en el gate / la edición de `gate.ps1` no se aplicó | Baja (de proceso) | Resuelto | 2026-10-19 | `352e5cf` |
| DF-29 | Opciones: el ratón no pulsaba `Volver` | `docs/STATUS.md:1556`, `:1672-1673` | Volver / la fila tomaba el clic como cambio de valor | Media | Resuelto | 2026-10-08 [DESCONOCIDO: commit exacto; probable `968cfb1`] | [DESCONOCIDO] |

Nota. Las fuentes dan los pasos para reproducir cada defecto: `docs/PRUEBAS.md` (pruebas a mano), el cuerpo del
commit de corrección o la sección de `docs/STATUS.md` indicada. Severidad estimada por el equipo.
<!-- /GEN:DEFECTOS -->

Resumen: 29 defectos. De ellos, 23 resueltos (DF-25 solo en parte, DF-22 con un rodeo de un fallo del motor y DF-29 sin
el commit identificado), 1 cerrado porque no era un defecto (DF-01) y 5 abiertos: DF-02, DF-03 y DF-04 (de las pruebas a
mano de Erick) y DF-26 y DF-27 (del banco de pruebas). Ninguno de los abiertos es crítico; DF-04 (la espada no ataca en el aire) es
de severidad alta y, según el criterio de salida 3, tiene que corregirse o reclasificarse antes de entregar
[PENDIENTE: decisión del equipo sobre DF-02, DF-03 y DF-04].

## 6.7 Matriz de trazabilidad

La matriz de trazabilidad (@tab:trazabilidad, Anexo E) tiene una fila por cada uno de los 50 requisitos funcionales y
los 16 no funcionales. Cada fila recorre la cadena completa que se demuestra en la sustentación: el requisito, su
historia de usuario o caso de uso, su diseño (diagrama del capítulo 4, patrón o ADR), la escena o el nodo, el script y
la función, la prueba unitaria, el caso funcional y el resultado con su versión. La columna de código da la ruta y el
nombre de la función tal como están en el repositorio, para abrirlos en vivo en el editor.

Se cumplen las cuatro condiciones de la guía:

1. **Todo requisito tiene al menos una prueba.** Los 66 tienen una prueba unitaria o un caso funcional.
2. **Toda prueba remite a un requisito.** Cada una de las 92 pruebas unitarias del Anexo C y cada uno de los 62 casos
   funcionales del Anexo D nombra los requisitos que verifica.
3. **Todo script y escena principal aparece en una fila.** `main.tscn` y los niveles, los 5 autoloads y los nodos de
   `Main` de la @tab:d5-componentes están en las filas de sus requisitos.
4. **Toda funcionalidad observable del build tiene su fila.** Los requisitos salen del GDD y de un recorrido del build
   (capítulo 3).

Tabla: Resumen de cobertura de la matriz de trazabilidad {#tab:cobertura}

| Medida | Valor |
|---|---|
| Requisitos en la matriz | 66 (50 RF y 16 RNF) |
| Requisitos con al menos una prueba | 66 (100 %) |
| Requisitos con al menos una prueba aprobada | 60 (91 %) |
| Requisitos sin prueba aprobada todavía | 6: RF-06 y RF-07 (P1), RF-11 (P2), RNF-01 (FPS), RNF-04 (playtesting) y RNF-07 (build en otro PC) |
| Pruebas unitarias citadas y aprobadas | 92 de 92 (en el gate completo: 1961 de 1961; con P3, 1968 de 1968) |
| Casos funcionales aprobados | 53 de 62 (85 %); 9 pendientes y 0 fallidos |
| Cobertura de requisitos con resultado aprobado | 91 % [PENDIENTE: 100 % con P1, P2 y los casos manuales sobre v1.0.0] |

Nota. Cifras calculadas desde el registro de identificadores (`docs/parcial/_ids.md`) el 2026-10-23, con el mismo
script que genera los anexos C, D y E.

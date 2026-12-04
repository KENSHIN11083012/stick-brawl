## 3.5 Product backlog e historias de usuario

### 3.5.1 Formato, criterios y estimación

El product backlog tiene 60 historias de usuario, de HU-01 a HU-60. Cada una nace de uno o más requisitos funcionales
de la @tab:rf y cada RF tiene al menos una historia. Las historias siguen el formato de Cohn (2004): «Como *rol*,
quiero *acción*, para *beneficio*». Los roles son los de quien usa el juego: jugador, jugador nuevo, jugador local,
jugador de un color, anfitrión, ganador, jugador en red, jugador veterano, mantenedor del juego, desarrollador,
probador y estudiante de Teoría de Decisiones.

Cada historia se revisó con los criterios INVEST (Wake, 2003). La @tab:d4b-invest resume cómo los cumple el backlog y
dónde no los cumple del todo.

Tabla: Criterios INVEST en el backlog {#tab:d4b-invest}

| Criterio | Cómo lo cumple el backlog | Excepciones conocidas |
|---|---|---|
| Independiente | Cada historia se puede construir y probar sola: tiene su RF y su caso de prueba (CP) | HU-06 y HU-07 necesitan el menú de partida de HU-05; HU-21, HU-23 y HU-24 usan el golpe validado de HU-12; HU-58 se apoya en las fases de HU-57 |
| Negociable | La historia fija el objetivo, no la solución: el cómo está en el RF y en el código | — |
| Valiosa | El beneficio («para ...») es visible para el jugador o para quien mantiene el juego | HU-34 y HU-50 dan valor al desarrollador y al probador, no al jugador |
| Estimable | Todas tienen puntos en la escala de 1.5.1 | Casi todas se estimaron después de construirlas (ver abajo) |
| Pequeña | 56 historias valen 8 puntos o menos | HU-25, HU-35, HU-43 y HU-47 valen 13; cada una se podría partir (por ejemplo, HU-35 en un guardián por historia) |
| Verificable | Cada historia tiene uno o dos escenarios con valores o textos que se ven en pantalla, y un CP | — |

Los criterios de aceptación usan la estructura Dado / Cuando / Entonces, que es la forma en español de Given / When /
Then de Gherkin (Cucumber, s. f.). Cada escenario sale del criterio de aceptación de su RF (@tab:rf) y nombra un valor
o un texto que se puede comprobar en el build: un %, un tiempo, un rótulo como `ELIMINADO` o una tecla del Input Map.

La estimación usa puntos de historia con la serie de Fibonacci 1, 2, 3, 5, 8 y 13 (Cohn, 2005), por complejidad
relativa frente a las historias de referencia de 1.5.1. La estimación es **retrospectiva** y se declara así: el
repositorio no tenía historias ni puntos, y las historias se escribieron después, a partir de los commits que
terminaron cada funcionalidad. Los puntos son la estimación del equipo. HU-06, HU-07 y HU-11 se estimaron antes de
construirse.

Los demás campos se rellenan así:

- Prioridad: la MoSCoW del RF principal de la historia.
- Iteración: la del commit que terminó la funcionalidad (@tab:iteraciones).
- Estado: Terminada (cumple la definición de terminado de 1.3.4: gate en verde y línea `Gate:` en el commit). Las 60
  historias están terminadas en la versión 1.0.0.
- Responsable: Erick Ocampo, único autor en git, que construyó el juego dirigiendo agentes de IA (Claude Code;
  Anthropic, s. f.): hasta el commit `a383a78` (2026-10-26), 168 commits llevan coautoría de Claude Opus 5.5 y 2 de
  Claude Fable 5.1.
- Requisitos y pruebas: los RF de la historia y los RNF que comprueban las mismas pruebas; los CP de la @tab:cp-resumen
  y las PU de la @tab:pu.

### 3.5.2 Resumen del backlog

La @tab:d4b-backlog-cifras reparte las historias por prioridad y por iteración. La velocidad y el burndown que salen
de estas cifras están en la @tab:velocidad y la @fig:burndown.

Tabla: Historias y puntos por prioridad y por iteración {#tab:d4b-backlog-cifras}

| Agrupación | Valor | Historias | Puntos |
|---|---|---|---|
| Prioridad | Must | 29 | 158 |
| Prioridad | Should | 29 | 170 |
| Prioridad | Could | 6 | 20 |
| Iteración | I1 (2026-10-07 a 2026-10-08) | 24 | 111 |
| Iteración | I2 (2026-10-12 a 2026-10-16) | 14 | 92 |
| Iteración | I3 (2026-10-17 a 2026-10-21) | 8 | 53 |
| Iteración | I4 (2026-10-23 a 2026-10-26) | 14 | 66 |
| Iteración | I5 (2026-10-27 a 2026-10-28) | 4 | 26 |
| Iteración | I6 (2026-12-04) | 0 | 0 |
| Total | — | 64 | 348 |

Nota. Puntos: estimación retrospectiva del equipo. Las historias Won't no están en el backlog: son el «fuera de
alcance» del acta (capítulo 1).

La @tab:hu-resumen lista las 64 historias: HU-01 a HU-60 vienen de la versión 1.0.0 y HU-61 a HU-64 son de la versión 2.0.0. Cada una está completa, con el formato de la Tabla 17 de la guía, en el
Anexo A.

Tabla: Product backlog: resumen de las historias de usuario {#tab:hu-resumen}

| ID | Título | Historia | Puntos | Prioridad | Iteración | Estado | RF |
|---|---|---|---|---|---|---|---|
| HU-01 | Unirse a la sala | Como jugador, quiero unirme a la sala moviéndome o pulsando un botón de mi dispositivo, para empezar a jugar sin pasar por menús. | 8 | Must | I1 | Terminada | RF-01 |
| HU-02 | Menú de la sala | Como jugador, quiero abrir el menú de la sala con Esc o Start, para ir a Opciones, salir de la sala o cerrar el juego. | 3 | Must | I1 | Terminada | RF-02 |
| HU-03 | Elegir color y nivel | Como anfitrión, quiero elegir color y nivel golpeando las cajas de la sala, para variar la partida. | 5 | Should | I2 | Terminada | RF-03 |
| HU-04 | Empezar eliminando a un amigo | Como jugador, quiero empezar la partida eliminando a un amigo en la sala, para entrar en juego sin pantallas intermedias. | 5 | Must | I1 | Terminada | RF-04 |
| HU-05 | Menú de la partida | Como jugador, quiero un menú dentro de la partida, para cambiar opciones o volver al lobby. | 3 | Must | I1 | Terminada | RF-05 |
| HU-06 | Pausar la partida local | Como jugador local, quiero pausar la partida, para atender algo sin perder la ronda. | 5 | Must | I4 | Terminada | RF-06 |
| HU-07 | Reiniciar la ronda | Como jugador local, quiero reiniciar la ronda desde el menú, para empezar de nuevo sin volver a la sala. | 3 | Must | I4 | Terminada | RF-07 |
| HU-08 | Ver el resultado | Como jugador, quiero ver al ganador o el empate al final, para saber cómo acabó la partida. | 3 | Must | I1 | Terminada | RF-08, RF-15 |
| HU-09 | Ajustar y guardar opciones | Como jugador, quiero ajustar volumen, pantalla y ayudas y que se guarden, para jugar a mi gusto cada vez. | 5 | Must | I1 | Terminada | RF-09, RF-43 |
| HU-10 | Consultar los controles | Como jugador nuevo, quiero consultar los controles, para saber qué hace cada tecla. | 2 | Should | I1 | Terminada | RF-10 |
| HU-11 | Ver los créditos | Como jugador, quiero ver los créditos con sus licencias, para saber de quién es lo que usa el juego. | 3 | Must | I4 | Terminada | RF-11 |
| HU-12 | Porcentaje y knockback | Como jugador, quiero que mi % suba con cada golpe y que con más % salga más lejos, para que la partida tenga tensión. | 8 | Must | I1 | Terminada | RF-13 |
| HU-13 | Vidas y reaparición | Como jugador, quiero tener 3 vidas y reaparecer protegido tras caer, para seguir jugando después de un KO. | 5 | Must | I1 | Terminada | RF-14 |
| HU-14 | Ganar la ronda | Como jugador, quiero ganar al quedar el último en pie o por tiempo, para tener un objetivo claro. | 3 | Must | I1 | Terminada | RF-15 |
| HU-15 | HUD de la partida | Como jugador, quiero ver el % y las vidas de todos en el HUD, para decidir cómo jugar. | 5 | Must | I1 | Terminada | RF-16 |
| HU-16 | Correr, saltar y bajar | Como jugador, quiero correr, saltar con margen y bajar de las plataformas, para moverme con precisión. | 5 | Must | I1 | Terminada | RF-17 |
| HU-17 | Doble salto | Como jugador, quiero un doble salto, para volver al escenario después de salir lanzado. | 2 | Must | I1 | Terminada | RF-18 |
| HU-18 | Golpe fuerte cargado | Como jugador, quiero cargar un golpe fuerte manteniendo el botón, para arriesgar más a cambio de lanzar más lejos. | 5 | Must | I1 | Terminada | RF-19 |
| HU-19 | Escudo | Como jugador, quiero bloquear con un escudo, para defenderme y devolver disparos. | 5 | Should | I1 | Terminada | RF-20 |
| HU-20 | Apuntar con el ratón | Como jugador de teclado 1, quiero apuntar con el ratón, para dirigir golpes, escudo y disparos. | 3 | Should | I1 | Terminada | RF-21 |
| HU-21 | Embestida (rojo) | Como jugador rojo, quiero embestir hacia delante, para alcanzar al rival y empujarlo. | 5 | Must | I1 | Terminada | RF-22 |
| HU-22 | Blink (amarillo) | Como jugador amarillo, quiero teletransportarme, para esquivar y recolocarme. | 5 | Should | I1 | Terminada | RF-23 |
| HU-23 | Pisotón (verde) | Como jugador verde, quiero un pisotón desde el aire, para golpear a quien está debajo. | 5 | Should | I1 | Terminada | RF-24 |
| HU-24 | Onda de choque (azul) | Como jugador azul, quiero una onda de choque, para alejar a los rivales. | 3 | Should | I1 | Terminada | RF-25 |
| HU-25 | Ragdoll físico | Como jugador, quiero que mi stickman se mueva y caiga como un muñeco físico, para que cada golpe se vea distinto. | 13 | Must | I1 | Terminada | RF-26 |
| HU-26 | Armas que caen | Como jugador, quiero que caigan armas que pueda recoger y lanzar, para cambiar el ritmo de la pelea. | 8 | Must | I2 | Terminada | RF-27 |
| HU-27 | Armas de fuego | Como jugador, quiero armas de fuego distintas, para elegir cómo atacar de lejos. | 8 | Should | I2 | Terminada | RF-28 |
| HU-28 | Espada y lanza | Como jugador, quiero espada y lanza, para pelear cuerpo a cuerpo con más alcance. | 3 | Should | I2 | Terminada | RF-29 |
| HU-29 | Lanzadores | Como jugador, quiero lanzacohetes, granadas y propulsor, para golpear por área. | 5 | Should | I2 | Terminada | RF-30 |
| HU-30 | Director de armas | Como anfitrión, quiero elegir con qué criterio decide el juego qué arma cae, para ver la teoría de decisiones en la partida. | 8 | Should | I2 | Terminada | RF-31, RF-09 |
| HU-31 | Mapas y rotación | Como jugador, quiero muchos mapas por temas y una rotación, para no jugar siempre en el mismo. | 8 | Must | I2 | Terminada | RF-32 |
| HU-32 | Trampas | Como jugador, quiero trampas en los niveles, para tener obstáculos que evitar. | 5 | Must | I2 | Terminada | RF-33 |
| HU-33 | Mecánicas de mapa | Como jugador, quiero plataformas que se mueven y otras mecánicas, para que cada mapa se juegue distinto. | 8 | Should | I2 | Terminada | RF-34 |
| HU-34 | Nivel de prueba de física | Como desarrollador, quiero cajas, barriles, hielo y cadenas en un nivel de prueba, para probar la física antes de ponerlas en los mapas. | 5 | Could | I2 | Terminada | RF-35 |
| HU-35 | Guardianes del trono | Como jugador, quiero enfrentarme a guardianes con un patrón que se aprende, para tener un enemigo además de los rivales. | 13 | Must | I3 | Terminada | RF-36 |
| HU-36 | Música | Como jugador, quiero música en la sala y en la ronda, para que el juego tenga ambiente. | 3 | Must | I2 | Terminada | RF-37 |
| HU-37 | Sonido de cada acción | Como jugador, quiero un sonido para cada acción, para saber qué pasó sin mirar. | 8 | Must | I2 | Terminada | RF-38 |
| HU-38 | Introducción muda | Como jugador nuevo, quiero una introducción que muestre por qué se pelea, para entender la historia sin texto. | 8 | Must | I3 | Terminada | RF-39 |
| HU-39 | Ceremonia de la corona | Como ganador, quiero una ceremonia con la corona, para cerrar la partida. | 3 | Must | I3 | Terminada | RF-40 |
| HU-40 | Viaje de la corona | Como jugador, quiero ver el viaje de la corona en la sala y en los fondos, para seguir la historia mientras juego. | 3 | Should | I3 | Terminada | RF-41 |
| HU-41 | Final oculto | Como jugador veterano, quiero un final oculto tras muchas victorias, para tener una recompensa. | 3 | Could | I3 | Terminada | RF-42 |
| HU-42 | Red local e IP | Como jugador, quiero crear o buscar una partida en mi red local o unirme por IP, para jugar con amigos en otros PCs. | 8 | Should | I3 | Terminada | RF-44 |
| HU-43 | Internet con código | Como jugador, quiero jugar por internet con un código de sala, para jugar con amigos fuera de mi red. | 13 | Should | I3 | Terminada | RF-45 |
| HU-44 | Aviso al cortarse la red | Como jugador en red, quiero volver a mi sala con un aviso si se corta la partida, para saber qué pasó. | 3 | Should | I1 | Terminada | RF-46 |
| HU-45 | Varios teclados y mandos | Como jugador, quiero jugar con dos teclados y mandos en el mismo PC, para jugar hasta cuatro en local. | 5 | Must | I1 | Terminada | RF-47 |
| HU-46 | Teclas en el Input Map | Como mantenedor del juego, quiero que las teclas estén en el Input Map, para verlas y cambiarlas desde Project Settings. | 3 | Must | I4 | Terminada | RF-47, RF-10 |
| HU-47 | Panel de análisis F2 | Como estudiante de Teoría de Decisiones, quiero ver en el panel F2 el análisis de la partida, para relacionar el juego con la teoría. | 13 | Should | I2 | Terminada | RF-48 |
| HU-48 | Ayuda y datos de red | Como jugador, quiero ver la ayuda de controles y los datos de red en pantalla, para orientarme y entender la conexión. | 2 | Could | I3 | Terminada | RF-49 |
| HU-49 | Cámara y respuesta a golpes | Como jugador, quiero que la cámara siga a todos y que los golpes se sientan, para entender la pelea. | 5 | Should | I2 | Terminada | RF-50 |
| HU-50 | Arranque por argumentos | Como jugador o probador, quiero arrancar con argumentos (`--quick`, `--host`, `--join`, `--level`), para ir directo a una partida. | 2 | Could | I1 | Terminada | RF-12 |
| HU-51 | Golpes en todo el cuerpo | Como jugador, quiero que mis golpes y balas den en brazos y piernas y alcancen a un rival tumbado, para que acertar dependa de dónde está el cuerpo. | 5 | Should | I4 | Terminada | RF-51 |
| HU-52 | Aviso de arma sin balas | Como jugador, quiero ver cuándo mi arma se queda sin balas y qué tecla la lanza, para no seguir disparando en vacío. | 2 | Should | I4 | Terminada | RF-52 |
| HU-53 | Golpe con todo el cuerpo | Como jugador, quiero que mi stickman se lance con todo el cuerpo en cada golpe y quede quieto de pie, para que se mueva como el juego de referencia. | 8 | Should | I4 | Terminada | RF-53 |
| HU-54 | Correr como el original | Como jugador, quiero correr inclinado, con zancadas largas y levantando polvo, para que la carrera se parezca a la del juego de referencia. | 5 | Should | I4 | Terminada | RF-53 |
| HU-55 | Media luna y manchas | Como jugador, quiero ver el recorrido de cada golpe y manchas del color del golpeado, para notar cada impacto. | 3 | Could | I4 | Terminada | RF-54 |
| HU-56 | Trampas que castigan | Como jugador, quiero que la lava, los láseres y las paredes maten y que el resto castigue fuerte, para que las trampas den miedo de verdad. | 5 | Must | I4 | Terminada | RF-33, RF-34 |
| HU-57 | Guardianes con fases | Como jugador, quiero que los guardianes se vuelvan más rápidos y peligrosos según avanza la ronda, para que la pelea apriete con el tiempo. | 8 | Should | I4 | Terminada | RF-55, RF-36 |
| HU-58 | Ataque nuevo de los guardianes | Como jugador, quiero que cada guardián tenga un ataque nuevo avisado que mate en la última fase, para tener que leer sus avisos. | 8 | Should | I4 | Terminada | RF-55 |
| HU-59 | Agacharse | Como jugador, quiero agacharme manteniendo abajo, para esquivar los ataques altos. | 3 | Should | I4 | Terminada | RF-56 |
| HU-60 | Partidas encadenadas | Como jugador, quiero que al acabar una partida empiece la siguiente en otro nivel sin volver a la sala, para jugar varias seguidas. | 5 | Should | I4 | Terminada | RF-57 |
| HU-61 | Arte de cada tema | Como jugador, quiero que cada tema tenga sus plataformas y su paisaje de fondo, para reconocer dónde estoy y que el juego se vea terminado. | 13 | Should | I5 | Terminada | RF-58 |
| HU-62 | Fuentes propias | Como jugador, quiero que los textos se vean igual en cualquier PC, para leer menús y HUD sin fuentes raras. | 3 | Should | I5 | Terminada | RF-59 |
| HU-63 | Logo y siluetas de armas | Como jugador, quiero ver el logo del juego en el menú y al final de la introducción, para reconocer el juego. | 5 | Could | I5 | Terminada | RF-60 |
| HU-64 | Iconos de controles | Como jugador nuevo, quiero ver el icono de cada tecla y botón en la pantalla de controles, para encontrar rápido qué pulsar. | 5 | Should | I5 | Terminada | RF-61 |

Nota. Puntos: estimación retrospectiva del equipo (serie 1, 2, 3, 5, 8, 13). Iteración: la del commit que terminó la
historia; el commit de cada una está en su tabla del Anexo A. Estado en la versión 2.0.0: todas terminadas. Los puntos
de HU-61 a HU-64 se asignaron al redactar la versión 2.0, después de construirlas (desviación D-14). Las historias de I4 se
construyeron como sub-fases (P1 a P10), cada una con su rama, su gate en verde y su pull request, integradas en `main`
el 2026-10-26.

### 3.5.3 Tres historias completas de ejemplo

Las tablas siguientes usan el formato de la Tabla 17 de la guía. La @tab:d4b-ejemplo-hu21 es un movimiento especial
(la Embestida del jugador rojo), la @tab:d4b-ejemplo-hu42 es una historia de red y la @tab:d4b-ejemplo-hu06 es una
historia de la iteración I4.

Tabla: Historia de usuario HU-21, movimiento especial {#tab:d4b-ejemplo-hu21}

| Campo | Contenido |
|---|---|
| ID y título | HU-21. Embestida (rojo) |
| Historia | Como jugador rojo, quiero embestir hacia delante, para alcanzar al rival y empujarlo. |
| Criterios de aceptación | Escenario 1: Dado el jugador rojo en `PLAYING`, con la habilidad lista y un rival delante, cuando pulsa la acción de habilidad (`kb1_ability` = Q, `kb2_ability` = N o Y en el mando), entonces su stickman avanza en horizontal a 1250 px/s durante 24 ticks hacia el lado al que apunta y el rival suma 10,0 %.<br>Escenario 2: Dado que el jugador rojo acaba de usar la Embestida, cuando la pulsa otra vez antes de 5 s (600 ticks), entonces no ocurre nada y el arco sobre su cabeza sigue cerrándose. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (commit `7db44a8`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-22, RNF-14<br>Casos de prueba: CP-24; pruebas unitarias PU-37 y PU-38 |

Nota. Parámetros de `data/abilities/dash.tres` y `dash_attack.tres`. El caso de uso que la desarrolla es CU-02
(@tab:d4b-cu-02).

Tabla: Historia de usuario HU-42, red local e IP {#tab:d4b-ejemplo-hu42}

| Campo | Contenido |
|---|---|
| ID y título | HU-42. Red local e IP |
| Historia | Como jugador, quiero crear o buscar una partida en mi red local o unirme por IP, para jugar con amigos en otros PCs. |
| Criterios de aceptación | Escenario 1: Dado dos PCs en la misma red local con la misma versión del juego, cuando el jugador del PC A se queda quieto en la caja `CREAR PARTIDA` y el del PC B en `BUSCAR PARTIDA`, entonces antes de 4 s la caja de B dice `PARTIDA ENCONTRADA`, B entra en la sala de A y juegan la misma partida.<br>Escenario 2: Dado un PC sin ninguna partida abierta en su red, cuando su jugador se mete en `BUSCAR PARTIDA`, entonces a los 4 s la caja dice `NO SE ENCONTRO NINGUNA PARTIDA` y la sala propone `PRUEBA CON UNIRSE POR IP`. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I3 (primera versión `20919de`, 2026-10-08; correcciones `c09ad33`, 2026-10-17, y `4ee6ef5`, 2026-10-18)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-44, RNF-12, RNF-13<br>Casos de prueba: CP-47, CP-48, CP-60; pruebas unitarias PU-73 y PU-74 |

Nota. El caso de uso que la desarrolla es CU-05 (@tab:d4b-cu-05).

Tabla: Historia de usuario HU-06, pausa de la partida local {#tab:d4b-ejemplo-hu06}

| Campo | Contenido |
|---|---|
| ID y título | HU-06. Pausar la partida local |
| Historia | Como jugador local, quiero pausar la partida, para atender algo sin perder la ronda. |
| Criterios de aceptación | Escenario 1: Dado una partida local (sin sesión de red) en `PLAYING`, cuando un jugador abre el menú de la partida con Esc o Start, entonces el menú dice `Partida en pausa`, ningún cuerpo se mueve más de 1 px en 240 ticks y la hora de la partida no avanza; cuando elige `Seguir`, el stickman vuelve a moverse en 2 ticks desde el mismo estado.<br>Escenario 2: Dado una partida en red, cuando un jugador abre el menú de la partida, entonces la partida no se detiene (RN-17) y el menú dice `En linea la partida no se pausa`. |
| Estimación y prioridad | Puntos: 5 (estimada antes de construirla)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (sub-fase P1, commit `07e82af`, 2026-10-24; pull request #2)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-06<br>Casos de prueba: CP-07 (`sc_pause_local` y `sc_match_menu`); pruebas unitarias PU-93 y PU-94 |

Nota. El umbral de 1 px en 240 ticks y la vuelta en 2 ticks son los que comprueba el escenario `sc_pause_local`
(`docs/STATUS.md`, sección P1). La decisión de diseño de la pausa local es ADR-013 (@tab:adr). El caso de uso es CU-09
(@tab:d4b-cu-09).

## 3.6 Casos de uso

### 3.6.1 Actores y diagrama

El diagrama sigue la notación de casos de uso de UML 2.5.1 (Object Management Group [OMG], 2017). El sistema es el
juego que corre en un PC. La @tab:d4b-actores describe los actores.

Tabla: Actores de los casos de uso {#tab:d4b-actores}

| Actor | Tipo | Qué es en el juego | Casos de uso |
|---|---|---|---|
| Jugador | Principal (persona) | Quien juega en este PC con teclado, ratón o mando. Hasta 4 por sesión y 2 de teclado por PC (RN-09) | Todos |
| Jugador remoto | Secundario (persona) | Quien juega desde otro PC unido a la misma sesión | CU-05, CU-06 |
| Anfitrión | Secundario (sistema) | El proceso que decide la partida: fases, golpes, KO, habilidades y armas (`NetManager.is_host()`). En partida local es este mismo PC (`NetManager.Mode.OFFLINE`); en red, el PC que creó la partida (`HOSTING`). Se dibuja como actor porque, cuando este PC es cliente, el anfitrión es otro sistema | CU-01, CU-02, CU-03, CU-07, CU-08 |
| Epic Online Services | Secundario (servicio externo) | Servicio de Epic Games que da las salas con código y la conexión P2P con relay (ADR-008) | CU-06 |
| Sistema de archivos | Secundario (almacenamiento) | La carpeta `user://` del jugador, con `settings.cfg` (ajustes, nombre y progreso del lore) | CU-04; también CU-01 (marca de la introducción) |

La @fig:casos-uso muestra los once casos de uso. CU-01 es el caso base: el flujo completo de pantallas de una partida.
Los demás se relacionan con él así:

- «extend»: CU-02, CU-03, CU-07, CU-08, CU-09, CU-04 y CU-10 son comportamiento opcional que se inserta en un punto de
  extensión de CU-01. CU-01 está completo sin ellos: una partida se puede jugar sin embestir, sin coger armas, sin
  entrar en Opciones y en un nivel distinto del 160.
- «include»: CU-05 y CU-06 siempre terminan en una partida, y esa partida es el flujo de CU-01 con jugadores de otros
  PCs. Por eso lo incluyen en lugar de repetirlo.
- CU-11 no se relaciona con ningún otro: F2 abre el panel en cualquier pantalla.

![Diagrama UML de casos de uso de Super Stick Brawl](../diagramas/casos_uso.png){#fig:casos-uso}

Nota. Fuente: `docs/diagramas/casos_uso.puml` (DIAG-01). Las flechas «extend» van del caso que extiende al caso base y
llevan el punto de extensión entre paréntesis; las «include» van del caso que incluye al incluido (OMG, 2017).

### 3.6.2 Lista de casos de uso

Tabla: Lista de casos de uso {#tab:cu-lista}

| ID | Nombre | Actor principal | Actores secundarios | Relación UML | RF | RN | Estado | Especificación |
|---|---|---|---|---|---|---|---|---|
| CU-01 | Jugar una partida local completa (flujo de pantallas) | Jugador | Otros jugadores locales; Anfitrión; Sistema de archivos | Caso base; lo extienden CU-02, CU-03, CU-04, CU-07, CU-08, CU-09 y CU-10; lo incluyen CU-05 y CU-06 | RF-01, RF-04, RF-08, RF-13 a RF-16, RF-57 | RN-01, RN-06, RN-07, RN-20 | Implementado | @tab:d4b-cu-01 |
| CU-02 | Ejecutar un movimiento especial: Embestida | Jugador (rojo) | Anfitrión | «extend» CU-01 (Pelea) | RF-22, RF-47 | RN-10, RN-11 | Implementado | @tab:d4b-cu-02 |
| CU-03 | Cargar y soltar un golpe fuerte | Jugador | Jugador víctima; Anfitrión | «extend» CU-01 (Pelea) | RF-19, RF-13 | RN-02, RN-03 | Implementado | @tab:d4b-cu-03 (Anexo B) |
| CU-04 | Cambiar y guardar una opción (persistencia) | Jugador | Sistema de archivos | «extend» CU-01 (Menú de la sala o de la partida) | RF-09, RF-43 | — | Implementado | @tab:d4b-cu-04 |
| CU-05 | Crear una partida en red local y unirse | Jugador anfitrión | Jugador remoto | «include» CU-01 | RF-44, RF-46 | RN-09 | Implementado | @tab:d4b-cu-05 |
| CU-06 | Jugar por internet con código de sala | Jugador | Epic Online Services; Jugador remoto | «include» CU-01 | RF-45 | RN-09 | Implementado | @tab:d4b-cu-06 (Anexo B) |
| CU-07 | Recoger, usar y lanzar un arma | Jugador | Anfitrión (`WeaponDirectorNode`) | «extend» CU-01 (Pelea) | RF-27 a RF-31 | RN-12, RN-13 | Implementado | @tab:d4b-cu-07 (Anexo B) |
| CU-08 | Enfrentar al guardián en el nivel 160 | Jugador | Anfitrión | «extend» CU-01 (Nivel 160) | RF-36, RF-32 | RN-15 | Implementado | @tab:d4b-cu-08 (Anexo B) |
| CU-09 | Pausar y reiniciar la ronda (partida local) | Jugador | — | «extend» CU-01 (Menú de la partida) | RF-06, RF-07, RF-05 | RN-17 | Implementado | @tab:d4b-cu-09 |
| CU-10 | Consultar los créditos | Jugador | — | «extend» CU-01 (Menú de la sala) | RF-11 | — | Implementado | @tab:d4b-cu-10 (Anexo B) |
| CU-11 | Consultar el panel de análisis F2 | Jugador | — | Independiente | RF-48, RF-31 | RN-13 | Implementado | @tab:d4b-cu-11 (Anexo B) |
| CU-12 | Pasar al nivel siguiente (partidas encadenadas) | Jugador | Anfitrión; otros jugadores | «extend» CU-01 (Resultados) | RF-57, RF-08 | RN-22, RN-19 | Implementado; nuevo en la versión 2.0 del documento | @tab:d4b-cu-12 (Anexo B) |

Nota. RF y RN principales de cada caso; la especificación de cada uno añade los demás. El guardián de CU-08
(`BossDoorkeeper`) no es actor: es parte del nivel 160. La guía del parcial final pide entre los seis casos especificados uno con
un movimiento especial (CU-02), uno de guardado y carga (CU-04, que guarda las opciones y las carga al arrancar), uno
de ajuste del volumen (CU-04, con `Volumen de musica` como ejemplo) y uno de paso de un nivel al siguiente (CU-12,
añadido en la versión 2.0 del documento: la funcionalidad es de la versión 1.0.0, P10). El diagrama de casos de uso
(@fig:casos-uso) es el de la versión 1.0 y no dibuja CU-12.

### 3.6.3 Especificación de los casos de uso

Esta sección especifica con la Tabla 18 de la guía cinco casos: CU-01 (flujo entre pantallas), CU-02 (movimiento
especial), CU-04 (persistencia), CU-05 (red) y CU-09 (pausa y reinicio). Los otros seis están en el Anexo B. Los
nombres de escenas, nodos, scripts y funciones son los del repositorio, y los textos entre comillas invertidas son los
que ve el jugador.

#### CU-01 Jugar una partida local completa (flujo de pantallas)

Tabla: Especificación del caso de uso CU-01 {#tab:d4b-cu-01}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-01. Jugar una partida local completa (flujo de pantallas) |
| Actor principal y secundarios | Principal: Jugador.<br>Secundarios: otros jugadores locales (mismo PC, hasta 4 entre dos mitades de teclado y mandos); Anfitrión (en local, este mismo PC: `RoundFlow` y `MatchReferee` deciden la partida); Sistema de archivos (marca de la introducción en `user://settings.cfg`). |
| Descripción | El jugador abre el juego, entra en la sala, empieza la partida eliminando a un amigo, pelea la ronda, ve el resultado, juega las partidas siguientes, que se encadenan solas en otros niveles, y vuelve a la sala. Recorre el flujo completo de pantallas (@fig:flujo-pantallas) y las fases `LOBBY`, `LOADING`, `COUNTDOWN`, `PLAYING`, `ROUND_END` y `MATCH_END` de `MatchState.Phase` (@fig:estados-juego). |
| Precondiciones | 1. El juego arranca sin argumentos (sin `--classic-menu`).<br>2. Hay al menos dos dispositivos de entrada libres (KB1, KB2 o mandos).<br>3. `Settings.boot` ya leyó `user://settings.cfg` en `Main._ready`. |
| Disparador | El jugador abre `super-stick-brawl.exe` (o `play.cmd` sin argumentos). |
| Flujo básico | 1. El sistema arranca (`Main.start_from_args` → `open_menu` → `start_local_game`) y muestra la sala `LOCAL` de `ArenaLobby` con `MUEVETE PARA ENTRAR`.<br>2. El jugador pulsa una tecla de juego de su mitad del teclado (por ejemplo W en KB1). `DeviceJoin` (`_input_arena`, `join_device`) crea su stickman y la sala pide `FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`.<br>3. Un segundo jugador se une igual con otro dispositivo. La sala muestra `ELIMINA A UN AMIGO PARA EMPEZAR` y `PEGALE HASTA EL 50 %`.<br>4. Los jugadores se golpean en la sala. Sobre la cabeza de cada uno se ve su % (`ArenaLobby._refresh_marks`).<br>5. El % de un jugador llega a 50. El sistema lo elimina (`ArenaLobby.host_eliminate`), muestra `ELIMINADO` y `EMPIEZA LA PARTIDA` y a los 500 ms empieza la partida (`_host_start_match` → `RoundFlow.host_start_match`).<br>6. El sistema carga el nivel en `World/LevelSlot` sin cambiar de escena (fase `LOADING`). Cuando el nivel está cargado pasa a `COUNTDOWN` (`RoundFlow._step_loading`, `_begin_countdown`): `CountdownOverlay` muestra `3`, `2`, `1` y `¡YA!` con la entrada bloqueada, y el `Hud` muestra un panel por jugador.<br>7. En `PLAYING` los jugadores pelean (punto de extensión Pelea: CU-02, CU-03, CU-07; punto de extensión Nivel 160: CU-08). Cada golpe suma % (RF-13) y suena la pista `play`.<br>8. La cadera de un jugador sale de la zona de muerte. Pierde una vida (`MatchReferee._report_own_kos` → `_host_ko`), suena `ko` y reaparece a los 1500 ms con 0 % y 2000 ms de invencibilidad (`_host_respawn_due`).<br>9. Queda un solo jugador con vidas. Tras 700 ms de cámara lenta, el sistema cierra la ronda (`MatchReferee.host_step` → `RoundFlow.host_end_round`) y muestra `FIN DE RONDA` (fase `ROUND_END`, 3 s).<br>10. El sistema pasa a `MATCH_END`. `ResultsOverlay` muestra `GANADOR`, el nombre del ganador y la ceremonia de la corona (`_start_ceremony`, 2,4 s).<br>11. A los 3000 ms, el anfitrión empieza la partida siguiente en el nivel siguiente con los mismos jugadores (`RoundFlow._chain_next_match`); cada uno aparece en el punto libre más cercano a donde quedó (`get_carried_spawn`) y el ganador lleva la corona (`MatchReferee.host_update_crown`). Sigue en el paso 6.<br>12. Cuando el grupo quiere parar, un jugador abre `MatchMenu` y elige `Salir al lobby` y `Si, salir` (`Main._on_match_menu_leave`). `ResultsOverlay` muestra `FIN DE LA PARTIDA` durante 1000 ms y todos vuelven a la sala (`RoundFlow._enter_lobby`) con 0 %. |
| Flujos alternos | A1 (desde el paso 1): primer arranque en este PC (`progress/intro_seen = 0`). `ArenaLobby.should_show_intro` es verdadero y `show_intro` muestra `IntroOverlay` (16 s, mudo). Una tecla o un botón la salta; al cerrarse, `_on_intro_closed` guarda `intro_seen = 1`. Sigue en el paso 2.<br>A2 (desde el paso 4): un jugador del anfitrión golpea la caja `NIVEL` (golpe normal: opción siguiente; golpe fuerte: lista siguiente) o cualquiera golpea `COLOR` (siguiente color libre). Sigue en el paso 4.<br>A3 (desde el paso 3): un jugador mantiene 0,7 s Tab (KB1), Retroceso (KB2) o Back (mando) y sale de la sala. Sigue en el paso 3.<br>A4 (desde el paso 1, en la sala): Esc abre `LobbyMenu`. `Opciones` lleva a CU-04; `Salir del juego` y `Si, salir` cierran el juego (`ArenaLobby._on_quit`) y el caso termina.<br>A5 (desde el paso 7): un jugador abre `MatchMenu` con Esc o Start. La partida queda en pausa mientras el menú está abierto; `Seguir` la reanuda y `Reiniciar ronda` la vuelve a empezar (CU-09). Con `Salir al lobby` y `Si, salir` sigue en el paso 12.<br>A6 (desde el paso 9): se acaba el límite de 300 s (`MatchReferee._host_time_out`). Gana quien tenga más vidas y, a igualdad, menos % (`MatchRules.pick_time_winner`). Si empatan en las dos cosas, `ResultsOverlay` dice `EMPATE` y no hay ceremonia ni corona. Sigue en el paso 11.<br>A7 (desde el paso 12): un jugador de este PC ya sumó su 10.ª victoria (`LoreProgress.WINS_FOR_ENDING`). Al volver a la sala se muestra `EndingOverlay` (RF-42).<br>A8 (desde el paso 11): queda menos de 2 jugadores (por ejemplo, se desconectó un mando). En lugar de encadenar, todos vuelven a la sala (`RoundFlow._enter_lobby`). |
| Flujos de excepción | E1 (desde el paso 2): un quinto dispositivo intenta unirse. El sistema no crea jugador (como mucho 4 por sesión, RN-09) y la sala sigue igual.<br>E2 (desde el paso 5): solo hay un jugador en la sala. Nadie puede ser eliminado y la partida no empieza; la sala sigue pidiendo `FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`.<br>E3 (desde el paso 7): se desconecta el mando de un jugador. Su jugador se da de baja (`DeviceJoin._on_joy_connection_changed`). Si con eso queda un solo jugador con vidas, la ronda se decide como en el paso 9; si no queda ninguno, se vuelve a la sala.<br>E4 (desde el paso 1): `user://settings.cfg` falta, está vacío o está roto. `Settings.boot` sigue con los valores por defecto (RNF-16) y la introducción sale como en un primer arranque (A1). |
| Poscondiciones | Éxito: todos están en la sala `LOCAL` en fase `LOBBY` con 0 %; el ganador de la última partida lleva la corona (RN-19); cada victoria de un jugador de este PC sumó 1 a `progress/wins` y quedó guardada (`LoreProgress`).<br>Fallo: si el juego se cierra (A4) no queda ninguna partida a medias y los ajustes guardados no cambian. |
| Reglas de negocio y requisitos | RN: RN-01, RN-04, RN-05, RN-06, RN-07, RN-09, RN-17, RN-19, RN-20, RN-22<br>RF/RNF: RF-01, RF-02, RF-04, RF-05, RF-06, RF-08, RF-13 a RF-16, RF-37, RF-39, RF-40, RF-42, RF-57; RNF-04, RNF-16 |
| Escenas y scripts que lo implementan | `src/game/main.tscn` (nodo `Main`); `src/game/main.gd` (`start_from_args`, `open_menu`, `start_local_game`, `_on_match_menu_leave`); `src/input/device_join.gd` (`_input_arena`, `join_device`, `_on_joy_connection_changed`); `src/lobby/arena_lobby.gd` (`should_show_intro`, `show_intro`, `_on_intro_closed`, `host_eliminate`, `_host_start_match`, `_refresh_marks`, `_on_quit`); `src/game/round_flow.gd` (`host_start_match`, `_step_loading`, `_begin_countdown`, `host_end_round`, `_chain_next_match`, `get_carried_spawn`, `_enter_lobby`); `src/game/match_referee.gd` (`_report_own_kos`, `_host_ko`, `_host_respawn_due`, `host_step`, `_host_time_out`, `host_update_crown`); `src/ui/countdown_overlay.gd`; `src/ui/hud.gd`; `src/ui/results_overlay.gd` (`_on_changed`, `_start_ceremony`); `src/ui/intro_overlay.gd`. |

Nota. Pruebas: CP-01, CP-04, CP-05, CP-09, CP-16, CP-17, CP-42 y CP-69, automáticas, en verde en el gate de la
versión 1.0.0. El diagrama de actividades del core loop está en la @fig:actividad-core.

#### CU-02 Ejecutar un movimiento especial: Embestida

Tabla: Especificación del caso de uso CU-02 {#tab:d4b-cu-02}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-02. Ejecutar un movimiento especial: Embestida |
| Actor principal y secundarios | Principal: Jugador con el color rojo.<br>Secundario: Anfitrión (valida el uso de la habilidad y el golpe). |
| Descripción | El jugador rojo pulsa la acción de habilidad. Su stickman sale en horizontal hacia el lado al que apunta durante 24 ticks y golpea a quien encuentra delante (10 %). Después la habilidad queda 5 s en enfriamiento. Es el movimiento especial `Embestida` (@tab:movimientos). |
| Precondiciones | 1. Fase `PLAYING`.<br>2. El jugador tiene el color 1 (rojo), así que su habilidad es `Embestida` (`AbilityDB.get_for_color`; `data/abilities/dash.tres`).<br>3. Las habilidades están encendidas en la sesión (`abilities_enabled`).<br>4. El stickman no está aturdido.<br>5. Pasaron 600 ticks (5 s) desde su último uso aceptado. |
| Disparador | El jugador pulsa la acción de habilidad: `kb1_ability` (Q), `kb2_ability` (N) o Y en el mando. |
| Flujo básico | 1. En cada tick, `Stickman._physics_process` llama a `AbilityController.physics_update`, que detecta la pulsación (`_is_pressed`) y llama a `_try_use`.<br>2. `_try_use` comprueba la puerta (`AbilityAuthority.can_use_now`: habilidades encendidas y fase `PLAYING`) y el enfriamiento (`AbilityLedger.get_remaining_ms` = 0).<br>3. `AbilityDash.prepare` elige el lado: el de la componente horizontal del apuntado si pasa de 0,05 (`AIM_SIDE_DEADZONE`); si no, hacia donde mira el stickman.<br>4. `AbilityDash.start` fija la velocidad (`ground_speed` = 1250 px/s) y arma el golpe de `data/abilities/dash_attack.tres` (`arm_hitbox`).<br>5. `AbilityController._send(Ability.Stage.START, ...)` muestra el efecto en este PC y envía la petición `Protocol.Request.ABILITY` al anfitrión (`AbilityAuthority._send_use`).<br>6. El anfitrión valida el uso (`AbilityAuthority._on_request` → `_find_denial`). Sin motivo de rechazo, lo apunta en su registro de usos y difunde `Protocol.Event.ABILITY` a todos los PCs.<br>7. Durante 24 ticks (`duration_ticks`), `AbilityDash.tick` mantiene la velocidad horizontal, no deja ganar altura y coloca la cápsula de golpe delante del pecho. Mientras dura no se puede atacar ni levantar el escudo.<br>8. La cápsula toca a un rival. El PC del atacante propone el golpe y el anfitrión lo valida en `CombatAuthority._find_discard_reason` (con `AbilityAuthority.host_allows_hit`: hay un uso aceptado en esa vida). El rival suma 10 % y sale lanzado según `Knockback.compute` (`base_knockback` 30, `knockback_growth` 60, ángulo 35°).<br>9. Pasados los 24 ticks, `tick` devuelve falso: el stickman se queda con `exit_speed` (320 px/s) y `AbilityDash.finish` apaga la cápsula.<br>10. El HUD muestra el enfriamiento: la línea del panel (`AbilityHudView`) y el arco sobre la cabeza (`AbilityCooldownView`) tardan 600 ticks en completarse. |
| Flujos alternos | A1 (desde el paso 3): el jugador apunta al lado contrario al que mira. La Embestida va hacia el lado apuntado y el stickman se gira (`set_facing`). Sigue en el paso 4.<br>A2 (desde el paso 4): el jugador está en el aire. La velocidad es `air_speed` (875 px/s) y en vertical sigue cayendo o subiendo como iba. Sigue en el paso 5.<br>A3 (desde el paso 8): no hay nadie delante. La Embestida termina sin golpe y el enfriamiento corre igual. Sigue en el paso 9.<br>A4 (desde el paso 8): el rival tiene el escudo levantado de frente. El golpe queda bloqueado (`PARRIED`), no suma % y el atacante queda 60 ticks sin poder atacar (RN-14). Sigue en el paso 9.<br>A5 (desde el paso 6): partida local. El anfitrión es este mismo proceso y la respuesta llega dentro de la misma llamada. |
| Flujos de excepción | E1 (desde el paso 2): la fase no es `PLAYING` (sala, cuenta atrás, resultados) o las habilidades están apagadas. La pulsación no tiene efecto (`presses_gated`).<br>E2 (desde el paso 2): no han pasado 600 ticks desde el último uso. La pulsación no tiene efecto ni se guarda para después (`presses_on_cooldown`).<br>E3 (desde el paso 1): el stickman está aturdido. `physics_update` no lee la pulsación.<br>E4 (desde el paso 6): el anfitrión rechaza el uso (`Denial.COOLDOWN`, `PHASE`, `LIFE`, `NOT_OWNER` o `WRONG_ABILITY`). Responde solo al que pidió con `Protocol.Event.ABILITY_DENIED`; `AbilityController.on_denied` corrige el enfriamiento y cualquier golpe de esa Embestida se descarta con `Discard.ABILITY_UNUSED`.<br>E5 (desde el paso 7): un golpe aturde al jugador rojo. `physics_update` corta el uso (`_stop(true)`) y el enfriamiento sigue contando. |
| Poscondiciones | Éxito: el rival alcanzado tiene 10 % más y fue lanzado; la habilidad del jugador rojo queda en enfriamiento 600 ticks; el anfitrión tiene apuntado el uso.<br>Fallo: con E1, E2 o E3 nada cambia; con E4 ningún rival suma % por esa Embestida. |
| Reglas de negocio y requisitos | RN: RN-02, RN-03, RN-10, RN-11, RN-14<br>RF/RNF: RF-22, RF-16, RF-21, RF-47; RNF-14 |
| Escenas y scripts que lo implementan | `Main/AbilityAuthority` (un `AbilityController` por jugador y `AbilityCooldownView`); `src/abilities/ability_controller.gd` (`physics_update`, `_try_use`, `_send`, `on_accepted`, `on_denied`); `src/abilities/ability_dash.gd` (`AbilityDash.prepare`, `start`, `tick`, `finish`); `src/abilities/ability_authority.gd` (`can_use_now`, `_on_request`, `_find_denial`, `_send_denial`, `host_allows_hit`); `src/combat/combat_authority.gd` (`_find_discard_reason`, `_decide`, `_host_commit`); `src/combat/knockback.gd` (`compute`); `src/abilities/ability_hud_view.gd`; `src/abilities/ability_cooldown_view.gd`; datos `data/abilities/dash.tres` y `data/abilities/dash_attack.tres`. |

Nota. Pruebas: CP-24 (`sc_ability_dash`, M1 y M2, en verde en el gate de la versión 1.0.0), PU-37 y PU-38. El
diagrama de secuencia del capítulo 4.3 muestra el mismo camino con el Blink, que comparte `AbilityController` y
`AbilityAuthority`.

#### CU-04 Cambiar y guardar una opción (persistencia)

Tabla: Especificación del caso de uso CU-04 {#tab:d4b-cu-04}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-04. Cambiar y guardar una opción (persistencia) |
| Actor principal y secundarios | Principal: Jugador.<br>Secundario: Sistema de archivos (`user://settings.cfg`). |
| Descripción | El jugador abre `OPCIONES` desde el menú de la sala o de la partida y cambia un ajuste, por ejemplo `Volumen de musica`. El cambio se aplica en el acto y se guarda al salir de la pantalla; al abrir otra vez el juego el valor sigue. La estructura del archivo está en la @tab:persistencia. |
| Precondiciones | 1. El juego está en la sala o en una partida (`COUNTDOWN`, `PLAYING` o `ROUND_END`).<br>2. `Settings.boot` leyó el archivo al arrancar (`Main._ready`). |
| Disparador | El jugador pulsa Esc (o Start en un mando que maneja a un jugador) en la sala y elige `Opciones` en `LobbyMenu`. |
| Flujo básico | 1. El sistema abre `LobbyMenu` (`MENU`) con el foco en `Seguir` (`LobbyMenu.open`).<br>2. El jugador elige `Opciones`. El sistema muestra `OPCIONES` (`LobbyMenu._on_options` → `Options.open`).<br>3. El jugador baja a la fila `Volumen de musica` y pulsa flecha derecha (o derecha en la cruceta).<br>4. El sistema sube el valor 5 puntos (`Options._on_row_input` → `_step` → `Settings.set_value(&"music_volume", ...)`), lo recorta a 0-100 y lo aplica al bus `Music` en el acto (`Settings.apply_audio`). La fila muestra el valor nuevo entre `<` y `>`.<br>5. El jugador pulsa Esc o B, o elige `Volver`.<br>6. El sistema guarda y cierra (`Options._leave` → `dismiss` → `_save_if_dirty` → `Settings.save`). `Settings.save` escribe `[meta] version = 1` y las secciones de ajustes en `user://settings.cfg` con `ConfigFile.save` y vuelve a la lista de `LobbyMenu` (`_on_options_closed`).<br>7. En el siguiente arranque, `Settings.boot` → `reread` → `_read_file` lee el valor guardado y `apply_all` lo aplica. |
| Flujos alternos | A1 (desde el paso 1): en partida, Esc o Start abren `MatchMenu` y `Opciones` llama a `MatchMenu._on_options`. En partida local la partida sigue en pausa mientras tanto; en red sigue corriendo debajo. Sigue en el paso 3.<br>A2 (desde el paso 3): la fila es un interruptor (`Pantalla completa`, `Sincronizacion vertical`, `Ayuda en pantalla`, `Brillo (glow)`). Enter, Espacio o A lo alternan entre `Si` y `No`; la pantalla y la sincronización se aplican con `Settings.apply_window`. Sigue en el paso 5.<br>A3 (desde el paso 3): con el ratón, clic izquierdo sube el valor y clic derecho lo baja. Sigue en el paso 5.<br>A4 (desde el paso 3): el jugador escribe en `Nombre` o cambia `Director de armas (anfitrion)` (solo con ratón). `Settings.set_player_name` o `Settings.set_weapon_director` marcan la pantalla como cambiada y se guarda en el paso 6.<br>A5 (desde el paso 3): el jugador elige `Calibrar mando`. `PadCalibration` toma el reposo de los sticks y lo guarda en la sección `pad_rest` en el acto.<br>A6 (desde el paso 5): el jugador cierra la ventana con `OPCIONES` abierta. `Options._notification` (`NOTIFICATION_WM_CLOSE_REQUEST`) guarda antes de salir. |
| Flujos de excepción | E1 (desde el paso 4): el valor ya está en su tope (0 o 100). `Settings.set_value` lo recorta, `_step` ve que no cambió y no marca nada para guardar.<br>E2 (desde el paso 6): `ConfigFile.save` falla (por ejemplo, la carpeta no se puede escribir). `Settings.save` escribe el aviso `Settings: no se pudo guardar ...` y devuelve el error. El valor sigue aplicado en esta sesión pero no se conserva al reiniciar.<br>E3 (desde el paso 7): el archivo falta, está vacío, pasa de 65536 bytes o tiene basura. `_parse_file` lo ignora o `clean_text` descarta las líneas que no entiende; lo que no se pueda leer queda con su valor por defecto y el juego arranca igual (RNF-16).<br>E4 (desde el paso 7): un valor del archivo está fuera de rango o es de otro tipo. `Settings.sanitize` lo recorta o pone el de por defecto. |
| Poscondiciones | Éxito: el ajuste tiene el valor nuevo en el juego y en `user://settings.cfg`, y lo conserva tras reiniciar.<br>Fallo: con E2 el valor solo dura hasta cerrar el juego; con E3 o E4 se usan los valores por defecto o recortados. |
| Reglas de negocio y requisitos | RN: ninguna regla del juego; RN-13 si se cambia `Director de armas (anfitrion)`<br>RF/RNF: RF-09, RF-43, RF-10; RNF-06, RNF-16 |
| Escenas y scripts que lo implementan | `Main/UI/LobbyMenu` y `Main/UI/MatchMenu`, cada uno con su `Options`; `src/lobby/lobby_menu.gd` (`open`, `_on_options`, `_on_options_closed`); `src/ui/match_menu.gd` (`_on_options`, `_on_options_closed`); `src/ui/options.gd` (`open`, `_on_row_input`, `_step`, `_leave`, `dismiss`, `_save_if_dirty`, `_notification`); `src/core/settings.gd` (`boot`, `reread`, `_read_file`, `_parse_file`, `clean_text`, `sanitize`, `set_value`, `apply_audio`, `apply_window`, `save`); `src/input/pad_calibration.gd`; archivo `user://settings.cfg` (`project.godot:17-18`). |

Nota. Pruebas: CP-10, CP-46 y CP-02 (automáticas, en verde en el gate de la versión 1.0.0), PU-11, PU-71 y PU-72. El
diagrama de secuencia del guardado de una opción está en el capítulo 4.3.

#### CU-05 Crear una partida en red local y unirse

Tabla: Especificación del caso de uso CU-05 {#tab:d4b-cu-05}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-05. Crear una partida en red local y unirse |
| Actor principal y secundarios | Principal: Jugador anfitrión (PC A).<br>Secundario: Jugador remoto (PC B, en la misma red local). |
| Descripción | El jugador A convierte su sala en una partida de red local metiéndose en la caja `CREAR PARTIDA`. El jugador B, en otro PC, la encuentra con `BUSCAR PARTIDA` (o escribe la dirección en `UNIRSE POR IP`) y entra en la sala de A. Después juegan la partida de CU-01, con el PC A como anfitrión. |
| Precondiciones | 1. Dos PCs con la misma versión del juego (`Protocol.VERSION = 26`) en la misma red local.<br>2. Ninguno de los dos tiene una sesión de red abierta (`NetManager.Mode.OFFLINE`).<br>3. Cada PC tiene al menos un jugador en su sala.<br>4. La red deja pasar UDP en el puerto de juego 24565 y en los de las balizas, 24566 y 24567 (`LanDiscovery`). |
| Disparador | El jugador A cruza la puerta a la sala `ONLINE` y se queda quieto dentro de la caja `CREAR PARTIDA`. |
| Flujo básico | 1. El jugador A cruza la puerta (`LobbyDoor`) a la sala `ONLINE`, que muestra `JUGAR ONLINE` y `METETE EN UNA CAJA`.<br>2. A se queda 0,4 s quieto en `CREAR PARTIDA` (`DWELL_TICKS = 48`) y la caja se cierra con él dentro.<br>3. A los 0,3 s (`HOST_DELAY_TICKS = 36`), el PC A pasa a hostear con los jugadores que ya tiene (`ArenaLobby._host_from_box` → `Main.start_host_game` → `NetManager.host`, modo `HOSTING`) y anuncia la partida en la red local con balizas (`LanDiscovery.set_announcement`). La caja dice `PARTIDA CREADA` y la sala muestra `TU IP:` y `PUERTO: 24565`.<br>4. En el PC B, el jugador B se mete en `BUSCAR PARTIDA`. El PC B escucha balizas hasta 4 s (`ArenaLobby._search_from_box`, `LanDiscovery.start_search`) y la caja dice `BUSCANDO...`.<br>5. Llega la baliza de A. La caja de B dice `PARTIDA ENCONTRADA` y B se une (`ArenaLobby.join` → `Main.start_join_game` → `NetManager.join`, modo `CONNECTING`).<br>6. B saluda (`HELLO`) y A responde (`WELCOME`) con su versión de protocolo. Si coincide, B pasa a `CLIENT` y sus jugadores entran en la sala de A, que B ve como `PARTIDA DE` seguido de la dirección y el puerto de A.<br>7. Los jugadores de los dos PCs juegan la partida (incluye CU-01). A decide fases, golpes y KO; cada PC ve a los jugadores del otro como títeres (`StickmanPuppet`) movidos por las poses que envía `RagdollRelay` 30 veces por segundo.<br>8. Al terminar la partida, todos vuelven a la sala de A. |
| Flujos alternos | A1 (desde el paso 4): B golpea la caja `UNIRSE POR IP`. `JoinOverlay` (`UNIRSE POR IP`) pide `Direccion` y `Puerto` (por defecto 24565). Con `Unirse` o Enter, `ArenaLobby._on_join_confirmed` llama a `join(address, port)`. Sigue en el paso 6.<br>A2 (desde el paso 7 u 8): B elige `Salir de la partida` y `Si, salir` en `LobbyMenu` o `MatchMenu`. B vuelve a su sala local; en A sus jugadores desaparecen y la partida sigue.<br>A3 (desde el paso 8): A elige `Cerrar la partida` y `Si, salir` en `LobbyMenu`. La sesión se cierra para todos y cada uno vuelve a su sala.<br>A4 (desde el paso 6): un tercer PC se une de la misma forma, hasta 4 jugadores en total. |
| Flujos de excepción | E1 (desde el paso 3): `NetManager.host` no puede abrir el puerto. La caja dice `NO SE PUDO CREAR` y A sigue en su sala local.<br>E2 (desde el paso 4): no se puede empezar la búsqueda. La caja dice `NO SE PUDO BUSCAR`.<br>E3 (desde el paso 5): en 4 s no llega ninguna baliza. La caja dice `NO SE ENCONTRO NINGUNA PARTIDA` y la sala propone `PRUEBA CON UNIRSE POR IP`.<br>E4 (desde el paso 6): A no contesta en 8 s (`CONNECT_TIMEOUT_MS`). B vuelve a su sala con `NO SE PUDO CONECTAR`.<br>E5 (desde el paso 6): la versión de protocolo es distinta. B vuelve a su sala con `EL ANFITRION USA OTRA VERSION` (RNF-13).<br>E6 (desde el paso 6, por IP): la partida de A ya empezó. A responde `GOODBYE` y B vuelve con `ESA PARTIDA YA HA EMPEZADO` (RN-09).<br>E7 (desde el paso 7): A cierra el juego o deja de enviar 4 s (`SilenceWatch`). B vuelve a su sala con `EL ANFITRION CERRO LA PARTIDA` y `HAS VUELTO A TU SALA` (RF-46).<br>E8 (desde el paso 7): B deja de enviar. A marca a sus jugadores con el símbolo de sin señal a los 2000 ms (`ConnectionMarks`) y los quita a los 4000 ms; en `PLAYING` el anfitrión les da KO por silencio a los 3000 ms (RN-04). La partida sigue. |
| Poscondiciones | Éxito: los dos PCs comparten la sesión (A en `HOSTING`, B en `CLIENT`) y la sala o la partida de A, con A como autoridad.<br>Fallo: B sigue o vuelve a su sala local (`OFFLINE`) con el motivo en pantalla; A sigue hosteando, o en su sala local con E1. |
| Reglas de negocio y requisitos | RN: RN-04, RN-09, RN-17<br>RF/RNF: RF-44, RF-46, RF-01; RNF-11, RNF-12, RNF-13, RNF-14 |
| Escenas y scripts que lo implementan | `Main/ArenaLobby` (`ArenaRoom`, `LobbyBox`, `LobbyDoor`), `Main/ArenaLobby/LanDiscovery`, `Main/UI/JoinOverlay`, `Main/ConnectionMarks`; `src/lobby/arena_lobby.gd` (`_host_from_box`, `_search_from_box`, `_on_join_ip_crate`, `_on_join_confirmed`, `join`, `_on_session_ended`); `src/game/main.gd` (`start_host_game`, `start_join_game`); `src/autoload/net_manager.gd` (`host`, `join`, `leave`); `src/net/lan_discovery.gd` (`set_announcement`, `start_search`, `take_found`); `src/lobby/join_overlay.gd`; `src/net/silence_watch.gd`; `src/net/ragdoll_relay.gd`; `src/stickman/stickman_puppet.gd`. |

Nota. Pruebas: CP-47, CP-48, CP-50 y CP-60 (pares M2 con procesos en 127.0.0.1, en verde en el gate de la versión
1.0.0), PU-73, PU-74, PU-77 y PU-79. Antecedente en dos PCs reales: las correcciones de red local de `c09ad33` y
`4ee6ef5` (DF-08, DF-09). La sesión de red como máquina de estados (`NetManager.Mode`) está en el capítulo 4.3.

#### CU-09 Pausar y reiniciar la ronda (partida local)

Tabla: Especificación del caso de uso CU-09 {#tab:d4b-cu-09}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-09. Pausar y reiniciar la ronda (partida local) |
| Actor principal y secundarios | Principal: Jugador.<br>Secundarios: ninguno (los otros jugadores locales ven la pausa). |
| Descripción | En una partida local, el jugador abre el menú de la partida y el juego se detiene mientras el menú está abierto. Puede seguir desde el mismo estado con `Seguir` o volver a empezar la ronda con `Reiniciar ronda`. En red el menú no detiene la partida. |
| Precondiciones | 1. Partida local: sin sesión de red (`NetManager.Mode.OFFLINE`).<br>2. Fase `COUNTDOWN`, `PLAYING` o `ROUND_END` (las fases en que `MatchMenu` está disponible). |
| Disparador | Un jugador pulsa Esc o Start durante la partida. |
| Flujo básico | 1. El jugador pulsa Esc o Start en `PLAYING`.<br>2. El sistema abre `MatchMenu` con la nota `Partida en pausa` y detiene la partida (`Main._apply_pause`): pone el árbol en pausa (`get_tree().paused`) y congela la hora de la partida (`NetManager.set_clock_frozen`), así que ningún cuerpo se mueve y el reloj de la ronda, las reapariciones, los enfriamientos y las trampas no avanzan. El menú, los sonidos, la música, `NetManager` y `GameFeel` siguen funcionando (`PROCESS_MODE_ALWAYS`).<br>3. El jugador elige `Seguir`.<br>4. El sistema cierra el menú, quita la pausa y la partida sigue desde el mismo estado: el stickman vuelve a moverse en 2 ticks. |
| Flujos alternos | A1 (desde el paso 3): el jugador elige `Reiniciar ronda` y confirma con `Si, reiniciar` (el foco empieza en `No, seguir jugando`). El sistema cierra el menú, quita la pausa y vuelve a anunciar `LOADING` con la misma ronda y el mismo nivel (`Main._on_match_menu_restart` → `RoundFlow.host_restart_round`): el nivel se recarga, todos quedan a 0 % y con las vidas completas y empieza otra cuenta atrás (RF-07).<br>A2 (desde el paso 3): el jugador elige `Opciones` (CU-04). La partida sigue en pausa mientras tanto.<br>A3 (desde el paso 3): el jugador elige `Salir al lobby` y `Si, salir`. Termina como el paso 12 de CU-01.<br>A4 (desde el paso 2): con la partida en pausa, F2 y F3 siguen abriendo el panel de análisis y los datos de red (`DebugInput`). |
| Flujos de excepción | E1 (desde el paso 2): la partida es en red (anfitrión o cliente). El menú se abre con la nota `En linea la partida no se pausa` y la partida no se detiene (RN-17). El anfitrión ve también `Reiniciar ronda`; un cliente no la ve.<br>E2 (desde el paso 1): la fase es `LOBBY` o `MATCH_END`. El menú de la partida no está disponible (`MatchMenu.set_available`); en la sala, Esc abre `LobbyMenu`. |
| Poscondiciones | Éxito: la partida continúa desde el instante en que se pausó (`Seguir`) o la ronda empieza de nuevo en el mismo nivel (`Reiniciar ronda`).<br>Fallo: en red no hay pausa y la partida sigue corriendo con el menú abierto. |
| Reglas de negocio y requisitos | RN: RN-17<br>RF/RNF: RF-05, RF-06, RF-07 |
| Escenas y scripts que lo implementan | `Main/UI/MatchMenu` (`src/ui/match_menu.gd`: `open`, `close`, `set_available`, `_refresh_entries`, `_on_restart`, señales `restart_confirmed` y `leave_confirmed`); `src/game/main.gd` (`_on_match_menu_toggled`, `_apply_pause`, `_on_match_menu_restart`, `_on_match_menu_leave`); `src/autoload/net_manager.gd` (`set_clock_frozen`); `src/game/round_flow.gd` (`host_restart_round`). |

Nota. Pruebas: CP-07 y CP-08 (escenarios `sc_pause_local` y `sc_match_menu`, M1 y M2), PU-93, PU-94 y PU-95, en
verde en el gate de la versión 1.0.0. La decisión de diseño es ADR-013: `docs/PLAN.md` prohibía `paused` durante la
partida y la sub-fase P1 cambió esa regla solo para la partida local.

# Anexo A. Product backlog completo

Este anexo recoge las 60 historias de usuario de la @tab:hu-resumen con el formato de la Tabla 17 de la guía. Los criterios de cada campo están en 3.5.1: los puntos son la estimación retrospectiva del equipo (HU-06, HU-07 y HU-11 se estimaron antes de construirse); la prioridad es la MoSCoW del RF principal; la iteración es la del commit que terminó la historia, con ese commit como evidencia (en I4, también el pull request que la integró en `main`); y los RNF aparecen solo cuando los comprueban las mismas pruebas que la historia. Estado en la versión 1.0.0: las 60 historias están terminadas. El responsable de todas es Erick Ocampo, que construyó el juego dirigiendo agentes de IA (3.5.1).

## A.1 Sala, menús y pantallas

Tabla: HU-01. Unirse a la sala {#tab:d4b-hu-01}

| Campo | Contenido |
|---|---|
| ID y título | HU-01. Unirse a la sala |
| Historia | Como jugador, quiero unirme a la sala moviéndome o pulsando un botón de mi dispositivo, para empezar a jugar sin pasar por menús. |
| Criterios de aceptación | Escenario 1: Dado el juego recién abierto en la sala `LOCAL` sin jugadores, cuando alguien pulsa W en el teclado 1 (KB1), entonces aparece su stickman en la sala y el rótulo pide `FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`.<br>Escenario 2: Dado un jugador de KB1 en la sala, cuando mantiene Tab 0,7 s (84 ticks), entonces su stickman sale de la sala; y con 4 jugadores en la sala, un quinto dispositivo que pulsa un botón no crea ningún jugador. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `20919de`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-01<br>Casos de prueba: CP-01; pruebas unitarias: PU-01, PU-02 y PU-03 |

Tabla: HU-02. Menú de la sala {#tab:d4b-hu-02}

| Campo | Contenido |
|---|---|
| ID y título | HU-02. Menú de la sala |
| Historia | Como jugador, quiero abrir el menú de la sala con Esc o Start, para ir a Opciones, salir de la sala o cerrar el juego. |
| Criterios de aceptación | Escenario 1: Dado un jugador en la sala, cuando pulsa Esc, entonces se abre `LobbyMenu` con el título `MENU` y el foco en `Seguir`.<br>Escenario 2: Dado el menú de la sala abierto, cuando el jugador elige `Salir del juego` y después `Si, salir`, entonces el juego se cierra; si elige `No, seguir aqui`, vuelve a la lista del menú. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `20919de`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-02, RNF-06<br>Casos de prueba: CP-02; pruebas unitarias: ninguna (lo cubre el escenario `sc_ui_cycle`) |

Tabla: HU-03. Elegir color y nivel {#tab:d4b-hu-03}

| Campo | Contenido |
|---|---|
| ID y título | HU-03. Elegir color y nivel |
| Historia | Como anfitrión, quiero elegir color y nivel golpeando las cajas de la sala, para variar la partida. |
| Criterios de aceptación | Escenario 1: Dado un jugador del anfitrión en la sala, cuando golpea la caja `NIVEL` con un golpe normal, entonces el nivel pasa a la opción siguiente de la lista y el dibujo de encima de la caja (`LevelPreview`) muestra ese nivel; un jugador de un cliente que la golpea ve `SOLO EL ANFITRION`.<br>Escenario 2: Dado que los 4 colores están ocupados, cuando un jugador golpea la caja `COLOR`, entonces la caja dice `NO HAY OTRO LIBRE` y su color no cambia. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `20919de` (cajas), `050c4b6` (catálogo y rotación), 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-03<br>Casos de prueba: CP-03; pruebas unitarias: PU-04 y PU-05 |

Tabla: HU-04. Empezar eliminando a un amigo {#tab:d4b-hu-04}

| Campo | Contenido |
|---|---|
| ID y título | HU-04. Empezar eliminando a un amigo |
| Historia | Como jugador, quiero empezar la partida eliminando a un amigo en la sala, para entrar en juego sin pantallas intermedias. |
| Criterios de aceptación | Escenario 1: Dado dos jugadores en la sala, cuando el % de uno llega a 50, entonces la sala muestra `ELIMINADO` y `EMPIEZA LA PARTIDA`, se carga el nivel y se ven `3`, `2`, `1` y `¡YA!` antes de poder moverse.<br>Escenario 2: Dado un solo jugador en la sala, cuando pasa el tiempo, entonces la partida no empieza y la sala sigue pidiendo `FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON`. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `edb2c1c` (fases), 2026-10-07; `20919de`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-04, RNF-03<br>Casos de prueba: CP-04 y CP-05; pruebas unitarias: PU-06, PU-07 y PU-92 |

Tabla: HU-05. Menú de la partida {#tab:d4b-hu-05}

| Campo | Contenido |
|---|---|
| ID y título | HU-05. Menú de la partida |
| Historia | Como jugador, quiero un menú dentro de la partida, para cambiar opciones o volver al lobby. |
| Criterios de aceptación | Escenario 1: Dado una partida local en `PLAYING`, cuando un jugador pulsa Esc, entonces se abre `MatchMenu` con `Seguir`, `Reiniciar ronda`, `Opciones` y `Salir al lobby`, y los jugadores de ese PC dejan de recibir entrada mientras está abierto.<br>Escenario 2: Dado el menú de la partida abierto en el anfitrión, cuando elige `Salir al lobby` y `Si, salir`, entonces todos ven `FIN DE LA PARTIDA` durante 1 s y vuelven a la sala. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `ca03e4c`, 2026-10-07)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-05<br>Casos de prueba: CP-06; pruebas unitarias: PU-08 |

Tabla: HU-06. Pausar la partida local {#tab:d4b-hu-06}

| Campo | Contenido |
|---|---|
| ID y título | HU-06. Pausar la partida local |
| Historia | Como jugador local, quiero pausar la partida, para atender algo sin perder la ronda. |
| Criterios de aceptación | Escenario 1: Dado una partida local (sin sesión de red) en `PLAYING`, cuando un jugador abre el menú de la partida con Esc o Start, entonces el menú dice `Partida en pausa`, ningún cuerpo se mueve más de 1 px en 240 ticks y la hora de la partida no avanza; cuando elige `Seguir`, el stickman vuelve a moverse en 2 ticks desde el mismo estado.<br>Escenario 2: Dado una partida en red, cuando un jugador abre el menú de la partida, entonces la partida no se detiene (RN-17) y el menú dice `En linea la partida no se pausa`. |
| Estimación y prioridad | Puntos: 5 (estimada antes de construirla)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (evidencia: `07e82af`, 2026-10-24; pull request #2)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-06<br>Casos de prueba: CP-07; pruebas unitarias: PU-93 y PU-94 |

Tabla: HU-07. Reiniciar la ronda {#tab:d4b-hu-07}

| Campo | Contenido |
|---|---|
| ID y título | HU-07. Reiniciar la ronda |
| Historia | Como jugador local, quiero reiniciar la ronda desde el menú, para empezar de nuevo sin volver a la sala. |
| Criterios de aceptación | Escenario 1: Dado una ronda local en la que un jugador tiene 1 vida y 80 %, cuando se elige `Reiniciar ronda` y se confirma con `Si, reiniciar`, entonces el mismo nivel se vuelve a cargar, ese jugador tiene 3 vidas y 0 % y hay una cuenta atrás nueva.<br>Escenario 2: Dado el menú de la partida abierto en un cliente de una partida en red, cuando el jugador mira la lista, entonces no está `Reiniciar ronda`: solo la tiene el anfitrión. |
| Estimación y prioridad | Puntos: 3 (estimada antes de construirla)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (evidencia: `07e82af`, 2026-10-24; pull request #2)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-07<br>Casos de prueba: CP-08; pruebas unitarias: PU-95 |

Tabla: HU-08. Ver el resultado {#tab:d4b-hu-08}

| Campo | Contenido |
|---|---|
| ID y título | HU-08. Ver el resultado |
| Historia | Como jugador, quiero ver al ganador o el empate al final, para saber cómo acabó la partida. |
| Criterios de aceptación | Escenario 1: Dado una ronda con dos jugadores, cuando uno pierde su última vida, entonces se ve `FIN DE RONDA` y después `GANADOR` con el nombre del otro durante 3 s, antes de la partida siguiente.<br>Escenario 2: Dado el reloj de la ronda a 0:00 con los dos jugadores con las mismas vidas y el mismo %, cuando se acaba el tiempo, entonces los resultados dicen `EMPATE` y no hay ceremonia. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `2492a21`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-08, RF-15<br>Casos de prueba: CP-09 y CP-16; pruebas unitarias: PU-09, PU-10 y PU-27 |

Tabla: HU-09. Ajustar y guardar opciones {#tab:d4b-hu-09}

| Campo | Contenido |
|---|---|
| ID y título | HU-09. Ajustar y guardar opciones |
| Historia | Como jugador, quiero ajustar volumen, pantalla y ayudas y que se guarden, para jugar a mi gusto cada vez. |
| Criterios de aceptación | Escenario 1: Dado `Volumen de musica` en 70, cuando el jugador pulsa flecha izquierda en esa fila de `OPCIONES`, entonces el valor pasa a 65 y la música baja en el acto.<br>Escenario 2: Dado que el jugador cambió un ajuste y salió de `OPCIONES`, cuando cierra y vuelve a abrir el juego, entonces el ajuste conserva su valor; y si `user://settings.cfg` tiene basura binaria, el juego arranca con los valores por defecto. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `157ad58`, 2026-10-07; nombre `2492a21` y calibración `0537b38`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-09, RF-43, RNF-06, RNF-16<br>Casos de prueba: CP-10 y CP-46; pruebas unitarias: PU-11, PU-71 y PU-72 |

Tabla: HU-10. Consultar los controles {#tab:d4b-hu-10}

| Campo | Contenido |
|---|---|
| ID y título | HU-10. Consultar los controles |
| Historia | Como jugador nuevo, quiero consultar los controles, para saber qué hace cada tecla. |
| Criterios de aceptación | Escenario 1: Dado `OPCIONES` abierto, cuando el jugador elige `Controles`, entonces se ve la tabla `CONTROLES` con las columnas `Teclado 1 + raton`, `Teclado 2` y `Mando` y las filas `Mover`, `Apuntar`, `Saltar`, `Atacar`, `Bloquear`, `Lanzar`, `Habilidad` y `Menu`.<br>Escenario 2: Dado la tabla `CONTROLES` abierta, cuando el jugador pulsa `Volver`, Esc o B, entonces vuelve a `OPCIONES`; y cada celda de teclado nombra la tecla que tiene esa acción en el Input Map. |
| Estimación y prioridad | Puntos: 2 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `968cfb1`, 2026-10-08; la sub-fase P3 la hizo leer el Input Map en I4)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-10<br>Casos de prueba: CP-11 y CP-02; pruebas unitarias: PU-12 |

Tabla: HU-11. Ver los créditos {#tab:d4b-hu-11}

| Campo | Contenido |
|---|---|
| ID y título | HU-11. Ver los créditos |
| Historia | Como jugador, quiero ver los créditos con sus licencias, para saber de quién es lo que usa el juego. |
| Criterios de aceptación | Escenario 1: Dado el menú de la sala (`LobbyMenu`) abierto con teclado o con mando, cuando el jugador elige `Creditos`, entonces se ve la pantalla `CREDITOS` con el equipo y su rol, cada dependencia de la build con su licencia (@tab:licencias), la fuente Open Sans y la declaración de los recursos hechos por código y del uso de IA en el desarrollo, y todo cabe en la pantalla.<br>Escenario 2: Dado la pantalla de créditos abierta, cuando el jugador pulsa `Volver`, Enter, Esc o B, entonces vuelve al menú de la sala. |
| Estimación y prioridad | Puntos: 3 (estimada antes de construirla)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (evidencia: `a45d4a9`, 2026-10-24; pull request #3)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-11, RNF-06<br>Casos de prueba: CP-12; pruebas unitarias: PU-96 |

## A.2 Reglas, HUD y movimiento

Tabla: HU-12. Porcentaje y knockback {#tab:d4b-hu-12}

| Campo | Contenido |
|---|---|
| ID y título | HU-12. Porcentaje y knockback |
| Historia | Como jugador, quiero que mi % suba con cada golpe y que con más % salga más lejos, para que la partida tenga tensión. |
| Criterios de aceptación | Escenario 1: Dado una víctima con 0 %, cuando recibe cinco jabs de 5 %, entonces su panel del HUD marca 25,0 %.<br>Escenario 2: Dado el mismo golpe fuerte contra una víctima a 0 % y contra otra a 100 %, cuando conecta, entonces la de 100 % sale lanzada más lejos; y un jab a 0 % solo la sacude (knockback menor de 30, flinch). |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `9472dec`, `b33791e`, 2026-10-07)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-13, RNF-14<br>Casos de prueba: CP-14 y CP-15; pruebas unitarias: PU-14, PU-15 y PU-16 |

Tabla: HU-13. Vidas y reaparición {#tab:d4b-hu-13}

| Campo | Contenido |
|---|---|
| ID y título | HU-13. Vidas y reaparición |
| Historia | Como jugador, quiero tener 3 vidas y reaparecer protegido tras caer, para seguir jugando después de un KO. |
| Criterios de aceptación | Escenario 1: Dado un jugador con 3 vidas, cuando su cadera sale de la zona de muerte, entonces pierde una vida, suena `ko` y reaparece a los 1,5 s con 0 % en el punto de aparición más alejado de los demás.<br>Escenario 2: Dado un jugador que acaba de reaparecer, cuando un rival lo golpea antes de 2 s, entonces su % no cambia y parpadea; y un jugador sin vidas muestra `ELIMINADO` en su panel y no reaparece. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `2492a21`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-14<br>Casos de prueba: CP-16; pruebas unitarias: PU-17 a PU-23 |

Tabla: HU-14. Ganar la ronda {#tab:d4b-hu-14}

| Campo | Contenido |
|---|---|
| ID y título | HU-14. Ganar la ronda |
| Historia | Como jugador, quiero ganar al quedar el último en pie o por tiempo, para tener un objetivo claro. |
| Criterios de aceptación | Escenario 1: Dado una ronda con 3 jugadores, cuando el segundo pierde su última vida, entonces tras 0,7 s con cámara lenta la ronda acaba y el que queda es el `GANADOR`.<br>Escenario 2: Dado el reloj a 0:00 con dos jugadores con 2 vidas, uno con 40 % y otro con 60 %, cuando se acaba el tiempo, entonces gana el de 40 %. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `2492a21`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-15<br>Casos de prueba: CP-16; pruebas unitarias: PU-24, PU-25, PU-26 y PU-27 |

Tabla: HU-15. HUD de la partida {#tab:d4b-hu-15}

| Campo | Contenido |
|---|---|
| ID y título | HU-15. HUD de la partida |
| Historia | Como jugador, quiero ver el % y las vidas de todos en el HUD, para decidir cómo jugar. |
| Criterios de aceptación | Escenario 1: Dado una partida en `PLAYING`, cuando un jugador recibe un golpe, entonces el % de su panel cambia en el acto (con un decimal) y los puntos de vida muestran las que le quedan.<br>Escenario 2: Dado que quedan 10 s de ronda, cuando el reloj avanza, entonces se ve en rojo y parpadeando; y tras usar la habilidad se ve un arco sobre la cabeza del jugador que se cierra mientras se recupera. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `2492a21`; línea de habilidad `deff375`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-16<br>Casos de prueba: CP-17 y CP-24; pruebas unitarias: PU-28 |

Tabla: HU-16. Correr, saltar y bajar {#tab:d4b-hu-16}

| Campo | Contenido |
|---|---|
| ID y título | HU-16. Correr, saltar y bajar |
| Historia | Como jugador, quiero correr, saltar con margen y bajar de las plataformas, para moverme con precisión. |
| Criterios de aceptación | Escenario 1: Dado un jugador que acaba de dejar un borde hace menos de 12 ticks (0,1 s), cuando pulsa saltar, entonces salta como desde el suelo (652 px/s).<br>Escenario 2: Dado un jugador sobre una plataforma atravesable, cuando pulsa abajo y saltar, entonces la atraviesa y cae. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `42e9f7e`, `fd77c27`, 2026-10-07; `762bd95`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-17<br>Casos de prueba: CP-18, CP-19 y CP-20; pruebas unitarias: PU-29 y PU-30 |

Tabla: HU-17. Doble salto {#tab:d4b-hu-17}

| Campo | Contenido |
|---|---|
| ID y título | HU-17. Doble salto |
| Historia | Como jugador, quiero un doble salto, para volver al escenario después de salir lanzado. |
| Criterios de aceptación | Escenario 1: Dado un jugador en el aire que no ha usado su salto aéreo, cuando pulsa saltar (`kb1_jump`, `kb2_jump` o A), entonces vuelve a subir (560 px/s) y suena `air_jump`.<br>Escenario 2: Dado que ya usó el salto aéreo en ese vuelo, cuando pulsa saltar otra vez antes de tocar el suelo, entonces no pasa nada; al aterrizar, el salto aéreo se recarga. |
| Estimación y prioridad | Puntos: 2 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `fd77c27`, 2026-10-07)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-18<br>Casos de prueba: CP-19; pruebas unitarias: PU-31 |

Tabla: HU-18. Golpe fuerte cargado {#tab:d4b-hu-18}

| Campo | Contenido |
|---|---|
| ID y título | HU-18. Golpe fuerte cargado |
| Historia | Como jugador, quiero cargar un golpe fuerte manteniendo el botón, para arriesgar más a cambio de lanzar más lejos. |
| Criterios de aceptación | Escenario 1: Dado un jugador de KB1 sin arma y un rival al alcance, cuando da un toque de clic izquierdo, entonces sale el `Jab` y el rival suma 5 %.<br>Escenario 2: Dado el mismo jugador, cuando mantiene el clic izquierdo 0,3 s (36 ticks) y lo suelta, entonces el brazo brilla mientras carga, sale el `Golpe fuerte` y el rival suma 13 % y sale más lejos que con el jab. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `6424e8c`, 2026-10-07)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-19, RNF-14<br>Casos de prueba: CP-21; pruebas unitarias: PU-32 y PU-33 |

Tabla: HU-19. Escudo {#tab:d4b-hu-19}

| Campo | Contenido |
|---|---|
| ID y título | HU-19. Escudo |
| Historia | Como jugador, quiero bloquear con un escudo, para defenderme y devolver disparos. |
| Criterios de aceptación | Escenario 1: Dado un jugador con el escudo levantado hacia un rival, cuando el rival le da un jab de frente, entonces su % no cambia y el atacante queda 0,5 s (60 ticks) sin poder atacar.<br>Escenario 2: Dado el mismo escudo, cuando el jab llega por la espalda, entonces suma 5 %; y un disparo que llega de frente se devuelve. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `968cfb1`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-20<br>Casos de prueba: CP-22; pruebas unitarias: PU-34 y PU-35 |

Tabla: HU-20. Apuntar con el ratón {#tab:d4b-hu-20}

| Campo | Contenido |
|---|---|
| ID y título | HU-20. Apuntar con el ratón |
| Historia | Como jugador de teclado 1, quiero apuntar con el ratón, para dirigir golpes, escudo y disparos. |
| Criterios de aceptación | Escenario 1: Dado un jugador de KB1 con el cursor del ratón encima de su stickman, cuando ataca, entonces el golpe sale hacia arriba.<br>Escenario 2: Dado un jugador de KB2 (sin ratón) que se movió hacia la izquierda, cuando ataca, entonces el golpe sale hacia la izquierda. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `968cfb1`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-21<br>Casos de prueba: CP-23; pruebas unitarias: PU-36 |

## A.3 Habilidades y ragdoll

Tabla: HU-21. Embestida (rojo) {#tab:d4b-hu-21}

| Campo | Contenido |
|---|---|
| ID y título | HU-21. Embestida (rojo) |
| Historia | Como jugador rojo, quiero embestir hacia delante, para alcanzar al rival y empujarlo. |
| Criterios de aceptación | Escenario 1: Dado el jugador rojo en `PLAYING`, con la habilidad lista y un rival delante, cuando pulsa la acción de habilidad (`kb1_ability` = Q, `kb2_ability` = N o Y en el mando), entonces su stickman avanza en horizontal a 1250 px/s durante 24 ticks hacia el lado al que apunta y el rival suma 10,0 %.<br>Escenario 2: Dado que el jugador rojo acaba de usar la Embestida, cuando la pulsa otra vez antes de 5 s (600 ticks), entonces no ocurre nada y el arco sobre su cabeza sigue cerrándose. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `7db44a8`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-22, RNF-14<br>Casos de prueba: CP-24; pruebas unitarias: PU-37 y PU-38 |

Tabla: HU-22. Blink (amarillo) {#tab:d4b-hu-22}

| Campo | Contenido |
|---|---|
| ID y título | HU-22. Blink (amarillo) |
| Historia | Como jugador amarillo, quiero teletransportarme, para esquivar y recolocarme. |
| Criterios de aceptación | Escenario 1: Dado el jugador amarillo apuntando a una pared a menos de 200 px, cuando usa la habilidad, entonces aparece justo antes de la pared, nunca dentro.<br>Escenario 2: Dado que el jugador amarillo acaba de usar el Blink, cuando lo pulsa otra vez antes de 6 s (720 ticks), entonces no se teletransporta. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `bbd11d5`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-23, RNF-14<br>Casos de prueba: CP-25; pruebas unitarias: PU-39 y PU-38 |

Tabla: HU-23. Pisotón (verde) {#tab:d4b-hu-23}

| Campo | Contenido |
|---|---|
| ID y título | HU-23. Pisotón (verde) |
| Historia | Como jugador verde, quiero un pisotón desde el aire, para golpear a quien está debajo. |
| Criterios de aceptación | Escenario 1: Dado el jugador verde de pie en el suelo, cuando usa la habilidad, entonces no ocurre nada.<br>Escenario 2: Dado el jugador verde en el aire, con más de 76 px de suelo bajo la cadera y un rival cerca del punto de caída, cuando usa la habilidad, entonces cae en picado (1500 px/s) y la onda al aterrizar (radio 150 px) suma 8 % al rival. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `1113c47`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-24, RNF-14<br>Casos de prueba: CP-26; pruebas unitarias: PU-40 y PU-38 |

Tabla: HU-24. Onda de choque (azul) {#tab:d4b-hu-24}

| Campo | Contenido |
|---|---|
| ID y título | HU-24. Onda de choque (azul) |
| Historia | Como jugador azul, quiero una onda de choque, para alejar a los rivales. |
| Criterios de aceptación | Escenario 1: Dado el jugador azul con un rival dentro del cono de 170 px y 35° hacia donde apunta, cuando usa la habilidad, entonces el rival suma 5,0 % y sale despedido.<br>Escenario 2: Dado un rival detrás del jugador azul, cuando este usa la habilidad, entonces ese rival no recibe nada. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `034c83c`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-25, RNF-14<br>Casos de prueba: CP-27; pruebas unitarias: PU-41 y PU-38 |

Tabla: HU-25. Ragdoll físico {#tab:d4b-hu-25}

| Campo | Contenido |
|---|---|
| ID y título | HU-25. Ragdoll físico |
| Historia | Como jugador, quiero que mi stickman se mueva y caiga como un muñeco físico, para que cada golpe se vea distinto. |
| Criterios de aceptación | Escenario 1: Dado un stickman recién creado, cuando se mira su árbol de nodos, entonces tiene 11 cuerpos `Segment` (`RigidBody2D`) y 10 `PinJoint2D`, y ningún `CharacterBody2D` (ADR-010).<br>Escenario 2: Dado un stickman lanzado a 2600 px/s contra una pared, cuando choca, entonces ninguna articulación se separa más de 6 px. |
| Estimación y prioridad | Puntos: 13 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `ec953b5`, `1834c5c`, `4b064fa`, `1ff3203`, 2026-10-07; `40118ca`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-26<br>Casos de prueba: CP-28; pruebas unitarias: PU-42 |

## A.4 Armas

Tabla: HU-26. Armas que caen {#tab:d4b-hu-26}

| Campo | Contenido |
|---|---|
| ID y título | HU-26. Armas que caen |
| Historia | Como jugador, quiero que caigan armas que pueda recoger y lanzar, para cambiar el ritmo de la pelea. |
| Criterios de aceptación | Escenario 1: Dado una ronda en `PLAYING`, cuando pasan 8 s desde el inicio, entonces cae un arma; el primero que la toca sin llevar otra la lleva y suena `weapon_pick`; si dos la tocan a la vez, solo el primero la lleva.<br>Escenario 2: Dado un jugador con un arma, cuando pulsa lanzar (F en KB1) apuntando a un rival y el arma le da, entonces el rival suma 9 % (14 % si es la `Espada`). |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I2 (evidencia: `b532b2b`, 2026-10-13)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-27<br>Casos de prueba: CP-29; pruebas unitarias: PU-43, PU-44 y PU-45 |

Tabla: HU-27. Armas de fuego {#tab:d4b-hu-27}

| Campo | Contenido |
|---|---|
| ID y título | HU-27. Armas de fuego |
| Historia | Como jugador, quiero armas de fuego distintas, para elegir cómo atacar de lejos. |
| Criterios de aceptación | Escenario 1: Dado un jugador con la `Pistola`, cuando dispara a un rival, entonces cada bala suma 6 %, no salen dos disparos en menos de 0,25 s y el cargador tiene 15 balas.<br>Escenario 2: Dado la `Pistola` sin balas, cuando el jugador pulsa atacar, entonces suena `pistol_click`, no sale ninguna bala y solo se puede lanzar. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `b532b2b`, 2026-10-13; `153131a`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-28<br>Casos de prueba: CP-30; pruebas unitarias: PU-46 |

Tabla: HU-28. Espada y lanza {#tab:d4b-hu-28}

| Campo | Contenido |
|---|---|
| ID y título | HU-28. Espada y lanza |
| Historia | Como jugador, quiero espada y lanza, para pelear cuerpo a cuerpo con más alcance. |
| Criterios de aceptación | Escenario 1: Dado un jugador con la `Lanza` y un rival a 125 px, cuando ataca, entonces el rival recibe el `Lanzazo` y suma 8 %.<br>Escenario 2: Dado un jugador con la `Espada` y un rival a 125 px, cuando ataca, entonces no le da (alcance 90 px); con el rival a menos de 90 px, el `Espadazo` le suma 12 %. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `b532b2b`, 2026-10-13; `8a6f5a0`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-29<br>Casos de prueba: CP-31; pruebas unitarias: PU-47 |

Tabla: HU-29. Lanzadores {#tab:d4b-hu-29}

| Campo | Contenido |
|---|---|
| ID y título | HU-29. Lanzadores |
| Historia | Como jugador, quiero lanzacohetes, granadas y propulsor, para golpear por área. |
| Criterios de aceptación | Escenario 1: Dado un jugador con el `Lanzagranadas`, cuando dispara, entonces la granada rebota y explota a los 180 ticks (± 2) y daña más a quien está más cerca del centro.<br>Escenario 2: Dado un jugador con el `Lanzacohetes`, cuando el cohete toca algo, entonces explota en el acto (radio 170 px) y empuja también al que disparó si está dentro del radio. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `4390012`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-30<br>Casos de prueba: CP-32; pruebas unitarias: PU-48 |

Tabla: HU-30. Director de armas {#tab:d4b-hu-30}

| Campo | Contenido |
|---|---|
| ID y título | HU-30. Director de armas |
| Historia | Como anfitrión, quiero elegir con qué criterio decide el juego qué arma cae, para ver la teoría de decisiones en la partida. |
| Criterios de aceptación | Escenario 1: Dado el anfitrión con `Director de armas (anfitrion)` en `Wald`, cuando cae un arma, entonces la página 5 del panel F2 muestra la decisión, que es la misma que la del ejemplo resuelto a mano para ese modo.<br>Escenario 2: Dado que el anfitrión cambió el modo y salió de `OPCIONES`, cuando vuelve a abrir el juego, entonces el modo sigue guardado en `settings.cfg` (`weapon_director`); con un archivo nuevo el modo es `Bayes` (1). |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `92837cc`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-31, RF-09<br>Casos de prueba: CP-33 y CP-10; pruebas unitarias: PU-49 y PU-50 |

## A.5 Niveles, trampas y guardianes

Tabla: HU-31. Mapas y rotación {#tab:d4b-hu-31}

| Campo | Contenido |
|---|---|
| ID y título | HU-31. Mapas y rotación |
| Historia | Como jugador, quiero muchos mapas por temas y una rotación, para no jugar siempre en el mismo. |
| Criterios de aceptación | Escenario 1: Dado el catálogo de 55 mapas y las 5 escenas del tema `Clasico`, cuando se cargan uno a uno, entonces todos pasan `Level.validate()` y la auditoría de niveles, y cada uno carga en 50 ms o menos.<br>Escenario 2: Dado la caja `NIVEL` en `Aleatorio`, cuando se juegan dos partidas seguidas, entonces la segunda no repite el nivel de la primera. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I2 (evidencia: `050c4b6`, `cfada0c`, `ad8379b`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-32, RNF-03<br>Casos de prueba: CP-34 y CP-03; pruebas unitarias: PU-51 y PU-05 |

Tabla: HU-32. Trampas {#tab:d4b-hu-32}

| Campo | Contenido |
|---|---|
| ID y título | HU-32. Trampas |
| Historia | Como jugador, quiero trampas en los niveles, para tener obstáculos que evitar. |
| Criterios de aceptación | Escenario 1: Dado el nivel 4 (`El puente`), cuando un jugador toca los pinchos, entonces suma exactamente 35,0 % y sale lanzado, sin perder la vida por el toque.<br>Escenario 2: Dado que un jugador acaba de tocar los pinchos, cuando los vuelve a tocar antes de 0,5 s, entonces no recibe daño otra vez. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I2 (evidencia: `63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900`, 2026-10-13)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-33<br>Casos de prueba: CP-35; pruebas unitarias: PU-52, PU-53 y PU-54 |

Tabla: HU-33. Mecánicas de mapa {#tab:d4b-hu-33}

| Campo | Contenido |
|---|---|
| ID y título | HU-33. Mecánicas de mapa |
| Historia | Como jugador, quiero plataformas que se mueven y otras mecánicas, para que cada mapa se juegue distinto. |
| Criterios de aceptación | Escenario 1: Dado el mapa `Paso en falso`, cuando un jugador está sobre una plataforma fantasma, entonces la plataforma parpadea antes de desaparecer y el jugador cae.<br>Escenario 2: Dado unas paredes que aplastan (`MechCrusher`), cuando se van a cerrar, entonces avisan antes con los dientes en rojo, temblando, y el hueco marcado en rojo; quien queda entre ellas cuando se cierran pierde una vida. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `291d785`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-34<br>Casos de prueba: CP-36; pruebas unitarias: PU-55, PU-56 y PU-57 |

Tabla: HU-34. Nivel de prueba de física {#tab:d4b-hu-34}

| Campo | Contenido |
|---|---|
| ID y título | HU-34. Nivel de prueba de física |
| Historia | Como desarrollador, quiero cajas, barriles, hielo y cadenas en un nivel de prueba, para probar la física antes de ponerlas en los mapas. |
| Criterios de aceptación | Escenario 1: Dado el juego arrancado con `play.cmd --quick --level=201`, cuando un barril encendido llega a su hora, entonces explota y enciende al barril cercano.<br>Escenario 2: Dado una partida normal, cuando la rotación elige el nivel, entonces nunca salen los niveles de prueba 0, 200 y 201; `--level=200` carga `Mecanicas (prueba)`. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I2 (evidencia: `5b69fdd`, `057ca91`, `19b0aa4`, 2026-10-15; `9e07bd7`, 2026-10-16)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-35<br>Casos de prueba: CP-37; pruebas unitarias: PU-58 |

Tabla: HU-35. Guardianes del trono {#tab:d4b-hu-35}

| Campo | Contenido |
|---|---|
| ID y título | HU-35. Guardianes del trono |
| Historia | Como jugador, quiero enfrentarme a guardianes con un patrón que se aprende, para tener un enemigo además de los rivales. |
| Criterios de aceptación | Escenario 1: Dado una ronda en el mapa 160 (`La puerta del castillo`), cuando el Portero va a golpear, entonces levanta los brazos 800 ms antes; sus ondas suman 30 % a quien está de pie donde pasan, y saltando se esquivan.<br>Escenario 2: Dado el Portero con aguante 60, cuando recibe cinco golpes fuertes (13), entonces el aguante baja 60, 47, 34, 21, 8 y 0, queda mareado 3 s y mareado no daña; diez jabs no le quitan nada. |
| Estimación y prioridad | Puntos: 13 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I3 (evidencia: `14cd0b8`, `4043c66`, `900bc8a`, 2026-10-20)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-36<br>Casos de prueba: CP-38; pruebas unitarias: PU-59, PU-60 y PU-61 |

## A.6 Audio y narrativa

Tabla: HU-36. Música {#tab:d4b-hu-36}

| Campo | Contenido |
|---|---|
| ID y título | HU-36. Música |
| Historia | Como jugador, quiero música en la sala y en la ronda, para que el juego tenga ambiente. |
| Criterios de aceptación | Escenario 1: Dado el juego en la sala, cuando suena la música, entonces es la pista `lobby`.<br>Escenario 2: Dado que acaba la cuenta atrás y empieza `PLAYING`, cuando cambia la fase, entonces suena la pista `play` con un fundido de entrada de 1,5 s; en `LOADING`, `COUNTDOWN` y `ROUND_END` no hay música. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I2 (evidencia: `25d1760`, 2026-10-12)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-37<br>Casos de prueba: CP-40; pruebas unitarias: PU-62 |

Tabla: HU-37. Sonido de cada acción {#tab:d4b-hu-37}

| Campo | Contenido |
|---|---|
| ID y título | HU-37. Sonido de cada acción |
| Historia | Como jugador, quiero un sonido para cada acción, para saber qué pasó sin mirar. |
| Criterios de aceptación | Escenario 1: Dado una partida, cuando un jugador salta, recoge un arma y pierde una vida, entonces suenan `jump`, `weapon_pick` y `ko`.<br>Escenario 2: Dado cualquier trampa salvo las paredes que aplastan, cuando daña a un jugador, entonces suena su efecto `trap_*`. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I2 (evidencia: `157ad58`, 2026-10-07; `6b2968b`, `0103447`, `a40be12`, 2026-10-14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-38<br>Casos de prueba: CP-41; pruebas unitarias: PU-63 y PU-64 |

Tabla: HU-38. Introducción muda {#tab:d4b-hu-38}

| Campo | Contenido |
|---|---|
| ID y título | HU-38. Introducción muda |
| Historia | Como jugador nuevo, quiero una introducción que muestre por qué se pelea, para entender la historia sin texto. |
| Criterios de aceptación | Escenario 1: Dado un PC donde el juego nunca se abrió (`progress/intro_seen = 0`), cuando se abre el juego, entonces sale la introducción muda (16 s) que termina con `SUPER STICK BRAWL`, y mientras dura los jugadores no reciben entrada.<br>Escenario 2: Dado la introducción en pantalla, cuando el jugador pulsa una tecla, entonces se cierra; al abrir otra vez el juego ya no sale (`intro_seen = 1`). |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I3 (evidencia: `b9f5cc8`, 2026-10-19; rehecha en `7000834`, 2026-10-21)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-39<br>Casos de prueba: CP-42; pruebas unitarias: PU-65 y PU-66 |

Tabla: HU-39. Ceremonia de la corona {#tab:d4b-hu-39}

| Campo | Contenido |
|---|---|
| ID y título | HU-39. Ceremonia de la corona |
| Historia | Como ganador, quiero una ceremonia con la corona, para cerrar la partida. |
| Criterios de aceptación | Escenario 1: Dado una partida con ganador, cuando llega `MATCH_END`, entonces en `ResultsOverlay` el ganador se pone la corona y lo celebra mientras los demás quedan tirados (2,4 s), y después la lleva en la partida siguiente y en la sala.<br>Escenario 2: Dado que la partida terminó en `EMPATE`, cuando empieza la partida siguiente, entonces no hubo ceremonia y nadie lleva la corona. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I3 (evidencia: `e3d1605`, 2026-10-19)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-40<br>Casos de prueba: CP-43 y CP-09; pruebas unitarias: PU-67 y PU-68 |

Tabla: HU-40. Viaje de la corona {#tab:d4b-hu-40}

| Campo | Contenido |
|---|---|
| ID y título | HU-40. Viaje de la corona |
| Historia | Como jugador, quiero ver el viaje de la corona en la sala y en los fondos, para seguir la historia mientras juego. |
| Criterios de aceptación | Escenario 1: Dado la sala local, cuando el jugador mira la pared del fondo, entonces se ve el mural en bucle `CrownLoop` (9 s, mudo).<br>Escenario 2: Dado un mapa del tema `Lava`, cuando empieza la ronda, entonces al fondo se ve el dibujo tenue de la corona derretida (`ThemeStory`). |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I3 (evidencia: `b9f5cc8`, `eb3d160`, 2026-10-19)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-41<br>Casos de prueba: CP-44 y CP-42; pruebas unitarias: PU-69 |

Tabla: HU-41. Final oculto {#tab:d4b-hu-41}

| Campo | Contenido |
|---|---|
| ID y título | HU-41. Final oculto |
| Historia | Como jugador veterano, quiero un final oculto tras muchas victorias, para tener una recompensa. |
| Criterios de aceptación | Escenario 1: Dado `wins = 9` en `settings.cfg`, cuando un jugador de este PC gana una partida y después se vuelve a la sala con `Salir al lobby`, entonces se muestra el final `EndingOverlay` (15 s, mudo) y se guarda `ending_seen`.<br>Escenario 2: Dado el final ya visto, cuando un jugador golpea la corona sin rótulo de la sala local, entonces el final se repite; un empate o una partida cerrada a mano no cuentan como victoria. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I3 (evidencia: `352e5cf`, 2026-10-19)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-42<br>Casos de prueba: CP-45; pruebas unitarias: PU-70 y PU-66 |

## A.7 Red y dispositivos de entrada

Tabla: HU-42. Red local e IP {#tab:d4b-hu-42}

| Campo | Contenido |
|---|---|
| ID y título | HU-42. Red local e IP |
| Historia | Como jugador, quiero crear o buscar una partida en mi red local o unirme por IP, para jugar con amigos en otros PCs. |
| Criterios de aceptación | Escenario 1: Dado dos PCs en la misma red local con la misma versión del juego, cuando el jugador del PC A se queda quieto en la caja `CREAR PARTIDA` y el del PC B en `BUSCAR PARTIDA`, entonces antes de 4 s la caja de B dice `PARTIDA ENCONTRADA`, B entra en la sala de A y juegan la misma partida.<br>Escenario 2: Dado un PC sin ninguna partida abierta en su red, cuando su jugador se mete en `BUSCAR PARTIDA`, entonces a los 4 s la caja dice `NO SE ENCONTRO NINGUNA PARTIDA` y la sala propone `PRUEBA CON UNIRSE POR IP`. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I3 (evidencia: `20919de`, 2026-10-08; correcciones `c09ad33`, 2026-10-17, y `4ee6ef5`, 2026-10-18)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-44, RNF-12, RNF-13<br>Casos de prueba: CP-47, CP-48 y CP-60; pruebas unitarias: PU-73 y PU-74 |

Tabla: HU-43. Internet con código {#tab:d4b-hu-43}

| Campo | Contenido |
|---|---|
| ID y título | HU-43. Internet con código |
| Historia | Como jugador, quiero jugar por internet con un código de sala, para jugar con amigos fuera de mi red. |
| Criterios de aceptación | Escenario 1: Dado una build con EOS y sus credenciales, cuando el jugador del PC A golpea la caja `INTERNET` y pulsa `Crear partida`, entonces su sala muestra `CODIGO:` seguido de 6 letras y números; un amigo en otra red que escribe ese código y pulsa `Unirse` entra en la sala de A.<br>Escenario 2: Dado una build sin la extensión EOS, cuando el jugador golpea la caja `INTERNET`, entonces la caja dice `SIN EOS` y `EN ESTA BUILD` y no se abre nada. |
| Estimación y prioridad | Puntos: 13 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I3 (evidencia: `fcc4f63`, `050a679`, 2026-10-18; `30a1ed5`, `a4be7e9`, 2026-10-19)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-45, RNF-15<br>Casos de prueba: ninguno en el gate (la sala de EOS necesita internet y credenciales; antecedente: prueba de Erick entre dos redes, commit `a4be7e9`); pruebas unitarias: PU-75 y PU-76 |

Tabla: HU-44. Aviso al cortarse la red {#tab:d4b-hu-44}

| Campo | Contenido |
|---|---|
| ID y título | HU-44. Aviso al cortarse la red |
| Historia | Como jugador en red, quiero volver a mi sala con un aviso si se corta la partida, para saber qué pasó. |
| Criterios de aceptación | Escenario 1: Dado un cliente en la sala o en la partida de un anfitrión, cuando el anfitrión cierra el juego, entonces el cliente vuelve a su sala local con `EL ANFITRION CERRO LA PARTIDA` y `HAS VUELTO A TU SALA`.<br>Escenario 2: Dado un cliente con otra versión del protocolo, cuando intenta unirse, entonces no entra y vuelve a su sala con `EL ANFITRION USA OTRA VERSION`. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I1 (evidencia: `89f4652`, 2026-10-07; motivos en la sala `20919de`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-46, RNF-11, RNF-13<br>Casos de prueba: CP-50; pruebas unitarias: PU-77, PU-78 y PU-79 |

Tabla: HU-45. Varios teclados y mandos {#tab:d4b-hu-45}

| Campo | Contenido |
|---|---|
| ID y título | HU-45. Varios teclados y mandos |
| Historia | Como jugador, quiero jugar con dos teclados y mandos en el mismo PC, para jugar hasta cuatro en local. |
| Criterios de aceptación | Escenario 1: Dado KB1 y KB2 en el mismo teclado, cuando los dos jugadores se mueven a la vez (A y D frente a las flechas), entonces cada stickman sigue solo a sus teclas.<br>Escenario 2: Dado un mando con jugador en la sala, cuando se desconecta, entonces solo sale su jugador; y un mando con desvío en reposo no mueve a su jugador después de `Calibrar mando`. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I1 (evidencia: `5ca950d`, `cfb408f`, 2026-10-07; `0537b38`, 2026-10-08)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-47<br>Casos de prueba: CP-51; pruebas unitarias: PU-82, PU-83 y PU-91 |

Tabla: HU-46. Teclas en el Input Map {#tab:d4b-hu-46}

| Campo | Contenido |
|---|---|
| ID y título | HU-46. Teclas en el Input Map |
| Historia | Como mantenedor del juego, quiero que las teclas estén en el Input Map, para verlas y cambiarlas desde Project Settings. |
| Criterios de aceptación | Escenario 1: Dado el proyecto abierto en el editor de Godot, cuando se mira Project Settings > Input Map, entonces están las 18 acciones `kb1_*` y `kb2_*` con sus teclas (KB1: A, D, W, S, W o Espacio, clic izquierdo, clic derecho, Q, F; KB2: flechas, flecha arriba o Ctrl, C, V, N, B).<br>Escenario 2: Dado que se cambia en el Input Map la tecla de `kb1_ability`, cuando se abre el juego, entonces el jugador de KB1 usa la habilidad con la tecla nueva y `CONTROLES` la nombra; KB1 y KB2 no comparten ninguna tecla. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (evidencia: `0115940`, 2026-10-23; pull request #1)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-47, RF-10<br>Casos de prueba: CP-52; pruebas unitarias: PU-80 y PU-81 |

## A.8 Análisis, ayudas, cámara y arranque

Tabla: HU-47. Panel de análisis F2 {#tab:d4b-hu-47}

| Campo | Contenido |
|---|---|
| ID y título | HU-47. Panel de análisis F2 |
| Historia | Como estudiante de Teoría de Decisiones, quiero ver en el panel F2 el análisis de la partida, para relacionar el juego con la teoría. |
| Criterios de aceptación | Escenario 1: Dado cualquier pantalla del juego, cuando el jugador pulsa F2 cinco veces, entonces recorre las 5 páginas del panel de análisis; la sexta pulsación lo cierra y la partida no se detiene.<br>Escenario 2: Dado una partida con ganador y al menos un KO, cuando se ven los resultados, entonces bajo el nombre del ganador sale la línea con la probabilidad de victoria estimada antes del último KO. |
| Estimación y prioridad | Puntos: 13 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `c1790af` … `63b1358`, 2026-10-13)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-48<br>Casos de prueba: CP-53; pruebas unitarias: PU-84 y PU-90 |

Tabla: HU-48. Ayuda y datos de red {#tab:d4b-hu-48}

| Campo | Contenido |
|---|---|
| ID y título | HU-48. Ayuda y datos de red |
| Historia | Como jugador, quiero ver la ayuda de controles y los datos de red en pantalla, para orientarme y entender la conexión. |
| Criterios de aceptación | Escenario 1: Dado `Ayuda en pantalla` en `Si`, cuando empieza la partida, entonces arriba a la izquierda se ve el texto de controles.<br>Escenario 2: Dado una partida local en el juego exportado, cuando el jugador pulsa F3, entonces se ven los datos de red con `local (sin red)`; y la tecla K no hace nada. |
| Estimación y prioridad | Puntos: 2 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I3 (evidencia: `c7e9515`, `6ae891c`, 2026-10-07; teclas de prueba fuera del exportado `cc0e5b3`, 2026-10-20)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-49<br>Casos de prueba: CP-54; pruebas unitarias: ninguna (lo cubren los escenarios `sc_boot_local` y `sc_ui_style`) |

Tabla: HU-49. Cámara y respuesta a golpes {#tab:d4b-hu-49}

| Campo | Contenido |
|---|---|
| ID y título | HU-49. Cámara y respuesta a golpes |
| Historia | Como jugador, quiero que la cámara siga a todos y que los golpes se sientan, para entender la pelea. |
| Criterios de aceptación | Escenario 1: Dado 4 jugadores en las cuatro esquinas del nivel, cuando la cámara de grupo los encuadra, entonces los 4 quedan a la vista con margen.<br>Escenario 2: Dado una ronda con dos jugadores, cuando ocurre el KO que decide la partida, entonces se activa la cámara lenta (escala mínima 0,3); los KO anteriores no la activan. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I2 (evidencia: `3b53864`, 2026-10-07; `d88b2ea`, 2026-10-08; `f9057a5`, 2026-10-12)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-50<br>Casos de prueba: CP-55; pruebas unitarias: PU-85, PU-86 y PU-87 |

Tabla: HU-50. Arranque por argumentos {#tab:d4b-hu-50}

| Campo | Contenido |
|---|---|
| ID y título | HU-50. Arranque por argumentos |
| Historia | Como jugador o probador, quiero arrancar con argumentos (`--quick`, `--host`, `--join`, `--level`), para ir directo a una partida. |
| Criterios de aceptación | Escenario 1: Dado el juego cerrado, cuando se lanza `play.cmd --quick=2 --level=160`, entonces entra directo en una partida en el mapa 160.<br>Escenario 2: Dado el juego cerrado, cuando se lanza `play.cmd --classic-menu`, entonces se ve `MainMenu` con `Jugar en este PC`, `Crear partida`, `Unirse por IP`, `Opciones` y `Salir`. |
| Estimación y prioridad | Puntos: 2 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I1 (evidencia: `89f4652`, 2026-10-07)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-12<br>Casos de prueba: CP-13; pruebas unitarias: PU-13 |

## A.9 Iteración I4: cuerpo, combate, trampas, guardianes y partidas encadenadas

Tabla: HU-51. Golpes en todo el cuerpo {#tab:d4b-hu-51}

| Campo | Contenido |
|---|---|
| ID y título | HU-51. Golpes en todo el cuerpo |
| Historia | Como jugador, quiero que mis golpes y balas den en brazos y piernas y alcancen a un rival tumbado, para que acertar dependa de dónde está el cuerpo. |
| Criterios de aceptación | Escenario 1: Dado un rival tumbado en el suelo delante del jugador, cuando el jugador lanza un golpe horizontal, entonces el golpe lo alcanza y le suma su daño.<br>Escenario 2: Dado un rival de pie, cuando una bala le pasa a la altura de la espinilla o del antebrazo estirado, entonces le da; y apuntando hacia arriba la cápsula baja del golpe no se usa. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `892d3e0`, 2026-10-24; pull request #4)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-51<br>Casos de prueba: CP-63; pruebas unitarias: PU-97 y PU-98 |

Tabla: HU-52. Aviso de arma sin balas {#tab:d4b-hu-52}

| Campo | Contenido |
|---|---|
| ID y título | HU-52. Aviso de arma sin balas |
| Historia | Como jugador, quiero ver cuándo mi arma se queda sin balas y qué tecla la lanza, para no seguir disparando en vacío. |
| Criterios de aceptación | Escenario 1: Dado un jugador de KB1 con la `Pistola`, cuando dispara su última bala, entonces en ese mismo tick sale sobre su cabeza `SIN BALAS` y debajo `F: lanzar`, y el contador del HUD es un 0 rojo más grande.<br>Escenario 2: Dado el aviso a la vista, cuando el jugador vuelve a disparar, entonces el aviso late; cuando lanza el arma, desaparece; con la `Pistola dorada` o la `Espada` nunca sale. |
| Estimación y prioridad | Puntos: 2 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `c25eac7`, 2026-10-24; pull request #5)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-52<br>Casos de prueba: CP-64; pruebas unitarias: PU-99 |

Tabla: HU-53. Golpe con todo el cuerpo {#tab:d4b-hu-53}

| Campo | Contenido |
|---|---|
| ID y título | HU-53. Golpe con todo el cuerpo |
| Historia | Como jugador, quiero que mi stickman se lance con todo el cuerpo en cada golpe y quede quieto de pie, para que se mueva como el juego de referencia. |
| Criterios de aceptación | Escenario 1: Dado un jugador de pie, cuando lanza un `Jab`, entonces su pecho pasa de 55° de inclinación hacia el blanco en 16 ticks o menos, las piernas se abren en zancada y después vuelve derecho.<br>Escenario 2: Dado un jugador quieto de pie, cuando no se pulsa nada, entonces se queda recto y quieto, sin balancearse; y una víctima golpeada fuerte por un jugador gira entera y queda 0,5 s como peso muerto. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `bf2c90b`, 2026-10-24, pull request #6; `cbe9634`, 2026-10-25, pull request #10)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-53<br>Casos de prueba: CP-65; pruebas unitarias: PU-100 |

Tabla: HU-54. Correr como el original {#tab:d4b-hu-54}

| Campo | Contenido |
|---|---|
| ID y título | HU-54. Correr como el original |
| Historia | Como jugador, quiero correr inclinado, con zancadas largas y levantando polvo, para que la carrera se parezca a la del juego de referencia. |
| Criterios de aceptación | Escenario 1: Dado un jugador que corre a toda velocidad por el suelo, cuando se mira su cuerpo, entonces el pecho va inclinado hacia delante y sale una bocanada de polvo hacia atrás de forma regular.<br>Escenario 2: Dado un jugador quieto o en el aire, cuando se mira el suelo, entonces no sale polvo de carrera; y al pararse vuelve a estar derecho. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `14c5885`, 2026-10-25; pull request #11)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-53<br>Casos de prueba: CP-65; pruebas unitarias: PU-101 |

Tabla: HU-55. Media luna y manchas {#tab:d4b-hu-55}

| Campo | Contenido |
|---|---|
| ID y título | HU-55. Media luna y manchas |
| Historia | Como jugador, quiero ver el recorrido de cada golpe y manchas del color del golpeado, para notar cada impacto. |
| Criterios de aceptación | Escenario 1: Dado un jugador que lanza un golpe, cuando el golpe sale, entonces se dibuja una media luna blanca alrededor del hombro que acaba en el puño y 0,1 s después de acabar ya no se ve.<br>Escenario 2: Dado un golpe fuerte que conecta, cuando se mira la víctima, entonces salen dos ráfagas de manchas de su color que caen. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I4 (evidencia: `9aa367b`, 2026-10-24; pull request #7)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-54<br>Casos de prueba: CP-66; pruebas unitarias: PU-102 |

Tabla: HU-56. Trampas que castigan {#tab:d4b-hu-56}

| Campo | Contenido |
|---|---|
| ID y título | HU-56. Trampas que castigan |
| Historia | Como jugador, quiero que la lava, los láseres y las paredes maten y que el resto castigue fuerte, para que las trampas den miedo de verdad. |
| Criterios de aceptación | Escenario 1: Dado un jugador con 0 % en el nivel 5, cuando toca la lava, entonces pierde una vida aunque tenga el escudo levantado, y el KO se acredita a quien lo empujó hace poco.<br>Escenario 2: Dado un jugador en el nivel 4, cuando toca los pinchos, entonces suma exactamente 35,0 % y sale lanzado. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Must |
| Iteración y estado | Iteración: I4 (evidencia: `887e005`, 2026-10-24; pull request #8)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-33, RF-34<br>Casos de prueba: CP-35 y CP-36; pruebas unitarias: PU-103 y PU-104 |

Tabla: HU-57. Guardianes con fases {#tab:d4b-hu-57}

| Campo | Contenido |
|---|---|
| ID y título | HU-57. Guardianes con fases |
| Historia | Como jugador, quiero que los guardianes se vuelvan más rápidos y peligrosos según avanza la ronda, para que la pelea apriete con el tiempo. |
| Criterios de aceptación | Escenario 1: Dado una ronda en el mapa 160, cuando el reloj llega a 40 s, entonces el Portero destella, ruge, sus ojos y su aura se vuelven naranjas y su patrón pasa a repetirse cada 3400 ms.<br>Escenario 2: Dado el Portero avisando un golpe, cuando se mira el suelo, entonces lo que van a recorrer sus ondas está marcado en rojo; y su onda deja a un jugador con 0 % en un 30 % sin sacarlo del nivel. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `203c407`, 2026-10-25; pull request #9)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-55, RF-36<br>Casos de prueba: CP-67; pruebas unitarias: PU-105 |

Tabla: HU-58. Ataque nuevo de los guardianes {#tab:d4b-hu-58}

| Campo | Contenido |
|---|---|
| ID y título | HU-58. Ataque nuevo de los guardianes |
| Historia | Como jugador, quiero que cada guardián tenga un ataque nuevo avisado que mate en la última fase, para tener que leer sus avisos. |
| Criterios de aceptación | Escenario 1: Dado el Portero en la fase 2, cuando le toca una vuelta impar, entonces marca en rojo tres sitios del suelo 900 ms antes y caen tres rocas que castigan como sus ondas.<br>Escenario 2: Dado el Portero en la fase 3 (desde los 80,8 s), cuando una roca toca a un jugador, entonces el jugador pierde la vida, aunque tenga el escudo levantado; sus ondas siguen sin matar. |
| Estimación y prioridad | Puntos: 8 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `1cfdede`, 2026-10-25; pull request #12)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-55<br>Casos de prueba: CP-67; pruebas unitarias: PU-106 |

Tabla: HU-59. Agacharse {#tab:d4b-hu-59}

| Campo | Contenido |
|---|---|
| ID y título | HU-59. Agacharse |
| Historia | Como jugador, quiero agacharme manteniendo abajo, para esquivar los ataques altos. |
| Criterios de aceptación | Escenario 1: Dado un jugador de KB1 de pie y quieto, cuando mantiene S 15 ticks, entonces se agacha con la cadera 32 px más baja y la espada alta de la Armadura le pasa por encima.<br>Escenario 2: Dado un jugador sobre una plataforma atravesable, cuando pulsa abajo y saltar, entonces la atraviesa sin agacharse; y una pulsación corta de abajo no lo agacha. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `2067f0a`, 2026-10-26; pull request #13)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-56<br>Casos de prueba: CP-68; pruebas unitarias: PU-107 |

Tabla: HU-60. Partidas encadenadas {#tab:d4b-hu-60}

| Campo | Contenido |
|---|---|
| ID y título | HU-60. Partidas encadenadas |
| Historia | Como jugador, quiero que al acabar una partida empiece la siguiente en otro nivel sin volver a la sala, para jugar varias seguidas. |
| Criterios de aceptación | Escenario 1: Dado una partida local de 2 jugadores que acaba con `GANADOR`, cuando pasan 3 s de resultados, entonces empieza otra partida en otro nivel, con los mismos jugadores y la corona sobre el ganador, sin pasar por la sala.<br>Escenario 2: Dado una partida en curso, cuando un jugador elige `Salir al lobby` y `Si, salir`, entonces todos vuelven a la sala aunque las partidas se encadenen. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I4 (evidencia: `4dc40ea`, 2026-10-26; pull request #14)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-57, RF-08<br>Casos de prueba: CP-69; pruebas unitarias: PU-108 |

## A.10 Iteración I5: arte definitivo (versión 2.0.0)

Tabla: HU-61. Arte de cada tema {#tab:d4b-hu-61}

| Campo | Contenido |
|---|---|
| ID y título | HU-61. Arte de cada tema |
| Historia | Como jugador, quiero que cada tema tenga sus plataformas y su paisaje de fondo, para reconocer dónde estoy y que el juego se vea terminado. |
| Criterios de aceptación | Escenario 1: Dado el mapa 10 del Bosque, cuando empieza la partida, entonces las plataformas son tablones de madera con musgo y detrás hay tres capas de árboles que se desplazan al contrario que la cámara.<br>Escenario 2: Dado cualquier mapa de un tema con arte, cuando se colocan los 4 jugadores, entonces el contraste entre el pecho de cada uno y el fondo es de 3:1 o más.<br>Escenario 3: Dado el mismo mapa abierto dos veces, cuando se compara su aspecto, entonces es idéntico (sin azar). |
| Estimación y prioridad | Puntos: 13 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I5 (evidencia: `60707fb`, `49a3856`, `8f101d0`, `922f531`, `081363f`, `df8099d`, `13618e1`, 2026-10-27 y 2026-10-28; sin pull request)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-58, RNF-05<br>Casos de prueba: CP-70; pruebas unitarias: PU-109 |

Tabla: HU-62. Fuentes propias {#tab:d4b-hu-62}

| Campo | Contenido |
|---|---|
| ID y título | HU-62. Fuentes propias |
| Historia | Como jugador, quiero que los textos se vean igual en cualquier PC, para leer menús y HUD sin fuentes raras. |
| Criterios de aceptación | Escenario 1: Dado un PC sin Impact instalada, cuando se abre el menú, entonces los títulos y botones se ven con Anton y las ayudas con Barlow SemiBold.<br>Escenario 2: Dado el menú de opciones a 1080 px, cuando se muestra entero, entonces todas sus filas caben en pantalla. |
| Estimación y prioridad | Puntos: 3 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I5 (evidencia: `96747fa`, 2026-10-28; sin pull request)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-59, RF-11<br>Casos de prueba: CP-71; pruebas unitarias: PU-110 |

Tabla: HU-63. Logo y siluetas de armas {#tab:d4b-hu-63}

| Campo | Contenido |
|---|---|
| ID y título | HU-63. Logo y siluetas de armas |
| Historia | Como jugador, quiero ver el logo del juego en el menú y al final de la introducción, para reconocer el juego. |
| Criterios de aceptación | Escenario 1: Dado el final de la introducción, cuando llega el título, entonces se ve el logo `SUPER STICK BRAWL` con la corona en lugar de un rótulo de texto.<br>Escenario 2: Dado el escenario `brand_art`, cuando genera la hoja de armas, entonces cada una de las 19 armas tiene su silueta dentro de su celda. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Could |
| Iteración y estado | Iteración: I5 (evidencia: `d581c42`, 2026-10-28; sin pull request)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-60, RF-39<br>Casos de prueba: CP-72; pruebas unitarias: PU-111 |

Tabla: HU-64. Iconos de controles {#tab:d4b-hu-64}

| Campo | Contenido |
|---|---|
| ID y título | HU-64. Iconos de controles |
| Historia | Como jugador nuevo, quiero ver el icono de cada tecla y botón en la pantalla de controles, para encontrar rápido qué pulsar. |
| Criterios de aceptación | Escenario 1: Dado `Opciones` > `Controles`, cuando se abre la pantalla, entonces cada celda con teclas o botones muestra sus iconos y una barra entre dos que hacen lo mismo.<br>Escenario 2: Dado una entrada sin icono («Última dirección»), cuando se dibuja su celda, entonces sale en texto. |
| Estimación y prioridad | Puntos: 5 (estimación retrospectiva)<br>Prioridad (MoSCoW): Should |
| Iteración y estado | Iteración: I5 (evidencia: `91e964a`, 2026-10-28; sin pull request)<br>Estado: Terminada<br>Responsable: Erick Ocampo |
| Requisitos y pruebas | RF/RNF: RF-61, RF-10<br>Casos de prueba: CP-73; pruebas unitarias: PU-112 |

# Anexo B. Casos de uso

Este anexo especifica con la Tabla 21 de la guía del parcial final los siete casos de uso que no están en 3.6.3:
CU-03, CU-06, CU-07, CU-08, CU-10, CU-11 y CU-12 (este último, añadido en la versión 2.0 del documento). El diagrama es la @fig:casos-uso y la lista, la @tab:cu-lista. Los nombres de escenas, nodos,
scripts y funciones son los del repositorio, y los textos entre comillas invertidas son los que ve el jugador.

## B.1 CU-03 Cargar y soltar un golpe fuerte

Tabla: Especificación del caso de uso CU-03 {#tab:d4b-cu-03}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-03. Cargar y soltar un golpe fuerte |
| Actor principal y secundarios | Principal: Jugador (atacante).<br>Secundarios: Jugador víctima (cualquier otro jugador, de este PC o de otro); Anfitrión (valida el golpe y calcula el lanzamiento). |
| Descripción | El jugador mantiene la acción de atacar al menos 36 ticks (0,30 s) y la suelta. Su stickman lanza el `Golpe fuerte`, que, si conecta, suma 13 % a la víctima y la lanza más lejos cuanto más % tiene. Es el movimiento especial «ataque cargado» de la @tab:movimientos. |
| Precondiciones | 1. Fase `PLAYING`; en la sala (`LOBBY`) los golpes también valen (RN-20).<br>2. El atacante no está aturdido ni tiene el escudo levantado, y `AttackController.can_start()` es verdadero (enfriamiento cumplido).<br>3. El atacante no lleva arma en la mano: con un arma, atacar usa el arma (CU-07). |
| Disparador | El jugador mantiene pulsada la acción de atacar: `kb1_attack` (clic izquierdo), `kb2_attack` (C) o X en el mando. |
| Flujo básico | 1. Mientras se mantiene el botón, `AttackController.update` cuenta los ticks. Desde el tick 12 (`CHARGE_POSE_DELAY_TICKS`) el stickman pone la pose de carga y el brazo brilla (`ChargeGlow`).<br>2. El jugador suelta el botón con 36 ticks o más. `AttackController._pick` elige el `Golpe fuerte` (`data/attacks/strong_punch.tres`: daño 13, `base_knockback` 30, `knockback_growth` 100, `cooldown_ticks` 72).<br>3. El ataque pasa por las fases `STARTUP`, `ACTIVE` y `RECOVERY` (`AttackController.Phase`). En `ACTIVE`, la `Hitbox` del brazo busca la `Hurtbox` de otros jugadores.<br>4. La `Hitbox` toca a un rival. El PC del atacante emite `Stickman.hit_proposed` y `CombatAuthority` envía la petición `HIT` al anfitrión (`_on_hit_proposed`, `_send_proposals`).<br>5. El anfitrión valida la petición (`CombatAuthority._host_handle_hit` → `_find_discard_reason`), calcula el lanzamiento con el % que tendrá la víctima tras el golpe (`Knockback.compute`, RN-03) y difunde el golpe.<br>6. El PC que simula a la víctima decide el resultado (`CombatAuthority._decide`: `HIT`) y la lanza (`_launch`). El anfitrión confirma con `HIT_COMMIT` (`_host_commit`).<br>7. `MatchState` suma 13 % a la víctima (en décimas, tope 999,9 %) y emite `percent_changed`. El `Hud` actualiza su panel (`_on_percent_changed`) y `HitFeel` da la respuesta del golpe: pausa visual, destello, sacudida y el sonido `hit_heavy`. |
| Flujos alternos | A1 (desde el paso 2): el jugador suelta antes de 36 ticks. Sale el `Jab` (5 %, enfriamiento 36 ticks); a 0 % su knockback es menor de 30 y solo sacude a la víctima (flinch). Sigue en el paso 3.<br>A2 (desde el paso 6): la víctima tiene el escudo levantado de frente. El resultado es `PARRIED`: no suma % y el atacante queda 60 ticks sin poder atacar (RN-14). Fin del caso.<br>A3 (desde el paso 3): no hay nadie al alcance. El golpe no conecta y el enfriamiento corre igual. Fin del caso.<br>A4 (desde el paso 7): con mucho %, la víctima sale de la zona de muerte y pierde una vida (CU-01, paso 8). |
| Flujos de excepción | E1 (desde el paso 1): el atacante recibe un golpe que lo aturde mientras carga. El ataque se corta y no sale ningún golpe.<br>E2 (desde el paso 5): el anfitrión descarta la petición por un motivo de `CombatAuthority.Discard` (`COOLDOWN`, `DISTANCE`, `PARRY_LOCKOUT`, `VICTIM_GONE`, `DUPLICATE_SEQ`, entre otros). No hay golpe ni cambia el %.<br>E3 (desde el paso 5): la víctima reapareció hace menos de 2000 ms. El anfitrión descarta el golpe con `Discard.INVINCIBLE` (RN-05). |
| Poscondiciones | Éxito: la víctima tiene 13 % más y fue lanzada; el atacante queda 72 ticks sin poder repetir el ataque.<br>Fallo: sin un golpe válido, ni el % ni la posición de la víctima cambian por este ataque. |
| Reglas de negocio y requisitos | RN: RN-02, RN-03, RN-05, RN-14, RN-20<br>RF/RNF: RF-19, RF-13, RF-16, RF-21, RF-50; RNF-14 |
| Escenas y scripts que lo implementan | `Main/World/Players` (cada `Stickman` con su `Hitbox` y sus `Hurtbox`), `Main/CombatAuthority`; `src/stickman/attack_controller.gd` (`update`, `can_start`, `_pick`, `_start`); `src/fx/charge_glow.gd`; datos `data/attacks/jab.tres` y `data/attacks/strong_punch.tres`; `src/combat/combat_authority.gd` (`_on_hit_proposed`, `_send_proposals`, `_host_handle_hit`, `_find_discard_reason`, `_decide`, `_launch`, `_host_commit`); `src/combat/knockback.gd` (`compute`); `src/autoload/match_state.gd` (señal `percent_changed`); `src/ui/hud.gd` (`_on_percent_changed`); `src/fx/hit_feel.gd`. |

Nota. Pruebas: CP-14, CP-15, CP-21 y CP-22 (en verde en el gate de la versión 1.0.0); PU-14, PU-15, PU-16, PU-32 y
PU-33. El diagrama de secuencia del golpe fuerte que conecta está en el capítulo 4.3.

## B.2 CU-06 Jugar por internet con código de sala

Tabla: Especificación del caso de uso CU-06 {#tab:d4b-cu-06}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-06. Jugar por internet con código de sala |
| Actor principal y secundarios | Principal: Jugador (crea la sala en el PC A).<br>Secundarios: Epic Online Services (salas con código y conexión P2P con relay); Jugador remoto (se une desde el PC B, en otra red). |
| Descripción | El jugador A crea una sala por internet desde la caja `INTERNET` y recibe un código. El jugador B escribe ese código en su PC y se une. Juegan la partida de CU-01 sin intercambiar ninguna IP: la conexión va por Epic Online Services (ADR-008). |
| Precondiciones | 1. La build tiene la extensión EOSG cargada (`EosRoom.is_available()`) y las credenciales de Epic en `data/eos/credentials.cfg` dentro del `.pck` (`include_filter` de `export_presets.cfg`).<br>2. Los dos PCs tienen internet y la misma versión del juego.<br>3. Ninguno tiene una sesión de red abierta (`NetManager.Mode.OFFLINE`). |
| Disparador | El jugador A golpea la caja `INTERNET` en la sala `ONLINE`. |
| Flujo básico | 1. `ArenaLobby._on_internet_crate` abre `CodeOverlay` (`JUGAR POR INTERNET`).<br>2. A pulsa `Crear partida`. `CodeOverlay` emite `host_requested` y `ArenaLobby._on_internet_host_requested` llama a `EosRoom.host`. La sala muestra `CREANDO LA PARTIDA`.<br>3. `EosRoom` entra en Epic con `EosService` y crea una sala de EOS con un código `SSB-` y 6 caracteres del alfabeto `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, que no tiene letras ni números que se confundan (`_create_lobby`).<br>4. Con la sala creada (señal `room_ready`), `ArenaLobby._on_eos_room_ready` cambia el transporte de la sesión (`NetManager.use_transport(EosTransport.new(...))`) y A hostea (`Main.start_host_game`). La sala muestra `CODIGO:` con el código y `(LOS DEMAS: CAJA INTERNET)`.<br>5. A le dice el código a B fuera del juego.<br>6. B golpea `INTERNET` en su PC, escribe el código y pulsa `Unirse` (o Enter). `CodeOverlay` emite `join_requested` y `ArenaLobby._on_internet_join_requested` llama a `EosRoom.find`. La sala de B muestra `BUSCANDO LA PARTIDA` y el código.<br>7. EOS encuentra la sala y su dueño (señal `owner_found`). `ArenaLobby._on_eos_owner_found` cambia el transporte a `EosTransport` y B se une al dueño (`ArenaLobby.join`).<br>8. B saluda (`HELLO`) y A responde (`WELCOME`); B pasa a `CLIENT` y sus jugadores entran en la sala de A.<br>9. Juegan la partida (incluye CU-01). |
| Flujos alternos | A1 (desde el paso 2 o 6): el jugador pulsa `Cancelar` o Esc. `CodeOverlay` se cierra y la sala sigue sin sesión de red.<br>A2 (desde el paso 9): B elige `Salir de la partida`, o A elige `Cerrar la partida`, en `LobbyMenu`. Termina como los flujos A2 y A3 de CU-05. |
| Flujos de excepción | E1 (desde el paso 1): la extensión EOS no está cargada. La caja dice `SIN EOS` y `EN ESTA BUILD` y no se abre nada.<br>E2 (desde el paso 1): ya hay una sesión de red. La caja dice `YA ESTAS` y `EN UNA PARTIDA`.<br>E3 (desde el paso 3): faltan las credenciales o falla la entrada en Epic. La sala muestra `FALTAN LAS CREDENCIALES DE EPIC` o `NO SE PUDO ENTRAR EN EPIC` (`ArenaLobby._on_eos_failed`).<br>E4 (desde el paso 3): Epic no crea la sala. La sala muestra `NO SE PUDO CREAR LA SALA`.<br>E5 (desde el paso 6): el texto escrito no es un código válido. `CodeOverlay` dice `El codigo son 6 letras y numeros (lo ve quien crea la partida).` y no envía nada.<br>E6 (desde el paso 7): no hay ninguna sala con ese código, está llena o Epic no contesta en 15 s (`STEP_TIMEOUT_MS`). La sala de B muestra `NO HAY NINGUNA PARTIDA CON ESE CODIGO`, `ESA PARTIDA ESTA LLENA` o `EPIC NO CONTESTA`.<br>E7 (desde el paso 7): la unión falla. `NetManager.use_transport(null)` devuelve la sesión a ENet y la sala muestra `NO HAY NINGUNA PARTIDA CON ESE CODIGO`.<br>E8 (desde el paso 8): versión distinta, partida ya empezada o anfitrión caído. Igual que E5, E6 y E7 de CU-05. |
| Poscondiciones | Éxito: A hostea por EOS y B es cliente en su sala; ningún PC envió su IP al otro.<br>Fallo: cada PC sigue en su sala local (`OFFLINE`) con el motivo en pantalla. |
| Reglas de negocio y requisitos | RN: RN-09, RN-17<br>RF/RNF: RF-45, RF-46; RNF-13, RNF-15 |
| Escenas y scripts que lo implementan | `Main/ArenaLobby/EosRoom`, `Main/UI/CodeOverlay`; `src/lobby/arena_lobby.gd` (`_on_internet_crate`, `_on_internet_host_requested`, `_on_internet_join_requested`, `_on_eos_room_ready`, `_on_eos_owner_found`, `_on_eos_failed`, `join`); `src/lobby/code_overlay.gd` (señales `host_requested`, `join_requested`, `cancelled`); `src/net/transports/eos_room.gd` (`is_available`, `host`, `find`, `_create_lobby`, `_search_lobby`); `src/net/transports/eos_service.gd`; `src/net/transports/eos_transport.gd`; `src/autoload/net_manager.gd` (`use_transport`, `host`, `join`). |

Nota. Pruebas: PU-75 y PU-76. El escenario `sc_eos_room` necesita internet y credenciales y no corre en el gate; la
prueba entre dos redes distintas la hizo Erick el 2026-10-19 (commit `a4be7e9`). Las credenciales no están en el
repositorio: `git ls-files data/eos` solo lista `data/eos/credentials.example.cfg` (RNF-15).

## B.3 CU-07 Recoger, usar y lanzar un arma

Tabla: Especificación del caso de uso CU-07 {#tab:d4b-cu-07}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-07. Recoger, usar y lanzar un arma |
| Actor principal y secundarios | Principal: Jugador.<br>Secundario: Anfitrión (`WeaponDirectorNode` decide qué arma cae y dónde; `WeaponAuthority` valida recogidas, disparos y lanzamientos). |
| Descripción | Durante la ronda caen armas del cielo. El jugador que toca una sin llevar otra la recoge, la usa (dispara o ataca con ella) y la lanza contra un rival. |
| Precondiciones | 1. Fase `PLAYING`.<br>2. Hay menos de 3 armas sueltas (`MAX_LOOSE`).<br>3. El jugador no lleva arma. |
| Disparador | A los 8 s de empezar la ronda, y después cada 8 a 12 s, toca dejar caer un arma (`WeaponSpawner`). |
| Flujo básico | 1. El anfitrión pide a `WeaponDirectorNode.host_attempt` qué arma y en qué zona. `WeaponDirector.decide` lo resuelve con el criterio elegido en `Director de armas (anfitrion)`; por defecto, `Bayes`.<br>2. `WeaponAuthority.host_spawn_weapon` anuncia el arma 400 ms antes (`SPAWN_LEAD_MS`) y cada PC la hace aparecer como arma suelta (`LooseWeapon`) a la misma hora de red.<br>3. El sensor de cadera del jugador toca el arma. Su PC pide la recogida (`WeaponAuthority.request_pickup`).<br>4. El anfitrión da el arma a la primera petición válida, a menos de 150 px (`PICKUP_MAX_DISTANCE`), y lo difunde. Suena `weapon_pick` y el HUD muestra la munición (`AmmoHud`).<br>5. El jugador pulsa atacar. Con un arma de fuego (`HITSCAN`) dispara: la `Pistola` suma 6 % por bala. Con `Espada` o `Lanza` da su ataque propio (`Espadazo` 12 %, `Lanzazo` 8 %). Con un lanzador sale un proyectil que explota (`LAUNCHER`).<br>6. El jugador pulsa lanzar (`kb1_throw` = F, `kb2_throw` = B o RB en el mando). `WeaponAuthority.request_throw` lanza el arma hacia donde apunta; daña al primero que toca (9 %; la `Espada`, 14 %) y queda suelta en el mundo. |
| Flujos alternos | A1 (desde el paso 1): el modo del director es `Azar`. El arma sale por sorteo con su `spawn_weight` (`WeaponSpawner.pick_weapon`).<br>A2 (desde el paso 5): el arma se queda sin balas. Sobre la cabeza del jugador sale `SIN BALAS` con la tecla para lanzarla (`EmptyGunMarker`, RF-52); al atacar suena en seco (`pistol_click` en la `Pistola`) y el aviso late. Solo se puede lanzar. Sigue en el paso 6.<br>A3 (desde el paso 5): un disparo llega de frente a un escudo levantado. El escudo lo devuelve (`REFLECTED`).<br>A4 (desde el paso 5): una explosión daña y empuja según la distancia, también al que disparó. |
| Flujos de excepción | E1 (desde el paso 4): dos jugadores tocan la misma arma a la vez. Solo la recibe el primero (RN-12); el otro sigue sin arma.<br>E2 (desde el paso 1): ya hay 3 armas sueltas. No cae otra.<br>E3 (desde el paso 4 o 5): el jugador pierde la vida. El anfitrión suelta el arma donde estaba (`WeaponAuthority.host_drop_weapon_of`).<br>E4 (desde el paso 2 o 6): un arma suelta sale de la zona de muerte. Desaparece (`GoneReason.OUT_OF_BOUNDS`).<br>E5 (desde el paso 5): el ataque no corresponde a lo que el jugador lleva en la mano (un puñetazo con un arma, o el ataque de un arma que no lleva). El anfitrión lo descarta con `Discard.WRONG_WEAPON`. |
| Poscondiciones | Éxito: el arma pasó por el jugador y volvió al mundo lanzada, o gastó su munición; cada golpe sumó el % de su `data/weapons/*.tres`.<br>Fallo: el arma sigue suelta o en manos de otro jugador. |
| Reglas de negocio y requisitos | RN: RN-02, RN-12, RN-13, RN-14<br>RF/RNF: RF-27, RF-28, RF-29, RF-30, RF-31, RF-16, RF-52 |
| Escenas y scripts que lo implementan | `Main/WeaponAuthority` (con `WeaponDirectorNode`, `ProjectileAuthority` y `ShotFx`), `Main/World/Entities`; `src/weapons/weapon_authority.gd` (`host_spawn_weapon`, `request_pickup`, `request_throw`, `host_drop_weapon_of`, `host_can_use_attack`); `src/weapons/weapon_spawner.gd` (`pick_weapon`); `src/weapons/weapon_director_node.gd` (`host_attempt`); `src/weapons/weapon_director.gd` (`decide`); `src/weapons/loose_weapon.gd`; `src/weapons/projectile_authority.gd`; `src/weapons/ammo_hud.gd`; `src/weapons/empty_gun_marker.gd`; datos `data/weapons/*.tres`. |

Nota. Pruebas: CP-29, CP-30, CP-31, CP-32 y CP-33 (en verde en el gate de la versión 1.0.0); PU-43 a PU-50. Defectos
abiertos de esta área: DF-02 (escopeta), DF-03 (granada) y DF-04 (espada en el aire).

## B.4 CU-08 Enfrentar al guardián en el nivel 160

Tabla: Especificación del caso de uso CU-08 {#tab:d4b-cu-08}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-08. Enfrentar al guardián en el nivel 160 |
| Actor principal y secundarios | Principal: Jugador.<br>Secundario: Anfitrión (decide el aguante del guardián). El guardián (`BossDoorkeeper`) no es actor: es parte del nivel. |
| Descripción | En el mapa 160, `La puerta del castillo` (el nivel completo de la Tabla 3), el Portero repite su patrón: avisa levantando los brazos y marcando en rojo el suelo, golpea el suelo y lanza dos ondas a ras de suelo. Quien está de pie donde pasa una onda suma 30 % y sale lanzado. Con la ronda avanzada pasa a las fases 2 y 3, más rápidas, y alterna una lluvia de rocas que en la fase 3 mata. Los jugadores lo marean con golpes fuertes, balas o explosiones mientras pelean entre ellos. |
| Precondiciones | 1. La partida se juega en el nivel 160 (elegido con la caja `NIVEL`, por la rotación o con `--level=160`).<br>2. Fase `PLAYING`. |
| Disparador | Empieza la ronda en el nivel 160. |
| Flujo básico | 1. El sistema carga el mapa 160 (`data/maps/boss/la_puerta_del_castillo.tres`, un `LevelDef`): suelo, 3 plataformas atravesables, 4 puntos de aparición y la zona del Portero, `Rect2(-480, -400, 960, 400)` (@fig:mapa-nivel).<br>2. El Portero está en reposo dentro de su zona. Su estado sale de la hora de la ronda (`MechBoss.get_phase_at`, `get_stage_at`), igual en todos los PCs; en la fase 1 cada vuelta dura 4000 ms.<br>3. 800 ms antes del golpe (`WINDUP_MS`) levanta los brazos y el suelo que van a recorrer las ondas se marca en rojo: es el aviso.<br>4. Golpea el suelo (`SLAM_AT`, a 0,6 del periodo) y salen dos ondas, una a cada lado, a 700 px/s (`WAVE_SPEED`), hasta los bordes de su zona.<br>5. El jugador salta por encima de la onda y no recibe daño.<br>6. El jugador golpea al Portero con golpes fuertes. Cada golpe de 8 o más de daño (`min_strike_damage`) le quita aguante en el anfitrión (`PropAuthority.host_damage`): con el golpe fuerte de 13, 60, 47, 34, 21, 8 y 0.<br>7. Con aguante 0, el Portero queda mareado 3000 ms (`stun_ms`) y no ataca (`MechBoss.is_stunned_at`).<br>8. Pasado el mareo, `PropAuthority.host_wake_bosses` le devuelve el aguante entero y vuelve a su patrón (paso 2).<br>9. A los 40 s pasa a la fase 2: destella, ruge, la vuelta baja a 3400 ms y las vueltas impares son la lluvia de rocas, marcada en rojo en el suelo 900 ms antes (RN-21). A los 80,8 s pasa a la fase 3: la vuelta baja a 2800 ms y una roca que toca a un jugador le quita la vida; lo decide el anfitrión con la hora del toque y el escudo no salva.<br>10. La ronda sigue hasta que gana un jugador (CU-01, paso 9). El guardián no muere ni da la victoria. |
| Flujos alternos | A1 (desde el paso 6): las balas y las explosiones también le quitan aguante; las explosiones, el doble (`blast_factor` 2). El `Jab` (5) no le quita nada.<br>A2 (desde el paso 5): el jugador está de pie donde pasa la onda. Suma 30 % y sale lanzado como en un golpe sin atacante (`Onda del Portero`, `data/traps/boss_doorkeeper.tres`). Desde un 75 % aproximado sale de la zona de muerte (CU-01, paso 8).<br>A3 (desde el paso 6): el golpe lo da un jugador de un cliente. La petición llega al anfitrión, que decide y difunde el aguante (`PROP_STATE`) a todos. |
| Flujos de excepción | E1 (desde el paso 6): el golpe es de menos de 8 de daño. No le quita aguante y el patrón sigue.<br>E2 (desde el paso 4): un jugador pierde una vida tras una onda. La onda no mata por sí sola (RN-21): pierde la vida por salir de la zona de muerte, y el KO solo se acredita a un rival que le pegara en los 5000 ms anteriores (RN-08). |
| Poscondiciones | Éxito: la ronda termina con un ganador como en CU-01 y el guardián sigue en el mapa con su aguante.<br>Fallo: no aplica; el guardián no impide terminar la ronda. |
| Reglas de negocio y requisitos | RN: RN-08, RN-15, RN-21<br>RF/RNF: RF-36, RF-55, RF-32, RF-38; RNF-01 |
| Escenas y scripts que lo implementan | `Main/World/LevelSlot/Level` con la pieza `boss_doorkeeper`, `Main/TrapAuthority/PropAuthority`; datos `data/maps/boss/la_puerta_del_castillo.tres` y `data/traps/boss_doorkeeper.tres`; `src/levels/level_loader.gd` (`load_level`); `src/levels/mechanics/mech_boss.gd` (`get_phase_at`, `get_stage_at`, `is_new_attack_at`, `is_lethal_at`, `is_stunned_at`, `is_active_at`); `src/levels/mechanics/boss_doorkeeper.gd` (`is_attacking_at`, `get_wave_rects_at`, `get_rock_x`); `src/levels/mechanics/mech_guardian.gd` (`toughness`, `stun_ms`, `min_strike_damage`, `blast_factor`, `period_ms`, `stage_ms`); `src/levels/traps/trap_authority.gd`; `src/levels/mechanics/prop_authority.gd` (`host_damage`, `host_wake_bosses`). |

Nota. Pruebas: CP-38 (`sc_boss`, M1 y M2) y CP-67 (`sc_boss_stages` y `sc_boss_attacks`), en verde en el gate de la
versión 1.0.0; PU-59, PU-60, PU-61, PU-105 y PU-106. Los estados del guardián están en la @fig:estados-jefe.

## B.5 CU-10 Consultar los créditos

Tabla: Especificación del caso de uso CU-10 {#tab:d4b-cu-10}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-10. Consultar los créditos |
| Actor principal y secundarios | Principal: Jugador.<br>Secundarios: ninguno. |
| Descripción | Desde el menú de la sala (`LobbyMenu`, el menú principal del build), el jugador abre la pantalla `CREDITOS`: el equipo y su rol, el motor y las bibliotecas de la build con su licencia, la fuente y la declaración de que el arte, el sonido y la música se hacen por código y de que el desarrollo usó IA. Después vuelve al menú. |
| Precondiciones | 1. El jugador está en la sala.<br>2. `LobbyMenu` está disponible (fase `LOBBY`). |
| Disparador | El jugador pulsa Esc (o Start en un mando que maneja a un jugador) y elige `Creditos` en `LobbyMenu`. |
| Flujo básico | 1. El sistema abre `LobbyMenu` con el foco en `Seguir`.<br>2. El jugador baja a `Creditos`, debajo de `Opciones`, y lo elige (`LobbyMenu._on_credits`).<br>3. El sistema muestra `CreditsScreen`, que oculta la lista del menú mientras está abierta: el título `CREDITOS` y los apartados `Equipo` (3 integrantes y su rol), `Motor y bibliotecas` (Godot Engine 4.7.2, Godot Rapier Physics 2D 0.36.0, Rapier y Salva, EOSG 2.3.1, EOS SDK 1.19.1.2 y `xaudio2_9redist.dll`, cada uno con su licencia; @tab:licencias), `Fuente` (Open Sans), `Arte, musica y sonido` e `Inteligencia artificial`, más la nota `Textos completos de las licencias: carpeta licenses del juego y CREDITS.md`. El foco queda en `Volver`.<br>4. El jugador pulsa `Volver`, Enter, Esc o B.<br>5. El sistema cierra la pantalla, vuelve a mostrar la lista y deja el foco en `LobbyMenu` (`_on_credits_closed`). |
| Flujos alternos | A1 (desde el paso 1): con mando, Start abre el menú y la cruceta lleva el foco a `Creditos`; A lo elige. Sigue en el paso 3.<br>A2 (desde el paso 4): el jugador pulsa Start. Se cierra todo el menú y vuelve a la sala. |
| Flujos de excepción | E1 (desde el paso 3): el ratón pulsa fuera de `Volver`. La pantalla tapa lo de debajo y no deja pasar el clic; el foco no sale de `Volver`. |
| Poscondiciones | Éxito: el jugador vio los créditos y está otra vez en `LobbyMenu` o en la sala; ningún ajuste cambia.<br>Fallo: no aplica. |
| Reglas de negocio y requisitos | RN: ninguna<br>RF/RNF: RF-11, RF-02; RNF-06 |
| Escenas y scripts que lo implementan | `Main/UI/LobbyMenu` con su hija `CreditsScreen`; `src/lobby/lobby_menu.gd` (`_on_credits`, `_on_credits_closed`, `_refresh_entries`); `src/ui/credits_screen.gd` (`LINES`, `NOTE`, `_unhandled_input`, `_leave`); `CREDITS.md`; `tools/export.ps1` (carpeta `licenses` del zip). |

Nota. Pruebas: CP-12 (`sc_credits`, semillas 1 y 2: con teclado y con mando, contenido y que todo quepa en pantalla) y
PU-96, en verde en el gate de la versión 1.0.0. El texto de la pantalla es el mismo que el de `CREDITS.md` y el de
@tab:licencias.

## B.6 CU-11 Consultar el panel de análisis F2

Tabla: Especificación del caso de uso CU-11 {#tab:d4b-cu-11}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-11. Consultar el panel de análisis F2 |
| Actor principal y secundarios | Principal: Jugador (también quien presenta el proyecto de Teoría de Decisiones).<br>Secundarios: ninguno. |
| Descripción | El jugador pulsa F2 en cualquier pantalla y recorre las cinco páginas del panel `AnalysisPanel`, que muestra lo que `DecisionTracker` calcula con la Teoría de Decisiones mientras se juega. El panel solo lee: no cambia nada y no detiene la partida. |
| Precondiciones | 1. Ninguna de fase: vale en la sala, en partida y en los resultados.<br>2. Fuera de una partida, el panel muestra la última partida jugada. |
| Disparador | El jugador pulsa F2 (`DebugInput.KEY_ANALYSIS`). F2 funciona también en el juego exportado y con la partida en pausa. |
| Flujo básico | 1. `Main._poll_view_keys`, conectado a la señal `physics_frame` del árbol (que llega aunque el árbol esté en pausa), detecta F2 (`DebugInput.just_pressed(DebugInput.KEY_ANALYSIS)`) y llama a `AnalysisPanel.advance`.<br>2. El panel abre la página 1: las cadenas de Markov de las acciones de cada jugador. Rehace el texto cada 250 ms (`REFRESH_MS`).<br>3. Con cada F2 pasa a la página siguiente: 2, la cadena de la partida con la probabilidad de victoria; 3, el juego de suma cero atacar, cubrirse o esperar; 4, la decisión de cada finalista con los criterios de incertidumbre; 5, la última decisión del director de armas.<br>4. La sexta pulsación cierra el panel. |
| Flujos alternos | A1 (desde el paso 3): en el anfitrión, el jugador cambia `Director de armas (anfitrion)` en `OPCIONES` (CU-04). Las caídas siguientes se deciden con ese criterio y la página 5 muestra la decisión nueva (RN-13).<br>A2 (desde el paso 1, con la partida en `MATCH_END`): además del panel, `ResultsOverlay` muestra, bajo el nombre del ganador, la probabilidad de victoria estimada antes del último KO (`DecisionTracker.get_results_line`). |
| Flujos de excepción | E1 (desde el flujo A2): la partida terminó sin ganador o sin ningún KO. La línea de resultados no sale (queda vacía).<br>E2 (desde el paso 1): hay un menú abierto o una ronda en juego. El panel se abre igual, pero no recibe ratón ni foco: los menús y los jugadores siguen recibiendo su entrada. |
| Poscondiciones | Éxito: el jugador vio el análisis y el panel queda cerrado o en la página elegida; la partida no se detuvo ni cambió.<br>Fallo: no aplica. |
| Reglas de negocio y requisitos | RN: RN-13<br>RF/RNF: RF-48, RF-31 |
| Escenas y scripts que lo implementan | `Main/UI/AnalysisPanel`, `Main/DecisionTracker`, `Main/UI/ResultsOverlay`; `src/game/main.gd` (`_poll_view_keys`); `src/input/debug_input.gd` (`KEY_ANALYSIS`, `just_pressed`); `src/ui/analysis_panel.gd` (`advance`, `open_page`, `close`, `refresh`); `src/decision/report_text.gd` (`PAGE_TITLES`); `src/decision/decision_tracker.gd` (`get_results_line`); `src/ui/results_overlay.gd` (`SHOW_ODDS`). |

Nota. Pruebas: CP-53 (`sc_decision`, M1 y M2, en verde en el gate de la versión 1.0.0), PU-84 y PU-90. La teoría de
cada página está en `docs/DECISIONES.md`.

## B.7 CU-12 Pasar al nivel siguiente (partidas encadenadas)

Tabla: Especificación del caso de uso CU-12 {#tab:d4b-cu-12}

| Campo | Contenido |
|---|---|
| ID y nombre | CU-12. Pasar al nivel siguiente (partidas encadenadas) |
| Actor principal y secundarios | Principal: Jugador.<br>Secundarios: Anfitrión (el propio PC en partida local), otros jugadores. |
| Descripción | Al terminar una partida con sus resultados, la partida siguiente empieza sola en el nivel que toca, con los mismos jugadores, sin volver a la sala. Cada jugador aparece en el punto de aparición libre más cerca de donde quedó a lo ancho del nivel anterior. |
| Precondiciones | 1. Una partida en curso con al menos 2 jugadores.<br>2. `RoundFlow.chain_matches` encendido (lo enciende `Main` al jugar). |
| Disparador | La partida entra en `MATCH_END` (un ganador, empate por tiempo o fin a mano sin `Salir al lobby`). |
| Flujo básico | 1. El anfitrión anuncia `MATCH_END` (`RoundFlow._announce_match_end`) y `ResultsOverlay` muestra `GANADOR` con la ceremonia de la corona (RF-08, RF-40).<br>2. A los 3000 ms (`match_end_ms`), el anfitrión comprueba que toca encadenar (`RoundFlow._can_chain`: encadenado encendido, nadie pidió la sala y quedan jugadores suficientes).<br>3. `RoundFlow._chain_next_match` guarda la posición relativa de cada jugador en el nivel actual y elige el nivel siguiente con la regla de la caja `NIVEL` (o el siguiente de la lista con `LevelLoader.get_round_level`).<br>4. Empieza la carga (`LOADING`) y la cuenta atrás; cada jugador aparece en el punto libre más cercano a su posición anterior (`RoundFlow.get_carried_spawn`) y el último ganador lleva la corona (RN-19).<br>5. Empieza la ronda en el nivel nuevo. Los clientes siguen lo que anuncia el anfitrión. |
| Flujos alternos | A1 (desde el paso 1): un jugador abre el menú de la partida y elige `Salir al lobby` y `Si, salir`. El anfitrión termina con `host_end_match(..., to_lobby = true)` y todos vuelven a la sala (`RoundFlow._enter_lobby`).<br>A2 (desde el paso 3): el nivel que pide la regla no existe. Se repite el nivel actual (`LevelLoader.has_level`). |
| Flujos de excepción | E1 (desde el paso 2): quedan menos jugadores de los necesarios (por ejemplo, un cliente se fue). No se encadena: todos vuelven a la sala.<br>E2 (desde el paso 4): el anfitrión se desconecta en red. La sesión termina y cada cliente vuelve a su sala con un aviso (RF-46). |
| Poscondiciones | Éxito: la partida siguiente está en juego en el nivel nuevo con los mismos jugadores.<br>Fallo: los jugadores vuelven a la sala con los mismos colores. |
| Reglas de negocio y requisitos | RN: RN-22, RN-19<br>RF/RNF: RF-57, RF-08, RF-03 |
| Escenas y scripts que lo implementan | `Main/UI/ResultsOverlay`; `src/game/round_flow.gd` (`_announce_match_end`, `_can_chain`, `_chain_next_match`, `get_carried_spawn`, `host_end_match`, `_enter_lobby`); `src/levels/level_loader.gd` (`get_round_level`, `has_level`); `src/ui/match_menu.gd` |

Nota. Pruebas: CP-69 (`sc_chained_matches`), PU-108 (`test_chained_matches.gd`, 3 pruebas). Decisión de diseño en
ADR-017.


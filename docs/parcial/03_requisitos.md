# 3. Requisitos

Este capítulo especifica qué debe hacer la versión 2.0.0 de Super Stick Brawl, con qué calidad y con qué reglas de
juego. Los 57 requisitos funcionales (RF), los 16 no funcionales (RNF) y las 22 reglas de negocio (RN) son la línea base
del diseño (capítulo 4), de las pruebas (capítulo 6) y de la matriz de trazabilidad (@tab:trazabilidad). La Tabla 4
de la guía pide como mínimo 15 RF, 6 RNF y 5 RN. El product backlog con las historias de usuario está en el apartado 3.5
y los casos de uso, en el 3.6.

## 3.1 Marco de referencia y perspectiva

### 3.1.1 Estructura de la especificación

La especificación sigue la estructura de una especificación de requisitos de software (SRS) de IEEE Std 830-1998
(Institute of Electrical and Electronics Engineers [IEEE], 1998) y de su sucesora, ISO/IEC/IEEE 29148:2018
(International Organization for Standardization [ISO], 2018). La @tab:d4a-srs indica dónde está cada parte de la SRS
en este documento.

Tabla: Partes de la especificación de requisitos y dónde están {#tab:d4a-srs}

| Parte de la SRS | Contenido en este proyecto | Dónde está |
|---|---|---|
| Propósito | Para qué sirve la especificación y quién la lee | 3.1.2 |
| Alcance | Producto, funciones y lo que no hace la versión 2.0.0 | 3.1.3; acta, apartados 1.1.5 y 1.1.6 |
| Definiciones, siglas y abreviaturas | Términos del juego y de la ingeniería; convenciones de escritura y unidades | Glosario de los preliminares; 3.1.4 |
| Referencias | Normas, documentación técnica y juegos de referencia citados | Referencias, al final del documento |
| Perspectiva del producto | Relación con otros sistemas e interfaces | 3.1.5; arquitectura C4 en el capítulo 4 |
| Funciones del producto | Resumen de lo que hace el juego, por áreas | 3.1.3 (@tab:d4a-areas); GDD, capítulo 2 |
| Características de los usuarios | Tipos de usuario y lo que se espera de cada uno | 3.1.6 |
| Restricciones | Límites técnicos, de plataforma y de la guía | 3.1.7; acta, apartado 1.1.8 |
| Supuestos y dependencias | Lo que se da por cierto y el software del que depende el juego | 3.1.8 |
| Requisitos específicos | RF, RNF, RN, historias de usuario y casos de uso | 3.2 a 3.6 |

Nota. Elaboración propia con la estructura de IEEE (1998) e ISO (2018).

La guía pide que cada requisito sea necesario, no ambiguo, verificable, consistente, factible y trazable. Así se
cumple en este capítulo:

- Necesario: cada RF tiene en la columna «Origen» el apartado del GDD, la historia de usuario, el punto de la guía o la restricción de la que sale.
- No ambiguo: los nombres de escenas, nodos, scripts, funciones, acciones del Input Map y textos de pantalla se copian del repositorio, y cada cifra lleva su unidad (3.1.4).
- Verificable: cada RF tiene un criterio de aceptación con un resultado que se observa en el build y la fuente en el código donde se comprueba; cada RNF tiene métrica, umbral, método y entorno de medición.
- Consistente: todos los ID salen de un registro único del equipo, en el que cada ID significa lo mismo en todos los capítulos.
- Factible: los 61 RF están construidos en la versión 2.0.0; los que se añadieron en las iteraciones I4 e I5 se resumen en 3.2.2.
- Trazable: hacia atrás, por la columna «Origen»; hacia adelante, por la matriz de trazabilidad (@tab:trazabilidad), que lleva cada RF y RNF a su prueba unitaria (PU) o caso de prueba (CP).

### 3.1.2 Propósito

Este capítulo fija lo que la versión 2.0.0 debe cumplir para darse por terminada y cómo se comprueba. Lo usan:

- El docente, que evalúa si el build hace lo especificado.
- El equipo (@tab:raci): Erick Ocampo (líder técnico y desarrollo), Daniel Arteaga (calidad y pruebas) y Andres
  Rodriguez (diseño y documentación, responsable de este capítulo).

### 3.1.3 Alcance

El producto es Super Stick Brawl v2.0.0: un juego de lucha de plataformas 2D para 2 a 4 jugadores, hecho en Godot 4.7.2
con GDScript y exportado para Windows x86_64. Los jugadores son stickmen con física de ragdoll; cada golpe sube el % de
daño del rival y, con más %, sale más lejos; quien sale de la zona de muerte pierde una de sus 3 vidas y gana el último
que conserva vidas. Se juega en el mismo PC, en red local o por internet. La lista completa del alcance está en el acta
(apartado 1.1.5) y lo que no se construye, en su apartado 1.1.6 y en @tab:d4a-wont.

La @tab:d4a-areas agrupa los RF por área funcional.

Tabla: Funciones del producto por área {#tab:d4a-areas}

| Área | Qué hace el juego | RF |
|---|---|---|
| Sala, menús y pantallas | Sala de entrada jugable, menú de la sala, color y nivel, inicio de la partida, menú de partida, pausa y reinicio, resultados, partidas encadenadas, opciones, controles, créditos y arranque por argumentos | RF-01 a RF-12, RF-57 |
| Combate y reglas | % de daño y knockback, golpes en todo el cuerpo, vidas, KO y reaparición, victoria, derrota y empate, HUD | RF-13 a RF-16, RF-51 |
| Stickman y movimiento | Correr, saltar, doble salto, agacharse, jab y golpe fuerte cargado, escudo, apuntado, ragdoll activo y su animación | RF-17 a RF-21, RF-26, RF-53, RF-56 |
| Habilidades | Una habilidad por color: `Embestida`, `Blink`, `Pisoton` y `Onda de choque` | RF-22 a RF-25 |
| Armas | Caída, recogida y lanzamiento; armas de fuego, cuerpo a cuerpo y lanzadores; aviso de arma sin balas; director de armas | RF-27 a RF-31, RF-52 |
| Mundo | 60 niveles, trampas que castigan o matan, mecánicas de mapa, niveles de prueba y cuatro guardianes con fases y ataque nuevo | RF-32 a RF-36, RF-55 |
| Audio | Música por fase y un efecto de sonido por acción | RF-37, RF-38 |
| Narrativa muda | Introducción, ceremonia y corona, mural y fondos por tema, final oculto | RF-39 a RF-42 |
| Persistencia | Ajustes y progreso en `user://settings.cfg` | RF-43 |
| Red | Red local e IP, internet con Epic Online Services, fin de sesión y desconexiones | RF-44 a RF-46 |
| Entrada | Dos teclados y mandos por PC; acciones `kb1_*` y `kb2_*` del Input Map | RF-47 |
| Análisis y ayudas | Panel F2 de Teoría de Decisiones, ayuda en pantalla, datos de red, cámara, respuesta visual, media luna del golpe y manchas | RF-48 a RF-50, RF-54 |

Nota. Elaboración propia a partir de @tab:rf.

### 3.1.4 Definiciones, siglas y convenciones

Los términos del juego (ragdoll activo, tick, knockback, flinch, zona de muerte, anfitrión, títere, guardián, gate,
entre otros) y las siglas están en el glosario de términos y siglas de los preliminares. En este capítulo se usan,
además, estas convenciones:

- Los RF se escriben «El sistema debe…» y los RNF, «El juego debe…» o «El build debe…».
- Unidades: 1 tick = 1/120 s (`physics/common/physics_ticks_per_second=120`, `project.godot:157`); px = píxel del mundo en la resolución base de 1920 × 1080 (`project.godot:38-39`); % = porcentaje de daño; ms y s, tiempo.
- Los nombres técnicos se escriben como en el repositorio (`ArenaLobby`, `MatchMenu`, `kb1_jump`). Los textos que ve el jugador van como en el código, sin tilde (`Pisoton`, `Salir del juego`).
- Fuentes: «`ruta:línea`» señala dónde se comprueba un dato; cuando el número de línea no aporta, se cita la función o la constante. La base es la versión 1.0.0: `main` con las sub-fases P1 a P10 integradas por los pull requests #1 a #14 el 2026-10-26.
- Estado de un RF: `Implementado` (construido; sus pruebas están en @tab:trazabilidad), seguido de su estado en la versión 2.0.0, como pide la guía del parcial final: `nuevo en 2.0.0`, `modificado en 2.0.0` o `sin cambio en 2.0.0`. Los RNF llevan la misma marca en su columna `Estado en 2.0.0`.

### 3.1.5 Perspectiva del producto

Super Stick Brawl es un producto nuevo y autónomo: no sustituye a otro sistema ni forma parte de uno mayor. Toma ideas
de juegos existentes, sin usar sus recursos (apartado 2.1.3): el % de daño, las vidas y el KO al salir de la pantalla de
*Super Smash Bros.* (HAL Laboratory, 1999), y los stickmen con física de ragdoll y las armas que caen del cielo de
*Stick Fight: The Game* (Landfall Games, 2017). Es también el proyecto de aula de la asignatura Teoría de Decisiones de
Erick Ocampo, que se ve en el juego en el director de armas y en el panel F2 (RF-31, RF-48).

La @tab:d4a-interfaces resume las interfaces del juego. El diagrama de contexto (@fig:c4-contexto) y el de
contenedores (@fig:c4-contenedores) las muestran con más detalle.

Tabla: Interfaces del producto {#tab:d4a-interfaces}

| Interfaz | Con qué se comunica | Detalle | Requisitos |
|---|---|---|---|
| De usuario | Jugadores frente a la pantalla | Una sola escena, `res://src/game/main.tscn`; las pantallas son nodos bajo `Main/UI`. Lienzo de 1920 × 1080 que se estira a la ventana (1280 × 720 al abrir). Textos en español | RF-01 a RF-12, RF-16, RF-49 |
| De hardware | Teclado, ratón y mandos | Dos jugadores en un mismo teclado (KB1 con ratón y KB2) y mandos con la disposición de Xbox; hasta 4 jugadores por sesión | RF-21, RF-47 |
| De software | Motor y extensiones | Ejecutable y `.pck` de Godot 4.7.2; Rapier 2D 0.36.0 como motor de física; EOSG 2.3.1 con el EOS SDK 1.19.1.2 para internet (@tab:d4a-dependencias) | RF-26, RF-45; ADR-002, ADR-008, ADR-011 |
| De comunicaciones | Otros PC con el juego | ENet sobre UDP en el puerto 24565 para red local e IP; balizas UDP en los puertos 24566 y 24567 para buscar partidas en la red local; P2P de Epic Online Services, con relay de Epic si no hay conexión directa, para internet. Solo se conectan builds con el mismo `Protocol.VERSION` (26) | RF-44 a RF-46; RNF-11 a RNF-14 |
| De almacenamiento | Sistema de archivos del jugador | `user://settings.cfg` (`ConfigFile`) con ajustes, nombre y progreso del lore | RF-43; RNF-16 |
| De distribución | itch.io y GitHub | Zip de Windows que se descomprime y se ejecuta, sin instalador. Descarga: [https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl) | RNF-07 |

Nota. Elaboración propia. Puertos: `src/net/protocol.gd:11` y `src/net/lan_discovery.gd:38-40`; versión del protocolo:
`src/net/protocol.gd:10`; P2P de EOS: `src/net/transports/eos_transport.gd:1-7`; resolución y ventana:
`project.godot:38-43`; versiones: `VERSIONS.md`.

### 3.1.6 Características de los usuarios

La @tab:d4a-usuarios describe a quién va dirigido cada grupo de requisitos. Los actores de los casos de uso (apartado
3.6) salen de esta tabla.

Tabla: Tipos de usuario {#tab:d4a-usuarios}

| Usuario | Qué hace con el juego | Lo que se espera de él | Requisitos que lo atienden |
|---|---|---|---|
| Jugador local | Se une en la sala, elige color, pelea, encadena partidas y vuelve a la sala, con teclado (KB1 con ratón o KB2) o con mando | Ninguna experiencia previa; lee español. Público objetivo del GDD: grupos de 2 a 4 personas desde 12 años (estimación del equipo, apartado 2.1.1) | RF-01 a RF-11, RF-13 a RF-30, RF-32 a RF-34, RF-36 a RF-43, RF-47, RF-50 a RF-57 |
| Anfitrión | Su PC decide la partida: elige el nivel con la caja `NIVEL` y el modo del director de armas, y crea la partida en red local o por internet | Lo mismo que el jugador local. En una partida local, el propio PC es el anfitrión | RF-03, RF-31, RF-44, RF-45 |
| Jugador remoto (cliente) | Se une desde otro PC por red local, por IP o con un código de sala | Conoce la dirección IP o el código y tiene conexión de red | RF-44 a RF-46 |
| Estudiante o docente de Teoría de Decisiones | Consulta el panel F2 y la línea de probabilidad de los resultados | Conoce los métodos de la asignatura | RF-31, RF-48 |
| Probador o evaluador | Arranca con argumentos (`--quick`, `--level=N`) para ir directo a un nivel; mira la ayuda y los datos de red | Sabe usar la línea de comandos o `play.cmd` | RF-12, RF-35, RF-49 |
| Mantenedor del proyecto | Abre el proyecto en Godot 4.7.2, cambia teclas en Project Settings > Input Map y corre las pruebas | Conoce Godot y GDScript | RF-47; RNF-08 a RNF-10 |

Nota. Elaboración propia.

### 3.1.7 Restricciones

Las restricciones del acta (apartado 1.1.8) que afectan a los requisitos son estas:

- Motor: Godot 4.7.2-stable con GDScript, aunque la guía pide 4.5. Rapier 2D 0.36.0 necesita Godot 4.7 o posterior (`compatibility_minimum = 4.7`, `addons/godot-rapier2d/godot-rapier2d.gdextension:4`). La desviación y su motivo están en ADR-011.
- Física: los stickmen son ragdolls de `RigidBody2D` unidos por `PinJoint2D`; no hay `CharacterBody2D` con `move_and_slide()`. Es una decisión de diseño registrada en ADR-010. Su efecto sobre la Tabla 3 de la guía está en @tab:d4a-tabla3.
- Plataforma: solo Windows x86_64 con D3D12 (decisión C3, `docs/DECISIONS.md:11`; `export_presets.cfg:29`; `project.godot:163`).
- Técnicas: física a 120 ticks por segundo, que no se cambia; una sola escena principal (`Main`), sin `change_scene_to_*` ni `reload_current_scene` (`CLAUDE.md:52`, `:59`).
- Código: tipado estático con los avisos `untyped_declaration` y `unsafe_*` como errores (`project.godot:29-34`); reglas de arquitectura R1-R9 y formato (RNF-08, RNF-09); ningún commit en `main` sin el gate en verde (`CLAUDE.md:31`; RNF-10).
- Red: el anfitrión decide la partida y valida lo que piden los clientes, también los KO por trampas mortales; en red no hay pausa (decisión D11, `docs/DECISIONS.md:30`; RN-17).
- Recursos: el arte, los efectos de sonido y la música los genera el juego por código, sin archivos de terceros ni IA generativa (`CREDITS.md`). Las licencias del motor y las bibliotecas están en @tab:licencias.
- Equipo: grupo de 3 integrantes.

### 3.1.8 Supuestos y dependencias

Supuestos:

- El docente acepta las dos desviaciones de la guía documentadas en ADR-010 (física sin `CharacterBody2D`) y ADR-011
  (Godot 4.7.2). Si no, RF-26 y el elemento Física de la Tabla 3 quedan en duda (riesgos R-01 y R-02, @tab:riesgos).
- El gate completo (RNF-10) y las mediciones de RNF-02 se hacen en el equipo de referencia (3.3), sin otras cargas.
- La build se exporta en un PC que tiene `data/eos/credentials.cfg`: `export_presets.cfg` lo mete en el `.pck`
  (`include_filter`) y el repositorio no lo versiona (RF-45, RNF-15).
- Los jugadores tienen Windows 10 u 11 de 64 bits con una tarjeta gráfica compatible con D3D12 (RNF-07).

La @tab:d4a-dependencias lista el software del que dependen el juego y su desarrollo.

Tabla: Dependencias del producto {#tab:d4a-dependencias}

| Dependencia | Versión | Para qué | Va en la build | Requisitos que dependen de ella |
|---|---|---|---|---|
| Godot Engine (editor, consola y plantillas de exportación) | 4.7.2-stable | Motor, ejecución y exportación | Sí, como ejecutable y `.pck` | Todos; ADR-011 |
| Godot Rapier Physics 2D (appsinacup, s. f.) | 0.36.0 | Motor de física 2D del ragdoll y de los cuerpos sueltos | Sí | RF-17 a RF-30, RF-33 a RF-36; RNF-02; ADR-002 |
| EOSG, Epic Online Services para Godot (Lourenco, s. f.) | 2.3.1 | Extensión de Godot que habla con el EOS SDK | Sí | RF-45; ADR-008 |
| EOS SDK y servicio Epic Online Services (Epic Games, s. f.) | 1.19.1.2 | Login anónimo, salas con código y P2P por internet | Sí (la DLL del SDK y `xaudio2_9redist.dll`) | RF-45; RNF-15 |
| GUT: Godot Unit Test (Bitwes, s. f.) | 9.7.1 | Pruebas unitarias | No | RNF-08, RNF-10, RNF-16 |
| GDScript-formatter (GDQuest, s. f.) | 0.27.0 | Formato del código | No | RNF-09 |
| butler (itch.io, s. f.) | 15.32.0 | Subir el build a itch.io | No | RNF-07 (distribución) |

Nota. Versiones de `VERSIONS.md`; qué va en la build, de `CREDITS.md`. Si la extensión EOSG no se carga, el resto del
juego funciona y la caja `INTERNET` de la sala lo dice (RF-45).

### 3.1.9 Prioridad con el método MoSCoW

Cada requisito tiene una prioridad MoSCoW (Clegg y Barker, 1994). En este proyecto la prioridad responde a «¿qué pasa si
falta en la v2.0.0?»:

- Must: falta un elemento obligatorio de la guía (Tabla 3, sección 4 o 11.5) o la partida no se puede jugar.
- Should: el juego se juega, pero pierde una parte del diseño del GDD.
- Could: ayuda, herramienta de prueba o contenido extra.
- Won't: no se construye en la v2.0.0 (@tab:d4a-wont).

Según la guía, los Must y los Should están implementados en el build, y los Could implementados se tratan igual. Las
prioridades se asignaron después de escribir el código, a partir de la guía y del GDD, y son una estimación del
equipo. La @tab:d4a-moscow resume la prioridad y el estado de los RF y RNF.

Tabla: Requisitos por prioridad y estado en la versión 2.0.0 {#tab:d4a-moscow}

| Prioridad | RF | RF implementados | RNF |
|---|---|---|---|
| Must | 28 | 28 | 8 |
| Should | 27 | 27 | 8 |
| Could | 6 | 6 | 0 |
| Total | 61 | 61 | 16 |

Nota. Recuento de @tab:rf y @tab:rnf. Los Won't no se numeran como requisitos: están en @tab:d4a-wont.

### 3.1.10 Origen de los requisitos y cómo se obtuvieron

La columna «Origen» de @tab:rf usa cuatro tipos de fuente:

- Un apartado del GDD (capítulo 2): la mecánica, la pantalla o el recurso que describe.
- Una historia de usuario (HU-xx, apartado 3.5): la necesidad del jugador.
- La guía del docente, que actúa como interesado principal: Tabla 3 (los cinco elementos del nivel completo), sección 4 (menú principal, créditos y flujo de pantallas) y apartado 11.5 (persistencia).
- Una restricción del acta o del proyecto: el proyecto de Teoría de Decisiones, las pruebas automáticas o el plan técnico (`docs/PLAN.md`).

Las decisiones de Erick Ocampo como líder técnico (C1 a C6 y D1 a D19 de `docs/DECISIONS.md`, `docs/ESTILO.md`) llegan a
los requisitos a través del GDD.

Los requisitos se escribieron después del código. Erick Ocampo construyó el juego con ayuda de agentes de IA (Claude
Code; Anthropic, s. f.): hasta el commit `a383a78` (2026-10-26), los 170 commits de `main` son suyos, y 168 llevan la
coautoría de Claude Opus 5.5 y 2 la de Claude Fable 5.1. Los requisitos se sacaron del build: se leyeron el código, los
recursos de `data/` y el historial de git, cada dato se anotó con su archivo y su línea y cada requisito se redactó
sobre lo que el juego hace. Por eso cada criterio de aceptación lleva su fuente en el código. El registro de
identificadores del que sale este capítulo también se armó con ayuda de agentes de IA leyendo el repositorio.

En la iteración I4 entraron dos grupos de requisitos. RF-06, RF-07 y RF-11 (pausa local, reinicio de ronda y pantalla
de créditos) salen de la guía. RF-51 a RF-57 salen de las sesiones de juego de Erick Ocampo, que comparó cada sub-fase
con *Stick Fight: The Game* (Landfall Games, 2017) y pidió los cambios: golpes en todo el cuerpo, aviso de arma sin
balas, cuerpo y golpes como el original, trampas y guardianes que castigan más, agacharse y partidas encadenadas
(`docs/STATUS.md`, secciones P4 a P10).

## 3.2 Requisitos funcionales

La @tab:rf especifica los 61 RF con las columnas de la Tabla 17 de la guía del parcial final: RF-01 a RF-57 vienen de la versión 1.0.0 y conservan su ID, y RF-58 a RF-61 son nuevos en la versión 2.0.0. El criterio de aceptación da un resultado
observable en el build y, debajo, la fuente en el código. Las pruebas de cada RF están en la matriz de trazabilidad
(@tab:trazabilidad) y las historias de usuario que los originan, en @tab:hu-resumen.

Tabla: Requisitos funcionales {#tab:rf}

| ID | Nombre | Descripción («El sistema debe…») | Prioridad (MoSCoW) | Criterio de aceptación verificable | Origen | Estado |
|---|---|---|---|---|---|---|
| RF-01 | Sala de entrada y unión de jugadores | El sistema debe abrir el juego en la sala de entrada jugable (`ArenaLobby`, salas `LOCAL` y `ONLINE` unidas por una puerta), dejar que cada dispositivo una a su jugador moviéndose o pulsando un botón de juego y sacarlo al mantener Tab (KB1), Retroceso (KB2) o Back (mando) 0,7 s. | Must | Al arrancar sin argumentos se ve la sala `LOCAL`; pulsar W con KB1 crea un jugador; mantener Tab 0,7 s (`ARENA_LEAVE_HOLD_TICKS = 84`) lo quita; un quinto dispositivo se rechaza.<br>Fuente: `src/game/main.gd:218-229`; `src/input/device_join.gd:84-116`; `src/lobby/arena_lobby.gd:111-162` | GDD 2.6; HU-01; guía §4 (flujo de pantallas) | Implementado; sin cambio en 2.0.0 |
| RF-02 | Menú de la sala (menú principal del build) | El sistema debe abrir con Esc, o con Start de un mando que ya maneja a un jugador, el menú `LobbyMenu` (título `MENU`) con `Seguir`, `Opciones`, `Creditos`, `Salir de la sala`, `Cerrar la partida` o `Salir de la partida` (solo en red) y `Salir del juego`, y pedir confirmación (`No, seguir aqui` / `Si, salir`) antes de salir. | Must | En la sala, Esc abre el menú con el foco en `Seguir`; `Salir del juego` + `Si, salir` cierra el juego (`ArenaLobby._on_quit`).<br>Fuente: `src/lobby/lobby_menu.gd:37-51`, `:195` (`open`), `:283` (`_refresh_entries`); `arena_lobby.gd:1388-1389` | GDD 2.6; HU-02; guía §4 (menú principal) | Implementado; sin cambio en 2.0.0 |
| RF-03 | Elección de color y de nivel | El sistema debe dar al jugador que golpea la caja `COLOR` el siguiente color libre, y dejar que solo el anfitrión cambie el nivel con la caja `NIVEL` (golpe normal: opción siguiente; golpe fuerte: lista siguiente entre `Todos`, `En orden` y cada tema con mapas); `LevelPicker` elige al azar sin repetir el anterior, en orden, uno fijo o sin los temas `Fuera`. Encima de la caja `NIVEL` se ve el dibujo esquemático del nivel elegido (`LevelPreview`; un símbolo, como un interrogante, si es al azar), con la lista elegida arriba y la pista `GOLPE FUERTE: OTRA LISTA` abajo. | Should | Golpear `COLOR` cambia el color o muestra `NO HAY OTRO LIBRE`; un cliente que golpea `NIVEL` ve `SOLO EL ANFITRION`; con `Aleatorio` nunca se repite el nivel anterior; al pasar a un nivel fijo, el dibujo de encima de la caja cambia a ese nivel.<br>Fuente: `arena_lobby.gd:19-25`, `:159`, `:307-318`, `:990-1018`; `src/ui/level_preview.gd:1-6`; `src/game/level_picker.gd:7-15`, `:52-63` | GDD 2.5; HU-03 | Implementado; sin cambio en 2.0.0 |
| RF-04 | Inicio de la partida y cuenta atrás | El sistema debe empezar la partida cuando, con 2 o más jugadores en la sala, el % de uno llega a 50 (`ELIMINATION_PERCENT`): lo elimina (`ELIMINADO` / `EMPIEZA LA PARTIDA`), a los 500 ms pasa a `LOADING` (tope 10 s), muestra `3`, `2`, `1`, `¡YA!` en `COUNTDOWN` (3000 ms) con la entrada bloqueada y empieza `PLAYING`. En la sala, encima de la cabeza de cada jugador con más de 0 % se ve su % (`ArenaLobby._refresh_marks`). | Must | Con 2 jugadores, al llegar uno a 50 % se carga el nivel y la ronda empieza 3 s después; con 1 jugador no empieza; en la sala, un jugador golpeado muestra su % sobre la cabeza.<br>Fuente: `arena_lobby.gd:96-98`, `:103-104`, `:578-594`, `:716-721`, `:923-932`; `round_flow.gd:45-47`, `:239` (`_step_loading`); `src/ui/countdown_overlay.gd:12-17` | GDD 2.3; HU-04 | Implementado; sin cambio en 2.0.0 |
| RF-05 | Menú de la partida | El sistema debe abrir con Esc o Start en `COUNTDOWN`, `PLAYING` o `ROUND_END` el menú `MatchMenu` con `Seguir`, `Reiniciar ronda` (anfitrión o partida local; RF-07), `Opciones` y `Salir al lobby` (anfitrión o partida local) o `Salir de la partida` (cliente), con una confirmación para reiniciar y para salir (`No, seguir jugando` / `Si, reiniciar` o `Si, salir`), sobre el juego oscurecido y desenfocado (`MenuBlur`); mientras está abierto, los jugadores de ese PC no reciben entrada, y en partida local la partida queda en pausa (RF-06). | Must | En `PLAYING`, Esc abre el menú; `Salir al lobby` + `Si, salir` lleva a todos a `MATCH_END` (1 s) y a la sala, aunque las partidas se encadenen.<br>Fuente: `src/ui/match_menu.gd:43-62`, `:195` (`open`); `src/ui/menu_blur.gd:1-5`; `main.gd:432-437` (`refresh_input_gates`), `:695-705` (`_on_match_menu_leave`) | GDD 2.6; HU-05 | Implementado; sin cambio en 2.0.0 |
| RF-06 | Pausa en partida local | El sistema debe detener la partida local mientras el menú de partida (`MatchMenu`) está abierto (el árbol, con `get_tree().paused`, y la hora de la partida, con `NetManager.set_clock_frozen`) y reanudarla desde el mismo estado al cerrarlo, sin que el reloj de la ronda, las reapariciones, los enfriamientos ni las trampas salten hacia delante; el menú dice `Partida en pausa`. En partidas en red no hay pausa y el menú dice `En linea la partida no se pausa`. | Must | Partida local en `PLAYING`: con el menú abierto ningún cuerpo se mueve más de 1 px en 240 ticks y la hora de la partida no avanza; con `Seguir`, el stickman vuelve a moverse en 2 ticks; en red, el menú abierto no detiene la partida.<br>Fuente: `src/game/main.gd:679-682` (`_apply_pause`); `src/autoload/net_manager.gd` (`set_clock_frozen`); `src/ui/match_menu.gd:46-47` | Guía Tabla 3 (pausa); HU-06; ADR-013 | Implementado; sin cambio en 2.0.0 |
| RF-07 | Reiniciar ronda | El sistema debe ofrecer en el menú de partida (`MatchMenu`) del anfitrión o de una partida local la opción `Reiniciar ronda`, que, tras confirmar con `Si, reiniciar`, vuelve a cargar el mismo nivel en la misma ronda (`RoundFlow.host_restart_round`): todos los jugadores a 0 %, con las vidas completas y una cuenta atrás nueva. Un cliente no ve la opción. | Must | Con un jugador a 1 vida y 80 %, `Reiniciar ronda` + `Si, reiniciar` lo deja con 3 vidas y 0 % en el mismo nivel tras la cuenta atrás; en un cliente el menú no muestra `Reiniciar ronda`.<br>Fuente: `src/ui/match_menu.gd:49`, `:284-292` (`_refresh_entries`); `src/game/main.gd:687-689` (`_on_match_menu_restart`); `src/game/round_flow.gd:201-212` (`host_restart_round`) | Guía Tabla 3 (reinicio); HU-07; ADR-013 | Implementado; sin cambio en 2.0.0 |
| RF-08 | Resultados y fin de la partida | El sistema debe mostrar en `MATCH_END` la pantalla `ResultsOverlay` con `GANADOR` y el nombre del ganador (más la ceremonia de RF-40), `EMPATE` si no hay ganador o `FIN DE LA PARTIDA` si se cerró a mano; a los 3000 ms, empezar la partida siguiente (RF-57) o, si quedan menos de 2 jugadores, volver a la sala; tras `Salir al lobby`, volver a la sala a los 1000 ms. | Must | Tras ganar uno se ve `GANADOR` con su nombre durante 3 s; con tiempo agotado, mismas vidas y mismo %, sale `EMPATE`; tras `Salir al lobby` + `Si, salir` todos están en la sala 1 s después.<br>Fuente: `src/ui/results_overlay.gd:16-18`, `:108`, `:136`; `round_flow.gd:63-64` (`round_end_ms`, `match_end_ms`), `_can_chain`, `_enter_lobby`; `main.gd:66` (`LEAVE_MATCH_END_MS`) | GDD 2.3 y 2.6; HU-08 | Implementado; sin cambio en 2.0.0 |
| RF-09 | Opciones | El sistema debe ofrecer la pantalla `OPCIONES` (`Options`) con `Volumen general`, `Volumen de efectos`, `Volumen de musica`, `Pantalla completa`, `Sincronizacion vertical`, `Sacudida de pantalla`, `Ayuda en pantalla`, `Brillo (glow)`, `Zona muerta del mando`, `Calibrar mando`, `Controles` y `Volver`, más el campo `Nombre` y el selector `Director de armas (anfitrion)`; cada cambio se aplica al momento y se guarda al salir. | Must | Bajar `Volumen de musica` de 70 a 65 cambia el bus `Music` en el acto; tras `Volver` y reiniciar el juego sigue en 65.<br>Fuente: `src/ui/options.gd:24-51`, `:70-77`, `:296-323`; `src/core/settings.gd:63-73` | GDD 2.6; HU-09, HU-30 | Implementado; sin cambio en 2.0.0 |
| RF-10 | Pantalla de controles | El sistema debe mostrar desde Opciones la tabla de solo lectura `CONTROLES` (`ControlsScreen`) con columnas `Teclado 1 + raton`, `Teclado 2` y `Mando` y filas `Mover`, `Apuntar`, `Saltar`, `Atacar`, `Bloquear`, `Lanzar`, `Habilidad` y `Menu`, con las teclas del Input Map, y debajo la nota `Agacharse: abajo`, `Bajar de una plataforma: abajo + saltar` y `Golpe fuerte: mantener atacar y soltar`. | Should | Cada celda nombra la tecla que lee el proveedor de entrada; la tabla se cierra con `Volver`, Esc o B.<br>Fuente: `src/ui/controls_screen.gd:25-97` | GDD 2.6; HU-10, HU-46 | Implementado; modificado en 2.0.0 (iconos de Kenney en cada celda, RF-61) |
| RF-11 | Pantalla de créditos | El sistema debe tener en el menú de la sala `LobbyMenu`, que es el menú principal del build, un botón `Creditos` (debajo de `Opciones`) que abra la pantalla fija `CREDITOS` (`CreditsScreen`) con el equipo (3 integrantes y su rol), el motor y las bibliotecas que van en la build con su licencia (Godot Engine, Godot Rapier Physics 2D, Rapier y Salva, EOSG, EOS SDK y `xaudio2_9redist.dll`), la fuente Open Sans, la declaración de los recursos hechos por código y el uso de IA en el desarrollo; y el zip debe llevar los textos de licencia en la carpeta `licenses`. | Must | Desde `LobbyMenu`, con teclado o con mando, `Creditos` abre la pantalla con sus cinco apartados y todo el texto cabe en pantalla; `Volver`, Enter, Esc o B vuelven al menú.<br>Fuente: `src/ui/credits_screen.gd:19-46`; `src/lobby/lobby_menu.gd:40`, `:414` (`_on_credits`); `tools/export.ps1:115-118` | Guía §4 y 9.7 (atribución); HU-11 | Implementado; modificado en 2.0.0 (créditos de Anton, Barlow y Kenney) |
| RF-12 | Arranque por argumentos y menú clásico | El sistema debe aceptar `--host [--port=N] [--bind=IP]`, `--join=IP [--port=N]`, `--quick[=N]`, `--level=N`, `--no-intro` y `--classic-menu`, y además `--stocks=N` y `--time-limit=S` (vidas y límite de la ronda), `--director=<modo>` (modo del director de armas), `--level-seed=N` (semilla de la rotación), `--dev` (añade el nivel de prueba 0 al selector), `--settings-file=<ruta>`, `--net-sim=<lag>,<jitter>,<pérdida>` (simulador de mala red) y `--sfx-demo` (reproduce los efectos con su nombre en pantalla); `--classic-menu` abre `MainMenu` (`Jugar en este PC`, `Crear partida`, `Unirse por IP`, `Opciones`, `Salir`) y el lobby de paneles `Lobby` (empezar con F5 o Y; habilidades sí o no con H o LB). | Could | `play.cmd --quick=2 --level=160` entra directo en una partida en el mapa 160; `play.cmd --classic-menu` muestra `MainMenu`.<br>Fuente: `main.gd:10-18`, `:72-74`, `:208` (`start_from_args`); `device_join.gd:19-24`; `match_referee.gd:71-72`; `weapon_director_node.gd:35`; `lobby_options.gd:28`, `:50`; `settings.gd:34`; `net_manager.gd:513-521`; `sfx_player.gd:68`; `play.cmd:4-6`; `docs/STATUS.md` (L7) | Restricción (pruebas, `host.cmd`/`join.cmd`); HU-50 | Implementado; sin cambio en 2.0.0 |
| RF-13 | Porcentaje de daño y knockback | El sistema debe sumar el daño de cada golpe confirmado al % de la víctima (en décimas, desde 0 en cada vida, tope 999,9 %) y lanzarla con la fórmula de `Knockback.compute`, que crece con el %, o solo sacudirla (flinch) si el knockback es menor de 30. | Must | Cinco jabs de 5 % dejan a la víctima en 25,0 %; un jab a 0 % no la lanza; el mismo golpe a más % la lanza más lejos.<br>Fuente: `src/combat/knockback.gd:5-16`, `:45-55`; `match_state.gd:10-14`; `combat_authority.gd:654-670` | GDD 2.3; HU-12 | Implementado; sin cambio en 2.0.0 |
| RF-14 | Vidas, KO y reaparición | El sistema debe dar 3 vidas a cada jugador, quitarle una cuando su cadera sale de la zona de muerte (`Level.blast_rect`) y hacerlo reaparecer a los 1500 ms en el punto de aparición más alejado de los demás, con 0 % y 2000 ms de invencibilidad (parpadeo `InvincibleBlink`); sin vidas queda `ELIMINADO` hasta la ronda siguiente. | Must | Un jugador que cae por abajo pierde una vida (suena `ko`), reaparece 1,5 s después parpadeando y los golpes no le suman % durante 2 s.<br>Fuente: `src/core/match_rules.gd:14-26`, `:101-119`; `src/game/match_referee.gd:201-222`, `:446-472` | GDD 2.3; HU-13 | Implementado; sin cambio en 2.0.0 |
| RF-15 | Victoria, derrota y empate | El sistema debe terminar la ronda cuando queda un solo jugador con vidas (gana ese, tras `END_PAUSE_MS` = 700 ms con cámara lenta) o al agotarse el límite de 300 s (gana quien tenga más vidas y, a igualdad, menos %; si empatan en las dos cosas, nadie), y anunciar `ROUND_END` con el texto `FIN DE RONDA` (2,4 s, `CountdownOverlay`). | Must | Con 2 jugadores, el que conserva vidas sale como `GANADOR`; con el reloj a 0:00, mismas vidas y mismo %, sale `EMPATE`; al cerrarse la ronda se lee `FIN DE RONDA`.<br>Fuente: `match_rules.gd:8-12`, `:45-89`; `match_referee.gd:359-400`; `countdown_overlay.gd:13-15` | GDD 2.3; HU-08, HU-14; guía Tabla 3 (victoria y derrota) | Implementado; sin cambio en 2.0.0 |
| RF-16 | HUD de la partida | El sistema debe mostrar en `COUNTDOWN`, `PLAYING` y `ROUND_END` un panel por jugador abajo (color, nombre, un punto por vida, % con un decimal que va de blanco a rojo oscuro y salta al cambiar, `ELIMINADO` sin vidas, línea de enfriamiento de la habilidad, munición del arma) y el reloj `m:ss` arriba, en rojo y parpadeando los últimos 10 s; en el mundo, un arco sobre la cabeza de los jugadores de este PC que se cierra mientras la habilidad se recupera (`AbilityCooldownView`). | Must | Al recibir un golpe el % del panel cambia en el acto; a 10 s del final el reloj parpadea en rojo; tras usar la habilidad se ve el arco sobre la cabeza.<br>Fuente: `src/ui/hud.gd:1-15`, `:36-61`, `:91-108`, `:383-386`; `src/abilities/ability_hud_view.gd:1-10`; `src/abilities/ability_cooldown_view.gd:1-6`; `src/weapons/ammo_hud.gd:1-7` | GDD 2.6; HU-15; guía Tabla 3 (HUD) | Implementado; sin cambio en 2.0.0 |
| RF-17 | Correr, saltar y bajar de plataformas | El sistema debe mover al stickman a hasta 420 px/s, saltar desde el suelo a 652 px/s con margen de coyote (12 ticks) y pulsación guardada (18 ticks), y bajar de una plataforma atravesable con abajo + saltar (`Jump.Action.DROP`, 42 ticks). | Must | Saltar justo después de dejar un borde sigue siendo salto desde el suelo; abajo + saltar sobre una plataforma atravesable la atraviesa.<br>Fuente: `data/stickman_config.tres:50-59`; `src/stickman/jump.gd:11-16`, `:30-62` | GDD 2.3; HU-16 | Implementado; sin cambio en 2.0.0 |
| RF-18 | Doble salto | El sistema debe permitir un salto en el aire por vuelo (`air_jumps = 1`, `air_jump_speed` 560 px/s, `Jump.Action.AIR_JUMP`) con la misma acción de saltar (`kb1_jump`, `kb2_jump` o A), que se recarga al tocar el suelo. | Must | En el aire, la primera pulsación de saltar sube (suena `air_jump`); la segunda no hace nada hasta aterrizar.<br>Fuente: `data/stickman_config.tres:51-52`; `jump.gd:8`; `src/fx/sfx_player.gd:504-505` | GDD 2.4 (movimiento especial); HU-17; guía Tabla 3 | Implementado; sin cambio en 2.0.0 |
| RF-19 | Jab y golpe fuerte cargado | El sistema debe lanzar el ataque al soltar `attack`: el `Jab` (5 %, enfriamiento 36 ticks) si se mantuvo menos de 36 ticks (0,30 s) y el `Golpe fuerte` (13 %, enfriamiento 72 ticks) si se mantuvo 36 ticks o más, con pose de carga desde 12 ticks y el brazo brillando (`ChargeGlow`). | Must | Un toque de clic izquierdo suma 5 %; mantener 0,3 s y soltar suma 13 % y lanza más lejos.<br>Fuente: `data/attacks/jab.tres`, `strong_punch.tres`; `src/stickman/attack_controller.gd:6-58`, `:106-131`, `:401-404` | GDD 2.4 (ataque cargado); HU-18; guía Tabla 3 | Implementado; sin cambio en 2.0.0 |
| RF-20 | Escudo | El sistema debe levantar el escudo hacia donde se apunta al pulsar `block` (2 ticks), mantenerlo hasta 120 ticks con 120 ticks de enfriamiento y, ante un golpe de frente (cubre 100° a cada lado), anularlo sin cambiar el % (`PARRIED`), dejar al atacante 60 ticks sin atacar y devolver los disparos (`REFLECTED`). | Should | Un jab de frente contra el escudo levantado no suma %; el mismo jab por la espalda sí.<br>Fuente: `data/shield.tres`; `src/stickman/shield_controller.gd:7-21`, `:42-62`; `combat_authority.gd:33-37`; `weapon_authority.gd:51-54` | GDD 2.3; HU-19 | Implementado; sin cambio en 2.0.0 |
| RF-21 | Apuntado | El sistema debe dirigir golpes, escudo, habilidades y armas: KB1 con el ratón (del torso al cursor, en coordenadas del mundo), KB2 y KB1 sin ratón hacia la última dirección de movimiento, y el mando con el stick derecho. | Should | Con KB1 y el cursor encima del jugador, el golpe sale hacia arriba.<br>Fuente: `src/input/input_router.gd:15-20`, `:40`; `keyboard_input_provider.gd:9-10`, `:120-122`; `gamepad_input_provider.gd:6`, `:45-49` | GDD 2.3; HU-20 | Implementado; sin cambio en 2.0.0 |
| RF-22 | Embestida (rojo) | El sistema debe dar al jugador rojo la habilidad `Embestida` (`AbilityDash`) con la acción de habilidad (Q, N o Y): arranque horizontal hacia el lado apuntado durante 24 ticks a 1250 px/s en el suelo (875 en el aire) que golpea a quien pilla delante (10 %), con 600 ticks (5 s) de enfriamiento, solo en `PLAYING`. | Must | Rojo pulsa Q: avanza de golpe y quien está delante suma 10 %; otra pulsación antes de 5 s no hace nada.<br>Fuente: `data/abilities/dash.tres`, `dash_attack.tres`; `src/abilities/ability_dash.gd:3-19`; `ability_controller.gd:284-316`; `ability_authority.gd:144-145` | GDD 2.4 (dash); HU-21; guía Tabla 3 | Implementado; sin cambio en 2.0.0 |
| RF-23 | Blink (amarillo) | El sistema debe dar al jugador amarillo `Blink` (`AbilityBlink`): teletransporte instantáneo de hasta 200 px hacia donde se apunta, sin atravesar sólidos ni salir de la zona de muerte, con 720 ticks (6 s) de enfriamiento; no golpea. | Should | Amarillo apunta a una pared cercana: aparece justo antes de ella, nunca dentro.<br>Fuente: `data/abilities/blink.tres`; `ability_blink.gd:3-19`, `:44-68` | GDD 2.4; HU-22 | Implementado; sin cambio en 2.0.0 |
| RF-24 | Pisotón (verde) | El sistema debe dar al jugador verde `Pisoton` (`AbilityStomp`): solo en el aire con más de 76 px de suelo bajo la cadera, picado a 1500 px/s y onda de radio 150 al aterrizar (8 %), con 840 ticks (7 s) de enfriamiento. | Should | En el suelo la habilidad no hace nada; en el aire cae en picado y la onda da a quien está cerca.<br>Fuente: `data/abilities/stomp.tres`, `stomp_attack.tres`; `ability_stomp.gd:3-23`, `:49-56` | GDD 2.4; HU-23 | Implementado; sin cambio en 2.0.0 |
| RF-25 | Onda de choque (azul) | El sistema debe dar al jugador azul `Onda de choque` (`AbilityShockwave`): empujón instantáneo en un cono de 170 px y 35° hacia donde se apunta (5 %, `base_knockback` 114), con 960 ticks (8 s) de enfriamiento. | Should | Un rival dentro del cono suma 5,0 % y sale despedido; uno detrás de Azul no recibe nada.<br>Fuente: `data/abilities/shockwave.tres`, `shockwave_attack.tres`; `ability_shockwave.gd:3-15` | GDD 2.4; HU-24 | Implementado; sin cambio en 2.0.0 |
| RF-26 | Ragdoll activo y física | El sistema debe simular cada stickman como un ragdoll activo de 11 `Segment` (`RigidBody2D`) unidos por 10 `PinJoint2D`, con músculos, sobre `Rapier2D` a 120 ticks/s; las armas sueltas son cuerpos rígidos (`LooseWeapon`) y las capas de colisión tienen nombre (`world_solid` … `hazard`). | Must | El stickman construido tiene 11 cuerpos y 10 juntas; lanzado a 2600 px/s contra una pared, ninguna articulación se separa más de 6 px. No hay `CharacterBody2D` (ADR-010).<br>Fuente: `src/stickman/stickman.gd:3`; `segment.gd:2`; `stickman_builder.gd:50-60`; `project.godot:140-159`; ADR-002, ADR-003 | GDD 2.3; HU-25; guía Tabla 3 (Física) | Implementado; sin cambio en 2.0.0 |
| RF-27 | Caída, recogida y lanzamiento de armas | El sistema debe dejar caer armas solo en `PLAYING` (la primera a los 8 s y luego cada 8-12 s, como mucho 3 sueltas), dársela a quien la toca sin llevar arma (gana la primera petición válida), soltarla al perder la vida y lanzarla con `throw` hacia donde se apunta (daña al primero que toca: 9 %, la `Espada` 14 %); un arma suelta que sale de la zona de muerte desaparece (`GoneReason.OUT_OF_BOUNDS`). | Must | A los 8 s de ronda cae un arma; el primero que la toca la lleva (suena `weapon_pick`); con F sale volando y a quien golpea le suma 9 %.<br>Fuente: `src/weapons/weapon_spawner.gd:1-22`; `weapon_authority.gd:16-37`, `:140`; `weapon_data.gd`; `weapon_messages.gd:41-43` | GDD 2.3 (recursos); HU-26; guía Tabla 3 (recolección) | Implementado; sin cambio en 2.0.0 |
| RF-28 | Armas de fuego | El sistema debe ofrecer 14 armas `HITSCAN` (`Pistola`, `Uzi`, `Escopeta`, `Sniper`, `Revolver`, `Desert Eagle`, `AK-47`, `M1`, `Escopeta militar`, `M16`, `Pistola dorada`, `Minigun`, `Laser`, `Bouncer`) con la munición, daño, cadencia y retroceso de `data/weapons/*.tres`; sin balas suenan en seco y solo se pueden lanzar. | Should | La `Pistola` dispara 15 balas de 6 % separadas al menos 0,25 s; con el cargador vacío suena `pistol_click`.<br>Fuente: `src/core/content_db.gd:92-110`; `weapon_data.gd:18-25`; `data/weapons/pistol.tres` | GDD 2.3; HU-27 | Implementado; sin cambio en 2.0.0 |
| RF-29 | Armas cuerpo a cuerpo | El sistema debe ofrecer `Espada` (ataque `Espadazo`, 12 %, alcance 90 px) y `Lanza` (ataque `Lanzazo`, 8 %, alcance 140 px): atacar con ellas en la mano da su ataque propio en vez del puñetazo. | Should | Con la `Lanza` en la mano, un rival a 125 px recibe el golpe; con la `Espada`, no.<br>Fuente: `data/weapons/sword.tres`, `spear.tres`; `data/attacks/sword_slash.tres`, `spear_thrust.tres`; `combat_authority.gd:75-76`; `tools/gate.ps1:237` | GDD 2.3; HU-28 | Implementado; sin cambio en 2.0.0 |
| RF-30 | Lanzadores | El sistema debe ofrecer `Lanzacohetes` (cohete a 1300 px/s que explota al contacto, radio 170), `Lanzagranadas` (granada que rebota y explota a los 180 ticks, radio 180) y `Propulsor` (se pega y empuja, radio 70); la explosión daña y empuja según la distancia, también al que dispara. | Should | Una granada explota a los 180 ± 2 ticks y daña más cerca del centro.<br>Fuente: `data/weapons/rocket_launcher.tres`, `grenade_launcher.tres`, `thruster.tres`; `tools/gate.ps1:290-298` | GDD 2.3; HU-29 | Implementado; sin cambio en 2.0.0 |
| RF-31 | Director de armas | El sistema debe decidir en el anfitrión qué arma cae y en qué zona con `WeaponDirector.decide` (matriz de pagos arma × zona con 4 estados de la partida), según el modo elegido en Opciones (`Azar`, `Bayes` por defecto, `Wald`, `Maximax`, `Hurwicz`, `Savage`, `Laplace`, `Posibilidad`), y mostrar la última decisión en la página 5 del panel F2. | Should | Con cada modo, el director elige lo mismo que el ejemplo resuelto a mano; el modo se guarda en `settings.cfg` (`weapon_director`, defecto 1).<br>Fuente: `src/weapons/weapon_director.gd:1-41`, `:166`; `weapon_director_node.gd:1-22`, `:125`; `settings.gd:96-101` | Restricción (proyecto de Teoría de Decisiones, `docs/HANDOFF.md:11-12`); HU-30 | Implementado; sin cambio en 2.0.0 |
| RF-32 | Niveles y rotación | El sistema debe ofrecer 60 niveles jugables: 5 escenas del tema `Clasico` (`level_01.tscn` … `level_05.tscn`) y 55 mapas `LevelDef` de los temas `Bosque`, `Fabrica`, `Castillo`, `Laser`, `Lava`, `Halloween` y `Jefes`, cada uno con zona de muerte y 4 puntos de aparición, cargados por `LevelLoader` dentro de `World/LevelSlot` sin cambiar de escena. El nivel completo de la Tabla 3 es el mapa 160 `La puerta del castillo`. | Must | Los 55 mapas del catálogo cargan sin problemas y pasan `Level.validate()` y `LevelAudit`; cada nivel carga en 50 ms o menos.<br>Fuente: `src/levels/level_loader.gd:3-49`, `:99-106`, `:137-198`; `level_catalog.gd:85-90` | GDD 2.5; HU-31; guía §4 (nivel completo) | Implementado; sin cambio en 2.0.0 |
| RF-33 | Trampas | El sistema debe ofrecer `Pinchos` (35 %), `Sierra` (30 %, vaivén de 4000 ms), `Lava`, `Laser` (ciclo apagado 2200, aviso 800 y encendido 1000 ms) y cajas rompibles (sólidas, sin daño, aguante 20). La lava y el láser matan al tocarlos: el PC de la víctima avisa del toque, el anfitrión decide el KO (causa `TRAP`, acreditado como cualquier KO) y el escudo no salva. Los pinchos y la sierra suman % y lanzan como un golpe sin atacante, con el aturdimiento topado en 36 ticks. | Must | En el nivel 4 (`El puente`), tocar los pinchos suma exactamente 35,0 % y lanza; la misma trampa no vuelve a dañar al mismo jugador antes de 0,5 s; en el nivel 5 (`Islotes`), tocar la lava cuesta una vida.<br>Fuente: `data/traps/*.tres`; `src/levels/traps/trap.gd:1-5`, `:28-38` (`MAX_HITSTUN_TICKS`, `LETHAL_KINDS`); `trap_laser.gd:18-21`; `trap_crate.gd`; `src/game/match_referee.gd:291-296` (`host_trap_ko`) | GDD 2.5; HU-32, HU-56; guía Tabla 3 (obstáculos); ADR-014 | Implementado; sin cambio en 2.0.0 |
| RF-34 | Mecánicas de mapa | El sistema debe ofrecer plataformas móviles, ascensores y giratorias (`MechPlatform`), cintas (`MechConveyor`), plataformas fantasma (`MechGhost`: `solid`, `warning`, `gone`), paredes que aplastan (`MechCrusher`: avisan con dientes rojos que tiemblan y el hueco en rojo, y matan a quien pillan), pilares que se hunden (`MechPillar`), láser de barrido (`MechSweepLaser`, mata al tocarlo) y péndulo con bola de pinchos (`MechPendulum`, 40 %). | Should | En `Paso en falso` la plataforma fantasma parpadea antes de desaparecer y quien está encima cae; quien queda entre las paredes cuando se cierran pierde una vida.<br>Fuente: `src/levels/mechanics/mech_*.gd`; `mech_crusher.gd:3-5`; `data/traps/pendulum.tres`; `trap.gd` (`LETHAL_KINDS`) | GDD 2.5; HU-33, HU-56; ADR-014 | Implementado; sin cambio en 2.0.0 |
| RF-35 | Mecánicas físicas y niveles de prueba | El sistema debe ofrecer cajas físicas (`MechBoxes`), barriles explosivos (`MechBarrel`), hielo rompible (`MechIce`), cadenas (`MechChain`) y plataforma colgada (`MechHang`) en el nivel de prueba 201 (`Mecanicas 2 (prueba)`), al que solo se llega con `--level=201`; y los otros dos niveles de prueba: 0 (`Nivel de prueba`, el de `--quick` sin `--level`; en el selector solo con `--dev`) y 200 (`Mecanicas (prueba)`, con las mecánicas de RF-34; solo con `--level=200`). Ninguno entra en la rotación. | Could | `play.cmd --quick --level=201`: un barril encendido explota a su hora y enciende al cercano; `--level=200` carga `Mecanicas (prueba)`.<br>Fuente: `level_loader.gd:33-49`; `level_test.tscn:14`; `level_mech.tscn:29`; `level_mech2.tscn:32`; `lobby_options.gd:50`; `main.gd:18`; `mech_barrel.gd:3-13`; `docs/HANDOFF.md:65-67` | GDD 2.5; HU-34 | Implementado (piezas físicas solo en el nivel 201); sin cambio en 2.0.0 |
| RF-36 | Guardianes del trono (jefes) | El sistema debe ofrecer cuatro guardianes con patrón propio (`BossDoorkeeper` "el Portero" en el mapa 160, `BossArmour` "la Armadura Vacia" en 161, `BossJester` "el Bufon" en 162, `BossThrone` "el Trono" en 163) que avisan, marcan en rojo lo que van a alcanzar y atacan a todos (30, 26, 25 y 28 %; sacan del nivel desde un 75 % aproximado y nunca con menos del 30 %); los golpes de 8 o más de daño, las balas y las explosiones (×2) les quitan aguante (60) y a 0 quedan mareados 3000 ms sin atacar; no tienen vida ni son sólidos. Sus fases y su ataque nuevo son RF-55. | Must | En 160, el Portero levanta los brazos 800 ms antes del golpe y sus ondas dan 30 % a quien no salta; cinco golpes fuertes (60 → 47 → 34 → 21 → 8 → 0) lo marean y mareado no daña.<br>Fuente: `src/levels/mechanics/mech_boss.gd:1-24`; `mech_guardian.gd:15-20`; `boss_doorkeeper.gd`; `data/traps/boss_*.tres`; `prop_authority.gd` (`host_damage`, `host_wake_bosses`) | GDD 2.2 y 2.5; HU-35; guía Tabla 3 (enemigos con comportamiento propio) | Implementado; sin cambio en 2.0.0 |
| RF-37 | Música | El sistema debe reproducir por `Main/MusicPlayer` (un `AudioStreamPlayer` `Voice` en el bus `Music`) la pista `lobby` en `LOBBY` (sala y menús) y en `MATCH_END`, la pista `play` en `PLAYING` y silencio en `LOADING`, `COUNTDOWN` y `ROUND_END`, con fundidos de 0,8 s de salida y 1,5 s de entrada. | Must | En la sala suena `lobby`; al empezar la ronda cambia a `play` con un fundido.<br>Fuente: `src/fx/music_player.gd:3-4`, `:26-27`, `:76-82`; `music_synth.gd:6-12` | GDD 2.7; HU-36; guía Tabla 3 (música) | Implementado; sin cambio en 2.0.0 |
| RF-38 | Efectos de sonido por acción | El sistema debe reproducir por `Main/SfxPlayer` (12 `AudioStreamPlayer` `Voice0` … `Voice11` en el bus `SFX`) un efecto por acción: salto (`jump`, `air_jump`), aterrizaje (`land`), golpe (`punch_whoosh`, `sword_swing`, `spear_thrust`, `hit_light`, `hit_heavy`), recolección (`weapon_pick`), daño de trampas y guardianes (`trap_*`), cambio de fase de un guardián (`trap_boss_roar`), KO (`ko`), reaparición (`respawn`), fin de ronda (`round_end`), cuenta atrás (`countdown_beep`, `go`), disparos, explosiones, habilidades (`ability_*`) e interfaz (`ui_move`, `ui_accept`, `ui_back`): 60 efectos. | Must | Saltar suena `jump`, recoger un arma suena `weapon_pick` y perder una vida suena `ko`.<br>Fuente: `sfx_player.gd:135`, `:504-505`; `sfx_library.gd:7-22`; `sfx_guns.gd:24-50`; `sfx_traps.gd:24-36`; `src/abilities/ability_sfx.gd:8-11` | GDD 2.7; HU-37; guía Tabla 3 (efectos) | Implementado; sin cambio en 2.0.0 |
| RF-39 | Introducción muda | El sistema debe mostrar la primera vez que se abre el juego (`progress/intro_seen = 0`) la introducción `IntroOverlay` (16 s de escena, sin más texto que el título `SUPER STICK BRAWL`, con sonido), que plantea el conflicto (cae la corona y empieza la pelea); se salta con cualquier tecla o botón y no vuelve a salir (`intro_seen = 1`). | Must | Primer arranque: sale la intro; una tecla la cierra; al abrir otra vez el juego no sale.<br>Fuente: `src/ui/intro_overlay.gd:1-21`, `:687-721`; `arena_lobby.gd:91`, `:429-454` | GDD 2.2; HU-38; guía Tabla 3 (historia: inicio) | Implementado; modificado en 2.0.0 (termina con el logo dibujado, RF-60) |
| RF-40 | Ceremonia y corona del ganador | El sistema debe cerrar cada partida con ganador con la ceremonia `CrownCeremony` (2,4 s dentro de `ResultsOverlay`: el ganador se pone la corona y lo celebra, los demás quedan tirados) y llevar la corona (`Crown`) sobre la cabeza del ganador de la partida anterior, en la sala y en la partida siguiente. | Must | Tras ganar, el ganador se pone la corona en la ceremonia y la lleva en la sala; con `EMPATE` no hay ceremonia ni corona.<br>Fuente: `src/fx/crown_ceremony.gd:1-13`, `:37-52`; `results_overlay.gd:110-118`, `:179-191`; `match_state.gd:24-26`; `match_referee.gd:507-512` | GDD 2.2; HU-39; guía Tabla 3 (historia: cierre) | Implementado; sin cambio en 2.0.0 |
| RF-41 | Narrativa ambiental | El sistema debe mostrar en la pared de la sala local el mural en bucle `CrownLoop` (9 s, mudo) y, detrás de cada mapa de un tema, el dibujo tenue `ThemeStory` del viaje de la corona (Bosque, Fábrica, Láser, Lava, Halloween, Castillo, Jefes). | Should | En la sala local se ve el mural; en un mapa de `Lava` se ve al fondo la corona derretida.<br>Fuente: `src/lobby/crown_loop.gd:1-14`; `src/fx/theme_story.gd:3-29`; `arena_lobby.gd:319-326` | GDD 2.2; HU-40 | Implementado; sin cambio en 2.0.0 |
| RF-42 | Final oculto | El sistema debe mostrar el final `EndingOverlay` (15 s, mudo) la primera vez que se vuelve a la sala después de la décima victoria de un jugador de este PC (`LoreProgress.WINS_FOR_ENDING = 10`), guardarlo como visto (`ending_seen`) y dejar en la sala local una corona sin rótulo que lo repite al golpearla. | Could | Con `wins = 9` en `settings.cfg`, ganar una partida y volver a la sala con `Salir al lobby` muestra el final; después, golpear la corona sin rótulo lo repite.<br>Fuente: `src/lobby/lore_progress.gd:1-59`; `src/ui/ending_overlay.gd:1-18`; `arena_lobby.gd:469-503` | GDD 2.2; HU-41 | Implementado; sin cambio en 2.0.0 |
| RF-43 | Persistencia de ajustes y progreso | El sistema debe guardar los ajustes, el reposo de los mandos, el nombre y el progreso del lore en `user://settings.cfg` (`ConfigFile`, `[meta] version = 1`, secciones `audio`, `video`, `game`, `input`, `pad_rest`, `player`, `progress`), leerlo al arrancar (`Settings.boot`) y usar los valores por defecto si falta o está roto. | Must | Cambiar un volumen, salir de Opciones y reiniciar conserva el valor; un archivo con basura binaria arranca con los valores por defecto.<br>Fuente: `src/core/settings.gd:27-110`, `:144-199`, `:358-446`; `project.godot:17-18` | GDD 2.6; HU-09; guía 11.5 | Implementado; sin cambio en 2.0.0 |
| RF-44 | Red local e IP | El sistema debe permitir crear una partida en la red local (caja `CREAR PARTIDA`: este PC hostea y se anuncia), buscarla (caja `BUSCAR PARTIDA`, 4 s) y unirse por dirección y puerto (caja `UNIRSE POR IP`, `JoinOverlay` con `Direccion` y `Puerto`, por defecto 24565), con el anfitrión como autoridad y hasta 4 jugadores en total. | Should | Dos PC en la misma red: uno entra en `CREAR PARTIDA`, el otro en `BUSCAR PARTIDA`, se une y juegan la misma partida.<br>Fuente: `arena_lobby.gd:32-42`, `:1038`, `:1259`, `:1288`; `src/net/lan_discovery.gd:1-40`; `protocol.gd:11`, `:23` | GDD 2.1; HU-42 | Implementado; sin cambio en 2.0.0 |
| RF-45 | Internet con EOS | El sistema debe permitir jugar por internet con Epic Online Services: la caja `INTERNET` abre `CodeOverlay` (`Crear partida` muestra un código; `Unirse` con un código de 6 letras y números) sin enviar la IP; si la extensión EOS no está cargada, la caja dice `SIN EOS` / `EN ESTA BUILD`. | Should | Un PC crea la sala y muestra el código; otro PC en otra red escribe el código y se une.<br>Fuente: `arena_lobby.gd:138-146`, `:1054-1063`; `src/lobby/code_overlay.gd:1-30`; `src/net/transports/eos_room.gd:20-37`; ADR-008 | GDD 2.1; HU-43 | Implementado; sin cambio en 2.0.0 |
| RF-46 | Fin de sesión y desconexiones | El sistema debe marcar "sin señal" a un jugador remoto callado 2000 ms, darlo por caído a los 4000 ms y, si la sesión termina sin pedirlo (el anfitrión cierra, otra versión, partida ya empezada, carga lenta, expulsado), devolver al jugador a su sala local con el motivo (`HAS VUELTO A TU SALA`); si un cliente se va a mitad de partida, sus jugadores desaparecen y la partida sigue. | Should | Al cerrar el anfitrión, el cliente vuelve a su sala con `EL ANFITRION CERRO LA PARTIDA`; un cliente con otra versión del protocolo no entra.<br>Fuente: `src/net/silence_watch.gd:17-20`; `src/fx/connection_marks.gd:1-4`; `arena_lobby.gd:156`, `:164-171`, `:672-685`; `net_manager.gd:63-72` | GDD 2.3; HU-44 | Implementado; sin cambio en 2.0.0 |
| RF-47 | Dispositivos de entrada e Input Map | El sistema debe aceptar hasta 2 teclados por PC, leídos por tecla física de las acciones del Input Map `kb1_move_left`, `kb1_move_right`, `kb1_move_up`, `kb1_move_down`, `kb1_jump`, `kb1_attack`, `kb1_block`, `kb1_ability`, `kb1_throw` y las mismas con `kb2_` (KB1: A, D, W, S, W o Espacio, clic izquierdo, clic derecho, Q, F; KB2: flechas, flecha arriba o Ctrl, C, V, N, B), y mandos (stick izquierdo o cruceta, stick derecho, A saltar, X atacar, B bloquear, Y habilidad, RB lanzar) con zona muerta ajustable y calibración del reposo; si un mando se desconecta, su jugador se da de baja. | Must | Las 18 acciones existen en Project Settings > Input Map con esas teclas; KB1 y KB2 mueven a dos jugadores a la vez sin mezclarse; un mando con desvío no mueve al jugador tras calibrar; al desconectar un mando solo sale su jugador.<br>Fuente: `project.godot:45-138`; `src/input/keyboard_input_provider.gd:1-53`, `:82-107`; `gamepad_input_provider.gd:5-21`; `src/input/pad_calibration.gd`; `device_join.gd:26-28` | GDD 2.3 (controles); HU-45, HU-46; guía Tabla 3 (acción en el Input Map) | Implementado; sin cambio en 2.0.0 |
| RF-48 | Panel de análisis F2 | El sistema debe abrir con F2, en cualquier pantalla, el panel `AnalysisPanel` de 5 páginas (cadenas de Markov de las acciones, probabilidad de victoria, juego de suma cero atacar/cubrirse/esperar, criterios de decisión de cada finalista, última decisión del director de armas), pasar de página con cada pulsación y cerrarlo tras la última, sin parar la partida; y mostrar en `ResultsOverlay`, bajo el nombre del ganador, una línea con la probabilidad de victoria estimada antes del último KO (`DecisionTracker.get_results_line`, `SHOW_ODDS = true`). | Should | Cinco pulsaciones de F2 recorren las 5 páginas y la sexta cierra; la partida sigue; en resultados con ganador y algún KO sale la línea de probabilidad.<br>Fuente: `src/ui/analysis_panel.gd:1-14`, `:43`, `:140-141`; `src/input/debug_input.gd:24-25`; `src/ui/results_overlay.gd:10-12`, `:32`; `docs/DECISIONES.md:17-28` | Restricción (Teoría de Decisiones); HU-47 | Implementado; sin cambio en 2.0.0 |
| RF-49 | Ayuda en pantalla y datos de red | El sistema debe mostrar en partida, si `Ayuda en pantalla` = `Si`, el texto de controles `PLAYER_HELP` y los avisos cortos (`DebugOverlay`), y con F3 los datos de red (`NetDebugOverlay`: modo, ping, subida, estado de cada títere); las teclas de prueba K, R, F6 y F7 solo funcionan en builds de depuración. | Could | Con la ayuda activada se ve el texto de controles arriba a la izquierda; F3 muestra `local (sin red)` en una partida local; en el exportado K no hace nada.<br>Fuente: `src/ui/debug_overlay.gd:7-24`, `:71-76`; `src/ui/net_debug_overlay.gd:1-19`; `debug_input.gd:21-35`; commit `cc0e5b3` | GDD 2.6; HU-48 | Implementado; sin cambio en 2.0.0 |
| RF-50 | Respuesta visual y cámara | El sistema debe encuadrar a todos los jugadores con la cámara de grupo (`CameraRig`), dar respuesta a cada golpe (chispas, pausa de golpe visual, destello y sacudida regulada por `Sacudida de pantalla`), aplicar cámara lenta solo al KO que decide la partida (escala mínima 0,3, `GameFeel`) y hacer parpadear al invencible (`InvincibleBlink`). | Should | Con 4 jugadores en las esquinas del nivel, los 4 quedan a la vista con margen; solo el último KO de la partida activa la cámara lenta.<br>Fuente: `src/game/camera_rig.gd`; `src/fx/hit_feel.gd:9-38`; `src/autoload/game_feel.gd:1-7`; `data/slow_motion.tres` | GDD 2.6 y 2.7; HU-49 | Implementado; sin cambio en 2.0.0 |
| RF-51 | Golpes en todo el cuerpo y a un rival tumbado | El sistema debe detectar golpes y balas en los 11 segmentos del stickman (una `Hurtbox` por segmento, con la forma de su cuerpo) y, cuando el golpe va más o menos en horizontal (pendiente de 0,5 o menos), añadir al `Hitbox` una segunda cápsula a la altura de los tobillos (`LowShape`) que alcanza a un rival tumbado en el suelo; el daño y el lanzamiento no dependen de la zona tocada. | Should | Un golpe horizontal contra un rival tumbado le suma su daño; un disparo a la altura de la espinilla o del antebrazo da; apuntando hacia arriba o hacia abajo la cápsula baja no se usa.<br>Fuente: `src/combat/hurtbox.gd:1-7`; `src/combat/hitbox.gd`; `src/stickman/stickman.gd:950` (`get_hitbox_low_drop`) | GDD 2.3; HU-51 | Implementado; sin cambio en 2.0.0 |
| RF-52 | Aviso de arma sin balas | El sistema debe mostrar, sobre la cabeza de cada jugador de este PC que lleva un arma de gatillo vacía, el rótulo `SIN BALAS` y debajo la tecla o el botón de su dispositivo para lanzarla (`F: lanzar`, `B: lanzar` o `RB: lanzar`), que late 0,3 s con cada clic en vacío, y en el HUD el contador como un 0 rojo más grande; nunca con la `Pistola dorada` (balas infinitas) ni con armas cuerpo a cuerpo. | Should | En el mismo tick de la última bala de la `Pistola` de un jugador de KB1 sale `SIN BALAS` con `F: lanzar`; al lanzar el arma desaparece; con la `Espada` nunca sale.<br>Fuente: `src/weapons/empty_gun_marker.gd:16-30`; `src/weapons/ammo_hud.gd:14` (`FONT_SIZE_EMPTY`) | GDD 2.3.6; HU-52 | Implementado; sin cambio en 2.0.0 |
| RF-53 | Cuerpo que se mueve como el juego de referencia | El sistema debe animar el ragdoll como *Stick Fight: The Game*: de pie, recto y quieto; en el aire, con el cuerpo girando libre; con aterrizajes más hondos; en cada golpe, con el pecho tumbado hacia el blanco (unos 73° con el `Jab` y 85° con el `Golpe fuerte`) y las piernas abiertas en zancada; con el cuerpo entero de la víctima girando al recibir el golpe de un jugador y 0,5 s de peso muerto tras uno fuerte; y, corriendo, con el pecho inclinado unos 41° de media, los pies abiertos al 0,66 de la altura, los brazos a ±55° y una bocanada de polvo hacia atrás cada 100 px. | Should | Con un `Jab`, el pecho pasa de 55° de inclinación en 16 ticks o menos y vuelve derecho; corriendo a toda velocidad sale polvo de forma regular, nunca parado ni en el aire.<br>Fuente: `src/stickman/stickman.gd`; `locomotion.gd`; `stickman_config.gd` (`MAX_LEAN_DEG`); `docs/TUNING.md` (secciones de P6a, P6c y P6d) | GDD 2.1.3 y 2.3.1; HU-53, HU-54 | Implementado; sin cambio en 2.0.0 |
| RF-54 | Media luna del golpe y manchas de color | El sistema debe dibujar, mientras sale cada golpe, una media luna blanca alrededor del hombro que acaba en el puño y se apaga en 0,1 s (`StrikeTrail`), también en los títeres, y lanzar con cada golpe que conecta manchas ovaladas del color del golpeado que caen con la gravedad (una ráfaga por golpe flojo, dos por golpe fuerte y una por KO; `FxParticles.KIND_SPLAT`). Es solo dibujo: nada viaja por la red ni toca la física. | Could | Durante un `Jab` se ve la media luna y 0,1 s después de acabar ya no; un golpe fuerte que conecta lanza dos ráfagas de manchas del color del golpeado.<br>Fuente: `src/fx/strike_trail.gd`; `src/fx/fx_particles.gd:63` (`KIND_SPLAT`) | GDD 2.6.3; HU-55 | Implementado; sin cambio en 2.0.0 |
| RF-55 | Fases y ataque nuevo de los guardianes | El sistema debe hacer pasar a cada guardián por tres fases según la hora de la ronda (la 2 desde la primera vuelta que empieza a los 40 s y la 3 desde la primera que empieza a los 80 s; `stage_ms` 40000), cada una más rápida (vuelta de 1, 0,85 y 0,7 veces `period_ms`), con ojos y aura del color de la fase y un destello y un rugido (`trap_boss_roar`) al cambiar; y, desde la fase 2, hacer que las vueltas impares sean un ataque nuevo avisado en rojo (lluvia de rocas del Portero, tajo bajo de la Armadura, bomba gigante del Bufón y rayo de los ojos del Trono), que en la fase 2 castiga como el de siempre y en la fase 3 mata al tocarlo: el anfitrión decide el KO con la hora del toque y el escudo no salva. | Should | En el mapa 160, a los 40 s el Portero destella y ruge y su vuelta pasa a 3400 ms; desde los 80,8 s, una roca que toca a un jugador le quita la vida y las ondas siguen sin matar.<br>Fuente: `src/levels/mechanics/mech_boss.gd:15-44` (`STAGES`, `STAGE_PACE`), `get_stage_at`, `is_new_attack_at`, `:148` (`is_lethal_at`); `mech_guardian.gd:20`; `boss_doorkeeper.gd`, `boss_armour.gd`, `boss_jester.gd`, `boss_throne.gd`; `src/levels/traps/trap_authority.gd:502-503` | GDD 2.2 y 2.5; HU-57, HU-58; ADR-015, ADR-016 | Implementado; sin cambio en 2.0.0 |
| RF-56 | Agacharse | El sistema debe agachar al stickman cuando está de pie, sin moverse y sin estar aturdido y se mantiene abajo (más de 0,5) durante 15 ticks seguidos: rodillas dobladas, torso adelante y guardia, con la cadera 32 px más baja (`PoseLibrary.CROUCH`); al soltar vuelve a estar de pie. Abajo + saltar sigue bajando de una plataforma atravesable sin agachar. | Should | Mantener S de pie 15 ticks agacha al jugador y la espada alta de la Armadura le pasa por encima; una pulsación corta de abajo no agacha; abajo + saltar sobre una plataforma atravesable la atraviesa.<br>Fuente: `src/stickman/stickman_config.gd:234-242`; `src/stickman/stickman.gd:471` (`is_crouching`); `locomotion.gd` (`crouching`); `pose_library.gd` (`CROUCH`) | GDD 2.3.7 y 2.4; HU-59 | Implementado; sin cambio en 2.0.0 |
| RF-57 | Partidas encadenadas | El sistema debe, al acabar una partida (3000 ms después de entrar en `MATCH_END`), empezar en el anfitrión la siguiente en el nivel siguiente según la regla de la caja `NIVEL` (o el siguiente de la lista) con los mismos jugadores, cada uno en el punto de aparición libre más cercano a su posición relativa en el nivel anterior; y volver a la sala solo si se pide con `Salir al lobby` o si quedan menos de 2 jugadores. Los clientes siguen lo que anuncia el anfitrión. | Should | Tras ganar una partida local de 2 jugadores, 3 s después empieza otra en otro nivel sin pasar por la sala, con la corona sobre el ganador; `Salir al lobby` lleva a la sala.<br>Fuente: `src/game/round_flow.gd:29-33`, `:61` (`chain_matches`), `:298-302` (`_can_chain`), `:307-323` (`_chain_next_match`), `:328` (`get_carried_spawn`); `src/game/main.gd:130` | GDD 2.3.2 y 2.5.4; HU-60; ADR-017 | Implementado; sin cambio en 2.0.0 |
| RF-58 | Arte por tema | El sistema debe dibujar por código, en los mapas de los temas Bosque, Fábrica, Castillo, Láser, Lava, Halloween y Jefes, la piel de plataforma de su tema (madera, chapa, piedra, paneles, basalto, cripta y salón del trono) y su paisaje de fondo en capas con paralaje, siempre igual para el mismo mapa y sin cambiar la colisión; el tema `Clasico` se queda con bloques lisos. | Should | Abrir el mapa 10 (`--level=10`): plataformas de tablones con musgo y tres capas de árboles que se mueven al contrario que la cámara; el contraste entre cada jugador y el fondo es de 3:1 o más.<br>`LevelTheme.make_skin`; `src/levels/skins/`; `src/fx/*_backdrop.gd`; `ThemeScenery` | GDD 2.7.1; `docs/PLAN.md` (fase 10); HU-61 | Implementado; nuevo en 2.0.0 |
| RF-59 | Fuentes incluidas en el juego | El sistema debe dibujar títulos, rótulos, botones y HUD con la fuente Anton, y ayudas y notas con Barlow SemiBold, las dos incluidas en el juego con su licencia, sin pedir fuentes al sistema. | Should | En un PC sin Impact, el menú y el HUD se ven con Anton; los menús caben en 1080 px.<br>`UiTheme.get_title_font()`, `UiTheme.get_text_font()`; `assets/fonts/`; `licenses/OFL-*.txt` | GDD 2.6.3 y 2.7.3; HU-62 | Implementado; nuevo en 2.0.0 |
| RF-60 | Logo y siluetas de armas | El sistema debe dibujar en vivo el logo `SUPER STICK BRAWL` (Anton, con sombra y la corona sobre la S) en el menú y al final de la introducción, y generar por código la hoja de siluetas de las 19 armas. | Could | El final de la introducción muestra el logo en lugar del rótulo de texto; el escenario `brand_art` comprueba la hoja y las medidas del logo.<br>`LogoView` (`src/ui/logo_view.gd`); `WeaponSheet` (`src/fx/weapon_sheet.gd`) | GDD 2.7.1; HU-63 | Implementado; nuevo en 2.0.0 |
| RF-61 | Iconos de teclas y mando | El sistema debe pintar en cada celda de la pantalla `CONTROLES` el icono de Kenney Input Prompts de cada tecla, botón del ratón o botón del mando que nombra su texto, y dejar en texto lo que no tiene icono. | Should | Abrir `Opciones` > `Controles`: 23 celdas con iconos de 60 px, cada uno dentro de su celda.<br>`InputPrompts` (`src/ui/input_prompts.gd`); `ControlsScreen.get_cell_icons`; `assets/ui/input_prompts.png` | GDD 2.6.1; HU-64 | Implementado; nuevo en 2.0.0 |

Nota. Elaboración propia a partir del código. Prioridad: estimación del equipo. `Implementado` = presente en la
versión entregada y cubierto por sus pruebas: en la versión 2.0.0, las 2067 pruebas GUT del reporte `docs/pruebas/reporte_gut_v2.0.0.xml` (6.2); en la versión 1.0.0, el gate `import OK | lint OK | fmt OK | gut 2042/2042 | M1 290/290 | M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)` (@tab:trazabilidad). Rutas de los scripts que la tabla cita solo por su nombre: `src/game/` (`main.gd`, `round_flow.gd`, `match_referee.gd`,
`level_picker.gd`, `lobby_options.gd`); `src/lobby/` (`arena_lobby.gd`, `lobby_menu.gd`); `src/ui/` (`match_menu.gd`,
`results_overlay.gd`, `countdown_overlay.gd`, `credits_screen.gd`); `src/input/` (`device_join.gd`, `keyboard_input_provider.gd`,
`gamepad_input_provider.gd`, `debug_input.gd`); `src/core/` (`settings.gd`, `match_rules.gd`); `src/autoload/`
(`match_state.gd`, `net_manager.gd`); `src/combat/` (`combat_authority.gd`); `src/stickman/` (`jump.gd`, `segment.gd`,
`stickman_builder.gd`); `src/abilities/` (`ability_*.gd`); `src/weapons/` (`weapon_*.gd`); `src/levels/`
(`level_loader.gd`, `level_catalog.gd`, `level_test.tscn`, `level_mech.tscn`, `level_mech2.tscn`); `src/levels/traps/`
(`trap_*.gd`); `src/levels/mechanics/` (`mech_*.gd`, `boss_*.gd`, `prop_authority.gd`); `src/weapons/` (`ammo_hud.gd`); `src/fx/`
(`sfx_*.gd`, `music_synth.gd`); `src/net/` (`protocol.gd`).

### 3.2.1 Cobertura de los elementos obligatorios de la guía

La guía pide que los cinco elementos de la Tabla 3 sean requisitos Must. La @tab:d4a-tabla3 indica qué RF Must cubre
cada elemento de la Tabla 3 y de la sección 4 (menú principal, créditos, flujo de pantallas y nivel completo). Los 28
RF Must aparecen en ella.

Tabla: Elementos obligatorios de la guía y RF Must que los cubren {#tab:d4a-tabla3}

| Elemento de la guía | Condición mínima (resumen) | RF Must que lo cubren | Estado y observaciones |
|---|---|---|---|
| Música (Tabla 3) | Música de fondo en el nivel y en el menú; efectos de salto, golpe, recolección, daño, victoria o derrota con `AudioStreamPlayer`; licencia registrada | RF-37 (pista `lobby` en la sala y los menús, `play` en la ronda), RF-38 (`jump`, `punch_whoosh`, `hit_light`, `hit_heavy`, `weapon_pick`, `trap_*`, `ko`, `round_end`) | Implementado. Audio generado por código; licencias en @tab:licencias |
| Física (Tabla 3) | `CharacterBody2D` con `move_and_slide()` y, además, `RigidBody2D` con los que se interactúa, `Area2D` que alteran el movimiento o articulaciones; capas y máscaras documentadas | RF-26 (11 `Segment` `RigidBody2D` y 10 `PinJoint2D` sobre Rapier 2D; capas con nombre), RF-27 (armas sueltas `LooseWeapon`, cuerpos rígidos que se recogen y se lanzan) | Implementado sin `CharacterBody2D` por decisión de diseño (ADR-010). Capas en @tab:capas |
| Movimientos especiales (Tabla 3) | Al menos dos además de caminar y el salto básico, cada uno con su acción del Input Map, sus parámetros y su estado en el diagrama del jugador | RF-18 (doble salto, `kb1_jump`, `kb2_jump`), RF-19 (golpe fuerte cargado, `kb1_attack`, `kb2_attack`), RF-22 (`Embestida`, `kb1_ability`, `kb2_ability`), RF-47 (las 18 acciones del Input Map). RF-17 (correr y salto básico) es la base | Implementado. Parámetros en @tab:movimientos; estados en @fig:estados-jugador; acciones en @tab:input-map. `Blink`, `Pisoton` y `Onda de choque` son RF-23 a RF-25 (Should) |
| Dinámica: objetivo (Tabla 3) | Core loop con objetivo | RF-04 (empezar la partida), RF-13 y RF-14 (subir el % del rival y sacarlo de la zona de muerte) | Implementado. Core loop en @fig:core-loop |
| Dinámica: obstáculos o enemigos con comportamiento propio (Tabla 3) | Obstáculos o enemigos con comportamiento propio | RF-33 (trampas, dos de ellas mortales), RF-36 (guardián `BossDoorkeeper` del mapa 160, con patrón propio) | Implementado. Las fases y el ataque nuevo de los guardianes son RF-55 (Should) |
| Dinámica: puntaje o recursos (Tabla 3) | Sistema de puntaje o recursos | RF-13 (% de daño), RF-14 (3 vidas), RF-27 (armas que caen) | Implementado |
| Dinámica: HUD (Tabla 3) | HUD que informa el estado | RF-16 | Implementado |
| Dinámica: victoria y derrota (Tabla 3) | Condición de victoria y de derrota | RF-15 (último con vidas, o más vidas y menos % al acabar el tiempo), RF-08 (`GANADOR`, `EMPATE`) | Implementado |
| Dinámica: pausa y reinicio (Tabla 3) | Pausa y reinicio | RF-06 (pausa en partida local), RF-07 (`Reiniciar ronda`) | Implementado. En red no hay pausa (RN-17) |
| Historia implementada (Tabla 3) | Narrativa dentro del juego que plantea el conflicto al inicio y lo cierra al terminar | RF-39 (inicio: introducción muda `IntroOverlay`), RF-40 (cierre: ceremonia `CrownCeremony` al final de cada partida con ganador) | Implementado. La introducción sale solo la primera vez (RF-39); en el mapa 160 la recuerdan el fondo `ThemeStory` del tema `Jefes` (RF-41, Should) y la corona del ganador anterior (RF-40). El final oculto es RF-42 (Could) |
| Nivel completo (guía §4) | Un nivel jugable de principio a fin con los cinco elementos | RF-32 (mapa 160 `La puerta del castillo`) | Implementado; sus partes las prueban CP-16, CP-17, CP-38 y CP-67 |
| Menú principal (guía §4) | Menú principal en el build | RF-01 y RF-02 (sala `ArenaLobby` y su menú `LobbyMenu`) | Implementado. `MainMenu` solo sale con `--classic-menu` (RF-12, Could) |
| Pantalla de créditos (guía §4) | Créditos con los recursos de terceros y sus licencias | RF-11 | Implementado: `LobbyMenu` > `Creditos` |
| Flujo completo de pantallas (guía §4) | Inicio, juego, pausa, victoria o derrota y regreso al inicio | RF-01, RF-02, RF-04, RF-05, RF-06, RF-08 | Implementado. Diagrama en @fig:flujo-pantallas |
| Juego completo (Tabla 4 del parcial final) | Tres niveles completos con progresión, dificultad creciente, un elemento nuevo por nivel y pantalla final | RF-32 (60 niveles), RF-03 (selección de nivel), RF-33 y RF-36 (elementos nuevos por tema), RF-42 (final oculto) | Cumplimiento parcial: no hay desbloqueo ni dificultad creciente fija (desviación D-03, 1.9) |
| Menús y flujo de pantallas (Tabla 4) | Menú principal con jugar, continuar o seleccionar nivel, opciones, créditos y salir; pausa con continuar, reiniciar y volver al menú; victoria y derrota; tabla de puntuaciones; menús en `CanvasLayer`; cambio de escena con `change_scene_to_file()` o un gestor documentado | RF-01, RF-02, RF-03, RF-05, RF-06, RF-07, RF-08, RF-09, RF-11, RF-32 (`LevelLoader`, gestor de niveles documentado en 4.4) | Cumplimiento parcial: sin `Continuar` (D-04) y sin tabla de puntuaciones (D-06) |
| Audio por buses (Tabla 4) | Buses Master, Musica y SFX; deslizadores con `set_bus_volume_db()` y `linear_to_db()`; música distinta en el menú y en los niveles | RF-09, RF-37, RF-38 | Implementado, con el bus de música llamado `Music` (D-07; @tab:d3-buses) |
| Guardado y puntuación (Tabla 4) | Progreso, ajustes de audio y mejores puntuaciones en `user://`; arranque sin errores con el archivo ausente o dañado | RF-43; RNF-16 | Cumplimiento parcial: ajustes y progreso narrativo sí, puntuaciones no (D-05, D-06) |
| Game feel y pulido (Tabla 4) | Tres técnicas documentadas con sus parámetros (grupo de 3) | RF-17, RF-38, RF-50, RF-54 | Implementado: nueve técnicas en @tab:game-feel |
| Otros RF Must | No salen de la Tabla 3 ni de la sección 4 | RF-09 (Opciones, GDD 2.6), RF-17 (movimiento base), RF-43 (persistencia, guía 11.5) | Implementado |

Nota. Elaboración propia a partir de las Tablas 3 y 4 de la guía del parcial final y de @tab:rf. La física sin
`CharacterBody2D` es la desviación D-01, aceptada por el docente (ADR-010), y la historia que no repite la introducción
en cada partida nueva es la desviación D-02 (1.9; ADR-020).

### 3.2.2 Requisitos añadidos en la iteración I4

En la iteración I4 (2026-10-23 a 2026-10-26) cada requisito nuevo se construyó como una sub-fase con su rama, su gate
completo en verde y su pull request, y las catorce se integraron en `main` el 2026-10-26 (#1 a #14):

- P3 (#1), RF-10 y RF-47: las teclas del teclado se leen del Input Map (ADR-012).
- P1 (#2), RF-06 y RF-07: pausa de la partida local y `Reiniciar ronda` (ADR-013).
- P2 (#3), RF-11: pantalla de créditos y licencias en el zip.
- P4 (#4), RF-51: golpes en todo el cuerpo y a un rival tumbado.
- P5 (#5), RF-52: aviso `SIN BALAS`.
- P6a (#6), P6c (#10) y P6d (#11), RF-53: cuerpo, golpe y carrera como el original.
- P6b (#7), RF-54: media luna del golpe y manchas de color.
- P7 (#8), RF-33 y RF-34: trampas mortales y trampas que castigan (ADR-014).
- P8a (#9) y P8b (#12), RF-36 y RF-55: fases de los guardianes por tiempo y ataque nuevo, mortal en la fase 3
  (ADR-015 y ADR-016; `Protocol.VERSION` 26).
- P9 (#13), RF-56: agacharse con abajo.
- P10 (#14), RF-57: partidas encadenadas sin volver a la sala (ADR-017).

P7 cambió una regla de negocio (RN-16, las trampas ya pueden matar) y P8 y P10 añadieron dos (RN-21 y RN-22).

En la iteración I5 (2026-10-27 a 2026-10-28) se añadieron cuatro requisitos, todos de aspecto, sin cambiar reglas ni
mecánicas. Cada sub-fase se hizo directamente en `main`, con su gate completo en verde y sin pull request (5.3):

- 10a a 10g, RF-58: pieles de plataforma y paisajes de fondo de los siete temas con mapas.
- 10h, RF-59: fuentes Anton y Barlow SemiBold incluidas en el juego.
- 10i, RF-60: logo dibujado por código y hoja de siluetas de armas.
- 10j, RF-61: iconos de Kenney Input Prompts en la pantalla de controles.

RF-10, RF-11 y RF-39 se modificaron por esas sub-fases (su estado lo dice). La versión 2.0.0 no añade ni cambia
reglas de negocio.

### 3.2.3 Requisitos Won't (fuera de la versión 2.0.0)

La @tab:d4a-wont lista lo que no se construye en la v2.0.0. No son requisitos de la versión entregada y no figuran en
@tab:rf; coinciden con el apartado 1.1.6 del acta.

Tabla: Funcionalidades Won't de la versión 2.0.0 {#tab:d4a-wont}

| Funcionalidad | Por qué queda fuera | Fuente |
|---|---|---|
| Colisión sólida entre los cuerpos de jugadores distintos | El contacto entre jugadores es solo por golpes | Decisión D2 (`docs/DECISIONS.md:21`) |
| Bots o jugadores controlados por el juego | El juego no decide por ningún jugador: solo observa la partida y decide qué arma cae | `docs/DECISIONES.md:6-9` |
| Matchmaking público y espectadores | Por internet se entra solo con el código de una sala | `docs/PLAN.md:544-549` |
| Unión a mitad de partida y reconexión | Fuera de `LOBBY` el anfitrión rechaza conexiones nuevas (`match_in_progress`) | Decisión D8 (`docs/DECISIONS.md:27`); `src/game/round_flow.gd:394-401` |
| Servidor dedicado y migración del anfitrión | El anfitrión es uno de los PC de la partida; si se va, la sesión termina (RF-46) | `docs/PLAN.md:329`, `:544-549` |
| Pausa en partidas en red | Solo hay pausa en partida local (RN-17) | Decisión D11 (`docs/DECISIONS.md:30`) |
| Anti-trampas más allá de las validaciones del anfitrión | El anfitrión ya valida golpes, KO, habilidades y armas (RNF-14) | `docs/PLAN.md:544-549` |
| Agarres e influencia direccional (DI) | No forman parte del combate | `docs/PLAN.md:544-549` |
| Equipos y modo por rondas | Una partida es una sola ronda (`rounds_per_match = 1`) | `src/game/round_flow.gd:19-21`, `:59` |
| Editor de niveles | Los mapas son recursos `LevelDef` de `data/maps/` | `docs/PLAN.md:544-549` |
| Remapeo de controles dentro del juego | `CONTROLES` es de solo lectura; las teclas se cambian en Project Settings > Input Map (ADR-012) | `docs/HANDOFF.md` |
| Exportación web o móvil | Solo hay preset `Windows Desktop` | Decisión C3 (`docs/DECISIONS.md:11`); `export_presets.cfg:3-4` |
| Mapas de los temas Desierto, Invierno y Oeste | Los temas existen en el código, pero no tienen mapas y no salen en el juego | `src/levels/level_theme.gd:56-61`; `data/maps/` |
| Más armas o más mapas | Descartado por Erick Ocampo el 2026-10-14 | `docs/HANDOFF.md:35` |
| Mapas por tema con las piezas físicas (cajas, barriles, hielo, cadenas y plataforma colgada) | Esas piezas solo están en el nivel de prueba 201 (RF-35) | `docs/HANDOFF.md:35-36` |
| Campaña de tres niveles con desbloqueo y dificultad creciente (Tabla 4 del parcial final) | El juego es de lucha entre jugadores con niveles elegidos en la sala; no hay progreso de un jugador que desbloquear | Desviación D-03 (1.9); ADR-019 |
| Botón `Continuar` en el menú principal (Tabla 4) | No hay una partida en curso que continuar; la selección de nivel está en la caja `NIVEL` | D-04; ADR-019 |
| Guardado del progreso de niveles (Tabla 4) | No hay niveles que desbloquear; se guardan los ajustes y el progreso narrativo (RF-43) | D-05; ADR-019 |
| Tabla local de mejores puntuaciones (Tabla 4) | Cada partida se gana o se pierde; no hay un puntaje individual que ordenar | D-06; ADR-019 |
| Introducción completa en cada partida nueva (Tabla 3) | Sale la primera vez; después, la historia está en el mural de la sala y en la ceremonia | D-02; ADR-020 |
| Versión web en itch.io (bonificable) | La extensión nativa de Rapier 2D y D3D12 solo están en el build de Windows | 1.8 |

Nota. Elaboración propia a partir del plan (`docs/PLAN.md`, sección 9), las decisiones de `docs/DECISIONS.md` y el
código.

## 3.3 Requisitos no funcionales

La @tab:rnf especifica los 16 RNF con las columnas de la Tabla 15 de la guía, clasificados con el modelo de calidad de
producto de ISO/IEC 25010:2023 (ISO, 2023). Incluye los cuatro que la guía hace obligatorios: eficiencia de desempeño
con tasa de cuadros mínima (RNF-01), capacidad de interacción (RNF-04), flexibilidad (RNF-07) y mantenibilidad
(RNF-08).

Equipo de referencia para las mediciones: el PC de Erick Ocampo con procesador Ryzen 7 7800X3D y Windows 11, en el que
se corren el gate completo, la exportación y la publicación de la versión (decisión del 2026-10-23,
`docs/STATUS.md:4547`, `:4612`). El plan de pruebas del capítulo 6 lo describe completo.

Tabla: Requisitos no funcionales {#tab:rnf}

| ID | Característica (ISO/IEC 25010) | Descripción | Métrica | Umbral | Método y entorno de medición | Prioridad | Origen | Estado en 2.0.0 |
|---|---|---|---|---|---|---|---|---|
| RNF-01 | Eficiencia de desempeño (comportamiento temporal) | El juego debe mantener una tasa media de al menos 60 cuadros por segundo, y nunca menos de 30, en el nivel completo (mapa 160) con 4 jugadores. | FPS del monitor `FPS` (Debugger > Monitors); tiempo por frame | Promedio ≥ 60 y mínimo ≥ 30 FPS, es decir, frame ≤ 16,7 ms de media y ≤ 33,3 ms siempre | Monitor `FPS` del panel Debugger (Godot Engine, s. f.-b) en el mapa 160 con 4 jugadores, con el juego conectado al depurador del editor. Medida registrada: el escenario `sc_fx_showcase` (semilla 30, con ventana y 4 jugadores en el nivel más grande, fuera del gate) exige un frame p95 < 8,3 ms (`src/debug/scenarios/sc_fx_showcase.gd:81-82`) y midió p95 1,914 ms (media 1,223 ms) en un PC con una RTX 5070 Ti y otros Godot abiertos (`docs/TUNING.md:1301-1305`) | Must | Guía 10.3 y nota de la Tabla 4 | Sin cambio |
| RNF-02 | Eficiencia de desempeño (utilización de recursos) | Un tick de física con 4 stickmen y 12 cuerpos sueltos debe costar muy por debajo del presupuesto de 8,33 ms del tick a 120 Hz. | Media y p99 de ms por tick (reloj de pared); separación máxima de las articulaciones | Media ≤ 1,5 ms; p99 ≤ 4,0 ms; articulaciones ≤ 6 px | CP-56: escenario `perf4` (M1, headless con `--fixed-fps 120`, 3600 ticks, corre solo), con Godot 4.7.2 en el equipo de referencia sin otra carga (`tools/run_scene.ps1:35`; `tools/gate.ps1:653`) | Must | `src/debug/scenarios/sc_perf4.gd:9-16`; `project.godot:157` | Sin cambio |
| RNF-03 | Eficiencia de desempeño (comportamiento temporal) | El juego debe cambiar de nivel sin una espera que se note, en local y en red. | ms de carga de un nivel | ≤ 50 ms en local; ≤ 500 ms sincronizada en red | CP-34 (escenarios `levels_all` y `maps_smoke`, M1 headless) y CP-05 (`match_flow`, M1 y M2 con dos procesos en 127.0.0.1), con Godot 4.7.2 en el equipo de referencia (`tools/run_scene.ps1:35`; `tools/gate.ps1:352`) | Should | `src/debug/scenarios/sc_levels_all.gd:42`; `sc_maps_smoke.gd:63`; `sc_match_flow.gd:45` | Sin cambio |
| RNF-04 | Capacidad de interacción (capacidad de aprendizaje y operabilidad) | Un jugador nuevo debe poder completar una partida local guiado solo por el juego: unirse en la sala, empezar la partida, jugar la ronda, ver el resultado y volver a la sala, sin pantallas intermedias ni ayuda externa. | Ciclos completos sala > partida > resultados > sala hechos solo con las entradas del juego; pasos de la sala que muestran un rótulo con lo que hay que hacer | 3 de 3 ciclos completos sin errores ni nodos huérfanos; cada estado de la sala con su rótulo | Escenario `ui_cycle` (M1 headless; CP-02 y CP-09) y `arena_lobby` (M1; CP-01 y CP-04); además, las sesiones de juego de Erick Ocampo en cada sub-fase, comparando con *Stick Fight: The Game* (capítulo 6) | Must | Guía 10.3 y 13.5 | Sin cambio |
| RNF-05 | Capacidad de interacción (inclusividad y asistencia al usuario) | Los colores de los jugadores y los textos deben distinguirse del fondo en todos los niveles y menús. | Razón de contraste de luminancia, calculada como en WCAG 2.2 (W3C, 2023) | ≥ 3:1 (`MIN_CONTRAST = 3.0`) | PU-88 y `test_ui_theme.gd::test_text_contrasts_with_what_is_behind` (GUT headless con `tools\run_tests.ps1`); se calcula sobre los colores del código, sin depender del monitor | Should | `src/fx/backdrop_design.gd:15-26` | Sin cambio |
| RNF-06 | Capacidad de interacción (operabilidad y protección frente a errores del usuario) | Todos los menús deben poder manejarse solo con mando; los volúmenes, la sacudida de pantalla y la zona muerta del mando deben poder ajustarse, y salir o reiniciar la ronda debe pedir confirmación. | Pantallas que se recorren sin teclado; ajustes disponibles | 100 % de las pantallas; 3 volúmenes de 0 a 100 en pasos de 5 | CP-02: escenario `ui_cycle` (M1 headless, solo con mando simulado); CP-12: escenario `credits` (semilla 2, con mando) | Should | `src/debug/scenarios/sc_ui_cycle.gd:1-12`; `src/ui/options.gd:32-51` | Sin cambio |
| RNF-07 | Flexibilidad (adaptabilidad e instalabilidad) | El build debe ejecutarse en Windows 10 y en Windows 11 de 64 bits al descomprimir el zip, sin instalar nada. | Arranques que llegan a la sala | 100 % en al menos 2 PC (uno con Windows 10 y otro con Windows 11) | `tools\export.ps1` (exporta el zip con sus licencias) y `tools\smoke_build.ps1` (arranca el exportado y comprueba que llega a la sala y se conecta a un anfitrión), más el arranque con ventana en otro PC sin Godot instalado | Must | `export_presets.cfg` (`Windows Desktop`, `x86_64`, `d3d12`); decisión C3 (`docs/DECISIONS.md:11`) | Sin cambio |
| RNF-08 | Mantenibilidad (capacidad de análisis) | Todos los scripts deben usar tipado estático (Godot Engine, s. f.-j); los avisos `untyped_declaration` y `unsafe_*` son errores. | Errores del analizador de GDScript | 0 | PU-89 (`test_scripts_compile.gd`) y CP-61 (paso `import` del gate), con el Godot 4.7.2 de `.tools` por línea de comandos (`VERSIONS.md:7-8`) | Must | `project.godot:29-34`; `CLAUDE.md:46-47` | Sin cambio |
| RNF-09 | Mantenibilidad (modularidad) | El código debe cumplir las reglas de arquitectura R1-R9 y el formato del formateador. | Violaciones de lint; archivos sin formatear | 0 y 0 | CP-61: `tools\check_rules.ps1` y `tools\fmt.ps1` (GDScript-formatter 0.27.0) dentro del gate, en el equipo de referencia | Must | `tools/check_rules.ps1:9-28`; `VERSIONS.md:10` | Sin cambio |
| RNF-10 | Mantenibilidad (capacidad de prueba) | Cada commit que entra en `main` debe pasar todas las pruebas automáticas. | % de pruebas GUT aprobadas; corridas M1 y pares M2 en verde | 100 % de GUT, de M1 y de M2, con 2 pares intermitentes como mucho (ADR-007) | CP-61: `tools\gate.ps1` completo (GUT y M1 headless; M2 en tiempo real con procesos en 127.0.0.1, uno a uno y con la máquina en silencio), en el equipo de referencia | Must | `CLAUDE.md:31-32`; `tools/gate.ps1:3-29` | Sin cambio |
| RNF-11 | Fiabilidad (tolerancia a fallos) | El juego debe detectar a tiempo un PC que deja de responder. | ms hasta marcar "sin señal", hasta dar por caído y hasta el KO por silencio | 2000 ms; 4000 ms; 3000 ms | PU-77 (GUT headless); CP-50: escenario `net_drop` (M2 `client_killed` y `host_killed`, procesos en 127.0.0.1) | Should | `src/net/silence_watch.gd:17-20`; ADR-006 | Sin cambio |
| RNF-12 | Eficiencia de desempeño (comportamiento temporal en red) | El títere de un jugador remoto debe seguir al jugador real con poco error y poco retraso. | Error de posición (media y p95) y retraso | Media ≤ 2 px, p95 ≤ 6 px, retraso ≤ 150 ms; con 50 ± 10 ms de latencia y 3 % de pérdida en cada sentido, media ≤ 4 px y p95 ≤ 15 px | CP-60: escenario `net_sync` (M2, dos o tres procesos en 127.0.0.1; mala red simulada con `--net-sim=50,10,3`) | Should | `tools/run_net_pair.ps1:21-31` | Sin cambio |
| RNF-13 | Compatibilidad (interoperabilidad) | Solo deben jugar juntas builds con el mismo protocolo de red. | Sesiones aceptadas con `Protocol.VERSION` distinto | 0 (se rechazan con `version_mismatch`) | CP-50: escenario `net_smoke`, caso `version_mismatch` (M2, procesos en 127.0.0.1); CP-48: `arena_search`, caso `version`; PU-79 (GUT headless) | Should | `src/autoload/net_manager.gd:620-632`; `src/net/protocol.gd:10` | Sin cambio |
| RNF-14 | Seguridad (integridad) | El anfitrión debe validar cada golpe, KO, habilidad y arma antes de aplicarlo. | Peticiones inválidas aceptadas | 0 (se descartan con su motivo `Discard` o `Denial`) | PU-33 y PU-38 (GUT headless); CP-15: escenario `hit_pipeline` (M2 `forge_late`, procesos en 127.0.0.1) | Should | `src/combat/combat_authority.gd:46-78`; `src/abilities/ability_authority.gd:30-46` | Sin cambio |
| RNF-15 | Seguridad (confidencialidad) | Las credenciales de EOS no deben estar en el repositorio. | Archivos de credenciales versionados | 0 (`/data/eos/credentials.cfg` está en `.gitignore`) | Inspección del repositorio: `git ls-files data/eos` lista solo `data/eos/credentials.example.cfg`. Las credenciales van dentro del `.pck` y se pueden extraer (DT-07, ADR-008) | Must | `.gitignore:18-19`; `src/net/transports/eos_service.gd:12-14` | Sin cambio |
| RNF-16 | Fiabilidad (capacidad de recuperación) | El juego debe arrancar aunque el archivo de ajustes falte, esté vacío, sea enorme o esté roto. | Arranques con error | 0; se usan los valores por defecto | PU-72 y el resto de `test_settings.gd` (GUT headless con `tools\run_tests.ps1`) | Should | `src/core/settings.gd:358-446` | Sin cambio |

Nota. Elaboración propia. Prioridad: estimación del equipo. Las características y
subcaracterísticas llevan los nombres de ISO/IEC 25010:2023 (ISO, 2023), que cambia usabilidad por capacidad de
interacción, portabilidad por flexibilidad y accesibilidad por inclusividad y asistencia al usuario. M1 = escenarios de
un proceso headless; M2 = pares de red de 2 o 3 procesos en tiempo real. El monitor `FPS` del Debugger necesita que el
juego corra conectado al depurador del editor (Godot Engine, s. f.-b).

### 3.3.1 Estado de la verificación en la versión 1.0.0

Los resultados se registran en el capítulo 6 (@tab:cp-resumen y @tab:rendimiento). Sobre la versión 1.0.0 el gate
completo, corrido en el equipo de referencia, dio `import OK | lint OK | fmt OK | gut 2042/2042 | M1 290/290 | M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)`. Con él, el estado de cada RNF es este:

- Verificados por el gate de la versión 1.0.0: RNF-02 (`perf4`), RNF-03, RNF-05, RNF-06, RNF-08, RNF-09, RNF-10,
  RNF-11, RNF-12, RNF-13, RNF-14 y RNF-16. RNF-04 también, con la métrica de la tabla: los tres ciclos completos de
  `ui_cycle` y los rótulos de la sala de `arena_lobby`.
- RNF-02: `perf4` mide con el reloj de la máquina. En el PC donde se escribió la documentación (Ryzen 3 PRO 4350G)
  dio 1,745 ms por tick el 2026-10-23, por encima del umbral de 1,5 ms y muy por debajo del presupuesto de 8,33 ms; en
  el equipo de referencia pasa (0,83 ms de media en tres corridas del mismo día, `docs/STATUS.md:4612-4614`). El umbral
  no se cambió (DF-27, R-06).
- RNF-15: se comprueba por inspección del repositorio; `git ls-files data/eos` solo lista
  `data/eos/credentials.example.cfg`.
- RNF-01: la versión 1.0.0 no tiene una medición con el monitor `FPS` del Debugger; la medida registrada es la de
  `sc_fx_showcase` con ventana (frame p95 de 1,914 ms, holgado frente a los 16,7 ms que corresponden a 60 FPS).
- RNF-07: el zip de la versión 1.0.0 se publicó en la release `v1.0.0` de GitHub y en itch.io
  ([https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl)). La prueba de la
  build en otro PC con Windows 10 y otro con Windows 11 es trabajo de la fase 11 del plan, que sigue abierta.

### 3.3.2 Estado de la verificación en la versión 2.0.0

La versión 2.0.0 no cambia ningún RNF. Sobre su código, las pruebas GUT dieron 2067 aprobadas de 2067, sin fallos
(`docs/pruebas/reporte_gut_v2.0.0.xml`, 2026-12-04), y las mediciones de rendimiento se repitieron en el equipo
secundario (Ryzen 3 PRO 4350G con gráficos integrados AMD Radeon, 7,3 GB de RAM, Windows 10 Pro, monitor a 59 Hz):

- RNF-01: con la sincronización vertical desactivada, el escenario `fx_showcase` (semilla 30, 4 jugadores y ráfagas de
  partículas) dio una media de 11,84, 11,14 y 11,08 ms por frame, unos 84, 90 y 90 FPS (promedio de 88 FPS). Cumple
  el promedio de 60 FPS. La condición «nunca menos de 30» no se cumplió en la primera corrida: 9 frames de más de
  33 ms, el peor de 70,8 ms. En las otras dos el peor frame fue de 20,8 y 19,0 ms (6.4).
- RNF-02: `perf4` dio 1,86, 1,72 y 1,83 ms por tick, por encima del umbral de 1,5 ms y muy por debajo del presupuesto
  de 8,33 ms. Igual que en la versión 1.0.0, el umbral se cumple en el PC de referencia y no en este equipo (DF-27,
  R-06); no se cambió.
- RNF-04: no hay datos nuevos de usuarios. Las sesiones informales en el salón y en familia no tienen registro (6.5).
- RNF-07: el build de la versión 2.0.0 se publica en la release `v2.0.0`; su prueba en un PC sin Godot sigue
  pendiente (7.2; desviación D-11).
- El resto se verifica con las mismas pruebas que en la versión 1.0.0, que siguen en verde.

## 3.4 Reglas de negocio

Las reglas de negocio son las reglas del juego escritas de forma verificable y sin depender de cómo están programadas.
La @tab:rn las especifica con las columnas de la Tabla 19 de la guía del parcial final; el GDD las resume en su
apartado 2.3.4. Las fuentes en el código están en la nota de la tabla. Ninguna cambia en la versión 2.0.0.

La guía del parcial final pide que una regla regule el desbloqueo o la progresión entre los tres niveles y otra el
ingreso a la tabla de puntuaciones. La progresión del juego la regulan RN-22 (qué nivel sigue en las partidas
encadenadas) y RN-18 (el final oculto se desbloquea con 10 victorias). No hay regla de ingreso a una tabla de
puntuaciones porque el juego no la tiene (desviación D-06, 1.9).

Tabla: Reglas de negocio {#tab:rn}

| ID | Regla | Ejemplo verificable | Requisitos relacionados |
|---|---|---|---|
| RN-01 | Cada jugador empieza la ronda con 3 vidas. Cada KO le quita exactamente una y el contador nunca baja de 0. Sin vidas, queda eliminado hasta la ronda siguiente. | Tras 3 KO, el panel del jugador en el HUD dice `ELIMINADO` y el jugador no reaparece. | RF-14, RF-15, RF-16 |
| RN-02 | El % de daño empieza en 0 en cada vida, suma el daño de cada golpe confirmado, con un decimal, y no pasa de 999,9 %. | 5 jabs de 5 % dejan a la víctima en 25,0 %; tras reaparecer tiene 0 %. | RF-13, RF-14 |
| RN-03 | El lanzamiento de un golpe sale de KB = ((p/10 + p·d/20) · 200/(w+100) · 1,4 + 18) · kbg/100 + bkb, donde p es el % de la víctima tras el golpe, d el daño, w el peso (100), kbg el crecimiento y bkb el knockback base del ataque. Velocidad = min(KB · 3,9 · √(g/980), 2600) px/s, con g = 980 px/s²; aturdimiento = KB · 0,4/60 s, entre 0,1 y 1,2 s. Con KB < 30 el golpe solo sacude (flinch). | Jab a 0 % (d = 5, bkb = 20, kbg = 40): KB = 28,2, solo flinch. Golpe fuerte a 0 % (d = 13, bkb = 30, kbg = 100): KB = 61,7, 240 px/s y 0,41 s de aturdimiento. | RF-13, RF-19 |
| RN-04 | Un jugador pierde una vida cuando el centro de su cadera sale de la zona de muerte del nivel (por defecto, de −1260 a 1260 px en horizontal y de −1000 a 680 px en vertical). El anfitrión también le quita la vida si lo ve fuera de la zona 1000 ms sin aviso de su PC o si no recibe datos suyos en 3000 ms. | Lanzar a un rival por el borde: pierde la vida en cuanto su cadera cruza el borde de la zona. | RF-14, RF-46 |
| RN-05 | Se reaparece a los 1500 ms del KO, en el punto de aparición más alejado de los demás jugadores, con 0 % y 2000 ms de invencibilidad, en los que el anfitrión descarta los golpes que recibe. | Golpear a un jugador recién aparecido antes de 2 s no le suma %. | RF-14 |
| RN-06 | Si la ronda empezó con 2 o más jugadores, termina cuando solo queda uno con vidas; tras 700 ms, gana ese. | Con 3 jugadores, cuando el segundo pierde su última vida, el que queda sale como `GANADOR`. | RF-15, RF-08 |
| RN-07 | La ronda dura como mucho 300 s. A las 0:00 gana quien tenga más vidas; a igualdad de vidas, quien tenga menos %; si empatan en las dos cosas, no gana nadie (`EMPATE`). | 2 jugadores con 2 vidas, uno con 40 % y otro con 60 % al acabarse el tiempo: gana el de 40 %. | RF-15, RF-08 |
| RN-08 | El KO se acredita al último jugador que confirmó un golpe a esa vida en los 5000 ms anteriores, nunca al propio jugador. | Golpe recibido a los 0 s y caída sin más golpes a los 6 s: el KO no tiene atacante. | RF-14, RF-48 |
| RN-09 | Para empezar una partida hacen falta al menos 2 jugadores; caben 4 por sesión y como mucho 2 de teclado por PC; nadie entra a mitad de partida. | Un quinto dispositivo es rechazado; un cliente que intenta entrar durante `PLAYING` vuelve a su sala con el motivo. | RF-01, RF-04, RF-44, RF-46 |
| RN-10 | Cada color lo lleva un solo jugador de la sesión (en este orden: amarillo, rojo, verde y azul) y el color decide la habilidad: amarillo `Blink`, rojo `Embestida`, verde `Pisoton` y azul `Onda de choque`. | Con los 4 colores ocupados, golpear `COLOR` muestra `NO HAY OTRO LIBRE`; el jugador rojo tiene `Embestida`. | RF-03, RF-22, RF-23, RF-24, RF-25 |
| RN-11 | Una habilidad solo se usa durante la ronda (`PLAYING`) y con su enfriamiento cumplido: `Blink` 720 ticks (6 s), `Embestida` 600 (5 s), `Pisoton` 840 (7 s) y `Onda de choque` 960 (8 s). El anfitrión rechaza un uso adelantado. | `Embestida` a los 0 s y otra vez a los 3 s: la segunda no ocurre. | RF-22, RF-23, RF-24, RF-25 |
| RN-12 | Las armas solo caen durante la ronda: la primera a los 8 s y después cada 8 a 12 s, con 3 sueltas como máximo. Un jugador sin arma coge la que toca; si dos la piden, se la queda la primera petición válida. Al perder la vida se suelta. Sin munición solo se puede lanzar. | Dos jugadores tocan la misma arma a la vez: solo el primero la lleva. | RF-27, RF-28, RF-29, RF-30 |
| RN-13 | Qué arma cae y dónde lo decide solo el anfitrión, por defecto con el criterio de Bayes. El modo del director no cambia los tiempos de caída de RN-12. | En el anfitrión, cambiar el modo en Opciones cambia la decisión de la página 5 del panel F2; el selector de un cliente no cuenta. | RF-31, RF-09 |
| RN-14 | El escudo protege a los 2 ticks de pulsar, dura como mucho 120 ticks, deja 120 ticks de enfriamiento y cubre 100° a cada lado de donde se apunta. Un golpe bloqueado no cambia el % y deja al atacante 60 ticks sin atacar; un disparo bloqueado se devuelve. | Jab de frente al escudo: 0 % y el atacante no puede atacar durante 0,5 s. | RF-20 |
| RN-15 | Los guardianes tienen 60 de aguante. Solo se lo quitan los golpes de 8 o más de daño (el jab no), las balas y las explosiones, que cuentan doble. A 0 quedan mareados 3000 ms sin atacar y vuelven a 60. No tienen vida y no mueren. | Con el golpe fuerte (13): 60 → 47 → 34 → 21 → 8 → 0 en cinco golpes; diez jabs no le quitan nada. | RF-36 |
| RN-16 | La lava, el láser, el láser de barrido y las paredes que aplastan matan al tocarlos: el anfitrión decide el KO, lo acredita como cualquier otro (RN-08) y el escudo no salva de ellos. Las demás trampas (pinchos, sierra y bola de pinchos) suman % y lanzan como un golpe sin atacante, no vuelven a dañar al mismo jugador antes de su enfriamiento y su aturdimiento llega como mucho a 36 ticks. | Tocar la lava con 0 % cuesta una vida; tocar los pinchos suma exactamente 35,0 % y lanza, sin quitar la vida al momento. | RF-33, RF-34 |
| RN-17 | Solo hay pausa en partida local: con el menú de la partida abierto se detienen el juego y el reloj de la ronda. En red nunca hay pausa ni migración de anfitrión. | En una partida local, con el menú abierto nada se mueve hasta elegir `Seguir`; en red, el menú se abre, la partida sigue y el menú dice `En linea la partida no se pausa`. | RF-05, RF-06, RF-07 |
| RN-18 | El final oculto se desbloquea con 10 victorias de jugadores de este PC (en red, solo cuenta si gana un jugador de este PC); una partida cerrada a mano o un empate no cuentan. | Con `wins = 9` en `user://settings.cfg`, una victoria local más lo muestra al volver a la sala. | RF-42 |
| RN-19 | La corona la lleva el ganador de la partida anterior; si nadie ganó, nadie la lleva; si su dueño se va, se queda sin dueño. | Tras un `EMPATE`, nadie lleva la corona en la sala. | RF-40 |
| RN-20 | En la sala los golpes también suben el %. Con 2 o más jugadores, el primero que llega a 50 % queda eliminado y a los 500 ms empieza la partida, con todos a 0 %. | Pegar a un amigo hasta 50 %: sale `EMPIEZA LA PARTIDA` y en la ronda todos empiezan en 0 %. | RF-04 |
| RN-21 | Cada guardián pasa por tres fases según la hora de la ronda: la 1 desde el inicio, la 2 desde la primera vuelta de su patrón que empieza a los 40 s y la 3 desde la primera que empieza a los 80 s; cada fase repite el patrón más deprisa (1, 0,85 y 0,7 veces el periodo). Desde la fase 2, las vueltas impares son su ataque nuevo; en la fase 3 ese ataque mata al tocarlo, y el de siempre nunca mata. | Con el periodo de 4000 ms, la fase 2 del Portero empieza a los 40 s y la 3 a los 80,8 s; en la fase 3 una de sus rocas quita la vida a quien toca, y su onda no. | RF-36, RF-55 |
| RN-22 | Al acabar una partida, si nadie pidió volver a la sala y quedan al menos 2 jugadores, el anfitrión empieza la siguiente en el nivel siguiente con los mismos jugadores; cada uno aparece en el punto de aparición libre más cercano a su posición relativa en el nivel anterior. `Salir al lobby` siempre lleva a la sala. | Con 2 jugadores, tras `GANADOR` empieza otra partida en otro nivel; si en red el cliente se va y queda un solo jugador, al acabar se vuelve a la sala. | RF-57, RF-08 |

Nota. Elaboración propia. Fuentes en el código: RN-01, `src/core/match_rules.gd:8`, `:14`; RN-02,
`src/autoload/match_state.gd:10-14` y `src/net/protocol.gd:40-42`; RN-03, `src/combat/knockback.gd:5-16`,
`data/attacks/jab.tres` y `data/attacks/strong_punch.tres`; RN-04, `src/levels/level.gd:66-67` y
`match_rules.gd:19-22`; RN-05, `match_rules.gd:16-18`, `:101-119`; RN-06, `match_rules.gd:9`, `:25-26`, `:45-58`;
RN-07, `match_rules.gd:15`, `:61-89`; RN-08, `match_rules.gd:23-24`, `:122-130`; RN-09, `src/game/round_flow.gd:47`,
`:394-401`, `protocol.gd:23` y `src/input/input_router.gd:11-13`; RN-10, `src/autoload/player_registry.gd:7-9`,
`:27-33` y `src/abilities/ability_db.gd:20-21`; RN-11, `src/abilities/ability_authority.gd:144-145`, `:338-370` y
`data/abilities/*.tres`; RN-12, `src/weapons/weapon_spawner.gd:1-22` y `src/weapons/weapon_authority.gd:16-48`, `:140`;
RN-13, `src/core/settings.gd:96-101` y `docs/DECISIONES.md:220-230`; RN-14, `data/shield.tres` y
`src/combat/shield_data.gd:17-29`; RN-15, `src/levels/mechanics/mech_guardian.gd:13-17` y
`src/levels/mechanics/mech_boss.gd:3-13`; RN-16, `src/levels/traps/trap.gd:1-5`, `:28-38` y ADR-014; RN-17, `src/game/main.gd:679-682`, `docs/PLAN.md:329` y
decisión D11 (`docs/DECISIONS.md:30`); RN-18,
`src/lobby/lore_progress.gd:3-9`, `:13`, `:46-59`; RN-19, `match_state.gd:24-26` y
`src/game/match_referee.gd:507-512`; RN-20, `src/lobby/arena_lobby.gd:12-18`, `:96-98`, `:273`; RN-21,
`src/levels/mechanics/mech_boss.gd:15-44`, `src/levels/mechanics/mech_guardian.gd:19-20` y ADR-015 y ADR-016; RN-22,
`src/game/round_flow.gd:29-33`, `:298-302`, `:328` y ADR-017.

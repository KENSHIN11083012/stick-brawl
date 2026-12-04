# 2. Diseño del juego (GDD)

El GDD es la especificación del producto: describe Super Stick Brawl desde el punto de vista de quien lo juega. De
cada apartado salen requisitos del capítulo 3, que lo citan en su columna «Origen». Lo descrito es el juego entregado
en la versión 1.0.0, con las sub-fases P1 a P10 del parcial integradas en `main` el 2026-10-26.

Unidades de todo el capítulo: 1 tick = 1/120 s (`physics_ticks_per_second=120`, `project.godot:157`); px = píxel del
mundo en la resolución base de 1920 × 1080 (`project.godot:38-39`); % = porcentaje de daño. Los valores salen de los
recursos de `data/` y de las constantes de los scripts, y se pueden comprobar en el Inspector de Godot o en el script
citado. Los textos que ve el jugador se escriben como en el código, sin tilde (`Pisoton`, `Salir del juego`).

## 2.1 Concepto

Tabla: Ficha del concepto {#tab:d2-concepto}

| Aspecto | Descripción |
|---|---|
| Título | Super Stick Brawl (`config/name`, `project.godot:13`). Versión entregada: 1.0.0 (tag `v1.0.0` del repositorio) |
| Pitch | Juego de lucha de plataformas para 2 a 4 jugadores en el que muñecos de palo con física de muñeco de trapo se pelean por una corona. Cada golpe sube el % del rival y, cuanto más alto, más lejos sale; quien lo saca del escenario le quita una vida. |
| Género y subgénero | Lucha 2D. Subgénero: *platform fighter* (lucha de plataformas con reglas de % y vidas) y *brawler* con ragdoll (cuerpos físicos que caen y salen volando). Multijugador competitivo; no hay rivales controlados por la máquina |
| Objetivo del jugador | Sacar a los rivales de la zona de muerte hasta ser el único con vidas, o tener más vidas (y, a igualdad, menos %) cuando el reloj llega a 0:00 |
| Público objetivo | Grupos de 2 a 4 personas que juegan juntas, desde 12 años (apartado 2.1.1) |
| Clasificación estimada | ESRB E10+ y PEGI 12 (@tab:d2-clasificacion) |
| Plataforma | Windows 10 y 11 de 64 bits (x86_64): preset `Windows Desktop` de `export_presets.cfg`, driver `d3d12`. Se distribuye como zip que se descomprime y se ejecuta, sin instalador (RNF-07). Descarga: [https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl) |
| Dispositivos de entrada | Teclado con dos disposiciones en el mismo teclado (KB1 y KB2), ratón para apuntar con KB1 y mandos con la disposición de Xbox (`src/input/gamepad_input_provider.gd:3-7`). Hasta 4 jugadores por sesión y como mucho 2 de teclado por PC (RN-09) |
| Modos de juego | En el mismo PC; en red local (crear, buscar o unirse por IP, puerto 24565); por internet con Epic Online Services y un código de sala de 6 letras y números (Epic Games, s. f.). Una partida es una sola ronda (`rounds_per_match = 1`, `src/game/round_flow.gd`) y las partidas se encadenan: al acabar una, la siguiente empieza en otro nivel con los mismos jugadores (ADR-017) |
| Motor y física | Godot 4.7.2 con GDScript (ADR-011); motor de física Rapier 2D 0.36.0 (appsinacup, s. f.; ADR-002); stickmen hechos con `RigidBody2D` y `PinJoint2D`, sin `CharacterBody2D` (ADR-010) |
| Producción | El código se escribió con ayuda de agentes de IA (Claude Code: hasta el commit `a383a78`, del 2026-10-26, 168 commits con coautoría de Claude Opus 5.5 y 2 de Claude Fable 5.1). El arte, la música y los efectos de sonido se generan por código, sin archivos de terceros ni IA generativa (apartado 2.7, @tab:licencias) |

Nota. Elaboración propia a partir de `project.godot`, `export_presets.cfg` y el historial de git.

### 2.1.1 Público objetivo

El juego está pensado para jugar en grupo, en el mismo sitio o a distancia:

- Edad: desde 12 años, en línea con la clasificación PEGI estimada (@tab:d2-clasificacion). Es una estimación del
  equipo.
- Situación de juego: de 2 a 4 personas que se conocen, en el mismo PC (hasta dos en el mismo teclado y los demás con
  mando) o cada una en su PC, por red local o por internet.
- Duración: sesiones cortas. Una ronda dura como mucho 300 s; al acabar, la partida siguiente empieza sola en otro
  nivel, y se vuelve a la sala de entrada cuando el grupo lo pide desde el menú de la partida.
- Experiencia previa: no hace falta. Quien conoce *Super Smash Bros.* (HAL Laboratory, 1999) reconoce el % y las
  vidas; quien no, tiene la ayuda en pantalla y la tabla `CONTROLES` de Opciones (@tab:controles).

### 2.1.2 Clasificación de contenido estimada

El juego no ha pasado por ninguna clasificación oficial. La tabla da la estimación del equipo con los criterios
publicados por cada sistema (Entertainment Software Rating Board, s. f.; PEGI, s. f.).

Tabla: Clasificación de contenido estimada {#tab:d2-clasificacion}

| Sistema | Clasificación estimada | Descriptores | Justificación por el contenido del build |
|---|---|---|---|
| ESRB | E10+ (*Everyone 10+*) | *Cartoon Violence*; elemento interactivo *Users Interact* | Violencia de caricatura: muñecos de palo sin cara ni sangre (los golpes sacan chispas) que salen volando y reaparecen enteros a los 1,5 s (RN-05). El KO es salir de la pantalla, no se muestra ninguna muerte. Hay armas de fuego dibujadas con nombres de armas reales (`AK-47`, `M16`, `M1`, `Desert Eagle`) y explosiones, por eso no se propone E. En red, el nombre que escribe cada jugador (hasta 16 caracteres, `PlayerNames.MAX_LENGTH`) se ve en los demás PC; no hay chat. Sin lenguaje soez, sexo, drogas ni compras |
| PEGI | 12 | Violencia | La violencia no es realista, pero va contra figuras de forma humana y con armas de fuego; la etiqueta PEGI 12 incluye la violencia no realista contra personajes de aspecto humano. Sin las armas de fuego encajaría en PEGI 7. No hay escenas de miedo, lenguaje soez, juego de apuestas ni compras dentro del juego |

Nota. Estimación del equipo con los criterios de Entertainment Software Rating Board (s. f.) y PEGI (s. f.). Las armas
salen de `src/core/content_db.gd:92-110`; el nombre de jugador, de `src/core/player_names.gd:12`.

### 2.1.3 Referentes

Tabla: Referentes y lo que se toma de cada uno {#tab:d2-referentes}

| Referente | Lo que se toma | Dónde está en el juego | Lo que no se toma |
|---|---|---|---|
| *Stick Fight: The Game* (Landfall Games, 2017) | Muñecos de palo con física de ragdoll; armas que caen del cielo durante la ronda; partidas cortas entre amigos que pasan solas al nivel siguiente; trampas que matan al tocarlas; el cuerpo que corre inclinado y se lanza entero en cada golpe, con una media luna blanca en el puñetazo; el estilo visual: fondo azul marino oscuro, figura fina de un solo color y rótulos en mayúsculas (`docs/ESTILO.md:3-40`); saltar también con «arriba» | `Stickman` y `StickmanView`; `WeaponSpawner`; `RoundFlow.chain_matches`; `Trap.LETHAL_KINDS`; `StrikeTrail`; `KeyboardInputProvider` (`kb1_jump` incluye W) | Sus recursos y su nombre: la regla del proyecto es «parecerse en estilo, no copiar» (`docs/ESTILO.md:3-9`) y el nombre no contiene «Stick Fight» (`docs/PLAN.md`, sección 1) |
| *Super Smash Bros.* (HAL Laboratory, 1999) | El % de daño que no quita vida, sino que hace salir más lejos; una fórmula de knockback de ese tipo; las vidas; el KO al salir de la zona de muerte; el escudo; el ataque cargado; el límite de tiempo con victoria por vidas | `Knockback.compute`, `MatchRules`, `ShieldController`, `AttackController` | El nombre, que no contiene «Smash» |
| *Untitled Goose Game* (House House, 2019) | Contar la historia sin diálogos, con lo que hacen los personajes y con detalles del escenario (`docs/LORE.md:3-5`) | `IntroOverlay`, `CrownLoop`, `CrownCeremony`, `EndingOverlay`, `ThemeStory` (apartado 2.2) | — |
| Videos de stickmen de Alan Becker (Becker, s. f.), referente de animación | Los principios con los que se animó la introducción: anticipación, impacto, parones, seguimiento y cámara que se acerca a cada golpe (`docs/LORE.md:83-85`) | `IntroOverlay.IntroScene` | Sus personajes y sus escenas |

Nota. Elaboración propia.

### 2.1.4 Propuesta de valor

Frente a los referentes, Super Stick Brawl ofrece:

- Física de ragdoll y reglas de % en el mismo juego. El % y el knockback deciden cuánto sale volando un jugador, y el
  ragdoll hace que cada caída sea distinta.
- Cuatro movimientos especiales, uno por color de jugador (`Blink`, `Embestida`, `Pisoton`, `Onda de choque`): elegir
  color cambia la forma de pelear.
- Hasta 4 jugadores en un PC (dos en el mismo teclado y los demás con mando), o por internet con un código de sala
  sin dar la IP (RF-45).
- Un director de armas que decide qué arma cae y dónde con criterios de la teoría de decisiones (Bayes por defecto) y
  un panel (F2) que muestra el análisis de la partida. Es el proyecto de aula de Teoría de Decisiones (RF-31, RF-48).
- Una historia sin texto que no interrumpe la partida (apartado 2.2).
- Arte, música y sonido hechos por código: el juego no depende de recursos de terceros.

## 2.2 Historia y personajes

### 2.2.1 Premisa y conflicto

Premisa (`docs/LORE.md:9-10`): un día cae del cielo una corona en el mundo de los stickmen y desde entonces todos se
pegan por ella. Nadie la conserva mucho tiempo y la pelea no se acaba nunca.

Conflicto: los cuatro clanes, uno por color, quieren la corona. Ninguno es el héroe; la protagonista es la corona.
En el castillo, cuatro guardianes protegen un trono vacío sin saber muy bien por qué: guardan algo que no está. La
corona y las armas caen del cielo y nunca se ve quién las tira. El tono es cómico y absurdo: muñecos de palo que
tropiezan, salen volando y vuelven corriendo a por más (`docs/LORE.md:12-22`).

### 2.2.2 Estructura narrativa y presentación en el juego

- Inicio: la introducción muda plantea el conflicto (cae la corona y empieza la pelea).
- Desarrollo: las partidas. El mural de la sala repite la idea, el fondo de cada tema muestra un momento del viaje de
  la corona, el ganador anterior la lleva puesta y los guardianes la custodian en los mapas del tema `Jefes`.
- Cierre: al final de cada partida con ganador, la ceremonia de la corona. Con 10 victorias en el PC, el final oculto
  cierra la historia: la corona llega al trono y alguien la vuelve a robar.

La narrativa no tiene escenas al empezar cada nivel: se cuenta con la introducción, el fondo de cada tema, la corona y
la ceremonia, sin cortar la partida.

La guía del parcial final pide que la historia se vea cada vez que se inicia una partida nueva, no solo la primera vez
que se abre el juego (Tabla 3). En la versión 2.0.0 la introducción completa sigue saliendo solo la primera vez
(`progress/intro_seen`), como en la versión 1.0.0 (hallazgo G1-02). A partir de la segunda vez, la historia se ve en
el mural de la sala local (`CrownLoop`), que repite la misma escena en pequeño y en bucle y está a la vista cada vez
que se vuelve a la sala para empezar a jugar, y en la ceremonia de la corona de cada partida con ganador. El juego no
se cambió para el parcial final: la sección 1.9 (D-02) y ADR-020 explican por qué, y su aceptación queda a criterio
del docente.

El juego tiene una sola escena de juego, `src/game/main.tscn` (más las de los niveles hechos a mano). Las piezas de la
historia no son escenas `.tscn` propias: son nodos que crea el código dentro de `Main`. La @tab:d2-piezas-narrativa da
para cada pieza su clase, su script y el nodo donde vive.

Tabla: Piezas de la narrativa y dónde se implementan {#tab:d2-piezas-narrativa}

| Parte | Pieza | Qué se ve | Clase y script | Nodo | Cuándo sale | RF |
|---|---|---|---|---|---|---|
| Inicio | Introducción | La corona cae en el claro del Bosque; los cuatro clanes se la quitan con sus habilidades; sale disparada al cielo y todos corren tras ella. Termina con el título `SUPER STICK BRAWL`, el único texto | `IntroOverlay` (`src/ui/intro_overlay.gd`), con la escena interna `IntroOverlay.IntroScene` (`extends MuteScene`) | `Main/UI/IntroOverlay` | La primera vez que se abre el juego (`progress/intro_seen = 0`). 16 s de escena (unos 18,7 s reales con las cámaras lentas). Se salta con cualquier tecla o botón | RF-39 |
| Desarrollo | Mural | La idea de la introducción en pequeño y en bucle, tenue, detrás de los jugadores | `CrownLoop` (`src/lobby/crown_loop.gd`, `extends MuteScene`) | `CrownLoop`, en la pared de la sala local de `ArenaLobby` | Siempre en la sala local; bucle de 9 s, sin sonido | RF-41 |
| Desarrollo | Viaje de la corona | Un dibujo tenue, sin texto, de lo que pasó con la corona en cada tema | `ThemeStory` (`src/fx/theme_story.gd`) | `Main/FxRig/Backdrop/ThemeStory` | En cada mapa de un tema distinto de `Clasico` | RF-41 |
| Desarrollo | Corona del ganador | La corona sobre la cabeza de quien ganó la partida anterior | `Crown` (`src/fx/crown.gd`) | Nodo `Crown` sobre el stickman | En la sala y en la partida siguiente | RF-40 |
| Desarrollo | Guardianes del trono | Cuatro jefes que atacan a todos con un patrón propio, cada vez más rápido y peligroso según avanza la ronda | `MechBoss` y sus subclases `BossDoorkeeper`, `BossArmour`, `BossJester`, `BossThrone` (`src/levels/mechanics/`) | Pieza `Trap<n>` del nivel, creada por `TrapAuthority` | Mapas 160 a 163 del tema `Jefes` | RF-36 |
| Cierre de cada partida | Ceremonia | El ganador levanta la corona, se la pone y lo celebra; los demás quedan tirados a los lados, encima del texto `GANADOR` y su nombre | `CrownCeremony` (`src/fx/crown_ceremony.gd`, `extends MuteScene`) | `Main/UI/ResultsOverlay`, en `CeremonySlot/Ceremony` | En `MATCH_END` con ganador; 2,4 s | RF-40 |
| Cierre de la historia | Final oculto | En la sala del trono, entre los cuatro guardianes dormidos, Rojo deja la corona en el trono y se arrodilla; Amarillo aparece de un Blink, la coge y sale corriendo, y Rojo sale detrás. Fundido a negro | `EndingOverlay` (`src/ui/ending_overlay.gd`) y `LoreProgress` (`src/lobby/lore_progress.gd`) | `Main/UI/EndingOverlay`; `Main/ArenaLobby/LoreProgress` | La primera vez que se vuelve a la sala después de la décima victoria de un jugador de este PC (con las partidas encadenadas, al salir con `Salir al lobby`); después, al golpear la corona sin rótulo de la sala local. 15 s | RF-42 |

Nota. Elaboración propia a partir del código citado. Todas las escenas mudas usan el mismo dibujo de stickman del
juego (`StickmanView`) con poses de guion (`ScenePose`) y sin física: lo que se ve depende solo del tiempo
(`src/fx/mute_scene.gd`).

El fondo `ThemeStory` dibuja, según el tema del mapa: en `Bosque`, el hoyo que dejó la corona al caer, con ella
encima; en `Fabrica`, una cinta con coronas falsas; en `Laser`, un pedestal vacío entre dos láseres; en `Lava`, una
corona derretida; en `Halloween`, fantasmas de antiguos dueños con corona; en `Castillo`, el trono vacío; y en
`Jefes`, las siluetas de los cuatro guardianes (`src/fx/theme_story.gd:6-17`). El código también tiene dibujos para
`Desierto`, `Oeste` e `Invierno`, pero esos temas no tienen mapas y no se ven en el build.

La @tab:d2-intro resume la introducción, que es la pieza que plantea el conflicto.

Tabla: Introducción muda, momento a momento {#tab:d2-intro}

| Tiempo de escena (s) | Qué pasa | Qué presenta |
|---|---|---|
| 0 a 1,4 | La corona cae del cielo en el claro del Bosque, de noche: golpe, cráter, polvo y sonido `explosion_small` | La corona y su origen desconocido |
| 2,2 | Amarillo aparece de un Blink y coge la corona | El clan amarillo y su habilidad |
| 3,62 a 3,93 | Rojo llega con su Embestida y Amarillo la esquiva con otro Blink | El clan rojo y su habilidad |
| 4,9 a 5,44 | Rojo falla un puñetazo y mete un uppercut a cámara lenta | El golpe y el lanzamiento |
| 6,52 a 6,84 | Verde cae con su pisotón y la onda lanza a Rojo | El clan verde y su habilidad |
| 7,25 a 7,95 | Azul, de brazos cruzados, frena a Verde con su Onda de choque y la corona le cae en la mano | El clan azul y su habilidad |
| 8,92 a 9,02 | Rojo atraviesa otra onda de Azul con una Embestida; la corona sale disparada al cielo (cámara lenta, sonido `ko`) | El conflicto: nadie la conserva |
| 11,9 | Todos miran arriba y salen corriendo tras la corona, cada uno a su manera | La pelea sigue |
| 13,8 a 16,0 | Fundido al título `SUPER STICK BRAWL` con el sonido `round_end`; al terminar emite `closed` | Título del juego |

Nota. Tiempos de las constantes de `IntroOverlay.IntroScene` (`src/ui/intro_overlay.gd:59-89`, `:122-366`). Versión
rehecha en el commit `7000834` (2026-10-21).

### 2.2.3 Por qué una narrativa sin texto

La historia se cuenta solo con imágenes, como en *Untitled Goose Game* (House House, 2019), que no usa diálogos y deja
que la historia salga de lo que hacen los personajes. Las razones:

- Es un juego de 2 a 4 personas frente a la misma pantalla. Un texto lo lee una persona a su ritmo; una escena muda la
  entienden todas a la vez y no frena la partida.
- El conflicto es simple (todos quieren la corona) y se puede mostrar con acciones.
- La introducción presenta a cada clan usando su habilidad: enseña los personajes y los movimientos especiales a la
  vez, con el mismo dibujo y las mismas habilidades del juego.
- No hay textos de historia que traducir ni que mantener al cambiar el juego.
- La historia está dentro del build: la introducción plantea el conflicto, el mural y los fondos lo desarrollan y la
  ceremonia y el final oculto lo cierran. La introducción solo sale la primera vez (RF-39); para volver a verla hay
  que poner `intro_seen` a 0 en la sección `[progress]` de `user://settings.cfg`. En el nivel completo (mapa 160) el
  conflicto se recuerda con el fondo del tema `Jefes` y con la corona del ganador anterior. Que la introducción
  completa no salga en cada partida nueva es la desviación D-02 (1.9).

### 2.2.4 Fichas de personaje

Los cuatro personajes jugables son los clanes. No tienen nombre: se llaman por su color, que el jugador elige en la
sala con la caja `COLOR`. Los colores son únicos en la sesión y el color decide la habilidad (RN-10;
`AbilityDB.get_for_color`). Los cuatro usan el mismo cuerpo y los mismos parámetros (`data/stickman_config.tres`); solo
cambia la habilidad. En la partida cada uno lleva el nombre de su jugador (`Jugador N` o el que se escriba en Opciones).

Tabla: Fichas de los personajes jugables (clanes) {#tab:d2-clanes}

| Personaje | Rol | Motivación | Habilidad | Aspecto | Comportamiento (carácter en las escenas) |
|---|---|---|---|---|---|
| Amarillo (`color_id` 0) | Jugable | Quedarse con la corona | `Blink` (`AbilityBlink`): teletransporte de hasta 200 px; enfriamiento 720 ticks (6 s) | Stickman fino y plano, sin cara, todo en amarillo (1.0, 0.85, 0.2) (`PlayerRegistry.COLORS`; dibujo de `StickmanView`) | Nervioso y escurridizo: aparece donde no debe, se lleva la corona y desaparece. En la intro la coge primero; en el final la roba |
| Rojo (`color_id` 1) | Jugable | Quedarse con la corona | `Embestida` (`AbilityDash`): arranque horizontal a 1250 px/s que golpea (10 %); enfriamiento 600 ticks (5 s) | Igual, en rojo (0.95, 0.3, 0.25) | Cabezota: va siempre de frente. En el final es quien lleva la corona al trono |
| Verde (`color_id` 2) | Jugable | Quedarse con la corona | `Pisoton` (`AbilityStomp`): picado desde el aire y onda al aterrizar (8 %); enfriamiento 840 ticks (7 s) | Igual, en verde (0.35, 0.85, 0.4) | Grandón y pesado: llega el último, pero cuando cae tiembla todo |
| Azul (`color_id` 3) | Jugable | Quedarse con la corona | `Onda de choque` (`AbilityShockwave`): empujón en cono de 170 px (5 %); enfriamiento 960 ticks (8 s) | Igual, en azul (0.3, 0.6, 1.0) | El listillo: pelea de lejos y espera a que los demás se cansen |

Nota. Carácter de `docs/LORE.md:30-35`; colores de `src/autoload/player_registry.gd:27-33`; habilidades de
`data/abilities/*.tres` (detalle en @tab:movimientos).

Tabla: Fichas de los personajes no jugables {#tab:d2-no-jugables}

| Personaje | Rol | Motivación | Habilidades | Aspecto | Comportamiento |
|---|---|---|---|---|---|
| La corona (`Crown`) | Protagonista; objeto que todos quieren | No tiene: es el objeto del conflicto. Cae del cielo y nunca se ve quién la tiró | Ninguna | Corona dibujada por código, dorada `COLOR` (1.0, 0.8, 0.2) con banda `COLOR_BAND` (0.86, 0.6, 0.1), de 24 × 15 px sobre la cabeza (`src/fx/crown.gd:16-19`) | La lleva el ganador de la partida anterior, en la sala y en la partida siguiente; si nadie ganó, nadie la lleva (RN-19) |
| El Portero (`BossDoorkeeper`, "el Portero") | Guardián del mapa 160 `La puerta del castillo` (nivel completo) | Proteger el trono vacío, sin saber muy bien por qué | Golpe al suelo con dos ondas (`Onda del Portero`: 30 %, 70°). Ataque nuevo: lluvia de tres rocas que caen del techo en sitios fijos | Stickman de piedra enorme: cuerpo de 150 × 230 px y cabeza de radio 52 px, gris piedra con ojos naranjas | En cada vuelta (4000 ms en la fase 1): levanta los brazos 800 ms antes del golpe, mientras el suelo que van a recorrer las ondas se marca en rojo, y al 60 % de la vuelta pega al suelo; dos ondas salen a 700 px/s a ras de suelo, una a cada lado. Se esquiva saltando. Las rocas se marcan en rojo en el suelo 900 ms antes de caer y se esquivan apartándose |
| La Armadura Vacia (`BossArmour`) | Guardiana del mapa 161 `La armeria` | La misma | Lanza su espada como un bumerán (`Espada de la Armadura`: 26 %, 35°). Ataque nuevo: tajo bajo, la misma espada a ras de suelo | Armadura de acero sin nadie dentro: cuerpo de 110 × 250 px y casco de 76 × 70 px | Levanta la espada 700 ms antes y al 35 % de la vuelta la lanza a 90 px del suelo; va y vuelve en 1800 ms, una vuelta hacia la derecha y la siguiente hacia la izquierda. Agachado, la espada le pasa por encima. El tajo bajo vuela a 22 px del suelo y se esquiva saltando. Mareada, se le cae el casco |
| El Bufon (`BossJester`) | Guardián del mapa 162 `La sala del bufon` | La misma; es el único que se ríe de todo | Tira tartas (no hacen nada) y bombas de broma (`Bomba del Bufon`: 25 %, 80°; radio 95 px). Ataque nuevo: una bomba gigante con el doble de radio (190 px) | Bufón sentado: cuerpo de 120 × 130 px, cabeza de radio 40 px, traje morado con cascabeles | Tres lanzamientos en arco por vuelta (al 20, 40 y 60 % de la vuelta); una sombra marca dónde cae cada uno y lo que alcanza una bomba se marca en rojo; el punto de caída sale de una cuenta fija, sin azar |
| El Trono (`BossThrone`) | Guardián del mapa 163 `El salon del trono` | No quiere a nadie sentado: es lo único del castillo que no quiere la corona | Aplasta el asiento y lanza hacia fuera (`Aplastamiento del Trono`: 28 %, 55°). Ataque nuevo: rayo de los ojos a la altura del pecho, a los dos lados | Trono de madera de 200 × 300 px con ojos tallados en el respaldo | Abre los ojos 900 ms antes y al 55 % de la vuelta aplasta durante 260 ms una zona de 340 × 190 px; se esquiva alejándose del centro. El rayo va a 80 px del suelo, se avisa con una línea roja 900 ms antes y se esquiva saltando o desde una plataforma |

Nota. Comportamiento de los guardianes de `src/levels/mechanics/boss_doorkeeper.gd`, `boss_armour.gd`,
`boss_jester.gd` y `boss_throne.gd` (comentario de cada clase y constantes); daño y ángulo de `data/traps/boss_*.tres`;
nombres de `HazardAnchor.KIND_NAMES` (`src/levels/hazard_anchor.gd`); motivación de `docs/LORE.md:55-72`. Los cuatro
comparten las reglas de `MechBoss` y `MechGuardian` (RN-15 y RN-21): aguante 60; solo les quitan aguante los golpes
de 8 o más de daño, las balas y las explosiones (×2); sin aguante quedan mareados 3000 ms, con estrellas sobre la
cabeza y sin atacar; no tienen vida, no se les mata y no son sólidos. Tienen tres fases según la hora de la ronda
(0 a 40 s, 40 a 80 s y desde 80 s), cada una más rápida (la vuelta dura 1, 0,85 y 0,7 veces los 4000 ms), con los
ojos y un aura del color de la fase y un destello y un rugido (`trap_boss_roar`) al cambiar. Desde la fase 2, las
vueltas impares son del ataque nuevo; en la fase 3 ese ataque mata al tocarlo (ADR-015 y ADR-016). Sus golpes
suman de 25 a 30 % y sacan del nivel desde un 75 % aproximado, nunca con menos del 30 %. Sus estados están en
@fig:estados-jefe.

## 2.3 Mecánicas, core loop y reglas

### 2.3.1 Mecánicas principales

Tabla: Mecánicas principales {#tab:d2-mecanicas-principales}

| Mecánica | Descripción | Propósito en la experiencia | Parámetros (valor y unidad) | Datos y script | RF |
|---|---|---|---|---|---|
| Movimiento del ragdoll | El stickman es un ragdoll activo: 11 `Segment` (`RigidBody2D`) unidos por 10 `PinJoint2D` que se tienen en pie con músculos simulados, sobre Rapier 2D a 120 ticks/s. Corre inclinado hacia delante con zancadas largas y levanta polvo, salta, se agacha y baja de plataformas atravesables. De pie se queda recto y quieto; en el aire el cuerpo gira libre | Control preciso dentro de un cuerpo físico: cada caída y cada golpe se ven distintos | `run_speed` 420 px/s; `jump_speed` 652 px/s; `coyote_ticks` 12 ticks (0,1 s); `jump_buffer_ticks` 18 ticks (0,15 s); `crouch_delay_ticks` 15 ticks; más en @tab:d2-movimiento | `data/stickman_config.tres`; `src/stickman/stickman.gd`, `jump.gd`, `locomotion.gd`, `stickman_config.gd` | RF-17, RF-26, RF-53, RF-56 |
| % de daño y knockback | Cada golpe confirmado suma su daño al % de la víctima. El anfitrión calcula el lanzamiento con `Knockback.compute`, que crece con el % | La tensión sube durante la ronda: con más %, el mismo golpe lanza más lejos | % en décimas, de 0 a 999,9 %; flinch (sacudida sin lanzamiento) con KB < 30; velocidad = KB × 3,9 px/s, tope 2600 px/s; aturdimiento de 0,1 a 1,2 s | `src/combat/knockback.gd`; `src/combat/combat_authority.gd`; `src/autoload/match_state.gd` | RF-13 |
| Golpes y apuntado | El ataque sale al soltar el botón: un toque da el `Jab`; mantener 0,3 s o más da el `Golpe fuerte`. El cuerpo entero acompaña el golpe: el pecho se inclina hacia el blanco y las piernas se abren en zancada, y una media luna blanca marca el recorrido del puño. Cada uno de los 11 segmentos del cuerpo recibe golpes, y un golpe horizontal alcanza a un rival tumbado en el suelo. Golpes, escudo, habilidades y armas van hacia donde se apunta | Dos opciones de riesgo: golpe rápido o golpe cargado que lanza lejos | Valores de cada ataque en @tab:d2-ataques; inclinación del pecho de unos 73° con el `Jab` y unos 85° con el `Golpe fuerte` | `data/attacks/*.tres`; `src/stickman/attack_controller.gd`; `src/combat/hurtbox.gd`, `hitbox.gd`; `src/fx/strike_trail.gd`; `src/input/input_router.gd` | RF-19, RF-21, RF-51, RF-53, RF-54 |
| Escudo | Se levanta hacia donde se apunta. Un golpe de frente no suma %, deja al atacante sin poder atacar y un disparo bloqueado se devuelve | Defenderse y castigar al que ataca de frente | `raise_ticks` 2 ticks; `max_hold_ticks` 120 ticks (1 s); `cooldown_ticks` 120 ticks (1 s); `attacker_lockout_ticks` 60 ticks (0,5 s); `cover_degrees` 100° a cada lado | `data/shield.tres`; `src/stickman/shield_controller.gd` | RF-20 |
| KO y vidas | Quien saca la cadera de la zona de muerte (`Level.blast_rect`) pierde una vida y, si le quedan, reaparece | Un objetivo claro: sacar al rival del escenario | 3 vidas; reaparición a los 1500 ms con 0 %; invencible 2000 ms; `blast_rect` por defecto `Rect2(-1260, -1000, 2520, 1680)` | `src/core/match_rules.gd`; `src/game/match_referee.gd`; `src/levels/level.gd` | RF-14 |
| Habilidad por color | Cada color tiene un movimiento especial con enfriamiento (apartado 2.4) | Cada jugador se mueve distinto y elegir color es una decisión | `cooldown_ticks` de 600 a 960 ticks (5 a 8 s) | `data/abilities/*.tres`; `src/abilities/` | RF-22 a RF-25 |
| Armas | Caen del cielo durante la ronda; se cogen al tocarlas, se usan con atacar y se lanzan con lanzar. Con un arma de fuego vacía, sobre la cabeza del jugador sale `SIN BALAS` y la tecla para lanzarla | Cambian el ritmo de la pelea y son un recurso que disputar | 19 armas: 14 de fuego, 2 cuerpo a cuerpo y 3 lanzadores; la primera cae a los 8000 ms y después cada 8000 a 12 000 ms; como mucho 3 sueltas | `data/weapons/*.tres`; `src/weapons/weapon_authority.gd`, `weapon_spawner.gd`, `empty_gun_marker.gd` | RF-27 a RF-30, RF-52 |

Nota. Elaboración propia a partir de los archivos citados.

Tabla: Parámetros de movimiento del stickman {#tab:d2-movimiento}

| Parámetro (`StickmanConfig`) | Valor | Unidad | Qué controla |
|---|---|---|---|
| `run_speed` | 420,0 | px/s | Velocidad de carrera con la entrada a fondo |
| `move_deadzone` | 0,2 | 0 a 1 | Por debajo de esta entrada no se mueve |
| `move_accel_ground` / `move_accel_air` | 2800,0 / 1400,0 | px/s² | Tope de aceleración en el suelo y en el aire |
| `jump_speed` | 652,0 | px/s | Salto desde el suelo (ápice de unos 200 px) |
| `air_jump_speed` | 560,0 | px/s | Salto en el aire (doble salto) |
| `air_jumps` | 1 | saltos | Saltos en el aire por vuelo; se recargan al tocar el suelo |
| `coyote_ticks` | 12 | ticks (0,1 s) | Margen para saltar desde el suelo después de dejar un borde |
| `jump_buffer_ticks` | 18 | ticks (0,15 s) | Una pulsación de salto sigue valiendo si se aterriza en ese margen |
| `drop_ticks` | 42 | ticks (0,35 s) | Tiempo que se apaga la plataforma atravesable al bajar de ella |
| `max_launch_speed` | 2600,0 | px/s | Tope de la velocidad de lanzamiento |
| `hitstun_recover_ticks` / `hitstun_light_recover_ticks` | 72 / 30 | ticks (0,6 / 0,25 s) | Recuperación tras caer flojo del todo / tras solo tambalearse |
| `crouch_threshold` | 0,5 | 0 a 1 | Cuánto hay que empujar abajo para agacharse |
| `crouch_delay_ticks` | 15 | ticks (0,125 s) | Tiempo con abajo mantenido, de pie y quieto, antes de agacharse; así abajo + saltar no agacha |
| `crouch_drop` | 32,0 | px | Lo que baja la cadera al agacharse |

Nota. Valores de `data/stickman_config.tres:43-125`; los de agacharse son los valores por defecto de
`StickmanConfig` (`src/stickman/stickman_config.gd:234-242`), que el recurso no cambia.

Tabla: Ataques del jugador {#tab:d2-ataques}

| Ataque (`display_name`) | `damage` (%) | `base_knockback` | `knockback_growth` | `angle_degrees` (°) | `reach` (px) | `charge_ticks` | `startup` / `active` / `recovery` (ticks) | `cooldown_ticks` |
|---|---|---|---|---|---|---|---|---|
| `Jab` | 5,0 | 20 | 40 | 30 | 60 | 0 | 8 / 6 / 18 | 36 |
| `Golpe fuerte` | 13,0 | 30 | 100 | 40 | 70 | 36 | 8 / 8 / 18 | 72 |
| `Espadazo` (con la `Espada`) | 12,0 | 30 | 90 | 35 | 90 | 0 | 10 / 6 / 20 | 48 |
| `Lanzazo` (con la `Lanza`) | 8,0 | 20 | 140 | 25 | 140 | 0 | 12 / 6 / 24 | 60 |

Nota. Valores de los recursos `AttackData` `data/attacks/jab.tres`, `strong_punch.tres`, `sword_slash.tres` y
`spear_thrust.tres`.

El lanzamiento sale de la fórmula de `Knockback.compute` (`src/combat/knockback.gd:5-16`):
`KB = ((p/10 + p*d/20) * 200/(w+100) * 1.4 + 18) * kbg/100 + bkb`, donde `p` es el % de la víctima después del golpe,
`d` el daño, `w` el peso (100), `kbg` el `knockback_growth` y `bkb` el `base_knockback`. La velocidad de lanzamiento es
`KB × 3,9` px/s (tope 2600 px/s), el aturdimiento `KB × 0,4/60` s (entre 0,1 y 1,2 s) y con KB < 30 el golpe solo
sacude (RN-03). Ejemplos calculados con la fórmula: un `Jab` a 0 % da KB 28,2 y solo sacude; un `Golpe fuerte` a 0 %
da KB 61,7, 240 px/s y 0,41 s de aturdimiento; el mismo golpe a una víctima con 100 % da KB 166,7, 650 px/s y 1,11 s.
Según el comentario de afinado, el golpe fuerte empieza a sacar del nivel de referencia hacia el 115 %
(`knockback.gd:26-30`).

### 2.3.2 Mecánicas secundarias

Tabla: Mecánicas secundarias {#tab:d2-mecanicas-secundarias}

| Mecánica | Descripción | Propósito en la experiencia | Parámetros (valor y unidad) | Datos y script | RF |
|---|---|---|---|---|---|
| Empezar en la sala | En la sala los golpes también suben el %. Con 2 o más jugadores, el primero que llega a 50 % queda eliminado y empieza la partida | Entrar en juego sin pantallas intermedias; la sala sirve de calentamiento | `ELIMINATION_PERCENT` 50 %; `START_DELAY_MS` 500 ms; cuenta atrás `COUNTDOWN_MS` 3000 ms | `src/lobby/arena_lobby.gd`; `src/game/round_flow.gd` | RF-04 |
| Trampas | `Lava` y `Laser` (se enciende y se apaga) matan al tocarlos; `Pinchos` y `Sierra` (va y viene) suman mucho % y lanzan; las cajas rompibles son sólidas y no dañan. El escudo no salva de una trampa mortal y el KO se acredita a quien golpeó a la víctima poco antes | Obstáculos que hay que evitar o usar contra el rival | Pinchos 35 % y sierra 30 %, que sacan del nivel desde un 80 % aproximado y nunca con menos del 30 %; sierra con vaivén de 4000 ms; láser apagado 2200 ms, aviso 800 ms y encendido 1000 ms; cajas con aguante 20 | `data/traps/*.tres`; `src/levels/traps/trap.gd` (`LETHAL_KINDS`); `MatchReferee.host_trap_ko` | RF-33 |
| Mecánicas de mapa | Plataformas móviles, ascensores y giratorias; cintas; plataformas fantasma; paredes que aplastan, que avisan con dientes rojos que tiemblan y matan a quien pillan; pilares que se hunden; láser de barrido, que mata al tocarlo; péndulo con bola de pinchos | Terreno que cambia y obliga a moverse | Plataforma: `travel` 240 px en `period_ms` 4000; cinta 140 px/s; fantasma 2600 / 900 / 1500 ms; pilar `sink_depth` 140 px; barrido de 5000 ms; bola de pinchos 40 % y 3200 ms | `src/levels/mechanics/mech_*.gd` | RF-34 |
| Guardianes del trono | Jefes que atacan a todos con un patrón que se aprende (@tab:d2-no-jugables), en tres fases por la hora de la ronda; desde la fase 2 alternan un ataque nuevo, que en la fase 3 mata al tocarlo | Un enemigo común con comportamiento propio en los mapas 160 a 163, que aprieta según avanza la ronda | Aguante 60; mareo 3000 ms; vuelta de 4000, 3400 y 2800 ms en las fases 1, 2 y 3; fases desde los 40 y los 80 s; daño 30, 26, 25 y 28 % | `src/levels/mechanics/mech_boss.gd`, `mech_guardian.gd`, `boss_*.gd`; `data/traps/boss_*.tres` | RF-36, RF-55 |
| Director de armas | El anfitrión decide qué arma cae y en qué zona con una matriz de pagos arma × zona y el criterio elegido en Opciones | Variedad con criterio; aplica la teoría de decisiones | Modos `Azar`, `Bayes` (por defecto), `Wald`, `Maximax`, `Hurwicz`, `Savage`, `Laplace`, `Posibilidad` | `src/weapons/weapon_director.gd`, `weapon_director_node.gd` | RF-31 |
| Corona del ganador | El ganador de la partida anterior lleva la corona en la sala y en la partida siguiente | Marca a quien hay que batir y une el juego con la historia | 1 corona; ninguna tras un `EMPATE` | `src/fx/crown.gd`; `match_referee.gd` (`host_update_crown`) | RF-40 |
| Partidas encadenadas | Al acabar una partida, tras los resultados, la siguiente empieza sola en el nivel siguiente con los mismos jugadores; cada uno aparece en el punto de aparición libre más cerca de donde quedó. Se vuelve a la sala con `Salir al lobby` o si no quedan jugadores suficientes | Jugar varias partidas seguidas sin pasar por la sala | Resultados 3000 ms; nivel siguiente según la caja `NIVEL` | `src/game/round_flow.gd` (`chain_matches`, `get_carried_spawn`) | RF-57 |
| Cámara y respuesta al golpe | La cámara encuadra a todos; cada golpe da chispas, destello y sacudida y lanza manchas del color del golpeado que caen; el KO que decide la partida va a cámara lenta; el invencible parpadea | Entender la pelea y notar cada golpe | Cámara lenta hasta escala 0,3 solo en el último KO; sacudida regulada por `Sacudida de pantalla` (0 a 100); manchas: una ráfaga por golpe flojo, dos por golpe fuerte y una por KO | `CameraRig`, `HitFeel`, `FxParticles` (`KIND_SPLAT`), autoload `GameFeel`, `data/slow_motion.tres` | RF-50, RF-54 |
| Mecánicas físicas de prueba | Cajas físicas, barriles explosivos, hielo rompible, cadenas y plataforma colgada | Probar la física antes de llevarla a los mapas | Solo en el nivel de prueba 201, con `--level=201`; no entran en la rotación | `src/levels/mechanics/mech_boxes.gd`, `mech_barrel.gd`, `mech_ice.gd`, `mech_chain.gd`, `mech_hang.gd` | RF-35 |

Nota. Elaboración propia a partir de los archivos citados. Los niveles, con sus trampas y mecánicas, se describen en
el apartado 2.5.

### 2.3.3 Core loop

La @fig:core-loop muestra los tres bucles del juego, uno dentro de otro:

- Bucle del golpe (segundos): moverse, coger un arma, atacar o usar la habilidad, subir el % del rival y lanzarlo
  fuera; o defenderse con el escudo y volver al escenario con el doble salto o la habilidad.
- Bucle de la ronda (hasta 300 s): cada KO quita una vida; con vidas se reaparece; la ronda acaba cuando queda uno con
  vidas o se acaba el tiempo.
- Bucle de la sesión (minutos): sala de entrada, partida, resultados con la ceremonia y partida siguiente en otro
  nivel, con la corona sobre el último ganador, hasta que el grupo vuelve a la sala con `Salir al lobby`.

![Core loop de Super Stick Brawl](../diagramas/core_loop_gdd.png){#fig:core-loop}

Nota. Diagrama de actividades de elaboración propia (DIAG-23, `docs/diagramas/core_loop_gdd.puml`). Las fases son
las de `MatchState.Phase` y los nombres de clases, funciones y señales son los del código. El detalle con carriles de
jugador y anfitrión está en @fig:actividad-core y el flujo de pantallas en @fig:flujo-pantallas.

### 2.3.4 Reglas

Tabla: Reglas del juego {#tab:d2-reglas}

| Regla | Valor en el build | RN |
|---|---|---|
| Vidas | 3 por jugador y ronda; cada KO quita una; sin vidas, `ELIMINADO` hasta la ronda siguiente | RN-01 |
| % de daño | Empieza en 0 en cada vida; suma el daño de cada golpe confirmado; tope 999,9 % | RN-02 |
| Lanzamiento | Fórmula de knockback del apartado 2.3.1; con KB < 30 solo sacude | RN-03 |
| KO | Se pierde una vida cuando el centro de la cadera sale de `Level.blast_rect`; el anfitrión también da el KO si ve al jugador fuera 1000 ms sin aviso o no recibe datos suyos en 3000 ms | RN-04 |
| Reaparición | A los 1500 ms, en el punto de aparición más alejado de los demás, con 0 % y 2000 ms de invencibilidad | RN-05 |
| Victoria por último en pie | Si la ronda empezó con 2 o más, cuando queda uno con vidas gana ese, tras 700 ms con cámara lenta | RN-06 |
| Tiempo, victoria por tiempo y empate | Límite de 300 s; reloj `m:ss` arriba, en rojo y parpadeando los últimos 10 s. A las 0:00 gana quien tenga más vidas; a igualdad, quien tenga menos %; si empatan en las dos cosas, `EMPATE` | RN-07 |
| Crédito del KO | El KO se acredita al último que confirmó un golpe a esa vida en los 5000 ms anteriores, nunca a uno mismo | RN-08 |
| Jugadores | Mínimo 2 para empezar; hasta 4 por sesión y 2 de teclado por PC; nadie entra a mitad de partida | RN-09 |
| Colores y habilidades | Colores únicos (0 amarillo, 1 rojo, 2 verde, 3 azul); el color decide la habilidad; las habilidades solo se usan en `PLAYING` y con el enfriamiento cumplido | RN-10, RN-11 |
| Armas | Solo caen en `PLAYING`: la primera a los 8000 ms y después cada 8000 a 12 000 ms, con 3 sueltas como máximo. Se coge al tocarla sin llevar otra; si dos la piden, gana la primera petición válida. Se suelta al perder la vida. Sin munición solo se puede lanzar | RN-12 |
| Director de armas | Solo decide el anfitrión, por defecto con el criterio de Bayes; no cambia los tiempos de caída | RN-13 |
| Escudo | Protege a los 2 ticks, dura como mucho 120 ticks y deja 120 de enfriamiento; cubre 100° a cada lado. El golpe bloqueado no cambia el % y deja al atacante 60 ticks sin atacar; el disparo bloqueado se devuelve | RN-14 |
| Guardianes | Aguante 60; solo se lo quitan los golpes de 8 o más de daño (el jab no), las balas y las explosiones (×2); a 0 quedan mareados 3000 ms sin atacar y vuelven a 60; no tienen vida | RN-15 |
| Fases de los guardianes | Fase 1 de 0 a 40 s, fase 2 desde la primera vuelta que empieza a los 40 s y fase 3 desde la primera que empieza a los 80 s; cada fase más rápida; desde la fase 2 las vueltas impares son del ataque nuevo, que en la fase 3 mata al tocarlo; el ataque de siempre nunca mata | RN-21 |
| Trampas | La lava, el láser, el láser de barrido y las paredes que aplastan matan al tocarlos, y el escudo no salva de ellos; las demás suman % y lanzan como un golpe sin atacante, no repiten daño al mismo jugador antes de su `cooldown_ticks` y su aturdimiento llega como mucho a 36 ticks | RN-16 |
| Pausa | Solo en partida local: con el menú de la partida abierto el juego y el reloj de la ronda se detienen; en red no hay pausa ni migración de anfitrión | RN-17 |
| Final oculto | Se desbloquea con 10 victorias de jugadores de este PC; una partida cerrada a mano o un empate no cuentan | RN-18 |
| Corona | La lleva el ganador de la partida anterior; si nadie ganó, nadie la lleva; si su dueño se va, se queda sin dueño | RN-19 |
| Golpes en la sala | En la sala los golpes suben el %; con 2 o más jugadores, el primero que llega a 50 % queda eliminado y a los 500 ms empieza la partida con todos a 0 % | RN-20 |
| Ronda y partida | Cada partida es una sola ronda (`rounds_per_match = 1`); `ROUND_END` dura 3000 ms y `MATCH_END` otros 3000 ms | — |
| Partidas encadenadas | Tras `MATCH_END`, el anfitrión empieza la partida siguiente en el nivel siguiente con los mismos jugadores, cada uno en el punto de aparición libre más cerca de donde quedó; se vuelve a la sala con `Salir al lobby` o si quedan menos de 2 jugadores | RN-22 |

Nota. Las reglas de negocio completas, con su ejemplo verificable, están en @tab:rn. Fuentes: `src/core/match_rules.gd`,
`src/game/round_flow.gd`, `src/lobby/arena_lobby.gd`, `src/weapons/weapon_spawner.gd`, `data/shield.tres`,
`src/levels/mechanics/mech_guardian.gd`, `src/levels/mechanics/mech_boss.gd`, `src/levels/traps/trap.gd` y
`src/lobby/lore_progress.gd`.

### 2.3.5 Condiciones de victoria y de derrota

- Victoria: ser el único con vidas (RN-06) o ganar por tiempo (RN-07). La ronda se cierra con `FIN DE RONDA` (2,4 s,
  `CountdownOverlay`) y después `ResultsOverlay` muestra `GANADOR`, el nombre del ganador y la ceremonia de la corona
  (RF-08, RF-15, RF-40).
- Derrota: quedarse sin vidas (el panel del HUD dice `ELIMINADO`) o terminar la ronda sin ganarla.
- Empate: nadie gana (tiempo agotado con las mismas vidas y el mismo %, o todos sin vidas a la vez). Sale `EMPATE`,
  sin ceremonia ni corona.
- Partida cerrada a mano: `MatchMenu` > `Salir al lobby` (anfitrión o partida local) muestra `FIN DE LA PARTIDA` y
  vuelve a la sala a los 1000 ms, aunque las partidas se encadenen; no cuenta como victoria.
- Después de los resultados: si nadie pidió volver a la sala y quedan al menos 2 jugadores, empieza la partida
  siguiente en otro nivel (RF-57, RN-22).
- Pausa y reinicio: en una partida local, abrir `MatchMenu` con Esc o Start pausa la partida: se detienen el árbol
  (`get_tree().paused`) y la hora de la partida (`NetManager.set_clock_frozen`), así que el reloj de la ronda, las
  reapariciones, los enfriamientos y las trampas siguen desde el mismo punto al elegir `Seguir`; el menú dice
  `Partida en pausa`. `Reiniciar ronda` (partida local o anfitrión), tras confirmar con `Si, reiniciar`, vuelve a
  cargar el mismo nivel con todos a 0 % y con las vidas completas. En red no hay pausa y el menú avisa `En linea la
  partida no se pausa` (RF-06, RF-07, RN-17; ADR-013; `src/game/main.gd`, `_apply_pause` y
  `_on_match_menu_restart`).

### 2.3.6 Sistema de puntaje y recursos

No hay puntos, monedas, tienda ni compras. El marcador de la ronda son las vidas y el % de cada jugador; los demás
recursos se ganan y se pierden dentro de la ronda.

Tabla: Puntaje y recursos {#tab:d2-recursos}

| Recurso | Cómo se gana o se pierde | Dónde se ve | Valores |
|---|---|---|---|
| Vidas | Se pierde una por KO; vuelven a 3 en cada ronda | HUD: un punto por vida; las perdidas, apagadas (`Hud`) | 3 |
| % de daño | Sube con cada golpe recibido; vuelve a 0 al reaparecer | HUD: cifra con un decimal que pasa de blanco (0 %) a amarillo (50 %), naranja (100 %) y rojo oscuro (150 % o más) y salta al cambiar; en la sala, sobre la cabeza | 0,0 a 999,9 % |
| Tiempo | Baja desde 5:00 | Reloj `m:ss` arriba, en rojo los últimos 10 s | 300 s |
| Arma y munición | Se coge al tocarla; cada disparo gasta una bala; se pierde al lanzarla o al perder la vida | Munición junto al panel del jugador (`AmmoHud`), con un 0 rojo más grande cuando se vacía e `INF` con la `Pistola dorada`; con el arma de fuego vacía, `SIN BALAS` sobre la cabeza y debajo la tecla para lanzarla (`F: lanzar`, `B: lanzar` o `RB: lanzar`, `EmptyGunMarker`) | De 3 balas (`Lanzacohetes`) a 200 (`Minigun`); la `Espada` y la `Lanza` no gastan |
| Habilidad | Se gasta al usarla y vuelve con el tiempo | Línea en el panel (`AbilityHudView`) y arco sobre la cabeza de los jugadores de este PC (`AbilityCooldownView`) | Enfriamiento de 5 a 8 s |
| Escudo | Tras bajarlo, 1 s sin poder subirlo | El propio escudo en el mundo (`ShieldView`) | 120 ticks |
| KO acreditados | +1 al último atacante de la vida perdida (RN-08) | No se muestra en el HUD; lo guarda `MatchState.get_ko_credits` | Por ronda |
| Corona | La gana quien gana la partida | Sobre la cabeza (`Crown`) | 1 |
| Victorias del PC | +1 por partida ganada por un jugador de este PC | No se ve; se guarda en `user://settings.cfg`, sección `[progress]`, clave `wins` | A las 10 se desbloquea el final oculto |

Nota. Fuentes: `src/ui/hud.gd:36-61`, `:99-108`; `src/weapons/ammo_hud.gd:1-19`; `data/weapons/*.tres`;
`src/autoload/match_state.gd:387`; `src/lobby/lore_progress.gd:13`.

### 2.3.7 Controles

Las acciones de juego de teclado están en el Input Map (Project Settings > Input Map), una por disposición:
`kb1_*` para el teclado 1 con ratón y `kb2_*` para el teclado 2. Se leen por tecla física, así que no dependen de la
distribución del teclado (`src/input/keyboard_input_provider.gd:1-14`; ADR-012). El mando no tiene acciones en el
Input Map: sus botones son constantes de `GamepadInputProvider.BUTTONS` (`src/input/gamepad_input_provider.gd:16-22`,
DT-09). La lista completa de acciones con sus eventos está en @tab:input-map.

Tabla: Controles de juego {#tab:controles}

| Acción | Acción del Input Map | Teclado 1 + ratón | Teclado 2 | Mando | Efecto |
|---|---|---|---|---|---|
| Mover a izquierda o derecha | `kb1_move_left`, `kb1_move_right`; `kb2_move_left`, `kb2_move_right` | A, D | Flecha izquierda, flecha derecha | Stick izquierdo o cruceta | Corre hasta 420 px/s; sin ratón, fija la dirección de apuntado |
| Arriba | `kb1_move_up`; `kb2_move_up` | W | Flecha arriba | Stick izquierdo o cruceta arriba | Apunta hacia arriba sin ratón. W y flecha arriba también saltan |
| Abajo | `kb1_move_down`; `kb2_move_down` | S | Flecha abajo | Stick izquierdo o cruceta abajo | Apunta hacia abajo; mantenido de pie y quieto, agacha; con saltar, baja de una plataforma atravesable |
| Saltar | `kb1_jump`; `kb2_jump` | W o Espacio | Flecha arriba o Ctrl | A | Salto desde el suelo (652 px/s); en el aire, doble salto (560 px/s) |
| Atacar | `kb1_attack`; `kb2_attack` | Clic izquierdo | C | X | Toque: `Jab`; mantener 0,3 s y soltar: `Golpe fuerte`. Con un arma de fuego, dispara; con la `Espada` o la `Lanza`, da su ataque |
| Bloquear | `kb1_block`; `kb2_block` | Clic derecho | V | B | Levanta el escudo hacia donde se apunta, hasta 1 s |
| Habilidad | `kb1_ability`; `kb2_ability` | Q | N | Y | Movimiento especial del color: `Blink`, `Embestida`, `Pisoton` u `Onda de choque` |
| Lanzar | `kb1_throw`; `kb2_throw` | F | B | RB | Lanza el arma que se lleva hacia donde se apunta; es también la única forma de soltarla |
| Apuntar | No es acción del Input Map | Ratón: del torso al cursor | Última dirección de movimiento | Stick derecho | Dirige golpes, escudo, habilidades y armas |

Nota. Teclas de `project.godot:45-138` (sub-fase P3); mando de `src/input/gamepad_input_provider.gd:3-22`;
apuntado de `src/input/input_router.gd:15-20`. La pantalla `CONTROLES` de Opciones (`ControlsScreen`) muestra estas
mismas teclas leídas del Input Map y, debajo, la nota `Agacharse: abajo     Bajar de una plataforma: abajo + saltar
Golpe fuerte: mantener atacar y soltar` (`src/ui/controls_screen.gd`, constante `NOTE`).

Algunas teclas de la sala y de los menús no son acciones del Input Map: están escritas en el código (DT-08).

Tabla: Teclas de la sala, los menús y las ayudas {#tab:d2-otras-teclas}

| Acción | Teclado 1 | Teclado 2 | Mando | Dónde se define |
|---|---|---|---|---|
| Unirse en la sala | W, A, S, D, Espacio, F, Q o un clic | Flechas, Enter, Ctrl, C, V, B o N | A, Start, cruceta o stick izquierdo | `DeviceJoin.ARENA_KB1_KEYS`, `ARENA_KB2_KEYS`, `ARENA_PAD_JOIN_BUTTONS` (`src/input/device_join.gd:84-106`) |
| Salir de la sala | Mantener Tab 0,7 s | Mantener Retroceso 0,7 s | Mantener Back 0,7 s | `ARENA_KB1_LEAVE_KEY`, `ARENA_KB2_LEAVE_KEY`, `ARENA_PAD_LEAVE_BUTTON`, `ARENA_LEAVE_HOLD_TICKS` 84 (`device_join.gd:112-116`) |
| Abrir el menú (en partida local, pausa) | Esc | Esc | Start | `LobbyMenu` en la sala; `MatchMenu.OPEN_KEY` y `OPEN_PAD_BUTTON` en partida (`src/ui/match_menu.gd:43-44`) |
| Moverse por los menús | Flechas, Enter, Esc | Igual | Cruceta, A, B; Start cierra | `LobbyMenu`, `MatchMenu`, `Options` |
| Saltar la introducción o el final | Cualquier tecla o botón del ratón | Igual | Cualquier botón | `IntroOverlay`, `EndingOverlay` |
| Panel de análisis | F2: abre, pasa de página y cierra tras la quinta | Igual (F2 vale desde cualquier teclado) | — | `DebugInput.KEY_ANALYSIS` (`src/input/debug_input.gd:25`) |
| Datos de red | F3 | Igual | — | `DebugInput.KEY_NET_OVERLAY` (`debug_input.gd:23`) |

Nota. Las teclas de prueba K, R, F6 y F7 solo funcionan en builds de depuración (`DebugInput.test_tools_enabled`,
commit `cc0e5b3`) y no forman parte de los controles del juego exportado.

## 2.4 Movimientos especiales

La Tabla 3 de la guía pide, además de caminar y el salto básico, al menos dos movimientos con su acción del Input Map,
sus parámetros y su estado en el diagrama de estados del jugador (@fig:estados-jugador). El build tiene diez. Los
cuatro de habilidad comparten la acción `kb1_ability` / `kb2_ability` (mando: Y): qué movimiento sale lo decide el
color del jugador (`AbilityDB.get_for_color`).

Condiciones comunes. Ningún movimiento sale con el jugador aturdido: la entrada se ignora (`Stickman._physics_process`,
`src/stickman/stickman.gd:259`). Las habilidades además piden que estén encendidas y que la fase sea `PLAYING`
(`AbilityAuthority.can_use_now`, `src/abilities/ability_authority.gd:144`), que el enfriamiento se haya cumplido y que
la habilidad acepte el uso (`Ability.prepare`). Una pulsación que no vale no se guarda (`AbilityController._try_use`,
`src/abilities/ability_controller.gd:288`; RN-11). Después, el anfitrión valida cada uso (`AbilityAuthority`).

Tabla: Especificación de movimientos especiales {#tab:movimientos}

| Movimiento | Acción (Input Map) | Condición de activación | Parámetros (valor y unidad) | Estado del jugador | Script y función |
|---|---|---|---|---|---|
| Doble salto (salto aéreo) | `kb1_jump` (W o Espacio), `kb2_jump` (flecha arriba o Ctrl); mando A | En el aire, pasado el margen de coyote (`coyote_ticks` 12 ticks), con saltos aéreos restantes y en el tick de la pulsación | `air_jump_speed` 560,0 px/s; `air_jumps` 1 salto por vuelo, que se recarga al tocar el suelo | `Jump.Action.AIR_JUMP`; señal `jumped(air)` con `air = true` (sonido `air_jump`) | `src/stickman/jump.gd`: `Jump.update` (:30); `src/stickman/stickman.gd`: `Stickman._apply_jump_action` (:1245) |
| Golpe fuerte cargado | `kb1_attack` (clic izquierdo), `kb2_attack` (C); mando X | Mantener atacar 36 ticks (0,3 s) o más y soltar; `AttackController.can_start()` (fase `IDLE`, sin enfriamiento ni castigo); sin escudo levantado y sin arma en la mano | `damage` 13 %; `base_knockback` 30; `knockback_growth` 100; `angle_degrees` 40°; `reach` 70 px; `hitbox_radius` 16 px; `lunge_speed` 380 px/s; `charge_ticks` 36; `startup_ticks` / `active_ticks` / `recovery_ticks` 8 / 8 / 18; `cooldown_ticks` 72 (0,6 s); pose de carga desde `CHARGE_POSE_DELAY_TICKS` 12 ticks; al soltar, el pecho se inclina unos 85° hacia el blanco y las piernas se abren en zancada | `AttackController.Phase.IDLE` con carga (`is_charging()`, `is_charged()`; brazo con `ChargeGlow`) → `STARTUP` → `ACTIVE` → `RECOVERY` → `IDLE` | `src/stickman/attack_controller.gd`: `AttackController.update` (:106), `_pick` (:401); `Stickman._update_attack` (:524); datos `data/attacks/strong_punch.tres` |
| Escudo (bloqueo) | `kb1_block` (clic derecho), `kb2_block` (V); mando B | Pulsar bloquear (no basta tenerlo pulsado de antes) sin enfriamiento, sin atacar ni cargar un golpe y sin una habilidad que bloquee acciones en marcha | `raise_ticks` 2; `max_hold_ticks` 120 (1 s); `cooldown_ticks` 120 (1 s); `attacker_lockout_ticks` 60 (0,5 s); `cover_degrees` 100° a cada lado del apuntado | `ShieldController.State`: `DOWN` → `RAISING` → `UP` → `DOWN` (al soltar, a los 120 ticks o al quedar aturdido); señales `shield_raised` y `shield_dropped` | `src/stickman/shield_controller.gd`: `ShieldController.update` (:42); `Stickman._update_shield` (:553), `is_shield_blocking` (:607); datos `data/shield.tres` |
| Lanzar arma | `kb1_throw` (F), `kb2_throw` (B); mando RB | Llevar un arma, no estar aturdido y pulsar lanzar | `throw_speed` de 700 a 900 px/s según el arma (`Pistola` 900); `throw_damage` 9 % (`Espada` 14 %); `throw_base_knockback` 25 (`Espada` 30); `throw_knockback_growth` 60 (`Espada` 70); `throw_angle_degrees` 35°; deja de dañar a los `THROWN_MAX_MS` 1500 ms, al tocar a alguien o al tocar el mundo | Sin estado propio del jugador: requiere control y arma en la mano; tras lanzarla queda sin arma | `src/weapons/weapon_authority.gd`: `WeaponAuthority._step_local_players` (:625), `request_throw` (:647); datos `data/weapons/*.tres` |
| `Blink` (amarillo) | `kb1_ability` (Q), `kb2_ability` (N); mando Y | Color amarillo (`color_id` 0); condiciones comunes; hueco libre de al menos `min_distance` 40 px hacia donde se apunta, sin atravesar sólidos ni acercarse a menos de 60 px del borde de la zona de muerte | `distance` 200 px; `min_distance` 40 px; `search_step` 4 px; `blast_margin` 60 px; `velocity_keep` 0,3; `cooldown_ticks` 720 (6 s); no golpea (`hit_window_ticks` 0) | Habilidad LISTA → ACTIVA (un tick; no bloquea otras acciones) → EN COOLDOWN (`AbilityController.active`) | `src/abilities/ability_blink.gd`: `AbilityBlink.prepare` (:44), `start` (:62) → `Stickman.teleport` (:1555); datos `data/abilities/blink.tres` |
| `Embestida` (rojo) | `kb1_ability` (Q), `kb2_ability` (N); mando Y | Color rojo (`color_id` 1); condiciones comunes; va hacia el lado al que se apunta o, si no, hacia donde mira | `duration_ticks` 24 (0,2 s); `ground_speed` 1250 px/s; `air_speed` 875 px/s; `exit_speed` 320 px/s; `lean_degrees` 24°; `cooldown_ticks` 600 (5 s); golpe `data/abilities/dash_attack.tres`: 10 %, `base_knockback` 30, `knockback_growth` 60, 35°, `reach` 70 px, `hitbox_radius` 28 px | Habilidad LISTA → ACTIVA 24 ticks (sin atacar ni levantar el escudo) → EN COOLDOWN | `src/abilities/ability_dash.gd`: `AbilityDash.prepare` (:37), `start` (:46), `tick` (:52); datos `data/abilities/dash.tres` |
| `Pisoton` (verde) | `kb1_ability` (Q), `kb2_ability` (N); mando Y | Color verde (`color_id` 2); condiciones comunes; en el aire y con el suelo a `min_clearance` 76 px o más de la cadera | `dive_speed` 1500 px/s; `landing_speed` 240 px/s; `horizontal_keep` 0,15; `max_dive_ticks` 240 (2 s); onda `radius` 150 px, `reach_above` 120 px, `reach_below` 40 px; `cooldown_ticks` 840 (7 s); golpe `data/abilities/stomp_attack.tres`: 8 %, `base_knockback` 55, `knockback_growth` 70, 60° | Habilidad LISTA → ACTIVA en dos tiempos, `Ability.Stage.START` (picado) e `IMPACT` (onda al aterrizar), sin atacar ni levantar el escudo → EN COOLDOWN | `src/abilities/ability_stomp.gd`: `AbilityStomp.prepare` (:49), `tick` (:63), `_land` (:84); datos `data/abilities/stomp.tres` |
| `Onda de choque` (azul) | `kb1_ability` (Q), `kb2_ability` (N); mando Y | Color azul (`color_id` 3); condiciones comunes; golpea a los rivales cuya cadera está dentro del cono | `cone_range` 170 px; `half_angle_degrees` 35°; `lift` 0,35; `active_ticks` 18; `cooldown_ticks` 960 (8 s); golpe `data/abilities/shockwave_attack.tres`: 5 %, `base_knockback` 114, `knockback_growth` 30, 19° | Habilidad LISTA → ACTIVA (instantánea; no bloquea otras acciones) → EN COOLDOWN | `src/abilities/ability_shockwave.gd`: `AbilityShockwave.start` (:34); datos `data/abilities/shockwave.tres` |
| Bajar de plataforma | `kb1_move_down` + `kb1_jump` (S + W o Espacio), `kb2_move_down` + `kb2_jump` (flecha abajo + flecha arriba o Ctrl); mando abajo + A | De pie sobre una plataforma atravesable (capa `world_oneway`) y con abajo empujado más de `DROP_STICK_THRESHOLD` 0,5 al pulsar saltar | `drop_ticks` 42 (0,35 s); `oneway_probe_length` 300 px; `oneway_release_depth` 24 px | `Jump.Action.DROP`; señal `dropped` | `src/stickman/jump.gd`: `Jump.update` (:30); `Stickman._apply_jump_action` (:1245); datos `data/stickman_config.tres:55-58` |
| Agacharse | `kb1_move_down` (S), `kb2_move_down` (flecha abajo); mando abajo | De pie, sin moverse, sin estar aturdido y con abajo empujado más de `crouch_threshold` 0,5 durante `crouch_delay_ticks` 15 ticks seguidos (así abajo + saltar baja de la plataforma sin agachar) | `crouch_drop` 32 px (la cadera baja 32 px y lo más alto del cuerpo queda a unos 64 px del suelo); pose `PoseLibrary.CROUCH`: rodillas dobladas, torso adelante y guardia | Agachado mientras se mantiene abajo (`Stickman.is_crouching()`); al soltar vuelve a estar de pie | `src/stickman/locomotion.gd` (`crouching`); `src/stickman/stickman.gd`: `Stickman.is_crouching` (:471); `src/stickman/pose_library.gd`; datos `src/stickman/stickman_config.gd:234-242` |

Nota. Valores de `data/stickman_config.tres`, `data/attacks/strong_punch.tres`, `data/shield.tres`,
`data/abilities/*.tres` y `data/weapons/*.tres`; constantes de `src/stickman/jump.gd:21`,
`src/stickman/attack_controller.gd:58` y `src/weapons/weapon_authority.gd:208`; inclinación del golpe fuerte medida en
la sub-fase P6c (`docs/STATUS.md`, sección P6c). Los estados en mayúsculas sin código
(LISTA, ACTIVA, EN COOLDOWN) son los nombres descriptivos del diagrama de estados del jugador (@fig:estados-jugador).

Cada movimiento tiene su requisito: doble salto RF-18, golpe fuerte RF-19, escudo RF-20, lanzar arma RF-27,
`Embestida` RF-22, `Blink` RF-23, `Pisoton` RF-24, `Onda de choque` RF-25, bajar de plataforma RF-17 y agacharse
RF-56. El enfriamiento
de la habilidad se ve en el HUD (`AbilityHudView`) y en un arco sobre la cabeza (`AbilityCooldownView`), y cada
habilidad tiene su sonido (`ability_blink`, `ability_dash`, `ability_stomp`, `ability_wave`).

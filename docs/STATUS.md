**Fases 0 y 1 cerradas (tags `fase-0`, `fase-1`).** **Motor de físicas: Rapier 2D 0.36.0** (ADR-002).
**Hito H1:** Erick dio el OK para pasar a la Fase 2 el 2026-10-07, sin comentarios sobre la sensación de control.
Si más adelante quiere retocar carrera, salto o aturdimiento, los valores están en `data/stickman_config.tres`.
**Sub-fase actual:** 4c terminada: el botón de atacar ya hace algo. Un toque es un jab y mantener 0.30 s y
soltar es el golpe fuerte; cada stickman tiene hitbox y hurtbox, y el PC del atacante detecta a quién toca.
**Todavía no hay daño ni vidas.** En una partida en este PC los golpes ya lanzan y aturden al rival, pero con
un apaño temporal (como si el rival estuviera siempre al 50 %); en red, los golpes aún no hacen nada.
La Fase 3 quedó terminada sin tag `fase-3` (lo pones tú, o me lo pides).
El juego arranca en un menú (Jugar en este PC, Crear partida, Unirse por IP, Salir) y de ahí a un lobby con 4
huecos donde cada dispositivo entra, elige color y se marca listo; el anfitrión empieza, se juega, y al acabar
se vuelve al lobby con los mismos jugadores. Probado con 3 stickmen (2 en el host + 1 en un cliente) y con
teclas y mandos simulados; las pantallas son de depuración (el acabado es de la Fase 9).
**Siguiente:** 4d = golpe validado por el host (`REQ_HIT` → `EV_HIT` → resultado → `EV_HIT_COMMIT`): sustituye
al apaño local y hace que los golpes funcionen igual en red.
**Siguen pendientes de la Fase 2 y son tuyos:** el hito H2 (2g: jugar con dos ventanas y latencia simulada, ver
"Hito H2" más abajo) y el export de Windows de 2f, que necesita descargar las export templates (ver "Pendiente de
Erick"). Ninguno de los dos bloquea la Fase 3.
La 0c del plan se partió en 0c (harness y captura) y 0d (lint, gate y sondas); la 2a, en 2a (núcleo) y 2a2 (dos instancias).

## Pendiente de Erick (no bloquea; se sigue con lo demás)

- **Los puñetazos de 4c no los has visto.** Para probarlos con dos jugadores en tu teclado:
  `play.cmd --quick=2`, y en el teclado 2 pulsa Enter dos veces (entrar y "listo"); empieza sola. Atacar: **F**
  (teclado 1) y **1 del numérico** (teclado 2). Toque = jab; mantener un tercio de segundo y soltar = golpe
  fuerte (al mantener se ve recoger el brazo). Hay que estar a menos de un cuerpo del rival y mirarle.
  Qué mirar: ¿se nota la diferencia entre jab y golpe fuerte?, ¿el golpe llega cuando "debe" o va tarde?,
  ¿molesta que el jab salga al SOLTAR la tecla y no al pulsarla? Hay una captura hecha sin nadie delante:
  `.out\shots\punch_strike_s1_tick645.png` (el instante del golpe).
- **Decisiones de 4c tomadas sin ti**, por si quieres otras: el ataque sale al soltar el botón (así se puede
  cargar y elegir el momento; la alternativa es que el jab salga al pulsar y el fuerte al soltar); el alcance se
  mide desde el centro del atacante (su centro de masas) y no depende de lo estirado que esté el brazo; el hitbox va a
  la altura del pecho, así que a un rival tumbado en el suelo no se le da; se puede girar a mitad de un golpe
  (el golpe gira con el personaje); se puede atacar corriendo y en el aire (las piernas siguen a lo suyo);
  mientras dura el golpe, el brazo que pega se mueve 3 veces más "rápido" que en reposo
  (`attack_muscle_speed`), porque con los músculos del plan el puño llegaba tarde; la pose de preparación
  (brazo recogido) se ve al mantener el botón más de 0.1 s, no en cada jab; el apaño local trata al rival como
  si estuviera al 50 %.
- El 2026-10-07 Erick fijó el objetivo de la sesión: completar el plan entero, con subagentes, sin OK por sub-fase.
  `CLAUDE.md` sigue diciendo "esperar el OK": si quiere que valga en otras sesiones, lo cambia él.
- Hito H1 (jugar 10 min `play.cmd`): sin comentarios de sensación todavía.
- **Hito H2 (2 ventanas + latencia): pendiente, y ya se puede probar** con `host.cmd` y `join.cmd`. Qué hacer y
  qué mirar: sección "Hito H2" más abajo. Las ventanas no las ha visto nadie todavía: todo lo de 2f se probó sin
  pantalla, con teclas simuladas.
- **Export de Windows (parte de 2f): sin hacer.** Faltan las export templates de Godot 4.7.2 para Windows
  (Editor > Manage Export Templates, o dime que las descargue yo: te digo antes nombre, origen y tamaño). Con ellas
  quedan por hacer `export_presets.cfg`, el script de export y la prueba "el exe exportado se une a un host".
- **Mandos: nunca se ha probado uno de verdad.** Todo lo de 3a y 3b se probó con eventos sintéticos (ver
  "Observaciones de 3a", "Observaciones de 3b" y "Controles"). Cuando tengas un mando, lo que hay que mirar está en
  "Qué probar con un mando de verdad". El segundo teclado (flechas) sí lo puedes probar ya: `play.cmd` y Enter.
- **Decisiones de 3b tomadas sin ti**, por si quieres otras: teclas de salir (Esc en KB1, Retroceso en KB2, Back o
  B mantenido 0.5 s en mando); en la partida de prueba se puede entrar y salir en cualquier momento (también
  mantener B medio segundo saca al jugador: con el lobby de 3d solo valdrá en el lobby); un mando que se desconecta
  pierde a su jugador siempre, también fuera del modo de unirse (en una partida de verdad quizá convenga esperar a
  que vuelva: se decide con las fases de partida); si se pierde la sesión, solo el teclado KB1 vuelve a entrar solo
  en la partida local, los demás tienen que pulsar unirse otra vez; todos piden el color 0 y reciben el primero
  libre (elegir color llega con el lobby).
- **Las pantallas de 3d no las has visto.** Dos capturas hechas sin persona delante:
  `.out\shots\scene_lobby_shot_s1_visual.png` (menú) y `scene_lobby_shot_s2_visual.png` (lobby con 3 huecos).
  Para verlas de verdad: `play.cmd`. Qué mirar: ¿se entiende sin leer la ayuda cómo entrar, ponerse listo y
  empezar?, ¿molesta que "empezar" sea F5 (o la Y del mando) y no Enter?
- **Decisiones de 3d tomadas sin ti**, por si quieres otras: en el lobby no hay foco ni cursor (Enter, Espacio y
  A son botones de unirse, así que todo va por los botones de cada dispositivo); el botón de unirse, pulsado otra
  vez, es "listo"; empezar es F5 o la Y de un mando, solo el anfitrión, y hace falta pulsarlo (no empieza solo
  cuando todos están listos); "volver al menú" es el botón de salir de un dispositivo que ya no tiene jugador
  (Esc, Retroceso, Back), **sin confirmar**: si lo pulsa el anfitrión, la partida se cierra para todos; pedir un
  color cogido se rechaza (izquierda y derecha saltan al siguiente libre); al perder la sesión se vuelve al menú
  con el motivo, ya no a una partida local; al volver al lobby tras una partida nadie queda listo; los colores se
  llaman Amarillo, Rojo, Verde y Azul; "Crear partida" desde el menú escucha solo en este PC (para otros PCs,
  `host.cmd --bind=*`).
- **Decisiones de 3c tomadas sin ti**, por si quieres otras: una partida es 1 ronda (el "modo rondas" está fuera
  de v1; el código admite más con `RoundFlow.rounds_per_match`); el fin de ronda y el fin de partida duran 3 s
  cada uno antes de seguir; para empezar hacen falta 2 jugadores (1 solo con `--quick`); si un cliente tarda más
  de 10 s en cargar el nivel, el host lo echa y sigue sin él; si en plena partida no queda ningún jugador, se
  vuelve al lobby; en fin de ronda y fin de partida los jugadores se pueden seguir moviendo, pero quien se cae ya no
  reaparece; `--quick` solo salta el lobby de la primera partida de cada sesión.
- ¿Apareció el aviso del Firewall de Windows durante las pruebas de red? (no debería: se escucha en 127.0.0.1).
- Caso de knockback a 2600 px/s: el pico de separación de articulaciones llega a 5.8 px con límite 6 (margen < 20 %).
  ¿Subir ese caso a 8 px o dejarlo?
- `net_spawn`: el títere debía estar a ≤ 1 px de donde apareció; desde 2e1 se mueve, y el criterio pasó a ≤ 40 px.
- Descargas que harán falta y no se hacen sin tu OK: export templates de Godot 4.7.2 para Windows (export de 2f),
  clumsy (2g; para H2 no hace falta, vale `--net-sim`), jsfxr / packs Kenney / fuentes (Fase 10), GodotSteam o
  EOS (Fase 11).
- **Decisiones de 2f tomadas sin ti**, por si quieres otras: un peer que lleva 4 s callado se da por caído (el plan
  decía "≤ 6 s" y solo con ENet salían 5.4-5.9 s: ver ADR-006); `join` se rinde a los 8 s; al perder al host el
  cliente sigue en una partida local en vez de quedarse sin jugador; el motivo `host_closed` sirve tanto para
  "cerró" como para "se cayó"; cada jugador aparece en el punto de aparición más alejado de los demás.
- **Retraso de interpolación adaptativo (2e3): valores elegidos sin ti**, por si quieres otros: margen de 40 ms sobre
  la edad de los snapshots, mínimo 100 ms, máximo 300 ms, sube 40 ms/s y baja 10 ms/s. Están en
  `src/net/interp_delay.gd`. Con `--net-sim=50,10,3` lo normal es 0.5-2.7 % de frames sin datos (umbral 5 %); el
  peor caso visto en 12 semillas × 6 títeres fue 3.6 %. Subir el margen a ~75 ms cubriría un snapshot perdido
  entero, a cambio de 35 ms más de retraso visible en cualquier red con latencia.

## Fase 4 — hecho

- 4a: `Knockback` (`src/combat/knockback.gd`, funciones puras): KB de un golpe, velocidad y dirección de
  lanzamiento, segundos de aturdimiento y la regla de "flinch". Nadie lo usa todavía. 14 tests nuevos
  (`test_knockback.gd`, con la tabla del plan). 301 tests.

- 4b: `AttackData` (`src/combat/attack_data.gd`, recurso con los números de un ataque y su `validate()`),
  `data/attacks/jab.tres` y `strong_punch.tres`, `ContentDB` (`src/core/content_db.gd`: ids estables →
  recursos, `get_attack(id)`, `validate()`), las dos poses del puñetazo en `PoseLibrary` (preparación y golpe,
  columna PUÑO del plan). `Main` comprueba el contenido al arrancar. 25 tests nuevos. 326 tests.

- 4c: `Hurtbox` y `Hitbox` (`src/combat/`), `HitProposal` (lo que el PC del atacante propone al detectar un
  golpe), `AttackController` (`src/stickman/`: toque o carga, fases del ataque, cooldown, pose), `CombatAuthority`
  (nodo `Main/CombatAuthority`: recoge las propuestas; hoy, el apaño local temporal). `Stickman` gana 3 hurtbox
  sobre cabeza, pecho y cadera, un hitbox, `hit_proposed`, `is_attacking()`, `get_attack_id()`,
  `get_attack_seq()`, `set_facing()` y `life_id`; `StickmanPuppet`, 3 hurtbox movidos por la pose y `life_id`.
  El snapshot marca `ATTACKING`. Escenario `punch` (M1, 3 semillas) y 42 tests nuevos. 368 tests.

## Observaciones de 4c

- **Resultado de `punch`** (3 semillas; las pares con el atacante a la derecha mirando a la izquierda; las tres
  dan casi lo mismo, porque la simulación es determinista y simétrica):
  - rival simulado a 60 px (59.9-60.5 medido en cada pulsación): 10 pulsaciones → 10 propuestas, una por
    ataque, todas contra el rival, con su vida, el id del jab y números de ataque consecutivos;
  - a 80 px (alcance del jab + 20): 0 de 3; a 300 px: 0 de 10; a 60 px pero de espaldas: 0 de 3;
  - golpe fuerte (mantener 40-60 ticks y soltar) a 70 px: 1 propuesta con el id del golpe fuerte;
  - el hitbox detecta exactamente 6 ticks en cada jab y 8 en cada golpe fuerte (68 ataques contados);
  - machacando el botón, los jabs salen cada 36 ticks exactos (5 intervalos) y, tras un golpe fuerte, el
    siguiente ataque sale a los 73 (cooldown 72; el botón se suelta en ticks alternos); los 3 toques dados
    dentro del cooldown no hacen nada; 8 ataques → 8 propuestas;
  - contra un títere (solo pose y hurtbox, con un vaivén de ±1 px por tick): 10 de 10 a 60 px y 0 de 10 a 300 px;
  - nadie se propone a sí mismo: 0 en todo el escenario (también corriendo, saltando y saliendo despedido). El
    hitbox del atacante tocó sus propios hurtbox 105-109 veces y las descartó todas;
  - aturdido no ataca: 0 ataques empezados durante los 60 ticks de aturdimiento, con el botón machacado;
  - el atacante sigue de pie: ni un tick sin suelo mientras golpea, cadera a 0.7-0.9 px de su altura (límite
    5) y pecho a 0.004-0.007 rad (límite 0.15) al acabar; pico de separación de articulaciones 0.33 px
    (límite 6); sin estados no finitos;
  - la marca `ATTACKING` del snapshot coincide con el stickman en los 2183 ticks de ataque;
  - con el apaño local (jugadores de verdad, por el registro y `SpawnManager`): un jab a 57 px mueve a la
    víctima 95 px en 60 ticks (mínimo 40) y la deja aturdida; `CombatAuthority` ve 1 propuesta y aplica 1.
- **La prueba detecta los fallos que busca.** Sin el filtro de "mis propios hurtbox": 20 propuestas en vez de
  10, la mitad contra uno mismo. Sin la regla de "una por víctima": 20 en vez de 10 (entran cabeza y pecho).
  Con el brazo sin acelerar: el puño se queda a 13-24 px y falla.
- **Hasta dónde llega de verdad cada golpe** (barrido con una sonda: rival de pie, colocado como en el
  escenario, distancia entre caderas antes de atacar): el jab conecta hasta 68 px y falla a 69; el golpe
  fuerte conecta hasta 79 px y falla a 82 (entre medias no medí); por la espalda conecta hasta 5 px y falla a
  6. Es decir, el alcance del dato (60 y 70) + el radio del cuerpo del rival (6 px) + lo que se adelanta el
  centro de masas del atacante al estirar el brazo (2-3 px). **Margen:** a los 60 px del gate le sobran 8 px
  (13 %) y a los 70 del golpe fuerte, 9 px (13 %): menos del 20 % que pide la estrategia de pruebas para
  medidas físicas. La medida es casi geométrica (el rival se recoloca a ±0.6 px antes de cada pulsación) y
  las tres semillas dan lo mismo, pero lo dejo dicho. Si se quiere más holgura sin tocar los números del
  plan, la opción es que el alcance cuente hasta el centro del puño en vez de hasta su borde (el jab
  llegaría a ~82 px).
- **Forma del hitbox:** una cápsula tumbada, a la altura del pecho, desde el centro del atacante hasta `reach`
  px por delante, con medio grosor `hitbox_radius` (14 y 16 px). No va en el puño: con el puño, el alcance
  dependería de cuánto se ha estirado el brazo en ese tick. Empieza en el propio atacante para que también
  alcance a un rival que tenga encima (los cuerpos de jugadores distintos no chocan). Se coloca en cada tick
  activo: sigue al atacante si corre.
- **El origen del hitbox es el centro de masas, no la cadera** (en horizontal). Empecé con la cadera y, al
  acelerar el brazo, el alcance se acortó: el cuerpo retrocede 2-4 px cuando el brazo sale disparado, y el
  jab dejaba de conectar a 64.9 px y el golpe fuerte a 74 (a 70.1 pasaba por los pelos). El centro de masas
  no se mueve por estirar un brazo; de pie queda a 0.5 px de la cadera. `Stickman.get_center_of_mass()`.
- **Rapier y `monitoring`:** al encender `monitoring` con un hurtbox ya dentro, Rapier avisa igual
  (`area_entered` en el tick siguiente). Por eso 10 jabs seguidos sin moverse dan 10 propuestas. El aviso de
  cada tick llega antes del `_physics_process` del tick siguiente, así que los 6 ticks activos se aprovechan
  enteros. No hizo falta ninguna consulta directa al espacio.
- **Hurtbox:** en el stickman simulado cuelgan de los cuerpos de cabeza, pecho y cadera (misma forma que el
  cuerpo). En el títere cuelgan de un contenedor en coordenadas globales y se colocan **en el tick de
  física**, no al llegar la pose: la detección ocurre en el paso de física, la pose solo cambia una vez por
  frame dibujado, y a más de 120 fps moverlos en cada frame serían colocaciones de más.
- **El brazo iba muy lento y hubo que cambiar dos cosas respecto al plan** (lo vi en la primera captura: el
  golpe se detectaba con el brazo aún recogido):
  1. La pose de golpe empieza al dispararse el ataque, no cuando se enciende el hitbox. El plan ponía la pose
     de preparación (brazo hacia atrás) durante los 8 ticks de arranque; ahora esa pose es la de mantener el
     botón (cargar), y los 8 ticks de arranque son lo que tarda el puño en llegar.
  2. El brazo que golpea va con sus músculos a 3 veces su frecuencia mientras dura la pose de golpe
     (`attack_muscle_speed = 3` en `data/stickman_config.tres`). Medido: con 1, el hombro gira 2.5° por tick
     y el puño está a 24 px de la cadera al acabar los ticks activos (13-15 px en los jabs siguientes); con 3,
     gira 5° por tick y llega a 42-44 px en el primer jab y a 33-35 en los siguientes (estirado del todo son
     48). No es proporcional: el PD implícito limita la aceleración (ADR-004). Solo afecta a ese brazo y solo
     mientras golpea; correr, saltar y estar de pie no cambian.
  El escenario lo comprueba: en cada ataque dado de pie, el puño debe adelantarse al menos 27 px con el
  hitbox activo. Ese 27 lo puse después de medir (32.7-44.3 con el brazo acelerado, 13-24 sin acelerar); mi
  primer número, antes de medir, fue 30, y los jabs seguidos (32.7) lo pasaban con solo un 9 % de margen.
- **Un jab seguido de otro llega menos estirado** (33-35 px frente a 42-44): el brazo aún está volviendo del
  anterior. Y un toque largo (más de 0.1 s) recoge antes el brazo y el jab sale algo más lento.
- **Un stickman recién aparecido se desplaza solo unos 12 px hacia donde mira** durante los primeros 5 s y
  luego se queda quieto (ya estaba anotado en 3a como "se asienta"; aquí lo medí: 12.0 px a los 720 ticks,
  0 después). Y cada jab adelanta al atacante 0.7 px. Por eso `punch` espera 600 ticks al principio y
  recoloca al rival antes de cada pulsación. No lo he tocado: es del equilibrio (Fase 1).
- **Con el golpe de prueba (K) o un golpe recibido, el ataque en curso se corta** y lo cargado se pierde; el
  cooldown sigue contando.
- **Un escenario de antes cambió, y solo en lo que cambió el juego:** `input_router` pulsaba atacar (F) en KB1
  mientras medía que los demás jugadores no se mueven. Desde 4c ese toque es un jab, y el primer gate falló
  ahí: el jugador del mando 0, que estaba delante, salió despedido 89 px (máximo 25). Ahora KB1 pulsa
  bloquear (G) y KB2 habilidad (numérico 3), que todavía no hacen nada; se comprueba lo mismo que antes (las
  teclas de los dos teclados pulsadas a la vez no se mezclan) y ningún umbral cambió. Cuando bloquear y
  habilidad hagan algo (Fases 5 y 7) habrá que volver a mirarlo.
- **`play.cmd --quick=2` no lo he lanzado** (abre ventana): que espera a un segundo jugador sale de leer
  `Main._step_quick`, no de verlo.
- **Para 4d** (lo que hay y cómo engancharlo):
  - `Stickman.hit_proposed(proposal: HitProposal)`: se emite en el PC del atacante, como mucho una vez por
    (atacante, `attack_seq`, víctima). `HitProposal` lleva `attacker_id`, `attacker_life`, `victim_id`,
    `victim_life`, `attack_id`, `attack_seq` (1-65535, da la vuelta a 1), `hit_position` y `facing`.
  - `CombatAuthority._on_hit_proposed` ya recibe todas las de los stickmen de este proceso (se conecta en
    `SpawnManager.player_spawned`) y las reemite (`CombatAuthority.hit_proposed`). Ahí va el `REQ_HIT`. Lo
    marcado TEMPORAL (`_pending`, `_apply_local_hit`, `TEMP_VICTIM_PERCENT`, `local_hits_applied`) se borra.
  - Para calcular: `ContentDB.get_attack(id)` → `attack.compute_knockback(percent_after, peso)` →
    `Knockback.resolve(kb, attack.angle_degrees, facing, tope, gravedad)` → `velocity`, `hitstun_seconds`,
    `flinch`. Para validar: `attack.reach`, `attack.cooldown_ticks` / `get_cooldown_seconds()`.
  - Para aplicar en el dueño de la víctima: `Stickman.apply_knockback(velocity, hitstun_seconds, hit_position)`.
  - Con red, las propuestas contra títeres ya se emiten (el títere tiene hurtbox con su `player_id` y su
    `life_id`); hoy solo se cuentan (`CombatAuthority.proposals_seen`).

## Observaciones de 4b

- **Ids de ataque:** 1 = Jab, 2 = Golpe fuerte (`ContentDB.ATTACK_JAB`, `ATTACK_STRONG_PUNCH`). Van en un byte
  (1-255; el 0 es "ninguno"), no se cambian ni se reutilizan. Un id desconocido devuelve `null` sin error
  (puede llegar de la red). Un id repetido, un recurso sin declarar, un id declarado sin recurso o un número
  fuera de rango salen en `ContentDB.validate()`, y `Main` los vuelca como errores al arrancar (el gate los ve).
- **Los números de los dos ataques son los del plan 5.4, tal cual** (un test los compara uno a uno): jab 5 %,
  bkb 20, kbg 40, 30°, alcance 60 px, activo 6 ticks, cooldown 36 ticks (0.30 s); golpe fuerte 13 %, bkb 30,
  kbg 100, 40°, alcance 70 px, activo 8 ticks, cooldown 72 ticks (0.60 s), carga 36 ticks (0.30 s).
- **Cómo casé los tiempos de 5.3 con los de 5.4** (5.3 dice 0.07 s de preparación, 0.10 s "activo" y 0.15 s de
  recuperación; 5.4 dice activo 6 u 8 ticks): preparación 8 ticks (0.067 s); el hitbox está activo los 6 u 8
  ticks de 5.4; los 0.10 s de 5.3 son lo que dura la POSE de golpe (12 ticks, `strike_pose_ticks`), que sigue
  cuando el hitbox ya se apagó; recuperación 18 ticks (0.15 s) desde que se apaga el hitbox. Un jab dura 32
  ticks (0.27 s) y un golpe fuerte 34 (0.28 s). Si los 0.15 s contaran desde el final de la pose, el jab
  duraría 38 ticks, más que su cooldown de 36: no cuadraba.
- **El cooldown cuenta desde que se dispara el ataque**, no desde que termina (así lo puede comprobar el host
  con la hora de cada golpe). `validate()` exige que no sea menor que la duración total.
- **Campos que el plan no nombraba y hacían falta:** `hitbox_radius` (medio grosor del hitbox: 14 px el jab,
  16 px el golpe fuerte; elegidos por mí, se verán en 4c), `charge_ticks` (lo que hay que mantener el botón
  para que salga ese ataque), `strike_pose_ticks` y `pose` (qué columna de poses usa).
- **Poses del puñetazo:** la tabla del plan da un valor para "codos" (110 → 5); lo apliqué a los dos brazos,
  como dice la tabla de `docs/TUNING.md` ("codo (x2)"). El brazo lejano acaba casi estirado y algo adelantado
  (hombro a 20°); si al verlo queda raro, lo natural sería dejarlo recogido como guardia.
- **`LevelLoader.LEVELS` se queda donde está.** Lo pensé y no lo moví a `ContentDB`: hoy hay un solo nivel, su
  id es la posición en esa lista (ya estable y documentado) y moverlo toca `LevelLoader`, `RoundFlow` y sus
  tests sin ganar nada. Cuando lleguen los 5 niveles (Fase 8) se traen. Armas y habilidades entrarán en
  `ContentDB` con el mismo esquema: lista, constantes de id y `get_*()`.
- `ContentDB` es una clase con funciones estáticas, no un autoload (el plan lo pone en `src/core/`, no en la
  lista de autoloads). Los recursos van precargados con el script.
- Un `.tres` al que le falte un campo se queda con el valor por defecto de `AttackData`, que es 0 en todo y
  nunca pasa `validate()`: un dato olvidado no se cuela.

## Observaciones de 4a

- **La tabla del plan sale exacta** (6 filas, tolerancia 0.05): 26.4, 56.4, 90.0, 148.8, 160.0 y 59.4. El KB crece
  estrictamente con el % de 0 a 300, tanto con el golpe de referencia como con el jab (que crece poco: 0.196 de
  KB por cada 1 %).
- **Qué es un "flinch"** (el plan solo decía "KB < 30 solo flinch"): el golpe no lanza. `Knockback.resolve()`
  devuelve velocidad cero, `flinch = true` y el aturdimiento mínimo (0.1 s). Cómo se ve sobre el ragdoll lo
  decide 4e; ojo ahí: `Stickman.apply_knockback` con velocidad cero deja al stickman con el 20 % de la
  velocidad que llevaba y le da el giro del torso, así que el flinch seguramente necesite su propio camino.
- **Números de los dos ataques sin arma, sobre el papel** (peso 100; % de la víctima ANTES del golpe → KB,
  velocidad de lanzamiento, aturdimiento):

  | % antes | Jab (5 %, bkb 20, kbg 40, 30°) | Golpe fuerte (13 %, bkb 30, kbg 100, 40°) |
  |---|---|---|
  | 0 | 28.2 → flinch | 61.7 → 444 px/s, 0.41 s |
  | 10 | 30.1 → 217 px/s, 0.20 s | 72.2 → 519 px/s, 0.48 s |
  | 50 | 38.0 → 273 px/s, 0.25 s | 114.2 → 822 px/s, 0.76 s |
  | 100 | 47.8 → 344 px/s, 0.32 s | 166.7 → 1200 px/s, 0.90 s |
  | 150 | 57.6 → 415 px/s, 0.38 s | 219.2 → 1578 px/s, 0.90 s |
  | 200 | 67.4 → 485 px/s, 0.45 s | 271.7 → 1956 px/s, 0.90 s |

  El jab deja de ser flinch cuando la víctima llega al 14.3 % (contando ya el golpe): los dos primeros jabs a
  alguien al 0 % solo encogen, el tercero ya lanza.
- **Aviso para 4e (KO del golpe fuerte entre 90 % y 160 %):** según la tabla de `docs/TUNING.md`, un KO lateral
  directo en el nivel de prueba pide KB ≈ 121, y el golpe fuerte llega a 121 con la víctima al 56.5 % antes del
  golpe. Sobre el papel mata antes del 90 %. Esa cuenta es balística pura y a 40° fijos; lo que valga de verdad
  (rozamiento al aterrizar, el giro, el 20 % de velocidad previa) se mide en 4e, y si hay que retocar los
  números del ataque es ahí, con tu OK.
- El tope de 2600 px/s se alcanza con KB 361: con el golpe fuerte, por encima del 280 %.
- La gravedad entra como parámetro (`LAUNCH_K = 7.2·√(g/980)`): quien llame pasa la del proyecto, hoy 980.
- El peso (`w`) es un parámetro de la fórmula y vale 100 para todos (`Knockback.DEFAULT_WEIGHT`). Cuando haya que
  guardarlo en algún sitio irá en `data/stickman_config.tres`.

## Fase 3 — hecho

- 3a: `InputRouter` (nodo `Main/InputRouter`: enlaza cada índice local 0-3 con un dispositivo y su `PlayerInput`, y
  lee todos los dispositivos al empezar cada tick), `GamepadInputProvider` (mando por `device`, zona muerta 0.25),
  `KeyboardInputProvider` con dos disposiciones (KB1 y KB2), `ButtonLatch` (ninguna pulsación se pierde aunque dure
  menos de un tick; lo usan teclado, mando y guion), eventos sintéticos de mando en `DebugInput`. `Main` ya no lee
  el teclado: enlaza KB1 con el índice local 0 y da a cada jugador local la entrada de su dispositivo. La pantalla
  de ayuda muestra qué dispositivo lleva cada jugador. Escenario `input_router` (M1) y 35 tests nuevos. 218 tests.

- 3b: `DeviceJoin` (nodo `Main/DeviceJoin`: con el modo de unirse activo, un dispositivo libre que pulsa unirse
  reserva el índice local libre más bajo, queda enlazado y pide hueco al host; el de salir pide la baja; un mando
  desconectado pierde a su jugador; si el host rechaza el alta, el dispositivo vuelve a quedar libre). `Main` mete
  a KB1 por ese mismo camino al arrancar y deja el modo de unirse activo toda la partida de prueba. Simulación de
  conectar y desconectar un mando en `DebugInput`. Escenario `device_join` (M1 y M2 `device_join/basic`) y 21
  tests nuevos. El protocolo no cambia. 239 tests.

- 3c: `MatchState` (autoload: fase, ronda, nivel, hora de inicio y ganador, iguales en todos; solo cambian al
  aplicar el evento del host), `RoundFlow` (nodo `Main/RoundFlow`: la máquina de fases, solo en el host),
  `LevelLoader` (nodo `Main/LevelLoader`: nivel por número, siempre `World/LevelSlot/Level`, aviso de "nivel
  cargado"). Los jugadores aparecen al empezar la cuenta atrás con la entrada bloqueada (`InputRouter.frozen`) y
  desaparecen al volver al lobby. Solo se entra en el lobby: el registro rechaza las altas con la partida en
  marcha y `NetManager` despide a quien se conecte (`match_in_progress`) o a quien el host eche (`load_timeout`).
  `Main` ya no monta la partida: abre la sesión y reparte lo que depende de la fase; `--quick[=N]` salta el
  lobby. Teclas de prueba del anfitrión F5 / F6 / F7. Reloj por ticks en las corridas de un proceso
  (`--tick-clock`). Escenario `match_flow` (M1 y 4 casos de M2); `boot_local`, `net_play`, `input_router` y
  `device_join` adaptados al lobby. Protocolo en versión 5. 271 tests.

- 3d: `MainMenu` y `Lobby` (`src/ui/`, interfaz de depuración hecha con `Control`s por código). `Main` pasa a
  llevar "hay sesión o no": sin sesión se ve el menú, con sesión en fase LOBBY el lobby y en otra fase la
  partida; "volver" cierra la sesión, y una sesión que termina sola vuelve al menú con el motivo. El registro
  gana color elegible y "listo" (`SET_COLOR`, `SET_READY`; colores únicos, pedir uno cogido se rechaza) y
  `RoundFlow` exige que todos estén listos para empezar y los desmarca al volver al lobby. `DeviceJoin` lleva
  todos los botones del lobby (unirse, listo, color, salir, empezar, volver) y solo los atiende en el lobby.
  `play.cmd` abre el menú y pasa sus argumentos; `host.cmd` y `join.cmd` van directos a su lobby; `--quick`
  salta menú y lobby. Escenarios `lobby_flow` (M1 y M3 `lobby_flow/m3`) y `lobby_shot` (menú y lobby: lo que se
  ve y que nada se sale ni se pisa); `net_play`, `device_join`, `match_flow`, `input_router` y `boot_local`
  adaptados al "listo" y al menú. Protocolo en versión 6. 287 tests.

## Cómo probar (qué hace cada .cmd ahora)

- **`play.cmd`: abre el menú.** Flechas (o cruceta) y Enter, Espacio o A para elegir:
  - *Jugar en este PC*: lobby local. Cada dispositivo entra con su botón de unirse (Espacio o F en el teclado 1,
    Enter en el teclado 2 —flechas—, A o Start en un mando); izquierda y derecha cambian de color; el mismo botón
    de unirse, otra vez, marca "listo". Con 2 o más dentro y todos listos, **F5 (o la Y de un mando) empieza**:
    se carga el nivel, cuenta atrás de 3 s (nadie se puede mover) y a jugar. **F6** cierra la ronda y **F7** la
    partida; unos segundos después se vuelve al lobby con los mismos jugadores (hay que ponerse listo otra vez).
    Para volver al menú: sal con tu botón de salir (Esc, Retroceso, Back) y púlsalo otra vez.
  - *Crear partida*: lo mismo hosteando en este PC, en el puerto del campo "Puerto".
  - *Unirse por IP*: a la IP y el puerto de los campos (por defecto 127.0.0.1 y 24565; con Tab o → se llega a
    ellos). Si la partida ya empezó, vuelves al menú con el aviso "La partida de ... ya ha empezado".
- `host.cmd` va directo a "Crear partida" y `join.cmd [IP]` a "Unirse" (sin pasar por el menú). En el lobby de un
  cliente no vale F5: empieza el anfitrión.
- **`--quick` en cualquiera de los tres salta menú y lobby** (para probar deprisa): tu teclado entra solo y se
  marca listo. `play.cmd --quick` empieza una partida local contigo solo (es lo que hay que usar para el hito
  H1). `host.cmd --quick` espera en el lobby a que entre alguien y empieza en cuanto hay 2 jugadores listos;
  `join.cmd --quick` entra y se marca listo (los dos juntos son el hito H2 en un paso). Para 3 jugadores:
  `host.cmd --quick=3` y dos `join.cmd --quick`. Solo la primera partida de la sesión es "rápida"; al volver al
  lobby es el lobby normal.
- Los demás argumentos siguen pasando tal cual (`--net-sim=50,10,3`, `--port=...`, `--bind=*`).
- En la partida siguen la ayuda de prueba en pantalla, F3 (datos de red), K (golpe de prueba) y R (reaparecer).
- **Para probar los puñetazos entre dos en este PC:** `play.cmd --quick=2` y, en el teclado 2, Enter dos veces.
  F ataca con el teclado 1 y el 1 del numérico con el teclado 2. En red (`host.cmd` + `join.cmd`) los golpes se
  ven (la pose), pero al rival no le pasa nada hasta 4d.

## Controles

| Acción | KB1 | KB2 | Mando (nombres de Xbox) |
|---|---|---|---|
| Lobby: unirse, y otra vez = listo | Espacio o F | Enter (también el del numérico) o numérico 1 | A o Start |
| Lobby: cambiar de color | A / D | flechas izquierda / derecha | stick izquierdo o cruceta |
| Lobby: salir; ya sin jugador, volver al menú | Esc | Retroceso | Back (salir también con B mantenido 0.5 s) |
| Lobby: empezar la partida (anfitrión) | F5 | F5 | Y |
| Menú: moverse y elegir | flechas, Enter o Espacio | lo mismo | cruceta (el stick, sin comprobar), A |
| Mover | A / D (W / S arriba y abajo) | flechas | stick izquierdo o cruceta |
| Saltar | W o Espacio | flecha arriba o Ctrl (cualquiera de los dos) | A |
| Bajar de una plataforma | S + saltar | flecha abajo + saltar | abajo + A |
| Atacar: toque = jab; mantener 0.30 s y soltar = golpe fuerte | F | numérico 1 | X |
| Bloquear | G | numérico 2 | B |
| Habilidad | H | numérico 3 | Y |
| Lanzar | T | numérico 0 | RB |
| Apuntar | última dirección de movimiento | última dirección de movimiento | stick derecho; suelto, la última de movimiento |

Zona muerta de los sticks: 0.25 (circular; de ahí al tope la salida va de 0 a 1). Atacar ya funciona (4c): el
ataque sale al soltar el botón. Bloquear, habilidad y lanzar llegan al `PlayerInput`, pero el stickman
todavía no hace nada con ellos (Fases 5, 6 y 7).
Teclas de prueba (no son del juego, valen con cualquier dispositivo): K golpe de prueba y R reaparecer (las dos
sobre el jugador de índice local 0), F3 datos de red y, solo en el anfitrión, F6 cerrar la ronda y F7 cerrar la
partida. Las teclas están en `src/input/keyboard_input_provider.gd`, los botones en
`src/input/gamepad_input_provider.gd`, los del lobby en `src/input/device_join.gd` y las de prueba en
`src/input/debug_input.gd`. El menú usa el foco de Godot (acciones `ui_*` de serie).
El botón con el que alguien se une no cuenta como acción hasta soltarlo (unirse con A o con Espacio no salta).
KB1 solo entra sin pulsar nada con `--quick`. Durante la cuenta atrás nadie se mueve; lo que se tenga pulsado al
acabar no cuenta hasta soltarlo (los botones; la dirección sí).

## Qué probar con un mando de verdad (nadie lo ha hecho)

En `play.cmd`, con el mando conectado: el menú se debe poder recorrer con la cruceta y elegir con A (la cruceta
está probada con un mando simulado; **el stick, no**: con un evento de stick simulado el foco no se mueve, y no
sé si con uno de verdad sí). Elige "Jugar en este PC" y, en el lobby:
0. Pulsa A o Start: un hueco pasa a decir "Este PC - PAD0" (o el `device` que le dé Godot). Izquierda y derecha
   le cambian el color; A otra vez lo pone "LISTO". Mantén B medio segundo, o pulsa Back: sale (y Back otra vez
   vuelve al menú). Entra de nuevo, entra también con el teclado (Espacio), poned los dos listo y pulsa Y:
   aparecen los dos stickmen. Desenchufa el mando en plena partida: su stickman desaparece y el del teclado
   sigue igual. En plena partida, B mantenido ya no saca a nadie.
1. ¿Los botones son los de la tabla? (A saltar, X atacar... en un mando de PlayStation: X saltar, cuadrado atacar).
2. Con el stick suelto, ¿el stickman se queda quieto? Si se mueve solo, la zona muerta (0.25) se queda corta.
3. ¿Un toque muy rápido de A salta siempre una vez, nunca cero ni dos?
4. Con `host.cmd` y `join.cmd` en el mismo PC, ¿el mando se une y mueve a un jugador en las DOS ventanas? Es lo
   esperable: Godot entrega el mando también a la ventana sin foco (el ajuste
   `input_devices/joypads/ignore_joypad_on_unfocused_application` existe y está apagado; no se ha tocado porque no se
   puede comprobar sin mando qué hace con los eventos sintéticos de las pruebas).
5. La línea "dispositivos" de la ayuda en pantalla dice qué `device` tiene cada mando.
6. ¿Godot avisa de verdad al desenchufar? (`Input.joy_connection_changed`: en las pruebas la señal se emite a mano).

## Observaciones de 3d

- **M3 por el camino de verdad** (`lobby_flow/m3`: host con teclado y un mando simulado, cliente con teclado; 6
  de 6 corridas, más las 2 del gate). Todo con teclas y botones simulados que entran por `Input`: abajo y Enter
  en el menú ("Crear partida" en uno, "Unirse por IP" en el otro), y en el lobby F o A para unirse, izquierda o
  derecha para el color, F o A otra vez para "listo", F5 para empezar y F6 para cerrar la ronda. La única llamada
  directa es una petición falsa a propósito (pedir un color cogido). Los dos procesos acaban con el mismo
  registro (`0:p1/0/c2 1:p1/1/c3 2:p<cliente>/0/c1`), los mismos colores, las mismas 12 fases, los mismos nodos
  (`P0_L0 P1_L0 P2_L0` y `P0_L1 P1_L1 P2_L1`) y el mismo número de evento (30).
- **Cada dispositivo mueve solo a su stickman.** Por turnos fijados con la hora de red (el mismo instante en los
  dos procesos), quien simula al jugador del turno pulsa "correr" 0.7 s: su stickman avanza 282-425 px (mínimo
  150; el que más, porque se cae de su plataforma corriendo) y los demás stickmen de ese proceso se mueven como
  mucho 0.6 px (máximo 25). En el otro proceso, el títere de ese jugador avanza 282-425 px (mínimo 120) y los
  demás títeres 0.5 px como mucho. **La prueba detecta el fallo que busca:** con todos los stickmen leyendo la
  entrada del dispositivo 0, falla ("en el turno del jugador 0, el 1 se mueve 796 px").
- **Colores:** tres jugadores entran con 0, 1 y 2. El mando pulsa derecha y pasa del 1 al 3 (el 2 está cogido);
  el cliente pulsa izquierda y pasa del 2 al 1 (que quedó libre); el teclado del host pulsa izquierda y pasa del
  0 al 2 (el 3 está cogido). Pedir a mano un color cogido: `DENIED` y nada cambia. En cada cambio del registro,
  en los dos procesos, se comprueba que no hay dos jugadores con el mismo color: nunca los hubo.
- **Empezar se rechaza cuando toca:** con 1 jugador listo ("Para empezar hacen falta 2 jugadores (hay 1)."), con
  2 y uno sin listo ("No se puede empezar: no todos estan listos."), y F5 en el cliente no empieza nada ("Solo el
  anfitrion puede empezar la partida."). Los avisos se ven en la línea de estado del lobby.
- **Dos veces seguidas lobby → partida → lobby**, en local y en red: en cada vuelta el mundo tiene los mismos 5
  nodos que al arrancar, 0 jugadores, 0 entidades y 0 niveles; los jugadores siguen en sus huecos con su color y
  ninguno está listo. Sin líneas de error en ningún log.
- **Volver.** El cliente pulsa "volver" (Back de un mando sin jugador) con su jugador aún dentro: su hueco queda
  libre en el host a los 5-9 ms (máximo 1000; medido con el reloj de la máquina entre los dos procesos) y el
  cliente queda en el menú, en modo local, sin motivo, sin jugadores ni dispositivos enlazados. Después entra otra
  vez desde su menú (y le toca el color 0, el primero libre). Entonces se va el host (Retroceso, teclado 2 sin
  jugador) y el cliente acaba en el menú con "El anfitrion cerro la partida o se perdio la conexion."
- **Lo mismo en local** (`lobby_flow`, 2 jugadores: KB1 y KB2; 2366 ticks): menú, "Jugar en este PC", rechazos
  de empezar, colores (`0:c3 1:c2`), dos partidas, y vuelta al menú con Esc dos veces (la primera saca al
  jugador, la segunda vuelve; el jugador del otro teclado desaparece con la sesión).
- **Capturas revisadas** (1280x720, sin nadie tocando): menú con el motivo en naranja, las 4 opciones, IP y
  puerto en su fila y la ayuda debajo; lobby con 3 huecos ocupados (Amarillo KB1 LISTO, Azul KB2 no listo, Verde
  PAD0 LISTO) y el cuarto "Libre". Nada se sale ni se pisa: además de mirarlo, `lobby_shot` lo comprueba con los
  rectángulos de cada texto (11 en el menú, 20 en el lobby), con ventana y sin ella.
- **El foco de Godot funciona sin ventana y con teclas simuladas:** abajo mueve el foco y Enter pulsa el botón,
  también en `--headless`. La cruceta de un mando simulado, también. **El stick simulado no mueve el foco** (no
  sé por qué; con un mando de verdad está sin probar).
- **Por qué el lobby no usa el foco:** Enter, Espacio y A son a la vez "aceptar" de Godot y botones de unirse.
  Con un botón "Empezar" enfocado, unirse lo pulsaría. En el lobby los botones de pantalla son solo para el
  ratón y todo lo demás va por `DeviceJoin`.
- **Trampa de la prueba, primer intento:** el cliente esperaba ver los colores `0:c0 1:c3 2:c1` exactos después
  de cambiar el suyo, pero el host ya había cambiado el siguiente; ahora cada espera mira solo el color de un
  jugador.
- **Lo que cambió en los escenarios de antes y por qué:** hace falta "listo" para empezar, así que `match_flow`,
  `device_join` e `input_router` marcan listos a sus jugadores (con la petición de verdad) antes de empezar cada
  partida; sin argumentos `Main` abre el menú, así que su variante local abre la sesión local directamente; y al
  perder la sesión ya no se sigue en local, así que `net_play/host_killed` y `net_play/no_host` comprueban el menú
  con su motivo y eligen "Jugar en este PC" con Enter para seguir jugando (8014 ms hasta rendirse sin host,
  3993 ms hasta dar al host por perdido: igual que antes). `boot_local` comprueba además que en la partida no se
  ve ni el menú ni el lobby y sí la ayuda.
- **Sin probar por falta de persona o de hardware:** el ratón sobre los botones, escribir en los campos de IP y
  puerto, un mando de verdad en el menú, y cómo se ve todo a pantalla completa.
- El gate completo son ahora 42 corridas de un proceso y 19 casos de red. No lo cronometré esta vez: el de 3c
  tardó 5 min 12 s y `lobby_flow/m3` añade unos 30 s (3257 ticks en el host).

## Observaciones de 3c

- **Mismas fases en todos** (`match_flow`: partida de 2 rondas, lobby, partida de 1 ronda, lobby). En local, en
  red y con `--net-sim=50,10,3`, cada proceso anota exactamente la misma lista de 16 cambios (fase, ronda, nivel
  y ganador), el mismo registro, los mismos nodos por ronda (`P0_L0 P1_L0`, `P0_L1 P1_L1`, `P0_L2 P1_L2`) y el
  mismo número de evento (21). 5 de 5 corridas en limpio y 5 de 5 con mala red (después de corregir la prueba:
  ver "Trampa de la prueba con mala red").
- **La ronda empieza a la vez.** Medido con el reloj de la máquina (el mismo para los dos procesos): cada proceso
  pasa a jugar a entre −1 y +8 ms de la hora fijada por el host en limpio (límite 25; 4 corridas de 3 rondas) y
  entre −8 y +8 ms con `50,10,3` (límite 40; 4 corridas de 3 rondas). Medido por cada proceso con su reloj de red: 0-8 ms (un tick de
  física son 8.3 ms). En local, con el reloj por ticks, 0 ms: la cuenta atrás son 360 ticks justos.
- **Cuenta atrás sin moverse.** Con "correr" pulsado desde 1.25 s después de aparecer hasta el inicio de la
  ronda, la cadera se mueve 7.1-7.4 px (límite 15; es lo que tarda en asentarse de pie, igual sin tocar nada); en
  los 120 ticks siguientes al inicio avanza 373-378 px (mínimo 150). **La prueba detecta el fallo que busca:**
  sin el bloqueo se mueve 698 px durante la cuenta atrás y el escenario falla.
- **Entrar a mitad** (`match_flow/late_join`, 3 procesos): un tercer proceso intenta conectarse durante LOADING,
  COUNTDOWN y PLAYING y las tres veces termina con `match_in_progress` en 33-41 ms (límite 3000), con el aviso "La
  partida de ... ya ha empezado". El host cuenta 3 saludos rechazados y ningún peer nuevo, y ni su registro ni el
  del otro cliente cambian en toda la partida. Cuando el host vuelve al lobby, el mismo proceso entra y los tres
  acaban con el mismo registro de 3 jugadores. 3 de 3.
- **Quien no carga, fuera** (`match_flow/load_timeout`, 3 procesos): un cliente nunca avisa de que cargó el
  nivel; el host espera 9999 ms (10 s ± 1 s), lo echa y juega la ronda con los otros dos; el cliente echado
  termina con `load_timeout` a los 9999-10000 ms y el aviso "el nivel tardó demasiado en cargar", y se queda en
  local, en el lobby, sin nivel ni jugadores. Los 10 s de espera no cortan a nadie por silencio: siguen los pings.
- **Lobby limpio:** en cada vuelta al lobby, y en el mismo instante en que llega, `World/Players`,
  `World/Entities` y `World/LevelSlot` tienen 0 hijos y bajo `World` hay los mismos 5 nodos que al arrancar
  (`World` y sus cuatro contenedores). El lobby no tiene nivel de fondo.
- **Cargar el nivel no bloquea:** 0.57-0.79 ms el nivel de prueba (los niveles van precargados con el script;
  cargar es instanciar). En red, LOADING dura 15-16 ms (ida y vuelta del aviso); con `50,10,3`, 124-133 ms.
- **Reloj por ticks en las corridas de un proceso.** `tools\run_scene.ps1` pasa `--tick-clock` cuando corre con
  `--fixed-fps`: ahí el juego va más deprisa que el reloj de la máquina y 3 s de cuenta atrás serían miles de
  ticks, distintos en cada corrida. Con él, `NetManager.now_ms()` cuenta ticks de física (solo cuando este proceso
  es la referencia del reloj: local o host). Los 24 escenarios de antes siguen verdes con el cambio. Con ventana
  (`-Visual`) y en red no se usa.
- **Escenarios de antes, adaptados solo en lo que cambió el juego** (ya no hay "partida de prueba" en la que se
  entra a mitad): `boot_local` y `net_play` arrancan la partida rápida (`Main.enable_quick`) y su guion empieza
  cuando acaba la cuenta atrás; `input_router` mete a sus 4 jugadores en el lobby y empieza la partida;
  `device_join` hace las altas y bajas en el lobby y juega tres partidas (dos en red) para comprobar que cada
  dispositivo mueve solo a su stickman. Comprueba además lo nuevo: en plena partida no entra un quinto
  dispositivo, la tecla de salir no saca a nadie y **B mantenido 70 ticks no saca al jugador** (el problema
  conocido de 3b); un mando que se desconecta en plena partida sí pierde a su jugador (2 ticks). Ninguna
  comprobación de las que había se quitó ni se aflojó; cambió dónde se hacen (lobby o partida).
- **Trampa encontrada al escribir `RoundFlow`:** el host atiende su propio aviso de "nivel cargado" DENTRO del
  reparto del evento `LOADING`. Si en ese momento anunciara `COUNTDOWN`, los nodos que escuchan después recibirían
  `COUNTDOWN` antes que `LOADING`. Por eso `RoundFlow` solo apunta el aviso y cambia de fase en su tick.
- **Trampa de la prueba con mala red:** el cliente recibía `LOBBY` y, 2 ticks después, el `LOADING` de la partida
  siguiente; al mirar el lobby "un poco después" ya había nivel. El mundo se comprueba ahora en el mismo momento
  en que llega `LOBBY`, y el host espera medio segundo en el lobby entre partidas.
- **`host.cmd`, `join.cmd` y `play.cmd` no se han lanzado** (abren ventanas). Sus argumentos no cambian; lo que
  hacen con `--quick` y sin él está probado por el mismo camino (`Main.start_from_args`) sin ventana.
- Tiempos: `match_flow` en local son 2554 ticks; en red, el caso básico dura unos 23 s (2808 ticks en el host).
  El gate completo (39 corridas de un proceso y 18 casos de red) tardó 5 min 12 s.

## Observaciones de 3b

- **Resultado de `device_join` en local** (partida de `Main`, KB1, KB2 y tres mandos simulados; 3722 ticks, iguales
  con ventana y sin ella): KB1 entra solo al arrancar; un mando pulsa A y tiene jugador y stickman en 2 ticks como
  mucho; salen los dos (Esc, Back) y la tabla queda vacía; PAD1, KB2, KB1 y PAD0 pulsan unirse en
  ese orden y son los jugadores 0, 1, 2 y 3, con colores 0-3; dos pulsaciones seguidas del mismo botón, o las dos
  teclas de unirse de KB2 a la vez, crean un solo jugador; cada dispositivo hace avanzar a su stickman
  237-239 px en 80 ticks (mínimo 150) y los demás se mueven como mucho 5.4 px (máximo 25); cada uno salta 1 vez con
  su botón y 0 con los ajenos, y unirse con A no saltó; el quinto dispositivo (PAD2) es rechazado y sigue libre;
  sale KB2 y PAD2 entra como jugador 1; B mantenido 30 ticks no saca a nadie, a los 59 sigue dentro y al tick 60
  sale; al desconectar PAD0 su hueco y su stickman desaparecen en 2 ticks y los otros dos siguen moviendo cada uno
  al suyo; reconectado, PAD0 pulsa Start y ocupa el primer hueco libre. Nada sale por la red.
- **En red** (`device_join/basic`, host + 1 cliente por el camino de `host.cmd` y `join.cmd`; 4 de 4 corridas):
  el cliente entra con su teclado (jugador 1), dos mandos se unen (jugadores 2 y 3), al tercero lo rechaza el host
  porque la tabla está llena (aviso en pantalla y el mando sigue libre), uno de los mandos sale. Los dos procesos
  acaban con el mismo registro `0:p1/0/c0 1:p<cliente>/0/c1 2:p<cliente>/1/c2 3:-`, los mismos nodos
  (`P0_L0 P1_L0 P2_L0`) y el mismo número de evento (10). El host no sabe qué dispositivo lleva cada jugador del
  cliente: sus enlaces son solo `0:KB1`. Unos 8 s por corrida.
- **La prueba detecta el fallo que busca:** con `DeviceJoin` atendiendo "conectado" en vez de "desconectado", el
  escenario falla en el paso de la desconexión (el registro y los enlaces siguen con PAD0).
- **Dos formas de no caber.** Con 4 jugadores en este PC no queda índice local (0-3) que pedir, así que la petición
  ni se envía: se rechaza aquí. Con hueco local pero la tabla del host llena, la petición sale, el host responde
  `DENIED` y el dispositivo se suelta. En los dos casos `DeviceJoin` emite `join_refused` y `Main` avisa en pantalla.
- **A quién se le rechazó:** `DENIED` solo dice el tipo de petición. Como las respuestas llegan en orden,
  `DeviceJoin` da por rechazada el alta más antigua que seguía esperando. Si otro código pide un alta por su cuenta
  mientras un dispositivo espera respuesta, se podría atribuir mal (hoy nadie lo hace: `Main` también entra por
  `DeviceJoin`).
- **El enlace de un dispositivo dura lo que su jugador en el registro.** Cuando el jugador sale por lo que sea
  (pulsó salir, lo quitó el host, se perdió la sesión), el dispositivo queda libre. Por eso, al perder al host, la
  partida local de después solo tiene a KB1 (que `Main` vuelve a meter): los demás pulsan unirse otra vez.
- **Los botones se apuntan al llegar y se atienden en el tick de física siguiente, en orden.** Unirse hace
  aparecer un stickman, y eso no debe pasar a mitad del reparto de eventos. Mientras se está conectando con un
  host nadie puede unirse (la petición se perdería): se ignora sin dejar nada enlazado.
- **Un jugador de este PC sin dispositivo ocupa su índice local igualmente** (los guiones de prueba meten
  jugadores así): `DeviceJoin` se lo salta al buscar el índice libre más bajo.
- La señal de desconexión de un mando se atiende también con el modo de unirse apagado; los botones de unirse y
  salir, no (ni se guardan para luego).
- Las teclas de prueba K y R siguen al jugador de índice local 0: si KB1 sale y un mando ocupa ese índice, actúan
  sobre el del mando.
- La pantalla de datos de red (F3) bajó 80 px para dejar sitio a la línea nueva de la ayuda.
- Sin comprobar por falta de hardware: que Godot emita `joy_connection_changed` al desenchufar un mando real, que
  suelte sus botones antes, y qué `device` le da al volver a enchufarlo (si le da otro, da igual: se une de nuevo).

## Observaciones de 3a

- **Resultado de `input_router`** (4 jugadores locales en la partida de `Main`; teclas y mandos simulados): cada
  dispositivo hace avanzar a su stickman 233-235 px en 79 ticks (mínimo 150) mientras los otros tres se mueven como
  mucho 3.8 px (máximo 25); stick a 0.9: 321 px en 120 ticks; stick a 0.2: 0.0 px en 120 ticks (máximo 25); KB1 y
  KB2 corriendo en sentidos contrarios a la vez: 234 px cada uno; saltos por jugador 3, 3, 2, 2, igual que las
  pulsaciones, y cada pulsación fue "recién pulsado" 1 tick exacto, también los 4 toques más cortos que un tick.
  Nadie reapareció. Con ventana (`-Visual`) salen los mismos números y los mismos 4381 ticks.
- **La prueba detecta el fallo que busca:** con KB2 leyendo a propósito las teclas de KB1 falla con 11 motivos (el
  jugador de KB2 se mueve 510 px al correr KB1, salta con él...).
- **`device` en Godot 4.7.2, comprobado:** existen `InputEvent.DEVICE_ID_EMULATION = -1`, `DEVICE_ID_KEYBOARD = 16`
  y `DEVICE_ID_MOUSE = 32`. Un `InputEventKey` recién creado ya trae `device = 16` (los de mando traen 0), así que
  las teclas simuladas también son del 16. Las de verdad, igual: en una corrida con ventana alguien pulsó A, W y D
  en la ventana del juego y esos eventos llegaron con `device = 16` (y con eventos de repetición `echo`, que el
  proveedor ignora); un evento de ratón real llegó con 32. Todo el teclado es un solo dispositivo: KB1 y KB2 no se
  distinguen por `device` sino por tecla física, y el router solo mira `device` en los eventos de mando.
- **Los eventos sintéticos sirven igual con ventana y sin ella:** `Input.parse_input_event` + `flush_buffered_events`
  actualiza el estado (`is_physical_key_pressed`, `is_joy_button_pressed`, `get_joy_axis`) y llama a `_input` de los
  nodos en el acto, también en `--headless`. Sin el `flush` el evento espera al frame siguiente. Un mando simulado
  no hace falta que exista: `get_connected_joypads()` sigue vacío y el estado se guarda igual.
- **Trampa: conectar una lambda a una señal de `Input` cuelga Godot al salir** (código -1073741819, sin ninguna
  línea de error en el log). Con un método de un nodo no pasa (así escucha `DeviceJoin` `joy_connection_changed`).
- **Por qué `InputRouter` es un nodo de `Main` y no un autoload:** tiene que leer después del escenario de prueba
  (que inyecta los eventos desde el autoload `DebugHarness`) y antes que los stickmen. Como primer hijo de `Main`
  ese orden sale solo del árbol; como autoload habría que colocarlo a mano entre los demás. Además recibe los
  eventos por `_input`, y solo hace falta mientras existe la escena del juego.
- **Cómo se lee un botón:** el estado se consulta una vez por tick y, además, cada evento de pulsar o soltar deja
  una marca hasta la lectura siguiente (`ButtonLatch`). Así un toque que baja y sube entre dos ticks se ve pulsado
  1 tick, y soltar y volver a pulsar se ve suelto 1 tick. Si el estado dice "suelto" sin que haya llegado el evento
  de soltar (no se ha visto ningún caso), manda el estado: un botón no se puede quedar pegado.
- **Fallos que ya estaban:** el proveedor de teclado solo consultaba el estado, así que un toque más corto que un
  tick (a 60 fps hay 2 ticks por frame; con un tirón, más) se perdía; y el proveedor de guion perdía un `press` y un
  `release` puestos en el mismo tick. Los dos pasan ahora por `ButtonLatch`.
- **Cambia una cosa al aparecer:** un botón que se tenga pulsado en ese momento no cuenta hasta soltarlo (antes,
  reaparecer con W pulsada saltaba en el acto). Moverse no se ve afectado.
- `Main` pide reaparecer para cualquier jugador local que se salga del nivel, no solo para el del teclado.
- **Medir "los demás no se mueven" exige esperar de verdad:** un stickman que acaba de aterrizar ya figura "en
  suelo y casi parado" con la cadera 14 px por debajo de su altura de pie, y al acabar de levantarse se desplaza
  14-18 px sin que nadie lo toque. El escenario espera 60 ticks seguidos con todos por debajo de 10 px/s antes de
  cada paso. Recién aparecido, un stickman de pie aún se asienta 5-8 px durante un par de segundos.
- **Dos corridas con ventana fallaron y la tercera pasó.** En la segunda quedó registrado el motivo: teclas reales
  (A, W, D, con sus repeticiones) mezcladas con las simuladas, o sea, alguien usó el teclado con la ventana de la
  prueba delante. La primera falló igual (6 saltos de KB1 donde se esperaba 1) pero sin registro de eventos, así
  que la causa es una suposición. Las corridas con ventana duran 40 s y aceptan el teclado de verdad; el gate corre
  sin ventana y no le afecta.
- Sin comprobar por falta de hardware: un mando real (nombres de botones, ruido del stick cerca de la zona muerta),
  el numérico con Bloq Num apagado, y cuántas teclas a la vez aguanta el teclado con dos jugadores.

## Fase 2 — hecho

- 2a: `Protocol` (versión, canales, tipos de mensaje, saludo), `Transport` + `EnetTransport`, `NetClock`,
  autoload `NetManager` (host / join / leave, 6 RPC con firmas congeladas, saludo de versión, expulsión de peers
  que no saludan en 3 s, señales). 95 tests.

- 2a2: `tools\run_net_pair.ps1 -Scenario <s> -Case <c>` (lanza host y clientes en 127.0.0.1 en tiempo real, espera el
  archivo "listo" del host, mata lo que quede y da el veredicto), escenario `net_smoke` con 3 casos, etapa M2 en
  `gate.ps1`, `Start-Godot` / `Complete-Godot` en `_godot.ps1`, código de salida propio por escenario.

- 2c: autoload `PlayerRegistry` (4 slots; alta y baja por petición al host; la tabla se difunde entera),
  `SpawnManager` bajo `Main` (único que crea y libera stickmen; cada aparición es una vida `P{pid}_L{vida}`),
  `StickmanPuppet` (solo la vista, para los jugadores de otro PC; aún no se mueve). `Main` arranca la partida local
  por ese mismo camino. Escenario `net_spawn` (M1 con 2 jugadores locales y M2 host + cliente),
  `Scenario.start_net_from_args()`, comparación de medidas entre procesos en `run_net_pair.ps1` (`Compare`).
  Protocolo en versión 2. 110 tests.

- 2d: `RagdollCodec` (`capture` / `encode` / `decode` / `time_diff_ms`, clase `Snapshot`), escenario
  `codec_mirror` (un stickman corre, salta y recibe un golpe; un títere encima muestra su pose pasada por el códec).
  `stickman.gd` no se tocó: el códec lee su estado con la API que ya había. 120 tests.

- 2e1: `RagdollRelay` (nodo bajo `Main`: envía cada 4 ticks, el host reenvía, reparte a los títeres),
  `SnapshotBuffer`, `PuppetDriver` (100 ms de retraso), escenario `net_sync` (M1 local, M2 con 1 y con 2 clientes),
  `tools\_traces.ps1` (cruza las trazas de pose de todos los procesos), ADR-005. Protocolo en versión 3. 134 tests.

- 2e2: `NetSim` (`src/net/net_sim.gd`: retraso, jitter y pérdida con semilla, sobre lo que llega de otros peers),
  aplicado en `NetManager` (los 6 RPC conservan su firma; cada uno pasa por `_hold` y luego por su `_handle_*`),
  `NetDebugOverlay` (F3: modo, ping, subida, simulador y estado de cada títere), caso `net_sync/lag` en M2
  (`--net-sim=50,10,3` en host y cliente) y `run_net_pair.ps1 -SimSeed <n>`. `NetManager.get_sent_bytes_total()`
  (contador que no se pone a cero), `get_last_event_seq()`, `get_net_sim()`. El protocolo no cambia. 152 tests.

- 2e3: `InterpDelay` (`src/net/interp_delay.gd`: retraso de interpolación por títere según lo tarde que llegan sus
  snapshots; lógica pura, 19 tests), `PuppetDriver` lo usa y no deja que la hora mostrada retroceda, F3 muestra
  el retraso de cada títere, caso `net_sync/three_lag` en M2 (host + 2 clientes con `50,10,3`) y límite de retraso
  propio para los títeres que cruzan dos tramos (`_traces.ps1`: ≤ 150 ms un tramo, ≤ 250 ms dos). Un cliente ya no
  envía ni acepta snapshots hasta tener el reloj sincronizado. El protocolo no cambia. 171 tests.

- 2f: `SilenceWatch` (`src/net/silence_watch.gd`: 4 s sin recibir nada de un peer = caído; el host lo expulsa, el
  cliente cierra la sesión con `host_closed`) y tope de 8 s para conectar, los dos en `NetManager`. Petición
  `RESPAWN` (el dueño pide otra vida; el host valida dueño y vida) en `SpawnManager`. `Main` arranca con `--host`
  / `--join=IP` / nada, hace aparecer a todo el que entra, avisa en pantalla y vuelve a local si pierde la sesión.
  `host.cmd` y `join.cmd`. `run_net_pair.ps1` puede matar a uno de sus procesos a mitad (`Kill`), escenarios
  `net_drop` y `net_play` (M1 y 5 casos de M2), ADR-006. Protocolo en versión 4. 183 tests.

## Observaciones de 2f

- **Cliente matado** (`net_drop/client_killed`, host + 2 clientes, `taskkill` al cliente 1 a los 4 s): el host quita
  a su jugador del registro y del mundo a los 3991-4003 ms de su último snapshot (límite 6000), sigue hosteando,
  hace reaparecer a su propio jugador y el cliente que queda acaba con el mismo registro, los mismos nodos
  (`P0_L1` y el suyo) y el mismo número de evento. Sin líneas de error en ningún log. 3 de 3 seguidas.
- **Host matado** (`net_drop/host_killed`): el cliente termina con `host_closed` a los 3992-4000 ms (límite 10000),
  registro `0:- 1:- 2:- 3:-`, ningún nodo de jugador, `OfflineMultiplayerPeer`; después da de alta y hace aparecer
  un jugador en local sin enviar nada. 3 de 3.
- **Partida manual por el camino de `Main`** (`net_play/basic`): host `P0_L1` (tecla R) y cliente `P1_L2` (una caída
  fuera del nivel y una tecla R), iguales en los dos procesos; el jugador del cliente reaparece 3-4 ticks después
  de salirse (25-33 ms en localhost); teclas de mover y K funcionan en los dos; los dos jugadores aparecen a 457 px
  uno de otro; el host rechaza las 2 peticiones falsas del cliente (jugador ajeno, vida equivocada); los títeres
  van con 100 ms de retraso. 3 de 3.
- **Host matado en partida manual** (`net_play/host_killed`): a los 3993-4001 ms el cliente muestra "El anfitrion
  cerro la partida o se perdio la conexion. Sigues en local." y sigue con su jugador (`P0_L0`, registro
  `0:p1/0/c0`), que responde al teclado. 4 de 4.
- **Sin host** (`net_play/no_host`): `join` se rinde a los 8009 ms con `connect_failed`, avisa y queda en local.
  Antes de poner el tope, a los 10 s seguía "conectando" sin jugador ni aviso.
- **Solo con ENet no llegaba con margen:** medido antes de añadir el vigilante, 5758-5902 ms (host pierde cliente) y
  5400-5917 ms (cliente pierde host), 4 ejecuciones de cada. Detalle y motivo en ADR-006.
- **M1 (sin red):** `net_drop` (2 jugadores locales, uno se da de baja) y `net_play` (partida local por `Main`:
  correr, caerse, K, R; el jugador acaba en `P0_L2`) pasan sin enviar un byte.
- **Lo que mide el tiempo:** desde el último paquete de estado recibido del que cae hasta que desaparece (host) o
  hasta que termina la sesión (cliente). El que cae envía 30 por segundo, así que el error es de un frame.
- El proceso matado no deja centinela ni volcado; el lanzador comprueba que seguía vivo al matarlo, que no
  escribió `HARNESS_DONE` y que su log no tiene errores. Las comparaciones entre procesos se hacen solo entre los
  que quedan.
- `Main` ya no tiene `LOCAL_PLAYER_ID = 0`: el jugador de cada proceso es "el de índice local 0 de mi peer"
  (`get_local_player_id()`), que en el cliente es el 1.
- No hecho de lo que dice la especificación de desconexiones: icono de conexión sobre un jugador que lleva 2 s
  sin enviar estado (hoy se queda quieto hasta que el host lo quita a los 4 s).
- `host.cmd` y `join.cmd` no se han lanzado (abren ventanas): se probó su manejo de argumentos con una copia que
  imprime la línea en vez de lanzarla (IP opcional, `--net-sim=50,10,3` y `--port` pasan intactos).
- cmd parte los argumentos por `=` y `,`: en un `.cmd`, `%1` de `--net-sim=50,10,3` es solo `--net-sim`. Por eso
  `join.cmd` pasa `%*` entero y solo le quita la IP del principio.

## Hito H2: qué tiene que probar Erick

Lo más corto es lanzarlos desde una consola con `--quick`; sin él se pasa por el lobby (ver "Cómo probar"), que
también conviene probar así: entrar los dos, color, listo y F5 en el anfitrión.

1. `host.cmd --quick`: se abre una ventana con el aviso "Hosteando en 127.0.0.1:24565", en el lobby, esperando.
2. `join.cmd --quick`: segunda ventana, aviso "Conectado a ..."; la partida empieza sola: aparecen los dos
   stickmen (amarillo y rojo) y a los 3 s se pueden mover. Cada ventana mueve al suyo con A/D/W cuando tiene el
   foco; el otro se ve como títere.
3. Con latencia: cierra las dos y lánzalas con `host.cmd --quick --net-sim=50,10,3` y
   `join.cmd --quick --net-sim=50,10,3` (50 ms de retraso, 10 de variación, 3 % de pérdida en cada sentido;
   prueba también `100,20,5`). F3 muestra ping, retraso de cada títere y % de frames sin datos.
4. Tres jugadores: un `host.cmd --quick=3` y dos `join.cmd --quick`.
5. Qué mirar: ¿tu personaje responde igual que en `play.cmd`?, ¿el rival se ve fluido o a saltos?, ¿el golpe de
   prueba (K) y reaparecer (R, o tirarte del nivel) se ven bien desde la otra ventana?
6. Cierra la ventana del host: la del cliente debe volver al menú con el aviso "El anfitrion cerro la partida o
   se perdio la conexion." Si en vez de cerrarla la matas desde el Administrador de tareas, lo mismo pero 4 s
   después.

Para jugar desde otro PC de tu red: en el que hostea, `host.cmd --bind=*` (Windows preguntará por el Firewall:
permitir en redes privadas; puerto 24565/UDP); en el otro, `join.cmd <IP del host>` (la IP sale de `ipconfig`).
El otro PC necesita la carpeta del proyecto con `.tools\godot\`, porque todavía no hay exe exportado.

## Observaciones de 2e3

- **Resultado de `net_sync/three_lag` (semilla 1, 5 ejecuciones seguidas, todas verdes).** Títeres de un tramo
  (host ↔ cliente): error medio 0.43-0.62 px, p95 0.87-2.24 px, máximo 5.7-15.7 px, retraso medido 103-114 ms.
  Títeres de dos tramos (cliente visto por cliente): error medio 0.47-0.68 px, p95 1.44-2.54 px, máximo
  6.1-15.1 px, retraso medido 167-176 ms. Frames sin datos, el peor títere de cada proceso: 0.55-2.65 %.
  473-550 muestras por títere. Retraso que marca F3: 107-117 ms (un tramo) y 174-181 ms (dos tramos).
- **Otras 11 semillas (2 a 12), una ejecución cada una:** todas verdes; frames sin datos 0.4-3.4 % (3.6 % el peor
  si se cuenta desde 1.5 s), retraso de dos tramos 169-187 ms, de un tramo 105-120 ms.
- **Sin calentamiento:** los frames sin datos se cuentan desde el primer frame de cada títere. Se probó contar
  desde 1.5 s y no cambiaba nada (0.7-1.4 % frente a 0.7-2.1 %), así que el umbral del 5 % se aplica a todo.
- **Los casos de antes no empeoran** (2 ejecuciones cada uno): `basic` media 0.41-0.42 px, p95 0.79-0.93 px,
  0 frames sin datos, retraso medido 98-103 ms; `three` media 0.36-0.43 px, p95 0.70-0.86 px, 0 frames sin datos,
  96-105 ms; `lag` media 0.49-0.64 px, p95 1.12-1.71 px, 0.9-1.3 % de frames sin datos (antes 1.2-3.3 %),
  106-113 ms. En `basic` y `three` el escenario exige además que el retraso se quede exactamente en 100 ms.
- **Fallo que ya estaba y salió al probar otras semillas: un cliente enviaba snapshots antes de tener hora de red.**
  Si el primer ping o su respuesta se perdía, el cliente aparecía y enviaba sus dos primeros snapshots con el reloj
  sin sincronizar (130 ms de error en la prueba). Con el retraso fijo no se notaba; con el adaptativo, esos dos
  snapshots "viejísimos" subían el retraso de ese jugador a 240-300 ms durante 15-20 s (3 de 8 semillas fallaban
  el límite de retraso). Ahora `RagdollRelay` no envía ni acepta snapshots hasta `NetClock.is_synced()` (5
  muestras, ~0.5 s): en ese rato el títere se queda de pie donde apareció. La semilla 1 (la del gate) no lo
  provocaba.
- El mismo fallo podía dejar un títere congelado varios segundos si el reloj local del cliente iba por delante del
  de la partida (el buffer rechaza todo lo "anterior" a lo que ya tiene). No se llegó a ver; ya no puede pasar.
- La medida de subida de `net_sync` empieza cuando ya circulan todos los snapshots (antes, en el tick 60 fijo): si
  no, el medio segundo de espera del reloj bajaba la media y el límite de 26 kbps comprobaba menos.
- Un snapshot perdido sigue dejando un hueco corto: el margen (40 ms) cubre el intervalo de envío, no una pérdida
  entera. De ahí el 0.5-2.7 %.
- El retraso solo salta de golpe en los 10 primeros snapshots de un títere (0.33 s); después sube 40 ms/s y baja
  10 ms/s. Si una racha mala lo sube al máximo (300 ms), tarda 20 s en volver a 100.

## Observaciones de 2e2

- **Uso:** `--net-sim=50,10,3` detrás de `--` en cualquier proceso (también en la partida normal). Cada proceso
  retrasa lo que RECIBE: con el mismo ajuste en los dos lados el ping sale 2 × lag más un frame.
- **Resultado con `50,10,3`, 1 cliente, semilla 1 (la del gate), 11 ejecuciones:** error medio 0.49-0.67 px,
  p95 1.0-2.4 px, máximo 10-25 px (en el golpe), retraso 95-106 ms, frames sin datos 1.2-3.3 % por títere,
  ping 100-108 ms, eventos completos y en orden (mismo registro, mismos nodos, mismo último número de evento).
- **Con otras 10 semillas (14 ejecuciones):** error medio 0.41-0.76 px, p95 0.8-2.6 px, máximo 8-26 px, frames sin
  datos 0.3-4.3 %, ping 100-109 ms. Dentro de los umbrales, pero el de frames sin datos (5 %) queda cerca. 3 de esas
  14 fallaron por otra cosa (la cuenta de rechazos; ver el hallazgo de abajo), que se corrigió después: de esas 3
  no hay medida de error de posición, solo de frames sin datos y ping.
- **Por qué faltan datos:** un snapshot tarda en estar disponible 50 ± 10 ms de red + hasta 2 frames (8 ms cada
  uno) de espera en el receptor; el títere muestra la pose de hace 100 ms y los snapshots salen cada 33 ms. Cada
  snapshot perdido deja al títere ~25 ms sin datos (3 % de pérdida → ~2 % de los frames), y cuando el jitter y la
  fase de los frames coinciden en lo peor falta algún frame aunque no se pierda nada. Con la misma semilla el
  resultado varía entre ejecuciones (1.2-3.3 %) por esa fase, no por la pérdida.
- **Los errores de posición tienen mucho margen** (media 0.7 de 4 px, p95 2.6 de 15 px): mantener la última pose
  25 ms casi no se nota en la medida.
- **Hallazgo: un snapshot puede llegar antes que el evento que hace aparecer a su jugador** (canales distintos,
  retrasos distintos). Pasó en 4 de 14 ejecuciones con otras semillas; nunca con la semilla 1. Antes se contaba
  como "vida equivocada"; ahora `RagdollRelay.rejected_unspawned` lo cuenta aparte. Se tira igual y no hace daño.
- `net_sync` con `--net-sim` cambia tres comprobaciones y solo entonces: frames sin datos ≤ 5 % (sin simulador
  sigue siendo 0), los snapshots falsos pueden haberse perdido antes de llegar (nunca puede haber rechazos de más)
  y el ping del cliente debe estar entre 90 y 130 ms. **La comprobación de los falsos queda débil con pérdida:**
  solo asegura que no sobran rechazos; que se rechazan lo prueban los casos sin simulador (cuenta exacta).
- El simulador trabaja por mensaje y no por datagrama, y entrega una vez por frame. Para el orden del estado no
  fiable se eligió "esperar al anterior" en vez de "tirar el atrasado" (lo que haría ENet): con jitter 10 ms y
  envíos cada 33 ms da lo mismo, y así la pérdida es exactamente la pedida.
- La pantalla de F3 se probó sola en `boot_local` (tecla simulada) y con títeres reales en `net_sync` (una línea
  por títere). Captura revisada: `.out\shots\scene_boot_local_s1_visual.png`.
- `PROTOCOL.md` tenía una viñeta cortada (la de `NetClock`): reconstruida a partir del comentario del código.

## Observaciones de 2e1

- Resultado típico en localhost (títere frente al stickman real a la misma hora de red, peor de los 11 segmentos):
  error medio 0.4 px, p95 0.8 px, máximo 5-9 px (en el golpe), retraso 97-107 ms, 0 frames sin datos,
  21.4-22.0 kbps de subida por jugador. Con 2 clientes cada uno ve al otro a través del host con los mismos números.
- Un cliente envía dos snapshots falsos (jugador del host; vida inexistente): el host los cuenta y los tira.
- **Tres trampas de ENet/Godot** encontradas y arregladas: ver ADR-005. La primera ejecución perdía 2 de cada 3
  snapshots del cliente. Sin las sondas (`ENetPacketPeer.get_statistic`) no se habría visto la causa.
- Una vez (1 de ~25 ejecuciones) hubo un pico aislado de 40 px en un frame con el p95 normal: probablemente un
  paquete perdido justo en el golpe. No afecta al gate (media y p95); 2e2 medirá la pérdida de paquetes a propósito.
- `net_spawn` comprobaba que el títere no se movía de su sitio (≤ 1 px): ya no es cierto, ahora sigue a su dueño.
  La comprobación pasa a "cerca de donde apareció" (≤ 40 px; el dueño está de pie sin moverse).
- El caso con 2 clientes (`net_sync/three`) se adelantó a esta sub-fase porque es la única forma de probar el reenvío.
- `Compare-Traces` va en un archivo aparte (`tools\_traces.ps1`) que `run_net_pair.ps1` carga con punto.

## Observaciones de 2d

- Espejo de 700 ticks: error máximo 0.125 px por eje y 0.000048 rad; 0 marcas y 0 cabeceras distintas; la hora de
  16 bits da la vuelta a mitad de la prueba y los pasos siguen midiendo 8-9 ms.
- Captura revisada (`.out\shots\scene_codec_mirror_s1_visual.png`): el títere azul repite la pose del stickman
  amarillo en pleno salto.
- En ese guion el stickman solo figura "en suelo" 242 de 700 ticks (dos saltos, un golpe y parpadeo al correr).
  Si la marca se usa para algo visible en el títere (2e en adelante), conviene filtrarla.

## Observaciones de 2c

- M2 `net_spawn/basic`: host y cliente acaban con el mismo registro (`0:p1/0/c0 1:p<peer>/0/c1`) y los mismos nodos
  (`P0_L1 P1_L0`); en cada uno hay 1 stickman simulado y 1 títere. El cliente pide dos cosas prohibidas (repetir
  jugador, quitar al del host) y recibe 2 rechazos. Al irse el cliente, el host se queda solo con `P0_L1`.
- El cliente llega cuando el jugador del host ya está en juego: lo recibe por el envío directo al entrar.
- La comparación entre procesos está probada en negativo: una medida distinta da `NET FAIL`.
- **El formateador trata `puppet` como palabra reservada** (lo era en Godot 3): una variable con ese nombre da
  "parse errors" aunque Godot la compile. Tampoco usar `master`, `remote`, `remotesync`, `puppetsync`.
- Un títere no tiene cuerpos físicos ni hurtbox todavía: las hurtbox llegan con el combate (4c).
- Los eventos que el host emite al cerrar su sesión (vaciar registro, desapariciones) ya corren en modo local.

## Observaciones de 2a2

- Primera conexión real: saludo aceptado, 5 muestras de reloj, ida y vuelta de 8 ms en localhost (un frame a 120 fps).
- Versión distinta: el cliente recibe la bienvenida, ve que no coincide y sale con código 11 en 9 ticks; el host
  sigue hosteando con 0 peers aceptados.
- Si el host se va, el cliente termina con el motivo `host_closed` en el acto (no espera al tiempo de espera de ENet).
- El gate completo tarda ~55 s (31 escenarios + 3 pares de red). No quedan procesos de Godot vivos.
- Los casos de red se definen dentro de `run_net_pair.ps1` (tabla `escenario/caso`), porque pasar arrays como
  argumentos a `powershell -File` no es fiable.
- **No meter código PowerShell dentro de un `node -e '…'` de bash**: las comillas simples se pierden y el archivo
  queda roto (pasó con `_godot.ps1`; se restauró con `git checkout`). Los `.ps1` se escriben con la herramienta Write.
- En PowerShell las variables no distinguen mayúsculas: `$case` y el parámetro `$Case` son la misma.

## Observaciones de 2a

- Confirmado en Godot 4.7.2: con `OfflineMultiplayerPeer`, `rpc_id(1, …)` y `.rpc(…)` de un método `call_local` se
  ejecutan en el acto, una sola vez, y `get_remote_sender_id()` devuelve 1. El modo local usa el mismo camino que el host.
- **Lo que NO está probado todavía**: nada que cruce la red de verdad (saludo entre dos procesos, ping/pong, canales
  no fiables, desconexiones). Eso es 2a2.
- Eventos: los difundidos van numerados desde 1 sin huecos; los enviados a un solo peer llevan `seq = 0`. La
  bienvenida lleva el último número emitido para que el cliente empiece a contar desde ahí.
- El saludo se responde siempre, también si la versión no coincide: quien se va es el cliente, para poder mostrar
  qué versión tiene el host.
- GDScript: `-1 << 30` no compila (desplazar un negativo); `Dictionary[String, Variant]` como resultado obliga a
  copiar cada valor a una variable tipada: mejor una clase interna (`Protocol.Hello`, `Protocol.Welcome`).
- Hostear en `127.0.0.1` dentro de un test no dispara el aviso del Firewall de Windows.

## Hito H1: qué tiene que probar Erick

`play.cmd --quick` (sin `--quick` abre el menú y hay que pasar por el lobby, que pide 2 jugadores) abre el nivel
de prueba con un stickman amarillo, que se puede mover a los 3 s. A/D mover, W o Espacio saltar (otra vez en el aire =
salto aéreo), S + salto bajar de una plataforma, K golpe de prueba, R reaparecer. Diez minutos y tres respuestas:
¿responde al control?, ¿se cae solo?, ¿el salto se siente bien? Candidatos conocidos a retocar: balanceo de piernas
al correr (fricción de los pies), fuerza del aturdimiento, velocidad de carrera y de salto. Todo está en
`data/stickman_config.tres`.

## Hecho

- 1j: `Main` (`src/game/main.gd`) arranca la partida local de prueba cuando no hay `--scenario`: nivel, cámara,
  jugador de teclado, reaparición al salir de la zona de muerte. `DebugInput` (teclas K y R, y simulación de teclas
  para pruebas), `DebugOverlay` (ayuda y estado en pantalla). Escenario `boot_local`, que maneja el juego con teclas
  simuladas de punta a punta.

## Observaciones de 1j

- `Input.parse_input_event` + `Input.flush_buffered_events()` con un `InputEventKey` (con `physical_keycode`) sí
  actualiza `Input.is_physical_key_pressed` en `--headless`: el camino del teclado se puede probar sin persona.
- `Main` procesa antes que sus hijos: lee la entrada al empezar el tick y el stickman ya la encuentra lista.
- GDScript-formatter no es estable con un ternario anidado partido en varias líneas (formatea y luego `--check`
  falla): usar `if/elif`.
- Arranque normal sin escenario en headless: sin errores en el log.

- 1i: `Stickman.apply_knockback(velocidad, segundos de aturdimiento, punto de impacto)`, `is_stunned()`,
  `get_effective_strength()`, señal `knocked_back`. Aturdido ignora la entrada, se desploma y al terminar recupera la
  fuerza en 30 ticks y se levanta solo. Escenario `knockback` (4 casos × 3 semillas). 74 tests.

## Observaciones de 1i

- **Fuerza durante el aturdimiento: 0.02, no el 0.1 del plan.** Con 0.1 el stickman seguía de pie junto a la pared: el
  PD implícito sostiene la pose aunque se reduzca la ganancia. Con 0.02 la cadera baja a 10–28 px del suelo y se
  levanta en 41–93 ticks. Se vio en la captura, no en las métricas: el escenario mide ahora cuánto cae.
- **Golpe hacia abajo a alguien en el suelo: rebota hacia arriba al 80 %** (`knockback_ground_bounce`). Sin esa regla,
  lanzar a 2600 px/s contra el suelo a un stickman que ya lo pisa lo hundía y Rapier lo expulsaba a 2310 px/s hacia
  arriba (subía 1800 px). El choque real contra el suelo se prueba con el golpe recibido en el aire.
- Separación de articulaciones al tope de velocidad (2600 px/s): entre 1 y 5.8 px según la semilla y sin relación
  clara con ningún ajuste (iteraciones de Rapier, extra de impacto, giro, tope más bajo). Siempre por debajo de 6,
  pero **sin el 20 % de margen** que pide la estrategia de pruebas. A 1080 px/s el pico es ≤ 1.4 px.
  Los resultados del gate son deterministas (semillas fijas), así que no es un test intermitente. Ver ADR-003.
- Los ajustes de Rapier viven en `physics/rapier/solver/*` (`num_iterations`, `num_internal_pgs_iterations`) y se
  pueden probar con `override.cfg`. Subir `num_iterations` de 4 a 8 cuesta un 3 % de CPU y baja la mayoría de los
  picos, pero no todos: se dejó en 4.
- Stickman dentro del árbol en los tests que usan posiciones globales (`add_child_autofree`).

- 1h: `Jump` (salto de suelo, coyote, buffer, salto aéreo, bajar de plataforma), control en el aire en `Balance`,
  regla de plataformas atravesables dentro de `Stickman` (`_update_oneway`), poses de subida y de caída, señales
  `jumped(air)` y `dropped`. Escenario `jump` (6 fases) y `oneway` reescrito con entrada del jugador. 64 tests.

## Observaciones de 1h

- Ápice 200.1 px con `jump_speed = 652` (con los 626 del cálculo en vacío se quedaba en 184). Vuelve a estar de pie
  31 ticks después de aterrizar.
- Coyote: pulsar 8 ticks después de dejar el borde da salto de suelo; 16 después ya es el salto aéreo.
  Buffer (con el salto aéreo gastado): 12 ticks antes de aterrizar salta; 24 antes no.
- Una pulsación en el aire con salto aéreo disponible se gasta como salto aéreo, no se guarda en el buffer.
- Tras saltar, la detección de suelo tarda 2–3 ticks en apagarse: `Jump` ignora el suelo 8 ticks para no repetir.
- Plataformas: se busca la plataforma atravesable más cercana bajo la cadera (barrido de 300 px). Es sólida solo si
  todo el cuerpo está por encima; por eso se camina por debajo sin chocar. Sin plataforma debajo, la colisión con
  esa capa queda apagada.
- El escenario mide el aterrizaje con una predicción balística; las fases de buffer necesitan 420 ticks porque hacen
  dos saltos seguidos (con 330 la fase terminaba antes de aterrizar y parecía un fallo del buffer).
- En el aire solo se dirige mientras el jugador empuja el mando (1400 px/s², la mitad que en suelo); sin entrada se
  conserva la inercia.

- 1g: `Locomotion` (de `PlayerInput` a velocidad pedida, orientación y pose), `PoseLibrary.run(fase)`,
  `Stickman.input`. Escenario `run` con 3 semillas, controlado por `ScriptInputProvider`. 54 tests.
  El harness admite `--shot-tick=<n>` y `run_scene.ps1 -ShotTick <n>` para capturar a mitad de escenario.

## Observaciones de 1g

- Corre 658 px en 1.7 s (velocidad máxima 430 px/s), frena por debajo de 30 px/s en 22 ticks, y los dos lados
  difieren un 0.2 %. Pecho a 0.23 rad como mucho.
- **Las piernas no seguían la pose**: con los músculos de las piernas a 5 Hz y cadencia máxima 3.2 zancadas/s el muslo
  solo llegaba a 10° hacia delante de los 38° pedidos (el stickman "patinaba"). Con piernas a 8 Hz y cadencia máxima
  2.4 llega a 24° delante y 34° detrás. El escenario exige ahora al menos 19° (0.33 rad) en ambos sentidos.
- Con fricción de pie 0.3 el balanceo es completo (38–40°) pero pierde el suelo un 7 % del tiempo y frena peor: se
  deja en 0.9. Es un candidato a retocar cuando Erick juegue (hito H1).
- Quien controla un stickman hace `input.end_tick()` y luego `provider.poll(input, tick)` al empezar cada tick, antes
  de que el stickman procese. En el juego lo hará `InputRouter` (3a).
- Sin `input` (null) el stickman respeta la pose y la velocidad puestas desde fuera: así siguen funcionando los
  escenarios anteriores.

- 1f: `Balance` (fuerza de sostén vertical con suelo debajo, control de velocidad horizontal, detección de suelo con
  histéresis por barrido de un círculo), `Stickman.is_grounded()`, `get_ground_distance()`, `move_target_speed`.
  Escenario `stand` con 3 semillas. 44 tests. **La altura objetivo de la cadera es 56 px, no los 52 del plan.**

## Observaciones de 1f

- Con 52 px las piernas sostenían la cadera a 57 px (por encima del objetivo) y la fuerza de sostén quedaba a cero:
  el plan no contó los 4 px que la cápsula del pie sobresale del hueso. Con 56: error de altura 1.2 px, pies a 0.05 px
  del suelo, pose a 0.07 rad.
- `PhysicsDirectSpaceState2D.cast_motion` funciona con Rapier; devuelve `[1, 1]` si no hay suelo al alcance.
- `float(ProjectSettings.get_setting(...))` choca con los avisos de tipado: asignar el `Variant` a una variable tipada.
- La detección de suelo todavía no mira la inclinación de la superficie (los niveles actuales son planos).
- El freno horizontal de `Balance` detiene un empujón de 150 px/s en menos de 90 ticks; en 1g pasa a seguir
  `move_target_speed`.

- 1e: comparación Godot Physics / Rapier 2D con 12 pruebas; se adopta Rapier. Escenarios nuevos en el gate:
  `engine_probe`, `impulse_stress`, `area_events`, `respawn`, `oneway`, `pause`, `teleport`, `perf4` (20 corridas, ~30 s).
  `Stickman` gana `set_oneway_enabled`, `set_uniform_velocity`, `teleport`, `get_bottom_y`. `Scenario` gana ayudas
  (`add_level`, `add_static_box`, `spawn_stickman`, `frame_camera`). El harness sigue contando ticks en pausa.
  `toolsset_physics.ps1 -Engine Project|GodotPhysics2D|Rapier2D` para medir con otro motor sin tocar el proyecto.

- 1d: `Muscles` (PD implícito por segmento, espacio mundo o relativo al padre), `JointLimits` (resorte implícito fuera
  de rango), `PoseLibrary` (STAND, JUMP_RISE, FALL), `Stickman.facing`, `muscle_strength`, `set_target_pose`,
  `get_pose_error`. Escenario `pose_hold` con 3 semillas. 37 tests.
  `ragdoll_drop` corre ahora con fuerza muscular 0 (flojo) y límites activos.

- 1c: stickman pasivo construido por código: `Segment` (11 ids fijos), `StickmanConfig` + `data/stickman_config.tres`,
  `StickmanBuilder`, `StickmanView` (`set_pose` de 33 números), `Stickman` (`get_center`, `get_velocity`, `get_pose`,
  medidor de separación de articulaciones). Escenario `ragdoll_drop` con 3 semillas. 24 tests.
  Sin músculos ni límites todavía: al caer se pliega en un montón.
  Se movieron los puntos de aparición 0 y 3 de `level_test` a encima de las plataformas (debajo no cabía de pie).

- 1b: `Layers` (constantes de capas), `Level` (se dibuja desde sus colisiones, `validate()`, `get_camera_rect()`),
  `SpawnPoint`, `level_test.tscn` (suelo de 1200 px con su parte superior en y = 0, dos plataformas atravesables con
  su parte superior en y = −160, 4 puntos de aparición en y = −80, zona de muerte x ±1260 / −1000 / +680),
  `FixedCamera` en `Main/CameraRig`, escenario `level_smoke`.
- 1a: `PlayerInput` (move, aim, 5 botones con "recién pulsado" de 1 tick), `InputProvider`, `ScriptInputProvider`
  (guion por tick) y `KeyboardInputProvider` (KB1: WASD, saltar W/Espacio, F atacar, G bloquear, H habilidad, T lanzar).
  16 tests. **El proveedor de teclado no tiene test automático**: se prueba a mano en el hito H1 (1j).
- 0d: `tools\check_rules.ps1` (9 reglas de lint), `tools\gate.ps1`, `play.cmd`, `test_scripts_compile.gd`,
  ADR-001 en `docs/DECISIONS.md` con el resultado de las sondas de error. 6 tests.
- 0c: `src/game/main.tscn` (árbol fijo), autoload `DebugHarness`, clase base `Scenario`, `CmdArgs`, `sc_empty`,
  `tools\run_scene.ps1` (headless determinista o con ventana y captura). 5 tests.
- 0b: GUT 9.7.1 en `addons\gut\`, GDScript-formatter 0.27.0 en `.tools\`, `tools\run_tests.ps1` y `tools\fmt.ps1`,
  `tests\unit\test_smoke.gd` (2 tests).
- 0a: carpeta renombrada a `stick-brawl`, Godot 4.7.2 en `.tools\godot\`, repo git en `main`, `project.godot`,
  `tools\_godot.ps1` e `import.ps1`, especificación en `docs/`. Primer import limpio.

## Observaciones de 0a

- Godot ignora de verdad las carpetas que empiezan por punto (`.out\`, `.tools\`): tras el import no aparece ningún
  `.import` ni `.uid` dentro. `tools\` lleva `.gdignore`.
- El primer `--headless --import` de un proyecto vacío no imprime ninguna línea `ERROR:`; `log_allowlist.txt` sigue vacío.
- `Get-ChildItem -LiteralPath … -Include` no filtra en PowerShell 5.1: filtrar con `Where-Object`.
- Los scripts `.ps1` hay que lanzarlos con `powershell -NoProfile -ExecutionPolicy Bypass -File <ruta>`.
- `project.godot` todavía no define `run/main_scene` ni autoloads: entran en 0c con `main.tscn` y `debug_harness.gd`.

## Observaciones de 0b

- Confirmado: **Godot sale con exit 0 aunque haya un `ERROR:`** (GUT sin import previo). El wrapper lo marca rojo por
  la línea de error del log y porque no existe `gut.xml`.
- Un test que falla da exit 1 y `failures=1` en `.out\gut.xml`.
- El plugin de GUT no hace falta activarlo en `project.godot` para la CLI.
- PowerShell 5.1: una tubería con un solo resultado devuelve un string; al hacer splat (`@var`) se pasa letra a letra.
  Envolver siempre en `@( … )`.

## Observaciones de 0c

- `--headless --fixed-fps 120`: un escenario de 60 ticks termina en menos de 1 s de reloj; 1 iteración = 1 tick de física.
- El vigilante del harness corta un escenario que no termina (exit 3, `HARNESS_DONE fail`); un escenario inexistente da exit 2.
- **El import no compila los scripts de `tests\`**: un error de tipos en un test solo aparece al correr `run_tests.ps1`.
- Con HDR 2D el viewport es lineal y de medio flotante: la captura necesita `convert(RGBA8)` + `linear_to_srgb()`.
- `Dictionary.get()` devuelve `Variant` y choca con `unsafe_call_argument`; con diccionarios tipados usar `dict[clave]`.
- GDScript-formatter escribe `{ }` para diccionarios vacíos; correr `tools\fmt.ps1 -Write` antes del gate.
- La captura abre una ventana real en (40,40); el escenario vacío tarda ~3 s en total.

## Observaciones de 1c

- El solver de Godot Physics deja 1.5–4.4 px de separación durante 1–2 ticks en el impacto; ver ADR-003.
- `override.cfg` en la raíz del proyecto SÍ se aplica a `physics/2d/solver/*` (sirve para el spike 1e).
- Los resultados de un escenario con `--fixed-fps 120` y la misma semilla se repiten exactamente entre corridas.
- Operador ternario con dos tipos distintos (`Line2D`/`Polygon2D`): usar `if/else` para no perder el tipo.

## Observaciones de 1d

- El PD explícito del plan diverge con el cuerpo en el aire; se sustituyó por un PD implícito (ADR-004).
- Convención de signos: en Godot la rotación positiva es horaria. Un hueso que cuelga va hacia delante con rotación
  negativa; uno que apunta hacia arriba (cadera, pecho, cabeza), con positiva. Lo resuelve
  `StickmanConfig.get_forward_sign()`; las poses se escriben siempre con "hacia delante" positivo.
- La "inercia efectiva" coincide con los valores del plan (rodilla 188, muslo 696, codo 85, hombro 302, cuello 150,
  cintura 3124, cadera 627).
- Con la fuerza muscular a 0 queda el 15 % de la amortiguación y los límites: el ragdoll flojo ya no se pliega del todo.

## Observaciones de 1e

- Godot Physics separa las articulaciones hasta 39 px en un choque oblicuo a 2600 px/s; ningún ajuste lo corrige.
- `override.cfg` cambia de motor al arrancar; `physics/2d/physics_engine` acepta `"GodotPhysics2D"` y `"Rapier2D"`.
- El log de Godot imprime `PHYSICS ENGINE 2D: Rapier2D v0.36.0` al cargar la extensión.
- Regla de plataformas atravesables: sólida al tener todo el cuerpo por encima y dejar de subir; se suelta solo a más
  de 24 px por debajo de su parte superior o al pedir "bajar" (0.35 s). Falta moverla del escenario al stickman (1h).
- Cambiar `collision_mask` solo cuando cambia de valor, no en cada tick.
- `PhysicsServer2D.body_set_state(BODY_STATE_TRANSFORM)` sobre los 11 cuerpos en el mismo tick teletransporta sin
  estirar articulaciones ni cambiar la velocidad, en ambos motores.
- Con el árbol en pausa la física se detiene y al reanudar sigue igual; el harness usa `PROCESS_MODE_ALWAYS`.
- En bash, un heredoc dentro de un comando con `node -e` falló sin aplicar nada: crear archivos con la herramienta Write.

## Problemas conocidos

- **Los golpes solo "pegan" en partidas en este PC, y con un apaño** (4c): el rival sale despedido como si
  estuviera siempre al 50 %, sin daño ni vidas. En red, atacar mueve el brazo y nada más. Lo arregla 4d.
- **A un rival tumbado no se le puede pegar:** el hitbox va a la altura del pecho de quien ataca.
- **El jab sale al soltar el botón**, así que un toque lento es un jab lento. Pendiente de que Erick lo pruebe.
- **Si un proceso se queda parado más de 4 s en plena partida, pierde la sesión** (si es el host, se van todos
  los clientes). La carga de nivel de 3c no bloquea: los niveles van precargados y cargar uno es instanciarlo
  (0.6-0.8 ms el de prueba; `match_flow` falla si pasa de 500 ms). Un nivel futuro que tarde segundos en
  instanciarse habría que cargarlo por trozos. Solo con ENet ya pasaba a los pocos segundos.
- Sin exe exportado: para probar en otro PC hay que copiar el proyecto con Godot dentro.
- **"Volver" no pide confirmación:** el botón de salir de un dispositivo que no tiene jugador (Esc si el teclado
  1 no está dentro, Retroceso, Back de cualquier mando) saca del lobby al menú; en el anfitrión eso cierra la
  partida para todos. Se pulirá con el menú de la Fase 9.
- **Un solo jugador no puede jugar desde el menú** (hacen falta 2 para empezar): para jugar solo,
  `play.cmd --quick`.
- **Con mando no se puede escribir la IP** (sí elegir "Unirse por IP" con la que haya). Hace falta teclado.
- **Sin nombres:** el lobby dice "Este PC - KB1" u "Otro PC"; con dos clientes no se distingue cuál es cuál.
- **`--quick` en el anfitrión empieza con 2 jugadores**: un tercero que llegue después es rechazado ("la partida
  ya ha empezado"). Para 3, `host.cmd --quick=3`.
- **Dos ventanas en el mismo PC y un mando:** lo previsible es que el mando actúe en las dos a la vez (sin
  comprobar; ver "Qué probar con un mando de verdad").

(El de 2e2, "títere de otro cliente con latencia: siempre sin datos", se arregló en 2e3 con el retraso adaptativo.)

## Trabajo en paralelo integrado (fases 5, 8, 9 y 10 adelantadas)

Desde 4c varios subagentes trabajan a la vez en copias aparte (`C:\Users\erick\Documents\stick-brawl-wt\<nombre>`,
worktrees de git en HEAD suelto, sin ramas; `.tools` es un enlace al Godot de la copia principal). Sus commits se
traen a `main` con `git cherry-pick -n`, se pasa el gate completo aquí y se confirma. Lo integrado:

- **5a — cámara de grupo** (`src/game/camera_rig.gd`, `camera_framing.gd`, `camera_shake.gd`; escenario
  `camera_group`). `CameraRig` hereda de `FixedCamera`: en partida encuadra a todos los jugadores (simulados y
  títeres) con zoom 0.45–1.1; fuera de partida y en los escenarios, el encuadre fijo de siempre. Medido: 4 stickmen
  en las esquinas dentro del margen de 80 px desde el tick 7–15; un salto de 600 px de un jugador mueve la cámara
  14.7 px por tick como mucho y se asienta en 82 ticks sin pasarse. La sacudida (`add_trauma`) solo toca
  `Camera2D.offset`; todavía nadie la llama (5b).
  - El viewport en headless es 1920×1920, no 16:9: las cuentas usan el tamaño real.
  - **La vista nunca sale de la zona de muerte + 120 px**, y eso en `level_test` deja el zoom mínimo en 0.70, no
    0.45 (el 0.45 solo se alcanza en niveles más grandes). Si Erick prefiere ver más allá del borde, es una línea.
  - Sin probar: la sensación de la cámara con varios jugadores moviéndose (nadie la ha visto jugar).

- **Fase 8 (geometría) — cinco niveles** (`src/levels/level_01..05.tscn`, `hazard_anchor.gd`; escenario
  `levels_all`). Ids 1–5 en `LevelLoader` (el de prueba sigue siendo el 0): Clásico, Dos islas, La torre, El puente,
  Islotes. Cada uno declara dónde irá su trampa (cajas, sierra, láser, pinchos, lava) sin comportamiento todavía.
  `Level.validate()` comprueba ahora grosor, huecos donde un ragdoll pueda encajarse, 4 puntos de aparición con suelo
  y techo libre, márgenes de la zona de muerte y anclas. Medido: los 4 stickmen de pie en el tick 25–26 en los 6
  niveles, recorrido por todas las plataformas (tramo más lento 266 ticks), caída por los lados fuera en 137–190
  ticks, pico de separación de articulaciones 0.88 px.
  - **Al haber 6 niveles, la segunda ronda de una partida juega el nivel 1** (`RoundFlow` rota): `match_flow` y
    `test_round_flow` esperan ya `l1` en la ronda 2.
  - **Limitación del stickman encontrada (sin arreglar):** dos plataformas atravesables en la misma columna a menos
    de ~410 px: al bajar de la de arriba el ragdoll se queda colgado (separación 57 px) y la de abajo hace de techo
    al saltar. El stickman activa o desactiva TODAS las atravesables según la que tiene bajo la cadera. Por ahora es
    una regla de `validate()` (≥ 410 px); arreglarlo de verdad es tocar `stickman.gd`.
  - Capturas: `.out\shots\niveles\nivel_01..05.png`.

- **Fase 9 (parte) — ajustes y pantalla de opciones** (`src/core/settings.gd`, `src/ui/options.gd`,
  `default_bus_layout.tres`; escenario `options`). `Settings` es una clase estática: volúmenes general / efectos /
  música (buses `Master`, `SFX`, `Music`; 100 = 0 dB, 50 = −6 dB, 0 = mudo), pantalla completa, vsync, sacudida de
  pantalla (ya la lee la cámara) y ayuda en pantalla (guardado; nadie lo lee aún). Se guarda en
  `user://settings.cfg`; con `--scenario` vive solo en memoria salvo `--settings-file=<ruta>`. "Opciones" está en el
  menú principal. `run_scene.ps1` acepta `-Extra 'clave=valor;otra'` para pasar argumentos al juego.
  - **Los botones A y B del mando no funcionaban en los menús:** Godot 4.7.2 trae `ui_accept` y `ui_cancel` solo
    con teclas. `Options.add_pad_actions()` los añade al crear el menú.
- **Fase 10 (parte) — efectos de sonido sintetizados** (`src/fx/sfx_synth.gd`, `sfx_library.gd`, `sfx_player.gd`;
  escenario `sfx`). 14 sonidos generados por código al arrancar (~100 ms en total), sin ningún archivo de terceros:
  salto, salto aéreo, aterrizaje, golpe flojo y fuerte, KO, reaparición, cuenta atrás, "ya", fin de ronda y menús.
  Los de los títeres de otros PCs todavía no suenan (salvo reaparición y KO).
  - **Nadie los ha oído.** Para escucharlos: `play.cmd --sfx-demo` (los 14 en bucle con su nombre en pantalla).
  - Para el combate: hoy cada `knocked_back` suena como golpe; cuando el combate avise de los golpes por su cuenta,
    poner `knockback_sounds_enabled = false` y llamar a `SfxPlayer.play(SfxLibrary.HIT_LIGHT | HIT_HEAVY |
    PUNCH_WHOOSH)`.
- **Selector de nivel en el lobby y menú en partida** (`src/game/level_picker.gd`, `lobby_options.gd`,
  `src/ui/level_preview.gd`, `match_menu.gd`; escenarios `level_select`, `match_menu`, cada uno con caso de red).
  - Lobby: arriba/abajo en cualquier dispositivo del anfitrión cambia el nivel ("Aleatorio" por defecto, luego los 5
    niveles; el de prueba solo con `--scenario` o `--dev`). Se replica con `LOBBY_OPTIONS = 40` (petición y evento,
    1 byte; 255 = aleatorio); a un cliente que lo intente se le deniega. "Aleatorio" no repite el nivel anterior.
    Medido: el cambio se ve en el cliente en 14–26 ms. Argumentos nuevos: `--level=N`, `--level-seed=N`, `--dev`.
  - En partida: Esc o Start abre un menú solo en ese PC ("Seguir", "Opciones", "Salir al lobby" si eres anfitrión
    o local, "Salir de la partida" si eres cliente, con confirmación). **La partida no se pausa.** Mientras está
    abierto, los jugadores de ese PC no reciben entrada (`InputRouter.suspended`) y al cerrar hay que soltar y
    volver a pulsar. "Salir al lobby" tarda ~1 s (acorta el fin de partida solo para esa salida).
  - `RoundFlow` sigue rotando niveles si `rounds_per_match > 1` (solo lo usan los tests).
  - Protocolo en versión 7. Sin probar: mando real, ratón sobre los botones nuevos.
- **Estilo y sensación pedidos por Erick el 2026-10-07:** ver `docs/ESTILO.md` (manda sobre el plan en esos puntos).
- **Aviso sobre las copias de trabajo:** borrar una con `git worktree remove` sigue el enlace `.tools` y borra el
  formateador de la copia principal (pasó el 2026-10-07; se restauró de `%TEMP%\stick-brawl-setup\gdfmt\`, mismo
  SHA-256). Orden correcto: `cmd /c rmdir <copia>\.tools`, comprobar, borrar la carpeta, `git worktree prune`.

## Tests en cuarentena

Ninguno.

## Pendiente de Erick

Ver la sección del mismo nombre al principio de este archivo.

> **2026-12-04: parcial final (versión 2.0 del documento y versión 2.0.0).** El juego no se cambió (decisión de
> Erick): lo que la guía nueva pide y el juego no tiene se declara en el capítulo 1.9 del documento (desviaciones
> D-01 a D-16, ADR-019 y ADR-020). Ver la última sección.
> **2026-10-26: sub-fases P6c, P6d, P8a, P8b, P9 y P10 hechas** (golpe y carrera como el original, jefes con fases
> y un ataque nuevo mortal en la fase 3, agacharse, partidas encadenadas). Cada una en su rama con PR encadenado
> (#9-#14, sobre la cadena #1-#8 del parcial), **ya integradas en `main`**; resumen en `docs/HANDOFF.md`, sección 0;
> detalle al final de este archivo. Último gate: `gut 2041/2041 | M1 287/287 | M2 177/177`, `Protocol.VERSION` 26.
> Pendiente de Erick: probarlas en el juego. La comparación del reposo y el salto con el original quedó descartada
> (Erick, 2026-10-26). Video demo del parcial hecho y aprobado (tráiler v4, ver la última sección); Erick lo subió a
> Drive y está enlazado en el documento y en la release. Etiquetas `fase-5` a `fase-9` puestas.
> **2026-10-26: versión 1.0.0 publicada.** Commit `87a14fb` (gate `gut 2042/2042 | M1 290/290 | M2 177/177`), tag
> `v1.0.0`, release en GitHub con el zip (la v0.2.0 se borró) y build `1.0.0+87a14fb` en itch.io. Documento final del
> parcial: `docs/Parcial_SuperStickBrawl.pdf`. Solo queda la rama `main`. El repositorio sigue privado.
> **2026-10-27: sub-fase 10a hecha** (primer paso del arte definitivo): madera y bosque de fondo en los 4 mapas del
> Bosque, ver la última sección. Erick aprobó el aspecto y toda la serie 10b–10h (un tema por sub-fase).
> Gate verde al cuarto intento (`M2 177/177`, intermitente `guns2/lag_late` 5/5). Los tres primeros fallaron solo en
> M2 por carga del PC: un gate de diagnóstico sobre `main` sin la 10a también falló en red (`guns2/lag_late` 3 de 5).
> Con el PC libre (sin Wallpaper Engine, Epic, CurseForge ni Steam) pasó. Para gates: cerrar esos programas antes.
> **2026-10-27: sub-fase 10b hecha:** chapa remachada y fábrica de fondo en los 12 mapas de la Fábrica (35-46);
> lo común de los paisajes pasa a `ThemeScenery`. Ver la última sección.
> **2026-10-28: sub-fase 10c hecha:** sillares de piedra y castillo de fondo en los 12 mapas del Castillo (55-66).
> Ver la última sección.
> **2026-10-28: sub-fase 10d hecha:** paneles de laboratorio y laboratorio de fondo en los 8 mapas del Láser
> (100-107). Ver la última sección.
> **2026-10-28: sub-fase 10e hecha:** basalto y paisaje volcánico en los 8 mapas de la Lava (130-137). Ver la
> última sección.
> **2026-10-28: sub-fase 10f hecha:** cripta y cementerio de fondo en los 7 mapas de Halloween (145-151). Ver la
> última sección.
> **2026-10-28: sub-fase 10g hecha:** salón del trono en los 4 mapas de los Jefes (160-163). Ver la última sección.
> **2026-10-28: sub-fase 10h hecha:** Anton y Barlow van con el juego (adiós a Impact del sistema). Ver la última
> sección.
> **2026-10-28: sub-fase 10i hecha:** logo dibujado por código en el menú y la intro, y hoja de iconos de armas.
> Ver la última sección.
> **2026-10-28: sub-fase 10j hecha y fase 10 cerrada:** iconos de Kenney en la pantalla de controles. Etiqueta
> `fase-10` puesta. Ver la última sección.
> **2026-10-28: fase 11, todo hecho menos lo que es de Erick.** 11a–11d cerradas; falta probar el zip en un
> PC sin Godot. itch.io ya sirve la build con la fase 10 (`1.0.0+9bcca33`). Ver la última sección.
> **2026-10-24: arte definitivo, PENDIENTE (después de cerrar p6a).** Investigado en
> `docs/research/investigacion_arte_2026-10.md`; decisiones y lo que falta por decidir, en `docs/ESTILO.md`
> ("Arte definitivo"). Rumbo: todo por código, sin IA. Primer paso: un tema de prueba (Bosque: fondo en capas y
> plataformas de madera) para compararlo con el original. No se empieza mientras corra el gate de p6a ni antes
> de su commit.
> **2026-10-24: intro al estilo Alan Becker, PENDIENTE.** Lista de mejoras (tiempos, anticipación, smears,
> impactos, follow-through) en `docs/ESTILO.md` ("Intro: animación al estilo Alan Becker").
> **2026-10-23: parcial de la FESC.** Rama `feat/p3-input-map` (P3 Input Map y herramientas del documento) por
> integrar en el PC de referencia, y P1 (pausa) y P2 (creditos) por hacer: ver la ultima seccion de este archivo.
> **LEE PRIMERO `docs/HANDOFF.md`** (relevo del 2026-10-14, al día el 2026-10-16): estado exacto, decisiones de
> Erick, lo pendiente, la deuda conocida y cómo trabajar con subagentes y candados. Luego `docs/ESTILO.md` y
> `docs/DECISIONES.md` (PPA).
> Estado real (2026-10-16): `main` limpio con 19 armas, director de armas, teoría de decisiones, 5 trampas, 8 mecánicas
> de mapa más las 4 físicas (cajas, barriles, hielo, cadenas; integradas el 2026-10-16, ver la última sección), 56
> mapas, golpe con impulso, dibujo y poses nuevos, sonidos propios y build de Windows
> (gate `gut 1918/1918 | M1 252/252 | M2 172/172`, `Protocol.VERSION` 20; red local arreglada el 2026-10-18).
> Siguiente: que Erick juegue y valide (`docs/PRUEBAS.md`); los 7 mapas por tema con las piezas físicas, solo si
> Erick lo pide. **Lore y jefes hechos (L1-L7, 2026-10-19/20, `Protocol.VERSION` 23): ver la última sección.** Las secciones de abajo son el historial de cada tramo, en orden.

**Fases 0 a 4 cerradas (tags `fase-0` … `fase-4`).** **Motor de físicas: Rapier 2D 0.36.0** (ADR-002).
**Hito H1:** Erick dio el OK para pasar a la Fase 2 el 2026-10-07, sin comentarios sobre la sensación de control.
Si más adelante quiere retocar carrera, salto o aturdimiento, los valores están en `data/stickman_config.tres`.
**Sub-fase actual:** 4e terminada: los golpes hacen daño y lanzan con los números ya afinados, igual en este
PC y en red. Cada jugador tiene un % (se ve en la ayuda de la partida: "dano  J1 25.0 %  J2 0.0 %"); el jab suma
5 % y el golpe fuerte 13 %, y cuanto más % tiene el rival, más lejos sale. Un golpe flojo (los dos primeros
jabs a alguien al 0 %) solo lo sacude en el sitio. **El golpe fuerte empieza a sacar del nivel a un rival que
está en el centro de la plataforma hacia el 110-120 %** (el objetivo era entre 90 y 160). Lo decide el
anfitrión: el PC del atacante detecta, el anfitrión valida y calcula, y el PC del golpeado aplica el
lanzamiento. **Todavía no hay vidas ni KO** (quien se sale del nivel reaparece con 0 %).
La Fase 3 quedó terminada sin tag `fase-3` (lo pones tú, o me lo pides).
El juego arranca en un menú (Jugar en este PC, Crear partida, Unirse por IP, Salir) y de ahí a un lobby con 4
huecos donde cada dispositivo entra, elige color y se marca listo; el anfitrión empieza, se juega, y al acabar
se vuelve al lobby con los mismos jugadores. Probado con 3 stickmen (2 en el host + 1 en un cliente) y con
teclas y mandos simulados; las pantallas son de depuración (el acabado es de la Fase 9).
**Siguiente:** 4f = zonas de muerte, vidas y reaparición (salir de la zona resta una vida en todos; 2 s de
invencibilidad al reaparecer).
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
- **Los golpes con daño de 4d no los has visto.** Igual que arriba (`play.cmd --quick=2` y Enter dos veces en
  el teclado 2), o en red con `host.cmd --quick` y `join.cmd --quick`. Qué mirar: la línea "dano" de la ayuda
  sube 5 % por jab y 13 % por golpe fuerte; los dos primeros jabs a alguien al 0 % solo lo sacuden y a partir
  del tercero ya lo desplazan; en red, ¿se nota tarde la reacción del rival? (en la pantalla del que pega, el
  rival reacciona unos 0.1 s después del golpe en la misma máquina, y unos 0.3 s con 50 ms de latencia).
- **Cómo vuelan y caen los golpeados (4e) hay que verlo jugando; yo solo lo he medido.** Lo que me parece
  más discutible, por si al verlo quieres otra cosa:
  - *Los lanzamientos son la mitad de rápidos que en el plan* (3.6 px/s por punto de KB en vez de 7.2). Con los
    números del plan el golpe fuerte mataba desde el 60 %. Ahora, al 0 % apenas desplaza (un saltito de 43 px),
    al 100 % manda a 344 px y deja al rival a unos 520 px del centro (el borde está a 600), y desde el 120 %
    lo saca siempre. El jab casi no mueve (33 px al 50 %, 62 px al 100 %).
  - *El aturdimiento máximo pasa de 0.9 a 1.2 s.* Con 0.9, a un rival al 100 % se le devolvía el control justo
    al tocar el suelo y salía resbalando del nivel, mientras que al 120 % lo recuperaba en el aire, caía de pie
    y se salvaba. Con 1.2 siempre cae aturdido. ¿1.2 s sin control se hace largo?
  - *El rival vuela tieso y cae de pie.* En el aire el ragdoll conserva la pose (el pecho se inclina apenas 0.1
    rad en los primeros 60 ticks) y aterriza con las piernas estiradas; aturdido, resbala y rebota 100-290 px más. Lo
    que pasa después de aterrizar es bastante caprichoso: por eso el "empieza a matar" baila entre 110 y 120 %.
  - *Al levantarse, a veces salta.* Si el aturdimiento se acaba mientras aún resbala, la fuerza que lo pone de
    pie lo levanta de golpe (al 20 % recorre 82 px volando y acaba a 250-270 px). Es de la recuperación de la
    Fase 1, no lo he tocado.
  - *El % real de muerte en partida será más alto que 110-120*: esa cifra es con el rival sin tocar nada. Uno
    que salte al recuperar el control se salvará de algunos golpes hasta el 160 %, que es desde donde el golpe
    lo saca sin volver a tocar la plataforma. Eso lo dirá el hito H3.
  - *El flinch* es un doblarse corto (el pecho 0.115 rad hacia atrás, la cadera se mueve 8 px) y 0.1 s sin
    control. ¿Se ve? ¿Molesta perder el control con un jab flojo?
  Todo está en `docs/TUNING.md` ("Knockback sobre el ragdoll, afinado (4e)"), con las tablas medidas.
- **Decisiones de 4d tomadas sin ti**, por si quieres otras: el golpeado sale lanzado en cuanto SU PC recibe
  el golpe ya validado, sin esperar la confirmación del anfitrión (el % en pantalla sube un instante después);
  si el PC del golpeado no responde en 0.4 s, el anfitrión da el golpe por bueno y el lanzamiento se aplica
  cuando llega esa confirmación; un golpe a alguien que acaba de reaparecer o de irse no cuenta; el anfitrión
  perdona 0.1 s al cooldown y 250 px al alcance (para no rechazar golpes buenos por la latencia); un golpe
  rechazado no avisa a nadie (ni al tramposo ni al que falló por latencia); el % máximo es 999.9; quien se
  sale del nivel y reaparece vuelve a 0 %; en fin de ronda los golpes ya no cuentan.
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
- **Habilidades (Fase 7, copia `abilities`): la del azul NO es la del plan.** La "burbuja reflectora" del plan
  hacía lo mismo que el escudo que ya tienen todos, así que el azul lleva una **onda de choque** (un empujón
  en cono, poco daño y mucho empuje). Es una propuesta: hay que jugarla y decidir si se queda, se cambia de
  números o se sustituye por otra. Eso y el resto de decisiones de las cuatro habilidades, en "Habilidades
  por color", casi al final de este archivo.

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

- 4d: el golpe en 4 pasos, validado por el host. `CombatAuthority` deja de ser un apaño y pasa a llevar la
  cadena entera (petición `HIT` → evento `HIT` con daño, lanzamiento y aturdimiento → respuesta `HIT_RESULT`
  del PC del golpeado → evento `HIT_COMMIT` con el % absoluto), con 12 motivos de descarte contados, el plazo
  de 400 ms y el gancho de invencibilidad para 4f. `AttackLedger` (`src/combat/`: lo que el host recuerda para
  golpes repetidos y cooldown). `MatchState` guarda el % de cada jugador (`get_percent`, `percent_changed`,
  `host_set_percent`; cada aparición lo deja en 0). `Protocol` en versión 7 con los 5 mensajes nuevos. La
  ayuda de la partida muestra el %. Escenario `hit_pipeline` (M1 con 4 semillas, 4 casos de M2 y M3
  `hit_pipeline/m3`); `punch` usa ya la cadena de verdad. 58 tests nuevos. 426 tests.

- 4e: knockback y aturdimiento sobre el ragdoll, afinados. `Stickman.apply_flinch` (un golpe flojo sacude en
  el sitio: sin lanzar, sin giro de torso y sin tocar la velocidad del conjunto) y `CombatAuthority` elige
  entre flinch y lanzamiento según la marca del golpe. `Knockback.LAUNCH_FACTOR` 7.2 → 3.6 y `HITSTUN_MAX`
  0.9 → 1.2 s; `flinch_recoil_speed` nuevo en la configuración del stickman. El títere recibe las marcas del
  snapshot (`StickmanPuppet.is_stunned()`), sin nada nuevo en el cable. Escenarios `knockback_sweep` (M1, 3
  semillas: 27 golpes por semilla) y `knockback_net` (M1 y 2 casos de M2). 8 tests nuevos. 434 tests.

## Observaciones de 4g (HUD, nombres, resultado y corona)

- **Hecho en 4g:** `Hud` (`src/ui/hud.gd`: paneles abajo y reloj arriba), `ResultsOverlay`
  (`src/ui/results_overlay.gd`: "GANADOR" + nombre + corona, o "EMPATE"), `Crown` (`src/fx/crown.gd`: la corona
  dibujada por codigo, sobre la cabeza de un jugador o como icono de la interfaz), `PlayerNames`
  (`src/core/player_names.gd`: limpieza de nombres). El registro guarda un nombre por jugador (peticion
  `SET_NAME`), `MatchState` quien lleva la corona (evento `CROWN`), `Settings` el nombre del jugador de este PC
  y `MatchReferee` reparte la corona. Argumento `--name=<texto>`. Escenario `hud_crown` (M1 con 2, 3 y 4
  jugadores y 3 casos de red) y 66 tests nuevos (`test_hud`, `test_player_names`, 4 mas en
  `test_match_referee`). 895 tests con lo demas ya integrado.
- **Portado a la main nueva y HUD encogido (2026-10-08).** Erick vio la primera captura y dijo "el HUD
  esta muy grande": los paneles pasan de 360 x 150 a **212 x 70** (lienzo de 1920x1080; en la ventana de
  1280x720 son 141 x 47 px), las cifras del % de 84 a **44**, el nombre de 30 a **17** (minimo 11), los
  puntos de vida de 9 a **4.5** de radio, el reloj de 64 a **48**, el fondo del panel es mas transparente
  (0.74 -> 0.5) y la fila va mas pegada abajo (14 px). Cuatro paneles ocupan 896 px de los 1920. "999.9%"
  necesita 134 px de 191 y un nombre de 16 letras anchas cabe sin cortarse (con 3 vidas; con 4 o 5 vidas y
  16 "W" se cortaria). La corona no se toco. Sobre lo que traia la main: la corona sigue a la pose que
  DIBUJA la vista (durante la pausa de golpe de HitFeel, la clavada), el campo "Nombre" de Opciones usa
  el tema comun (rotulo y campo sin estilos propios, colocados respecto al centro como el resto de la
  pantalla) y HitFeel ya no adelanta la chispa contra una victima que MatchState da por invencible.
- **El HUD:** una fila de paneles abajo, centrada, uno por jugador de la ronda en orden de numero: barra de
  su color, nombre (en su color; si es largo se escribe mas pequeno, hasta 18), un punto por vida (las
  perdidas, apagadas; con mas de 5 vidas se escribe "x12") y el % en cifras (Impact, 44 tras encogerlo) que van de
  blanco (0) a amarillo (50), naranja (100) y rojo oscuro (150 en adelante) y dan un salto de 0.2 s (escala
  1.28) cada vez que cambia. Sin vidas: panel apagado y "ELIMINADO". Arriba en el centro, el reloj (mm:ss, los
  segundos redondeados hacia arriba; rojo y parpadeando en los ultimos 10 s). Se ve en la cuenta atras, la
  ronda y el fin de ronda. No tiene logica: lee `MatchState` y `PlayerRegistry` dentro de sus senales.
- **El reloj y la ayuda de prueba:** la ayuda ocupa la parte de arriba de la pantalla (sus dos primeras lineas
  la cruzan casi entera), asi que con ella a la vista el reloj va justo debajo, centrado; sin ella, arriba del
  todo. No movi ni recorte la ayuda. **"Ayuda en pantalla" de Opciones ahora si hace algo:** en "No", la ayuda
  de prueba no se ve en la partida (y los avisos que salen bajo ella, tampoco).
- **Mismo HUD en todos los procesos** (`hud_crown`: local con 2, 3 y 4, red 1+1 ganando el del host y ganando
  el del cliente, y red 2+1): en cada cambio de `MatchState` o del registro (60-74 por corrida) el texto de
  cada panel coincide con el estado replicado en ese mismo instante; la lista de textos por los que pasa el
  HUD, los tres finales (`ABCDEFGHIJKLMNOP | 0/2 | ELIMINADO   Zoe | 2/2 | 120.0% // ...`), los ganadores
  (`m1:w1 m2:w-1 m3:w1`), lo que dice el resultado (`GANADOR | Zoe // EMPATE // GANADOR | Zoe`) y por quien
  pasa la corona (`1 -1 1`) son identicos entre procesos.
- **Nombres:** por defecto "Jugador N". Un cliente lanzado con `--name=Zoe` se llama Zoe en el lobby y en el
  HUD del host. El jugador 0 pide un nombre con espacios de mas, un tabulador, un salto de linea y un caracter
  de control y todos ven "Ka te Li"; pide 40 letras y todos ven las 16 primeras. En Opciones hay un campo
  "Nombre" arriba a la derecha (se entra con un clic del raton, no con las flechas); se guarda con los demas
  ajustes (en hexadecimal: `name_hex`) y lo usa el primer jugador de este PC la proxima vez que entra en un
  lobby.
- **Reloj:** a los 2.2 s de una ronda de 90 s todos ensenan 88 s; en la partida por tiempo se queda en "0:00"
  en todos al cerrarse la ronda.
- **Corona:** tras ganar la partida 1, el ganador la lleva en la partida 2 en todos los procesos (su stickman
  en su PC, su titere en los demas) y nadie mas; mientras corre (385 px) y salta (202 px) la corona queda a
  0.0 px de su sitio sobre la cabeza, en su PC y en el titere (limite 12; se coloca con la misma pose que se
  dibuja en ese frame, 276 medidas por proceso). Su hueco del lobby lleva la marca. Tras el empate de la
  partida 2 no la lleva nadie; la recupera al ganar la 3 y, cuando deja la sesion (o quita a su jugador), la
  corona desaparece en todos.
- **Colocacion:** con 2, 3 y 4 jugadores los paneles (212 x 70 en un lienzo de 1920 de ancho) no se pisan
  ni se salen. El juego estira un lienzo de 1920x1080, asi que a 1280x720 y a 1920x1080 la colocacion es la
  misma: la cuenta se prueba con ese lienzo en los tests, y los rectangulos de verdad se comprueban en el
  escenario sin ventana (lienzo de 1920x1920) y con ventana de 1280x720 (una corrida con 4 jugadores). **A
  1920x1080 de verdad no lo he abierto.** "999.9%" necesita 134 px y tiene 191.
- **Capturas** (`.out\shots\hud\`, con 4 jugadores locales, sin nadie delante): `hud_4.png`,
  `resultado.png`, `partida2_corona.png`, `lobby_corona.png`.
- **Escenarios de antes:** `options` cuenta un texto mas en la pantalla (el rotulo "Nombre") y lo incluye en
  sus comprobaciones de que nada se sale ni se pisa. Ningun umbral cambio.
- **Pruebas de 4f retocadas aqui** (carreras de la propia prueba, no del juego): `ko_stocks` daba 2 ticks al
  proceso que mira para ver desaparecer a la victima tras el KO; con mala red el evento de desaparicion puede
  llegar algo despues que el del KO (fallo 1 vez de 6 en `ko_stocks/lag`). Ahora espera a que desaparezca, con
  1 s de plazo. Y tres tests leian el reloj dos veces dando por hecho que no avanzaba entre medias.
- **Decisiones tomadas sin Erick**, por si quiere otras: la corona cambia de dueno al acabar CADA partida
  (tambien si se cierra a mano con F7 o desde el menu: entonces se queda sin dueno); el ganador ya la lleva
  puesta durante la pantalla de resultado; una partida cerrada a mano dice "FIN DE LA PARTIDA", no "EMPATE";
  el nombre solo se puede cambiar en el lobby; los nombres se ven tal como se escriben (sin pasar a
  mayusculas); la corona sobre el stickman es pequena (24 x 15 px del mundo).
- **A juicio de Erick, jugando:** si el reloj debajo de la ayuda molesta (se arregla quitando la ayuda en
  Opciones); si la corona se ve lo bastante con la camara alejada; si el parpadeo de la invencibilidad y el
  salto de las cifras se notan o cansan; si 0.7 s de pausa tras el ultimo KO es poco.

## Observaciones de 4f (zonas de muerte, vidas y reaparicion)

- **Hecho en 4f:** `MatchRules` (`src/core/match_rules.gd`, funciones puras: vidas, quien queda, quien gana por
  vidas y por tiempo, reloj, punto de aparicion mas alejado, a quien se acredita un KO), `MatchReferee` (nodo
  `Main/MatchReferee`, lo crea `Main`: aplica las reglas en el host), `InvincibleBlink` (`src/fx/`: parpadeo de
  quien acaba de reaparecer). `MatchState` guarda ademas vidas, quien juega la ronda, limite de tiempo, reloj
  parado, ultimo KO, KOs acreditados e invencibilidad. `Main` ya no pide reaparecer cuando alguien sale de la
  zona: lo decide el arbitro. Escenario `ko_stocks` (M1 con 2 y 3 jugadores, 4 casos de red) y 62 tests nuevos
  (`test_match_rules`, `test_match_stocks`, `test_match_referee`). 697 tests.
- **Las reglas, como quedaron:** 3 vidas y 5 minutos (`--stocks=N`, `--time-limit=S`; en pruebas,
  `MatchReferee.stocks_per_player` y `time_limit_s` en el host). Salir de la zona de muerte quita una vida;
  con vidas se reaparece a los 1.5 s en el punto mas alejado de los que estan en el nivel, con 0 % y 2 s de
  invencibilidad (parpadea); sin vidas se queda fuera hasta la ronda siguiente. Queda uno con vidas: gana, y la
  ronda se cierra 0.7 s despues (para ver el ultimo KO). Se agota el tiempo: gana quien mas vidas tiene; a
  igualdad, el de menor %; a igualdad de todo, nadie (empate). Una partida que empezo con un solo jugador
  (`--quick`) no la gana nadie: termina cuando se queda sin vidas o por tiempo.
- **Mismo resultado en todos los procesos** (`ko_stocks`: local con 2 y con 3, red 1+1 con la victima en el
  cliente y en el host, red 2+1 y red 1+1 con `--net-sim=50,10,3`): el registro de vidas
  (`m1:0=3 m1:1=3 m1:1=2 m1:1=1 m1:1=0 ...`), el de KO (`m1:1/L0/s2/a-1/aviso m1:1/L1/s1/a0/fuera
  m1:1/L2/s0/a-1/aviso m2:1/L3/s2/a-1/silencio`), los ganadores de las cuatro partidas (`m1:w0 m2:w0 m3:w1
  m4:w-1`), las fases, el registro y el numero de evento (69 con 2 jugadores, 91 con 3) son identicos.
- **Un KO, una vida, una vez:** cada KO baja las vidas exactamente 1 en todos (4 KO con 2 jugadores, 7 con 3;
  el sonido de KO y el estallido se piden esas mismas veces en cada proceso). Avisos falsos, todos descartados
  y contados por el host: con la ronda sin empezar (`PHASE`), repetido (`GONE`), de otra vida (`LIFE`), de un
  jugador ajeno (`NOT_OWNER`, solo en red) y 3 bytes sueltos (`MALFORMED`).
- **Reaparicion:** 1500-1509 ms despues del KO en el host y en limpio (limite 1500 +- 60); en el cliente con
  mala red, 1476-1540 (ahi el limite de la prueba es +- 120, porque los dos eventos llegan cada uno con su
  retraso). Siempre en el punto mas alejado de los demas (margen sobre el segundo punto: 93-260 px; cuando dos
  puntos quedan a menos de 50 px de diferencia la prueba no lo exige) y con 0.0 % (la victima estaba al 40 %).
- **Invencibilidad:** el host la fija a 2000 ms de la reaparicion (1998-2000 medido en el host, 1923-1995 visto
  desde un cliente). Un jab dado 0.9 s antes de que acabe se descarta (`INVINCIBLE`: 1 descarte, % = 0.0
  exacto, ningun golpe aceptado); otro dado 0.13 s despues de acabar llega a los ~0.2 s y cuenta (5.0 %). En el
  otro proceso el titere lleva la marca `INVINCIBLE` 2041-2074 ms en limpio y 1934-1947 con mala red (limite
  2000 +- retraso de interpolacion + 100 = +- 200) y su vista llega a la transparencia minima (0.25).
- **Respaldo del host:** con el dueno sin avisar, el host decide el KO a los 1000-1001 ms de ver el fuera a la
  victima (1008-1009 ms despues del teletransporte si la simula el propio host, 1142-1158 si es de un cliente:
  el titere va con retraso). Con un cliente que deja de enviar snapshots sin desconectarse, a los 2992-3068 ms.
- **Fin de partida:** la victima pierde sus 3 vidas y gana el otro en todos; con 3, el eliminado no tiene nodo
  mientras los otros dos acaban. Por tiempo: mas vidas gana; mismas vidas, menor % (12.5 frente a 30.0 y
  40.0); todo igual, empate (-1). El reloj se para donde toca (al cerrarse por tiempo quedan 0 ms exactos).
- **El cliente se va a mitad:** con 2 jugadores la ronda se cierra con el que queda a los 707-716 ms (limite
  2000); con 3, la partida sigue con los otros dos y sus 3 vidas.
- **La prueba detecta los fallos que busca** (cuatro cambios a proposito, probados y deshechos): un KO que
  quita 2 vidas, sin invencibilidad en el host, reaparicion a 1.7 s y reaparecer siempre en el mismo punto
  fallan cada uno con su mensaje.
- **Escenarios de antes, adaptados solo en lo que cambio el juego:** `knockback_sweep` da 99 vidas a la
  victima (el barrido da 9 KO por semilla) y, tras cada KO, espera a que reaparezca y deje de ser invencible
  antes del golpe siguiente; `sfx` espera a que el jugador reaparezca tras el golpe de prueba (que lo saca del
  nivel) antes de probar la tecla R; `match_menu/basic` (el cliente se sale por su menu con 2 jugadores)
  ya no espera que la partida del anfitrion siga en PLAYING, sino que la ronda se cierre con el anfitrion
  como ganador (es la regla nueva), y sigue comprobando lo demas: hueco libre, anfitrion hosteando, con
  su stickman y moviendose. Ningun umbral cambio.
- **Decisiones tomadas sin Erick**, por si quiere otras: la pausa de 0.7 s antes de cerrar la ronda; con la
  ronda ya decidida los KO ya no cuentan (el ganador puede caerse sin perder nada); el KO se acredita a quien
  dio el ultimo golpe confirmado a esa vida en los 5 s anteriores (se guarda y viaja en el evento; aun no se
  ensena); la tecla R (prueba) sigue dando una vida nueva sin gastar ninguna; un jugador que espera para
  reaparecer cuenta como vivo; `play.cmd --quick` (un jugador) vuelve al lobby cuando gasta sus 3 vidas.
- **Para 4g:** vidas `MatchState.get_stocks(id)`, `stocks_per_player`, `is_in_match`, `is_eliminated`,
  senales `stocks_changed(id, vidas)`, `rules_changed`, `player_ko(ko)`; reloj `get_time_left_ms()` (-1 sin
  limite); invencibilidad `is_invincible(id, hora)`.
- Tiempos: `ko_stocks` en local son 5708 ticks con 2 jugadores y unos 6600 con 3; cada caso de red, 65-75 s.

## Observaciones de 4e

- **Tabla de KO del golpe fuerte** (`knockback_sweep`, 3 semillas; víctima en el centro de la plataforma, cara
  a cara, sin tocar el mando; "recorre" = hasta volver a tocar la plataforma o salir de la zona):

  | % antes | KB | Lanzamiento (px/s) | Recorre (px) | Sube (px) | Resultado | Aturdimiento (ticks) |
  |---|---|---|---|---|---|---|
  | 0 | 61.7 | 222 | 43 | 9 | se levanta | 49 |
  | 20 | 82.7 | 298 | 82 | 17 | se levanta | 66 |
  | 40 | 103.7 | 373 | 132 | 28 | se levanta | 83 |
  | 60 | 124.7 | 449 | 193-194 | 40 | se levanta | 100 |
  | 80 | 145.7 | 524 | 263-265 | 55 | se levanta | 117 |
  | 90 | 156.2 | 562 | 302-305 | 63 | se levanta | 125 |
  | 100 | 166.6 | 600 | 344-347 | 72 | se levanta | 133 |
  | 110 | 177.2 | 638 | 387-390 | 82 | KO en 2 semillas (resbala y sale), se levanta en 1 | 142 |
  | 120 | 187.6 | 676 | 434-435 | 92 | KO (aterriza y sale) | 144 |
  | 130 | 198.1 | 713 | 484-485 | 102 | KO (aterriza y sale) | 144 |
  | 140 | 208.6 | 751 | 537 | 114 | KO (aterriza y sale) | 144 |
  | 150 | 219.1 | 789 | 591 | 125 | KO (toca el borde y sale) | 144 |
  | 160 | 229.6 | 827 | sale (1112) | 138 | KO directo | 144 |
  | 170 | 240.1 | 864 | sale (1181) | 150 | KO directo | 144 |
  | 180 | 250.6 | 902 | sale (1253-1258) | 164 | KO (roza una plataforma alta) | 144 |
  | 200 | 271.6 | 978 | sale (1257-1262) | 192 | KO directo | 144 |

- **Qué es KO en esa tabla:** la víctima no toca nada y el golpe, él solo, se lleva su cadera fuera de la zona
  de muerte; lo contrario es que acabe otra vez de pie. "Directo" si no volvió a tocar el nivel; si aterrizó y
  salió después, también cuenta. **Empieza a matar** (el % desde el que todos los casos probados matan): 110,
  120 y 110 en las tres semillas. Nunca mata al 100 % o menos y siempre desde el 120 %. Primer KO directo: 160 %.
- **La distancia crece con el %** en todo el barrido de 20 en 20 (43, 82, 132, 194, 265, 344, 434, 537, y de
  ahí a salir del nivel): es el vuelo, que es balístico. Lo que varía entre semillas es lo de después de
  aterrizar (ver "Pendiente de Erick").
- **Jab:** flinch al 0 % y al 5 % (KB 28.2 y 29.2): la cadera se mueve 8.2-8.5 px (máximo 20), el pecho se
  inclina 0.115-0.116 rad (máximo 0.15), no pierde el suelo, a los 60 ticks la cadera está a 0.0-0.1 px de su
  altura (máximo 5) y queda aturdida 12 ticks. Desde el 10 % (KB 30.1) lanza: sale con la velocidad del golpe
  (108 px/s) y se mueve 19.1 px; al 50 %, 33 px; al 100 %, 62; al 150 %, 87; al 195 %, 80 (y acaba a 94 px del
  sitio). Nunca mata desde el centro.
- **"Lanza por encima de KB 30" se comprueba distinto de como venía pedido.** Justo por encima de KB 30 el jab
  lanza a 108 px/s y desplaza 19 px: menos que los 20 px que se le permiten a un flinch. Lo que comprueba el
  escenario: que la víctima sale con la velocidad del golpe (medido: entre el 98.6 y el 101.3 %), que se mueve
  más que un flinch (19.1 frente a 8.5) y, desde KB 35, más de 20 px.
- **Aturdida, la entrada no hace nada** (víctima machacando correr, saltar y atacar; golpe fuerte al 60 %, jab
  al 0 % y jab al 100 %): 0 ticks con velocidad pedida, giro, salto o ataque mientras dura, y el control
  vuelve 1 tick después de acabar (101 de 100, 13 de 12, 39 de 38; margen ±2). El aturdimiento medido es
  exactamente el del golpe en los 81 casos. Sin entrada, vuelve a estar de pie 10-115 ticks después de
  aterrizar (máximo 360).
- **Un flinch no para a quien se mueve.** Jab al 0 % a una víctima que viene resbalando hacia el atacante a
  204-205 px/s: un tick después sigue a 201 px/s (conserva el 98 %; mínimo 60 %), aturdida 12 ticks, y se
  levanta en 42-43 ticks.
- **La prueba detecta los fallos que busca** (cambios a propósito, probados y deshechos): con los números del
  plan fallaba (KO al 60 %); si el aturdimiento no bloquea la entrada, falla en los tres casos de machacar
  ("la entrada tuvo efecto en 98 ticks de aturdimiento"); y si el flinch pasa por el camino del lanzamiento,
  falla en el caso en movimiento ("iba a -204 px/s y el flinch la deja a -40"). Ojo: de pie y quieta, el camino
  viejo también cumplía los límites del flinch (se movía 7 px); lo que cambia de verdad es que el nuevo no le
  quita la velocidad al golpeado y que empuja hacia donde miraba el atacante, y eso lo fijan además los tests.
- **Sanidad física en los 81 golpes:** pico de separación de articulaciones 1.55 px (límite 6), ningún estado
  no finito, ningún cuerpo dentro de la plataforma. El barrido no llega al tope de 2600 px/s (el golpe más
  fuerte, 978 px/s; haría falta KB 722). El cuerpo más rápido, 1567 px/s, es de un "salto al levantarse".
- **En red** (`knockback_net`, golpe fuerte a una víctima al 100 %; atacante en el host y víctima en el
  cliente, y al revés; 4 corridas de cada): la víctima sale a 600 px/s en el proceso que la simula, aturdida
  133 ticks de 133, recorre 518-545 px y se levanta en 42-51 ticks. En el otro proceso el títere recorre lo
  mismo (517-550 px) y se ve aturdido 1092-1101 ms (el aturdimiento son 1111). **Con los límites de siempre**
  (media ≤ 2 px, p95 ≤ 6 px): error medio 0.15-0.20 px, p95 0.20-0.35 px, máximo 1.2-4.4 px (el frame del
  lanzamiento), retraso 97-103 ms. No hizo falta ningún límite aparte para el lanzamiento.
- **Antes de afinar** (valores del plan: 7.2 y 0.9 s), la misma prueba: KO desde el 60 % (al 40 % recorría
  524 px y se quedaba; del 80 % en adelante salía directa por el lateral).
- **Por qué también el tope del aturdimiento.** Solo con el factor de lanzamiento (probé 3.9) el
  resultado no era monótono: al 100-105 % el aturdimiento se acababa justo al aterrizar y la víctima salía
  resbalando; al 110-125 % recuperaba el control en el aire, caía de pie, frenaba en 30 px y sobrevivía; desde
  el 130 %, KO. Con el tope en 1.2 s siempre aterriza aturdida y el resultado solo depende de lo lejos que cae.
- **Golpe de frente o por la espalda no es lo mismo.** Con la víctima de espaldas al atacante el ragdoll cae
  distinto (en una versión intermedia del afinado, un jab al 10 % la movía 39 px en vez de 22).
  Las tablas son cara a cara. La víctima mira al atacante en `knockback_sweep` y `knockback_net`; en
  `hit_pipeline` y `punch` no se toca hacia dónde mira.
- **Cambios en pruebas de antes, por el afinado:** `test_knockback` ya no lleva el 7.2 ni el 0.9 escritos
  (compara con `Knockback.LAUNCH_FACTOR` y `HITSTUN_MAX`, y fija sus valores en un test aparte); la tabla de 6
  filas de la fórmula no se tocó. `punch` (fase `wiring`) pone a la víctima al 100 % en vez de al 50 %: con el
  lanzamiento afinado un jab al 50 % mueve 33 px en 60 ticks y el mínimo de la prueba, que no se toca, son
  40; al 100 % mueve 52.7. `hit_pipeline` no cambió: el golpe fuerte al 25 % mueve 110-120 px (mínimo 40).
- **Para 4f:** un rival sale del nivel sin haber vuelto a tocarlo desde el 160 %; entre 110 y 150 % aterriza
  antes de salir. La zona de muerte la sigue mirando `Main` (pide reaparecer); `knockback_sweep` depende de
  eso para volver a tener víctima tras cada KO, así que cuando 4f cambie quién decide el KO habrá que
  adaptarlo (hoy: sale de la zona → reaparece al instante con 0 %).
- Tiempos: `knockback_sweep` son unos 11 000 ticks por semilla.

## Observaciones de 4d

- **Mismo % en todos los procesos, exacto** (`hit_pipeline`; el mismo guion en local, 1+1 con el atacante en
  el cliente, 1+1 con el atacante en el host, 2+1 y 1+2 con mala red): tras 5 jabs de un atacante guionizado
  la víctima está al 25.0 % en todos (el % viaja y se guarda en décimas enteras: 5 × 50 = 250), tras el golpe
  fuerte al 38.0 % y al final al 43.0 %. La lista de golpes confirmados es idéntica y en el mismo orden en
  todos los procesos (`1:1>0:HIT:50 2:1>0:HIT:100 ... 7:1>0:HIT:430`), igual que el registro, los nodos y el
  número de evento (23 con 2 jugadores, 26 con 3). El % cambió exactamente una vez por golpe confirmado.
- **Quién sale lanzado y cuánto** (medido en el proceso que simula a la víctima, 60 ticks tras cada golpe;
  mismos números en local y en red): los dos primeros jabs (0 → 5 % y 5 → 10 %, KB 28.2 y 29.2) son flinch y
  mueven la cadera 7.1 px (máximo 20); los jabs 3 a 5 (KB 30.1-32.1, 217-231 px/s) la mueven 59-72 px; el
  golpe fuerte al 25 % (633 px/s) la mueve 250-251 px (mínimo 40); el jab al 38 % (257 px/s), 83-85 px. Todos
  la dejan aturdida. La víctima estaba de pie al recibir cada golpe (7 de 7).
- **Peticiones falsas, una por motivo, todas descartadas sin cambiar nada** (las envía el proceso del
  atacante saltándose a `CombatAuthority`): atacante ajeno (`NOT_OWNER`; en local no se puede falsificar
  porque todos los jugadores son del mismo proceso, ahí lo cubre un test), a sí mismo (`SELF`), ataque 99
  (`UNKNOWN_ATTACK`), otra vida de la víctima (`VICTIM_LIFE`), otra vida del atacante (`ATTACKER_LIFE`), el
  último golpe repetido (`DUPLICATE_SEQ`), 3 bytes sueltos (`MALFORMED`), un "ataque siguiente" pegado a un jab
  de verdad (`COOLDOWN`; el jab de verdad sí cuenta), con los dos a 1000 px (`DISTANCE`) y, con la ronda ya
  cerrada, una petición por lo demás válida (`PHASE`). El host cuenta exactamente 1 por motivo (10 en red, 9
  en local), acepta 7 golpes, no ignora ninguna respuesta y no cierra ninguno por plazo. También con mala red.
  Los otros dos motivos (`VICTIM_GONE`, `INVINCIBLE`) y los bordes de cada uno están en `test_combat_authority`.
- **Plazo de 400 ms** (`hit_pipeline/mute`: el proceso de la víctima no responde nunca): el host cierra los 7
  golpes como `HIT` a los 400 ms justos (límite ±60; en local, 48 ticks), el % queda igual en todos, y la
  víctima sale lanzada al llegar esa confirmación: 410-412 ms después de la propuesta del atacante.
- **La prueba detecta los fallos que busca** (tres cambios a propósito, probados y deshechos): sin el plazo
  no se cierra ningún golpe y el % se queda en 0 ("se cerraron 0 golpes (se esperaban 7)"); sin aplicar el
  lanzamiento al confirmar, la víctima tiene el % y no se movió ("recibió 0 lanzamientos (se esperaban 6)");
  sin descartar los repetidos, los descartes del host no cuadran y el golpe repetido se cuela.
- **Golpe a alguien que reaparece** (mismo caso): con un golpe a medias, el host hace reaparecer a la víctima;
  el golpe se cierra como `VOID`, la vida nueva está al 0.0 % en todos, no sale lanzada (el proceso de la
  víctima aplicó 6 lanzamientos de 7 golpes) y el golpe siguiente, ya a la vida nueva, cuenta (5.0 %).
- **Latencia** (reloj de la máquina, entre procesos): de la propuesta del atacante al lanzamiento en el PC de
  la víctima pasan 8-13 ms en limpio (un tramo o ninguno) y **112-145 ms con `--net-sim=50,10,3` y dos
  clientes** (atacante en un cliente, víctima en el otro: dos tramos; límite 250). El host cierra cada golpe
  en 8-17 ms en limpio y en 100-142 ms con esa mala red.
- **Cómo lo ve el que pega:** la víctima es un títere que va con el retraso de interpolación. Desde que su PC
  detecta el golpe hasta que ve al rival pasar a "aturdido": 101-126 ms en limpio (los 100 ms del retraso
  mínimo más el intervalo de envío) y 284-325 ms con la mala red de arriba (dos tramos de ida, el retraso
  adaptativo y el tramo de vuelta). No hay nada que tape ese hueco todavía: el "flinch local" inmediato sobre
  el títere y las chispas son de la Fase 5.
- **El lanzamiento se aplica en el paso 3 y se remata en el 4.** La alternativa (aplicar solo al llegar la
  confirmación) hace imposible por construcción el "% sin lanzamiento", pero añade una ida y vuelta entera al
  golpe: con 50 ms de latencia y dos clientes serían unos 250 ms. Con lo implementado el caso raro (el dueño
  responde tarde) se arregla al llegar el `HIT_COMMIT`, y el caso normal va rápido. El precio: el % en
  pantalla sube una ida y vuelta después de que el rival salga volando.
- **`punch` cambió solo en su última fase** (era la del apaño): ahora anuncia `PLAYING`, pone a la víctima al
  50 % con `MatchState.host_set_percent` y comprueba lo mismo que antes y más: 1 propuesta, 1 golpe aceptado, 1
  aplicado, ningún descarte, ninguno a medias, víctima aturdida y 95.2 px en 60 ticks (mínimo 40, el mismo
  número que con el apaño), y además que la víctima acaba al 55.0 % y el atacante al 0.
- **Trampas vistas al escribirlo:**
  - En local la respuesta del paso 3 llega al host DENTRO de la llamada que la envía, y el `HIT_COMMIT` vuelve
    antes de que esa llamada termine: la lista de golpes pendientes del dueño cambia mientras se recorre. Se
    recorre una copia.
  - Un evento difundido desde dentro del reparto de otro llega a algunos nodos antes que el primero (lo mismo
    que en `RoundFlow`): por eso el dueño de la víctima no responde al recibir el evento `HIT`, sino en su
    tick de física.
  - El número de ataque vuelve a 1 en cada vida del atacante: lo que el host recuerda de un atacante solo vale
    para la vida en la que lo apuntó.
- **Para 4f y 4g** (lo que hay y cómo engancharlo):
  - El %: `MatchState.get_percent(id)` (o `get_percent_tenths`) y la señal `MatchState.percent_changed(id, %)`,
    en todos los procesos. Cada `SPAWN_PLAYER` lo deja en 0 solo; `MatchState.host_set_percent(id, %)` lo fija
    a mano. Las vidas pueden ir al lado, igual: un array en `MatchState`, un evento con el valor absoluto.
  - Invencibilidad: `CombatAuthority.host_set_invincible_until(id, hora_de_red)` en el host al reaparecer; los
    golpes que lleguen antes se descartan (`INVINCIBLE`). Falta avisar a los demás para dibujarlo (la marca
    `INVINCIBLE` del snapshot existe y está a 0) y el `invincible_until` del evento de aparición.
  - Quién dio el último golpe a quién (para acreditar el KO): señal `CombatAuthority.hit_committed(commit)`,
    con `attacker_id`, `victim_id`, `result` y el % absoluto; llega a todos, el host incluido.
  - `CombatAuthority.hit_confirmed(hit)` llega a todos con el golpe ya validado (para efectos) y
    `hit_applied(hit)` solo al proceso que lanzó a su víctima.
  - Un golpe a medias cuando la víctima cruza la zona de muerte se cierra como `VOID` solo con que el host
    cambie su vida (`host_spawn_player` o `host_despawn_player`).
- Tiempos: `hit_pipeline` en local son 3265 ticks (2461 el plan mudo); cada caso de red dura unos 32 s.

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
  - *Jugar en este PC*: lobby local. Cada dispositivo entra con su botón de unirse (Espacio en el teclado 1,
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
  El teclado 1 ataca con el clic izquierdo, hacia el ratón, y el teclado 2 con la C. En red (`host.cmd` + `join.cmd`) funciona
  igual desde 4d. El % de cada jugador sale en la línea "dano" de la ayuda de la partida.

## Controles

Cambiaron el 2026-10-08 (lo pedido en `docs/ESTILO.md`). La misma tabla se ve en el juego: menú > Opciones >
Controles, o Esc en plena partida > Opciones > Controles.

| Acción | KB1 (teclado + ratón) | KB2 | Mando (nombres de Xbox) |
|---|---|---|---|
| Lobby: unirse, y otra vez = listo | Espacio | Enter (también el del numérico) | A o Start |
| Lobby: cambiar de color | A / D | flechas izquierda / derecha | stick izquierdo o cruceta |
| Lobby: cambiar de nivel (anfitrión) | W / S | flechas arriba / abajo | stick izquierdo o cruceta |
| Lobby: salir; ya sin jugador, volver al menú | Esc | Retroceso | Back (salir también con B mantenido 0.5 s) |
| Lobby: empezar la partida (anfitrión) | F5 | F5 | Y |
| Menú: moverse y elegir | flechas, Enter o Espacio | lo mismo | cruceta (el stick, sin comprobar), A |
| Partida: abrir el menú | Esc | Esc | Start |
| Mover | A / D (W / S arriba y abajo) | flechas | stick izquierdo o cruceta |
| Apuntar | ratón | última dirección de movimiento | stick derecho; suelto, la última de movimiento |
| Saltar | W o Espacio | flecha arriba o Ctrl (cualquiera de los dos) | A |
| Bajar de una plataforma | S + Espacio | flecha abajo + Ctrl | abajo + A |
| Atacar hacia donde se apunta: toque = jab; mantener 0.30 s y soltar = golpe fuerte | clic izquierdo | C | X |
| Bloquear (escudo) | clic derecho | V | B |
| Lanzar | F | B | RB |
| Habilidad | Q | N | Y |

Zona muerta de los sticks: 0.25 (circular; de ahí al tope la salida va de 0 a 1). El ataque sale al soltar el
botón, hacia donde se apunta en ese momento. Lanzar y habilidad llegan al `PlayerInput`, pero el stickman
todavía no hace nada con ellos (Fases 6 y 7).
**El ratón es solo del teclado 1.** Apunta desde el centro del torso del jugador hacia el cursor (en el mundo:
da igual dónde esté la cámara o cuánto zoom tenga). Hasta que el ratón se mueve por primera vez, el teclado 1
apunta como el 2: hacia la última dirección de movimiento. Con el menú de la partida abierto, los clics son del
menú; al cerrarlo, un botón que siga pulsado no cuenta hasta soltarlo.
Teclas de prueba (no son del juego, valen con cualquier dispositivo): K golpe de prueba y R reaparecer (las dos
sobre el jugador de índice local 0), F3 datos de red y, solo en el anfitrión, F6 cerrar la ronda y F7 cerrar la
partida. Las teclas y los botones del ratón están en `src/input/keyboard_input_provider.gd`, el apuntado con
ratón en `src/input/input_router.gd`, los botones del mando en `src/input/gamepad_input_provider.gd`, los del
lobby en `src/input/device_join.gd`, las de prueba en `src/input/debug_input.gd` y la tabla que se ve en el
juego en `src/ui/controls_screen.gd`. El menú usa el foco de Godot (acciones `ui_*` de serie).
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
  sin enviar estado (hoy se queda quieto hasta que el host lo quita a los 4 s). (Hecho despues: ver "Pulido: musica, icono y aviso de conexion".)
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

- **Hay daño pero no vidas ni KO** (4d): el % sube y lanza cada vez más lejos, pero quien se sale del nivel
  reaparece con 0 % y nadie gana. Llega con 4f y 4g.
- **El golpeado vuela tieso, cae de pie y a veces "salta" al levantarse** (4e): el ragdoll conserva la pose
  en el aire y, si el aturdimiento se acaba mientras resbala, la fuerza que lo pone de pie lo levanta de
  golpe. No rompe nada (separación de articulaciones 1.55 px), pero se ve raro y hace caprichoso lo que pasa
  tras aterrizar cerca del borde. Es de la recuperación de la Fase 1; ver "Pendiente de Erick".
- **El que pega ve reaccionar al rival con retraso en red** (0.1 s en la misma máquina, unos 0.3 s con 50 ms de
  latencia): es el retraso con el que se dibujan los demás jugadores. Los efectos inmediatos son de la Fase 5.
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

- **7a–7d — habilidades** (2026-10-08; copia `abilities`, commits `7db44a8`…`deff375`, rehechos sobre `faff515` y
  traídos por fast-forward: el gate verde `gut 1048/1048 | M1 126/126 | M2 61/61` se corrió sobre ese mismo árbol en la
  copia, con `_quiet.lock`). Embestida, blink, pisotón y onda de choque (la azul sustituye a la burbuja del plan),
  HUD de tiempo de recarga, `Protocol.VERSION` 12, mensajes 90–91, `AttackData` 20–22; escenarios `ability_*` en M1
  y M2. Detalle en la sección "Fase 7" más abajo y en `docs/TUNING.md`.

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
- **Fase 10 (parte) — aspecto: brillo, fondo, partículas y cuenta atrás** (`src/fx/fx_rig.gd`, `fx_particles.gd`,
  `backdrop.gd`, `backdrop_design.gd`, `src/ui/countdown_overlay.gd`, `src/ui/ui_theme.gd`, `src/debug/shot_image.gd`;
  escenario `fx_showcase`). Sigue `docs/ESTILO.md`: fondo azul marino con viñeta (un tinte distinto por nivel),
  stickman fino de color plano con halo suave, plataformas sobrias, textos grandes en Impact
  (`UiTheme.get_title_font()`, fuente del sistema, sin descargas).
  - Partículas en juego normal: polvo (4) al saltar desde el suelo y al aterrizar, humo blanco (4) en el puño al
    atacar, un anillo (8) al reaparecer. Nada al correr, girar o en saltos aéreos. Tope 160 vivas; en un minuto con
    4 jugadores hubo 24 a la vez como mucho. **Chispas de golpe y estallido de KO no son automáticos:** el combate
    tiene que llamar a `FxRig.spawn_burst(&"hit_light" | &"hit_heavy" | &"ko", posicion, color)` (queda para 5b).
  - Brillo: ajuste `Settings.GLOW` ("Brillo (glow)" en Opciones) y `--no-glow`. La interfaz también brilla (capas
    de lienzo hasta la 2).
  - Rendimiento en ventana (RTX 4050 del portátil, 4 jugadores, ráfagas artificiales): media 1.6 ms por frame,
    p95 2.9 ms, máximo 6.9 ms. El objetivo del plan era p95 < 8.3 ms.
  - Las capturas del harness ya no salen a bandas en escenas oscuras (`ShotImage.to_srgb8`).
  - **A juicio de Erick:** el humo del ataque es muy pequeño (quizá no se note); los textos grandes son blancos y
    brillantes, no gris apagado como el rótulo de fondo de su referencia; nadie lo ha visto en movimiento.
    Capturas en `.out\shots\estilo\`.
- **Gate en paralelo** (`tools\gate.ps1 [-Jobs n] [-SkipM2] [-Only texto]`). Las corridas M1 van de 4 en 4 (las
  semillas de un mismo escenario, en orden; `engine_probe` y `perf4` solos). M1 baja de ~147 s a ~50 s con 55
  corridas; M2 sigue caso a caso en tiempo real y ya es la mayor parte del gate (~9 min de ~11 con 28 casos).
  `-SkipM2` y `-Only` acaban con una línea distinta ("Gate (sin M2): …", "Gate (parcial: …): …") que NO vale para un
  commit. Tiempos de cada paso en `.out\gate_times.txt`. `-Jobs 1` es el gate de siempre.
  - Escenarios M1 sensibles al reloj de pared, con su margen medido bajo carga: `perf4` (media 1.19 de 1.5 ms por
    tick: el más justo), `sfx` (render 175 de 500 ms), `respawn` (1.17 de 2.0), `levels_all` y `match_flow` (carga).
  - `lobby_flow` dejaba de ver el estado "nadie listo" si el cliente daba un tirón (duraba ~0.1 s): fallaba 2 de
    cada 4 gates con la máquina cargada. Ahora lo anota en el instante en que cambia el registro.
- **Menús con tema compartido** (`src/ui/ui_theme.gd`, `ui_button_box.gd`, `ui_hover_focus.gd`,
  `menu_backdrop.gd`, `menu_blur.gd`; escenario `ui_style`). Un único `Theme` hecho por código
  (`UiTheme.attach(capa)`, porque un `CanvasLayer` no propaga temas): botones rectangulares blancos con brillo y
  texto oscuro en Impact, el enfocado más blanco, más grande y con flecha; filas oscuras para ajustes; viñeta
  detrás del menú principal y del lobby; el juego oscurecido y desenfocado detrás del menú de partida.
  Ayudas para otras pantallas: `UiTheme.make_title / make_heading / make_hint / make_backdrop_text`, variaciones
  `TYPE_ROW`, `TYPE_VALUE`, `TYPE_KEY`, `TYPE_BACKDROP_TEXT`, `TYPE_DEBUG`.
  - **La etiqueta por defecto bajo `UI` mide ahora 34 px en Impact** (antes 16 px): una pantalla nueva que no fije
    tamaños se verá más grande. Un fondo opaco propio tapa la viñeta o el desenfoque.
  - Contraste mínimo medido 5.1:1; desenfoque + brillo con 4 jugadores: p95 3.1 ms por frame.
  - Distinto de la referencia de Erick (a su juicio): solo el botón enfocado es blanco puro; texto en mayúsculas y
    minúsculas; la fila "Unirse por IP" queda descentrada; el lobby sigue siendo de paneles.
    Capturas en `.out\shots\menus\`.
- **5b — lo que se ve y se oye al golpear** (`src/fx/hit_feel.gd`, pausa y destello en `stickman_view.gd`;
  escenario `hit_feel` con dos casos de red). `HitFeel` escucha a `CombatAuthority`:
  - el atacante local ve chispa y oye el contacto en el mismo tick de la propuesta (también con `50,10,3`), sin
    repetirse al llegar la confirmación;
  - golpes < 8 %: `hit_light` + sonido suave; desde 8 %: `hit_heavy`, pausa visual de 60–120 ms en la vista de
    atacante y víctima (85 ms el golpe fuerte), destello blanco de 50 ms y sacudida de ~3.4 px. La física no se
    detiene: durante la pausa el cuerpo recorre 27–47 px y la vista lo alcanza en 5 frames;
  - silbido del puño a −12 dB en cada ataque propio. El golpe de prueba (K) ya no suena ni suelta chispas.
  - Lo que cuelgue de un stickman (corona, escudo) sigue la pose física, no la vista congelada: usar
    `StickmanView.get_drawn_pose()` si debe quedarse pegado durante la pausa.
  - **A juicio de Erick:** el atacante se congela con el brazo a medio extender (el golpe cuenta antes de que
    llegue el puño); el silbido suena hasta ~3 veces por segundo aporreando; el humo del ataque parece salir de la
    mano que cuelga (sin investigar).
- **Tres arreglos (2026-10-08)** (escenarios `attack_smoke` con caso de red, `oneway_probe`, `oneway_stack`):
  - **Humo del ataque en el puño que golpea.** Antes salía 6 ticks después de disparar, con el brazo a medio
    camino. Ahora sale cuando el brazo llega al 70 % de su extensión (5 partículas blancas, siempre 1 por ataque,
    0 si el ataque se corta). Los títeres también lo sueltan (flanco de `ATTACKING` + 10 ticks; ese retraso supone
    los tiempos del puño: con ataques de armas puede hacer falta otro).
  - **Pantalla "Controles" con el tema común**, construida desde las teclas reales de `src/input/`
    (`test_controls_screen` la compara con un mando y un teclado simulados). Mientras está abierta oculta las filas
    de Opciones.
  - **Plataformas atravesables decididas una a una.** Ya no se tocan las máscaras: cada uno de los 11 cuerpos tiene
    una excepción de colisión con cada plataforma que no le es sólida, cambiada solo cuando cambia su estado
    (`oneway_probe` comprueba que Rapier respeta las excepciones). Se puede bajar de una plataforma a otra debajo
    y subir a través de ellas. **Regla nueva de `validate()`:** 132 px libres entre la base de la de arriba y el
    techo de la de abajo (180 px entre techos con 48 px de grosor), en vez de 410 px.
    - El encargo pedía "todo el cuerpo por debajo en 60 ticks" y "de pie en 120": imposible por caída libre (66
      ticks para 150 px). El escenario comprueba contra la caída libre más un margen. El error era del encargo.
  - **`perf4` es sensible a la carga de la máquina:** 1.14 ms por tick con 6 procesos de Godot a la vez, 1.26–1.44
    con 8, 1.68–1.87 con 12–16 (límite 1.5). En reposo queda en ~1.1. Si falla en un gate con otros subagentes
    trabajando, repetirlo con la máquina tranquila antes de sospechar del juego. Pendiente proponer a Erick una
    medida que no dependa de la carga.
- **Reglas de partida (4f y 4g; copia `integ`, 2026-10-08):** zonas de muerte, vidas, reaparición con
  invencibilidad, fin de partida, HUD pequeño abajo (paneles de 212×70 con color, nombre, vidas y %), nombres de
  jugador, pantalla de resultados y corona del ganador de la partida anterior. `Protocol.VERSION` = 10. Al traerlo a
  `main` hubo que juntarlo con el mando (ajuste `pad_deadzone` y sección `[pad_rest]`) en `src/core/settings.gd` y
  con las listas de `tools/gate.ps1` y `tools/run_net_pair.ps1`. Detalle en "Observaciones de 4f" y "de 4g".
- **Estilo y sensación pedidos por Erick el 2026-10-07:** ver `docs/ESTILO.md` (manda sobre el plan en esos puntos).
- **Aviso sobre las copias de trabajo:** borrar una con `git worktree remove` sigue el enlace `.tools` y borra el
  formateador de la copia principal (pasó el 2026-10-07; se restauró de `%TEMP%\stick-brawl-setup\gdfmt\`, mismo
  SHA-256). Orden correcto: `cmd /c rmdir <copia>\.tools`, comprobar, borrar la carpeta, `git worktree prune`.

## Controles nuevos, ratón y golpes apuntados (copia `controls`, 2026-10-08; pendiente de integrar)

Hecho en una copia de trabajo aparte, como las de "Trabajo en paralelo integrado". **La versión de protocolo no
cambia con esta parte** (apuntar no viaja: los demás ven el brazo en la pose de siempre).

- **Qué hay:** los controles por defecto de `docs/ESTILO.md` (tabla de "Controles", arriba), el ratón como
  apuntado del teclado 1, los puñetazos hacia donde se apunta y la pantalla "Controles" (Opciones > Controles,
  en el menú principal y en el de la partida; solo se lee). La ayuda de la partida dice las teclas nuevas.
- **Lo que cambió de teclas respecto a 3a-3d:** KB1 atacaba con F, bloqueaba con G, habilidad H y lanzar T:
  ahora clic izquierdo, clic derecho, Q y F. KB2 usaba el numérico (1, 2, 3, 0): ahora C, V, N y B, que existen
  en cualquier portátil. **Unirse en el lobby con KB1 es solo Espacio** (F ya no: es "lanzar") y con KB2 solo
  Enter (el numérico 1 ya no). El salto de KB2 sigue siendo flecha arriba o Ctrl: hace falta una segunda tecla
  porque flecha abajo + flecha arriba se anulan y "bajar de una plataforma" es abajo + saltar. Ctrl vale el
  izquierdo y el derecho (el teclado no los distingue al consultar su estado).
- **Cómo apunta el ratón** (`InputRouter`): guarda dónde está el cursor en la pantalla (lo dicen los eventos de
  ratón) y, en cada tick, lo pasa al mundo con la transformación del lienzo de ese instante; el apuntado es la
  dirección desde el centro del torso del jugador de KB1 hasta ahí. Dónde está el jugador se lo pregunta a quien
  lo sabe: `InputRouter.aim_origin_source`, una función `(player_id) -> Vector2` que pone `Main`
  (`Stickman.get_aim_origin()`), así `src/input/` no depende de los nodos del juego. A menos de 4 px del centro
  el apuntado no cambia.
- **Golpes apuntados** (`Stickman`, `AttackController`, `Hitbox`): el hitbox es la misma cápsula de antes, pero
  orientada hacia donde se apunta (ángulo libre, sin escalones) desde el centro del torso. La dirección sigue al
  apuntado mientras se mantiene el botón y **se queda fija al soltarlo** (cuando sale el ataque). El stickman
  mira al lado horizontal del apuntado mientras carga y golpea; apuntando recto hacia arriba o hacia abajo,
  sigue mirando a donde miraba. **El rival sale lanzado como antes**: con el ángulo del ataque (30° el jab, 40°
  el golpe fuerte) hacia el lado horizontal del apuntado. Un jab hacia arriba no lanza hacia arriba: los
  números de KO de 4e siguen valiendo y `HitProposal.facing` es ese lado. El alcance y todas las comprobaciones
  del anfitrión no cambian.
- **El brazo, al apuntar, ya no lo llevan los músculos.** Un brazo que cuelga y sube hasta la pose de golpe
  dibuja un arco: medido, el puño se movía a 33-64° de donde se apuntaba en 5 de las 8 direcciones. Ahora el
  golpe es recto: el puño se recoge delante del hombro, sobre la línea del golpe, y de ahí se estira. Lo hace
  `Stickman._drive_striking_arm`: gira hombro y codo a velocidad fija (18° por tick) fijando la velocidad de los
  dos huesos, con sus músculos sueltos mientras tanto. No depende de lo blandos que sean los brazos (lo que
  está cambiando la copia de "sensación") y dura lo mismo apunte a donde apunte. Se recoge mientras se mantiene
  el botón; si al soltar aún no está recogido, sigue durante el arranque y se estira como muy tarde cuando se
  enciende el hitbox.
- **Sin dirección de apuntado todo es como en 4c** (poses, músculos del brazo, hitbox horizontal que gira con
  el personaje). Solo pasa con las entradas de los guiones de prueba y con un dispositivo que aún no se ha
  movido nunca: por eso `punch`, `hit_pipeline`, `knockback_sweep` y `knockback_net` no cambian ni un número.
  En una partida de verdad todos los dispositivos apuntan en cuanto se mueven, así que lo que se juega es el
  camino nuevo; lo cubre `aim_punch`.

### Lo medido (`aim_punch`, 3 semillas, 3700 ticks cada una)

Tres jugadores de este PC (KB1, KB2 y un mando) en el nivel de prueba; ataca el de KB1 con ratón simulado. El
rival es un títere (solo pose y hurtbox) con la cadera a 60.0 px de la del atacante en la dirección que toca,
recolocado antes de cada clic; el atacante está de pie y simulado de verdad, y el títere, que no tiene cuerpos,
puede quedar encima o debajo (dentro del suelo) sin que nada lo empuje. El cursor va al pecho del títere.
Ángulos: 0 = derecha, 90 = arriba.

| Dirección | Propuestas apuntando / al lado contrario | Puño, clic de 7-8 ticks | Puño, toque de menos de un tick | Puño con el hitbox activo |
|---|---|---|---|---|
| 0° | 1 / 0 | 4.0-4.1° | 3.7-3.9° | 40.8-41.2 px de 42.7-42.9 |
| 45° | 1 / 0 | 9.6-10.1° | **18.4-31.5°** (no se recoge a tiempo) | 48.4-48.6 de 49.2-49.3 |
| 90° | 1 / 0 | 8.2-8.9° | **45.0-47.0°** (no se recoge a tiempo) | 51.6-51.8 de 51.8 |
| 135° | 1 / 0 | 10.8-10.9° | 7.8-9.2° | 48.4-48.6 de 49.0-49.1 |
| 180° | 1 / 0 | 4.3-4.4° | 4.4-4.6° | 40.5-40.8 de 42.3-42.5 |
| 225° | 1 / 0 | 3.7-4.0° | 3.1-3.2° | 31.9-32.1 de 33.0-33.1 |
| 270° | 1 / 0 | 9.5-9.7° | 8.0° | 28.1 de 28.1 |
| 315° | 1 / 0 | 4.1-5.3° | 1.7° | 32.6-32.8 de 33.6-33.8 |

- **"Puño"** = ángulo entre donde se apunta y el desplazamiento del puño desde el tick en que el brazo empieza
  a estirarse hasta donde más lejos llega (16-21 px de recorrido). Límite: 25°. Con un clic normal (7-8 ticks,
  unos 60 ms; un clic de persona dura 60-120 ms) se cumple en las 8 direcciones con el doble de margen.
- **Con el toque más corto posible** (baja y sube en el mismo tick) el brazo parte de colgar y tiene 8 ticks
  de arranque para recogerse. Hacia arriba (y a 45° cuando no hay que girarse) no le da tiempo: el antebrazo
  tendría que girar unos 200° y el tope de velocidad de un cuerpo son 19° por tick. Ahí el puño sube desde la
  cadera en arco: su recorrido entero (77 px) queda a 2.6-5.9° de donde se apunta a 90°, y a 31-35° a 45°. **El
  golpe se registra igual** (1 propuesta en las 8 direcciones: el hitbox no depende del brazo). El escenario
  exige los 25° con el toque corto solo donde el brazo llegó a recogerse antes de encenderse el hitbox, y anota
  el resto.
- **Hitbox:** su dirección coincide con la del apuntado (0.00° de error) y detecta exactamente los 6 ticks del
  jab. La propuesta lleva el lado horizontal del apuntado (a 90° y 270°, el lado al que miraba).
- **Cámara:** con la cámara de grupo encendida (zoom 1.1, centro en (-223, -207)), el apuntado va al punto
  del mundo que hay bajo el cursor con 0.00° de error en las 8 direcciones (límite 3°), y un clic sobre el títere
  a 0° y a 135° da 1 propuesta cada uno.
- **Los que no usan el ratón:** en toda la prueba (más de 30 clics y cientos de movimientos del ratón), los
  jugadores de KB2 y del mando atacan 0 ticks, tienen 0 ticks algún botón pulsado y su apuntado (izquierda el
  de KB2, arriba el del mando) cambia 0 veces.
- **Botones** (por el router de verdad): clic izquierdo = atacar, clic derecho = bloquear, F = lanzar, Q =
  habilidad. Mantenido 6 ticks: "recién pulsado" 1 tick, pulsado 6. Un clic que baja y sube entre dos ticks:
  "recién pulsado" 1 tick, pulsado 1.
- **Menú de la partida:** con el menú abierto, un clic y los dos botones mantenidos: 0 ataques y 0 ticks con
  botones en el juego; cerrado con los dos aún pulsados, 0 durante 40 ticks; al soltarlos, 0; el clic
  siguiente, 1 ataque.
- **El atacante sigue de pie** tras 26 puñetazos en todas direcciones: 0 ticks sin suelo, cadera a 1.0 px de su
  altura (límite 5), pecho a 0.003 rad (límite 0.15), pico de separación de articulaciones 0.2 px (límite 6).
- **Eventos de ratón sintéticos, con ventana y sin ella:** `Input.parse_input_event` con
  `InputEventMouseMotion` / `InputEventMouseButton` llega a `_input` de los nodos y cambia
  `Input.is_mouse_button_pressed` igual sin ventana que con ella. La posición hay que darla en coordenadas de
  VENTANA: Godot la convierte a las del viewport antes de repartirla (sin ventana el viewport es de 1920x1920;
  con ventana, 1920x1080 estirado a 1280x720), así que `DebugInput` multiplica por
  `Viewport.get_final_transform()` y el nodo recibe lo que se pidió (comprobado con un test). Sin ventana no
  hay cursor de verdad y `Viewport.get_mouse_position()` no sirve: el router se guía solo por los eventos. Con
  ventana, el ratón de verdad también manda eventos si pasa por encima de la ventana de la prueba.

### Decisiones tomadas sin ti, por si quieres otras

- **KB2 y el mando sin stick derecho apuntan a la última dirección de movimiento, también en vertical**, tal
  como pide `docs/ESTILO.md`. Como en KB2 saltar es la flecha arriba, tras un salto en parado el apuntado se
  queda hacia arriba y el siguiente jab va hacia arriba hasta que se pulse izquierda o derecha. Hay que verlo
  jugando: la alternativa es que en vertical solo cuente mientras se mantiene la flecha.
- **La dirección del golpe se fija al soltar el botón** (antes el golpe giraba con el personaje). Mover el
  ratón a mitad del golpe no lo desvía.
- **Apuntar hacia arriba no cambia hacia dónde sale lanzado el rival** (ver arriba). Si se prefiere que un
  golpe hacia arriba lance hacia arriba, es una línea en el anfitrión, pero cambia la tabla de KO.
- **Golpe hacia abajo desde el suelo:** el hitbox baja 60 px desde el pecho y se queda a unos 17 px del
  suelo. A un rival tumbado sigue sin llegarle (ya estaba en "Problemas conocidos"); sí a uno que esté debajo
  cuando se golpea en el aire.
- **"Controles" está dentro de Opciones**, no como entrada aparte del menú: así vale para el menú principal y
  para el de la partida con una sola pantalla.
- **La ayuda de la partida** tiene las mismas dos líneas de alto que antes (con tres pisaba los datos de red):
  las teclas del teclado 2 no caben ahí, están en "Controles".

### Fallos encontrados por el camino

- **En Opciones, el ratón no podía pulsar "Volver":** la fila aceptaba el clic como si fuera a cambiar un
  valor y el botón no llegaba a pulsarse. Arreglado para "Volver" y para la fila nueva "Controles".
- **Una constante `Array[PackedStringArray]` con literales cuelga Godot 4.7.2** al recorrerla (sin mensaje,
  código -1073741819). La tabla de controles es una `PackedStringArray` plana.

### Lo que queda fuera o sin probar

- Nadie ha jugado con el ratón de verdad: todo son eventos sintéticos. Lo primero que hay que mirar: si el
  golpe "va a donde apunto", si un clic normal se nota lento (el jab sigue saliendo al soltar) y si molesta lo
  de KB2 tras saltar.
- El apuntado con el cursor fuera de la ventana, y a pantalla completa en otra resolución, sin probar (la
  conversión usa las transformaciones de Godot, que es lo que debería hacerlo bien).
- El puño del golpe apuntado no tiene retroceso sobre el cuerpo (el brazo se mueve "gratis"). Si la copia de
  "sensación" quiere que el atacante se deforme al golpear, va por otro lado.
- La sección "Pendiente de Erick" del principio de este archivo sigue diciendo F y numérico 1: es anterior.

## Escudo (bloquear) con parada de golpes (copia `controls`, 2026-10-08; pendiente de integrar)

Sustituye al "parry de toque" del plan 5.4, como pide `docs/ESTILO.md`. **Cambia el formato del snapshot** (el
byte 7, que estaba reservado, lleva la dirección del escudo): al integrarlo hay que subir `Protocol.VERSION`
(sigue en 7 en esta copia). No hay peticiones ni eventos nuevos: el resultado `PARRIED` ya estaba en el formato.

- **Cómo se usa:** mantener bloquear (clic derecho en el teclado 1, V en el 2, B en el mando) levanta un escudo
  hacia donde se apunta. Se ve desde el primer tick y protege 2 ticks después. Dura mientras se mantenga el
  botón, **como mucho 1.0 s**; se baja al soltar, al agotarse o si aturden a su dueño, y entonces **no se puede
  volver a levantar hasta 1.0 s después**. Con el escudo arriba uno se puede mover y saltar, pero no atacar; y
  no se levanta mientras se ataca (ni con el botón de atacar mantenido) ni aturdido.
- **Qué hace:** un golpe cuyo atacante está dentro del arco que cubre el escudo (100° a cada lado de hacia donde
  mira: todo lo de delante y un poco de los lados) queda **bloqueado**: 0 % de daño, ni empujón ni
  aturdimiento, y el escudo sigue arriba. **El castigo es para el atacante: 0.5 s sin poder empezar otro
  ataque** (plan 5.4). Un golpe por la espalda del escudo entra normal.
- **Quién decide:** el PC del que se defiende, con lo que ve cuando le llega el golpe (plan 5.6), en el paso 3
  del golpe de 4d: responde `PARRIED` en vez de `HIT`. El anfitrión lo confirma a todos (`HIT_COMMIT` con
  `PARRIED` y el % que ya tenía). El castigo se aplica en dos sitios: el PC del atacante se lo pone a su
  stickman al llegarle esa confirmación, y el anfitrión, por si ese PC no lo hace, descarta los golpes de ese
  atacante que le lleguen en los 500 ms siguientes (motivo nuevo, `PARRY_LOCKOUT`).
- **Cómo lo ven los demás:** el snapshot marca `BLOCKING` mientras el escudo se ve y lleva su dirección en un
  byte (256 pasos, 1.4° cada uno). El títere lo dibuja con el mismo `ShieldView` que el stickman de verdad. El
  tiempo que le queda no viaja: el títere lo estima contando lo que lleva viéndolo.
- **El dibujo** (`src/stickman/shield_view.gd`, un nodo aparte, no dentro de `stickman_view.gd`): un arco blanco
  de 46 px de radio delante del jugador, con el borde y un relleno translúcido de su color. Al agotarse se
  estrecha (de 64° a 30° a cada lado), se afina y se apaga; al levantarse da un saltito. Captura:
  `.out\shots\scene_shield_s1_visual.png` (el amarillo pega, el rojo bloquea).
- **Piezas:** `ShieldData` (`src/combat/shield_data.gd`) y `data/shield.tres` (los números; `ContentDB.get_shield()`),
  `ShieldController` (`src/stickman/shield_controller.gd`: la máquina de estados, lógica pura), `ShieldView`,
  y lo que cambia en `Stickman` (solo estado de escudo y de ataque), `StickmanPuppet`, `RagdollCodec`,
  `SnapshotBuffer`, `PuppetDriver`, `CombatAuthority` y `AttackController` (el castigo). La ayuda de la partida
  dice "escudo" o "escudo en 0.6 s" (lo que falta de cooldown).
- **Para efectos y sonido** (no se llama a nada: lo cablea otra copia): `Stickman.shield_raised`,
  `Stickman.shield_dropped`, `Stickman.hit_parried(desde_dónde)` (solo en el PC del que se defiende),
  `CombatAuthority.hit_parried(golpe)` (ídem) y `CombatAuthority.hit_committed` con resultado `PARRIED` (en
  todos los PCs). Para los proyectiles de la Fase 6: `Stickman.is_shield_blocking(punto_del_mundo)`.

### Lo medido (`shield`: local con 2 semillas, y en red con el atacante en el host, en el cliente y con mala red)

El mismo guion en todos: 7 golpes. Tres contra el escudo (jab, jab y golpe fuerte), uno con el escudo recién
bajado, dos por la espalda del escudo (jab y golpe fuerte) y un último jab contra un escudo que se levanta
cuando el golpe ya va de camino.

| Qué | Local | Red (2 corridas de cada papel, o más) | Mala red (`50,10,3`) | Límite |
|---|---|---|---|---|
| Registro de golpes | `PARRIED:0` x3, `HIT:5.0`, `HIT:10.0`, `HIT:23.0`, `PARRIED:23.0` | igual, e idéntico en los dos procesos | igual, e idéntico | exacto |
| % del que se defiende tras los 3 bloqueos | 0.0 | 0.0 | 0.0 | exacto |
| Lo que lo mueve un golpe bloqueado (60 ticks) | 0.6 px | 0.0-0.6 px | 0.5 px | 15 px |
| Ticks aturdido por un golpe bloqueado | 0 | 0 | 0 | 0 |
| Escudo mantenido: se baja solo a los | 120 ticks | 120 | 120 | 120 ± 2 |
| Tras soltarlo, vuelve a levantarse a los | 120 ticks | 120-121 | 120-121 | 120 ± 2 |
| Siguiente ataque del atacante tras enterarse del bloqueo | 60 ticks | 60-61 | 60 | 60 ± 2 |
| Petición falsa durante el castigo | descartada (`PARRY_LOCKOUT:1`) | igual | igual | 1 exacta |
| Golpe tras bajarse el escudo: llega a los | 5 ticks: `HIT` | 6-7 ticks: `HIT` | 12-13 ticks: `HIT` | `HIT` |
| El títere enseña el escudo tras el cambio de su dueño | (no hay títeres) | 96-121 ms (retraso 100) | 93-126 ms (retraso 101-110) | retraso + 50 ms |
| Dirección del escudo en el títere | | 0.00° de error | 0.00° | 3° |

- **Por la espalda:** con el escudo arriba mirando al otro lado, el jab suma 5.0 % exactos (y, al ser un
  flinch, aturde 12 ticks: el escudo se baja) y el golpe fuerte 13.0 % (lo lanza). El escenario comprueba que el
  escudo estaba de verdad levantado en el momento del golpe.
- **Lo que no se puede:** con el escudo arriba, pulsar atacar no empieza ningún ataque; en mitad de un jab,
  pulsar bloquear no levanta el escudo (y no gasta cooldown: justo después sí se levanta); lanzado y aturdido,
  19 pulsaciones de bloquear no lo levantan. Pulsar durante el cooldown no hace nada, y seguir manteniendo el
  botón cuando el cooldown acaba, tampoco: hay que volver a pulsar.
- **Lo que ve el atacante con latencia** (lo que pedía medir el gate): de los 4 golpes bloqueados, en red el
  atacante "vio entrar" 1 (el último: su rival aún no tenía el escudo en su pantalla, porque lo ve con 100 ms
  de retraso o más, y en la del rival ya estaba arriba). Y al revés: de los 3 golpes que entraron, 1 lo vio dar
  en un escudo que en la pantalla del rival ya se había bajado. En local, 0 y 0. Es lo esperado: la defensa se
  decide donde se defiende. Lo que se nota jugando con latencia: "le di y no cuenta" cuando el otro levanta el
  escudo en el último momento. No hay nada que lo tape todavía (un aviso visual de "bloqueado" es de los
  efectos).
- **Con mala red el registro salió igual que en limpio** en las 4 corridas, pero el escenario no lo exige ahí:
  exige que cada resultado sea el que vio el proceso del que se defiende (escudo arriba y atacante delante =
  bloqueado) y que todos los procesos acaben con el mismo registro y el mismo %.
- Tiempos: `shield` en local son 2100 ticks; cada caso de red, unos 20 s.

### Decisiones tomadas sin ti, por si quieres otras (los números están en `data/shield.tres`)

- **1.0 s de escudo y 1.0 s de cooldown**, 2 ticks para levantarlo, 100° de cobertura a cada lado, 0.5 s de
  castigo: son los valores pedidos, para probar. Lo primero que miraría jugando: si 1 s de cooldown se hace
  largo y si 200° de arco es demasiado generoso.
- **Hay que volver a pulsar para levantarlo otra vez:** mantener el botón no lo levanta solo cuando acaba el
  cooldown (si no, bastaría dejarlo pulsado para tener escudo la mitad del tiempo), y una pulsación hecha
  durante el cooldown no se guarda.
- **El segundo de escudo cuenta desde que se pulsa**, no desde que protege (los 2 ticks de levantarlo van
  dentro).
- **El cooldown empieza también si te lo quitan aturdiéndote** (un golpe por la espalda).
- **El escudo no gasta al bloquear:** aguanta todos los golpes que lleguen mientras está arriba.
- **El castigo no corta el ataque en curso** del atacante (termina su animación); lo que no puede es empezar
  otro durante 0.5 s desde que su PC se entera. Con latencia, eso es un poco después del golpe.
- **Con el escudo arriba el brazo no hace nada especial** (no hay pose de guardia): se ve el arco y ya.
- **El escudo sigue al apuntado en vivo** (con el ratón se puede girar mientras está levantado).
- **Varios golpes en el mismo tick:** si uno entra por la espalda y aturde, el escudo deja de proteger en ese
  mismo instante (los siguientes de ese tick ya entran).

### Sin probar o pendiente

- Nadie lo ha jugado ni visto moverse: una captura y los números.
- Bloquear con mando de verdad (B) y el giro del escudo con el stick derecho.
- El escudo contra proyectiles (Fase 6): solo está el gancho.
- No hay sonido ni partículas del bloqueo (señales listas, sin cablear).

## Pase de sensación: cuerpos de gelatina (2026-10-08)

Hecho en una copia aparte (`stick-brawl-wt\feel`), en un solo commit. Lo que pidió Erick está en `docs/ESTILO.md`
("Cuerpos de gelatina"); los valores, las tablas de antes y después y los conflictos, en `docs/TUNING.md`
("Cuerpos de gelatina (pase de sensacion)").

- **Qué cambia al jugar:**
  - Los brazos y la cabeza cuelgan y van con retraso: al correr los codos se mueven el doble (RMS 0.44 rad frente a
    0.20) y al parar en seco el brazo da 3 vaivenes en vez de 2.
  - Un golpe flojo (flinch) ya no hunde el cuerpo: lo sacude. El pecho se dobla hacia atrás (0.11 rad, como
    antes), los antebrazos salen hacia delante, la cabeza da un latigazo, y todo se bambolea medio segundo (el
    antebrazo da 3 vaivenes en 0.6 s frente a 1; la cabeza, 4 frente a 2).
  - Un golpe fuerte tumba de verdad: el golpeado gira, se encoge en el aire (los ángulos de sus articulaciones
    cambian 0.5-0.6 rad de media; antes 0.06-0.09, volaba como un maniquí), cae hecho un ovillo sin rebotar (se
    separa del suelo 0-5 px tras tocar; antes 19-50) y se queda en el suelo hasta que se le pasa.
  - **Al levantarse ya no sale despedido.** Cuando se acaba el aturdimiento se frena, se incorpora a velocidad
    limitada y queda a 4-31 px de donde estaba (antes 57-90); ningún cuerpo acelera más de 89 px/s en los 30 ticks
    siguientes (antes 164-438). A cambio tarda más: 70-108 ticks desde que aterriza y se le pasa (antes 10-115).
  - Un jab hasta el 50 % hace tambalearse de pie, como antes. **Al 100 % el golpeado se queda a medio caer y
    desde el 150 % cae al suelo** (antes ningún jab tumbaba).
  - Quien golpea se echa un poco hacia atrás al acabar (el pecho, 0.08 rad) y le baila la cabeza. Es pequeño a
    propósito (ver conflictos).
  - Al aterrizar de un salto el cuerpo queda blando un momento (la cadera ya cedía 12 px antes; ahora 14).
- **El golpe fuerte sigue empezando a matar al 120 %** (las tres semillas del gate; antes 110, 120 y 110; en
  otras tres que probé, 120, 110 y 120), pero para
  eso hubo que subir `Knockback.LAUNCH_FACTOR` de 3.6 a 3.9: el golpeado, al caer encogido y no salir despedido
  al levantarse, resbala menos. Con 3.6 empezaba a matar al 130-140 %. Efectos: todos los lanzamientos son un 8 %
  más rápidos y el primer KO sin volver a tocar la plataforma baja del 160 al 140 %.
- **Nuevo en el gate:** escenario `jelly` (M1, 3 semillas) y 13 tests (`test_softness.gd`). 601 tests.
- **Tests de antes que cambian, y por qué:** `test_hitstun` (en un flinch la cabeza ya no recibe el empujón y los
  antebrazos sí, hacia el otro lado), `test_knockback` (el 3.6 escrito pasa a 3.9) y `test_muscles` (el ejemplo de
  5 Hz y zeta 1 se comprueba con los músculos del brazo al golpear, que siguen siendo esos). Ningún umbral de
  ningún escenario cambió.

### Lo que Erick tiene que juzgar jugando

- **¿Se nota el flinch?** En las siluetas (`.out\shots\jelly\before_strip_s1.png` y `after_strip_s1.png`, fila de
  arriba) se ve el antebrazo salir y el torso doblarse un poco; es un cambio visible pero modesto. Lo que impide
  doblar más el torso es el límite de 0.15 rad de las pruebas (ver abajo).
- **¿Tumbar con cada golpe fuerte es lo que quieres?** Ahora el golpeado acaba en el suelo y tarda unos 0.6-0.9 s
  en estar de pie desde que se le pasa el aturdimiento (se puede mover y saltar antes, pero arranca despacio:
  el empuje va en rampa mientras se levanta). Si se hace largo, los mandos son `hitstun_recover_ticks` (72),
  `recover_max_error` (0.15) y `stand_max_rise_error` (14), con el riesgo de que vuelva el tirón.
- **¿Que un jab tumbe a partir del 150 % está bien?** Se regula con `limp_min_speed` y `limp_full_speed`.
- **Los brazos al correr** se mueven bastante más. Si parecen descontrolados: `muscle_zetas` de los brazos
  (0.3; con 1 era lo de antes).
- **Los lanzamientos son un 8 % más rápidos** (por el KO al 120 %). La alternativa es dejar 3.6 y aceptar que el
  golpe fuerte empiece a matar al 130-140 %.

### Conflictos con umbrales de antes (no se tocó ninguno; detalle en `docs/TUNING.md`)

- Pecho ≤ 0.15 rad en un flinch (`knockback_sweep`): el torso se dobla 0.107-0.116 rad. Para que se doble de
  forma evidente (unos 0.25 rad) habría que subir ese límite solo para el flinch.
- `punch` no deja que quien golpea se mueva más de 1.5 px entre un golpe y el siguiente: por eso los dos brazos
  van firmes mientras se ataca (y 40 ticks más) y el retroceso es pequeño (se mueve 1.07-1.09 px; antes 0.49).
- `run` exige 0.33 rad de zancada hacia delante: con los brazos blandos baja de 0.41 a 0.38-0.39. Más blandos
  (zeta 0.2) la dejaban en 0.356.
- El caso de 2600 px/s contra el suelo de `knockback` sigue con poco margen (5.26 px de 6; antes 5.09).

### Para los otros frentes (lo que hay y dónde se engancha)

- `Stickman.add_softness(nivel)` / `get_softness()`: cualquier efecto puede ablandar el cuerpo un momento
  (escudo roto, explosión, aterrizar sobre un rebote...). Baja sola.
- `Stickman.apply_flinch` y `apply_knockback` tienen la misma firma. El flinch ya no afloja; el lanzamiento
  decide lo flojo que deja por su velocidad (`Stickman.compute_limpness`).
- `stickman.gd` lee de `AttackController` solo `is_hitbox_active()`, `is_attacking()` y `get_attack()` (para el
  retroceso y para saber cuándo van firmes los brazos). Si el frente de controles cambia cuándo o cómo se
  golpea, la fase `jab` de `jelly` (cabeza y pecho de quien golpea) hay que volver a medirla: depende de la pose
  de golpe.
- Los brazos firmes al atacar son los cuatro segmentos de los dos brazos (`Stickman.ARM_SEGMENTS`); el brazo que
  golpea sigue acelerado por `AttackController.get_muscle_scales`, sobre `attack_muscle_freq_hz` (5 Hz) y no
  sobre la frecuencia en reposo.
- `src/combat/knockback.gd` solo cambia en `LAUNCH_FACTOR` (y su comentario).
- En red no viaja nada nuevo. `knockback_net` y los casos de M2 pasan sin tocar nada.

### Sin resolver o sin probar

- No lo he visto moverse: solo capturas de siluetas y números. La sensación la tiene que juzgar Erick.
- A un rival tumbado sigue sin poder pegársele (el hitbox va a la altura del pecho), y ahora pasa más tiempo
  tumbado.
- Con la víctima de espaldas al atacante no he medido nada (las tablas son cara a cara, como en 4e).
- El retroceso de quien golpea se dispara al apagarse el hitbox, dé o no dé: no distingue un golpe que conecta
  de uno al aire.

## Sala de entrada jugable (copia `arena`, 2026-10-08; puesta sobre `main` 2492a21, pendiente de integrar)

Lo que pidió Erick en `docs/ESTILO.md` ("Comentarios de Erick tras ver lo integrado" y "Precisiones de Erick
sobre la sala de entrada"): el juego ya no abre en un menú. Abre dentro de una **sala cerrada** (suelo, paredes y
techo: nadie se puede salir) con un rótulo enorme y apagado de fondo. El menú principal y el lobby de paneles
siguen en el código, pero solo se usan con `--classic-menu` y en las pruebas automáticas de antes.

### Cómo probar (sustituye a "Cómo probar" de más arriba para el juego normal)

- **`play.cmd`: abre la sala.** Rótulo "MUEVETE PARA ENTRAR".
  - *Entrar:* teclado 1, cualquier tecla de jugar (W A S D, Espacio, F, Q) o un clic; teclado 2, las flechas,
    Enter, Ctrl, C, V, B o N; mando, **A, Start o la cruceta** (el stick también, pero solo si antes se le ha
    visto en reposo: un mando con deriva como el tuyo, que marca −0.88 sin tocarlo, no entra solo). Tu
    personaje **cae desde arriba** dentro de la sala. Hasta 4.
  - *Empezar:* **eliminando a un amigo.** En cuanto hay 2 jugadores el rótulo pasa a "ELIMINA A UN AMIGO PARA
    EMPEZAR / PEGALE HASTA EL 50 %". Cada golpe sube el % del golpeado (un número pequeño sobre su cabeza); al
    llegar al **50 %** (4 golpes fuertes o 10 jabs) queda eliminado con un estallido y, medio segundo después,
    empieza la partida con todos, él incluido, y todos al 0 %. Al acabar la partida se vuelve a la sala.
  - *Cajas* (a la izquierda, lejos de donde se cae): se activan **a puñetazos**. "NIVEL" pasa al siguiente
    (Aleatorio y los 5 niveles, con su dibujo encima; en red solo los jugadores del anfitrión) y "COLOR" da el
    siguiente color libre a quien la golpea (reaparece en el sitio con el color nuevo, con el % que tenía).
  - *Salir de la sala:* mantener 0.7 s **Tab** (teclado 1), **Retroceso** (teclado 2) o **Back** (mando); o
    Esc > "Salir de la sala".
  - *Menú:* **Esc**, o **Start** en un mando que ya tiene jugador: Seguir, Opciones (y de ahí Controles), Salir
    de la sala, Cerrar la partida / Salir de la partida (solo en red) y Salir del juego. La sala no se para;
    mientras está abierto, los jugadores de este PC no se mueven y nadie entra.
  - *Online:* a la derecha de la sala hay una **puerta**. Andando contra ella un instante (0.15 s) se abre, y
    se pasa a la **sala online** (la cámara se desliza; con jugadores de este PC en las dos salas, se ven las
    dos). Se cierra sola. Allí:
    - **"BUSCAR PARTIDA" (lo que el original llama partida rápida) es otra caja en la que te metes.** Se
      cierra contigo dentro y **busca en tu red local** una partida creada, en la sala y con hueco: entra en
      la primera que aparece (normalmente en menos de 1.5 s). Si en 4 s no hay ninguna, se abre, dice "NO SE
      ENCONTRO NINGUNA PARTIDA" y el rótulo señala la alternativa: unirse por IP. Saltar, atacar o bloquear
      la abre y deja de buscar. **La primera vez que busques, Windows preguntará por el Firewall** (buscar
      es escuchar en la red): si se deniega, no encontrará partidas de otros PCs, solo las de este mismo.
      No hay emparejamiento por internet: para jugar por internet o Tailscale, la IP.
    - **"CREAR PARTIDA" es una caja en la que te metes.** Quédate quieto dentro 0.4 s: se cierra contigo
      dentro y, 0.3 s después, este PC pasa a ser el anfitrión con los jugadores que ya había; la caja te
      suelta y el rótulo dice "PARTIDA CREADA" y cómo entrar. Saltar, atacar o bloquear antes de esos 0.3 s la
      abre y no se crea nada. **Desde aquí la partida escucha en todas las redes** (para que entre otro PC):
      la primera vez **Windows preguntará por el Firewall** (permitir en redes privadas). Si se deniega, solo
      se podrá entrar desde este mismo PC. Mientras estás en la sala y queda hueco, tu partida **se anuncia
      en la red local** para que los demás la encuentren con "BUSCAR PARTIDA".
    - **"UNIRSE POR IP"** es una caja pequeña que se golpea: abre un recuadro para escribir la dirección y el
      puerto (por defecto 127.0.0.1 y 24565; Tab cambia de campo, Enter une, Esc cancela). Hace falta teclado.
    - Al unirte, tus dispositivos dejan tu sala y **caen solos en la sala del anfitrión**. Allí manda él: solo
      sus jugadores cambian el nivel; el color y eliminar a un amigo, cualquiera.
    - Si no se puede conectar, la partida ya ha empezado, el anfitrión usa otra versión o cierra la partida,
      vuelves a tu sala local (tus dispositivos entran otra vez solos) y el rótulo dice por qué.
    - Para dejar una partida en red: Esc > "Cerrar la partida" (anfitrión) o "Salir de la partida" (cliente).
- `host.cmd` abre el juego ya con una partida creada (la sala es la de esa partida; **solo escucha en este PC**
  salvo `host.cmd --bind=*`) y `join.cmd [IP]` se une: se queda en la sala del anfitrión. `--quick[=N]` sigue
  saltándose la sala hacia una partida de prueba.
- `play.cmd --classic-menu` (o `host.cmd` / `join.cmd` con él): el menú y el lobby de paneles de antes.

### Hecho, sub-fase A (`feat(lobby): add playable arena lobby`)

- `src/lobby/arena_lobby.gd` (`Main/ArenaLobby`: las reglas de la sala), `arena_room.gd` (la sala: geometría,
  rótulos y marcas de daño), `lobby_crate.gd` (caja que se activa a golpes) y `lobby_menu.gd` (el menú de la
  sala, con el estilo del menú de la partida). Escenario `arena_lobby` (M1, semillas 1-3 y 101-103 para las
  capturas) y `tests/unit/test_arena_lobby.gd`.
- La sala es un sitio replicado como una partida: mientras la fase es LOBBY, el anfitrión hace aparecer a cada
  jugador del registro (los mismos `SPAWN_PLAYER`, snapshots y títeres), y los golpes pasan por el mismo camino
  de 4 pasos validado por el anfitrión, que ahora también vale en LOBBY cuando la sala está puesta
  (`CombatAuthority.lobby_hits_enabled`).
- **Eliminación:** solo la decide el anfitrión, con el % que él lleva (`MatchState`), en su tick. Avisa a todos
  con el evento nuevo `LOBBY_KO = 100` (estallido `ko`, sonido `KO` y un poco de sacudida donde estaba), hace
  desaparecer al jugador y a los 500 ms empieza la partida con el nivel de la caja. No hay ninguna petición de
  cliente que la provoque. Mientras hay una en marcha no se acepta otra.
- "Listo" ya no hace falta en la sala (`RoundFlow.require_ready = false` lo pone la sala); el lobby de paneles
  sigue exigiéndolo.

### Lo medido en A (`arena_lobby`, semilla 1; las semillas 2 y 3 cambian el jaleo)

- Caer y quedar de pie: 187-189 ticks (1.57 s; límite 2 s) desde 744 px de altura, con teclado y con mando.
- El rótulo de pelea aparece 1 tick después de que el segundo jugador pulse (límite 0.5 s).
- Cada dispositivo mueve solo a su stickman: 237 px el suyo en 80 ticks (mínimo 150) y 1.1 px el que más de
  los demás (máximo 25).
- 20 s de jaleo con 4 jugadores (carreras, saltos, golpes al azar, 16 lanzamientos: los de un golpe fuerte al
  150 % y los de 2600 px/s hacia 8 direcciones): nadie sale; el centro que más se acerca a una pared queda a
  5.7 px (la cadera mide 6 de radio) y la separación de articulaciones llega a 4.29 px (límite 6). El anfitrión
  no tuvo que devolver a nadie a la sala.
- 9 jabs (45 %) no empiezan nada; el décimo elimina y la partida empieza 61 ticks después de confirmarse ese
  golpe (límite 120). Un estallido, un sonido y un aviso por eliminación. Dos vueltas sala → partida → sala con
  los mismos 240 nodos bajo `World`, los mismos colores y todos al 0 %.
- Con el menú abierto, mantener "correr" mueve al jugador 0.0 px; siempre hay una entrada con el foco.

### Decisiones tomadas sin ti en A, por si quieres otras

- **El tope de eliminación es 50 %** (`ArenaLobby.ELIMINATION_PERCENT`). Con solo un jugador nadie queda
  eliminado, tenga el % que tenga.
- **La partida empieza con todos** los que están en la sala, también los que no participaron en la pelea. No
  hay forma de "no estar listo" salvo salir de la sala.
- **Cambiar de color es reaparecer** en el mismo sitio (con un anillo), porque el stickman no sabe cambiar de
  color en vivo; conserva su %.
- **Las cajas reaccionan solo en la pantalla de quien pega** (el bote, el aviso "SOLO EL ANFITRION"); lo que
  cambian (nivel, color) sí se ve en todos.
- **Tab para salir con el teclado 1** (mantenido 0.7 s): Esc es el menú y Retroceso es del teclado 2.
- **El primer jugador de teclado que abre el menú con Esc** es el que sale con "Salir de la sala" (el del
  teclado 1 si está dentro; si no, el del 2).
- Los textos de la sala van en mayúsculas y sin tildes, como el resto de la interfaz.

### Hecho, sub-fase B (`feat(lobby): add online room with door and enter-crates`)

- `src/lobby/lobby_door.gd` (la puerta), `lobby_box.gd` (caja en la que uno se mete), `join_overlay.gd` (el
  recuadro de la IP); `arena_room.gd` pasa a tener dos salas y `arena_lobby.gd` lleva la puerta, las cajas, la
  cámara por salas y el cambio de sesión. `DebugInput.simulate_text` (escribir en un campo desde una prueba).
  Escenarios `arena_rooms` (M1, semillas 1-3 y 101-103) y `arena_online` (6 casos de red), y
  `tests/unit/test_arena_rooms.gd`.
- **La puerta no es un cuerpo que se arrastre:** es una losa del grosor de la pared (96 px) que deja de chocar
  en el acto al abrirse y cuyo dibujo sube. Se abre solo si un stickman de este PC, despierto, lleva 18 ticks
  pegado a ella con el mando hacia ella; un cuerpo lanzado o tumbado contra ella no la abre. Se cierra tras
  0.5 s sin nadie empujando ni en el hueco (con margen para brazos y piernas): nunca encima de alguien. Es de
  cada proceso; el títere de un jugador de otro PC que ya está cruzando la tiene abierta.
- **Cambio de sesión sin menú:** crear la partida convierte la sesión local en hosteada sin tocar a los
  jugadores. Unirse vacía la sala local y, cuando el anfitrión acepta, vuelve a meter los dispositivos que
  tenían jugador (con su color si sigue libre); igual al volver a la sala local por lo que sea.

### Lo medido en B

- `arena_rooms` (semilla 1): pasar la puerta, 64 ticks desde que se llega a ella (límite 120); la cadera se
  queda a 6.0 px de la puerta cerrada; 8 pasadas (3 saltando en el hueco), parado 1.5 s en el hueco y lanzado
  contra la puerta cerrada desde los dos lados a 445 (el golpe más fuerte posible en la sala), 900 y
  1400 px/s: separación de articulaciones máxima 0.81 px (límite 6); la puerta nunca se cerró con alguien
  dentro; la caja se cierra a los 49 ticks de estar quieto dentro y hostea 36 ticks después.
- `arena_online/basic` y `/m3` (el camino de `host.cmd` y `join.cmd`): mismo registro, colores, nodos, fases,
  nivel, % y número de evento en los dos procesos; cada títere a 0.46-0.47 px de media del stickman real
  (p95 1.2 px; límites 2 y 6) con 106-111 ms de retraso; 12 golpes falsos del cliente, descartados
  (`NOT_OWNER:12`) sin cambiar nada.
- `arena_online/no_host`: 7.9 s hasta "NO SE PUDO CONECTAR" (el plazo de siempre, 8 s).

### Decisiones tomadas sin ti en B, por si quieres otras

- **La puerta se abre a los 0.15 s de empujar** y tarda 0.16 s en subir; no hace falta ninguna tecla.
- **Las cajas grandes se cierran solo con el jugador quieto y en el suelo** (cruzarlas corriendo o saltando no
  hace nada), y solo sin sesión de red: ya en una partida, se niegan ("YA ESTAS EN UNA PARTIDA").
- **Crear desde la caja escucha en todas las redes** (`*`); `host.cmd` sigue escuchando solo en este PC.
- **Al unirte pierdes tu sitio en tu sala local** (tus jugadores pasan a la del anfitrión, al 0 %).
- El sonido de la puerta es el de aterrizar, más flojo: no hay uno propio.

### Sin probar o pendiente en B

- Nadie ha jugado esto: todo es con teclas simuladas. En particular, **empujar la puerta con un mando de
  verdad** y cómo se siente meterse en la caja.
- **El aviso del Firewall** no se ha visto: las pruebas escuchan solo en 127.0.0.1.
- El recuadro de la IP no se puede usar con mando.
- La puerta abierta por un títere deja pasar también a los jugadores de este PC (es solo un instante).
- Un cliente con `--classic-menu` en la sala de un anfitrión normal: combinación sin probar.

### Hecho, sub-fase C (`feat(net): find lobbies on the local network`)

- `src/net/lan_discovery.gd` (`LanDiscovery`): balizas UDP fuera de la capa de RPC. Quien hostea, mientras
  está en la sala y con hueco, envía una cada segundo (identificador, versión del protocolo, puerto de la
  partida, jugadores, máximo, "en el lobby" y nombre del PC) al puerto de la partida + 1 (24566); quien busca
  escucha ahí y se queda con la primera a la que se puede entrar (misma versión, en el lobby, con hueco).
  Las balizas van a la difusión de la red (255.255.255.255 y la x.y.z.255 de cada red privada de este PC) y
  a 127.0.0.1 (dos ventanas en el mismo PC se encuentran). Una partida que solo escucha en este PC
  (`host.cmd` sin `--bind=*`) se anuncia solo en este PC.
- Caja "BUSCAR PARTIDA" en `arena_lobby.gd`. Escenario `arena_search` (M1 y 4 casos de red) y
  `tests/unit/test_lan_discovery.gd`.
- **Las pruebas no sacan nada de este PC:** con `--scenario` (o `--lan-loopback`) las balizas van solo a
  127.0.0.1 y se escucha solo ahí, así que no salta el Firewall. Con `--tick-clock` el intervalo se cuenta en
  ticks (una baliza cada 120).

### Lo medido en C

- `arena_search` (M1): la búsqueda sin nadie se rinde a los 492 ticks (12 de espera + 480); la baliza de la
  partida recién creada se ve en este mismo proceso con su puerto, 1/4, versión y "lobby"; con la sala llena y
  en plena partida no se anuncia, y vuelve al quedar hueco y al regresar a la sala; al cerrar la partida no
  sale ni una baliza más.
- En red (`arena_search/found`): desde que la caja se cierra hasta estar dentro de la partida, 558 ms (límite
  2000); mismo registro y mismos nodos en los dos procesos. Con la sala llena, en plena partida y con otra
  versión del protocolo (`/full`, `/match`, `/version`, con el anfitrión anunciándose a propósito): el cliente
  ve 4 balizas en sus 4 s, rechaza las 4 y acaba con "NO SE ENCONTRO NINGUNA PARTIDA".
- Capturas (1280x720, sin audio) en `.out\shots\`: `scene_arena_lobby_s101` (sala vacía), `_s104` (un
  jugador), `_s105` (dos, con el rótulo de pelea), `_s102` (tres, con % sobre la cabeza), `_s103` (caja
  recién golpeada); `scene_arena_rooms_s104` (la puerta abriéndose), `_s101` (sala online), `_s102` (el
  recuadro de la IP), `_s103` (partida creada y un jugador de otro PC); `scene_arena_search_s101` (la caja
  cerrada, buscando).

### Decisiones tomadas sin ti en C, por si quieres otras

- **Entra en la primera partida que aparece**, sin lista ni elegir (como "partida rápida"). Con dos partidas
  en la red, cuál toca depende de cuál se anuncie antes.
- **4 s de búsqueda** antes de rendirse (`ArenaLobby.SEARCH_TICKS`).
- **El puerto de las balizas es el de la partida + 1.** Quien busca mira el puerto por defecto (o `--port`):
  una partida creada en otro puerto no se encuentra buscando, solo por IP.
- **Solo se anuncian las partidas con la sala de entrada** (no las de `--classic-menu`).
- El nombre que viaja en la baliza es el del PC (`COMPUTERNAME`); hoy no se enseña en ningún sitio.

### Sin probar o pendiente en C

- **En una red de verdad no se ha probado nada**: ni que la difusión llegue a otro PC (algunos routers y las
  redes de invitados la cortan), ni el aviso del Firewall, ni dos partidas a la vez. Todo lo medido es por
  127.0.0.1. Por Tailscale no hay difusión: ahí, la IP.
- Dos procesos de este PC no pueden buscar a la vez (el segundo dice "NO SE PUDO BUSCAR").

### Al ponerlo sobre `main` (2492a21): lo que pasó con el gate

- Los tres commits se rehicieron sobre `main` (sin ramas) y encima va uno de ajuste: `_read_join_stick` lee el
  stick ya compensado, `Protocol.VERSION` 11, una sola línea para decir cómo se entra en la partida creada (la
  IP de la red local de este PC y el puerto; el aviso "Hosteando en ..." ya no sale con la sala), y el
  escenario `arena_lobby` comprueba que el HUD de partida no se ve en la sala y que la corona sí.
- **No conseguí una pasada completa del gate de un tirón** (4 intentos con `-Jobs 2`, con 6-8 Godot de otros
  frentes a la vez). En los cuatro: import, lint, formato, GUT 979/979 y **M1 113/113**. M2 se paró cada vez
  en un caso distinto que no es de la sala, y cada uno pasa solo:
  - `ko_stocks/client_victim` (una vez; solo, OK a la primera);
  - `net_play/host_killed` (una vez: el cliente no llegó a conectar en los 4 s antes de matar al host; solo,
    OK a la primera);
  - `hud_crown/host_wins` (dos veces; solo, 2 de 3). **Es una carrera del propio escenario**, no de carga: el
    anfitrión quita a su jugador (y con él la corona) los mismos ticks después de volver al lobby que espera el
    cliente para comprobar "antes de irse el ganador, su hueco lleva corona"; quién llega antes depende de un
    tick. No lo he tocado (no es de esta copia): lo arregla que el anfitrión espere a que el cliente lo haya
    comprobado (el archivo compartido que ya usan otros casos) o unos ticks más.
  El resto de casos de M2 (los 2 de `hud_crown` que van detrás y los 10 de la sala) pasan uno a uno sobre este
  mismo árbol, y todos los anteriores pasaron en secuencia en los intentos 2 y 4.

### Para los otros frentes

- **HUD / corona (reglas):** en la sala los jugadores son stickmen normales creados por `SpawnManager` (señal
  `player_spawned`), así que lo que se aplique "al aparecer" (la corona) sale solo. La sala ya dibuja un número
  de % pequeño sobre cada cabeza: el HUD grande no debería verse en la fase LOBBY. Quien lleve los KO de la
  partida no tiene que hacer nada con `LOBBY_KO`.
- **Una caja más** (p. ej. "HABILIDADES: SI/NO"): `main.get_arena().add_crate(&"abilities", "HABILIDADES",
  funcion)`, donde `funcion(player_id: int, crate: LobbyCrate)` se llama en el proceso de quien la golpea: ahí
  se envía la petición de siempre y se llama a `crate.bump()` o `crate.refuse("texto")`; el valor que se ve se
  pone con `crate.value = "SI"` cuando cambie la opción replicada. `main.get_arena()` es null con el lobby de
  paneles.
- **Una caja en la que meterse** (sala online): hoy solo las crea `ArenaLobby` (`_add_box`); si otro frente
  necesita una, se añade ahí su nombre y lo que hace al cerrarse (`_step_closed_box`).
- **Protocolo:** un evento nuevo, `Protocol.Event.LOBBY_KO = 100` (mismo formato que `SPAWN_PLAYER`), y
  **`Protocol.VERSION` pasa de 10 a 11** en el último commit de esta copia (el que la pone sobre `main`):
  además del evento, ahora hay apariciones y golpes en la fase LOBBY, y una versión anterior no los espera.
  Las sub-fases B y C no añaden mensajes del juego (las balizas de la red local van aparte).
- **Convivencia con las reglas de partida de `main`** (KO, vidas, HUD, corona): el KO de la sala es otro
  mensaje (`LOBBY_KO`) y solo existe en la fase LOBBY; el árbitro (`MatchReferee`) solo actúa en PLAYING. En
  la sala no se ve el HUD de partida (solo el número pequeño de % sobre cada cabeza) y sí la corona del
  ganador anterior, que se pone al aparecer. La unión con el stick del mando lee ya el stick sin su desvío
  (`GamepadInputProvider.read_stick`), y los mandos de verdad no cuentan en las pruebas (`PadState.accepts`).
- **Archivos compartidos tocados** (cambios pequeños): `main.gd` (`arena_enabled`, `_arena`, `get_arena()`,
  `refresh_input_gates()`, y ramas en `open_menu`, `start_host_game`, `start_join_game`, `_begin`,
  `_update_view`), `round_flow.gd` (`require_ready`), `combat_authority.gd` (`lobby_hits_enabled`),
  `device_join.gd` (`arena_mode` y sus funciones `_input_arena`, `_note_stick`, `_queue_join`, `_process_arena`),
  `protocol.gd` (el evento), `tools/gate.ps1`, y los comentarios de `play.cmd`, `host.cmd`, `join.cmd`.
  En B, además: `debug_input.gd` (función nueva `simulate_text`), `device_join.gd` (`_read_join_stick`: el
  punto donde enganchar la compensación de deriva de `main`) y `tools/run_net_pair.ps1` (6 casos al final).
  En C: `tools/gate.ps1` y `tools/run_net_pair.ps1` (4 casos más). Ningún archivo compartido de `src/`.
  Al ponerlo sobre `main`: `protocol.gd` (la versión), `main.gd` (con la sala, crear una partida ya no deja
  el aviso "Hosteando en ...": lo dice el rótulo) y `device_join.gd` (`_read_join_stick` y `PadState`).
## Habilidades por color (copia `abilities`, 2026-10-08; pendiente de integrar)

Fase 7 del plan, hecha en una copia de trabajo aparte y puesta después encima de la sala de entrada
(`faff515`; antes, sobre las reglas de partida `2492a21`). **`Protocol.VERSION` sube a 12** (lo sube el quinto
commit, el de la puesta al día): mensajes nuevos (90 y 91), las opciones del lobby pasan a 2 bytes y el
snapshot empieza a usar su contador de teletransportes. Detalle del cable en `docs/PROTOCOL.md` ("Habilidades
de color") y todos los números en `docs/TUNING.md` ("Habilidades por color").

**Las tablas de "Lo medido" de más abajo son de antes de esa puesta al día** (ragdoll rígido,
`LAUNCH_FACTOR` 3.6, sin reglas de partida). Lo que cambió al medir otra vez, y lo nuevo (línea de cooldown en
el HUD, invencibilidad, reaparición), está en "Sobre las reglas de partida y los cuerpos de gelatina", al
final de esta sección.

- **Qué hay (7a): el marco y la embestida del rojo.** El color decide la habilidad (los colores son únicos).
  Tecla: **Q** (teclado 1), **N** (teclado 2), **Y** (mando). La embestida sale en el mismo tick en que se
  pulsa, hacia el lado al que se apunta: 250 px en 0.2 s en el suelo (175 px en el aire, sin ganar altura),
  golpea a quien pilla por delante (10 %, una vez por rival) y tiene 5 s de cooldown. Mientras dura no se
  puede atacar ni bloquear. El golpe va por la cadena de siempre: el escudo de frente lo bloquea (y el que
  embiste se queda con el castigo de un golpe bloqueado).
- **Indicador de cooldown:** un aro pequeño sobre la cabeza de cada jugador de ESTE PC, que se cierra mientras
  la habilidad se recupera y desaparece al completarse. La ayuda de la partida dice también "habilidad en
  3.2 s". Para el HUD de verdad: `Main.get_abilities().get_ability_cooldown_fraction(player_id)` (0 a 1, vale
  para cualquier jugador y en cualquier proceso).
- **"Sin habilidades":** en el lobby, **H** (o el LB de un mando) cambia entre "HABILIDADES: SI" y "SIN
  HABILIDADES"; solo el anfitrión (al cliente le sale un aviso). Va con el nivel elegido en las opciones del
  lobby y se ve en todos los lobbies. Apagadas, la tecla no hace nada y el anfitrión rechaza los usos. Al
  cerrar la sesión vuelve a "sí".
- **Quién decide:** el PC del jugador mueve y avisa; el anfitrión valida (dueño, vida, color, fase, cooldown)
  y lo anuncia a todos, que enseñan la estela y el sonido; si lo rechaza, responde solo a quien lo pidió, que
  corrige su cooldown. El movimiento no se deshace: lo que el anfitrión le niega a un uso que no acepta es el
  efecto en los demás y sus golpes (un golpe de habilidad sin uso aceptado se descarta: `ABILITY_UNUSED`).
- **Piezas** (todas nuevas, en `src/abilities/`): `Ability` (números y comportamiento base), `AbilityDash`,
  `AbilityController` (uno por stickman simulado: botón, cooldown local, ejecución), `AbilityAuthority`
  (nodo `Main/AbilityAuthority`: validación del host, eventos, cooldown de todos, puerta de los golpes),
  `AbilityLedger` (cuentas del cooldown, puras), `AbilityMessage` (formato), `AbilityDB` (qué color tiene
  cuál), `AbilityFx`, `AbilitySfx` y `AbilityCooldownView`. Datos en `data/abilities/`. Base de los
  escenarios: `src/debug/ability_scenario.gd`.
- **Blink del amarillo (7b).** Un salto instantáneo de 200 px hacia donde se apunta (ángulo libre: con el
  ratón, a cualquier sitio), 6 s de cooldown. No golpea. Nunca entra en una pared ni en el suelo: se queda
  en el último sitio libre y, si choca en diagonal, resbala a lo largo (apuntando un poco hacia abajo con
  los pies en el suelo, sale a ras de suelo). No cruza paredes; las plataformas atravesables sí. Si quedan
  menos de 40 px libres no sale y no gasta el cooldown. No se sale de la zona de muerte a propósito (se
  queda a 60 px del borde). Tras el salto conserva el 30 % de la velocidad que llevaba. Los demás lo ven
  desaparecer y aparecer, nunca cruzar: destello en los dos sitios. (`AbilityBlink`; el plan B del plan,
  un impulso aéreo, no ha hecho falta.)
- **Pisotón del verde (7c).** Solo en el aire (con los pies a 20 px o más del suelo): una caída en picado,
  recta, a 1500 px/s, que al aterrizar suelta una onda a ras de suelo. Golpea a todos los demás que estén a
  150 px o menos del punto de impacto y no muy por encima (pies hasta unos 60 px del suelo): 8 %, y salen
  lanzados hacia fuera y hacia arriba. 7 s de cooldown. En el suelo la tecla no hace nada y no gasta
  cooldown. Mientras cae no se puede atacar ni bloquear; aterriza de pie. Cae sobre lo primero que tenga
  debajo, también una plataforma atravesable. Si no encuentra suelo en 2 s (se cayó del nivel), no hay
  onda. Se anuncia en dos tiempos (la caída y el impacto) y la onda solo cuenta tras el impacto que el
  anfitrión acepta. (`AbilityStomp`.)
- **Onda de choque del azul (7d): sustituye a la burbuja del plan, pendiente de tu opinión.** Un empujón
  instantáneo en cono hacia donde se apunta (170 px de largo, 35° a cada lado): a todos los demás que estén
  dentro les hace 5 % y los lanza lejos a lo largo del apuntado, un poco levantados. 8 s de cooldown. El
  empuje casi no crece con el %: al 0 % ya manda a un rival unos 275-285 px más allá, así que saca de la
  plataforma a quien esté cerca del borde y no mata desde el centro. El escudo de frente la bloquea (y el que
  empuja se queda con el castigo). Funciona hacia cualquier dirección (también hacia arriba o hacia abajo
  desde una plataforma). Para las armas queda el gancho de los proyectiles
  (`AbilityAuthority.find_shockwave_at` / `is_point_in_shockwave`): hoy nadie lo llama, así que la onda
  todavía no desvía nada. (`AbilityShockwave`.)
- **Con esto las cuatro están:** amarillo blink, rojo embestida, verde pisotón, azul onda.

### Lo medido: embestida (`ability_dash`: local con 4 semillas; en red con el que embiste en el host, en el cliente, con mala red y "sin habilidades")

| Qué | Local | Red | Mala red (`50,10,3`) | Límite |
|---|---|---|---|---|
| Lo que se mueve en el tick de la pulsación | 10.2-10.3 px | 10.2 | 10.2 | ≥ 5 px |
| Distancia en el suelo mientras dura | 247.6-250.4 px | 248.5-248.6 | 248.6 | 250 ± 20 % |
| Lo que sube la cadera (suelo) | 0.0-2.1 px | 0.0-0.1 | 0.0-0.1 | ≤ 10 px |
| En el aire: distancia / altura ganada | 173.0-173.8 px / −8.3 a −9.4 px | 174.0 / −9.7 | 174.0 / −9.7 | menos que en el suelo / ≤ 10 px |
| De pie otra vez tras pulsar | 37 ticks | 37 | 37 | 180 (1.5 s) |
| Pico de separación de articulaciones | 1.24 px | 1.24 | 1.24 | 6 px |
| Pulsar a mitad del cooldown | 0 usos, 0 peticiones, 0.0 px | igual | igual | nada |
| Primera embestida machacando el botón | a los 600-601 ticks (5000-5008 ms) | 5000-5008 ms | 5008 ms | 5.0 s ± 2 ticks |
| Golpe al rival en su camino | +10.0 %, sale a 165 px/s en su PC | igual, idéntico en los dos | igual | exacto |
| Rival un piso más arriba, y detrás | 0 golpes | 0 | 0 | 0 |
| Rival de frente con escudo | `PARRIED`, 10.0 %, 1 castigo | igual | igual | exacto |
| 10 seguidas con cooldown de 0.5 s | 10 aceptadas, 0 rechazadas, deriva 0 ms | igual | igual (huecos 500-513 ms) | deriva ≤ 9 ms |
| Peticiones falsas | `PHASE:1 LIFE:1 WRONG_ABILITY:1 COOLDOWN:1` y golpe `ABILITY_UNUSED:1` | igual | igual | todas |
| La estela en el títere, tras la hora del uso | (no hay títeres) | 112-115 ms (retraso 100) | 113-132 ms (retraso 104-118) | retraso + 100 ms |
| Lista de usos y efectos | 16 usos, 16 estelas, 16 sonidos | idéntica en los dos procesos | idéntica | igual |
| "Sin habilidades" | 0 px, 0 usos, 0 peticiones; falsa: `DISABLED:1` | igual; el cliente no puede cambiarlo (aviso y 1 rechazo) | | nada |

- Las semillas pares van espejadas y embisten hacia el lado contrario al que mira el stickman; la 3 llega a
  la primera embestida corriendo.
- **Fallo encontrado y arreglado: la embestida podía hacer de pértiga.** Embistiendo hacia el lado contrario
  al que se miraba, un pie se clavaba en el suelo y el stickman salía 82-128 px hacia arriba (y pasaba por
  encima del rival sin tocarlo). Ahora la embestida no deja ganar altura (ver `docs/TUNING.md`).
- "10 seguidas" se mide con el cooldown acortado a 0.5 s en todos los procesos, solo en ese paso de la prueba
  (con el de verdad serían 50 s por corrida); lo que comprueba es el mecanismo, que no depende del valor.

### Lo medido: blink (`ability_blink`: local con 3 semillas; en red con el que salta en el host y en el cliente)

| Qué | Local | Red | Límite |
|---|---|---|---|
| Salto en campo abierto, 8 direcciones | 199.9-200.1 px a lo largo, 0.0-0.1 px de lado | 199.9-200.1 / 0.0-0.1 | 200 ± 10 % |
| De pie, en horizontal | 200.0 px en un tick (199.7 a la carrera) | 200.0 | 200 ± 10 % |
| Velocidad tras saltar | a 0.1 px/s del 30 % de la que llevaba | 0.1 | 25 px/s |
| Contador de teletransportes por blink | 1 en los 13 medidos | 1 | exactamente 1 |
| Pico de separación de articulaciones (toda la corrida) | 0.14 px | 0.14 | 6 px |
| Hacia el suelo, desde el aire | salta 76 px y queda con los pies en y = 0.1; 0 ticks dentro del suelo | 76-80 px, 0 ticks | nunca dentro, 60 ticks |
| De pie, recto hacia abajo | no sale: 0 usos, 0 peticiones, cooldown intacto | igual | nada |
| De pie, en diagonal hacia abajo | resbala 141.4 px a ras de suelo | 141.4 | (decisión) |
| Hacia el canto del suelo, cayendo a su lado | 48 px, pegado al canto | 48 | ≥ 40 y sin entrar |
| Hacia fuera, junto a la zona de muerte | 68 px (se queda al margen) | 68 | dentro |
| Pulsar a mitad del cooldown / siguiente blink | nada / a los 720 ticks (6000 ms) | nada / 6000 ms | 6.0 s ± 2 ticks |
| El títere, entre el origen y el destino | (no hay títeres) | a 0.1-0.2 px de uno de los dos, siempre | 20 px |
| El títere en el destino, tras la hora del uso | | 113-139 ms (retraso 100) | retraso + 100 ms |
| Lista de usos y efectos | 14 usos, 14 destellos dobles, 14 sonidos | idéntica en los dos procesos | igual |

- La semilla 3 llega al primer blink corriendo y cada semilla salta, en el aire, tras caer un rato distinto.
- **Fallo encontrado y arreglado (lo cazó el gate de 7c, 1 corrida de cada 4): el títere cruzaba el hueco.**
  Si el blink caía en un tick en el que sale snapshot, ese snapshot llevaba ya el contador de
  teletransportes nuevo con la pose de antes (los cuerpos no cambian de sitio hasta el paso de física), y
  el otro PC mezclaba esa pose con la siguiente: se veía al stickman a medio camino (78.8 px de los dos
  extremos) durante un snapshot. Ahora el contador viaja siempre con la pose que le toca
  (`Stickman.get_pose_teleport_seq`), y la prueba hace el primer blink justo en un tick de snapshot para
  que el caso difícil se pruebe siempre. (El arreglo va en el commit de 7c.)
- **Fallo de la prueba encontrado por el camino** (no del juego): los guiones leían "la vida de ahora" antes
  de pedir una reaparición y en red el evento del anfitrión podía haberse adelantado. Ahora cada proceso
  lleva su cuenta de vidas (`AbilityScenario.respawn`).

### Lo medido: pisotón (`ability_stomp`: local con 3 semillas; en red con el que pisa en el host y en el cliente)

Seis pisotones por corrida: saltando en parado, saltando a la carrera (el del cooldown) y cuatro cayendo
desde 300 px con el rival colocado.

| Qué | Local | Red | Límite |
|---|---|---|---|
| En el suelo | 0 usos, 0 peticiones, cooldown intacto, 0.0 px | igual | nada |
| Ticks hasta la velocidad de caída (1500 px/s) | 1 en los 6 | 1 | ≤ 6 |
| Lo que se mueve de lado en la caída | 0.7-3.7 px | 0.7-3.7 | ≤ 40 px |
| Aterriza | 6 de 6 (caídas de 100-225 px en 8-18 ticks) | 6 de 6 | todos |
| De pie tras aterrizar | 1-7 ticks; la cadera se hunde 6-12 px | 1-6 ticks; 6-11 px | 120 ticks (1.0 s) |
| Pico de separación de articulaciones | 0.77-0.79 px | 0.79-1.16 | 6 px |
| Rival a 100 px y a 140 px | +8.0 % cada vez (8.0 y 16.0), sale a (129, −223) px/s en su PC | igual, idéntico en los dos | exacto, hacia fuera y arriba |
| Rival a 210 px / un piso más arriba / debajo de la plataforma donde se pisa | 0 golpes | 0 | 0 |
| El que pisa | 0.0 % siempre | 0.0 % | nunca recibe |
| Sobre una plataforma atravesable | aterriza en ella (cadera en y = −216.9) | −216.8 a −216.9 | (decisión) |
| Pulsar a mitad del cooldown / siguiente pisotón | nada / a los 841 ticks (7008 ms) | nada / 7008 ms | 7.0 s ± 2 ticks |
| Peticiones falsas | `COOLDOWN:1 NO_START:1` y golpe `ABILITY_UNUSED:1` | igual | todas |
| Los efectos en el títere, tras la hora de cada uso | (no hay títeres) | 112-113 ms (retraso 100) | retraso + 100 ms |
| Lista de usos y efectos | 12 mensajes (6 caídas y 6 impactos), 6 ondas, 6 sonidos | idéntica en los dos procesos | igual |

### Lo medido: onda de choque (`ability_shockwave`: local con 3 semillas; en red con el que empuja en el host y en el cliente)

Diez ondas por corrida; antes de casi todas reaparecen los dos jugadores (0 % y de pie en su sitio).

| Qué | Local | Red | Límite |
|---|---|---|---|
| Rival al 0 %, a 100 px delante, en el centro | +5.0 %; sale a 432.5 px/s; acaba 272.9-285.5 px más allá, de pie y en la plataforma | +5.0 %; 283.3-284.5 px | exacto; 250-350 px; sobrevive |
| Hacia dónde sale lanzado (5 golpes) | a 0.00° del apuntado levantado | 0.00° | 2° |
| Rival a 150 px del borde, empujado hacia fuera | acaba fuera de la plataforma (y pierde esa vida) | igual | fuera |
| Fuera del cono: detrás, a 45° del apuntado, a 220 px | 0 golpes en los tres | 0 | 0 |
| Dentro con un 10 % de margen: a 153 px y a 31.5° | 1 golpe cada uno, +5.0 % | igual | exactamente 1 |
| Rival de frente con escudo | `PARRIED`, 0.0 %, 1 castigo al que empuja | igual | exacto |
| Desde una plataforma, recto hacia abajo, al rival del suelo (160 px) | le da: +5.0 % | igual | (dirección vertical) |
| Pulsar a mitad del cooldown / siguiente onda | nada / a los 960-961 ticks (8000-8008 ms) | nada / 8007-8008 ms | 8.0 s ± 2 ticks |
| Petición falsa antes de tiempo | `COOLDOWN:1` | igual | rechazada |
| Pico de separación de articulaciones | 0.64 px | 0.62-0.64 | 6 px |
| Los arcos en el títere, tras la hora del uso | (no hay títeres) | 108-115 ms (retraso 100) | retraso + 100 ms |
| Lista de usos, golpes y efectos | 10 usos; `HIT` ×4, `PARRIED`, `HIT`; 10 ondas dibujadas, 10 sonidos | idéntica en los dos procesos | igual |

- **La distancia del empujón es caprichosa.** El vuelo es balístico, pero lo que resbala el ragdoll al caer
  aturdido cambia mucho con poco: barriendo el empuje base de 110 a 118 la distancia fue 271, 298, 324,
  289, 285, 299, 341, 299 y 313 px empujando a un rival que le da la espalda al que empuja (semillas
  impares), y 283, 264, 260, 266, 273, 273, 284, 326 y 363 px a uno que lo mira (pares). Se eligió 114, que
  queda dentro de
  250-350 en los dos casos y con sus dos vecinos (113 y 115) también dentro, pero el margen es corto (23 px
  por abajo). **Con el ragdoll más blando y el lanzamiento más fuerte de `main` hay que volver a medirlo:**
  a igualdad de todo lo demás, para conservar la misma velocidad de salida con `LAUNCH_FACTOR` 3.9 el
  empuje base tendría que bajar de 114 a unos 105.
- El cono se mide de cadera a cadera. La geometría (8 direcciones, bordes, detrás) va en
  `test_ability_shockwave`.

### Decisiones tomadas sin ti, por si quieres otras

- **Reaparecer deja la habilidad lista** (cada vida empieza sin cooldown).
- **Usar la habilidad corta el ataque en curso y baja el escudo** (el escudo entra en su cooldown).
- **La embestida es solo horizontal:** va hacia el lado del apuntado; apuntando recto arriba o abajo, hacia
  donde se mira. En el aire no frena la caída.
- **Pulsar durante el cooldown no se guarda** para después (como el escudo).
- **El golpe de la embestida** (30 / 60 / 35°) queda entre el jab y el golpe fuerte: al 0 % es un empujón corto
  (165 px/s) y al 100 % lanza a 346 px/s (el golpe fuerte, a 600).
- **La tecla H del lobby** no estaba usada; en el mando, LB (no es de ninguna acción del juego).
- **Al sonar:** cada embestida añade el silbido flojo de los puñetazos (gasta un número de ataque) además de
  su sonido.
- **Blink: no cruza paredes** (se queda delante), **resbala** si choca en diagonal, y **se queda con el 30 %
  de la velocidad** (ni entera ni cero). Las tres cosas son un número o una línea si prefieres otra.
- **Blink: las recolocaciones de las pruebas también cuentan como teletransporte** para los títeres (ya no
  se les ve cruzar la pantalla al recolocarlos).
- **Pisotón: 8 %** (el plan no daba cifra) y **lanza a 60° hacia fuera**; la onda es una caja baja (150 px
  a cada lado, hasta 120 px de cadera sobre el suelo), no un círculo: a quien salta alto no le da. **No
  atraviesa las plataformas atravesables** (aterriza en la primera). **El que pisa no recibe retroceso.**
  Hace falta estar a 20 px del suelo o más: un saltito mínimo ya vale (si se quiere exigir más altura, es
  `min_clearance`, pero el sensor de suelo solo ve 84 px).
- **`input_router` y `aim_punch` juegan "sin habilidades":** pulsan la tecla de habilidad solo para ver que
  llega a la entrada, y una embestida o un blink de verdad movería a quien no debe.
- **Onda de choque (toda ella es una decisión sin ti).** Además de existir en vez de la burbuja: es
  instantánea (sin preparación ni pose: el azul no hace ningún gesto, solo se ven los arcos); el cono sale
  de la cadera y cuenta la cadera del rival; lanza hacia donde se apunta levantado unos 19° (apuntando en
  horizontal), para que despegue del suelo; apuntando hacia abajo a alguien que está en el suelo, rebota
  hacia arriba (la regla de siempre); el empuje casi no depende del % (5 %, base 114, crecimiento 30);
  **el que empuja no retrocede**; 8 s de cooldown, el más largo de los cuatro.

### Qué mirar jugando (lo que no dicen los números)

- **Rojo:** ¿250 px se queda corto o largo?, ¿se echa de menos poder embestir en diagonal?, ¿molesta no
  poder atacar durante 0.2 s?
- **Amarillo:** ¿se nota raro quedarse con solo el 30 % de la velocidad?, ¿el blink a ras de suelo al apuntar
  un poco hacia abajo es lo que esperas?, ¿debería cruzar paredes finas?
- **Verde:** ¿el pisotón desde un saltito mínimo es demasiado fácil?, ¿8 % y ese lanzamiento son poco?,
  ¿se entiende el alcance con el arco que se dibuja?
- **Azul:** lo primero, si la onda te gusta como habilidad. Después: ¿empuja demasiado para costar 5 %?,
  ¿8 s es mucho?, ¿hace falta un gesto del personaje?
- **Todos:** el aro de cooldown sobre la cabeza (¿se ve?, ¿estorba?), los cuatro sonidos (nadie los ha oído)
  y si H en el lobby se encuentra.

### Sin probar o pendiente

- Nadie las ha jugado ni oído: capturas y números. Los cuatro sonidos entran en `play.cmd --sfx-demo`, detrás
  de los 14 de siempre. Una captura de cada una, hechas sin nadie delante
  (`.out\shots\scene_ability_<dash|blink|stomp|shockwave>_s1_visual.png`; se repiten con
  `tools\run_scene.ps1 -Scenario ability_<nombre> -Visual -ShotTick <n> -Extra 'plan=shot'`, con n = 716, 706,
  723 y 708). Lo que se ve, sin adornar: la embestida, el rojo inclinado con una estela de rayitas rojas
  detrás; el blink, un anillo de seis puntos amarillos con un disco gris translúcido en el origen y en el
  destino (el disco se ve algo sucio sobre el fondo oscuro); el pisotón, un arco bajo y pálido abriéndose a
  ras de suelo, dos bocanadas de polvo y el verde recién caído en una postura rara (una pierna estirada
  hacia delante) durante unos frames; la onda, tres arcos finos y pálidos hacia el rival y el azul quieto,
  sin gesto. Todo es pequeño y apagado, acorde con `docs/ESTILO.md`; nada de ello se ha visto en movimiento.
- La onda de choque todavía no hace nada con proyectiles (no existen en esta copia): solo está el gancho.
- Dos teletransportes en el mismo tick no se suman (el segundo parte de la posición de antes): hoy nadie lo
  hace.
- Con mucha latencia, un golpe dado justo al final de la embestida puede quedar en el límite de distancia que
  comprueba el anfitrión (`docs/PROTOCOL.md`).
- Lo que pasa después de aterrizar depende de lo blando que sea el ragdoll (lo cambia la copia de
  "sensación"): habrá que volver a medir al integrar.

## Pulido: música, icono y aviso de conexión (copia `polish`, 2026-10-12; sobre `main` 1ae7521, pendiente de integrar)

Tres sub-fases pequeñas e independientes, un commit `wip` cada una (`wip(audio)`, `wip(art)`, `wip(ui)`). **Nada de
red nuevo: `Protocol.VERSION` no se toca** (el aviso solo lee lo que `SilenceWatch` ya medía). **Nadie ha oído la
música ni visto el aviso con una caída de verdad en pantalla**: solo números, un análisis de espectro y capturas.

### Música (`src/fx/music_synth.gd`, `src/fx/music_player.gd`)

- **Qué es.** Dos bucles hechos por código, sin archivos, sin azar y sin ruido (dos generaciones dan los mismos bytes).
  `lobby`: La menor, 60 ppm, 4 compases, **16.0 s** (sala de entrada y resultados). `play`: Re menor, 90 ppm, 8
  compases, **21.33 s** (la ronda). Todo son senos puros a 11 025 Hz (nada por encima de 2 kHz: medido, la energía
  por encima de 2 kHz es del orden de 1e-8; los golpes y saltos de los efectos viven por encima de eso).
- **Qué suena** (análisis de espectro por compás sobre los WAV; el oído no lo he probado):
  - `lobby`: un colchón de tres notas con la segunda copia desafinada un 0.3 % (cada nota "respira" a ~0.7 Hz),
    acordes Am, F, C, G (un compás cada uno, cada nota se mueve como mucho un tono al siguiente), un bajo largo en
    la fundamental (A2, F2, C3, G2) y 11 notas sueltas, agudas y suaves (de Sol4 a Sol5) que caen sobre el acorde.
  - `play`: el mismo colchón (Dm, Bb, F, C, dos compases cada uno), un bajo corto de tres golpes por compás
    (3 + 3 + 2 corcheas), un latido grave en los pulsos 1 y 3 y un arpegio lento, una nota por pulso, una octava
    por encima del colchón.
- **Picos y volumen.** Pico 0.26 (`lobby`) y 0.30 (`play`), RMS 0.083 y 0.062: muy por debajo de los efectos
  (0.3-0.9). Con el ajuste de Opciones a 70 (por defecto) y el general a 80, queda otros -3 y -2 dB por debajo.
- **Unión sin clic.** El bucle es periódico: la cola de la última nota se escribe de nuevo desde el principio.
  Salto entre la última y la primera muestra 0.0029 / 0.0046 (el paso medio es 0.011); curvatura en la unión
  0.0019 / 0.0017 frente a un máximo de 0.016 / 0.011 en el resto de la pista.
- **Cuánto tarda.** Generar las dos pistas son **~420 ms** (lobby ~215 ms, play ~195 ms). Pasa de los ~100 ms, así que
  se hace **en un hilo** (`WorkerThreadPool`): crear el nodo cuesta 0.1 ms y la música entra con un fundido en cuanto
  el hilo acaba (~0.5 s después de arrancar). Con `--scenario` no hay música (salvo `--music`): las corridas son
  mudas y la generación les quitaría CPU.
- **Qué suena cuándo** (`MusicPlayer.track_for_phase`): sala de entrada, lobby y resultados (`LOBBY`, `MATCH_END`) =
  `lobby`; `PLAYING` = `play`; carga, cuenta atrás y cierre de ronda = nada (se oyen los pitidos, el "ya" y el fin de
  ronda). Los cambios son fundidos: sale la pista actual en 0.8 s y entra la nueva en 1.5 s.
- **Bus y volumen.** Un solo `AudioStreamPlayer` por el bus `Music` (sale por Master); no toca el volumen de ningún
  bus, solo el suyo para los fundidos, así que el ajuste "música" de Opciones manda sobre todo (probado: 100 = 0 dB,
  50 = -6 dB, 0 = silenciado).
- **Para oírla fuera del juego:** `.out\tests\music\lobby.wav` y `play.wav` (los escribe `test_music_synth.gd`).
  Dentro del juego suena sola con `play.cmd` (sala de entrada) y al empezar una ronda.
- Tests: `test_music_synth.gd` (longitud exacta, pico, RMS, unión, determinismo, curvatura, que la prueba de unión
  sí detecta un bucle cortado) y `test_music_player.gd` (bus, volumen de Opciones, fase -> pista, fundidos sin saltos,
  hilo sin bloquear). Anotado en `CREDITS.md`.

### Icono (`icon.png`, `src/debug/icon_maker.gd`)

- `icon.png` (256 x 256, en la raíz del proyecto), declarado en `project.godot` (`config/icon`). Lo dibuja
  `IconMaker` (distancias a segmentos y círculos con borde suave, sin imagen de partida): azulejo de esquinas
  redondeadas con el fondo azul marino y la viñeta de `BackdropDesign`, un stickman fino, plano y rojo lanzando un
  puñetazo, con resplandor suave, la corona dorada, tres rayitas de impacto y una plataforma debajo. Tarda ~245 ms.
- Se regenera con `tools\run_scene.ps1 -Scenario app_icon -Extra 'save-to-project'` (sin la bandera solo deja
  `.out\icon\icon.png` y `.out\icon\sheet.png`, el icono a 128/64/48/32/16 sobre fondo oscuro y claro). El
  escenario no está en `gate.ps1` (es una herramienta); `test_app_icon.gd` comprueba que el PNG versionado es lo que
  dibuja `IconMaker` (diferencia media < 0.004) y su aspecto (esquinas transparentes, fondo azulado, figura roja,
  corona dorada). A 16 px se lee la silueta roja con la corona.

### Aviso de conexión perdida (`src/fx/connection_marks.gd`)

- Cierra el pendiente de la Fase 2 ("icono de conexión sobre un jugador que lleva 2 s sin enviar estado"). Sobre la
  cabeza del jugador remoto aparece un símbolo pequeño de "sin señal" (tres arcos con una barra cruzada, ~22 px,
  opacidad entre 0.5 y 0.85) cuando `SilenceWatch` mide `WARN_MS = 2000` ms sin recibir nada de su peer; se quita
  en cuanto llega algo o cuando el host da al peer por caído (4 s) y su jugador desaparece. Solo se dibuja.
- **Fuente:** `NetManager.get_peer_silence_ms(peer_id)` (nuevo, solo lectura, delega en `SilenceWatch`). El host
  mide el peer dueño de cada jugador remoto; **un cliente mide al host** (de él le llega todo), así que si el host
  calla se marcan todos los remotos. **Límite:** un cliente no ve el silencio de OTRO cliente (el host sigue
  enviando); se entera cuando el host lo quita, a los 4 s. Hacerlo mejor exigiría medir por jugador en
  `PuppetDriver`; no se ha hecho.
- Lo medido en red (`net_drop`, ahora comprueba la marca): `client_killed` marca al cliente caído con 2000 ms de
  silencio y lo quita a los 3992 ms; `host_killed` marca con 2008 ms y el cliente cierra la sesión a los 4000 ms. El
  cliente que sigue vivo no marca a nadie, nadie marca a quien no cae y no queda ninguna marca después. En partida
  local nunca hay.
- `test_connection_marks.gd` (quién se marca, dónde, cuándo se quita, host/cliente/local) y dos pruebas nuevas en
  `test_silence_watch.gd`. Captura hecha sin nadie delante: `.out\shots\connection_mark_demo.png`.

### Archivos compartidos tocados

`project.godot` (+ `config/icon`), `CREDITS.md`, `src/game/main.gd` (crea `MusicPlayer` y `ConnectionMarks`, y
`get_music()` / `get_connection_marks()`), `src/autoload/net_manager.gd` (+ `get_peer_silence_ms`),
`src/net/silence_watch.gd` (+ `WARN_MS`, `is_warning`), `src/debug/scenarios/sc_net_drop.gd` y `tools/run_net_pair.ps1`
(solo se añade `mark_silence_ms` a los `Show` de `net_drop`).

### Decisiones de gusto tomadas sin ti

- **Música:** el carácter (Am y Dm, pausada y con colchón), los volúmenes (picos 0.26 / 0.30: si la quieres más o
  menos presente es un número, `PEAK_LOBBY` y `PEAK_PLAY`) y que en la cuenta atrás y entre rondas no suene nada.
  Si el latido grave del `play` se hace pesado o la quieres sin él, son dos líneas (`PLAY_THUMP_BEATS`).
- **Icono:** rojo con corona en vez de amarillo (el amarillo no se distingue de la corona), un solo stickman
  (con dos se pierde a 32 px) y esquinas redondeadas.
- **Aviso:** blanco con barra salmón, que respira despacio; a los 2 s (la mitad del plazo de caída).
## Sensacion y cierre de menus (copia `feel`, 2026-10-12; pendiente de integrar)

Dos sub-fases hechas en una copia de trabajo sobre `main` `1ae7521`. **No cambia nada de lo que viaja por red**
(`Protocol.VERSION` sigue como esta; no hay ids de mensaje nuevos).

### 5d: camara lenta del KO final (`wip(feel)`)

- **Que hace.** Solo con el KO que decide la partida (queda uno con vidas o ninguno, 2 o mas jugadores en la
  ronda), el juego baja a 0.3 de velocidad 0.08 s, se queda 0.55 s y vuelve a 1.0 en 0.45 s (1.08 s reales en
  total). Nunca en un KO normal, golpe, tiempo agotado ni "salir al lobby"; una vez por ronda. Los numeros
  estan en `data/slow_motion.tres` y en `docs/TUNING.md` ("Camara lenta del KO final").
- **Como.** Autoload nuevo `GameFeel` (`src/autoload/game_feel.gd`, lo unico que toca `Engine.time_scale`; el
  lint R7 ya lo exigia y el archivo no existia) con la curva en `SlowMotionData`
  (`src/fx/slow_motion_data.gd`). Cada proceso la empieza al aplicar el evento KO del host y la mide en
  segundos reales (`delta / time_scale`). Se corta en cuanto cambia la fase a LOBBY, LOADING o COUNTDOWN o
  cambia la sesion, y nunca deja el motor lento al cerrar.
- **Por que `time_scale` real y no solo visual.** Tras el KO final ya no queda nada que decidir (es solo
  dibujo), y Godot sigue dando los 120 ticks por segundo a cualquier escala: los ticks, los snapshots, el reloj
  de red y las fases no se mueven. Un efecto solo visual no podia frenar los ragdolls. Medido en host y cliente
  (127.0.0.1, tiempo real, tambien con `--net-sim=50,10,3`): 129 ticks en 1.08 s reales, escala minima 0.300,
  reloj de red sin saltos (maximo 9 ms por tick), snapshots del superviviente 25 de 25, 0 rechazos, separacion de
  articulaciones <= 0.03 px. Tabla en `docs/TUNING.md`.
- **Apagada bajo `--scenario`** (`GameFeel.slowmo_enabled`, como `auto_group` de la camara): los demas
  escenarios siguen midiendo la partida a velocidad normal. Solo `final_slowmo` la enciende.
- **Pruebas.** `tests/unit/test_slow_motion.gd` (12 casos: curva, datos, regla de cuando toca, GameFeel con
  MatchState). Escenario `final_slowmo` (M1 semilla 1; M2 `client_victim`, `host_victim` y `lag`): tres partidas
  (KO normal y KO final; por tiempo; cerrada a mano) con exactamente 1 camara lenta en total, `time_scale` 1.0
  fuera de la ventana y en el lobby, y las medidas de la tabla. Captura:
  `.out\shots\scene_final_slowmo_s1_visual.png` (`tools\run_scene.ps1 -Scenario final_slowmo -Seconds 120
  -Visual -ShotTick 900`): el superviviente en pie, el estallido del KO a medio apagarse abajo a la derecha y
  "ELIMINADO" en el HUD del otro.
- **Para Erick.** Duracion y escala a ojo (0.3 y 1.08 s; `data/slow_motion.tres`); sin cambio de tono del audio
  ni zoom de camara (ESTILO: poco ruido): si quiere mas teatro, es lo siguiente que se puede anadir.
  Pendiente de jugarla a mano: nadie la ha visto en movimiento.

### Cierre de la Fase 9: resultados y menus (`wip(ui)`)

Criterio de la fila 9: "menu, resultados con corona, opciones, navegacion por mando; ciclo completo x 3 sin
errores ni nodos huerfanos; las opciones persisten". **Auditoria (lo que habia, lo que se anadio, lo que queda):**

| Pide la fila 9 | Habia | Que se hizo |
|---|---|---|
| Menu | La sala de entrada jugable (sustituye al menu de paneles; a Erick le gusta, no se toco), el menu de la sala (Esc o Start) y el de la partida; el de paneles solo con `--classic-menu` | Nada |
| Resultados con corona | `ResultsOverlay` (banda, corona dibujada, "GANADOR" y el nombre en su color; "EMPATE" / "FIN DE LA PARTIDA"), `hud_crown` lo comprueba en 3 tamanos de partida y en red | **La ayuda de prueba (el texto de arriba) se colaba por detras de la banda**: ahora no se ve durante MATCH_END (`Main._update_view`). Mas tests: `ui_cycle` comprueba texto, corona, color del nombre y que nada se sale de la pantalla, en cada uno de los 3 ciclos |
| Opciones | `Options` (9 ajustes + nombre + calibrar + controles), `Settings`, los tests de `test_settings` y `test_options` y `options` M1 (cambiar, guardar y que otro proceso lo encuentre) | Nada nuevo en la pantalla. Persistencia probada ademas por el camino real del juego (menu de la sala con el mando) |
| Navegacion por mando | Cruceta, A y B en opciones, controles y menu de la partida (tests y `match_menu`); Start abre el menu de la sala; stick con desvio ignorado en las opciones. **No habia** una prueba del menu de la sala ni de Opciones > Controles solo con mando, ni del recuadro "unirse por IP" | `ui_cycle` recorre con un mando (cruceta, A, B, Start, y un stick con desvio de -0.88) el menu de la sala, Opciones, el cambio de un volumen, Controles y la vuelta, con 0 ticks sin una entrada con el foco. `test_pad_menus.gd`: el recuadro de IP se cancela con B y acepta la IP escrita con cruceta + A; un stick con desvio no lo mueve |
| Ciclo x 3 sin errores ni nodos huerfanos | Escenarios de 2 vueltas con nodos de `World` iguales (`arena_lobby`, `match_flow`) | `ui_cycle`: 3 ciclos sala > partida (se elimina a un amigo; los otros dos pierden la unica vida: KO final con camara lenta) > resultados > sala, contando tras cada uno los nodos de TODO el arbol, de `World`, de la interfaz, los de Godot (`OBJECT_NODE_COUNT`), los **objetos** (`OBJECT_COUNT`) y los huerfanos (`OBJECT_ORPHAN_NODE_COUNT`). |
| Las opciones persisten | Si (ver arriba) | `ui_cycle`: el volumen cambiado con la cruceta esta en el archivo al salir, y tras cambiarlo en memoria y "reiniciar" (`Settings.reread`) vuelve el guardado |

- **Lo medido (`ui_cycle`, semilla 1):** tras los tres ciclos, **614 nodos en el arbol entero, 207 bajo World, 364 en la
  interfaz, 3305 objetos y 6 huerfanos, exactamente los mismos tras el ciclo 1, el 2 y el 3**; los 6 huerfanos ya
  estaban al abrir la sala (no crecen: son del arranque, no se ha buscado cuales son). El motor vuelve a 1.0 en la
  sala todas las veces (la camara lenta del KO final salta en los tres ciclos). La suma de lo que cuenta cada ciclo
  son ~11 s de partida y 420 ticks de espera tras la vuelta para que se apaguen las particulas.
- **Pruebas.** `tests/unit/test_pad_menus.gd` (3 casos), escenario `ui_cycle` (M1 semilla 1; semillas 101-103,
  capturas; sin caso de red). Capturas (sin nadie delante): `.out\shots\scene_ui_cycle_s101_visual.png`
  (resultados), `scene_ui_cycle_s102_visual.png` (Opciones abierto con el mando, foco en la musica, a 80) y
  `scene_ui_cycle_s103_visual.png` (Opciones > Controles abierto con el mando).
- **Cosas de gusto, para Erick (no se tocaron):**
  - La pantalla de resultados solo dice quien gana (y dura 3 s sin que se pueda pasar). Podria llevar una linea
    por jugador (KO, % final) y un "pulsa para volver a la sala"; hoy es limpia y a el le gusta.
  - "Ayuda en pantalla" viene en **Si** por defecto, asi que en cada partida sale el texto de teclas arriba. Antes
    de publicar (Fase 11) probablemente deba venir en No.
  - "Unirse por IP" con mando: se puede cancelar (B) o aceptar la IP que ya trae (abajo + A), pero escribir otra
    exige teclado. Un selector de digitos con la cruceta seria un rediseno: no se hizo.
  - La pantalla de Controles es de solo lectura (sin remapeo).
  - Tipografia: sigue siendo Impact del sistema (cambiar a Anton exige descargar).
- **Sin probar:** nada de esto lo ha manejado una persona con un mando de verdad (el de Erick tiene desvio;
  `ui_cycle` simula el desvio con un eje a -0.88). `Protocol.VERSION` no cambia en toda la copia.
## Dibujo del stickman (copia `look`, 2026-10-12; pendiente de integrar)

**Hecho: el stickman se dibuja como el de *Stick Fight*: figura de palo fina, de un solo color y con un halo suave.**
Solo dibujo (decision de Erick del 2026-10-12, en `docs/ESTILO.md`): ni cuerpos, ni colisiones, ni articulaciones,
ni red. La corona no se toca; solo se asienta en la cabeza nueva (`Crown.get_lift` lee `head_draw_radius`).

- **Como se ve ahora:** cada brazo y pierna es UNA linea que se dobla en el codo o la rodilla (antes, dos
  capsulas); el torso es otra, de la cabeza a la cadera; la cabeza, un circulo pequeno. Trazo de 4.4 px (antes
  5.76), cabeza de radio 8.6 (antes 9.2), sin oscurecer el lado lejano (antes 8 %), color a 0.94 del maximo
  (antes 1.0) para que el halo del glow sea suave. Los bordes salen suaves porque se activo MSAA 2D 4x.
- **Archivos nuevos:** `src/stickman/limb_path.gd` (geometria pura: articulaciones de la pose, linea de cada
  miembro, suavizado de dobleces) y `tests/unit/test_limb_path.gd` (con sus `.uid`).
- **Archivos tocados:** `src/stickman/stickman_view.gd` (reescrito el dibujo; hit-stop, mezcla y destello
  iguales), `src/stickman/stickman_config.gd` y `data/stickman_config.tres` (grupo "Dibujo"), `src/fx/crown.gd`
  y `src/debug/scenarios/sc_hud_crown.gd` (una linea cada uno: radio de la cabeza dibujada), `project.godot`
  (MSAA 2D), `tests/unit/test_stickman_view.gd` y `tests/unit/test_fx_look.gd` (la vista ya no son once piezas),
  `docs/ESTILO.md`, `docs/TUNING.md` ("Dibujo del stickman") y este archivo.
- **Valores, halo, antialiasing, rendimiento y enganche del brillo por brazo:** `docs/TUNING.md`.
- **Capturas antes/despues** (mismo escenario, semilla y tick): `.out\cmp\before\` y `.out\cmp\after\`:
  `punch_a.png` (golpe, `punch` semilla 1, tick 650), `jelly.png` (lanzado y levantandose, `jelly` semilla 1),
  `fx4.png` (cuatro colores con la camara de juego, `fx_showcase` semilla 21), `lobby_crown.png` (sala de entrada
  con corona, `arena_lobby` semilla 1 tras la segunda partida) y `hud\partida2_corona.png`.
- **Dimensiones frente a la colision:** la cabeza dibujada (radio 8.6) es mas pequena que su colision (10), asi
  que la cabeza se ve 1.4 px por dentro de donde choca; el trazo (4.4) frente al radio de colision de los
  miembros (4, ancho 8): se ve la mitad de fino de lo que choca. Se queda asi (no se toca la fisica).
- **Decisiones de gusto para Erick:** el trazo (4.4) y la cabeza (8.6) salen de sus cifras (1/4 del diametro de
  la cabeza, 1/6 del cuerpo); el halo (`draw_peak` 0.94) esta a medio camino entre el de antes y ninguno;
  MSAA 2D afecta tambien a la interfaz (bordes mas suaves, algo mas de GPU); no se hizo el estiramiento con la
  velocidad.
- **Sin probar:** nadie lo ha visto jugando ni en movimiento (solo capturas); no se probo en red (los titeres
  comparten la vista y no cambia nada que viaje).
## Fase 11 — exportación preparada (copia `export`, 2026-10-12; sin ejecutar)

Preparada, **no ejecutada**: las plantillas de exportación 4.7.2 no están instaladas y su descarga (1,28 GB) no
está aprobada. Nada de esto ha producido todavía un `.exe`.

### Hecho
- `export_presets.cfg`: preset "Windows Desktop", x86_64, release. `.exe` + `.pck` **separados**
  (`embed_pck=false`): la DLL de Rapier no puede ir dentro del pck (el cargador de GDExtension la necesita en
  disco, junto al exe), así que un exe único no es posible; con el pck aparte se comprueba qué lleva la build
  con solo mirar tamaños y es el camino más trillado. Sin consola de depuración en release
  (`debug/export_console_wrapper=1` = solo en export de depuración, que añade `stick-brawl.console.exe`).
  Exporta todos los recursos salvo `tests/`, `addons/gut/`, `tools/`, `docs/`, `.out/`, `.tools/`, `*.md`,
  `*.cmd` y ajustes de editor. `include_filter` fuerza el `.gdextension` de Rapier; el exportador de GDExtension
  copia solo la DLL al lado del exe.
- `src/debug/` **va entero en la build**: `project.godot` carga `DebugHarness` como autoload y este usa la clase
  `Scenario`; sin ella el autoload no compila y el juego no arranca. Es inerte sin `--scenario`. Además
  `smoke_build.ps1` usa `net_smoke` dentro de la build, que da un centinela fiable (el juego normal no escribe
  nada al conectar). Coste: unos cientos de KB de GDScript de pruebas y que alguien pueda lanzar
  `--scenario=` en su copia. Si se quiere quitar para publicar, excluir `src/debug/scenarios/*` (verificar
  antes si el filtro de inclusión puede salvar `sc_net_smoke.gd`) y usar `smoke_build.ps1 -Normal` (prueba débil).
- Icono: `application/icon=""` en el preset, o sea, el del exe sale de `config/icon` cuando exista (otra copia lo
  añade). **Incrustarlo en el `.exe` exige `rcedit`** (descarga aparte, sin aprobar, y su ruta se pone en
  Editor Settings, que vive en `%APPDATA%`): hasta entonces `application/modify_resources=false`; con rcedit,
  ponerlo a `true`. Sin eso el exe sale con el icono por defecto de Godot; la ventana sí usa `config/icon`.
- `tools\export.ps1 [-Debug] [-NoZip]`: comprueba las plantillas y, si faltan, sale con 2 diciendo archivo,
  origen y tamaño, sin lanzar Godot. Si están, exporta a `.out\build\`, comprueba (exit, log, líneas de error,
  existen exe, pck y DLL de Rapier, el pck lleva `main.tscn` y el `.gdextension` y no lleva `tests/`, `gut/`,
  `docs/` ni `tools/`) y deja `.out\build\stick-brawl-win64.zip` (exe, pck, todas las DLL de la carpeta,
  `CREDITS.md` y licencias de Rapier).
- `tools\smoke_build.ps1 [-Normal]`: lanza el exe exportado como host y cliente en 127.0.0.1 con el mecanismo
  de `run_net_pair.ps1` y el escenario `net_smoke`; verde = ambos con exit 0, sin errores, `HARNESS_DONE ok`,
  host con 1 peer, cliente con reloj sincronizado, motor `Rapier2D`. Sin build: exit 2.
- Rapier para Windows release: el `.gdextension` declara para `windows.release.x86_64` y `windows.debug.x86_64`
  la misma `bin/libgodot_rapier.windows.x86_64-pc-windows-msvc.dll`, y esa DLL existe (11,5 MB). Faltan
  (declaradas, no necesarias) las de x86_32 y arm64, y las de otras plataformas: no afectan a este preset.

### NO se ha podido probar
Todo lo que depende de las plantillas: la exportación real; que el exportador copie la DLL junto al exe; que
las comprobaciones del pck acierten con el formato real; el zip; el arranque del exe; `smoke_build.ps1` entero
(solo se probó su salida "sin build" y que ambos scripts analizan sin errores y son ASCII); los nombres de
opciones del preset contra 4.7.2 (se escribió sin abrir el editor: **al abrir Project > Export una vez, el
editor reescribe el archivo; revisar el diff**).

### Pasos cuando se aprueben las plantillas
1. Descargar `Godot_v4.7.2-stable_export_templates.tpz` (1 281 349 702 bytes) de
   https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz,
   anotar su SHA-256 en `VERSIONS.md` e instalarlas (editor: Manage Export Templates > Install From File, o
   copiar la carpeta `templates\` del tpz a `%APPDATA%\Godot\export_templates\4.7.2.stable\`).
2. Opcional: abrir Project > Export, comprobar que el preset se lee sin avisos (sobre todo
   `application/export_d3d12`, ver riesgos) y guardar; revisar el diff de `export_presets.cfg`.
3. `tools\import.ps1` y `tools\export.ps1`; mirar la lista del zip.
4. `tools\smoke_build.ps1` (con el candado `_heavy` si hay más agentes: usa tiempo real).
5. Lanzar `stick-brawl.exe` a mano en un PC o carpeta sin Godot y jugar; `host.cmd` desde el proyecto y la
   build unida con `--join=127.0.0.1` (paso 4 de la sección 10 del plan).

### Riesgos previstos
- `project.godot` pide `d3d12`: la build necesita las DLL del Agility SDK (`D3D12Core.dll`) junto al exe. El
  preset usa `application/export_d3d12=2` (auto según el proyecto); si el export no las deja, el exe puede
  caer a Vulkan o no arrancar. El zip incluye toda DLL que haya en la carpeta; mirar la lista.
- Los escenarios con ventana no se prueban en la build; solo `net_smoke` en headless.
- Con `script_export_mode=2` los scripts van como tokens binarios comprimidos: un error de parseo que el
  editor tolera puede aparecer solo en la build.
- `Settings`/`user://` de la build usan la misma carpeta de usuario que el proyecto (`stick-brawl`).
## Armas (copia `weapons`, 2026-10-08; pendiente de integrar)

Hecho en una copia de trabajo aparte, como lo de "Trabajo en paralelo integrado". Desde el 2026-10-08 esta copia
va **encima de main (`2492a21`, reglas de partida) con `Protocol.VERSION = 11`** (ver "Sobre main" al final de
esta sección; el número definitivo lo pone quien integre): hay eventos nuevos (del 80 en adelante) y un paquete
nuevo en el canal de estado. Lógica en archivos nuevos (`src/weapons/`, `data/weapons/`); lo tocado en archivos compartidos
está listado en cada sub-fase.

### 6a1 — armas que caen del cielo, del host y sincronizadas

- **Qué hay:** durante la ronda el anfitrión suelta armas desde arriba: la primera a los 8 s de empezar y después
  un intento cada 8-12 s (al azar), **nunca más de 3 sueltas a la vez**; si al tocar un intento ya hay 3, ese
  intento no suelta nada. Caen planas sobre una x al azar con suelo debajo (nunca sobre un hueco ni rozando el
  canto de una plataforma), se posan y se quedan quietas. Solo existe la pistola (aún no se puede coger: eso es
  6a2). Al cargar otra ronda y al volver al lobby desaparecen todas.
- **Con `--scenario` no caen solas** (los escenarios de antes no las esperan y una pistola cayendo sobre un
  jugador les cambiaría el guion): el escenario que las quiere pone `WeaponAuthority.spawning_enabled = true`.
  En una partida normal caen siempre; `--no-weapons` las quita (para probar solo puños).
- **Piezas** (todas nuevas): `WeaponData` (`src/weapons/weapon_data.gd`, los números de un arma) y
  `data/weapons/pistol.tres`; `WeaponAuthority` (nodo `Main/WeaponAuthority`: la tabla de armas, igual en todos
  los procesos porque solo cambia al aplicar eventos del host); `WeaponSpawner` (cuándo, cuál y dónde: lógica
  pura con semilla); `LooseWeapon` (el arma suelta: con cuerpo en el host, dibujada con lo que llega por red en
  los demás); `WeaponView` (el dibujo, formas planas por código); `WeaponMessages` (los bytes).
- **Tocado en archivos compartidos:** `protocol.gd` (3 eventos, `WEAPON_SPAWN = 80`, `WEAPON_REST = 81`,
  `WEAPON_GONE = 82`, y la constante `STATE_PACKET_WEAPONS`), `ragdoll_relay.gd` (3 líneas al principio de
  `receive`: un paquete de armas no es suyo), `content_db.gd` (`WEAPON_PISTOL`, `WEAPONS`, `get_weapon`,
  `get_weapons`, `validate_weapons`, y una línea en `validate`), `main.tscn` (el nodo `WeaponAuthority`),
  `tools/gate.ps1` y `tools/run_net_pair.ps1` (escenario y casos nuevos, al final de cada lista).
- **Cómo se sincroniza:** el anfitrión anuncia cada arma 0.4 s antes con la hora de red a la que aparece, y cada
  PC la hace aparecer a esa hora. Mientras cae, el anfitrión envía dónde está 15 veces por segundo (y una vez
  más en el instante en que choca con algo); los demás la dibujan como a los títeres, con la posición de hace un
  momento. Cuando se queda quieta el anfitrión la congela y manda la posición final por el canal fiable: desde
  ahí no viaja nada más de esa arma.
- **Lo medido** (`weapon_drops`: local con 3 semillas, en red 1+1 y con mala red `50,10,3`; partida de dos
  rondas, 60 s y 11 s):

  | Qué | Local | Red | Mala red | Límite |
  |---|---|---|---|---|
  | Primera arma de cada ronda | a los 8000 ms | 8000 ms en los dos | 8000 ms en los dos | 8000 exactos (hora anunciada) |
  | Aparece en pantalla respecto a su hora | 0-7 ms | 0-8 ms | 0-7 ms | 100 ms |
  | Registro de apariciones (hora, número, tipo, x) | 5 armas | idéntico en los dos | idéntico | igual en todos |
  | Entre un intento y el siguiente | 8.0-11.5 s | lo mismo | lo mismo | 8-12 s |
  | Armas sueltas a la vez, como mucho | 3 | 3 en los dos | 3 | 3, mirado en cada tick y frame |
  | Del primer choque a quedarse quieta | 28-38 ticks | 28-33 | 28-33 | 360 ticks (3 s) |
  | Arma dibujada frente al cuerpo del host, cayendo | | media 0.28-0.35 px, p95 0.55-0.73 | media 0.3-0.6, p95 0.6-2.0, máximo 8.6 (5 corridas) | media 4, p95 12 |
  | Ya quieta, frente a donde dijo el host | 0.0 px | 0.0 px | 0.0 px | 2 px |
  | Paquetes de estado con todas quietas | 0 | 0 | 0 | 0 |
  | Retraso con el que se ve caer | | 103 ms | 136-143 ms | 150 / 250 ms |

  Cada caída son unos 20 paquetes de estado de 12 bytes (más uno al chocar). En los 6 niveles (72 armas, 12 por
  nivel, donde diga `WeaponSpawner`): todas sobre suelo, ninguna atraviesa nada ni sale del nivel, quietas a
  los 28-38 ticks de tocar.
- **Decisiones tomadas sin ti, por si quieres otras:**
  - *Caen planas y sin girar.* Girando se ven más vivas, pero al tocar el suelo de canto salían despedidas de
    lado más de 100 px (medido: una cayó en x = -221 y acabó en x = -335) y alguna se iba al hueco.
  - *No caen a menos de 40 px del canto de ninguna plataforma* (ni de la que la recibe ni de una más alta por la
    que pasa rozando).
  - *Si hay 3 sueltas, el intento se pierde* y el siguiente llega 8-12 s después (no se queda "esperando sitio").
  - *Las armas chocan con las plataformas atravesables por los dos lados* (un arma lanzada desde abajo rebota en
    ellas). Y no chocan entre sí ni con los jugadores.
  - *Un arma que se sale de la zona de muerte desaparece.*
  - *La pistola se dibuja* como tres formas planas gris claro (corredera, empuñadura, guardamonte), de 28 x 18 px.
- **Para seguir (6a2 en adelante):** `WeaponAuthority.host_spawn_weapon(tipo, centro, hora)`,
  `host_remove_weapon(número)`, `get_weapon_ids()`, `get_weapon_state()`, `get_loose_node()`, `get_ammo()`,
  `describe()` (la tabla en texto, para comparar procesos) y las señales `weapon_announced`, `weapon_appeared`,
  `weapon_rested`, `weapon_gone`. Un arma nueva es un `.tres` en `data/weapons/`, su id en `ContentDB` y, si
  hace falta, su dibujo en `WeaponView.build_polygons`; `spawn_weight` decide cuánto sale.

## Teoría de decisiones (copia `decision`, 2026-10-12; sobre `2f3b5d9`, pendiente de integrar)

El juego aplica los métodos de la asignatura "Teoría de Decisiones" (proyecto de aula) a la partida que se está
jugando. **Sin bots**: solo observa y calcula. **Nada nuevo viaja por la red y `Protocol.VERSION` no cambia.** La
guía para la sustentación (tema → qué hace el juego → archivo y función → cómo verlo) es **`docs/DECISIONES.md`**.

- **Cómo verlo:** en cualquier partida, **F2** abre el panel de análisis y pasa sus cuatro páginas (la quinta
  pulsación lo cierra); vale en la partida, en los resultados y en la sala después. En los resultados sale además
  una línea pequeña: "probabilidad de victoria antes del ultimo KO: Ana 82 %  Luis 18 %".
- **Biblioteca** (`src/decision/`, funciones puras): `MatrixMath`, `PayoffMatrix` (Wald, Maximax, Hurwicz, Savage,
  Laplace, pago maximin, máxima posibilidad, Bayes, VEIP, valor de un experimento), `BayesPosterior`,
  `DecisionTree`, `UtilityFunction`, `ZeroSumGame` (dominadas, punto de silla, 2 × 2 y m × n por submatrices de
  Shapley-Snow con certificado minimax) y `MarkovChain` (estimación, n pasos, estacionaria, clasificación,
  absorción).
- **En partida:** `DecisionTracker` (hijo de `Main`) lleva un `ActionPredictor` por jugador (cadena de Markov de sus
  acciones, con su acierto), la probabilidad de victoria con `MatchChain` (la partida por vidas como cadena
  absorbente, recalculada en cada KO) y los cruces atacar / cubrirse / esperar de cada pareja (`EncounterLog`), con
  los que `GameReport` y `DecisionAdvice` montan el informe de los dos finalistas. `ReportText` lo pasa a texto y
  `AnalysisPanel` lo enseña.
- **Lo medido (escenario `decision`, semilla 1; local, dos jugadores por guion, 3 vidas, 7 cruces y 4 KO):**
  - probabilidad de victoria de A tras el reparto y cada KO: 0.5, 0.8208, 0.5, 0.8163 y 1 (las calculadas a mano);
  - acierto del predictor: 30 de 54 y 28 de 50, **55.8 %** en total (al azar, 20 %);
  - matriz de pagos `[[0, -5, 9], [5*, 0*, -5], [-5, 5*, 0]]` (`*` nominal), sin dominadas ni punto de silla;
    mezcla óptima (15, 23, 19)/57 y (19, 23, 15)/57, **valor 20/57 = +0.35** (lo calculado a mano);
  - observar la partida cuesta **13 µs por tick** (un tick son 8333); el panel cerrado no rehace ningún texto ni
    corre su `_process`; abierto, rehacer una página tarda 0.3 ms (y se rehace cada 250 ms).
- **En red (`decision/basic` y `decision/lag`, host + cliente):** el mismo historial de probabilidades, el mismo
  ganador, los mismos % al primer KO (20.0 y 23.0) y los mismos golpes (7 confirmados y 1 bloqueado) en los dos
  procesos; 0 peticiones rechazadas, 0 snapshots mal formados y ningún golpe ni aviso de KO descartado. El acierto
  del predictor cambia un poco de un proceso a otro (58.5 % en el host y 55.1 % en el cliente): al jugador del otro
  PC se le ve con el retraso de su títere.
- **Gate (2026-10-13, en esta copia, con el candado `_heavy`):**
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1376/1376 | M1 137/137 | M2 OMITIDO` y
  `Gate (parcial: decision): import OK | lint OK | fmt OK | gut OMITIDO | M1 6/6 | M2 2/2`. **El gate completo no se
  ha corrido aquí.**
- **Pruebas:** 13 archivos nuevos en `tests\unit\` (270 casos, más 3 en `test_hud.gd`; GUT pasa de 1103 a 1376),
  con un ejemplo resuelto a mano por método; escenario `decision` (M1 semilla 1; semillas 101 a 105, capturas) y casos de red
  `decision/basic` y `decision/lag`. Capturas (sin nadie delante): `.out\shots\scene_decision_s101_visual.png` a
  `s104` (las cuatro páginas del panel) y `s105` (resultados con la línea).
- **Archivos compartidos tocados:** `src/game/main.gd` (crea `DecisionTracker` y `AnalysisPanel`, lee F2, pasa la
  línea a resultados), `src/input/debug_input.gd` (`KEY_ANALYSIS = F2`), `src/ui/results_overlay.gd` (la línea,
  `odds_source`), `tests/unit/test_hud.gd` (3 casos), `tools/gate.ps1` y `tools/run_net_pair.ps1` (añadidos al
  final). `project.godot` no se toca.
- **Sin hacer (a propósito):** el **director de armas** (el anfitrión decide qué arma cae y dónde con un criterio de
  las unidades 1 y 2). Depende del tramo de armas; la especificación para engancharlo está en
  `docs/DECISIONES.md`, sección 8.
- **Flojo, dicho claro:** las unidades 1 y 2 son hoy *análisis* en el panel, no decisiones del juego (eso será el
  director); la curva de indiferencia monetaria es un punto en una línea; los árboles se calculan pero no se
  dibujan. Detalle en `docs/DECISIONES.md`, sección 9.
- **Decisiones de gusto, para Erick:**
  - La línea de la pantalla de resultados (pequeña y apagada, bajo el nombre). Se quita con
    `ResultsOverlay.SHOW_ODDS = false`.
  - El panel es **opaco** y tapa la partida (deja libre el HUD): translúcido, lo blanco de detrás se seguía viendo.
  - Tecla **F2**; el panel no sale en la ayuda en pantalla (no cabía otra tecla en esa línea).
  - Textos del panel **sin tildes**, como el resto de la interfaz.
  - "Atacar" incluye el golpe de una habilidad; el valor nominal de una casilla sin datos es el jab (5 %).
  - Con más de dos jugadores el informe de juegos es el de los dos finalistas.
- **Sin probar:** nadie lo ha visto jugando a mano; todo sale de entrada simulada y de 127.0.0.1.
## Fase 8: trampas por nivel (copia `traps`, 2026-10-12; pendiente de integrar)

Hecha en una copia de trabajo aparte, sobre `main` `1ae7521` (habilidades integradas, sin armas). Un commit
`wip(levels): ...` por nivel; el primero trae el marco comun. **`Protocol.VERSION` no se ha tocado** (sigue en
12): hay que subirlo al integrar. Detalle del cable en `docs/PROTOCOL.md` ("Trampas de los niveles") y los
numeros en `docs/TUNING.md` ("Trampas por nivel").

Comprobado en la copia (2026-10-12, con las cinco trampas): `Gate (sin M2): import OK | lint OK | fmt OK |
gut 1108/1108 | M1 136/136 | M2 OMITIDO` y `Gate (parcial: trap): import OK | lint OK | fmt OK | gut OMITIDO |
M1 10/10 | M2 10/10`. **El gate completo (los 61 pares de red de antes con las trampas ya vivas) no se ha
corrido aqui**: toca al integrar.

- **El marco (8.1).** Cada nivel ya declaraba donde iban sus trampas (`HazardAnchor`). Ahora `TrapAuthority`
  (nodo `Main/TrapAuthority`, creado por `Main` como el de las habilidades) crea una `Trap` por cada ancla al
  cargar el nivel. Una trampa es **dano + empujon, nunca muerte instantanea**: un golpe sin atacante que va por
  la cadena de golpes de siempre. Detecta el PC que simula a la victima (el centro de alguno de sus 11 cuerpos
  dentro de la zona), avisa al anfitrion (`TRAP_HIT` = 120), el anfitrion valida y calcula, y el PC de la
  victima aplica el lanzamiento. Donde esta cada trampa y si esta encendida es **funcion pura de la hora de la
  ronda** (el reloj de red menos la hora de inicio, igual en todos): no viaja ningun estado.
- **Pinchos (8.1, nivel 4 "El puente").** Tres filas fijas (una sobre el escalon central, dos en el suelo
  bajo las plataformas): 15 %, hacia arriba y hacia el lado, y otro golpe cada 0.5 s a quien se quede dentro.
- **Lava (8.2, nivel 5 "Islotes").** Una franja bajo los islotes: 12 % y **recto hacia arriba**, con la fuerza
  de un salto (sube 200 px). Caer al hueco ya no es perder la vida sin mas: se rebota y, moviendose, se vuelve
  a un islote. Por los lados (fuera de la franja) se sigue cayendo al vacio.
- **Sierra (8.3, nivel 2 "Dos islas").** Un disco que sube y baja por el hueco entre las islas (una ida y
  vuelta cada 4 s; arriba asoma 68 px sobre las islas, abajo queda por debajo de ellas) y gira: 14 % y fuera a
  45 grados. Cruzar el hueco por abajo hay que medirlo; por el puente no llega. Es la primera trampa que se
  mueve: posicion y giro salen solo del reloj de la ronda.
- **Laser (8.4, nivel 3 "La torre").** Una columna sobre la plataforma mas alta que cada 4 s pasa 2.2 s
  apagada, 0.8 s avisando (una linea fina que parpadea) y 1 s encendida. Encendida: 10 % cada 0.25 s a quien
  siga dentro, y un empujon casi horizontal que lo saca. El primer rayo llega a los 3 s de empezar la ronda.
  Los dos emisores (arriba y abajo) se ven siempre.
- **Cajas rompibles (8.5, nivel 1 "Clasico").** Tres cajas solidas: una sobre la plataforma de arriba y dos
  en el suelo, junto a cada borde (hacen de tope). **No hacen dano.** Se rompen a golpes: cuatro jabs o dos
  golpes fuertes (cada golpe le quita a la caja el dano del ataque, de 20). Rotas, dejan de ser solidas hasta
  la ronda siguiente. Son las unicas con estado: lo decide y lo anuncia el anfitrion (`TRAP_STRIKE` = 121 y
  `TRAP_STATE` = 120), y las lleva `CrateAuthority`.

### Lo medido (trampas)

- `trap_spikes` (local, 2 semillas): al lado de los pinchos (40 px) no pasa nada; dentro, +15.0 % exactos y
  sale a 317.9 px/s a 60 grados (sube 37-38 px); sujeto dentro, un golpe cada 500 ms exactos; recien
  reaparecido (invencible) no recibe nada y su PC ni avisa, y a los 58 ms de dejar de serlo llega el golpe (espera 50 a proposito); con
  el escudo hacia los pinchos, bloqueado; los avisos falsos (trampa que no existe, otra vida, jugador ajeno,
  desde lejos, repetido) se descartan.
- `trap_lava` (local, 2 semillas): de pie en un islote, 186 px por encima, no pasa nada; al caer, +12.0 %
  exactos y sale recta hacia arriba a 631.4 px/s (la cadera no baja de y = 157.6 y sube hasta 200 px sobre la
  superficie); sin tocar nada rebota tres veces (12.0, 24.0, 36.0 %; 631, 650 y 668 px/s) y no pierde la
  vida; moviendose al recuperar el control acaba de pie en el islote con un solo golpe.
- `trap_saw` (local, 2 semillas): la posicion y el giro de la sierra en 49 marcas (cada 250 ms) salen igual
  en todas las corridas y el nodo ensena exactamente lo que dice la funcion (error 0.000 px, con la hora de
  hace un frame); junto a ella, +14.0 % exactos y sale a 378.1 px/s a 45 grados hacia su lado; abajo en el
  hueco no recibe nada hasta que la sierra llega (a los 1.56-1.62 s de cada vaiven), dos golpes mientras esta
  (uno cada 500 ms) y nada cuando se va.
- `trap_laser` (local, 2 semillas): apagado / aviso / encendido en 136 marcas (cada 100 ms) igual en todas
  las corridas; a 46 px de la columna no hace nada; dentro, ni un aviso al anfitrion mientras esta apagado o
  avisando y, al encenderse, cuatro golpes de +10.0 % exactos, uno cada 250 ms; de pie dentro sin sujetar, un
  golpe y sale a 227.0 px/s (acaba a 75-96 px del eje); un aviso con el laser apagado se descarta.
- `trap_crates` (local, 2 semillas): corriendo contra una caja la cadera se para 6 px antes de su borde; un
  jab desde lejos no la toca; cuatro jabs = 15, 10, 5 y 0 de aguante, y rota se pasa por donde estaba; los
  avisos falsos (caja rota, trampa o ataque que no existen, repetido, antes del cooldown, jugador ajeno, desde
  lejos) se descartan; 0 % de dano para todos.

- **En red** (dos procesos en 127.0.0.1, la victima en el anfitrion y en el cliente; `tools\gate.ps1 -Only
  trap`): los mismos numeros que en local, y **el mismo %, la misma lista de golpes confirmados y la misma
  lista de golpes de trampa en los dos procesos** en las cuatro trampas que hacen dano. Pinchos: los tres
  golpes de quien se queda dentro, a 500 y 500 ms; el primero tras la invencibilidad, a los 58-62 ms. Lava:
  rebotes a 631.4, 649.8 y 668.1 px/s tambien con la victima en el cliente. Sierra: las 49 marcas de posicion y
  giro identicas en anfitrion y cliente, cada proceso pasa por cada marca con 8-13 ms de retraso como mucho
  (un tick) y su nodo ensena lo que dice su reloj (error 0.000 px); la sierra llega abajo a los 1616 ms del
  vaiven en el anfitrion y a los 1620 en el cliente. Laser: las 136 marcas identicas; el primer golpe sale 8-12
  ms despues de encenderse y los cuatro van a 250 ms exactos. Cajas: la misma lista de cambios (15, 10, 5, 0) y
  las mismas cajas rotas en los dos procesos, pegue el jugador del anfitrion o el del cliente. Descartes del
  anfitrion: solo los avisos falsos de cada guion.

### Decisiones tomadas sin ti en las trampas, por si quieres otras

- **Con el escudo hacia abajo la lava no quema, pero tampoco lanza: quien lo hace se hunde y pierde la vida.**
  Sale de la regla siguiente (el escudo para cualquier golpe) y esta medido en `trap_lava`. Si no gusta, lo
  limpio es que la lava no se pueda bloquear (necesita distinguir el golpe de trampa al decidir el escudo:
  mejor con el `HitSource.TRAP` de despues de las armas).

- **El escudo para las trampas** si mira hacia ellas (hacia abajo, en un suelo de pinchos). Es lo que hace la
  cadena de golpes con cualquier golpe; no se ha anadido ninguna excepcion.
- **Un invencible (recien reaparecido) no recibe dano de trampas**, y un KO por culpa de una trampa no se
  acredita a nadie.
- **El aturdimiento de una trampa se recorta a 0.3 s** (la formula daria de 0.5 a 1.2 s): asi quien cae
  sobre la misma trampa recupera el control a tiempo de salir, en vez de encadenar golpes.
- **Las trampas solo hacen dano con la ronda en juego** (ni en la cuenta atras ni en el fin de ronda).
- **La zona de dano es el rectangulo del ancla tal cual**, y cuenta el centro de cada hueso, no su grosor.
- La deteccion es por cuentas (un punto dentro de una zona), no por areas del motor de fisicas: asi la zona
  puede ser funcion pura del reloj y se prueba sin simular.
- **Las cajas son obstaculos, no trampas que hagan dano** (el plan solo dice "cajas rompibles"). Solo las
  rompen los golpes cuerpo a cuerpo (el hitbox del stickman): ni las habilidades ni lanzar a alguien contra
  ellas. Una caja rota no vuelve en esa ronda. El aguante va por dano del ataque, no por numero de golpes.
- **Las del suelo estan a 40 px del borde y paran a quien va lanzado a ras de suelo**: en el nivel 1 hay que
  romperlas (o lanzar por encima) para sacar a alguien por los lados. Si eso alarga demasiado las partidas en
  "Clasico", se quitan las dos anclas del suelo de `level_01.tscn` y se deja la de arriba.

### Para los otros frentes (trampas)

- `CombatAuthority.host_open_trap_hit(...)` abre un golpe sin atacante desde el anfitrion. Cuando entren las
  armas, que traen `host_open_hit(HitSpec)`, se puede rehacer encima con un `HitSource.TRAP` nuevo. Cuenta en
  `CombatAuthority.hits_accepted` (un golpe de trampa suena y echa chispas como cualquier otro, por `HitFeel`,
  y `fx_showcase` cruza esas chispas con ese contador).
- `AbilityScenario.get_level_id()` (nuevo, por defecto el nivel de prueba) deja jugar un escenario de dos
  jugadores en cualquier nivel; `TrapScenario` lo usa.
- Los escenarios que juegan en los niveles 1-5 (`level_select`, `fx_showcase`, `ui_style`, la segunda ronda
  de `match_flow`) ahora tienen trampas vivas.

### Sin probar o pendiente (trampas)

- Nadie las ha jugado: capturas y numeros. Captura de los pinchos:
  `.out\shots\scene_trap_spikes_s1_visual.png` (`tools\run_scene.ps1 -Scenario trap_spikes -Visual
  -ShotTick 716 -Extra 'plan=shot'`). De la lava: `.out\shots\scene_trap_lava_s1_visual.png` (`-Scenario
  trap_lava`, `-ShotTick 748`). De la sierra: `.out\shots\scene_trap_saw_s1_visual.png` (`-Scenario
  trap_saw`, `-ShotTick 726`). Del laser: `.out\shots\scene_trap_laser_s1_visual.png` (`-Scenario
  trap_laser`, `-ShotTick 770`; el rayo lleva brillo y es lo mas llamativo de las cinco: si deslumbra, se
  bajan `COLOR_CORE` y `COLOR_HALO`).
- De las cajas: `.out\shots\scene_trap_crates_s1_visual.png` (`-Scenario trap_crates`, `-ShotTick 716`).
- `Level.GROUP_NOT_GEOMETRY`: un `StaticBody2D` con ese grupo cuelga del nivel sin ser una de sus piezas (no
  se dibuja con el ni entra en `validate()`). Lo llevan los cuerpos de las cajas.
- El laser sigue su ciclo tambien durante la cuenta atras (sin hacer dano): hay un rayo justo en el segundo
  anterior a empezar.
- El anfitrion no puede comprobar con precision que la sierra estaba donde dice el aviso: su holgura (un
  cuerpo + 250 px, por el retraso con que ve a los demas) es mayor que el recorrido de la sierra (210 px). Un
  cliente tramposo solo podria danar a sus propios jugadores.
- Las armas (cuando existan en `main`) no interactuan con las trampas: una bala no las activa ni las rompe.
- **Corregido después (va en el commit de 6a3):** con mala red, la semilla 1 del simulador pierde justo los
  primeros paquetes de la cuarta arma y esa caída llegó a dar p95 13.2-13.6 px (límite 12) en 2 de 4 corridas;
  la primera versión solo "seguía la caída" de un arma que ya fuera rápida y, al principio de la caída, se
  quedaba parada. Ahora la sigue desde el primer paquete mientras no haya tocado nada, y no la dibuja nunca a
  través del suelo. Con eso, 5 corridas seguidas: p95 0.6-2.0 px.

### 6a2 — recoger, soltar y lanzar

- **Qué hay:** un jugador sin arma que toca una suelta **la recoge solo** (sin pulsar nada); el arma aparece en su
  mano en todos los PCs y su brazo apunta hacia donde apunta el jugador. Con el botón de **lanzar** (F / B / RB) la
  lanza hacia donde apunta: sale a 900 px/s girando, con gravedad, y **al primer rival que toca le hace 9 % y lo
  lanza**. A quien la lanzó no le hace nada. Deja de hacer daño al dar a alguien, al tocar el suelo o una pared, o
  a los 1.5 s; hasta entonces nadie puede recogerla, y después es un arma suelta cualquiera. Un escudo levantado
  hacia el arma la para (0 %, y al que la lanzó no se le castiga). Lanzar es también la manera de soltarla. Si quien
  la lleva desaparece (reaparece, se va de la partida), el arma queda suelta donde estaba su mano.
- **Con un arma en la mano no se dan puñetazos:** el botón de atacar no hace nada hasta 6a3 (disparar).
- **Quién decide:** el PC de cada jugador solo detecta que su jugador toca un arma y la pide; el anfitrión se la da
  a la primera petición válida y avisa a todos. Lanzar: lo pide el que la lleva y el anfitrión crea el arma suelta
  en su mano tal como él la ve. El golpe del arma lanzada lo detecta el anfitrión y pasa por los mismos 4 pasos de
  cualquier golpe (`CombatAuthority`), con el origen "arma lanzada".
- **Piezas nuevas:** `HeldWeapon` (`src/weapons/held_weapon.gd`: el arma en la mano, solo dibujo, colocada con la
  pose que muestra su jugador, sea stickman o títere), `PickupArea` (`src/weapons/pickup_area.gd`: la zona de un
  arma suelta y el sensor que lleva en la cadera cada stickman simulado). `WeaponAuthority`, `LooseWeapon` y
  `WeaponMessages` crecen con todo lo demás.
- **Tocado en archivos compartidos:**
  - `protocol.gd`: peticiones `WEAPON_PICKUP = 80` y `WEAPON_THROW = 81`; eventos `WEAPON_PICKED = 83`,
    `WEAPON_DROPPED = 84`, `WEAPON_SAFE = 85`; enum `HitSource` y el campo `HitEvent.source`, que viaja en los
    bits 2-4 del byte de marcas del evento `HIT` (**el evento sigue midiendo 29 bytes**; un golpe sin arma lleva 0,
    como antes).
  - `combat_authority.gd`: `host_open_hit(spec)` (un golpe que abre el propio anfitrión) y la clase `HitSpec`;
    `_build_hit` reparte su cuenta con `_build_hit_from(spec)` y `_host_broadcast_hit` (mismos números que antes);
    señal `host_hit_closed(golpe, resultado)`; contadores `host_hits_opened` / `host_hits_refused`; el castigo por
    golpe bloqueado solo se aplica a los golpes sin arma (dos condiciones y el diccionario `_sources`);
    `_get_attacker_point` usa el punto de impacto para un arma lanzada.
  - `stickman.gd`: `set_held_weapon`, `get_held_weapon`, `is_armed`, `get_aim_direction`, `kick_arm`,
    `_update_armed_facing`, `_get_muscle_scales` (funciones nuevas); una línea en `_physics_process` (el orden de
    siempre, con dos llamadas nuevas), una en `_update_attack` (armado no pega) y el principio de
    `_drive_striking_arm` (armado, el brazo sigue al apuntado todo el rato).
  - `ragdoll_codec.gd`: la marca `ARMED` del snapshot (2 líneas en `capture`).
  - `tools/gate.ps1`, `tools/run_net_pair.ps1`: escenario y casos nuevos, al final.
- **Lo medido** (`weapon_pickup`: local con 3 jugadores y 3 semillas; en red con el que lanza en el host, en el
  cliente, y 2 + 1):

  | Qué | Local | Red (los 3 casos) | Límite |
  |---|---|---|---|
  | Dos piden la misma arma a la vez | 1 dueño; el otro, descartado (`NOT_LOOSE:1`) | 1 dueño, el mismo en todos los procesos | exactamente 1 |
  | Arma lanzada que da a un rival | +9.0 %, `HIT`; la víctima se mueve 52 px, aturdida | +9.0 % en todos; 52 px en el PC de la víctima | 9.0 exacto; ≥ 8 px |
  | % del que lanza | 0.0 | 0.0 | 0 |
  | Arma lanzada que no da a nadie | ningún golpe, mismo %, se recoge otra vez | igual | 0 golpes |
  | Escudo hacia el arma | `PARRIED`, 0 % de más, sin castigo al que lanza | igual | `PARRIED` |
  | Velocidad inicial frente al apuntado (8 direcciones) | 0.0° | 0.0° | 5° |
  | Arma en la mano frente al apuntado (8 direcciones) | 0.0-0.8° | 0.0-0.8° (0.6° en el títere) | 12° |
  | Mano a empuñadura, corriendo y saltando (264 frames) | 0.0 px | 0.0 px, dueño y títere | 6 px |
  | La marca "con arma" en el títere tras recogerla | | 91-125 ms (retraso 100) | retraso + 100 ms |
  | El arma se ve en la mano tras el evento de recogida | en el acto | en el acto, en todos | retraso + 100 ms |
  | Reaparece el que la lleva: dónde queda el arma | a 3.6 px de su mano | 3.3-5.4 px | 60 px |
  | Un cliente se va con un arma en la mano | | queda suelta a 0.5 px de su mano | 60 px |
  | Peticiones falsas | 7 descartadas, 1 por motivo | 8 (también `NOT_OWNER`), tabla sin cambios | 1 exacta por motivo |

  Peticiones falsas probadas: recoger un arma que lleva otro (`NOT_LOOSE`), recoger desde 860 px (`DISTANCE`),
  lanzar el arma de otro (`NOT_HOLDER`), recoger con otra vida (`PLAYER_LIFE`), bytes sueltos (`MALFORMED`),
  recoger para un jugador de otro PC (`NOT_OWNER`, solo en red), recoger llevando ya un arma (`ALREADY_ARMED`) y
  lanzar sin dirección (`BAD_DIRECTION`). `FLYING` (recoger un arma lanzada) y `PHASE` están en los tests.
  "Mano a empuñadura" sale 0.0 por construcción: el arma se coloca en cada frame con la misma pose que se dibuja.
- **Decisiones tomadas sin ti, por si quieres otras:**
  - *Recoger es automático* al tocarla sin arma (como pedía el encargo). No se puede cambiar un arma por otra sin
    lanzar antes la que se lleva.
  - *El arma lanzada sale por donde apuntas con 900 px/s exactos*, sin sumar la velocidad que lleves.
  - *Tras dar a alguien, el arma rebota hacia atrás* (un cuarto de su velocidad) y cae cerca.
  - *Un arma que ya tocó algo se frena deprisa* (antes resbalaba más de 400 px y se salía del nivel).
  - *Se ve en la mano en el instante en que el anfitrión lo confirma*, también en los demás PCs: como al rival se
    le ve con 0.1 s de retraso, ahí el arma "salta" a su mano un momento antes de que se le vea llegar a ella.
  - *En tu propio PC, si no eres el anfitrión, el arma sale de tu mano cuando el anfitrión lo confirma*: con 50 ms
    de latencia, 0.1 s después de pulsar. Hay que ver si se nota.
  - *Un jugador aturdido ni recoge ni lanza.* Con el menú de la partida abierto tampoco se lanza.
  - *El arma en la mano no choca con nada* y no cambia el equilibrio (el brazo lo lleva el mismo mecanismo de los
    golpes apuntados, que no empuja al cuerpo).
- **Sin probar o pendiente:** nadie lo ha visto moverse (capturas, con 6a3); el KO de verdad (vidas) es de la copia
  de reglas: aquí se probó con reaparición y con un cliente que se va; el caso con mala red no se pedía y no está.

### 6a3 — pistola

- **Qué hay:** con una pistola en la mano, **atacar dispara** (clic izquierdo / C / X) hacia donde se apunta: 15
  balas, **6 % cada una**, una por pulsación y como mucho una cada 0.25 s. La bala es instantánea (un rayo desde la
  boca del cañón): da en lo primero que toca, sea un rival o el mundo. Al que recibe lo sacude (a % bajo es un
  "flinch"; desde el 57 % lo desplaza un poco); al que dispara solo se le levanta el brazo un momento. Sin balas, el
  gatillo hace un clic y solo queda lanzarla. Sobre la cabeza de quien la lleva se ve un número pequeño con las
  balas que le quedan (rojo cuando es 0): es lo mínimo hasta que exista el HUD.
- **Escudo:** un disparo contra un escudo que mira al tirador **vuelve por donde vino** y, si el tirador sigue ahí
  y no hay nada en medio, **le da a él** (6 %). Por la espalda del escudo entra normal. Una bala devuelta ya no se
  devuelve otra vez: contra otro escudo se queda ahí (así dos escudos no se la pasan sin fin).
- **Qué para una bala:** el suelo y las paredes (mundo sólido). **Las plataformas atravesables no** (los listones
  por los que se sube y se baja): se dispara a través de ellas, en los dos sentidos.
- **Quién decide:** el PC del tirador lanza el rayo en su pantalla y enseña el trazo al instante; el anfitrión
  comprueba que lleva esa arma, que le quedan balas, la cadencia, que el disparo sale de cerca de su mano, que la
  víctima que dice está cerca de la línea de tiro tal como él la ve y que no hay pared en medio; entonces resta
  la bala, lo anuncia a todos (con las balas que quedan, en absoluto) y el golpe pasa por los 4 pasos de siempre.
  La bala devuelta la lanza el anfitrión.
- **Piezas nuevas:** `Hitscan` (`src/weapons/hitscan.gd`: el rayo y sus cuentas), `ShotFx`
  (`src/weapons/shot_fx.gd`: trazo y fogonazo, un solo nodo hijo de `WeaponAuthority`); sonidos `pistol_shot` y
  `pistol_click` en `SfxLibrary`.
- **Tocado en archivos compartidos:**
  - `protocol.gd`: petición `WEAPON_FIRE = 82` y evento `WEAPON_SHOT = 86`.
  - `combat_authority.gd`: `_decide` responde `REFLECTED` a un disparo parado por el escudo; `_is_result_enabled`
    recibe el origen del golpe (solo acepta `REFLECTED` para un disparo); `_resolve_own_hits` trata `REFLECTED`
    como `PARRIED` en el PC del que se defiende. Tres retoques pequeños.
  - `sfx_library.gd`: dos sonidos al final de `NAMES` (los índices de los 14 anteriores no cambian) y sus recetas.
    **Por eso cambian tres pruebas que llevaban el 14 escrito** (`test_sfx_synth`, `test_sfx_player`, `sc_sfx`:
    ahora 16; las cuentas derivadas, 18 y 17).
  - `tools/gate.ps1`, `tools/run_net_pair.ps1`: escenarios y casos nuevos, al final.
  - `sc_weapon_pickup` (de 6a2): comprobaba que con un arma en la mano el botón de atacar "no hace nada"; desde
    6a3 dispara, así que ese toque apunta ahora al aire y se sigue comprobando lo mismo (que no da un puñetazo).
    El primer gate de 6a3 falló justo ahí: el disparo le daba 6 % a la víctima.
- **Lo medido** (`pistol`: local con 3 jugadores y 3 semillas; en red con el tirador en el host, en el cliente,
  2 + 1 y con mala red `50,10,3`):

  | Qué | Local | Red (3 casos) | Mala red | Límite |
  |---|---|---|---|---|
  | 15 disparos: balas que quedan tras cada uno | 14, 13 ... 0 | idéntico en todos | idéntico | exacto |
  | El disparo 16 | 0 disparos, 1 clic en el PC del tirador | 0 en todos; 1 clic solo en el del tirador | igual | 0 y 1 |
  | 5 disparos que dan | 30.0 % | 30.0 % en todos | 30.0 % | exacto |
  | Disparos al aire | no cambian nada | igual | igual | 0 |
  | Machacando el botón (cada 8 ticks) | uno cada 32 ticks: 3.75 por segundo | igual | igual | ≤ 4 por segundo (cadencia de 30 ticks) |
  | A 300 px en 8 direcciones | da en las 8 | da en las 8 | da en las 8 | 8 de 8 |
  | Desviado 15° | falla en las 8 | falla en las 8 | falla en las 8 | 8 de 8 |
  | Pared entre los dos | la bala se queda en la pared, 0 % | igual | igual | 0 % |
  | A través de una plataforma atravesable | +6.0 % | +6.0 % | +6.0 % | da |
  | Escudo hacia el tirador | `REFLECTED`, 0 % al del escudo y 6.0 % al tirador | igual en todos | igual | exacto |
  | Escudo de espaldas | `HIT`, +6.0 % | igual | igual | exacto |
  | Aturdido / con el menú abierto | no dispara (y después sí) | igual | igual | 0 disparos |
  | Peticiones falsas | 8 descartadas | 9 (también `NOT_OWNER`) | 9 | 1 exacta por motivo (2 por cadencia) |
  | Trazos dibujados en cada proceso | 39 (38 disparos + 1 bala devuelta) | 39 en todos | 39 | uno por disparo |
  | Del gatillo al trazo en el otro PC | | 5-13 ms | **43-77 ms** | (se pedía medirlo) |

  Peticiones falsas probadas: sin balas (`NO_AMMO`), quien no la lleva (`NOT_HOLDER`), origen a 300 px del tirador
  (`ORIGIN`), víctima lejos de la línea de tiro (`VICTIM_FAR`), a través de una pared (`BLOCKED`), tres disparos
  pegados (1 vale, `FIRE_RATE:2`), sin dirección (`BAD_DIRECTION`), bytes sueltos (`MALFORMED`) y jugador de otro
  PC (`NOT_OWNER`). Para apuntar a 300 px en cada dirección el guion sube al tirador o a la víctima y dispara
  antes de que caigan: la dirección real del disparo se desvía de la nominal 1.0-4.8° (hasta 15° con mala red,
  donde hay que esperar 0.45 s a ver al rival en su sitio).
- **Capturas** (con ventana, solo teclados; `.out\shots\`):
  - `scene_weapon_shot_s1_visual.png` (de cerca): la pistola se lee como pistola (corredera, empuñadura inclinada,
    guardamonte), gris claro plano, en la mano con el brazo recto hacia arriba a la derecha; otra posada sobre la
    plataforma con la empuñadura hacia abajo; el "15" gris sobre la cabeza. A este tamaño se ve algo grande
    respecto al brazo (28 px de pistola, 40 de brazo).
  - `scene_weapon_shot_s2_visual.png` (de cerca, trazo congelado en su primer frame): línea fina blanca cálida del
    cañón al pecho del rival con un halo corto, fogonazo pequeño en el origen y chispas blancas en el impacto. El
    brazo ya ha subido por el retroceso, así que el trazo nace un poco por debajo del cañón.
  - `scene_weapon_shot_s3_visual.png` (todo el nivel): la pistola mide unos 20 px en pantalla; se reconoce la
    silueta en "L", no los detalles. El número de balas se lee.
- **Decisiones tomadas sin ti, por si quieres otras:**
  - *Semiautomática y sin "guardar" la pulsación:* pulsar durante la cadencia no hace nada.
  - *Con el escudo levantado no se dispara.* Aturdido tampoco.
  - *La bala sale de la boca del cañón, no del centro del jugador:* la línea de tiro queda unos 10-30 px desplazada
    respecto a la del ratón. Si entre el pecho y la boca del cañón hay pared, la bala se queda en la pared.
  - *Alcance 2600 px* (más que cualquier nivel). *Retroceso:* el brazo sube 14° y baja en unos 10 ticks.
  - *El trazo* dura 80 ms y el fogonazo 50; son blanco cálido con poco halo. El sonido es un "pop" de 70 ms a
    pico 0.5 y el clic, 30 ms a 0.3. **Nadie los ha oído**: `play.cmd --sfx-demo`.
  - *El tirador ve su trazo al instante aunque el anfitrión luego no acepte el disparo* (solo pasa haciendo
    trampas o con más de 0.1 s de desajuste).
  - *Golpe del disparo:* bkb 15, kbg 30, 20°: por debajo del 57 % solo sacude ("flinch"); al 100 % lanza a
    134 px/s (KB 37), muy poco. La pistola hace daño, no mata sola.
- **Sin probar o pendiente:** ráfagas de varias armas a la vez; el HUD de verdad (munición) es de la copia de
  reglas; `--sfx-demo` enseña ya los 16 sonidos; la mezcla con los efectos de golpe de la copia `hitfeel` (hoy el
  impacto pide `hit_light` a `FxRig` directamente).

### 6b — espada y lanza

- **Qué hay:** dos armas cuerpo a cuerpo que caen como la pistola. Con una en la mano, **atacar da el golpe del
  arma** (un toque; no hay golpe cargado) hacia donde se apunta: el brazo se recoge y sale estirado con el arma,
  como el puñetazo apuntado. No gastan munición ni enseñan número.
  - **Espada:** 12 % por golpe, alcance 90 px (el jab llega a 60), sale en 10 ticks y se puede repetir cada 0.4 s.
    Lanzada hace **14 %** (las demás armas, 9 %) y gira en el aire.
  - **Lanza:** 8 % por golpe, alcance **140 px** (1.56 veces la espada), sale en 12 ticks y se repite cada 0.5 s.
    Pega poco pero empuja cada vez más (crecimiento 140: al 100 % lanza más fuerte que la espada). Lanzada hace
    9 % y vuela recta, sin girar.
- **Escudo:** un golpe de espada o de lanza contra el escudo queda bloqueado y **castiga al atacante** (0.5 s sin
  poder atacar), igual que un puñetazo. Lanzadas no castigan (como cualquier arma lanzada).
- **Quién decide:** es un golpe normal de los de siempre (lo detecta el PC del atacante, el anfitrión lo valida y
  el PC de la víctima responde). Lo nuevo: el anfitrión **solo acepta el ataque de un arma a quien la lleva**, y a
  quien lleva un arma no le acepta puñetazos (`WRONG_WEAPON`).
- **Piezas nuevas:** `data/attacks/sword_slash.tres` y `spear_thrust.tres` (ataques 3 y 4), `data/weapons/sword.tres`
  y `spear.tres` (armas 2 y 3); dibujos `SWORD` y `SPEAR` en `WeaponView`. Sin mensajes de red nuevos.
- **Tocado en archivos compartidos:**
  - `content_db.gd`: los 2 ataques y las 2 armas, `get_weapon_attack()`, `is_weapon_attack()` y dos
    comprobaciones en `validate_weapons` (el ataque existe y su daño es el que dice el arma).
  - `stickman.gd`: `set_held_weapon` cambia el ataque del botón (el del arma, o jab / golpe fuerte) y corta el
    ataque en curso si cambia lo que lleva; con un arma el golpe siempre va apuntado; solo las armas que no golpean
    bloquean el botón de atacar. `attack_controller.gd`: `cancel()` (8 líneas).
  - `combat_authority.gd`: `attack_gate` (un `Callable` que pone `WeaponAuthority`) y el descarte `WRONG_WEAPON`,
    al final de la lista.
  - `tools/gate.ps1`, `tools/run_net_pair.ps1`: escenario y casos nuevos, al final; `weapon_shot` corre también
    las semillas 4 y 5.
  - **Dos pruebas de antes cambian** (`test_content_db`): el id 3 ya no es "desconocido" (ahora prueba el 99) y
    "los tiempos del puñetazo" mira solo el jab y el golpe fuerte (antes recorría todos los ataques, y los de las
    armas tienen los suyos).
- **Otros retoques en lo de armas:** cada arma dice cuánto gira al lanzarla (`throw_spin`: pistola 10, espada 14,
  lanza 0; antes era una constante); un arma larga cae más lejos de los bordes de las piezas (media arma + 10 px:
  la lanza, a 75 px); las armas que caen solas son ya tres, a partes iguales.
- **Lo medido** (`melee_weapons`: local con 3 jugadores y 3 semillas; en red con el atacante en el host, en el
  cliente, 2 + 1 y con mala red `50,10,3`). Idéntico en todos los casos y en todos los procesos:

  | Qué | Resultado | Límite |
  |---|---|---|
  | Puñetazo sin arma | +5.0 % | exacto |
  | Espada a 125 px de un rival de pie (su cadera a 0.7 px de su altura) | no llega: 0 golpes | 0 |
  | Lanza a los mismos 125 px | llega: +8.0 % | exacto |
  | Espadazo contra el escudo | `PARRIED`, 0 %, atacante castigado | exacto |
  | Lanza lanzada a 230 px | +9.0 % | exacto |
  | Espadazo a 40 px | +12.0 % | exacto |
  | Espada lanzada a 230 px | +14.0 % | exacto |
  | Total de la víctima / del atacante | 48.0 % / 0.0 % | exacto |
  | Ataque que sale de cada toque | jab, espada, espada, lanza, espada, jab | exacto |
  | Peticiones falsas | 4 descartadas (`WRONG_WEAPON:4`), ningún otro descarte | 4 |

  Peticiones falsas probadas: espadazo sin llevar espada, lanzazo sin llevar lanza (lo pide el otro jugador), y
  con la espada en la mano, un puñetazo y un lanzazo.
- **Fallo encontrado por el camino:** en la primera versión del guion el arma caía con el rival a 40 px y, en red,
  la recogía el jugador del anfitrión (su petición llega antes). No era un fallo del juego: dos jugadores pegados
  compiten por el arma y gana la petición que llega primero al anfitrión. El guion ahora los separa al repartir.
- **Capturas** (`.out/shots/`, con ventana, sin audio, solo teclados):
  - `scene_weapon_shot_s4_visual.png`: la espada en alto se lee como espada (hoja, guarda y mango) y la lanza
    posada en la plataforma, fina y larga con la punta en rombo.
  - `scene_weapon_shot_s5_visual.png`: un lanzazo a medio golpe; la lanza atraviesa al rival (8.0 %) y la espada
    queda posada en la plataforma. Sale el humo del golpe en la mano, como en un puñetazo.
  - `scene_weapon_shot_s6_visual.png`: lo mismo que la 4 con todo el nivel.
- **Decisiones tomadas sin ti, por si quieres otras:**
  - *El golpe del arma es una estocada* (el brazo se recoge y sale recto con el arma), no un tajo en arco: reutiliza
    el golpe apuntado que ya existe. Un tajo de verdad pediría una pose nueva.
  - *Sin golpe cargado con arma:* mantener el botón solo recoge el brazo; al soltar sale el mismo golpe.
  - *Tiempos:* espada 10 + 6 + 20 ticks (preparación, activo, recuperación), una cada 48; lanza 12 + 6 + 24, una
    cada 60. Algo más lentas que el jab (8 + 6 + 18, cada 36).
  - *Knockback:* espada bkb 30, kbg 90, 35° (KB 57 al 12 %: lanza a 204 px/s; al 100 %, 484 px/s); lanza bkb 20,
    kbg 140, 25° (KB 53 al 8 %: 191 px/s; al 100 %, 516 px/s). Las dos lanzan ya al 0 %.
  - *Cambiar lo que llevas corta el golpe que estabas dando* (recoger un arma a medio puñetazo, o lanzar la espada
    a medio espadazo): si no, el anfitrión lo descartaría igual por `WRONG_WEAPON`.
- **Sin probar o pendiente:** nadie lo ha jugado; el texto de ayuda en pantalla sigue diciendo "jab" para el clic
  izquierdo; un puñetazo que conecta en el mismo instante en que el anfitrión te da un arma (antes de que tu PC
  se entere) se descarta: se pierde ese golpe.

### Sobre main (`2492a21`): reglas de partida, HUD y versión 11

Los cuatro commits de armas (6a1 a 6b) se pusieron encima de main cuando entraron las reglas de partida (KO, vidas,
reaparición con invencibilidad, HUD, nombres, corona), los cuerpos de gelatina y los efectos de golpe. Las líneas
`Gate:` de esos cuatro commits son las de antes de moverlos; la de después está en el commit de este apartado.

- **Conflictos al moverlos** (resueltos conservando las dos partes): las listas de `tools/gate.ps1` y
  `tools/run_net_pair.ps1`, los `enum` y constantes de `protocol.gd`, y `docs/`. En `stickman.gd`, una línea: los
  músculos reciben ahora `_get_muscle_scales()` (la versión que suelta el brazo del arma) dentro del bloque nuevo
  de la gelatina. `Protocol.VERSION` pasa de 10 a **11**.
- **KO de verdad con un arma en la mano:** al salir de la zona de muerte, el arma deja la mano en todos los
  procesos (queda suelta donde el anfitrión vio su mano por última vez; si eso ya era fuera del nivel, desaparece
  enseguida) y el jugador **reaparece sin arma**. Quien se queda sin vidas tampoco se la queda. No hizo falta
  tocar nada: `WeaponAuthority` ya soltaba el arma cuando su dueño desaparece.
- **Invencible al reaparecer (2 s):** un disparo contra él **sale y gasta la bala, pero no le hace nada** (0 %, sin
  golpe); un arma lanzada **pasa de largo**. Tampoco hizo falta tocar nada: el árbitro avisa a `CombatAuthority`
  (`host_set_invincible_until`) y `host_open_hit` rechaza el golpe.
- **Munición en el HUD:** el número que iba sobre la cabeza (chocaba con la corona) ya no existe. Ahora es un
  número pequeño y apagado **justo encima de la esquina derecha del panel de cada jugador**, con una bala diminuta
  delante; rojo cuando quedan 0; solo mientras lleva un arma con munición. Es un nodo aparte (`AmmoHud`,
  `src/weapons/ammo_hud.gd`) que lee del HUD dónde está cada panel (`Hud.get_panel_ids` / `get_panel_rects`):
  **`hud.gd` no se ha tocado**. Lo crea `WeaponAuthority` como hermano del HUD.
- **El arma en la mano con los cuerpos blandos:** se ve bien en las capturas (brazo recto hacia donde se apunta,
  empuñadura en la mano). Con el retroceso el brazo sube más que antes de la gelatina y tarda algo más en volver.
- **El trazo y el fogonazo** brillaban bastante más sobre main (más halo): bajados de (1.7, 1.6, 1.3) a
  (1.35, 1.3, 1.1) y de (2.0, 1.85, 1.4) a (1.6, 1.5, 1.2).
- **Fallo arreglado (armas sueltas con mala red):** al mover los commits, `weapon_drops/lag` falló una vez (un arma
  con p95 13.1 px, máximo 27.6). Causa: se pierde justo el paquete del choque contra el suelo y el siguiente llega
  hasta 67 ms después; mientras tanto el cliente iba en línea recta y a velocidad constante hacia esa posición, más
  despacio que la caída de verdad. Arreglo en `LooseWeapon.Track`: entre dos posiciones, si el arma aún volaba
  libre, **sigue su caída** (misma cuenta que al adelantar un paquete perdido) y se queda en la siguiente en cuanto
  llega. Medido después, 3 corridas con mala red: p95 0.47-1.20 px, máximo 7.5 (antes del arreglo, en las buenas:
  0.6-2.0). Sin mala red: p95 0.55-0.78.
- **Escenario nuevo `weapon_rules`** (local con 2 jugadores; en red con quien pierde las vidas en el host, en el
  cliente y con mala red). Partida a 2 vidas, igual en todos los procesos:

  | Qué | Resultado |
  |---|---|
  | KO con la espada en la mano | la espada deja su mano; reaparece sin arma, con 1 vida |
  | Disparo a un invencible | 1 disparo anunciado, 14 balas, 0 %, ningún golpe |
  | Pistola lanzada a un invencible | pasa de largo y cae al suelo (`LANDED`), 0 % |
  | Golpes rechazados por el anfitrión mientras es invencible | 2 (el disparo y el arma lanzada) |
  | Disparo al acabar la invencibilidad | +6.0 % |
  | Segundo KO con la lanza en la mano | la lanza deja su mano, queda eliminado y gana el otro |
  | Armas al volver al lobby | ninguna |

- **Tocado en archivos compartidos en este paso:** `protocol.gd` (solo `VERSION = 11`), `tools/gate.ps1` y
  `tools/run_net_pair.ps1` (escenario y casos nuevos, al final). Nada en `main.gd`, `hud.gd`, `match_referee.gd`
  ni `spawn_manager.gd`.
- **Para decidir Erick:** si el número de munición se lee bien ahí (es pequeño a propósito) o lo quiere dentro
  del panel; si un arma debe caer al morir donde estaba su dueño (hoy: sí, y si es fuera del nivel se pierde) o
  volver al centro; y el brillo del trazo.

### 6c — uzi, escopeta y sniper (HECHO; cerrado el 2026-10-13, ver "Cierre de 6a-6c" más abajo)

Rehecho primero sobre `main` `1ae7521` (habilidades) y, al cerrar, sobre `916f900` (dibujo nuevo, poses y blandura,
decisiones y trampas; `Protocol.VERSION = 13`, sin subir: el número lo pone quien integre).

- **Datos** (`data/weapons/uzi.tres`, `shotgun.tres`, `sniper.tres`; ids 4, 5 y 6 en `ContentDB`): uzi 40 × 2.5 %,
  automática, 12 ticks (10 disparos/s), retroceso 5°; escopeta 6 cartuchos × 6 perdigones de 3 %, abanico de 18°,
  alcance 520 px, retroceso 30° y **empujón al tirador de 800 px/s** hacia atrás (era 620); sniper 5 × 18 %, bkb 60 / kbg 70,
  150 ticks (1.25 s), alcance 5000 px, retroceso 36°. Números medidos en `docs/TUNING.md` ("Uzi, escopeta y sniper").
- **`WeaponData`**: `pellets`, `spread_degrees`, `recoil_push`, `laser_sight` y `get_pellet_direction(aim, i)`
  (abanico fijo, sin azar). **Perdigones por la red sin mensajes nuevos**: cada perdigón es una petición
  `WEAPON_FIRE` con el campo `pellet`; el host gasta munición y abre la cadencia solo con el perdigón 0
  (`Discard.PELLET` para los demás); `WEAPON_SHOT` lleva `FOLLOW_UP` para que solo el primero haga fogonazo y sonido.
- **Línea de mira del sniper** (`HeldWeapon` + `WeaponView.set_sight_length`): 1 px, rojo al 30 %, de la boca del
  canon hasta donde daría la bala (mundo sólido y jugadores), tope 2600 px, recalculada en cada tick de física.
  Tests en `tests/unit/test_guns.gd` (solo el sniper la tiene, se apaga con largos no válidos, se corta en una pared).
- **Escenario `guns`** (`sc_guns.gd`; M1 semillas 1-3; M2 `host_shoots`, `client_shoots`, `lag`): uzi (4 disparos
  de 2.5 % y racha de 36 con el botón mantenido), escopeta (cartucho pegado = 6 golpes y 18.0 % exacto, 1 munición,
  1 fogonazo y 1 sonido; fuera de alcance no da; un perdigón suelto se descarta), empujón de la escopeta (suelo y
  plataforma, se mide) y sniper (línea de mira contra una pared y 18.0 % a 960 px). Mismo registro en host y cliente.
- **Arreglos al rehacer sobre habilidades/armas** (no compilaba): `PELLET` faltaba en `WeaponAuthority.DISCARD_NAMES`
  (rompía `describe_discards()` y dos tests) y `CombatAuthority._build_hit_from` usaba `request` (de las
  habilidades) sin tenerlo: ahora es un argumento opcional, `null` en los golpes que abre el host.

**Medido:** uzi 10.00 disparos/s (12 ticks entre disparos); escopeta pegada 6/6 perdigones = 18.0 %; sniper 18.0 %;
**empujón de la escopeta al tirador: 87.6-87.8 px desde el suelo** (umbral del escenario: ≥ 80, sin tocar), y desde
una plataforma el tirador **cae** si dispara a 25, 55 u 80 px del borde y **se queda** a 105 y 130 px.

**Para decidir Erick:** si la escopeta debe abrir un solo golpe sumado (18 % de una vez, más KB) en vez de 6 golpes de
3 %; y si el empujón de la escopeta vale también en el aire (hoy: sí, es un "salto" hacia atrás).

### Cierre de 6a-6c (2026-10-13)

- **Rehecho sobre `916f900`** (`git rebase --onto 916f900 b744e62`). Conflicto real solo en `stickman.gd` (se
  conservan las dos partes: tras la animación de poses va `_update_armed_facing`). Git mezcló mal las listas de
  `tools/gate.ps1` (duplicó dos entradas sin coma): corregido a mano. El arma en la mano se ve bien colocada con el
  dibujo fino y las poses nuevas (`.out/shots/scene_weapon_shot_s1_visual.png`, `_s2_`, `_s5_`).
- **Empujón de la escopeta: `recoil_push` = 800 px/s** (Erick pidió 740, que sobre el árbol viejo daba 84.7 px; con
  las poses y la blandura nuevas el mismo valor da 76.0 px). 780 daba 83.8 px en un proceso pero solo 80.8 px en
  `guns/lag` (el empujón depende de cómo está el cuerpo al disparar), a 0.8 px del umbral; con 800: **87.6-87.8 px**
  en las 3 semillas y 87.6 / 91.0 / 85.2 px en los pares `host_shoots` / `client_shoots` / `lag`. Tabla en `docs/TUNING.md`.
- **`pistol/m3` (fallaba siempre): causa y arreglo.** El paso B del escenario teletransporta a la víctima y dispara
  150 ms después, a ciegas. El otro PC ve ese teletransporte entre 128 y 149 ms más tarde (100 ms de interpolación
  del títere + hasta 33 ms entre snapshots + los frames), y en `m3` el disparo caía justo en el tick en que el títere
  saltaba: el tirador apunta a la pose nueva, pero los hurtbox del títere llegan al motor de físicas un tick después
  que la pose, así que el rayo no encontraba a nadie a 45° y 135° (a 90° daba en el sitio viejo, que queda en la
  misma vertical). Medido con sondas (ya quitadas): `PROBE AIM tick=2427` en el mismo tick que el salto y
  `PROBE FIRE … victim=-1 … hb=(…)(server=0)`. No era la carga de la máquina ni el tercer jugador.
  - *Escenario* (`sc_pistol.gd`, `_until_shot`): el tirador dispara cuando ha visto a la víctima donde la pusieron
    (a 40 px o menos) y 3 ticks después, nunca antes de la hora prevista; si en 150 ms más no la ve, falla. No se ha
    quitado ni aflojado ninguna comprobación.
  - *Juego* (`WeaponAuthority._is_near_hand`): el host comprobaba el origen del disparo contra la mano del títere
    tal como la dibuja (con 0.1 s de retraso o más). Tras un teletransporte del tirador (un blink son 200 px y la
    tolerancia 150) descartaba un disparo bueno con `ORIGIN`; medido en `client_shoots`: el host ve el salto del
    tirador 128-145 ms después y la petición llegaba 1-3 ticks más tarde. Ahora vale también la mano del último
    snapshot recibido (`PuppetDriver.get_newest_pose`). Test: `test_a_remote_shooter_is_checked_against_its_newest_snapshot`.
  - `pistol` en red, los 4 casos, **3 veces seguidas en verde** tras el arreglo.
- **Armas y cajas rompibles (nivel 1).** Al rehacer sobre las trampas, `weapon_drops` semilla 4 falló: las armas
  caían sobre las cajas (sólidas, pero no son suelo del nivel) y quedaban a 64 px del suelo. `WeaponSpawner` ya no
  suelta armas sobre el sitio de una caja (`get_crate_rects`, test `test_never_drops_over_a_breakable_crate`).
  **Queda sin resolver:** un arma *lanzada* que se pose sobre una caja se queda congelada en el aire si la caja se
  rompe (un arma quieta no se simula). Hace falta "despertarla" al romperse la caja: es trabajo nuevo, no se ha hecho.
- **Gate** (sobre `916f900` + armas, `-Jobs 2`): `Gate (sin M2): import OK | lint OK | fmt OK | gut 1583/1583 | M1 171/171 | M2 OMITIDO`;
  `Gate (parcial: weapon): … M1 15/15 | M2 12/12`; `Gate (parcial: pistol): … M1 3/3 | M2 4/4`;
  `Gate (parcial: melee): … M1 3/3 | M2 4/4`; `Gate (parcial: guns): … M1 3/3 | M2 3/3`;
  `Gate (parcial: trap): … M1 10/10 | M2 10/10`. El gate completo con todo M2 lo corre quien integra.


## Golpe con impulso + mapas por temas sobre armas y mecanicas (copia `merge1`, 2026-10-13; pendiente de integrar)

Sobre `9e24065` (armas 6a-6c + arreglos de lava y `ko_stocks` + mecanicas, `Protocol.VERSION` 14): `strike.patch`
(golpe con impulso, freno de borde, recorte aereo, brillo de carga, animacion del golpe, brazos alternos) y
`maps_rest.patch` (catalogo por temas, mapas en datos, rotacion, 11 mapas). **`Protocol.VERSION` = 15.**

- **Marcas del snapshot:** `ARMED` sigue en el bit 5, `INVINCIBLE` en el 6 y `CHARGING` ocupa el 7 (los 8 bits ya
  estan usados). `CHARGING` nunca viaja junto con `ARMED`.
- **Con un arma en la mano:** el arma va siempre en el brazo cercano (no se alternan brazos; al coger o soltar un
  arma la cuenta vuelve al cercano, y el titere sigue la marca `ARMED`); no hay brillo de carga; disparar no
  impulsa. La espada (100 px/s) y la lanza (140 px/s) se impulsan como un golpe y tienen una animacion corta
  (tajo con arco de 24 grados; estocada recta). Alcance medido: espada de 96 a 108 px, lanza de 148 a 167 px
  (lanza / espada = 1.55, el plan pide >= 1.5); `melee_weapons` sigue probando el alcance a 125 px. Numeros en
  `docs/TUNING.md`.
- **El arma en la mano se coloca con la pose que se dibuja:** durante el hit-stop la figura se clava y el arma se
  salia de la mano hasta 90 px con el impulso. Capturas: `.out/shots/scene_weapon_shot_s7_visual.png` (espadazo,
  semilla nueva 7) y `_s4_`, `_s5_`.
- **Armas en los mapas nuevos:** caen donde deben en los 11 mapas (`weapon_drops` semilla 5) y, si se quedan
  quietas sobre una plataforma fantasma o movil que luego se va, el host las despierta y vuelven a caer (antes
  se quedaban flotando).
- **Gates:** `Gate (sin M2): import OK | lint OK | fmt OK | gut 1715/1715 | M1 191/191 | M2 OMITIDO`. Parciales (-Only) en
  verde: punch (M1 6/6, M2 2/2), attack_smoke (3/3, 1/1), hit_pipeline (4/4, 5/5), melee (3/3, 4/4), pistol
  (3/3, 4/4), guns (3/3, 3/3), mech (17/17, 17/17), maps (1/1, 1/1), level (6/6, 1/1), arena (17/17, 10/10),
  decision (6/6, 2/2), ko_stocks (2/2, 5/5), net_sync (1/1, 4/4). Fallaron dos pares que arregla la copia
  `stable` (lectura a destiempo del guion, no tocados): `weapon_pickup/client_throws` ("A: el arma quitada sigue
  en la tabla"; repetido aparte: verde) y `trap_spikes/victim_host` ("dos avisos seguidos a 499 ms (cooldown
  500)"; repetido aparte: el mismo fallo). En `weapon` y `trap` todo lo demas paso (M1 17/17 y 10/10).
### 6d — explosivas: lanzacohetes, lanzagranadas y propulsor (copia `explosives`, 2026-10-13; pendiente de integrar)

Hecho sobre `99ee906` (`main` + armas 6a-6c, `Protocol.VERSION = 14`, **sin subir**: el número lo pone quien
integre). Seis commits `wip(weapons)` (hay que reescribirlos como `feat` al integrar). Números en
`docs/TUNING.md` ("Explosivas (6d)") y mensajes en `docs/PROTOCOL.md` ("6d: proyectiles y explosiones").

- **Qué hay:** tres armas que caen como las demás y se disparan con atacar.
  - **Lanzacohetes** (3 cohetes): cohete recto y rápido que explota al tocar el mundo o a un jugador. Un impacto
    directo son 16 % y un lanzamiento muy fuerte (más del doble que el golpe fuerte). Disparando al suelo que
    pisas sales hacia arriba 113 px (y te llevas 15 %): el salto con cohete.
  - **Lanzagranadas** (5 granadas): la granada sale en arco, **rebota** en suelo y paredes, **atraviesa a los
    jugadores** y explota a los 1.5 s justos de salir (180 ticks), esté donde esté. 16 % en el centro.
  - **Propulsor** (20, automática): dardos que **se pegan** a un jugador o al mundo. Pegado a un jugador lo
    empuja hacia donde iba el dardo durante 1.25 s y luego explota con 2 %. Uno arrastra a quien no se resiste
    137-234 px; dos por debajo lo levantan; cuatro seguidos lo sacan del nivel.
- **La explosión:** daña y empuja a **todos** los que alcanza, también a quien disparó. El daño y el empuje son
  los del centro hasta un radio interior y bajan en línea recta hasta el borde (cohete: 16 % → 6 % a 170 px);
  fuera, nada. Sale por la cadena de golpes del anfitrión (un golpe por jugador), así que el %, las vidas, la
  invencibilidad y el KO son los de cualquier golpe.
- **Quién decide:** el anfitrión. El proyectil no tiene cuerpo ni viaja tick a tick: su camino es una fórmula
  (de dónde salió, con qué velocidad y a qué hora de red), y cada PC lo dibuja con la misma cuenta. El anfitrión
  anuncia cada rebote, cada pegada y cada explosión.
- **Rebotes iguales en todos los PCs:** los choques se buscan en pasos fijos de 1/120 s contados desde el inicio
  de cada tramo, no "cuando le toca el tick" a cada PC. Mismo tramo y misma geometría dan el mismo rebote. El
  cliente lo calcula por adelantado y lo compara con el aviso del anfitrión: en los tres pares de red de la
  granada, **18 rebotes de 18 idénticos** (0.000 px, 0 ms), también con mala red.
- **Piezas nuevas:** `src/weapons/projectile_data.gd` (números del proyectil, dentro del `.tres` del arma),
  `projectile_path.gd` (la trayectoria como cuenta), `explosion.gd` (alcance, daño y dirección),
  `projectile_messages.gd` (bytes), `projectile_authority.gd` (nodo hijo de `WeaponAuthority`: vuelo, choques,
  explosiones, empuje) y `projectile_fx.gd` (dibujo). Datos: `data/weapons/rocket_launcher.tres`,
  `grenade_launcher.tres`, `thruster.tres` (armas 20, 21 y 22). Escenarios `rocket`, `grenade`, `thruster` y
  `explosive_levels` sobre la base `src/debug/explosive_scenario.gd`; tests `test_projectiles.gd` (27) y
  `test_launchers.gd` (19).
- **Tocado en archivos compartidos** (poco y en zonas propias):
  - `protocol.gd`: al final de cada lista, `Request.WEAPON_LAUNCH = 87`, `Event.PROJECTILE_FIRED = 87`,
    `PROJECTILE_BOUNCE = 88`, `PROJECTILE_END = 89`, `PROJECTILE_STUCK = 92` y `HitSource.EXPLOSION = 4`.
    **El 90 y el 91 ya eran de las habilidades**: no se usan; el 93 y el 94 quedan libres.
  - `weapon_authority.gd`: sección nueva "Lanzadores (6d)" detrás de `get_record_for_tests` (`get_projectiles`,
    `_has_trigger`, `_launch`, `host_accept_launch`, `apply_launch_ammo`); una línea en `_ready` (crea el nodo de
    proyectiles), una en `_step_trigger` (el gatillo vale también para un lanzador) y tres en `_fire` (desvío a
    `_launch`); cuatro líneas en la cabecera y una variable. Sin motivos de descarte nuevos.
  - `weapon_data.gd`: campo `projectile` (grupo "Lanzador"), tres dibujos al final de `Look` **con número
    puesto** (20, 21, 22 en la copia; **30, 31, 32 desde la integración** con la segunda tanda de armas de fuego,
    que usa 20-29), la validación del lanzador y `Look.values().has(look)` en vez de `look < Look.size()`.
  - `weapon_view.gd`: los tres dibujos, al final de `build_polygons`, y `_box()`.
  - `content_db.gd`: ids 20, 21 y 22 y sus tres `preload`, al final de las listas.
  - `combat_authority.gd`: tres líneas en `_get_attacker_point` (una explosión viene de su centro, para el escudo).
  - `tools/gate.ps1` y `tools/run_net_pair.ps1`: escenarios, variables de comparación y casos nuevos, al final.
  - **No** se ha tocado `weapon_messages.gd`, `main.tscn`, `stickman.gd` ni `hud.gd`.
- **Capturas** (`.out/shots/`, con ventana): `explosives_rocket_flight.png` (el lanzacohetes al hombro y el
  cohete a punto de dar), `explosives_rocket_explosion_v1.png` (el primer destello, más grande: se bajó),
  `explosives_grenade_flight.png` (lanzagranadas y granada botando), `explosives_grenade_explosion.png` (el
  destello tal como queda: un disco claro pequeño y un anillo fino hasta el radio),
  `explosives_thruster_stuck.png` y `explosives_thruster_stack.png` (dardos con su llama, pegados a la víctima).
  Una captura tomada en plena mecha para el proceso ~117 ms y esa corrida mide 174 ticks en vez de 180: es la
  captura, no el juego (sin `-ShotTick` en la mecha, 180 siempre).
- **Decisiones tomadas sin ti, por si quieres otras:**
  - *El escudo para una explosión si mira hacia su centro* (bloqueada: ni daño ni empuje, sin castigo para
    nadie); de espaldas entra entera. Una explosión no se devuelve.
  - *Una pared tapa la explosión:* si entre el centro y la cabeza, el pecho y la cadera de alguien hay mundo
    sólido, no recibe nada. Las plataformas atravesables no tapan (como con las balas).
  - *Las plataformas atravesables paran un proyectil solo si le cae encima* (como a un jugador): desde abajo o
    de lado las cruza. Así se puede saltar con cohete sobre una plataforma. Las balas siguen cruzándolas siempre.
  - *A quien disparó, su propia explosión no se la acredita nadie:* si se mata solo, es un KO sin autor.
  - *Las explosiones rompen las cajas:* cohete y granada, de un golpe (20 de aguante); el propulsor quita 3.
    Una granada posada sobre una caja cae cuando la caja se rompe.
  - *El cohete no toca a quien lo dispara* (la explosión sí). *La granada no toca a nadie*: solo la mecha.
  - *El salto con cohete deja aturdido 0.8 s* (es un golpe como otro cualquiera): sales volando sin control.
    Se puede acortar el aturdimiento de los golpes a uno mismo si quieres que sirva para moverse.
  - *Propulsor:* 800 px/s² durante 1.25 s. Con 1600 uno solo sacaba del nivel a un jugador quieto. Con 800, uno
    por debajo no te levanta (hacen falta dos) y corriendo en contra se aguanta.
  - *Sin retroceso al tirador* en ninguna de las tres (el original lo tiene en el RPG). Los proyectiles y las
    explosiones **no** empujan las armas sueltas.
  - *Caen menos que las demás:* peso 0.5 el lanzacohetes y 0.7 las otras dos (las demás, 1).
- **Sin hacer o sin probar:**
  - El propulsor **no se pega a las armas sueltas** (en el original las empuja); sí al mundo y a las cajas.
  - Un cliente no ve que un cohete o un dardo toca a un jugador hasta que llega el aviso: con 60 ms de retraso el
    cohete dibujado se pasa hasta 86 px antes de desaparecer y explotar en su sitio.
  - El proyectil toca a los jugadores con un rayo fino por su centro (como una bala), no con su grosor.
  - Sin sonidos propios (reutiliza disparo, golpe fuerte y aterrizaje) y sin sacudida de cámara propia.
  - Nadie lo ha jugado: todo por guion y por 127.0.0.1. Radios, velocidades y empujes son a ojo.
- **Gate** (sobre `e8b972a`, `-Jobs 2`, cada uno con el candado `_heavy`):
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1629/1629 | M1 185/185 | M2 OMITIDO`;
  `Gate (parcial: rocket): import OK | lint OK | fmt OK | gut OMITIDO | M1 3/3 | M2 3/3`;
  `Gate (parcial: grenade): … | M1 3/3 | M2 3/3`; `Gate (parcial: thruster): … | M1 3/3 | M2 3/3`;
  `Gate (parcial: explosive_levels): … | M1 5/5 | M2 1/1`. Y lo de antes, para ver que no se rompe:
  `Gate (parcial: pistol): … | M1 3/3 | M2 4/4`; `Gate (parcial: guns): … | M1 3/3 | M2 3/3`;
  `Gate (parcial: weapon): … | M1 15/15 | M2 12/12` **a la segunda**: la primera dio
  `FAIL en M2 weapon_pickup/client_throws` (solo en el cliente, paso A: "el arma no la lleva ninguno de los dos"
  y "el arma quitada sigue en la tabla"; los registros de los dos procesos eran idénticos). Ese paso comprueba la
  tabla de armas del cliente en el mismo ms de red (+2700 y +3000) en que el anfitrión quita un arma y suelta la
  siguiente, sin margen: con el reloj del cliente unos ms por detrás del anfitrión, el aviso llega "antes de
  hora". Es del guion de 6a2, no de las explosivas; no se ha tocado. El gate completo con todo M2 lo corre quien
  integra.
  Antes de eso, los 10 pares sueltos: 9 en verde y `thruster/client_shoots` en rojo por cómo medía el guion lo que
  sube la víctima (solo mientras ese proceso veía pegados los propulsores; al títere se le ve ~130 ms tarde):
  arreglada la medida en `e8b972a`, sin tocar el umbral de 150 px.
## Armas de fuego, segunda tanda (copia `guns2`, 2026-10-13; pendiente de integrar)

Pedido: las armas de fuego del original que faltaban, recreadas en funcionalidad (sin arte ni assets; nombres propios),
sobre el marco de disparo instantaneo de 6a-6c. Hechas en `stick-brawl-wt\guns2` sobre `99ee906` (`Protocol.VERSION` = 14,
sin subir). Ids de arma 10 a 19; mensajes 95 a 99 (solo se uso el 95). Numeros y tabla "original -> nuestro" en
`docs/TUNING.md` ("Armas de fuego, segunda tanda"); cambios de red en `docs/PROTOCOL.md`.

| Arma (id) | Que hace | Hecha |
|---|---|---|
| Revolver (10) | 6 balas de 8.5 %, 8 ticks, retroceso de punteria alto | si |
| Desert Eagle (11) | 15 balas de 17.0 %, mucho empuje | si |
| AK-47 (12) | 30 balas de 5.5 %, automatica, 14 ticks | si |
| M1 (13) | 8 balas de 9.5 %, 6 ticks, precisa | si |
| Escopeta militar (14) | 10 cartuchos de 5 perdigones de 1.5 %, abanico de 8 grados, poco retroceso | si |
| M16 (15) | 90 balas de 3.5 %, rafaga de 3 por pulsacion, el host valida la rafaga | si |
| Pistola dorada (16, rara) | municion infinita (INF en el HUD) y bala explosiva diminuta (3.0 % a 70 px) | si |
| Minigun (17) | 200 balas de 3.0 %, 30/s, imprecisa, cada bala empuja al tirador: vuela apuntando abajo | si |
| Laser (18) | 60 balas de 2.5 %, bkb 110: lanza lejos; empuja el arma suelta que cruza | si |
| Bouncer (19) | 30 balas de 8.5 %, rebota 6 veces; la trayectoria la recalcula el host; puede dar al tirador | si |

- **Todo con datos** salvo lo que pidio codigo: `WeaponData` gana campos (`burst_*`, `infinite_ammo`, `inaccuracy_degrees`,
  `recoil_thrust*`, `bounces`, `blast_*`, `object_push`) con su validacion (`test_guns2.gd`); `Look` del 20 al 29
  (valores explicitos para no chocar con otros tramos; `validate` ya no usa `Look.size()`); las siluetas estan en
  `GunLooks` (`WeaponView.build_polygons` le pasa los looks que no conoce); `GunHost` (rafaga y explosion en el host),
  `BulletPath` (recorrido con rebotes, sin estado y sin azar). `Stickman.apply_thrust` (empuje del retroceso sin giro
  ni aturdimiento, distinto de `apply_knockback`).
- **Red** (sin subir la version; el numero lo pone quien integre): campo "orden" de `WEAPON_FIRE` con la marca b15 para
  la bala de rafaga; `WEAPON_SHOT` con la marca b3 y los puntos del recorrido (30 + 8n bytes); evento nuevo
  `WEAPON_WAKE` (95, 10 bytes). Los mensajes de antes no cambian de tamano ni de significado. `Discard.BURST` nuevo.
- **Escenario `guns2`** (M1: semillas 1, 2 y 3; M2: `host_shoots`, `client_shoots`, `lag`; semillas 101 a 111 son
  capturas, no van al gate): % exacto por bala, municion, cadencia, rafagas, explosion, vuelo de la minigun, lanzamiento
  del laser, arma empujada, 6 rebotes, bala que da al tirador y peticiones falsas (`BURST:3 FIRE_RATE:1 VICTIM_FAR:2
  BLOCKED:1`). Captura de las diez en fila: `.out\shots\scene_guns2_s101_visual.png` (copia `guns2`).
- **Arreglado por el camino**: nada que ya existiera estaba roto. Cuidado al integrar con `explosives` y `director`:
  los sitios compartidos son `weapon_data.gd` (enum `Look`, campos nuevos y `validate`), `content_db.gd` (listas al
  final), `weapon_authority.gd` (enum `Discard` al final, `_fire`, `_fire_pellet`, `_find_fire_problem`,
  `_host_handle_fire`, `_apply_shot`, `_apply_wake`, dos `class` al final), `weapon_messages.gd`, `loose_weapon.gd`
  (`host_wake`, `reopen`, `Track.reopen`), `protocol.gd` (`Event.WEAPON_WAKE` = 95), `stickman.gd` (`apply_thrust`),
  `weapon_view.gd` (un caso `_:` al final de `build_polygons`) y `ammo_hud.gd`.
- **Pistola dorada y laser**: la explosion y el empuje a objetos son calculos del host propios (no usan el lanzacohetes ni
  las explosiones de `explosives`). Si `explosives` integra explosiones, quiza convenga que la dorada las use.
- **Decisiones para Erick**: la recortada (5 perdigones muy abiertos y 10 disparos en el original; 6, 18 grados y 6 en el
  nuestro), el retroceso de punteria (solo se ve; imprecision fija como aproximacion), balas que siguen vivas en la ronda
  siguiente (Bouncer, no hecho), si la rafaga del M16 debe ser automatica al mantener, los pesos de aparicion y que la
  explosion de la dorada alcance al propio tirador. Detalle en `docs/TUNING.md`.

## Integración de las armas: explosivas + armas de fuego (segunda tanda) + director (copia `merge2`, 2026-10-13; pendiente de integrar)

**Rehecho sobre `c0c79b9`** (`main` con mecánicas de mapa, golpe con impulso, mapas por temas y armas sin apoyo;
`git rebase --onto c0c79b9 06f10e5`): sin conflictos de texto; solo faltaban dos comas en `tools/gate.ps1` (tras
`maps_smoke` y `mech_crusher/victim_host_late`). **`Protocol.VERSION` = 16.** Lo único que se pisaba de verdad eran
los dos "despertares" de un arma quieta: el de `main` (sin apoyo: el host la vuelve a soltar con un `WEAPON_DROPPED`
sin dueño) y el de `guns2` (el láser la empuja: `Event.WEAPON_WAKE` 95, `LooseWeapon.host_wake` y `reopen`). Se deja
**uno solo, el de `main`**: el empujón del láser es ahora un `WEAPON_DROPPED` sin dueño desde donde está el arma, con
su velocidad más el empujón (`_host_push_loose_weapon`). Fuera `WEAPON_WAKE`, `encode/decode_wake`, `_apply_wake`,
`host_wake`, `reopen` y sus dos tests; test nuevo `test_a_pushed_weapon_wakes_the_same_way_and_rests_again`. Al
pararse, un arma empujada vuelve a mirar su apoyo como cualquiera. Efecto visible: el empujón del láser a una pistola
suelta en `weapon_mix` pasa de 135-140 px a unos 219 px (ahora sale con su velocidad más el empujón y sin la
espera de `host_wake`); `guns2` semilla 1 sigue pidiendo ≥ 80 px y pasa.

`weapon_drops` semilla 6 (nueva): la 5 (los 11 mapas del catálogo, ningún arma quieta flotando) soltando las 19
armas por turno, cada una con su margen a los bordes. 132 armas, 15 despertadas por falta de apoyo, la más lenta
quieta a los 266 ticks, ninguna flotando más de 12 ticks. La semilla 5 (solo pistolas) no cambia.

- **Gate sobre `629691c`** (`-Jobs 2`, cada corrida con el candado `_heavy`):
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1825/1825 | M1 229/229 | M2 OMITIDO`. Por `-Only` (M1 y M2):
  `rocket` 3/3 y 3/3; `grenade` 3/3 y 3/3; `thruster` 3/3 y 3/3 (la primera vez FAIL en M2
  `thruster/client_shoots`: en T4 el cuarto propulsor llegó tarde, la víctima ya iba fuera y se salió del nivel;
  repetido con el candado, pasa); `explosive_levels` 5/5 y 1/1; `guns` 6/6 y 6/6; `pistol` 3/3 y 4/4; `weapon`
  20/20 y 13/13; `melee` 3/3 y 4/4; `director` 18/18 y 2/2; `decision` 6/6 y 2/2; `trap` 10/10 y 11/11; `maps` 1/1
  y 1/1; `mech` 17/17 y 17/17; `punch` 6/6 y 2/2. (Las líneas de gate de más abajo son del árbol anterior, sobre
  `06f10e5`.)

Los tres tramos se hicieron a la vez sobre `99ee906` y chocaban entre sí. Aquí se juntan sobre `06f10e5` (`main` con
6a-6c y los arreglos de `trap_lava`/`ko_stocks`), en este orden: explosivas (`a642b25`), armas de fuego
(`f5da5d3`), director (`6f06776`), y encima cuatro arreglos. `Protocol.VERSION` sigue en 14, sin subir.

- **Conflictos y cómo quedan:**
  - `WeaponData.Look`: las diez armas de fuego conservan 20-29 (sus `.tres` no cambian); las tres explosivas pasan
    de 20-22 a **30-32** (`look` de sus tres `.tres`). Los ids de arma no cambian (fuego 10-19, explosivas 20-22).
    Los dos tramos habían cambiado la validación de `look` del mismo modo (`Look.values().has(look)`).
  - `weapon_authority.gd`: en `_fire`, primero el empuje de retroceso de la segunda tanda (`recoil_thrust`) y
    después el desvío a `_launch` de los lanzadores, antes del bucle de perdigones; `_ready` crea los dos nodos
    (`ProjectileAuthority` y `WeaponDirectorNode`); las variables de los dos tramos.
  - `weapon_view.gd`: las tres ramas de las explosivas van antes del comodín `_:` que delega en `GunLooks`.
  - `weapon_data.gd`: los dos grupos de campos ("Lanzador" y "Mecánicas de la segunda tanda").
  - `content_db.gd`, `protocol.gd`: las dos listas, en orden de id. Mensajes: 87-89 y 92 de las explosivas, 95 de
    la segunda tanda (`WEAPON_WAKE`, quitado al rehacerlo sobre `c0c79b9`: ver abajo); `HitSource.EXPLOSION` = 4.
  - `tools/gate.ps1`: faltaban las comas tras las últimas entradas de `explosive_levels` y `guns2` (git juntó las
    listas sin ellas). `tools/run_net_pair.ps1` entró sin conflictos; los dos scripts se analizan sin errores.
- **Peso de aparición:** ya era un solo campo y un solo mecanismo (`WeaponData.spawn_weight` y
  `WeaponSpawner.pick_weapon`): los dos tramos lo usaron igual. En modo Azar el sorteo usa esos pesos (test
  `test_random_mode_draws_by_spawn_weight_over_all_the_weapons`: 20 000 sorteos, cada arma dentro del 20 % de lo
  que le toca) y la semilla 1 de `director` emula el sorteo antiguo con las 19 armas y coincide.
- **Director con las 19 armas** (`weapon_profile.gd`): el alcance de un lanzador sale de su proyectil (lo que vuela
  hasta su mecha o su tiro en arco más largo, lo menor), ya no el valor por defecto de 600 px; el golpe cuenta las
  balas de una ráfaga (M16) y la explosión de la bala (pistola dorada); la fuerza cuenta el empuje de un proyectil
  pegado (propulsor: 800 px/s² × 1.25 s / 1000 = +1). Las seis armas de antes dan el mismo perfil.
  `sc_director`: la cuenta a mano (`EXPECTED`) se hizo con las seis armas de entonces; esas semillas (2-8, 101,
  102) eligen ahora solo entre esas seis (`WeaponDirectorNode.weapon_pool`) y siguen dando lo calculado. Semillas
  nuevas 12-18: los mismos siete modos con las 19 armas (sin cuenta a mano; sí todo lo demás). **Coste de una
  decisión: 2.0-2.3 ms con 6 armas y 3.2-4.6 ms con 19** (límite 12 ms, sin tocar). Con las 19, en la situación del
  escenario, Bayes y Laplace eligen el lanzagranadas, Wald/Hurwicz/Savage la escopeta y Maximax/Posibilidad la
  Desert Eagle, siempre "lejos de todos" (no comprobado aparte).
- **Pistola dorada:** su explosión diminuta usa ya `Explosion` (la de los proyectiles). Lo que mide `guns2` no
  cambia (3.0 % junto a la víctima y al propio tirador, dos golpes). Cambia, sin que lo mida ningún escenario: origen
  `EXPLOSION` en vez de `SHOT` (antes un escudo hacia el tirador respondía `REFLECTED` y no volvía ninguna bala;
  ahora la para un escudo hacia el punto), la distancia al punto más cercano del cuerpo (antes, a la cadera) y una
  pared la tapa.
- **Lo que se cruza entre tramos** (escenario nuevo `weapon_mix`, semillas 1 y 2; nada nuevo implementado): el láser
  empuja una pistola suelta (135-140 px) pero no una granada posada, que explota a su hora en su sitio (los
  proyectiles no tienen cuerpo); las balas del Bouncer atraviesan un cohete en vuelo, que sigue; una explosión no
  mueve un arma suelta; un dardo del propulsor atraviesa un arma suelta y se pega al suelo de detrás. Sin errores.
  Queda igual que antes: un arma posada sobre una caja que una explosión rompe se queda flotando (no se despierta).

| Id | Arma | `Look` | Peso | Tipo |
|---|---|---|---|---|
| 1 | Pistola | 0 | 1.0 | fuego |
| 2 | Espada | 1 | 1.0 | cuerpo a cuerpo |
| 3 | Lanza | 2 | 1.0 | cuerpo a cuerpo |
| 4 | Uzi | 3 | 1.0 | fuego |
| 5 | Escopeta | 4 | 1.0 | fuego |
| 6 | Sniper | 5 | 1.0 | fuego |
| 10 | Revólver | 20 | 0.8 | fuego |
| 11 | Desert Eagle | 21 | 0.8 | fuego |
| 12 | AK-47 | 22 | 1.0 | fuego |
| 13 | M1 | 23 | 0.9 | fuego |
| 14 | Escopeta militar | 25 | 0.9 | fuego |
| 15 | M16 | 24 | 0.7 | fuego (ráfaga de 3) |
| 16 | Pistola dorada | 26 | 0.25 | fuego (munición infinita, bala explosiva) |
| 17 | Minigun | 27 | 0.5 | fuego |
| 18 | Láser | 28 | 0.5 | fuego (empuja armas sueltas) |
| 19 | Bouncer | 29 | 0.7 | fuego (la bala rebota) |
| 20 | Lanzacohetes | 30 | 0.5 | lanzador |
| 21 | Lanzagranadas | 31 | 0.7 | lanzador |
| 22 | Propulsor | 32 | 0.7 | lanzador |

- **Gate** (sobre `1c6d7c3`, `-Jobs 2`, cada uno con el candado `_heavy`):
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1693/1693 | M1 208/208 | M2 OMITIDO`; por `-Only`: `rocket` M1 3/3
  M2 3/3; `grenade` 3/3 y 3/3; `thruster` 3/3 y 3/3; `explosive_levels` 5/5 y 1/1; `guns` (incluye `guns2`) 6/6 y
  6/6; `pistol` 3/3 y 4/4; `weapon` 17/17 y 12/12; `melee` 3/3 y 4/4; `director` 18/18 y 2/2; `decision` 6/6 y 2/2.
  **`trap`: M1 10/10 y FAIL en M2 `trap_spikes/victim_host`, dos veces seguidas** ("dos avisos seguidos a 492 ms" y
  "a 491 ms (cooldown 500)"); `trap_spikes/victim_client` falla igual (492 ms) y los otros 9 pares de trampas pasan.
  No es de las armas: ni el código de las trampas ni sus escenarios cambian respecto a `06f10e5`, y el anfitrión
  acepta los avisos separados 501-514 ms (siempre por encima del cooldown). Lo que baja de 500 es la medida del
  guion: `TrapScenario` apunta la hora de cada aviso en su `step` siguiente, con el reloj de la máquina, y algunos
  avisos se apuntan 12-15 ms tarde (pasa también en `06f10e5`: allí, en la corrida de prueba, los huecos salieron
  500 y 500 justos). El umbral (`gap >= cooldown`) no tiene margen por abajo. No se ha tocado.

## Tests en cuarentena

Ninguno.

## Pendiente de Erick

Ver la sección del mismo nombre al principio de este archivo.

## Pase de animación: cuerpo vivo (copia `motion`, 2026-10-12; pendiente de integrar)

Pedido de Erick (2026-10-12): que los stickmen se vean "tan bonitos, bien animados y gelatinosos como en el
original" también de pie y corriendo, no solo cuando les pegan. Hecho en la copia `motion` sobre `main`
`1ae7521`, en tres commits `wip(feel)` (hay que reescribirlos como `feat` al integrar). Todos los números, en
`docs/TUNING.md`, sección "Cuerpo vivo".

- **Qué se ve ahora.** De pie: rodillas flexionadas, la cadera sube y baja 2 px cada 1.8 s (respira), los brazos
  y la cabeza se mecen despacio y cada jugador va a su ritmo. Corriendo: el torso se inclina hacia delante
  según la velocidad (24° a fondo, antes 10° fijos; a medio mando, el 63 %). Al soltar el mando: se echa atrás
  18° mientras derrapa y vuelve despacio. Saltando: sale estirado, se recoge al pasar por lo más alto, vuelve
  a bajar las piernas para caer y al aterrizar se aplasta un momento (la cadera cede 18 px, antes 14).
  Tiras para comparar: `.out\shots\motion\before_s1.png` y `after_s1.png` (y `_s101`, `_s102`, `_s103` de cerca).
- **Qué no cambia.** Velocidad de carrera, frenada, altura y tiempo de salto: medidos antes y después (tabla
  "Sensación de control" de `docs/TUNING.md`). Diferencias: la cadera recorre lo mismo corriendo (660 px en
  1.7 s) y se para 0.7-0.9 px más lejos; el salto dura los mismos 156 ticks y el centro de masas sube los mismos
  207.2 px, pero la cadera sube 1.3 px más (201.9 en vez de 200.6) porque el cuerpo va menos encogido arriba.
  Combate, dibujo y red, sin tocar: no viaja nada nuevo y `Protocol.VERSION` sigue en 12.
- **De paso se arregló que el stickman resbalara parado**: sin tocar el mando se iba 10 px cada 5 s (el freno
  solo controla velocidad). Ahora 0.8 px, con un "ancla de reposo" floja en `Balance`.
- **Blandura de base**: el pecho y la cabeza van siempre un poco blandos (0.3; 0.4 en el aire, donde también
  los brazos). Es poca: lo que más se nota del pase son las poses, no esto.

### Código

- Nuevo `src/stickman/pose_motion.gd` (`PoseMotion`): recibe la pose de `Locomotion` y devuelve la pose
  objetivo del tick y lo que baja la cadera. Sin fuerzas, sin azar (las ondas salen del número de tick).
- `src/stickman/stickman.gd`: llama a `PoseMotion` después de `Locomotion`, le avisa del aterrizaje (junto a
  `land_softness`), pasa la altura a `Balance` y la blandura de base a `Muscles`, y suelta el ancla al
  teletransportarse y mientras ataca. **No se tocó `attack_controller.gd` ni el código de ataque**; lo único
  junto a esa zona son 8 líneas en `_physics_process`, alrededor de la llamada a `_update_attack` (guardar la
  pose de antes y, si el ataque la cambió estando de pie, decírselo a `PoseMotion`).
- `src/stickman/balance.gd`: `height_offset` (la altura de la cadera de este tick), ancla de reposo
  (`_update_anchor`, `release_anchor`, `compute_anchor`) y un parámetro opcional más en `compute_lift`.
- `src/stickman/muscles.gd`: `base_softness` y `base_segments` (cada segmento usa la mayor de las dos blanduras).
- `src/stickman/stickman_config.gd` y `data/stickman_config.tres`: grupo "Cuerpo vivo" (5 poses y 25 valores)
  y 4 valores del ancla en "Equilibrio"; `validate()` los comprueba.
- Escenario M1 `motion` (3 semillas en `tools/gate.ps1`; las 101-103 son solo para capturas) y
  `tests/unit/test_pose_motion.gd` (26 tests).
- `PoseLibrary.STAND`, `JUMP_RISE` y `FALL` siguen existiendo: `STAND` es la pose de quien no lleva jugador y
  del aturdido; las otras dos ya solo las usan `Locomotion` (como base que `PoseMotion` sustituye), el
  pisotón (`FALL`) y las pruebas.

### Comprobación (2026-10-12, sobre el árbol de `235ebfa`)

- `gate.ps1 -SkipM2 -Jobs 2`: `Gate (sin M2): import OK | lint OK | fmt OK | gut 1074/1074 | M1 129/129 | M2 OMITIDO`
  (1048 tests de antes + 26; 126 corridas M1 de antes + 3 de `motion`). **No es un gate completo.**
- Pares de red que comparan poses o movimiento (cada uno con el candado `_heavy`):
  `Gate (parcial: net_sync): import OK | lint OK | fmt OK | gut OMITIDO | M1 1/1 | M2 4/4`,
  `Gate (parcial: knockback_net): … | M1 1/1 | M2 2/2`, `Gate (parcial: attack_smoke): … | M1 3/3 | M2 1/1`,
  `Gate (parcial: ability_blink): … | M1 3/3 | M2 2/2` y `Gate (parcial: net_play): … | M1 1/1 | M2 3/3`.
- El gate completo (los 61 pares de M2) lo corre quien integra.

### Lo que Erick tiene que juzgar jugando (nadie lo ha visto en movimiento: solo tiras de siluetas)

- **¿Se nota lo bastante en reposo?** La respiración son 2.5 px y los brazos ±8°. Se puede subir hasta que la
  cadera baje 4 px (el límite de "de pie" de las pruebas son 5). El torso, en cambio, casi no se mueve de pie:
  dos umbrales lo impiden (ver abajo).
- **La inclinación al correr (24°) y al frenar (16° de objetivo, 18° medidos).** Son a ojo; el tope de las
  pruebas son 34°.
- **La pose de reposo**: los dos pies quedan algo por detrás de la cadera (donde los pone la pose de ataque,
  para que atacar de pie no los mueva). Con las piernas más abiertas se ve mejor, pero no se midió entero.
- **Recogerse en el salto**: va después del ápice para no cambiar a qué plataformas se llega. Si se quiere el
  recogido arriba del todo (más vistoso), la cadera sube 3.6 px más y los pies unos 10.
- **Anticipación antes de saltar: no hay.** Agacharse antes de despegar retrasa el salto (lo que no se podía
  tocar). Si Erick acepta 3-4 ticks de retraso (0.03 s), se añade.
- **Los brazos al correr** ya braceaban mucho (1.5 rad de recorrido; ahora 1.7): no se han ablandado más.

### Umbrales que limitaron el aspecto (no se tocó ninguno; decide Erick)

- `jelly`, "quien golpea echa el pecho atrás ≥ 0.066 rad", medido respecto a la vertical: impide que el torso
  se incline o respire de pie (con 3° de inclinación en reposo daba 0.014). Hoy 0.073-0.074. Propuesta: medirlo
  respecto a la pose de reposo.
- `knockback_sweep` y `jelly`, "pecho ≤ 0.15 rad en un flinch" (hoy 0.112-0.118): lo mismo.
- `jelly`, "el flinch mueve el antebrazo ≥ 0.25 rad": con los brazos también blandos de base daba 0.20-0.34
  (la blandura los tensa). Por eso en el suelo los brazos no llevan blandura de base.
- `run`, "el muslo va ≥ 0.33 rad hacia delante" y la frenada de 21 ticks: con los brazos blandos de base al
  correr, 0.34-0.35 rad y 23-25 ticks. Por eso tampoco corriendo.
- `jump`/`jelly`/`stand`, "cadera a ≤ 5 px de su altura": limita la respiración y el aplastamiento sostenido.

### Sin resolver o sin probar

- Nadie lo ha jugado. En red solo está comprobado que el títere reproduce el movimiento de reposo (escenario
  `motion`: la pose pasada por el códec se mueve lo mismo, x1.04 la cadera y x1.00 el brazo) y los pares de red
  de la lista de abajo; no se ha mirado un títere con latencia real.
- El escenario `motion` solo mide un salto entero desde el suelo. Un salto corto o una caída desde una
  plataforma baja aterriza con las piernas a medio recoger; no se ha medido.
- **`fx_showcase` (semilla 1) pasa o falla por suerte** con cualquier cambio de movimiento: el golpe de prueba
  del tick 2000 puede pillar al jugador 0 junto al borde y sacarlo del nivel (detalle en `docs/TUNING.md`,
  "Conflictos"). Aquí pasa; al integrar con otros tramos puede volver a salir.
- El ancla de reposo sobre algo que se mueve: ya hay plataformas móviles y el ancla viaja con ellas (ver
  "Mecanicas de mapa, primera tanda", al final).
- En `jelly`, quien se levanta de un golpe al 60 % acaba a 16 px de donde estaba al pasársele el aturdimiento
  (antes 6-7; límite 60). No se ha buscado la causa.

## Mecanicas de mapa, primera tanda (copia `mech`, 2026-10-13; sobre `c52f1fe`, pendiente de integrar)

Hecha en una copia de trabajo aparte, sobre `c52f1fe` (`main` + teoria de decisiones + trampas de la Fase 8,
`Protocol.VERSION` 13). Son las mecanicas **cinematicas** de los mapas del original: piezas del nivel que se
mueven solas, sin objetos fisicos sueltos (esos van en otra tanda, despues de las armas). **No hay mapas
nuevos ni se ha tocado ninguno de los 5 niveles**: cada pieza es un componente que un nivel coloca las veces
que quiera con sus parametros, y todas estan puestas en un nivel de prueba aparte. Un commit `wip(levels): ...`
por mecanica (el primero trae el marco). **`Protocol.VERSION` no se ha tocado**: hay que subirlo al integrar
(un evento nuevo, el 140). Los numeros estan en `docs/TUNING.md` ("Mecanicas de mapa") y el cable en
`docs/PROTOCOL.md` ("Mecanicas de mapa, primera tanda").

Comprobado en la copia (2026-10-13, con el codigo del commit `3298da8`): `Gate (sin M2): import OK | lint OK |
fmt OK | gut 1527/1527 | M1 167/167 | M2 OMITIDO` y `Gate (parcial: mech): import OK | lint OK | fmt OK | gut
OMITIDO | M1 17/17 | M2 16/16`. **El gate completo (todos los pares de red de antes con el cambio de
`Balance` y de `PuppetDriver` dentro) no se ha corrido aqui**: toca al integrar.

- **Como se coloca una pieza.** Igual que una trampa: un `HazardAnchor` en la escena del nivel con su tipo,
  su rectangulo y, si se quiere, un recurso de datos en `params` (nuevo: recorrido, periodo, fase, velocidad,
  tiempos...). `TrapAuthority` crea la pieza al cargar el nivel. Tipos nuevos: `PLATFORM`, `CONVEYOR`, `GHOST`,
  `CRUSHER`, `PILLAR`, `SWEEP_LASER`, `PENDULUM`. El codigo esta en `src/levels/mechanics/`.
- **Nivel de prueba.** `src/levels/level_mech.tscn` ("Mecanicas (prueba)", `LevelLoader.LEVEL_MECH` = 200): un
  suelo largo con las nueve piezas una al lado de otra. No esta en la lista de niveles (ni selector ni
  rotacion). Para probarlo a mano: `play.cmd --quick --level=200` (sin ejecutar: se deduce de como lee `Main`
  ese argumento), o las capturas de abajo.
- **El marco (lo dificil).** Un ragdoll de pie en una plataforma no viajaba con ella: se sostiene con fuerzas
  que frenan contra el mundo, no por rozamiento. Ahora `Balance` trabaja en el sistema de referencia del suelo
  que pisa (`MechSurface`: velocidad del suelo en cada punto), el salto suma la velocidad del suelo, la
  animacion mira la velocidad relativa y, en cuesta, el cuerpo resbala. Sobre suelo fijo no cambia nada. Los
  cuerpos que se mueven son `AnimatableBody2D` con `sync_to_physics` (lo unico que arrastra bien con Rapier:
  sonda `mech_probe`), que siguen el reloj de la ronda tick a tick. Los titeres que van subidos se desplazan
  lo que la pieza se ha movido desde la hora de su pose (si no, se verian flotando o hundidos).
- **Plataforma movil y ascensor.** Van y vienen entre dos puntos (un coseno: frenan en los extremos).
  Atravesables por defecto. Quien esta encima viaja con ellas, corre y salta.
- **Plataforma giratoria.** La misma pieza con giro. Solida. Con poca inclinacion se va de pie girando con
  ella; pasados 28 grados se empieza a resbalar y a 46 ya no se agarra nada: se cae.
- **Cinta transportadora.** Arrastra a 140 px/s a quien esta encima. Correr en contra cuesta; a favor, se
  vuela.
- **Plataforma fantasma.** Color crema. 2.6 s firme, 0.9 s parpadeando (aun sostiene) y 1.5 s fuera: quien
  estaba encima cae. Al volver no expulsa a quien este en su hueco.
- **Paredes que aplastan.** Dos bloques con dientes que se cierran de golpe cada 4.55 s, tras 0.8 s de aviso
  (los dientes parpadean en rojo). A quien pillan: 30 % y lanzado hacia arriba. No matan. Cerradas dejan un
  hueco de 120 px (el dano es de la trampa, no del choque: dos cuerpos que se tocaran romperian el ragdoll).
- **Pilar que se hunde.** Baja a 70 px/s mientras hay alguien encima (hasta 140 px) y sube a 50 px/s cuando
  no. **Es la unica pieza que no sale solo del reloj**: lo decide el anfitrion y lo anuncia (evento
  `MECH_STATE` = 140) con el punto y la hora desde los que baja o sube; entre anuncio y anuncio cada PC lo
  mueve por su cuenta.
- **Laser de barrido.** Un rayo siempre encendido que va y viene como un limpiaparabrisas: 10 % y empujon
  hacia donde barre.
- **Bola de pinchos en pendulo.** 20 % y lanzado hacia donde va la bola. No es solida.

### Lo medido (mecanicas)

En local (`tools\run_scene.ps1 -Scenario mech_...`, 2 semillas cada uno):

| Escenario | Lo que da |
|---|---|
| `mech_probe` | caja suelta sobre una plataforma: 0.03 px de arrastre con `AnimatableBody2D` + `sync_to_physics`; 1.57 sin `sync`; 13.7 recolocando un `StaticBody2D` con velocidad; sin velocidad se cae. Cinta: 120 px/s con `StaticBody2D`, 0 con `AnimatableBody2D` |
| `mech_platform` | quieto en la que va y viene (188 px/s): **2.5 px de arrastre**, cadera a 2.8 px de su altura, 0 ticks sin suelo. En el ascensor: 0.7 px y 2.7 px. Corre 65 px en 20 ticks y sigue encima; salta 201 px y vuelve a caer encima. Separacion de articulaciones 0.27 px. (Sin el marco: 242 px de arrastre y se cae) |
| `mech_spin` | con +-22 grados sigue de pie: 2.9 px de deslizamiento en el centro, 4.1 px cerca de la punta. A 60 grados ya ha resbalado 65 px y caido; acaba de pie en el suelo. Separacion 1.07 px |
| `mech_belt` | la cinta se lo lleva a 139.7 px/s (va a 140); en contra corre a -233 px/s, a favor a 518 |
| `mech_ghost` | aguanta el aviso entero; cae 17 ms despues de desaparecer; reaparece con el jugador dentro y no lo expulsa (separacion 0.13 px); se atraviesa saltando |
| `mech_crusher` | +30.0 % exactos, sale a 733.8 px/s a 80 grados; un golpe por cierre; la pared empuja 80 px a quien esta junto a ella; separacion 0.18 px |
| `mech_pillar` | el anfitrion anuncia cada cambio 9 ms despues del retardo (150 ms al subirse, 400 al irse); baja con el jugador encima hasta 140.0 px; a medio subir vuelve a bajar; 4 cambios |
| `mech_sweep` | +10.0 % a la ida (519.5 px/s hacia fuera) y +10.0 % a la vuelta (hacia dentro); bajo el emisor, un golpe por pasada |
| `mech_pendulum` | +20.0 % exactos, sale a 619.3 px/s a 35 grados hacia donde iba la bola; bajo el eje, un golpe por pasada |

En red (dos procesos en 127.0.0.1, el jugador que se sube o la victima en el anfitrion y en el cliente;
`tools\gate.ps1 -Only mech`, 16 pares): **la misma posicion de cada pieza a la misma hora de red en los dos
procesos** (la huella de las marcas, `mech_marks`, sale identica en los 16), y los cuerpos estan donde dice su
funcion (0.0 px) con 9-10 ms de retraso sobre la hora de red (16 ms el peor).

| Par | Lo que da |
|---|---|
| `mech_platform` | quien va subido: 2.5 px de arrastre y 0 ticks sin suelo tambien en el cliente. **Su titere, en el otro proceso, se ve encima**: baila 4.8 px de lado como mucho en la que va y viene (el de verdad, 3.4) y en el ascensor queda a 5.2 px de su altura como mucho (el de verdad, 2.5). Sin el ajuste de los titeres serian hasta 19 px |
| `mech_spin` | el titere se ve en el mismo punto de la plataforma: 2.4-3.6 px de deslizamiento (el de verdad, 2.9-4.1) |
| `mech_belt` | el titere viaja a 138.7-139.7 px/s (la cinta va a 140) |
| `mech_ghost` | el choque va 0 ms por detras de la funcion en los dos procesos; cae 20-24 ms despues de desaparecer |
| `mech_crusher` | mismo % (30.0 por golpe), mismos golpes confirmados y misma lista de golpes de trampa; con la victima en el cliente el aviso sale 9 ms despues de tocar y el golpe vuelve 8 ms despues |
| `mech_pillar` | la misma lista de cambios en los dos procesos. Con el jugador en el anfitrion, cada cambio sale 8-25 ms despues del retardo; **con el jugador en el cliente, 150 ms despues** (el anfitrion lo ve por su titere): el pilar empieza a bajar 0.3 s despues de pisarlo en vez de 0.15. En el cliente el cuerpo se aparta 0.5 px de su funcion como mucho (el anuncio llega tarde y lo recorre) y su titere queda a 4.7 px de su altura como mucho |
| `mech_sweep` | mismo % (10.0 por golpe) y mismas listas; mismos lanzamientos con la victima en el cliente |
| `mech_pendulum` | mismo % (20.0 por golpe, 80.0 tras cuatro pasadas) y mismas listas |

Ningun aviso descartado por el anfitrion salvo el falso del guion de las paredes (`INACTIVE:1`).

### Decisiones tomadas sin ti en las mecanicas, por si quieres otras

- **Todos los numeros son a ojo** (el original no documenta ninguno): velocidades, periodos, danos. Estan en
  `docs/TUNING.md` con lo que pasa si se cambian.
- **Las paredes, el pendulo y el laser de barrido no matan** (en el original si): 30 %, 20 % y 10 %, con
  lanzamiento, como el resto de las trampas del juego.
- **Las paredes no llegan a tocarse**: cerradas dejan 120 px y los dientes son solo dibujo. Si se quieren ver
  cerrarse del todo, habria que hacer que dejen de ser solidas para quien esta dentro.
- **Plataformas moviles y ascensores son atravesables por defecto** (como casi todas las plataformas del
  juego): se sube saltando a traves y un ascensor que baja no aplasta a quien esta debajo. Se pueden poner
  solidas (`MechPath.oneway = false`), pero entonces el nivel tiene que dejar sitio. La giratoria es solida.
- **Al saltar se conserva la velocidad de la plataforma** (inercia). En la que va y viene, un salto entero no
  cae donde se salto si no se dirige en el aire: en 1.3 s la plataforma ha frenado o dado la vuelta.
- **En la giratoria se resbala entre 28 y 46 grados**; con una vuelta cada 8 s queda 1.1 s de suelo firme
  cada 4 s. Si se quiere mas facil: girar mas despacio o subir los angulos (`Balance.SLIDE_*`).
- **La fantasma es atravesable** (asi nunca expulsa a quien pilla dentro) y de color crema.
- **El laser de barrido esta siempre encendido** (no parpadea como el fijo: se ve venir) **y atraviesa las
  plataformas**: no hay donde esconderse de el salvo salir de su alcance.
- **El pendulo no es solido**: no se puede subir a la bola ni a la cadena.
- **El pilar lo decide el anfitrion mirando a los jugadores** (no hay peticion): al jugador de un cliente se
  le empieza a hundir un rato despues de pisarlo.
- **La cinta no se puede anclar** manteniendo "abajo" (en el original si; el encargo decia que no hacia
  falta).
- Colores: las piezas que se mueven son de un gris azulado mas claro que el suelo, con una linea fina donde
  se mueven; no siguen el tema de color del nivel.

### Para los otros frentes (mecanicas)

- **Una pieza cinematica se coloca antes de entrar en el arbol** y con su nodo padre ya en su sitio (ver
  `docs/TUNING.md`): si se mueve despues, barre el trayecto en un tick.
- `Stickman.get_ground_velocity()` y `get_ground_surface()`: a que velocidad va y que pieza es el suelo que
  pisa. Lo que se suelte desde un jugador (un arma lanzada) deberia sumar esa velocidad.
- `Stickman.GROUP` (`"stickmen"`): grupo con los stickmen simulados por el proceso.
  `Stickman.notice_oneway(cuerpo)`: una plataforma atravesable va a aparecer de golpe.
- `HazardAnchor.params` y `Trap.configure(params)`: datos propios de cada trampa colocada. Las de la Fase 8
  no los usan (sus numeros siguen en constantes).
- `LevelLoader.get_scene(id)`, `TEST_LEVELS` y `get_round_level()`: niveles de prueba fuera de la lista.
- Los cuerpos sueltos (armas, cajas fisicas) se dejan arrastrar por una plataforma (`mech_probe`) y por la
  cinta **si estan despiertos**: uno dormido sobre una cinta no se entera (las cintas estan siempre
  encendidas, asi que solo pasaria con algo que ya estaba dormido alli al cargar).
- Las armas no interactuan con las piezas: una bala no las activa y el rayo del laser no las ve.
- **Guiones de dano en red: el % tras un golpe se lee con `TrapScenario.tenths_at_commit(n)`**, no con
  `tenths_of` en un instante fijo. `tenths_at_commit` apunta el % que lleva el proceso (MatchState) en el mismo
  instante en que se confirma el golpe. Una reaparicion que pide el guion la hace el host a su hora y pone el %
  a 0: el proceso que llega a esa hora un frame despues que el host ya leia 0 (fallo intermitente de
  `mech_crusher/victim_host` en el gate de integracion, con la maquina cargada). El caso
  `mech_crusher/victim_host_late` lo deja fijo: el cliente llega 6 ticks tarde a proposito.
  Usado en `mech_crusher`, `mech_sweep` y `mech_pendulum`. **`trap_lava` (paso A) tiene la misma lectura
  fragil y no se ha tocado aqui** (el host lee el % y hace reaparecer a la victima en el mismo tick suyo);
  los demas `trap_*` leen con 0.4 s o mas de margen antes de la reaparicion.

### Sin probar o pendiente (mecanicas)

- **Nadie las ha jugado**: capturas y numeros. No se ha visto ninguna en movimiento.
- **No se ha jugado una segunda ronda en el nivel de prueba** (el nivel se vuelve a cargar y las piezas se
  crean de nuevo; no hay escenario que lo recorra).
- `MechPath.swing_degrees` (plataforma que se balancea), `MechSweep.spin` (laser que da vueltas) y las
  plataformas solidas que van y vienen: solo las cuentas (tests unitarios), sin escenario.
- Con la camara lenta del KO final el reloj de las piezas sigue al de red: sus cuerpos van adelantando al
  juego y, pasados 250 ms de diferencia, se ponen en hora de golpe.
- Un cambio brusco del reloj de red (o el paso de `LOADING` a la cuenta atras) recoloca los cuerpos de golpe;
  quien estuviera tocando uno en ese instante puede salir empujado.
- El anfitrion no puede comprobar con precision que el pendulo o el rayo estaban donde dice un aviso (su
  holgura, 340 px, es mayor que lo que se mueven en lo que tarda en ver a los demas). Como en la sierra: un
  cliente tramposo solo podria danar a sus propios jugadores.
- Un escudo hacia la pared, el rayo o la bola los bloquea (regla general de las trampas); no se ha medido en
  estas tres.
- El nivel de prueba mide 5700 px de ancho: no cabe en pantalla y `Level.validate()` solo le pone esa pega.

### Capturas (mecanicas)

`tools\run_scene.ps1 -Scenario <escenario> -Visual -ShotTick <n> -Extra 'plan=shot'`; quedan en `.out\shots\`:

| Captura | Escenario | `-ShotTick` |
|---|---|---|
| `scene_mech_platform_s1_visual.png` (plataforma y ascensor, con un jugador en cada una) | `mech_platform` | 860 |
| `scene_mech_spin_s1_visual.png` (giratoria inclinada, el jugador empezando a resbalar) | `mech_spin` | 935 |
| `scene_mech_belt_s1_visual.png` (cinta, con la fantasma apagada al lado) | `mech_belt` | 800 |
| `scene_mech_ghost_s1_visual.png` (fantasma firme) | `mech_ghost` | 770 |
| `scene_mech_crusher_s1_visual.png` (paredes cerradas, el jugador saliendo lanzado con 30.0 %) | `mech_crusher` | 790 |
| `scene_mech_pillar_s1_visual.png` (pilar a medio hundir con el jugador encima) | `mech_pillar` | 700 |
| `scene_mech_sweep_s1_visual.png` (laser de barrido a 38 grados) | `mech_sweep` | 490 |
| `scene_mech_pendulum_s1_visual.png` (bola de pinchos pasando por abajo) | `mech_pendulum` | 480 |

## Catalogo de mapas por temas (copia `maps`, 2026-10-13; sobre `6eed9d1`, pendiente de integrar)

Hecha en una copia de trabajo aparte, sobre `6eed9d1` (`main` + trampas de la Fase 8 + primera tanda de
mecanicas). Prepara el juego para pasar de 5 niveles a unos 100 mapas agrupados por temas (los del original)
y trae los dos primeros temas. Un commit `wip(levels): ...` por sub-fase. **`Protocol.VERSION` no se ha
tocado**: hay que subirlo al integrar (cambia el mensaje `LOBBY_OPTIONS`, de 2 a 5 bytes, y hay ids de nivel
nuevos). La guia para quien haga mapas es **`docs/MAPAS.md`**; el cable, en `docs/PROTOCOL.md` ("Mapas por
temas y rotacion"); los numeros de la revision, en `docs/TUNING.md` ("Catalogo de mapas").

Comprobado en la copia (2026-10-13): `Gate (sin M2): import OK | lint OK | fmt OK | gut 1569/1569 | M1 168/168 | M2 OMITIDO`, `Gate (parcial: maps): import OK | lint OK | fmt OK | gut OMITIDO | M1 1/1 | M2 1/1` y los pares de red que tocan la
eleccion de nivel y el flujo de partida: `-Only level` M1 6/6 y M2 1/1, `-Only match_flow` M1 1/1 y M2 4/4, `-Only arena` M1 17/17 y M2 10/10. **El gate completo no se ha corrido aqui**: toca al
integrar.

- **Un mapa es un archivo de datos.** `data/maps/<tema>/<nombre>.tres` con un `LevelDef`: id, tema, nombre,
  bloques solidos y plataformas atravesables (rectangulos), los 4 puntos de aparicion (donde se pisan), las
  piezas (trampas y mecanicas: tipo, rectangulo y parametros) y, reservado, armas fijas. La zona de muerte se
  calcula sola. `LevelBuilder` construye el nivel por codigo y lo que sale es lo mismo que una escena hecha a
  mano (cuerpos, `SpawnPoint`, `HazardAnchor` con `params`), asi que trampas, camara, reglas y dibujo del
  lobby valen igual. `LevelCatalog` lee las carpetas al arrancar: **anadir un mapa es dejar su archivo, sin
  tocar ninguna lista**.
- **Los 5 niveles de siempre NO se han migrado**: siguen siendo escenas (tema `classic`, ids 0-5) y conviven
  los dos caminos (`LevelLoader.make_level`). Migrarlos pedia conservar los nombres de sus nodos, que usan
  sus tests y las rutas de `levels_all`; no compensaba el riesgo.
- **El aspecto sale del tema, no del mapa.** `LevelTheme` tiene, por tema, el matiz del fondo (de el salen
  tambien los colores de las plataformas, como antes) y que `LevelSkin` pinta la geometria (hoy, el dibujo
  plano para todos). El dia del arte definitivo se cambia eso y ningun mapa.
- **Temas e ids** (un byte; no se cambian ni se reutilizan): clasico 0-9, bosque 10-19, desierto 20-34,
  fabrica 35-54, castillo 55-79, invierno 80-99, laser 100-114, oeste 115-129, lava 130-144, halloween
  145-159, jefes 160-169; 170-199 libres; 200-254 niveles de prueba.
- **Listas y rotacion** (`LevelPicker`, `LobbyOptions`). El anfitrion elige una lista de mapas (todos al
  azar, que es lo normal; todos en orden; o un tema) y, dentro, automatico o un mapa concreto; ademas puede
  dejar temas fuera. Cada partida, y cada ronda de una partida por rondas, pide el mapa siguiente con esa
  regla (`RoundFlow.host_start_match(nivel, siguiente)`); lo decide el host y viaja como siempre. Al azar no
  repite el anterior.
- **En la sala de entrada no hay cajas nuevas** (una tercera caia a 130 px de donde aparece el jugador 1, y
  un test pide 250). La caja NIVEL hace las dos cosas: **golpe normal**, la opcion siguiente de la lista
  (automatico, cada mapa y, con un tema por lista, "fuera": ese tema queda excluido; otro golpe lo vuelve a
  meter); **golpe fuerte (cargado)**, la lista siguiente (todos, en orden, clasico, bosque, halloween...). El
  dibujo de encima dice la lista, el mapa (con sus fantasmas y plataformas moviles en crema) o un simbolo
  ("?" al azar, "1 2 3" en orden, "X" fuera), y debajo "GOLPE FUERTE: OTRA LISTA".
- **Revision automatica de todo mapa** (`tests/unit/test_level_catalog.gd`, recorre el catalogo): formato,
  reglas de `Level.validate()` y `LevelAudit` (solapes; cada pieza de verdad contra las apariciones a lo largo
  de 23 s de ronda; zona de muerte y camara de grupo; camino a pie o saltando entre todas las apariciones, con
  un modelo de salto prudente). `test_no_spawn_point_is_inside_or_near_a_trap` recorre ahora tambien el
  catalogo. Los 6 niveles de escena pasan la misma revision.
- **Escenario `maps_smoke`**: una partida de 4 jugadores con un mapa por ronda, por el camino del juego de
  verdad. Y el par de red `maps_smoke/rotation`: cuatro partidas por rondas con cuatro reglas, mismo mapa en
  los dos procesos.
- **Mapas**: Bosque (4): El claro, La loma, Dos orillas, El hoyo. Halloween (7): La cripta, Paso en falso,
  El campanario, Fuego fatuo, La red de seda, Luna nueva, El aquelarre. Trazados propios; la tabla con la
  idea de cada uno esta en `docs/MAPAS.md`.

### Lo medido (catalogo de mapas)

- Test del catalogo, 11 mapas: 8-9 ms en total (0.7-0.8 ms por mapa; los mapas de fantasmas no tienen piezas
  que hagan dano, que son las que se recorren instante a instante; el nivel de escena mas lento, con tres
  filas de pinchos, tarda 68 ms). GUT entero: 27-30 s antes y despues.
- `maps_smoke` (semilla 1, 11 mapas + 2 de calentamiento): 6974 ticks de simulacion, **12 s de reloj** en el
  gate (0.9 s por mapa); carga de un mapa, 0.5 ms
  como mucho; los cuatro de pie a 2.79 px de su altura y 0.007 rad como mucho, a 0.3 px de su punto de
  aparicion; separacion de articulaciones 0.1 px; 0 KO, 0 golpes de trampa; 321 nodos en el arbol antes y
  despues.
- Par `maps_smoke/rotation` (58 s): 12 rondas en 4 partidas; la misma lista en los dos procesos (en orden,
  10-11-12-13; Halloween al azar, 149-146-150; todos sin el bosque, 151-149-2; mapa fijo, 11-11), carga de
  0.6 ms como mucho.
- Modelo de salto de la revision: sube 190 px con un salto y 330 con el aereo (el de verdad, ~207 y ~420);
  hueco al mismo nivel, 299 px.

### Decisiones tomadas sin ti en el catalogo, por si quieres otras

- **Elegir lista con un golpe fuerte a la caja NIVEL**, y excluir un tema como la ultima opcion de su lista.
  Es lo minimo que cabia sin mover nada de la sala; no es evidente sin leer el rotulo de debajo del dibujo. La
  alternativa es mover 125 px a la derecha los puntos donde caen los jugadores y poner una caja MAPAS.
- **Por defecto, al azar entre todos los mapas** (antes, entre los 5 niveles). Los 5 de siempre son un tema
  mas ("Clasico").
- **"En orden" es una lista** (todos los temas no excluidos, por id), no un modo dentro de cada tema.
- **Nombres de los temas** en pantalla: Clasico, Bosque, Desierto, Fabrica, Castillo, Invierno, Laser, Oeste,
  Lava, Halloween, Jefes. **Nombres de los 11 mapas** (sin tildes ni enes, como el resto del juego).
- **Matiz de cada tema** (verde oscuro el bosque, violeta Halloween...), puesto a ojo y siempre oscuro (el
  mismo limite de luminancia que los fondos de antes).
- **Los fantasmas cuentan como camino** al comprobar que se llega de una aparicion a otra: en "Paso en
  falso", "La red de seda" y "El aquelarre" no hay otro (es la gracia del tema).
- **Un mapa no puede poner apariciones a menos de 200 px de un fantasma** (la regla de siempre para
  cualquier pieza): por eso en varios mapas se aparece en los extremos y el centro es de quien llegue.
- En el lobby de paneles viejo (`--classic-menu`) no se puede cambiar de lista: las flechas recorren los
  niveles de la lista que haya.

### Para los otros frentes (catalogo de mapas)

- `LevelLoader.make_level(id)` sustituye a `LevelLoader.get_scene(id).instantiate()` (que solo vale para los
  niveles de escena). `LevelLoader.get_level_count()` y `LEVELS` siguen siendo solo los de escena.
- `Level.set_skin` / `get_skin`; `Level.set_look` sigue valiendo (pone los colores en el aspecto).
- `LevelDef.weapons` esta reservado para las armas fijas de mapa: cuando entren las armas, quien las coloque
  al cargar el nivel lee ese campo.
- `LevelPicker` por defecto sigue hablando del tema clasico (`get_random_pool()`, `get_choices(...)`); para
  otra lista se le pasa.
- Tests y escenarios de antes que se han tocado, y por que: `test_level_select` (un id "que no existe" era
  el 10, que ahora es un mapa; el recorrido de opciones elige antes la lista clasica), `test_ability_ledger`
  (tamano del mensaje de opciones), `sc_level_select` (elige la lista clasica al empezar), `sc_arena_lobby`
  (dos golpes fuertes para llegar a la lista clasica, un golpe mas en el recorrido de la caja por la opcion
  "fuera", y vuelve a la lista clasica despues del jaleo). No se ha bajado ningun umbral.

### Sin probar o pendiente (catalogo de mapas)

- **Nadie ha jugado ningun mapa**: capturas y numeros. En especial, si los huecos y alturas se sienten bien
  y si los ciclos de los fantasmas dan tiempo.
- La revision de caminos no simula: usa un modelo. No mira techos (un solido justo encima) ni paredes.
- En un juego exportado el catalogo se lee con `DirAccess` sobre `res://data/maps` (se cuenta con los
  archivos `.remap`); no se ha probado con un .pck (no hay plantillas de exportacion).
- Dos copias de trabajo que anadan mapas con el mismo id no chocan en git (son archivos distintos): lo
  detecta `test_level_catalog` al juntarlas. Cada tema tiene su rango; dentro de un tema, que lo lleve un solo
  agente.
- Con 100 mapas, `maps_smoke` en una sola corrida serian unos 54000 ticks (~95 s de reloj al ritmo de hoy):
  cabe, pero es la cadena mas larga del gate. Se puede repartir por tema cambiando su linea de `gate.ps1` a
  las semillas 101-110 (ya funcionan; ver `docs/MAPAS.md`), que corren en paralelo.

### Capturas (catalogo de mapas)

`tools\run_scene.ps1 -Scenario maps_smoke -Seed <1000 + id> -Visual -Seconds 20`; quedan en `.out\shots\`
como `scene_maps_smoke_s<1000 + id>_visual.png` (1010-1013 el bosque, 1145-1151 Halloween).
## Director de armas (copia `director`, 2026-10-13; sobre `99ee906`, `Protocol.VERSION = 14` sin cambiar)

El anfitrión decide **qué arma cae y dónde** aplicando las unidades 1 y 2 de Teoría de Decisiones (detalle, fórmulas y
ejemplo resuelto a mano en `docs/DECISIONES.md` §8). Cuándo cae (8 s la primera, luego 8 a 12 s, máximo 3), nunca sobre
una caja y que decide el host **no cambian**. Sin mensajes nuevos: el evento de aparición ya lleva tipo y sitio.

- **Archivos nuevos** (`src/weapons/`): `weapon_profile.gd` (potencia y alcance de cualquier `WeaponData`), `director_situation.gd`,
  `director_zones.gd` (cinco zonas sacadas del nivel), `director_model.gd` (estados, a priori/a posteriori, pagos),
  `director_tree.gd` (árbol «cuándo»), `weapon_director.gd` (modos, siete criterios, VEIP, utilidad), `weapon_director_node.gd`
  (nodo del host); `src/decision/director_text.gd` (página 5 de F2); escenario `sc_director.gd`; test `test_weapon_director.gd`.
- **Compartidos tocados:** `weapon_authority.gd` (crea el nodo y 3 líneas en `_host_step_spawner` + `_host_director_attempt`),
  `weapon_spawner.gd` (+`set_next_ms`, `roll`, `get_free_spans`; el sorteo de Azar no cambia), `report_text.gd` (página 5),
  `analysis_panel.gd` (solo comentario), `decision_tracker.gd` (`director_decision`), `settings.gd` + `options.gd` (selector
  del modo, aparte de la lista de filas), `tools/gate.ps1`, `tools/run_net_pair.ps1` (solo se añade al final), `sc_options.gd`
  (+2 textos), tests de settings, opciones y panel.
- **Modo:** Opciones, selector «Director de armas (anfitrion)» (ratón; no cabía una fila más en la lista sin tocar la letra
  del tema, que vigila `ui_style`). Bayes por defecto; `--director=<modo>`; bajo `--scenario` el modo es Azar.
- **Medido:** Azar = lo de siempre (`weapon_drops` semilla 1 idéntico antes y después: `spawn_log`, `rest_log`, `attempts_ms`;
  y `director` semilla 1 emula el sorteo antiguo y coincide). Con las 6 armas, una decisión cuesta 1.2 a 2.4 ms (23 alternativas);
  crece lineal con las armas (con ~26 serían ~8 ms; el escenario falla por encima de 12 ms).
- **Calculado aparte** (las mismas fórmulas en otro lenguaje, con los números reales de la situación del escenario): a priori,
  a posteriori, VEIP y lo que elige cada modo coinciden con lo que dice el juego.

### Flojo o dicho claro
- Los números del modelo (verosimilitud de los golpes, pesos de los pagos, escalas) son de diseño, no aprendidos.
- Con Bayes casi nunca compensa esperar (hace falta una pelea ambigua): las armas salen casi siempre a los 8 s exactos.
- El cliente no ve la decisión (el modo no viaja). Si se quiere, cabe en el mensaje de opciones del lobby (no se ha tocado).
- El selector de Opciones es solo de ratón.

### Gates del director (sobre `77a47f2`)
- `gate.ps1 -SkipM2`: `Gate (sin M2): import OK | lint OK | fmt OK | gut 1608/1608 | M1 182/182 | M2 OMITIDO`
- `-Only director`: `Gate (parcial: director): import OK | lint OK | fmt OK | gut OMITIDO | M1 11/11 | M2 2/2`
- `-Only weapon`: `... M1 15/15 | M2 12/12`; `-Only decision`: `... M1 6/6 | M2 2/2`; `-Only pistol`: `... M1 3/3 | M2 4/4`; `-Only guns`: `... M1 3/3 | M2 3/3`
- El gate completo (con M2) lo corre quien integra.

## Mapas de Fabrica y Laser (copia `maps2`, 2026-10-14; sobre `c0c79b9`, pendiente de integrar)

Solo archivos de datos en `data/maps/factory/` (12 mapas, ids 35-46) y `data/maps/laser/` (8 mapas, ids 100-107),
mas las tablas de `docs/MAPAS.md`. No se ha tocado codigo ni ningun test, y ninguna pieza ha hecho falta que no
existiera. El resto de ids de cada tema (47-54, 108-114) sigue libre. Un commit `wip(levels): ...` por tema. El
arte es el provisional de siempre (los mapas no dicen de que color es nada).

- **Fabrica (12):** pinchos (La nave), cintas que arrastran al vacio (Cinta de carga), ascensor como unica forma de
  subir (El montacargas), giratoria central con una red debajo (La turbina), dos ascensores a contrafase (Las dos
  cabinas), lanzaderas horizontales sobre un foso (La lanzadera), tres cintas a tres alturas (Linea de montaje),
  cinta hacia un laser (La esclusa), cajas rompibles (El almacen, 6 cajas), dos giratorias en sentido contrario
  (Los engranajes), cintas que convergen sobre pinchos (La trituradora) y un combinado (Sala de maquinas).
- **Laser (8):** barrido solo (Primera luz), dos barridos a destiempo (Tijeras), barrido con `spin` (El faro),
  tres puertas de laser fijo con pasarela (Cuenta atras), transbordadores que cruzan la cortina de laser (Cruce a
  tiempo), ascensores y cubierta sobre un barrido (Pozo de luz), barrido y lasers en la misma cubierta (Doble
  filo) y pasarelas cortas hacia una isla bajo un barrido (Travesia).
- **Como se evita cada laser.** El laser fijo (`laser`) tiene un ciclo de 4 s que no se puede desfasar (2.2 s
  apagado, 0.8 s de aviso, 1 s encendido, igual para todos los del mapa): en "Cruce a tiempo" los transbordadores
  (periodo 8 s, desfases 3000 y 7000 ms) cruzan la columna siempre entre los 0.4 y los 1.6 s del ciclo, es decir,
  con el laser apagado; en los demas mapas basta esperar a que se apague. Los barridos y el `spin` siempre cubren
  una zona con un sitio fuera de su alcance (los lados, el suelo o una cubierta) a menos de un salto.
- **Hecho para que pase la revision:** el rectangulo de un barrido se cuenta entero para la distancia de 200 px a
  las apariciones (no solo el rayo), por eso en varios mapas se aparece en cubiertas o en los extremos; las
  plataformas moviles con ascensor sobre el suelo se apoyan en el con la base a ras (`y = -48`), sin hueco de 8-60
  px; las giratorias dejan 60 px o mas a todo lo demas (barren un circulo del tamano de su diagonal).
- **Comprobado en la copia:** `test_level_catalog` con los 31 mapas (572 ms en total), `maps_smoke` con las semillas
  103 (12 mapas) y 106 (8 mapas), y con la semilla 1 y `-Seconds 240` (31 mapas), y una captura de cada mapa
  (`.out\shots\scene_maps_smoke_s<1000 + id>_visual.png`, ids 1035-1046 y 1100-1107).
- **`gate.ps1 -Only maps` FALLA con 31 mapas y no por ningun mapa:** la linea de `maps_smoke` del gate tiene
  `Seconds = 120` (tope de 15600 ticks) y el recorrido de 31 mapas + 2 de calentamiento necesita mas (cada mapa
  cuesta ~540 ticks); la corrida se corta sin el centinela. Con `-Seconds 240` pasa (27 s de reloj). **Arreglo
  (no hecho aqui: es tocar `tools\gate.ps1`, y la regla era no tocar codigo):** subir esa linea a `Seconds = 240`,
  o repartirla por tema como ya prevee `docs/MAPAS.md` (`Seeds = @(103, 106, ...)` con `Seconds = 120`). Les pasara
  lo mismo a las otras copias que anadan mapas; conviene hacerlo una vez, al integrar.
- **Sin probar, por si quieres mirarlo jugando:** ninguno de los 20 se ha jugado. En especial: si hay que
  sostenerse sobre las giratorias de La turbina y Los engranajes (una vuelta cada 6 y 8 s: son suelo firme solo
  ~1 s de cada 3-4), si el barrido con `spin` de El faro (la docs de MAPAS dice que `spin` no tiene escenario
  propio) se siente justo, y si las cintas de Cinta de carga (180 px/s) y La trituradora (170 px/s) son demasiado
  o poco empuje. Ajustar un numero es cambiar el `.tres`: no hay que tocar nada mas.
## Mapas de Castillo y Lava (copia `maps3`, 2026-10-14; sobre `c0c79b9`, pendiente de integrar)

20 mapas nuevos en `data/maps/castle/` (ids 55-66) y `data/maps/lava/` (ids 130-137), solo datos: no se ha
tocado ningun codigo, test ni escenario. Trazados y nombres propios; el arte sigue siendo el provisional del
tema. La lista con la idea de cada uno esta en `docs/MAPAS.md` ("Mapas hechos").

- **Castillo (12 de unos 18)**: sin trampas, La muralla (55). Bola de pinchos (`pendulum`): El patio de armas
  (56), Las campanas (61, dos en contrafase) y Las mazmorras (64, colgada de un puente sobre una zanja).
  Muros que aplastan (`crusher`): La sala del verdugo (58) y Las tres pruebas (66, con una sierra). Sierras
  (`saw`): Los dientes del foso (59). Plataforma giratoria: El engranaje (60). Plataformas que van y vienen:
  El puente levadizo (57), La torre del homenaje (63, dos ascensores en contrafase) y El puente roto (65, con
  pinchos). Pinchos: El calabozo (62). **Los 6 que faltan del tema son los de cadenas** (ids 67-79 libres).
- **Lava (8 de unos 10)**: todos llevan una franja de `lava` debajo de las islas (su superficie queda 180-400 px
  bajo las orillas; ver abajo) y las apariciones estan siempre en roca firme. Solo lava: El lago de fuego
  (130). Pilares que se hunden (`pillar`): Pilares de ceniza (131), Las dos columnas (134) y El volcan (135).
  Pilares y pinchos: La caldera (132), Camino de brasas (133), La pasarela (136) y El pozo de fuego (137).
  **Los 2 que faltan son los de plataformas de cadena** (ids 138-144 libres).
- **Como se trazo** (por si se hacen mas): la lava es una franja ancha que sobresale 150 px por los lados de
  la geometria y llega hasta el borde de abajo del encuadre (150 px bajo la geometria mas baja), asi que las
  islas son bloques gruesos (300-700 px de alto) que "bajan" hasta la lava. La superficie va 180 px bajo las
  orillas (hasta 400 si hay una isla mas baja): a 200 px o mas de las apariciones, y deja que el rebote de la
  lava (~200 px) devuelva a quien cae a la altura de la orilla. Los pilares miden 220 px de alto y se hunden 110
  (en vez de los 140 por defecto) para que, hundidos del todo, sus pies queden 70 px o mas sobre la lava. Los
  huecos entre pilares e islas son de 80-180 px (los pilares valen como suelo en la revision de caminos).
- **Las sierras** del Castillo asoman de zanjas de 200 px entre losas de 64 px: su recorrido (210 px) baja
  hasta el borde de abajo del encuadre, asi que las losas no pueden ser mas finas ni la zanja estar mas arriba.
- **Pendulos**: el rectangulo del `pendulum` es lo que barre la bola (no se pone la viga: en El patio de armas
  y Las mazmorras la viga/puente es geometria normal a la altura de la que cuelga).
- Revision automatica (`test_level_catalog`): 31 mapas en el catalogo, todos pasan. Los 20 se comprobaron
  antes con una revision externa (un script fuera del repo que replica Level.validate y LevelAudit) y despues con el
  test de verdad.
- **Sin probar**: nadie ha jugado ninguno. Lo que mas conviene mirar jugando: si el ritmo del `crusher` y de la
  bola da tiempo a cruzar (valores por defecto de las piezas, puestos a ojo en su tanda), si subirse a la
  barra giratoria de El engranaje (7 s por vuelta, solida) es comodo o expulsa, si los pilares con 110 px de
  hundimiento dejan salir sin quemarse, y si la lava (12 %, rebote de ~200 px) es lo bastante amenazadora.
- Capturas: `.out\shots\scene_maps_smoke_s<1000 + id>_visual.png` (1055-1066 y 1130-1137).

## Gate: pares de red intermitentes (copia `gatefix`, 2026-10-14; sobre `68cec4e`, pendiente de integrar)

Decision de Erick de hoy (ADR-007 en `docs/DECISIONS.md`), solo en `tools\gate.ps1` (y un interruptor de prueba en
`tools\run_net_pair.ps1`): ni `src/` ni los casos, pares o umbrales se han tocado.

- **M2 ya no se para en el primer fallo.** Corre todos los pares; los que fallan guardan sus logs en
  `.out\failures\<fecha-hora>_<escenario>_<caso>\` (subcarpetas `logs` y `net` y `salida_lanzador.txt`) antes de
  repetir nada, y al terminar M2 se repiten 5 veces seguidas, solos. Alguna falla: **fallo real** (el gate falla;
  los logs de cada repeticion fallida van a `..._rep<n>`). Pasan las 5: **intermitente** (cuenta como OK y la linea
  final lo nombra: `M2 y/y (intermitentes: escenario/caso 5/5)`). Mas de 2 intermitentes: el gate falla
  (`demasiados intermitentes`). Sin intermitentes la linea final es la de siempre.
- Los fallos de M1 tambien guardan sus logs (`..._<escenario>_s<semilla>`), pero no se reintentan. Import, lint,
  formato y GUT, igual que antes.
- Todo se anota en `.out\gate_times.txt` (`m2_retry`, `m2_intermitente`, `m2_real`) y, acumulativo, en
  `.out\failures\resumen.txt`. Esa carpeta no se limpia sola.
- **Para probar el propio gate**: `SB_GATE_TEST_FAIL=<escenario>/<caso>:<veces>` (varios, separados por comas) junto a `-Only` hace fallar ese par
  sus primeras N ejecuciones sin lanzar Godot (la linea final lleva `SIMULADO` y no sirve para un commit). Esta
  documentado en la cabecera de `gate.ps1`.
- Si en la primera pasada fallan mas de 2 pares, no se repite nada (el gate ya es FAIL): se guardan los logs de cada
  uno y acaba con `FAIL en M2: <n> pares fallan en la primera pasada (sin repetir)`.
## Armas en los 51 mapas del catalogo (copia `maps40fix`, 2026-10-14; sobre `68cec4e`)

El gate fallo en `weapon_drops` semilla 5 en el mapa 37 (El montacargas): una pistola cae sobre un ascensor y
viaja con el (de y = -57 a -489, siempre apoyada), asi que nunca "reposa". El juego hace lo correcto; el escenario
exigia que todas se quedaran quietas. No se retira ningun mapa: los dos defectos eran generales y se arreglaron.

- **Escenario (todos los mapas con piezas que se mueven):** en el catalogo un arma cuenta como asentada si esta
  quieta, si va encima de una pieza que se mueve y con ella (apoyada y a 60 px/s o menos de la velocidad del
  suelo que pisa, 60 ticks seguidos), o si una pieza que se mueve se la llevo fuera del nivel. Las quietas siguen
  vigiladas para que no floten. El presupuesto de ticks crece con el numero de mapas (51 mapas: 57975 ticks).
- **Spawner (todos los mapas con trampas que hacen dano):** soltaba armas junto a pinchos (mapas 46, 65, 133,
  136), pendulos (56, 61), paredes que aplastan (66), laseres de barrido (101, 102) y un laser (106). Ahora no
  suelta ninguna donde una trampa que hace dano ocupe algo de los 120 px por encima del suelo en que se posaria.
- Resultado en la semilla 5 (51 mapas, 612 armas): 28 viajan sobre una pieza que se mueve, 8 se despiertan al
  quedarse sin apoyo, ninguna flota (como mucho 9 ticks quieta sin apoyo), ninguna cae junto a una trampa.
- Sin arreglar: un arma quieta en el suelo bajo un ascensor que baja queda dentro de la plataforma (un arma
  quieta esta congelada y la plataforma no la empuja); se ve hasta que el ascensor vuelve a subir.

## Sonidos propios de armas, trampas y mecánicas (copia `sfx`, 2026-10-14; sobre `d82373b`, pendiente de integrar)

Erick: "mientras los sonidos queden bien no hay problema". Antes las 19 armas disparaban casi todas con `pistol_shot`,
las explosiones eran `hit_heavy`, el rebote de la granada `land`, las cajas `ui_move`/`ui_back` y el golpe de una
trampa sonaba a puñetazo. Ahora cada familia tiene los suyos, todos generados por código (`SfxSynth`), sin archivos de
audio ni descargas. Detalle, tabla de medidas y qué lo dispara: `docs/TUNING.md`, sección "Sonidos propios de armas,
trampas y mecánicas". **Nadie los ha oído**: se midieron (pico, duración, espectro), no se juzgaron. Erick los puede
oír en `.out\sfx\*.wav` (con `LEEME.txt`, que dice qué es cada uno y cuándo suena) o con `play.cmd --sfx-demo`.

- **38 sonidos nuevos**: `SfxGuns` (27: disparo de revólver, Desert Eagle, M1, sniper, uzi, AK, M16, minigun, dos
  escopetas, láser, bouncer y su "ping" de rebote, pistola dorada; salida del cohete, de la granada y del propulsor,
  rebote de la granada, propulsor al pegarse y su empuje, explosión grande y pequeña; tajo de espada y estocada de
  lanza; recoger, lanzar y caer al suelo) y `SfxTraps` (11: pinchos, lava, sierra, láser al encenderse y al tocar,
  caja golpeada y rota, paredes al cerrarse, péndulo al pasar y al dar, plataforma fantasma al avisar). Sin cambios
  en `SfxLibrary` (siguen sus 16): `SfxPlayer` los da de alta con `register_sound` al arrancar (+160 ms de arranque).
- **Quién los pide** (todo con eventos que ya llegaban; **ningún mensaje nuevo, `Protocol.VERSION` sin tocar**):
  `WeaponAuthority` (disparo del arma que sea, pings, explosión de la dorada, recoger, lanzar, caer), `ProjectileAuthority`
  (salida, rebote, pegarse, empuje, explosión), `HitFeel` (tajo y estocada en lugar del silbido del puño; el golpe de
  cada trampa en lugar del golpe de puño), `CrateAuthority` y el nodo nuevo `TrapSfx` (hijo de `TrapAuthority`: láser
  que se enciende, paredes que acaban de cerrarse, plataforma que avisa y péndulo que pasa cerca de alguien; lo
  calcula cada proceso con las funciones puras del reloj y solo suena lo que tiene un jugador a menos de 1500 px).
- **`SfxPlayer`**: un mismo sonido ocupa como mucho 3 voces (`MAX_SAME_SOUND`; el cuarto corta al más antiguo de los
  suyos, así una minigun a 30/s no se come las voces de los golpes), `play()` acepta un retraso (los pings del bouncer,
  el siseo del propulsor, el golpe de un arma al suelo en un cliente) y `count_requests(lista)`.
- **`SfxSynth`**: capa nueva con filtro paso alto (los sonidos antiguos no cambian). **`SfxSpectrum`**: FFT para medir
  centroide y reparto de energía (solo pruebas).
- **Medido** (pruebas `test_sfx_world`, `test_sfx_events`, `test_sfx_export`): ningún pico pasa del de su categoría ni de
  0.88, ninguno satura ni hace clic, todos duran de 34 a 570 ms, mismos bytes con la misma semilla, las 12 familias se
  separan por tono y duración, las automáticas duran ≤ 55 ms con picos ≤ 0.30 y entre un 22 % y un 40 % de su energía
  por encima de 2 kHz (la música no pasa de 2 kHz), y una racha de 1 s mezclada sin recortar da 0.22 (minigun a 30/s),
  0.24 (láser a 20/s) o 0.30 (uzi, AK, propulsor), muy por debajo de un golpe fuerte.
- **Sonidos que cambiaron de nombre y escenarios ajustados** (la comprobación sigue, ninguna se quitó ni se bajó):
  `sc_guns` contaba `pistol_shot == cartuchos`; ahora cuenta la suma de todos los disparos (`SfxGuns.SHOT_NAMES`).
  `sc_sfx` comprobaba solo los 16 sonidos de `SfxLibrary`; ahora los 54 (formato, duración, pico, silencio, clic) y el
  tiempo de arranque de los nuevos. `test_sfx_player` (demostración, 54 sonidos) y `test_ability_ledger` (el reproductor
  ya trae 38 dados de alta) ajustan su cuenta. `test_hit_feel`: el vaciado de voces usa sonidos distintos (con el
  límite por sonido, 12 saltos ya no recorren las 12 voces). Comprobaciones nuevas: `sc_guns2` cuenta, por arma, que cada
  cartucho sonó con el sonido de su arma, los pings de cada rebote y las explosiones de la dorada; `explosive_scenario`
  (rocket, grenade, thruster, weapon_mix, explosive_levels) cuenta salidas, explosiones grandes y pequeñas, pegados y
  rebotes; `trap_scenario` (los de trampas y mecánicas) cuenta que cada golpe de trampa sonó una vez con su sonido y
  que el láser, las paredes, la plataforma y el péndulo suenan; `sc_trap_crates` cuenta golpes y roturas de caja.
- **Lo que no se hizo / limitaciones**: el silbido de espada y lanza solo suena para los stickmen simulados en este
  proceso (los de otros jugadores no avisan de sus ataques, igual que el puñetazo al aire de hoy; sí suena su golpe al
  conectar); para oírlos haría falta replicar el ataque del titere (un mensaje o un campo nuevos: no se ha hecho). La
  rotura de las puertas de la sala de entrada y el resto de sonidos del lobby siguen como estaban. El bus Master no
  limita: varios sonidos fuertes a la vez (explosión + golpe + disparo) podrían pasar de 1.0, como ya podía pasar.
- **Gates** (sobre `3b385f8`, `-Jobs 2`, cada corrida con el candado `_heavy` y con `_quiet` libre):
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1858/1858 | M1 244/244 | M2 OMITIDO`;
  `-Only sfx`: `Gate (parcial: sfx): import OK | lint OK | fmt OK | gut OMITIDO | M1 1/1 | M2 0/0`;
  `-Only fx_showcase`: `Gate (parcial: fx_showcase): import OK | lint OK | fmt OK | gut OMITIDO | M1 1/1 | M2 0/0`.
  El gate completo (con M2) lo corre quien integra.

## Lanzamiento de trampa en el PC de la víctima (copia `lavanet`, 2026-10-14; sobre `c96d4d8`, pendiente de integrar)

Deuda de `docs/HANDOFF.md` 4.3: con mala red el rebote de la lava llegaba una ida y vuelta tarde (108-133 ms con
`--net-sim=50,10,3`) y la víctima se hundía de más; `trap_lava/lag` no entraba en el gate. Ahora **el PC que simula a
la víctima aplica el lanzamiento de la trampa en el mismo tick en que detecta el toque** (con los números de la trampa
y el % que él conoce) y el host solo lo confirma: el `HIT` que abre para ese toque ya no la lanza otra vez. El %, las
vidas y el registro de golpes siguen siendo del host. **No cambia ningún mensaje ni byte** (`Protocol.VERSION` sin
tocar). Detalle en `docs/PROTOCOL.md` ("Lanzamiento de trampa predicho") y números en `docs/TUNING.md` (Lava).

- **Las siete trampas que hacen daño** (pinchos, lava, sierra, láser, paredes, láser de barrido y péndulo) van por el
  mismo camino (`TrapAuthority._watch_own_players` -> `CombatAuthority.predict_trap_hit`); ninguna se queda fuera.
- **Si el host lo rechaza** (descarte silencioso: no llega ningún `HIT` en 1 s) la víctima se queda lanzada, sin % ni
  registro ni sonido; no se deshace (sería un tirón peor). Casi no puede pasar: el PC de la víctima ya no avisa de un
  invencible ni dentro del cooldown.
- **Corrección**: si la velocidad del host se aparta más de 40 px/s de la predicha se suma la diferencia al cuerpo (no
  se relanza). Medido: 0.00 px/s en todos los pares; solo pasaría si el host contó entre medias otro golpe.
- **Escudo**: igual que antes (sin arreglar ni empeorar): con el escudo hacia abajo la lava queda bloqueada y la
  víctima se hunde. Lo único que cambia es que el escudo se mira en el instante del toque y no una ida y vuelta después.
- El sonido y las chispas del golpe de trampa siguen saliendo del `HIT` del host (llegan una ida y vuelta después del
  rebote con mala red). Adelantarlos en `HitFeel` sería otro cambio pequeño; no se ha hecho.
- Medido (`trap_lava/lag`, víctima en el cliente): cadera hasta y = 156.2 (antes 216-231; tope 270) y primer rebote
  195.7 px (antes 130-141; mínimo 150), igual que sin latencia; vuelve al islote con un golpe.
- `trap_lava/lag` 5 veces seguidas en verde (`run_net_pair.ps1`, semilla del simulador 1): las cinco con y = 156.2,
  195.7 px, islote en x = 144.9, `hechas=5 confirmadas=5 corregidas=0 olvidadas=0 error=0.00`.
- `trap_lava/lag` entra en el gate (al final de la lista de pares: M2 pasa a 135). Test nuevo
  `tests/unit/test_trap_prediction.gd` (9). Los escenarios de trampas anotan `trap_predictions` y comprueban que cada
  toque de verdad se predijo y se confirmó sin corregir.
- **Gates** (sobre esta copia, cada corrida con el candado `_heavy` y con `_quiet` libre):
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1871/1871 | M1 244/244 | M2 OMITIDO`;
  `Gate (parcial: trap): import OK | lint OK | fmt OK | gut OMITIDO | M1 10/10 | M2 12/12` (ya con `trap_lava/lag`);
  `Gate (parcial: mech): ... | M1 17/17 | M2 17/17`; `Gate (parcial: ko_stocks): ... | M1 2/2 | M2 5/5`;
  `Gate (parcial: hit_pipeline): ... | M1 4/4 | M2 5/5`. En todos los pares de trampas y mecánicas,
  `corregidas=0 olvidadas=0 error=0.00`. El gate completo (con M2, ahora 135 pares) lo corre quien integra.
## Pruebas de red frágiles: segunda tanda (copia `fragile`, 2026-10-14; sobre `c96d4d8`, pendiente de integrar)

Los ~10 sitios que dejó la auditoría de la sección de estabilización: una prueba que lee, a una hora fija o tras N ticks
a ciegas, algo que cambia el otro proceso por red. Solo se tocan escenarios (`src/debug/scenarios/`), `tools/run_net_pair.ps1`
(casos nuevos, y `$strongLagSim` = `--net-sim=120,0,0`) y `tools/gate.ps1` (pares nuevos añadidos al final de `$netPairs`).
Ningún umbral baja, ninguna comprobación se quita. Un commit `test(net): ...` por escenario. Cada arreglo lleva su variante
`_late` (el proceso que lee, retrasado, o un tiron de este) y se probó **antes** con el guion viejo (falla) y **después**
5 veces seguidas, el par normal y su `_late`, con el candado `_heavy`.

| # | Sitio | Patrón | Demostración (guion viejo) | Arreglo | Repeticiones |
|---|-------|--------|----------------------------|---------|--------------|
| 1 | `sc_level_select` ~289 | Real: se sondeaba `describe_level()` en cada tick y el anfitrión manda un cambio cada ~117 ms | `level_select/basic_late` (cliente parado 260 ms): `Clasico > La torre > Dos islas ...` sin `Dos islas` | cada cambio se apunta al llegar (señal `changed` de `LobbyOptions`, tras `refresh()`) | basic 5/5, basic_late 5/5 |
| 2 | `sc_weapon_pickup` paso A | Real: el que pierde solo pedía el arma si aún no le había llegado el `WEAPON_PICKED` (~1 tick) | `weapon_pickup/contest_late` (`--contest-late=6`): `el host descarto '' (se esperaba NOT_LOOSE:1)` | los dos procesos mandan con `request_pickup` la petición de sus jugadores a la misma hora de red, sin mirar lo que ven | host_throws 5/5, contest_late 5/5 |
| 3 | ventana de "dar un arma" en `sc_pistol`, `sc_guns`, `sc_melee_weapons`, `sc_weapon_rules` | Real: se miraba quién la lleva justo al cerrar la ventana; con mala red la confirmación llegaba después | `pistol/lag_late` y `guns/lag_late` (cliente abre la recogida 112 ticks tarde, red 50 ms): `el tirador no tiene la pistola/uzi`; `melee_weapons/lag_late` (118 ticks y 120 ms por sentido): `el atacante no lleva el arma`. En `weapon_rules/lag_late` (50 ms) el guion viejo **aún pasaba** (deja 200 ms más tras la ventana; con 120 ms falla por otras razones del guion) | se espera con plazo (120 ticks) a que el arma anunciada tenga dueño; la ventana de petición no cambia | pistol: client_shoots 5/5, lag_late 5/5; guns: host_shoots 5/5, lag_late 5/5; melee: host_attacks 5/5, lag_late 5/5; rules: host_holder, client_holder, lag_late 5/5 |
| 4 | `sc_weapon_drops` ~218 | Real: el cliente abortaba si el cierre de ronda del host llegaba antes de que su reloj llegase a la hora | `weapon_drops/basic_late` (`--clock-behind=30`): `la ronda 1 se acabo antes de tiempo` | en el cliente un cierre al que faltan ≤ 40 ms (`ROUND_CLOCK_SLACK_MS`, el desajuste de reloj que ya admite `StartSync`) es a su hora; el host y los cierres anteriores siguen abortando. **Introduce una tolerancia de 40 ms donde había 0** (0 no se puede cumplir) | basic 5/5, basic_late 5/5 |
| 5 | `sc_guns` racha de la uzi | Real (las dos): la racha se marcaba a la hora de la pulsación (1 tick) y los "30 avisos en 3 s" se contaban desde el primer aviso | `guns/host_shoots_late` (observador `--late=6`, parado 600 ms al disparo 26): `35 disparos en la racha (36)` y `en 3000 ms se vieron 26 (minimo 30)` | la racha se marca antes de que dispare nadie; se busca el tramo de 3 s con más avisos (el mínimo, 30, no cambia) | host_shoots 5/5, host_shoots_late 5/5, lag_late 5/5 |
| 6 | `sc_net_sync` ~27/175 | Real: el cliente salía 45 ticks después de medir y el host medía a su tick 600 | `net_sync/basic_late` (`--host-late=120`): `no hay ningun titere` | el host avisa de que ha medido por el archivo compartido del lanzador y el cliente espera (con plazo) a verlo | basic 5/5, basic_late 5/5, three 5/5 |
| 7 | `sc_weapon_rules` ~219 | Real: disparo 250 ms después de colocar a los dos; el títere tarda 128-149 ms | `weapon_rules/host_holder_late` (`--settle-ms=0`): `se anunciaron 0 disparos (1)` | se espera (con plazo) a ver al otro jugador en su sitio y 100 ms más; la comprobación posterior cuenta desde el disparo real | host_holder 5/5, client_holder 5/5, host_holder_late 5/5 |
| 8 | esperas de un `DENIED`: `sc_level_select`, `sc_lobby_flow`, `sc_net_play`, `sc_ability_dash` | Real: 30 ticks (250 ms) a ciegas, o 60, antes de contar los rechazos | `level_select/denied_late` y `lobby_flow/m3_late` (al cliente le llegan 300 ms tarde las respuestas): no se rechazó; `net_play/basic_late` (`--denied-late=60`): `0 peticiones rechazadas (se esperaban 2)`; `ability_dash/user_client_late` (`--forge-late=60`): el host sin `PHASE` | se espera con plazo a ver el rechazo y se deja el mismo rato de antes (net_play: se mantienen los 30 ticks y luego se espera a que lleguen); el recuento sigue siendo exacto | level_select 5/5 + denied_late 5/5, lobby_flow 5/5 + m3_late 5/5, net_play 5/5 + basic_late 5/5, ability_dash user_client 5/5 + user_client_late 5/5 |
| 9 | `sc_shield` ~418, `sc_hit_pipeline` ~249 | Parcial: leen a hora fija, pero con 450 ms (shield, tras el jab) y 1000 ms (hit_pipeline, `FAR_SETTLE_MS`) de margen | no reproducido (los pares `lag` de 50 ms pasan y el guion del escudo depende de ventanas de pocos ms que una red peor rompe por otros motivos) | ver las filas 12 y 13 (tercera tanda) | — |
| 10 | `sc_ability_dash` ~563 | No demostrable: el rival invencible reaparece junto al sitio donde se le coloca, así que el títere apenas se mueve | `ability_dash/user_host_late` (asentado de 6 ticks en vez de 60) **pasaba con el guion viejo** | ver la fila 14 (tercera tanda: el caso se provocó retrasando el proceso del rival, no el asentado) | — |
| 11 | `sc_guns2` `_give_weapon_to` y paso del láser (tercera tanda, copia `fragile2`, sobre `c8f7a77`) | Real: el mismo patrón que `sc_guns` (se mira quién lleva el arma justo al cerrar la ventana de recogida) y, en el láser, `_last_weapon_id` se leía 100 ms después de soltar el arma del suelo | `guns2/lag_late` (cliente abre la recogida 112 ticks tarde, red 50 ms): `el tirador no tiene el arma` en A a F y `el HUD no escribe INF`. Con 120 ms por sentido (caso temporal) además `E laser: el arma del suelo no se quedo quieta`; ese caso sigue fallando en `military` y `bouncer` por otras razones del guion (no se añadió) | `_give_weapon_to` espera (120 ticks) a que el arma anunciada tenga dueño; el láser espera (120 ticks) a que cambie el arma anunciada | lag 5/5, lag_late 5/5 |
| 12 | `sc_shield` ~418, mash del paso 5 y final del guion | Real: (a) el escudo bajado tras el jab se miraba a los 450 ms de pulsar; (b) el mash para esquivar el aturdimiento del golpe fuerte duraba 40 ticks fijos y `stun_presses > 0` dependía de que el golpe llegara dentro de ellos; (c) el final contaba cambios del escudo del titere, cierres y castigos 400 ms después del último cambio | (b) `shield/strong_late` (`--strong-late=80`): `no pulso bloquear estando aturdido: la prueba no prueba nada`; (c) `shield/stall_late` (el host se queda parado 500 ms antes del último cambio): `cambios del escudo: 11 (12)`; (a) **no se pudo provocar**: un jab 40 ticks tarde (lo mínimo para pasar de 9950 ms) rompe también `el escudo se levanto 5 veces (6)` y el recuento del titere porque el guion está medido alrededor de él, y con `--net-sim` 300-380 ms solo en el cliente fallan las comprobaciones exactas del host | (a) espera con plazo (120 ticks) a que el jab se aplique en el defensor y entonces comprueba el escudo; (b) sigue machacando con plazo (120 ticks) hasta pulsar aturdido; (c) espera con plazo (`WAIT_TICKS`) a tener 7 cierres (6 con mala red), los castigos del atacante, 12 cambios del titere (4) y los golpes pendientes del host | strong_late 5/5, stall_late 5/5, host_attacks 5/5, client_attacks 5/5 |
| 13 | `sc_hit_pipeline` ~249 (peticiones falsas de después del golpe fuerte) | Real: (a) el host cerraba la ronda 300 ms después de enviarse la petición "desde lejos", así que una que tardara más llegaba ya fuera de PLAYING; (b) los descartes se contaban 1,5 s después de la de "fuera de PLAYING"; (c) la de lejos salía 1 s después de la hora del guion, no de colocarse de verdad | `hit_pipeline/forge_late` (`--far-late=60 --phase-late=200`): `descartes del host '...PHASE:2...'` y luego sin `PHASE`; `hit_pipeline/place_late` (2 clientes, 50 ms, `--place-late=120`): `el host acepto 8 golpes (se esperaban 7)`. Con un solo proceso tarde el guion viejo **pasaba** (el otro jugador ya está a 450 px) | el host espera (plazo `WAIT_TICKS`) a haber rechazado la de lejos antes de cerrar la ronda y la de fase antes de contar; los 1000 ms de la de lejos se cuentan desde la colocación real | forge_late 5/5, place_late 5/5, client_attacks 5/5, host_attacks 5/5 |
| 14 | `sc_ability_dash` ~563 (rival invencible, paso R) | Real: se colocaba al rival y se le embestía 60 ticks después a ciegas; si su proceso va tarde, la embestida pasa de largo y el host no descarta ningún golpe como `INVINCIBLE` | `ability_dash/rival_late` (`--rival-late=90`, 750 ms): `contra el invencible se propusieron 0 golpes (1)` y el host solo `ABILITY_UNUSED:1`; con 45 ticks el guion viejo pasaba | tras los 60 ticks de siempre se espera (90 ticks, dentro de los 2 s de invencibilidad) a ver al rival en su sitio (±8 px en x) | rival_late 5/5, user_host 5/5 |

- Fuera de la lista de la segunda tanda: `sc_guns2` (arreglado en la fila 11, tercera tanda).
- **Tercera tanda** (copia `fragile2`, sobre `c8f7a77`; commits `test(net): guns2 ...`, `shield ...`, `ability_dash ...`, `hit_pipeline ...`): filas 11 a 14. Cada
  arreglo se probó antes con el guion viejo y un proceso retrasado (en la tabla) y después 5 veces seguidas, el par original y su `_late`,
  con el candado `_heavy`. Pares nuevos al final de `$netPairs`: `guns2/lag_late`, `shield/strong_late`, `shield/stall_late`,
  `ability_dash/rival_late`, `hit_pipeline/forge_late` y `hit_pipeline/place_late` (M2 pasa de 149 a 155 pares). Opciones de prueba nuevas:
  `--give-late` (guns2), `--strong-late` y `--stall-ms` (shield), `--rival-late` (ability_dash), `--place-late`, `--far-late` y `--phase-late` (hit_pipeline).
  Para la comprobación del escudo bajado tras el jab (fila 12 a) no hay variante `_late`: no se pudo provocar sin romper otros pasos del guion.
- Comprobación final sobre el árbol de los cuatro commits: `fmt.ps1 -Write` (433 ya formateados), `check_rules.ps1` (`lint: OK 305 archivos, 9 reglas`),
  `run_tests.ps1` (`gut: tests=1871 failures=0`) y
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1871/1871 | M1 244/244 | M2 OMITIDO`.
  `-Only` (M1 y todos sus pares de M2, incluidos los `_late`): `Gate (parcial: shield): ... | M1 2/2 | M2 5/5`; `Gate (parcial: hit_pipeline): ... | M1 4/4 | M2 7/7`;
  `Gate (parcial: ability_dash): ... | M1 4/4 | M2 6/6`; `Gate (parcial: guns2): ... | M1 3/3 | M2 4/4`. El gate completo (con M2) lo corre quien integra.
- Comprobación final sobre el árbol del último commit: `fmt.ps1 -Write` (432 ya formateados), `check_rules.ps1` (`lint: OK 305 archivos, 9 reglas`),
  `run_tests.ps1` (`gut: tests=1862 failures=0`) y
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1862/1862 | M1 244/244 | M2 OMITIDO`.
  `-Only` de cada escenario tocado (M1 y todos sus pares de M2, incluidos los `_late` nuevos):
  `level_select` M1 2/2 M2 3/3; `lobby_flow` M1 1/1 M2 2/2; `net_play` M1 1/1 M2 4/4; `net_sync` M1 1/1 M2 5/5;
  `ability_dash` M1 4/4 M2 5/5; `weapon_pickup` M1 3/3 M2 6/6; `weapon_rules` M1 1/1 M2 5/5; `pistol` M1 3/3 M2 5/5;
  `melee_weapons` M1 3/3 M2 5/5; `guns` M1 6/6 M2 8/8; `weapon_drops` M1 16/16 M2 3/3.
  El gate completo (con M2) lo corre quien integra: M2 pasa de 134 a 148 pares (los 14 `_late` nuevos).

## Intermitente `thruster/lag` (copia `thrust`, 2026-10-15; sobre `c8f7a77`, pendiente de integrar)

El gate final dejó `thruster/lag` como intermitente (falló 1 vez, 5/5 al repetirlo; logs en
`.out\failures\20261015-012033_thruster_lag\`). Antes había fallado una vez `thruster/client_shoots`, igual.

- **Qué pasaba** (T4 de `sc_thruster`: cuatro propulsores seguidos, el tirador en el cliente, la víctima en el host):
  en los dos procesos `se pegaron 3 propulsores (se esperaban 4)`, `la victima llego a llevar 3` y el cuarto acabó por
  salirse del nivel (`8:5:1267.1:52.8:1058`): pasó por donde ya no estaba la víctima. Los tres primeros se pegaron a
  los 226, 231 y 254 ms de salir; en las corridas buenas el cuarto se pegaba a los 338-346 ms, ya junto al borde.
- **Causa** (del guion, no del juego): con tres propulsores empujando (3 × 800 px/s²) la víctima se aleja casi tan
  deprisa como vuela el cuarto (1000 px/s), así que alcanzarla o no es cuestión de milisegundos. En local, sin red
  (semilla 1), el cuarto la alcanza a los 733 ms de empezar la tanda, 16 ms después de que salga del suelo; si sale
  1 tick tarde la alcanza a los 783 ms ya fuera del suelo y con **2 ticks (17 ms) tarde no la alcanza nunca**. Alejar
  a la víctima del borde no cambia nada (la persecución es la misma: con `--late=4` falla igual con la víctima a 300 px
  del borde). Con mala red el host recibe cada petición de disparo con ±10 ms de jitter (en una sola corrida los
  disparos salen a `0 117 217 384` ms), y eso basta para que a veces no la alcance.
- **Demostración**: opción nueva `--late=<ticks>` (el proceso del tirador saca el último propulsor de T4 esos ticks
  después de lo que permite la cadencia). `thruster/lag_late` (`--late=5`) con el guion viejo falla con la misma firma
  que el gate: `8:5:1267.0:53.0:1058`.
- **Arreglo** (solo el guion): el proceso de la víctima la sujeta en su sitio hasta ver los cuatro pegados (plazo
  `STACK_HOLD_MS`, 1400 ms desde que se puede disparar) y entonces la suelta. Las comprobaciones de T4 no cambian
  (4 pegados, 4 a la vez, pierde una vida, desaparecen con ella sin explotar, ningún golpe). Los cuatro se pegan ahora
  a la víctima quieta (`stack_stuck` = `225@444 342@444 442@444 567@444`) y sale del nivel a los ~1360 ms de la
  tanda (antes ~1200-1300), dentro de la ventana de siempre. Medidas nuevas que se enseñan: `stack_fired_ms`,
  `stack_stuck`, `stack_edge_ms`, `stack_ko_ms`.
- **Repeticiones** (`run_net_pair.ps1`, con el candado `_heavy`): `thruster/lag` 10/10 seguidas y `thruster/lag_late`
  5/5 (más 1 suelta antes), todas con 4 pegados.
- **Resto de `thruster`, `rocket` y `grenade`**: revisados; no hay otra carrera de este tipo. Lo demás que se lee a hora
  fija tiene cientos de ms de margen (T1 del propulsor ≥ 120 ms en el peor caso de la espera de `until_seen`; C3 del
  lanzacohetes ~200 ms; las granadas, la mecha de 1500 ms con 700 ms de margen). Sin cambios.
- `thruster/lag_late` entra al final de los pares de `tools/run_net_pair.ps1` y de `tools/gate.ps1` (M2 pasa a 150).
- **Gates** (sobre `122a4f6`, cada corrida con el candado `_heavy` y con `_quiet` libre): `run_tests.ps1`
  `gut: tests=1871 failures=0`;
  `Gate (sin M2): import OK | lint OK | fmt OK | gut 1871/1871 | M1 244/244 | M2 OMITIDO`;
  `Gate (parcial: thruster): import OK | lint OK | fmt OK | gut OMITIDO | M1 3/3 | M2 4/4`;
  `Gate (parcial: rocket): import OK | lint OK | fmt OK | gut OMITIDO | M1 3/3 | M2 3/3`;
  `Gate (parcial: grenade): import OK | lint OK | fmt OK | gut OMITIDO | M1 3/3 | M2 3/3`.
  El gate completo (con M2, ahora 150 pares) lo corre quien integra.

## Mecánicas físicas: segunda tanda integrada (copia `physics`, 2026-10-15/16; sobre `065552e`)

Lo aparcado el 2026-10-14 en la etiqueta `wip-physics` (cajas, barriles, hielo y cadenas), puesto sobre `main`
con OK de Erick: **cuatro commits, uno por mecánica, cada uno con su gate completo**. `d82373b` (la base de
`wip-physics`) no está en la historia de `main` (se reescribió al integrar), así que no se rebasó: se aplicó
cada `wip` con `git cherry-pick --no-commit` y los arreglos de `5cf2001` se repartieron por mecánica.
Conflictos: solo `trap_authority.gd` (se quedan `TrapSfx` y `BoxAuthority`) y la tabla de temas de
`docs/MAPAS.md` (cuentas de `main`, piezas nuevas). Faltaba una coma en la lista de pares de `gate.ps1`
(después de `hit_pipeline/place_late`). `Protocol.VERSION` sube uno por commit: 17 cajas, 18 barriles,
19 hielo, 20 cadenas.

| Commit | Mecánica | Gate |
|---|---|---|
| `5b69fdd` | cajas físicas (`boxes`), `Protocol.VERSION` 17 | `gut 1886/1886` · `M1 246/246` · `M2 160/160` (a la primera) |
| `057ca91` | barriles (`barrel`) + `PropAuthority`, 18; y los arreglos de abajo | `gut 1899/1899` · `M1 248/248` · `M2 164/164` (al tercer intento: ver abajo) |
| `19b0aa4` | hielo rompible (`ice`), 19 | `gut 1905/1905` · `M1 250/250` · `M2 168/168` (a la primera) |
| `9e07bd7` | cadenas (`chain_platform`, `chain`), 20 | `gut 1911/1911` · `M1 252/252` · `M2 172/172` (a la primera) |

**Quien va subido a una caja que cae, en un cliente (la deuda de los 60 px).** Erick aceptó el 2026-10-15 dejar
el límite de 60 px del escenario y apuntarlo como deuda. En el gate de los barriles el par `mech_boxes/lag` lo pasó
(60.4-72.5 px, 3 de 6) y, en vez de subir el límite, se buscó la causa con una traza tick a tick:
- **Arreglada:** en el cliente la hora a la que se dibujan las cajas salía del reloj de red en ms enteros y avanzaba
  7-10 ms por tick (en vez de 8.33): la velocidad de la caja saltaba un 25 % de un tick a otro y el jugador, que
  solo puede ser empujado por el suelo, se despegaba poco a poco. Ahora avanza un tick exacto y se acerca a la
  pedida poco a poco (`BoxAuthority.next_render_ms`; por delante puede frenar hasta pararse, nunca retrocede) y la
  pose se mezcla dentro del ms (`sample_between`). Medido después: `lag` 27-36 px de error (antes 62-74),
  `puncher_client` 23-43 px, host 0 ticks sin pisarla. El límite sigue en 60.
- **Queda (deuda):** el cliente arranca la caja ya con ~26 px/s (el tramo recto desde la pose quieta,
  `WAKE_LEAD_MS`) y la caja da un pequeño frenazo cada 8 ticks: en el host las cajas llevan `LINEAR_DAMP` 0.2 y la
  caída libre del cliente (`LooseWeapon.Track`) no, así que llega antes a la pose siguiente y se queda en ella. Se
  arreglaría interpolando con la velocidad en los dos extremos (mandándola en el paquete 0xF1) o modelando el
  freno en `Track`, compartido con las armas: no se tocó en esta integración.

Dos pruebas de red frágiles que salieron en el gate de los barriles (ninguna de la física; el mismo patrón de leer a
una hora fija algo que cambia por red): `guns2` paso E (el cliente apuntaba "la última arma anunciada" a una hora
fija; ahora espera una distinta del láser) y `weapon_pickup` paso A (el cliente miraba a +2000 ms que el arma
siguiera suelta; ahora le basta haberla visto suelta y sin dueño antes). Verificadas 5/5 cada una.

Siguen sin hacer (como en `wip-physics`): empujar cajas andando, barriles que se mueven y de serpientes, hielo
resbaladizo, plataforma colgada que se inclina con una cadena rota, cadena suelta que se trepa. Nadie ha jugado
el nivel de prueba 201 a mano (`play.cmd --quick --level=201`).


Piezas **con estado y fisica** para recrear en funcionalidad Desierto, Oeste, Invierno y los mapas con cadenas de
Castillo y Lava. **No hay mapas nuevos**: cada pieza es un `kind` de `LevelDef.pieces` (y un `HazardAnchor.Kind`)
con sus parametros en un recurso; la guia para usarlas esta en `docs/MAPAS.md`, los numeros en `docs/TUNING.md`
("Mecanicas de mapa (segunda tanda)") y el cable en `docs/PROTOCOL.md` ("Mecanicas de mapa, segunda tanda").
Un commit `feat(levels): ...` por mecanica; `Protocol.VERSION` 20 (ver PROTOCOL).
Nivel de prueba aparte: `src/levels/level_mech2.tscn` (`LevelLoader.LEVEL_MECH2` = 201), con las piezas de las
cuatro mecanicas en fila (cajas a la izquierda, barriles, hielo y cadenas a la derecha).

- **Cajas fisicas** (`boxes`, Desierto). Las simula el host en un mundo de fisica aparte (solo cajas y geometria
  fija); en cada proceso, cada caja es un cuerpo cinematico que copia su pose (en los clientes, la que llega por el
  canal de estado mientras se mueven, como las armas sueltas). Quietas estan congeladas (no tiemblan ni gastan) y
  son solidas; mientras se mueven se atraviesan (se pisan por arriba) para no aplastar ragdolls. Se mueven con
  golpes (el que pega avisa al host), balas y explosiones; **no se empujan andando**. Quien esta encima de una caja
  que cae cae con ella. Como mucho 64 por mapa.
- **Barriles explosivos** (`barrel`, Oeste). Cualquier golpe, bala o explosion los enciende; parpadean y explotan
  1.2 s despues (en cadena, 250 ms) a la misma hora de red en todos los procesos: 25 % en el centro, 8 % en el
  borde, a nombre de quien lo encendio. Empujan cajas y rompen hielo y cadenas.
- **Hielo rompible** (`ice`, Invierno). 26 de aguante: dos golpes fuertes, cinco balas de pistola o un cohete
  cerca; el jab no le hace nada. Roto, deja de ser solido y quien estaba encima cae.
- **Cadenas** (`chain_platform` y `chain`, Castillo y Lava). Plataforma colgada de 1 o 2 cadenas (12 de aguante
  cada una: las balas que las cruzan, golpes fuertes, explosiones); se balancea un poco cuando alguien cae encima y
  cae con el cuando se rompen todas, hasta la geometria fija de debajo. Cadena suelta rompible (decorativa).

### Lo medido (segunda tanda)

En local (`tools\run_scene.ps1 -Scenario mech_...`, semillas 1 y 2, todo en verde):

| Escenario | Lo que da |
|---|---|
| `mech_boxes` | pila de 6 despertada sin empujarla: la de arriba se mueve 0.63 px y vuelve a estar quieta en 217 ms. Golpe fuerte a una torre de 4: se mueven las 4, la de arriba baja 192 px. Subido a una caja cuyo apoyo desaparece: baja 193 px con ella, 0 ticks sin pisarla. Cohete en el campo de 40: 40 despiertas a la vez, 28 se mueven mas de una caja; **0.24 ms por tick de `BoxAuthority`** (pico 0.56) y el tick entero de 0.99 a 1.20 ms (pared, headless). Al acabar, cada caja a 0.003 px de su ultimo reposo anunciado. Separacion maxima del ragdoll 0.18 px |
| `mech_barrels` | jab al barril: explota 1284 ms despues de apretar (1200 de mecha); el rival pegado recibe **25.0 % exactos** a nombre de quien pego. Bala de pistola a otro: explota 1217 ms despues del disparo y el de al lado, **250 ms justos despues**; el lejano sigue entero |
| `mech_ice` | jab: aceptado sin efecto (aguante 26). Dos golpes fuertes: 13 y 0; quien estaba encima cae (120 px en 0.5 s). Cinco balas al bloque: 20, 14, 8, 2, 0 |
| `mech_chains` | quien cae encima la balancea 6.2 px (maximo de datos: 8) y se para; dos balas por cadena: con una rota sigue colgada, con las dos cae con el rival encima 212 px hasta el suelo; dos balas rompen la cadena suelta |


### Decisiones tomadas sin ti en la segunda tanda, por si quieres otras

- **Todos los numeros son a ojo** (el original solo dice "barril: de 10 a 55 de dano").
- **Las cajas no se empujan andando ni las mueven los cuerpos**: solo golpes, balas y explosiones. Asi el host y
  los clientes las tratan igual (el cuerpo de un jugador de un cliente no existe en el host). Si se quiere empujar
  andando, habria que meter a los jugadores en la simulacion de las cajas (con el retraso de los titeres).
- **Una caja que se mueve se atraviesa** (como una plataforma: se pisa por arriba). Una caja que cae sobre alguien
  le pasa por dentro en vez de aplastarlo; una que vuela no le golpea ni le hace dano. Al quedarse quieta vuelve a
  ser solida en cuanto nadie esta dentro. Tampoco tapa balas mientras se mueve.
- **Las cajas solo se apoyan en geometria fija y en otras cajas** (no en hielo, barriles, fantasmas, pilares ni
  plataformas moviles).
- **Golpe fuerte a una caja: 910 px/s** (70 por punto de dano): con menos, una caja golpeada en medio de una torre
  arrastraba a las de encima y la torre no caia.
- **Los barriles no se mueven** (en el original si) y **no hay barriles de serpientes**.
- **El barril hace 25 % en el centro** (algo mas que un cohete, 16 %) y lanza como un cohete.
- **El hielo no resbala** (el original tampoco lo confirma) y el jab no lo rompe.
- **Las balas atraviesan las cadenas** y les quitan aguante; el jab no las corta.
- **La plataforma colgada cae entera** cuando se rompen todas sus cadenas (con una de dos rota no se inclina).
- **La cadena suelta solo se rompe** (no se puede trepar ni sostiene nada).

### Archivos compartidos tocados

`src/net/protocol.gd` (marca 0xF1, peticiones 150-151, eventos 150-152), `src/net/ragdoll_relay.gd` (ignora el
paquete de cajas), `src/levels/hazard_anchor.gd` (tipos 13-17), `src/levels/level_def.gd`, `src/levels/level_loader.gd`
(nivel 201), `src/levels/level_audit.gd` (piezas que son suelo; maximo de cajas), `src/levels/traps/trap_authority.gd`
(crea `BoxAuthority` y `PropAuthority`; `host_notice_blast` / `host_notice_bullet`; senales `traps_loaded` /
`traps_cleared`), `src/weapons/weapon_authority.gd` y `src/weapons/projectile_authority.gd` (avisan de balas y
explosiones), `src/stickman/stickman.gd` (`forget_oneway`), `tools/gate.ps1` y `tools/run_net_pair.ps1` (solo al final).

### Capturas (segunda tanda)

`tools\run_scene.ps1 -Scenario <escenario> -Visual -ShotTick <n> -Extra 'plan=shot'`; quedan en `.out\shots\`:

| Captura | Escenario | `-ShotTick` |
|---|---|---|
| `scene_mech_boxes_s1_visual.png` (torre derribada de un golpe fuerte y el campo de 40 cajas volando por un cohete) | `mech_boxes` | 735 |
| `scene_mech_barrels_s1_visual.png` (un barril explotando junto al siguiente, ya encendido) | `mech_barrels` | 680 |
| `scene_mech_ice_s1_visual.png` (losa de hielo agrietada por un golpe fuerte, con el rival encima) | `mech_ice` | 720 |
| `scene_mech_chains_s1_visual.png` (plataforma colgada con el rival encima y la cadena suelta) | `mech_chains` | 700 |

## Red local: IP mostrada y búsqueda entre cable y Wi-Fi (copia `physics`, 2026-10-17/18; sobre `4822ac5`)

Lo que vio Erick con la build del 2026-10-16 (anfitrión este PC por cable, el portátil por Wi-Fi): la sala mostraba
`172.20.64.1` y unirse con esa IP daba "NO SE PUDO CONECTAR"; con `192.168.20.45` sí entraba. Buscar partida no la
encontraba nunca, con el Firewall del portátil bien (Allow en Privada y Pública, ninguna regla Block).

- **IP mostrada** (`c09ad33`): era la primera IPv4 privada que daba Windows, y con WSL es la del vEthernet.
  Ahora `LanDiscovery.pick_lan_address` mira los adaptadores y salta los virtuales.
  `Gate: import OK | lint OK | fmt OK | gut 1914/1914 | M1 252/252 | M2 172/172 (intermitentes: guns2/host_shoots 5/5)`.
- **Buscar** (`4ee6ef5`): medido en este PC, el anfitrión sí emitía las balizas por la Ethernet (13 en 6 s desde
  192.168.20.45); no llegaban al portátil por Wi-Fi. Ahora quien busca además pregunta en directo a cada dirección
  de su red /24 y el anfitrión contesta solo a él (`docs/PROTOCOL.md`, "Preguntas"). Comprobado con la build: una
  pregunta a `192.168.20.45:24567` recibe la baliza. **Falta que Erick lo pruebe entre el PC y el portátil.**
  `Gate: import OK | lint OK | fmt OK | gut 1918/1918 | M1 252/252 | M2 172/172 (intermitentes: ko_stocks/m3 5/5, melee_weapons/client_attacks 5/5)`.
- `Protocol.VERSION` sigue en 20 (la búsqueda va aparte y la baliza ya lleva la versión): la build del
  2026-10-16 y la nueva juegan juntas por IP; para que buscar funcione entre cable y Wi-Fi, las dos tienen que
  ser la nueva.
- Intermitentes nuevos de estos dos gates (pasaron 5/5 al repetir; nada que ver con la red local): `guns2/host_shoots`,
  `ko_stocks/m3`, `melee_weapons/client_attacks`. Logs en `.out\failures\` de la copia `physics`.

## Nombre: Super Stick Brawl (sub-fase 11a, 2026-10-18; commit `9a85923`)

Erick eligió el nombre el 2026-10-18 (sin "Stick Fight" ni "Smash"). No se encontró ningún juego con ese nombre
exacto (el más parecido: "International StickBrawl Tournament" en itch.io); **no se han mirado USPTO ni EUIPO**, y
"Super … Brawl" recuerda a *Super Smash Bros. Brawl*: comprobarlo antes de publicar.

- Cambia: título de la ventana (`config/name`), título del menú, `super-stick-brawl.exe` / `.pck` y
  `super-stick-brawl-win64.zip`, y el texto del README de los sonidos.
- No cambia: la carpeta de datos (`%APPDATA%\stick-brawl`, `custom_user_dir_name`: se conservan opciones y
  mandos), la carpeta del repo, la baliza `SBLAN1` ni `Protocol.VERSION` (20: juega con las builds anteriores).
- Las propiedades del `.exe` en Windows siguen diciendo "Godot Engine": escribir el nombre (y el icono) dentro del
  `.exe` necesita `rcedit`, descarga sin aprobar. Con el `.exe` renombrado, Windows vuelve a preguntar por el
  Firewall en cada PC.
- `Gate: import OK | lint OK | fmt OK | gut 1918/1918 | M1 252/252 | M2 172/172`; `export.ps1` y `smoke_build.ps1`
  (los dos modos) en verde.

Siguiente (plan aprobado por partes): 11b EOS base (descarga de EOSG 2.3.1 con OK; Erick crea la cuenta de
desarrollador de Epic y el producto), 11c EOS partidas, 11d itch.io (Erick crea la cuenta y la página).

## EOS base (sub-fase 11b, 2026-10-18; CERRADA el 2026-10-18)

Plan aprobado por Erick el 2026-10-18; descarga de EOSG 2.3.1 aprobada (12 596 288 bytes, SHA-256 en
`VERSIONS.md`). Decisión técnica en ADR-008: solo la parte nativa de EOSG, sin sus scripts ni sus 10 autoloads.

- `src/net/transports/eos_service.gd`: inicia el SDK, crea la plataforma y entra de forma anónima con el Device ID del
  PC (sin cuenta de Epic). Sin `start()` no toca el SDK. Credenciales en `data/eos/credentials.cfg` (no se versiona;
  plantilla `credentials.example.cfg`); se exportan con la build.
- `tests/unit/test_eos_service.gd`: la extensión carga y existe `EOSGMultiplayerPeer`; credenciales buenas, rotas,
  incompletas y la plantilla; sin credenciales no se toca el SDK.
- `sc_eos_login` (a mano, fuera del gate): sin credenciales falla limpio ("faltan credenciales"); **con las de Erick
  aún no se ha corrido**: verde = `EOS OK <id>` en menos de 15 s.
- Build: el zip lleva `EOSSDK-Win64-Shipping.dll`, `libeosg` (release), `xaudio2_9redist.dll` y la licencia de EOSG;
  pasa de 44,5 a 53,5 MB; `smoke_build` en verde con la extensión cargada.
- `Gate: import OK | lint OK | fmt OK | gut 1922/1922 | M1 252/252 | M2 172/172`.

**Lo que falta para cerrar la 11b:** Erick crea en el Epic Developer Portal la organización, el producto "Super Stick
Brawl" y un cliente con la política Peer2Peer, escribe los 5 valores en `data/eos/credentials.cfg` (en la carpeta de
`main`) y se corre `tools\run_scene.ps1 -Scenario eos_login -Seconds 30`. Si la política Peer2Peer no basta o el
inicio anónimo no es el de Device ID, se para y se le cuenta.

**Cierre de la 11b (2026-10-18).** Con las credenciales de Erick (producto "Super Stick Brawl", cliente
"Super Stick Brawl - jugadores" con política Peer2Peer; sandbox y deployment **Live**: en el portal solo salía ese),
`tools\run_scene.ps1 -Scenario eos_login -Seconds 600` da `EOS OK <id>` en 1233-1272 ms: entrada anónima con el Device
ID, sin cuenta de Epic. (Con `-Seconds 40` el juego se cerraba antes de que EOS contestara: con `--fixed-fps` los ticks
van más deprisa que el reloj.) Cerrar con el login a medias daba líneas ERROR; arreglado en el commit
`fix(net): do not release the EOS platform with a login in flight`
(`Gate: import OK | lint OK | fmt OK | gut 1923/1923 | M1 252/252 | M2 172/172 (intermitentes: weapon_pickup/m3 5/5)`;
el primer intento falló en M1 `mech_boxes` s2 por rendimiento con Atomic Heart y Roblox abiertos: sola, 2,1-2,3 ms).
Pendiente antes de publicar: separar un sandbox de desarrollo del Live.

## Partidas por internet con EOS (sub-fase 11c, 2026-10-19; CERRADA el 2026-10-19)

Plan aprobado por Erick el 2026-10-19 (un cambio al hacerlo: en vez de dos cajas nuevas, **una caja "INTERNET"**
en la sala online, a la izquierda, que abre un recuadro con "Crear partida" y el campo del código para "Unirse":
la sala online ya tenía crear, buscar y unirse por IP).

- Nuevos: `src/net/transports/eos_transport.gd`, `src/net/transports/eos_room.gd`, `src/lobby/code_overlay.gd`,
  `tests/unit/test_eos_room.gd` y `src/debug/scenarios/sc_eos_room.gd` (prueba a mano). Retocados:
  `src/autoload/net_manager.gd` (`use_transport`), `src/lobby/arena_lobby.gd` (la caja, el recuadro, el código en
  pantalla y no anunciar en la red local), `src/net/transports/eos_service.gd` (`platform_closing`,
  `is_platform_ready`). Cómo funciona: `docs/PROTOCOL.md`, "Por internet con Epic Online Services".
- Comprobado en este PC con las credenciales de Erick (dos procesos, mismo Device ID): sala creada en ~2 s y
  encontrada por el código desde el otro proceso en ~1,4 s con el dueño correcto; cerrar con la sala creándose o
  abierta no deja líneas ERROR (al principio sí: `s_lobbyInterface is null`, la sala se borraba con la plataforma
  ya cerrada; arreglado antes del commit).
- `Gate: import OK | lint OK | fmt OK | gut 1930/1930 | M1 252/252 | M2 172/172 (intermitentes: weapon_pickup/client_throws_late 5/5)`.

**Para cerrar la 11c (Erick):** build nueva en los dos PCs; el portátil en **otra red** (datos del móvil); este PC:
caja INTERNET → Crear partida; el portátil: caja INTERNET → el código → Unirse. Verde: los dos en la misma sala,
una ronda jugada y el ping en la ayuda de red. Si falla por permisos, revisar en el portal que la política del
cliente permite salas (Lobbies) y P2P.

**Cierre de la 11c (2026-10-19).** Erick lo probó con la build del 2026-10-19 y dos PCs en **redes distintas**
(el portátil en otra red): creó la partida por internet en este PC, se unió desde el portátil con el código y
jugaron. Queda por hacer, cuando toque: separar un sandbox de desarrollo del Live antes de publicar, y la 11d
(itch.io).

## Lore y jefes (sub-fases L1-L7, desde el 2026-10-19)

El lore lo decidió Erick el 2026-10-19 y está en `docs/LORE.md`. Va sin texto en el juego: la corona cae del cielo,
cuatro clanes sin nombre, el viaje de la corona por los temas y los guardianes del trono. Plan en siete sub-fases,
cada una con su gate y su commit: L1 introducción y mural, L2 ceremonia, L3 final oculto, L4 fondos por tema,
L5 base de jefes y el Portero, L6 la Armadura y el Bufón, L7 el Trono, su escenario de red y los docs.

**L1 (commit `b9f5cc8`).** La primera vez que se abre el juego sale una escena muda de 15 s
(`src/ui/intro_overlay.gd`). Cualquier tecla, botón del ratón o del mando la salta. En ella la corona cae en el claro
del bosque, llegan los cuatro clanes, se pegan y Azul se la queda. Después la misma historia da vueltas en un mural
tenue detrás de los jugadores, en la sala local (`src/lobby/crown_loop.gd`). Las escenas son funciones puras de la
hora (`src/fx/mute_scene.gd`) con el dibujo del stickman del juego y poses de guion (`src/fx/scene_pose.gd`). El
progreso del lore (introducción vista, victorias, final visto) va en `settings.cfg`, sección `progress`. Con
`--scenario`, `--quick`, `--host`, `--join` o `--no-intro` la introducción no sale sola. Escenario nuevo
`lore_intro` en el gate. Capturas mirando el resultado: el mural se subió al hueco libre encima del letrero
"MUÉVETE PARA ENTRAR" (`CROWN_LOOP_HEIGHT` 0,31).
`Gate: import OK | lint OK | fmt OK | gut 1938/1938 | M1 253/253 | M2 172/172`.
Pendiente de Erick: ver la introducción y decir qué cambiaría (Erick preguntó por un video hecho con IA. Se quedó por
código para que case con el estilo y se reutilice en la ceremonia y en el final. La IA se dejó para un tráiler).

**L2 (commit `e3d1605`).** Ceremonia de la corona en los resultados (`src/fx/crown_ceremony.gd`, en
`ResultsOverlay`): encima de "GANADOR", el ganador en su color levanta la corona, se la pone y lo celebra; los demás,
en sus colores, tirados a los lados. 2,4 s (cabe en MATCH_END). Escenario `lore_ceremony` (semillas 1 y 2).
`Gate: import OK | lint OK | fmt OK | gut 1942/1942 | M1 255/255 | M2 172/172 (intermitentes: hit_feel/host_attacks 5/5, melee_weapons/lag_late 5/5)`.

**L3 (commit `352e5cf`).** Final oculto (`src/ui/ending_overlay.gd`, `src/lobby/lore_progress.gd`): cuenta una
victoria por partida ganada por un jugador de este PC (no las de otros PCs ni empates); la décima lo desbloquea y sale
al volver al lobby. Rojo lleva la corona al trono entre los guardianes dormidos, brilla, y Amarillo aparece de un Blink
y se la lleva. Cualquier tecla lo salta. Después queda una corona sin rótulo en la sala local para volver a verlo.
Escenario `lore_ending`. El primer gate salió verde sin el escenario en la lista (la edición de `gate.ps1` no llegó
a aplicarse); se añadió y se repitió entero.
`Gate: import OK | lint OK | fmt OK | gut 1947/1947 | M1 256/256 | M2 172/172`.

**L4 (commit `eb3d160`).** El viaje de la corona en el fondo de cada tema (`src/fx/theme_story.gd`, hijo de
`Backdrop`): un dibujo tenue por tema, sin texto (el hoyo del bosque, las coronas falsas de la fábrica, el trono vacío
del castillo, las siluetas de los guardianes en Jefes...). Con la mezcla lineal de HDR 2D, 20 % se confundía con las
plataformas: va al 3,5 % (los rellenos, a la mitad). Excepción anotada en `docs/ESTILO.md`. `maps_smoke` lo comprueba
en cada mapa.
`Gate: import OK | lint OK | fmt OK | gut 1950/1950 | M1 256/256 | M2 172/172 (intermitentes: melee_weapons/lag_late 5/5)`.

**L5 (commit `14cd0b8`).** Base de jefes y el Portero. `MechBoss` (`src/levels/mechanics/mech_boss.gd`) es una
trampa viva: su patrón es función pura de la hora de la ronda; los golpes fuertes, las balas y las explosiones le
quitan aguante (`MechGuardian`: 60, mareo 3000 ms, el jab no cuenta); a 0 el host lo marea hasta una hora de red que
va en el `PROP_STATE`, y al pasarla lo despierta entero (`PropAuthority.host_wake_bosses`). El Portero
(`boss_doorkeeper`, golpe 47) levanta los brazos y pega al suelo: dos ondas a ras de suelo que se saltan. Mapa
"La puerta del castillo" (160). Sonido `trap_boss_hit`. `Protocol.VERSION` 21. Semillas nuevas del tema Jefes:
`maps_smoke` 110, `weapon_drops` 510 y 610.
`Gate: import OK | lint OK | fmt OK | gut 1954/1954 | M1 259/259 | M2 172/172` (el primer intento falló en M2 por
3 pares de tiempos ajenos a los jefes; el segundo, limpio).

**L6 (commit `4043c66`).** La Armadura Vacía (`boss_armour`, golpe 48: espada bumerán a la altura del pecho, un lado
y el otro por turnos; mareada se le cae el casco) y el Bufón (`boss_jester`, golpe 49: tres lanzamientos por vuelta
con sombra donde caen, tartas y bombas de broma, sin azar). Mapas "La armería" (161) y "La sala del bufón" (162).
`Protocol.VERSION` 22.
`Gate: import OK | lint OK | fmt OK | gut 1957/1957 | M1 259/259 | M2 172/172 (intermitentes: weapon_pickup/host_throws 5/5)`
(tercer intento: los dos primeros fallaron en M2 por 3 pares de tiempos cada uno, distintos cada vez y que sueltos
pasan; ver la deuda de abajo).

**L7 (commit `900bc8a`).** El Trono (`boss_throne`, golpe 50: abre los ojos tallados y aplasta su asiento; lanza
hacia fuera), mapa "El salón del trono" (163), y el escenario de red `boss` (`src/debug/scenarios/sc_boss.gd`, en
160): la onda del Portero da una vez, cinco golpes fuertes entre ondas lo marean (47, 34, 21, 8, 0), mareado no da y
al pasar la hora vuelve entero (60); igual en todos los procesos (casos `striker_host`, `striker_client`, `lag`,
`striker_host_late`). `Protocol.VERSION` 23.
`Gate: import OK | lint OK | fmt OK | gut 1958/1958 | M1 261/261 | M2 176/176`.

**Deuda abierta por esta tanda.** Desde el 2026-10-19 los pares de red M2 fallan más (9 al día frente a 1-4): deslices
de tiempo (avisos que salen −13/−15 ms, un tic del reloj de Windows de 15,6 ms; una granada a 183 ticks en vez de
180 ± 2; esperas agotadas), cada vez en pares distintos, y sueltos pasan. No es potencia (Ryzen 7 7800X3D). Propuesto
como tarea aparte: hacer esas pruebas tolerantes a la granularidad del reloj sin bajar umbrales sin el OK de Erick.

**Pendiente de Erick:** jugar los cuatro mapas de Jefes (`play.cmd --quick=2 --level=160`, 161, 162, 163) y decir si
los guardianes son justos y divertidos; ver la intro, la ceremonia y el final (para forzarlo: 10 victorias, o
`progress` en `settings.cfg`); build nueva y prueba online con el portátil antes de subirla a itch.io (la versión de
protocolo cambió: las builds viejas ya no se conectan con la nueva).

**Intro rehecha (2026-10-20/21, commit `7000834`).** Erick vio la intro de L1 y la encontró fea: el muñeco "se partía
por la mitad" al caer (la pose LIE tenía torso y piernas hacia el mismo lado) y Verde tiraba a Rojo sin tocarlo.
Se rehízo en tres rondas, revisando cada una fotograma a fotograma (modo captura de `sc_lore_intro`: `--frames=`)
y con su visto bueno en el juego antes del gate:
- `MuteScene`: aceleración y frenado, seguimiento (cabeza y puntas llegan tarde), giro del cuerpo entero (`tilt`),
  vuelos en arco, parones, cámara lenta, cámara virtual con zoom, imágenes fantasma, efectos (impacto con luz,
  polvo, onda, grietas, líneas de velocidad, Blink, Onda de choque), sombras, brillo de la corona, fondo por capas
  con profundidad y sonidos sincronizados (solo la intro: el mural es mudo).
- `ScenePose`: poses tumbadas rectas y poses nuevas (patada, uppercut, embestida, derrape, onda, brazos cruzados,
  enfado, burla...).
- La intro (16 s de escena, ~19 s con la cámara lenta) cuenta una pelea completa con las cuatro habilidades; el
  mural, la misma historia en pequeño. Pruebas: cada golpe declarado (`mark_contact`) toca de verdad y ninguna caída
  (`mark_fall`) dobla el cuerpo.
- El primer gate falló por mi culpa: `lore_intro` esperaba los tiempos viejos; ahora mira la hora de la escena.
`Gate: import OK | lint OK | fmt OK | gut 1961/1961 | M1 262/262 | M2 176/176`.
Quedó fuera (propuesto): un arma que cae del cielo en la intro.

## Parcial de Diseño Multimedia y Videojuegos: P3 y relevo al PC de referencia (2026-10-23)

Erick trabajó hoy en un PC distinto (AMD Ryzen 3 PRO 4350G, 4 núcleos, 8 GB, Windows 10 Pro), con un clon nuevo en
`C:\Users\Usuario\Documents\stick-brawl`. Contexto: la guía del parcial (FESC, docente Yeison Sanabria Ascanio) pide un
documento de ingeniería y un build con cinco elementos obligatorios. **Grupo de 3:** Erick Ocampo (líder técnico y
desarrollo), Daniel Arteaga (calidad y pruebas) y Andres Rodriguez (diseño y documentación).

**Decisiones de Erick de hoy** (van al documento; ADR-010 a ADR-013 en `docs/adr/` cuando llegue la documentación):
- Se queda Godot 4.7.2 aunque la guía pide 4.5. Rapier 0.36 exige 4.7 (`compatibility_minimum = 4.7`).
- Los stickman siguen siendo ragdoll (RigidBody2D + PinJoint2D). No se añade ningún CharacterBody2D.
- La narrativa muda (intro, mural, ceremonia, final oculto) vale como "historia implementada". Referente: *Untitled Goose
  Game*.
- **Se usan ramas y pull requests desde ahora:** la guía pide al menos 8 PR revisados por otro integrante. `CLAUDE.md`
  todavía dice "una sola rama": que Erick lo actualice.
- El gate completo, las releases y la subida a itch.io se hacen en el PC de referencia (Ryzen 7 7800X3D).

### Lo que trae esta rama (`feat/p3-input-map`)

1. **P3, Input Map** (`wip(input)`): 18 acciones `kb1_*` y `kb2_*` en `project.godot` (`[input]`), con las mismas
   teclas de antes. `KeyboardInputProvider` las lee del Input Map (`get_action_keys`, `get_action_mouse_buttons`, por
   tecla física: las dos disposiciones comparten teclado) y `ControlsScreen` muestra lo que dice el Input Map. Prueba
   nueva `tests/unit/test_input_map_actions.gd` (7 pruebas). El mando sigue con las constantes de `GamepadInputProvider`
   (no está en el Input Map).
   Gate en este PC: `Gate: FAIL en M1 perf4 seed 1 | import OK | lint OK | fmt OK | gut 1968/1968`. `perf4` dio 1,745
   ms por tick (y 1,756 ms suelto, con `run_scene.ps1 -Seconds 32`), con un umbral de 1,5 ms medido en el Ryzen 7 (1,19
   ms). `sc_perf4` no usa el teclado, así que el fallo es de este procesador, no de P3. Erick decidió no tocar el umbral
   y pasar el gate completo en el PC de referencia.
2. **Herramientas del documento** (`wip(docs)`): `tools/build_docs.ps1` (diagramas PlantUML a PNG, capítulos Markdown de
   `docs/parcial/` a `.docx` y PDF con Word), `tools/docs/build_doc.py` (conversor con la biblioteca estándar de Python),
   `tools/docs/word_update.js` (Word por JScript: aquí la interfaz COM tipada de Word no carga) y
   `tools/docs/burndown_chart.py`. `VERSIONS.md` registra PlantUML 1.2025.4 y gh 2.102.0. También se descargaron, con su
   hash comprobado, las plantillas de exportación 4.7.2, butler 15.32.0 y GDScript-formatter 0.27.0 (ya estaban en
   `VERSIONS.md`).

### Qué hacer en el PC de referencia

1. **Integrar P3.** `tools\import.ps1` y `tools\gate.ps1` completos. Con el gate en verde, reescribir los dos commits
   `wip` como `feat(input): read keyboard bindings from the Input Map` y `chore(docs): add the document build tools`,
   con su línea `Gate:`, y entrar a `main` por un PR revisado por Daniel o Andres. Después, release intermedia
   **v0.3.0**: tag anotado, `tools\export.ps1`, zip adjunto con `gh release create` y subida a itch.io (`docs/ITCH.md`).
2. **P1: pausa y reinicio.** Solo en partida local (`NetManager` sin sesión de red): Esc o Start abren `MatchMenu` y
   pausan el árbol de verdad (`get_tree().paused`). `MatchMenu`, la UI y `GameFeel` siguen con
   `PROCESS_MODE_ALWAYS`; `DebugHarness` ya cuenta ticks en pausa. Hay que añadir la opción **"Reiniciar ronda"** (local
   o anfitrión): todos a 0 % y con las vidas completas. En red no hay pausa, y el aviso pasa a decir "En linea la
   partida no se pausa". De paso, corregir el texto del cliente "vuelves al menu principal" (vuelve a su sala; DT-12).
   ADR-013 (pausa local) contradice `docs/PLAN.md:251-252`: hay que anotarlo.
   Gate propuesto:
   - Con pausa, ningún cuerpo se mueve más de 1 px en 240 ticks.
   - Al reanudar, el movimiento vuelve en 2 ticks o menos.
   - "Reiniciar ronda" deja a todos con 0 % y las vidas completas.
   - Escenario nuevo con otro nombre, porque `pause` ya existe y es la sonda del motor (`sc_pause.gd`).
3. **P2: créditos.** Botón **"Creditos"** en `LobbyMenu`, que es el menú que ve el jugador; `MainMenu` solo sale con
   `--classic-menu`. Abre una pantalla con:
   - el equipo (3 integrantes y su rol);
   - el motor y las dependencias con su licencia: Godot (MIT), Godot Rapier Physics (MIT, más Apache 2.0 de `rapier` y
     `salva` según `addons/godot-rapier2d/THIRDPARTY.txt`), EOSG (MIT), EOS SDK (licencia de Epic) y el redistribuible
     `xaudio2_9redist.dll`;
   - Open Sans (SIL OFL 1.1, la fuente por defecto de Godot);
   - arte, sonido y música hechos por código;
   - la declaración de uso de IA en el desarrollo.

   GUT no va porque no entra en la build. Hay que corregir también `CREDITS.md` (falta Apache 2.0, y GUT trae fuentes
   OFL). Gate: se abre y se cierra con teclado y con mando, y salen todas las licencias.
4. **v1.0.0:** con P1, P2 y la documentación en `main` hay que hacer:
   - tag anotado `v1.0.0`;
   - release con el zip;
   - subida a itch.io;
   - video demo de 3 a 5 minutos en el nivel 160 "La puerta del castillo", el nivel completo elegido para la Tabla 3;
   - Daniel ejecuta los casos funcionales y el playtesting con 5 testers externos.

### Documentación (sigue en el PC de hoy)

Se escribe en `docs/parcial/` (capítulos en Markdown, `_ids.md` con todos los ID y `_hechos/` con los inventarios),
`docs/diagramas/` (PlantUML), `docs/adr/`, `README.md` y `CHANGELOG.md`. Llegará en otra rama. Describe P1 y P2 como
pendientes (RF-06, RF-07 y RF-11, entre otros): al construirlos hay que pasar su estado a "Implementado" y rellenar
sus `[PENDIENTE]`.

### P3 integrada en el PC de referencia (2026-10-23)

- Gate completo en este PC (Ryzen 7 7800X3D, Windows 11): `Gate: import OK | lint OK | fmt OK | gut 1968/1968 |
  M1 262/262 | M2 176/176`, sin intermitentes. `perf4` pasa aqui (media 0,83 ms en tres corridas sueltas del mismo dia):
  el fallo del otro PC era de ese procesador, como se supuso. No se toco ningun umbral.
- Los dos commits `wip` no se reescribieron: la rama ya estaba en GitHub y reemplazarla exige un push forzado. Erick
  eligio dejarlos y fusionar el pull request con "Squash and merge", que deja en `main` un solo commit `feat(input)`
  con la linea `Gate:`. Encima va `c3b181f`, con un arreglo de una linea en `tools/docs/build_doc.py` (una viñeta de
  varias lineas se partia en el PDF: la continuacion pedia 3 espacios y los capitulos usan 2).
- Entra a `main` por pull request revisado por Daniel o Andres. Siguen, encadenadas sobre esta rama: P1 (pausa local y
  "Reiniciar ronda"), P2 (pantalla de creditos y licencia de Godot en el zip), P4 (golpes en todo el cuerpo y a un
  rival tumbado) y P5 (aviso de "sin balas"), cada una con su rama, su gate y su pull request.

### P1: pausa local y "Reiniciar ronda" (2026-10-23/24, rama `feat/p1-pause`)

- En una partida en este PC (sin red), Esc o Start abren el menu de la partida y la ponen en pausa: el arbol se para
  (`get_tree().paused`) y tambien la hora de la partida (`NetManager.set_clock_frozen`), porque el reloj de la ronda, las
  reapariciones, los cooldowns y las trampas se calculan con ella y saltarian al seguir. El menu, los sonidos, la
  musica, NetManager, GameFeel y DebugHarness siguen (`PROCESS_MODE_ALWAYS`). En red no hay pausa y el menu dice "En
  linea la partida no se pausa". `docs/PLAN.md` anota el cambio (antes `paused` estaba prohibido en partida).
- "Reiniciar ronda" (partida local o anfitrion), con confirmacion: `RoundFlow.host_restart_round` vuelve a anunciar
  LOADING con la misma ronda y el mismo nivel, y el resto es el camino de siempre (nivel recargado, todos al 0 % y con las
  vidas completas, cuenta atras).
- F2 y F3 se leen ahora con la senal `physics_frame` del arbol, para que funcionen tambien en pausa. El texto del
  cliente al salir dice que vuelve a su sala (DT-12).
- Pruebas nuevas: `test_pause_clock.gd` (5) y `sc_pause_local` (M1): con pausa ningun cuerpo se mueve mas de 1 px en 240
  ticks y la hora no avanza; al quitarla, el stickman se mueve en 2 ticks; "Reiniciar ronda" deja 0 % y vidas completas.
  `sc_match_menu` comprueba ademas la pausa en la cuenta atras y en el fin de ronda, y en red que no hay pausa.
- Gate: `import OK | lint OK | fmt OK | gut 1975/1975 | M1 263/263 | M2 176/176 (intermitentes: ko_stocks/m3 5/5)`.
  `ko_stocks/m3` ya era intermitente antes (relevo del 2026-10-14).

### P2: pantalla de creditos (2026-10-24, rama `feat/p2-credits`)

- `CreditsScreen` (`src/ui/credits_screen.gd`): pantalla fija, sin animacion, con el equipo, cada dependencia con su
  licencia (Godot MIT, Godot Rapier Physics 2D MIT, Rapier y Salva Apache 2.0, EOSG MIT, EOS SDK de Epic,
  xaudio2_9redist.dll), Open Sans (SIL OFL 1.1), el arte y el sonido hechos por codigo y el uso de IA. Se abre desde el
  menu de la sala (`LobbyMenu`, entrada "Creditos" debajo de "Opciones"), que es el menu principal del juego; Erick lo
  eligio asi. "Volver", Enter, Esc o B la cierran; Start cierra todo el menu.
- `licenses/godot-LICENSE.txt` va en el zip (carpeta `licenses`), junto a las de Rapier y EOSG: Godot pide que su
  licencia viaje con el juego. `CREDITS.md` suma Rapier y Salva (Apache 2.0) y las fuentes OFL de GUT.
- Pruebas nuevas: `test_credits_screen.gd` (5) y `sc_credits` (M1, semillas 1 y 2: teclado y mando, contenido y que
  todo quepa en pantalla). `arena_lobby` y `arena_rooms` cuentan la entrada nueva del menu.
- Gate: `import OK | lint OK | fmt OK | gut 1980/1980 | M1 265/265 | M2 176/176`.

### P4: golpes en todo el cuerpo y a un rival tumbado (2026-10-24, rama `feat/p4-hitbox`)

- `Hurtbox` cubre ahora los 11 segmentos del stickman (cabeza, pecho, cadera, brazos y piernas), no solo cabeza, pecho y
  cadera: un brazo estirado o una pierna reciben golpes y balas. El dano y el lanzamiento no cambian (se calculan con el
  golpe, no con la zona tocada).
- `Hitbox` lleva una segunda capsula, "LowShape", a la altura de los tobillos (`Stickman.get_hitbox_low_drop`). Se
  enciende solo cuando el golpe va mas o menos en horizontal (pendiente <= 0,5): asi un golpe da a un rival tumbado en
  el suelo, cosa que antes no pasaba (decision de 4c). Apuntando hacia arriba o hacia abajo no se usa.
- Escenario nuevo `limb_hits` (M1, semillas 1 y 2) con un titere en poses hechas a mano: tumbado, con el brazo
  estirado, en el aire, y disparos a la altura de la espinilla y del antebrazo.
- Tres pruebas que ya existian cambiaron porque el blanco es mas grande. `test_hit_detection` cuenta 11 zonas propias
  en vez de 3. En `aim_punch`, el caso "golpe hacia el lado contrario no da" pone al titere a 160 px en vez de 60
  (a 60 sus piernas atravesaban al atacante y el golpe las tocaba). En `pistol`, el disparo desviado que debe fallar
  pasa de 15 a 25 grados: a 300 px, 15 grados caen sobre una pierna. Es la montura de la prueba, no un umbral del
  juego; Erick lo revisa.
- Gate: `import OK | lint OK | fmt OK | gut 1983/1983 | M1 267/267 | M2 176/176`.

### P5: aviso de "sin balas" (2026-10-24, rama `feat/p5-empty-gun`)

- `EmptyGunMarker` (`src/weapons/empty_gun_marker.gd`, lo crea `WeaponAuthority`): encima de la cabeza de cada jugador
  de este PC que lleva un arma de gatillo vacia se escribe "SIN BALAS" y debajo la tecla o el boton para lanzarla ("F:
  lanzar", "B: lanzar", "RB: lanzar"), sacada del dispositivo de ese jugador. Cada clic en vacio
  (`WeaponAuthority.dry_fired`) lo hace latir 0,3 s. Cuenta las balas que predice este PC, asi que sale en el mismo tick
  de la ultima bala. Nunca con la pistola dorada (balas infinitas) ni con armas cuerpo a cuerpo. Erick eligio el rotulo
  sobre el jugador.
- El contador del HUD con el arma vacia es un 0 rojo mas grande (`AmmoHud.FONT_SIZE_EMPTY`).
- El aviso va a 82 px sobre la cabeza: a 58 la pistola apuntando hacia arriba tapaba "F: lanzar" (visto en la captura
  `.out\shots\p5_sin_balas.png`).
- Pruebas nuevas: `test_empty_gun_marker.gd` (4) y `sc_empty_gun` (M1): no sale con balas, sale en el tick de la ultima,
  late con el clic en vacio, se va al lanzar el arma y nunca sale con la pistola dorada ni con la espada. Sin probar:
  que en red solo lo vea el PC del jugador.
- Gate: `import OK | lint OK | fmt OK | gut 1987/1987 | M1 268/268 | M2 176/176`.

### P6a: el cuerpo como el original (2026-10-24, rama `feat/p6a-body`)

- Erick pidio que las animaciones no se vieran "planas" frente a *Stick Fight*. Se grabo el original (50 s, solo para
  medir, fuera del repo) y Gemini comparo los dos videos. Lo que cambia (detalle y numeros en `docs/TUNING.md`, "Cuerpo
  como el original"):
  - de pie, recto y quieto (sin respirar ni balancearse); cabeza y brazos firmes tras 60 ticks quieto;
  - en el aire el cuerpo gira libre (lo que lo mantiene derecho queda al 10 %);
  - aterrizaje mas hondo y lento; el golpe fuerte lanza todo el cuerpo (77 grados de inclinacion);
  - un golpe de jugador hace girar el cuerpo entero (mas cuanto mas fuerte) y abre brazos y piernas; uno fuerte deja
    0,5 s de peso muerto. Las trampas no hacen girar el cuerpo entero (volvian a caer en los pinchos).
- Escenario nuevo `body_feel` (M1) y `test_body_feel.gd`. `motion` invierte sus tres umbrales de reposo (OK de Erick).
  El propulsor empuja 950 px/s^2 (antes 800; sigue sin levantar a nadie solo). `punch` recoloca al rival 3 ticks antes
  de cada golpe (antes 8).
- Costo seis gates: cada fallo destapo algo (retroceso de la escopeta, propulsor, trampas, brazo apuntado, jab en
  rafaga en red, un valor de prueba olvidado). Todo esta en `docs/TUNING.md`.
- Gate: `import OK | lint OK | fmt OK | gut 1996/1996 | M1 270/270 | M2 176/176 (intermitentes: mech_platform/rider_host 5/5)`.
- Pedidos de Erick para despues, cada uno en su sub-fase: P6b (arco blanco del puno y manchas del color del golpeado,
  ya escrito); P7 trampas que castigan (lava y laseres matan; pinchos, sierra y bola de pinchos mucho mas dano; paredes
  mortales con aviso); P8 jefes mejorados (mas ataques con aviso, mas vistosos, mas castigo, fases segun el tiempo);
  agacharse o tumbarse con abajo; partidas que se encadenan al siguiente nivel sin volver al menu, con cada jugador
  apareciendo cerca de donde quedo; y el arte definitivo (otra sesion, en su propia copia).

### P6b: efectos de golpe como el original (2026-10-24, rama `feat/p6b-strike-fx`)

- **Media luna del golpe** (`StrikeTrail`, `src/fx/strike_trail.gd`): mientras el golpe sale, un arco blanco alrededor del
  hombro que acaba en el puno; se apaga en 0.1 s. Tambien en los titeres (ventana deducida de su marca ATTACKING).
- **Manchas** (`FxParticles.KIND_SPLAT`): ovalos del color del golpeado que caen; una rafaga por golpe flojo, dos por
  golpe fuerte y una en cada KO. Viven 1-1.4 s. El humo blanco del ataque se queda.
- Pruebas nuevas: `test_strike_trail.gd` y `strike_fx` (M1). `fx_showcase`, `test_fx_particles`, `test_fx_rig` y
  `test_hit_feel` cuentan las manchas y el nodo nuevo de World/Fx. Detalle en `docs/TUNING.md`.
- Gate: `import OK | lint OK | fmt OK | gut 1999/1999 | M1 271/271 | M2 176/176`.

### P7: trampas que castigan (2026-10-24, rama `feat/p7-deadly-traps`)

- Erick: caer en una trampa castigaba muy poco (10-15 %); en el original casi todas matan. Eligio "mixto" (ADR-010b
  en `docs/DECISIONS.md`): **lava, laser, laser de barrido y paredes que aplastan matan al tocarlos**; pinchos 35 %,
  sierra 30 % y bola de pinchos 40 %, que sacan del nivel desde ~80 % y no con menos del 30 %. Los jefes, en P8.
- El host decide el KO (`MatchReferee.host_trap_ko`, `KoCause.TRAP`, `Protocol.VERSION` 24), acreditado a quien golpeo
  hace poco. El escudo no salva. Las paredes avisan: dientes rojos que tiemblan y el hueco en rojo.
- Escenarios de lava, laser, laser de barrido y paredes reescritos (KO por trampa, `TrapScenario.lethal_touch`); los de
  pinchos, sierra y bola, con el dano nuevo. `test_trap_lethal.gd` nuevo. `run_net_pair` cruza tambien `trap_kos`.
- Gate: `import OK | lint OK | fmt OK | gut 2002/2002 | M1 271/271 | M2 176/176`.

### P8a: guardianes con fases y mas castigo (2026-10-25, rama `feat/p8a-boss-stages`)

- Erick pidio jefes mejorados (P8). Partido en dos: **P8a** fases, castigo y avisos; **P8b** un ataque nuevo con aviso
  por guardian, que mata en la fase 3 (ADR-010c en `docs/DECISIONS.md`).
- **Tres fases segun la hora de la ronda** (`MechBoss.get_stage_at`, `MechGuardian.stage_ms` 40000): 0-40 s, 40-80 s y
  80 s o mas. La vuelta del patron dura 1, 0,85 y 0,7 veces `period_ms`; cada fase empieza con la primera vuelta que
  arranca a partir de su hora (ninguna se corta: la 3 llega a los 80,8 s con 4000 ms). Los ojos y un aura toman el
  color de la fase (naranja, rojo); al cambiar, destello blanco con anillo y rugido (`SfxTraps.BOSS_ROAR`, `TrapSfx`).
- **Avisos en rojo** mientras avisa: el suelo de las ondas del Portero, la franja de la espada de la Armadura, lo que
  alcanza cada bomba del Bufon y lo que aplasta el Trono. Los avisos duran lo mismo en todas las fases (600 ms o mas).
- **Castigo:** 30, 26, 25 y 28 %; sacan del nivel desde ~75 % y nunca con menos del 30 % (no matan al tocarlos). Su
  golpe aturde como el de un jugador (la formula, hasta 1,2 s), no con el tope de 0,3 s de las trampas. Detalle y
  por que no vale la referencia de P7 en `docs/TUNING.md`.
- **Arreglo destapado:** la espada de la Armadura volaba por encima de la cabeza de un stickman de pie y no daba a
  nadie (130 px del suelo); ahora va a 90.
- `Protocol.VERSION` 25. Pruebas nuevas: `test_boss_stages.gd` (11) y `boss_stages` (M1, una semilla por guardian, con
  fases cortas solo en ese proceso): destella y ruge dos veces, al 0 % deja 25-30 %, al 30 % no sale y al 90 % sale
  del nivel en menos de 240 ticks (el arbitro cuenta el KO al caer, 241-421 ticks despues del golpe).
  `test_trap_lethal` ya no comprueba el dano viejo de los jefes.
- Pendiente de Erick: jugar los cuatro mapas de Jefes (`play.cmd --quick=2 --level=160` a 163) mas de 80 s y decir si
  las fases y el castigo se sienten bien. Siguiente: P8b.
- Gate: `import OK | lint OK | fmt OK | gut 2012/2012 | M1 275/275 | M2 176/176`.

### P6c: el golpe con todo el cuerpo (2026-10-25, rama `feat/p6c-punch-body`)

- Erick grabó su juego y el original alternando ventanas (`.out\agent\comparacion.mkv`, fuera del repo) y lo
  pasó por Gemini. Revisado fotograma a fotograma: Gemini acertaba en el puñetazo (el cuerpo no acompañaba) y
  no en el reposo ni en el salto (en sus tiempos el muñeco estaba pegando, no quieto ni saltando). Reposo y
  salto necesitaban un video a pantalla completa con 3 s quieto y saltos en cada juego; el 2026-10-26 Erick
  decidió no hacerlo (descartado).
- **Jab:** el pecho se tumba ~73° (antes 16°), pasa de 55° en 14-15 ticks y vuelve derecho. **Golpe fuerte:**
  ~85°. **Zancada:** los pies se abren al 45-56 % de la altura (antes 5 %). Diez jabs seguidos sin dejar el
  suelo. Escenario nuevo `punch_body` (M1) y `test_punch_body.gd`. Números y por qué, en `docs/TUNING.md`.
- **Cambios de fondo:** el brazo que golpea lo lleva Stickman también sin apuntar, y apunta a un punto de la
  línea de apuntado; el brazo de contrapeso suma la inclinación de más del pecho, y cargando va con los
  músculos del golpe; pecho y cadera van más rápidos al golpear (`attack_lean_speed`).
- **OK de Erick a mitad de la sub-fase:** el umbral de "lo deprisa que se tumba" pasa de 12 a 16 ticks (el
  original mide 0,133 s = 16; los 12 del plan eran un redondeo mío) y `punch` (4c) mide de otra forma con los
  mismos números (el puño desde el hombro y el rival recolocado 1 tick antes de cada pulsación).
- Gate: 3 intentos. El 1 falló en `attack_smoke/basic` (la bocanada del títere salía a 76° en la ráfaga:
  el contrapeso; arreglado) y `mech_boxes/lag` (intermitente, ángulo -180 frente a 180); el 2, por el formato
  de una línea del test nuevo.
- Pendiente de Erick: probar los puñetazos en el juego y decir si ya se parece al original.
- Gate: `import OK | lint OK | fmt OK | gut 2020/2020 | M1 277/277 | M2 176/176`.

### P6d: correr como el original (2026-10-25, rama `feat/p6d-run-body`)

- Erick, al probar P6c: correr era "totalmente diferente al original". En su video el original corre muy
  inclinado, con zancadas largas, los brazos abiertos y un rastro de polvo; la velocidad se parece y no se tocó.
- **Ahora:** el pecho va a 41° de media corriendo (antes 24°), los pies se abren al 0,66 de la altura (antes
  0,33), los brazos ±55° (antes ±30°) y corriendo sale una bocanada pequeña de polvo hacia atrás cada 100 px
  (~4/s; también en los títeres, sin red). Sigue pisando el suelo el 100 % del tiempo y se para derecho en 22
  ticks. Escenario nuevo `run_body` (M1) y `test_run_body.gd`. Números, en `docs/TUNING.md`.
- **Topes subidos con el OK de Erick** ("lo que logre que se vea más parecido al original"): inclinación
  máxima corriendo en `motion` y `run`, 34° → 57°; `StickmanConfig.MAX_LEAN_DEG`, 30 → 50. `docs/ESTILO.md`:
  correr ya levanta polvo a pasos (sigue sin haber emisión continua). `fx_showcase` cuenta ese polvo aparte.
- Gate: 2 intentos (el 1 paró en `run`, que también tenía el tope de 34°).
- Pendiente de Erick: probar la carrera en el juego. (Reposo y salto: descartado por Erick el 2026-10-26.)
- Gate: `import OK | lint OK | fmt OK | gut 2024/2024 | M1 279/279 | M2 176/176`.

### P8b: un ataque nuevo por guardian, mortal en la fase 3 (2026-10-25, rama `feat/p8b-boss-attacks`)

- Cierra el pedido de los jefes (P8). Desde la fase 2 las vueltas impares son de un ataque nuevo con aviso en rojo:
  lluvia de rocas del Portero, tajo bajo de la Armadura (se salta), bomba gigante del Bufon (doble de radio) y rayo
  de los ojos del Trono (a la altura del pecho). En la fase 2 castiga como el de siempre; en la fase 3 mata al
  tocarlo (lo decide el host con la hora del toque, `Trap.is_lethal_at`; el escudo no salva). ADR-010d.
- `Protocol.VERSION` 26. Pruebas nuevas: `test_boss_attacks.gd` (10), `boss_attacks` (M1, una semilla por guardian) y
  el par de red `boss_attacks/lethal_client` (el KO llega 19-25 ms despues del ataque, igual en los dos procesos).
- Portero: `knockback_growth` 125 → 140 (al 90 % y pegado al gigante se quedaba a 20 px del borde). `boss_stages`
  mide solo el ataque de siempre; `test_boss_stages` mide el ritmo cada dos vueltas desde la fase 2.
- Pendiente de Erick: jugar los mapas de Jefes (160-163) mas de 80 s y decir si los ataques nuevos son justos.
- Gate: `import OK | lint OK | fmt OK | gut 2033/2033 | M1 283/283 | M2 177/177`.

### P9: agacharse con abajo (2026-10-25/26, rama `feat/p9-crouch`)

- Pedido de Erick (lista de P6a). De pie, sin moverse y con abajo mantenido 15 ticks, el stickman se agacha:
  rodillas dobladas, torso adelante y guardia (`PoseLibrary.CROUCH`), con la cadera 32 px mas baja. Lo mas alto del
  cuerpo queda a 64 px del suelo: el tajo alto de la Armadura le pasa por encima. Al soltar vuelve en 27 ticks.
  Abajo + salto sigue bajando de una plataforma (el retardo de 15 ticks es para que ese gesto no agache).
- Escenario nuevo `crouch_body` (M1) y `test_crouch.gd`. La pantalla de controles lo explica. Detalle en `docs/TUNING.md`.
- Umbrales del plan corregidos antes de cerrar (eran mios y mal calculados): bajar 18 px en 30 ticks (no 20: cayendo
  libre ya cuesta 23) y la bajada por la plataforma solo se exige que ocurra (120 ticks como mucho).
- Gate: 3 intentos (1: `oneway_stack`, el gesto de bajar agachaba; 2: `ui_style`, la linea de ayuda se salia 7 px).
- Pendiente de Erick: probar el agachado. Es local: no cambia la red.
- Gate: `import OK | lint OK | fmt OK | gut 2038/2038 | M1 285/285 | M2 177/177`.

### P10: partidas encadenadas (2026-10-26, rama `feat/p10-match-chain`)

- Pedido de Erick (lista de P6a): al acabar una partida no se vuelve a la sala. Tras los resultados empieza la
  siguiente en el nivel siguiente (el de la regla del lobby, o el siguiente de la lista) con los mismos jugadores, y
  cada uno aparece en el punto de aparición libre más cerca de donde quedó (su sitio a lo ancho del nivel, llevado al
  nuevo). "Salir al lobby" sigue volviendo a la sala, y también se vuelve si no quedan jugadores suficientes. ADR-011.
- Lo decide el host (`RoundFlow.chain_matches`, que enciende Main al jugar); los clientes siguen lo que anuncia, así
  que no cambia el protocolo. Con `--scenario` queda apagado: 24 escenarios esperan volver a la sala.
- Escenario nuevo `chained_matches` (M1, semillas 1 y 2) y `test_chained_matches.gd` (3). Detalle en `docs/TUNING.md`.
  Ya existía un `test_match_chain.gd` (la cadena de Markov de la teoría de decisiones): no se toca.
- **Arreglo de paso:** el par `boss_attacks/lethal_client` (P8b) fallaba a veces (1 de 5) con `last_event_seq` 13
  frente a 12. Al reaparecer, el host manda dos eventos seguidos (reaparición e invencibilidad) y el cliente medía
  entre los dos. Ahora el paso C acaba a la misma hora de la ronda en los dos procesos (3 s tras el golpe, como
  `trap_lava`). Pasó 6 de 6 seguidas. No cambia ningún umbral.
- Gate: 2 intentos (el 1 paró en ese par intermitente).
- Pendiente de Erick: jugar dos o tres partidas seguidas y decir si se entiende el paso de una a otra.
- Gate: `import OK | lint OK | fmt OK | gut 2041/2041 | M1 287/287 | M2 177/177`.

### Video demo del parcial (2026-10-26, en `main`)

- **Tráiler final (versión 4):** 3:19 a 1080p/60 fps, `.out\video\trailer\Super_Stick_Brawl_trailer_v4.mp4` (no se
  versiona: 309 MB; copia ligera de 24 MB en `..._v4_720p.mp4`). Cubre los cinco elementos de la tabla 3 de la guía,
  cada uno con su etiqueta arriba a la izquierda: historia (intro y final oculto), movimientos especiales (las cuatro
  habilidades y el golpe cargado), física (ragdoll, cajas, hielo, cadenas, barriles), dinámica de juego (HUD, KO,
  pausa y reinicio, victoria, partidas encadenadas, menú, controles, sala jugable, créditos) y música y sonido (los
  bucles del juego de fondo y los efectos de cada toma). Erick lo dio por bueno el 2026-10-26.
- **Cómo llegó ahí (lo que pidió Erick en cada vuelta):** v1 (3:14) casi todo en el nivel de pruebas: "aburrido" y
  "feo". v2: el eje pasa a ser una pelea de cuatro con pilotos en 8 mapas con tema, cortes al pulso (90 bpm), zoom al
  grupo, cámara lenta en los KO, tarjetas en Bahnschrift y grano en vez de resplandor; se quitó un cuarto de segundo de
  la sala que asomaba al empezar la intro. v3: fuera los planos "muertos" (muñecos colocados y quietos): física y
  armas en plena pelea. v4: las habilidades en su instante exacto (registro de las pruebas), de cerca y a cámara
  lenta, y hielo, cadenas y barriles rompiéndose en plano (`--frame`). El teletransporte es el que menos se lee (es
  instantáneo).
- **Cómo se graba:** `tools\run_scene.ps1 -Movie <ruta.avi>` graba un escenario con imagen y sonido (Movie Maker de
  Godot, 60 fps, hora por ticks). Con un `override.cfg` temporal en la raíz (ignorado por git) que pone
  `window/size/window_*_override` a 2560x1440, la toma sale a esa resolución; se borra al acabar. Los ajustes de la
  toma van en un archivo propio (`-Extra settings-file=...`): **los interruptores van como `true/false`**
  (`show_help=false` quita la ayuda; con `0` se queda el valor por defecto). Movie Maker escribe el .avi sin índice si
  la corrida se corta por tiempo: `ffmpeg -i x.avi -c copy y.avi` lo recupera.
- **Herramientas nuevas para el video:**
  - `sc_trailer_ending.gd`: el final oculto entero (se cierra solo).
  - `sc_trailer_brawl.gd`: partida local de cuatro pilotos en el mapa `--seed`. Opciones: `--armed` (les caen armas;
    disparan, sin balas la tiran, con espada o lanza pelean de cerca), `--sweep` (la pelea recorre el nivel: con el 201
    pasa por cajas, barriles, hielo y cadenas) y `--rng=N` (otra pelea en el mismo mapa). Apunta los ticks de cada KO,
    golpe fuerte y uso de habilidad (segundo del video = tick / 120).
  - `--frame=x,y,ancho,alto` en cualquier escenario de `AbilityScenario`: la cámara se queda en ese rectángulo del
    mundo (para grabar de cerca, por ejemplo, `mech_ice`, `mech_chains` y `mech_barrels`).
  - `test_sfx_export.gd` deja también los bucles de música en `.out\sfx\music_lobby.wav` y `music_play.wav`.
  - El montaje (guion por planos, zoom a la acción, rótulos, mezcla) son scripts de Python con ffmpeg en
    `.out\video\trailer\` (`edl4.py`, `build4.py`, `music4.py`, `final4.py`); no se versionan.
- Erick subió el video a Drive (https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs); el
  enlace está en la portada del documento y en la release v1.0.0. No se sube a GitHub.
- **Pendiente de Erick:** comprobar en el juego que la música suena al entrar: grabando con Movie Maker, el fundido de
  entrada tardaba ~2 minutos en vez de 1,5 s (puede ser solo del modo de grabación; no se investigó).

### 10a: tema de prueba Bosque (2026-10-27, en `main`)

Primera sub-fase de la Fase 10 (arte definitivo, todo por código y sin IA). Solo cambia el aspecto de los 4 mapas del
Bosque (ids 10-13); los demás temas siguen igual.

- **Plataformas de madera** (`src/levels/skins/wood_skin.gd`, `WoodSkin`, devuelta por `LevelTheme.make_skin` para el
  Bosque): los sólidos son filas de tablones a tresbolillo con vetas y una franja de musgo arriba con gotas que
  cuelgan; las atravesables, una tabla clavada (juntas y clavos). Juntas y vetas salen de la posición de cada pieza
  (sin azar): el mismo mapa se ve siempre igual. La colisión no cambia.
- **Bosque de fondo** (`src/fx/woods_backdrop.gd`, `WoodsBackdrop`, dentro de `Backdrop` entre la viñeta y el viaje
  de la corona): tres capas de siluetas planas (pinos y árboles de copa redonda; delante solo pinos y solo a los lados)
  sobre una loma por capa, de semilla fija. Paralaje: al moverse la cámara, las capas se desplazan al lado contrario,
  la cercana más (5 %, 10 % y 18 % del desplazamiento en pantalla, tope 160 px). La franja de arriba queda libre para
  el hoyo de la corona.
- **Medido:** luminancia de las capas 0,0188 / 0,0088 / 0,0032 (tope 0,048), contraste mínimo 4,29 con un color de
  jugador (calculado) y 4,08-13,40 medido en la imagen con los 4 jugadores en cada mapa (`fx_showcase --seed=20
  --level=N`, mínimo 3). Rendimiento con 4 jugadores y ráfagas (`fx_showcase --seed=30 --level=N`, RTX 5070 Ti):
  p95 2,41 ms en el 11 y 2,28 ms en el 13, frente a 2,28 ms en el nivel 4 de siempre (umbral 8,3 ms); ningún frame
  de más de 33 ms.
- **Pruebas:** `test_woods_art.gd` (9 tests) y el escenario `woods_art` (M1, semilla 1; con `-Visual` deja capturas en
  `.out/shots/woods/`). `test_fx_backdrop.gd` cuenta ahora tres hijos en el fondo (la viñeta, el bosque y el viaje
  de la corona). `fx_showcase` acepta `--level=N` en las semillas 20 y 30.
- **Ojo al medir el rendimiento:** la semilla 30 quita la sincronía vertical y el juego pasa de 700 frames por
  segundo; el tope de seguridad de `run_scene.ps1` cuenta frames, así que hay que darle `-Seconds 600` o se corta sin
  resultado.
- Gate: `import OK | lint OK | fmt OK | gut 2051/2051 | M1 291/291 | M2 177/177 (intermitentes: guns2/lag_late 5/5)`.
- **Pendiente de Erick:** comparar las capturas con las del original y decir si sigue (los otros 10 temas) o qué
  cambia. Siguen sin decidir la fuente (Impact o Anton + Barlow) y los iconos de mando (Kenney o código).

### 10b: Fábrica (2026-10-27, en `main`)

Segundo tema del arte definitivo (Erick aprobó el 2026-10-27 el Bosque y toda la serie 10b-10h, un tema por
sub-fase). Solo cambia el aspecto de los 12 mapas de la Fábrica (ids 35-46).

- **Plataformas de chapa** (`src/levels/skins/metal_skin.gd`, `MetalSkin`): paneles remachados, chapa estriada arriba
  y franja de aviso abajo en los bloques altos; las atravesables, pasarela de rejilla. La colisión no cambia.
- **Fábrica de fondo** (`src/fx/factory_backdrop.gd`, `FactoryBackdrop`): naves, chimeneas y depósitos lejos; tuberías,
  silos y engranajes en medio; torres de celosía con grúa y engranajes grandes cerca, solo a los lados.
- **Lo común de los paisajes** pasa a `src/fx/theme_scenery.gd` (`ThemeScenery`, el nodo que ahora va en `Backdrop`):
  capas en pantalla, colores por tema, paralaje, la franja libre de arriba, el centro libre de la capa cercana, la
  huella y los ayudantes de dibujo (polígono, caja, círculo, barra, suelo, reparto). `WoodsBackdrop` y
  `FactoryBackdrop` solo construyen sus capas (`build_layers`); el bosque sale idéntico (misma huella). El azar sin
  estado de las juntas pasa a `LevelSkin.noise` y `LevelSkin.key_of`, para todos los aspectos.
- **Medido:** luminancia 0,0166 / 0,0071 / 0,0024 (tope 0,048), contraste mínimo 4,44 (mínimo 3), p95 2,52 ms en el
  mapa 35 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` (9 tests, para todos los temas con arte: aspecto propio, colisión igual, huella
  fija en `CHECKSUMS`, oscuridad, franja y centro libres, paralaje) y el escenario `theme_art` (M1; la semilla es el
  id del tema: 3; con `-Visual` deja capturas en `.out/shots/art/`). `test_woods_art.gd` queda en lo propio del
  Bosque; `woods_art` es ahora `theme_art` con el tema fijo.
- **Arreglo de una prueba de red** (`src/debug/trap_scenario.gd`, `lethal_touch`): `trap_lava/victim_host` fallaba
  2 de 5 veces con "B (con escudo): la trampa no lo mato" (también antes de la 10b). Era una carrera del guion: el
  proceso que no simula a la víctima podía ir un tick por detrás, recibir el KO antes de entrar a esperarlo y
  quedarse esperando otro. Ahora se espera ese KO concreto (jugador y vida), no "uno más que antes". Los 16 pares
  de red que usan `lethal_touch` (lava, láser, aplastador, barrido, jefes) pasan, la lava 5 de 5. El juego no cambia.
- Gate: `import OK | lint OK | fmt OK | gut 2054/2054 | M1 292/292 | M2 177/177` (al tercer intento: el primero falló
  por carga del PC; el segundo, por la carrera de `lethal_touch` arreglada arriba).

### 10c: Castillo (2026-10-28, en `main`)

Tercer tema del arte definitivo (serie 10b-10h aprobada por Erick el 2026-10-27). Solo cambia el aspecto de los 12
mapas del Castillo (ids 55-66).

- **Plataformas de piedra** (`src/levels/skins/stone_skin.gd`, `StoneSkin`): sillares a tresbolillo con su tono,
  brillo y alguna esquina desconchada, rematados por losas claras donde se pisa; las atravesables, viga de madera con
  flejes de hierro. La colisión no cambia.
- **Castillo de fondo** (`src/fx/castle_backdrop.gd`, `CastleBackdrop`): murallas con torres redondas y torres del
  homenaje lejos, una muralla continua con torres cuadradas en medio y torres grandes con estandartes cerca, solo a
  los lados. Lo dibuja `ThemeScenery`, como los demás.
- **Medido:** luminancia 0,0161 / 0,0071 / 0,0024 (tope 0,048), contraste mínimo 4,47 (mínimo 3), p95 2,42 ms en el
  mapa 55 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` cubre el Castillo (huella `906bbc6e1fcdb73e` en `CHECKSUMS`) y `theme_art` suma
  la semilla 4 en el gate.
- **Arreglo:** `ThemeScenery` se quedaba con las capas del último paisaje al volver a la sala (3 objetos de más).
  `ui_cycle` (semilla 1) lo vio en cuanto un ciclo cayó en un mapa con paisaje (el 58). Ahora un tema sin paisaje
  suelta las capas; `test_theme_art.gd` lo comprueba.
- Gate: `import OK | lint OK | fmt OK | gut 2054/2054 | M1 293/293 | M2 177/177`.

### 10d: Láser (2026-10-28, en `main`)

Cuarto tema del arte definitivo (serie 10b-10h aprobada por Erick el 2026-10-27). Solo cambia el aspecto de los 8
mapas del Láser (ids 100-107).

- **Plataformas de laboratorio** (`src/levels/skins/lab_skin.gd`, `LabSkin`): paneles achaflanados con luces de
  estado y una franja clara arriba con neón cian debajo; las atravesables, plataforma de luz sólida con emisores en
  las puntas. La colisión no cambia.
- **Laboratorio de fondo** (`src/fx/laser_backdrop.gd`, `LaserBackdrop`): el laboratorio que intentó analizar la
  corona. Edificios con cúpulas, torres de refrigeración y antenas lejos; bobinas de Tesla, cápsulas y tubos en
  medio; armarios de servidores con cables y brazos robóticos cerca, solo a los lados.
- **Medido:** luminancia 0,0150 / 0,0068 / 0,0023 (tope 0,048), contraste mínimo 4,54 (mínimo 3), p95 2,27 ms en el
  mapa 100 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` cubre el Láser (huella `db2b2f9331226d32` en `CHECKSUMS`) y `theme_art` suma
  la semilla 6 en el gate.
- Gate: `import OK | lint OK | fmt OK | gut 2054/2054 | M1 294/294 | M2 177/177`.

### 10e: Lava (2026-10-28, en `main`)

Quinto tema del arte definitivo (serie 10b-10h aprobada por Erick el 2026-10-27). Solo cambia el aspecto de los 8
mapas de la Lava (ids 130-137).

- **Plataformas de basalto** (`src/levels/skins/basalt_skin.gd`, `BasaltSkin`): columnas de roca con grietas y
  alguna grieta que brilla de lava, y una costra chamuscada arriba con brasas; las atravesables, losa de costra
  enfriada con un hilo de lava debajo. La colisión no cambia.
- **Paisaje volcánico** (`src/fx/lava_backdrop.gd`, `LavaBackdrop`): cordillera con volcanes humeantes lejos;
  agujas, peñascos y arcos de roca en medio; columnas de basalto cerca, solo a los lados.
- **Medido:** luminancia 0,0166 / 0,0078 / 0,0028 (tope 0,048), contraste mínimo 4,44 (mínimo 3), p95 2,39 ms en el
  mapa 130 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` cubre la Lava (huella `3cc464336c673f8a` en `CHECKSUMS`) y `theme_art` suma la
  semilla 8 en el gate.
- Gate: `import OK | lint OK | fmt OK | gut 2054/2054 | M1 295/295 | M2 177/177 (intermitentes: guns/host_shoots_late 5/5)`.

### 10f: Halloween (2026-10-28, en `main`)

Sexto tema del arte definitivo (serie 10b-10h aprobada por Erick el 2026-10-27). Solo cambia el aspecto de los 7
mapas de Halloween (ids 145-151).

- **Plataformas de cripta** (`src/levels/skins/grave_skin.gd`, `GraveSkin`): losas de piedra vieja con grietas,
  tierra oscura arriba y telarañas en las esquinas de los bloques altos; las atravesables, tablones podridos con
  huecos y alguna punta rota. La colisión no cambia.
- **Cementerio de fondo** (`src/fx/halloween_backdrop.gd`, `HalloweenBackdrop`): iglesia, casas torcidas y
  arbolillos sobre colinas lejos; lápidas, verja de lanzas y árboles secos en medio; árboles grandes y farolas
  torcidas cerca, solo a los lados.
- **Medido:** luminancia 0,0156 / 0,0072 / 0,0025 (tope 0,048), contraste mínimo 4,50 (mínimo 3), p95 2,28 ms en el
  mapa 145 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` cubre Halloween (huella `fd7cdd194b280812` en `CHECKSUMS`) y `theme_art` suma la
  semilla 9 en el gate.
- Gate: `import OK | lint OK | fmt OK | gut 2054/2054 | M1 296/296 | M2 177/177`.

### 10g: Jefes (2026-10-28, en `main`)

Séptimo y último tema del arte definitivo (serie 10b-10h aprobada por Erick el 2026-10-27). Solo cambia el aspecto
de los 4 mapas de los Jefes (ids 160-163).

- **Plataformas del salón del trono** (`src/levels/skins/throne_skin.gd`, `ThroneSkin`): losas de piedra pulida con
  reflejos y una alfombra granate arriba con ribete dorado debajo; las atravesables, losa con cantos dorados y
  rombos. La colisión no cambia.
- **Salón de fondo** (`src/fx/boss_backdrop.gd`, `BossBackdrop`): columnata con arcos lejos; escalinata, braseros y
  estandartes en medio; columnas enormes y lámparas de hierro colgando cerca, solo a los lados.
- **Medido:** luminancia 0,0137 / 0,0061 / 0,0020 (tope 0,048), contraste mínimo 4,64 (mínimo 3), p95 2,51 ms en el
  mapa 160 con 4 jugadores (umbral 8,3 ms). Detalle en `docs/TUNING.md`.
- **Pruebas:** `test_theme_art.gd` cubre los Jefes (huella `abbfd5dec55258af` en `CHECKSUMS`) y `theme_art` suma
  la semilla 10 en el gate.
- Con esto los 7 temas con mapas propios tienen arte; Clásico sigue plano a propósito y Desierto, Invierno y Oeste
  esperan a tener mapas. Queda la 10h (logo e iconos de armas).
- Gate: `Gate: import OK | lint OK | fmt OK | gut 2054/2054 | M1 297/297 | M2 177/177`.

### 10h: Fuentes (2026-10-28, en `main`)

Erick aprobó el 2026-10-28 partir lo que quedaba de la fase 10 en tres sub-fases: 10h fuentes, 10i logo e iconos de
armas, 10j iconos de mando y teclado (Kenney Input Prompts). Esta es la primera.

- **Fuentes con el juego** (`assets/fonts/`, SIL OFL 1.1; licencias en `licenses/OFL-Anton.txt` y
  `licenses/OFL-Barlow.txt`, que `tools/export.ps1` mete en el zip): **Anton** para títulos, rótulos, botones y HUD
  (`UiTheme.get_title_font()`) y **Barlow SemiBold** para las ayudas y las notas (`UiTheme.get_text_font()`;
  `UiTheme.font_for` dice cuál lleva cada variante). Ya no se pide Impact al sistema: se ve igual en cualquier PC.
- **Anton con la caja vertical ajustada** al rango de las letras que usa el juego, para que los menús quepan en
  1080 px como con Impact. Detalle y medidas en `docs/TUNING.md`; origen y SHA-256 (original y ajustada) en
  `VERSIONS.md`.
- **Textos:** la ayuda de opciones abrevia "Izq. / der." y los créditos nombran las tres fuentes en una línea
  (`CREDITS.md` reescrito). El capítulo 2.7 del documento del parcial (otra sesión) aún dice Impact.
- **Pruebas:** `test_fx_look.gd` comprueba que las dos fuentes van con el juego y sus licencias; `ui_style`, que
  cada texto lleva la fuente de su variante.
- Gate: `Gate: import OK | lint OK | fmt OK | gut 2054/2054 | M1 297/297 | M2 177/177`.

### 10i: Logo e iconos de armas (2026-10-28, en `main`)

- **Logo** (`src/ui/logo_view.gd`, `LogoView`): "SUPER STICK" sobre "BRAWL", las dos líneas del mismo ancho en
  Anton, con sombra y la corona del ganador ladeada sobre la S. Sustituye al rótulo de texto en el menú principal y
  al final de la intro. Se dibuja en vivo (`draw_string`), así que se ve nítido a cualquier resolución.
- **Hoja de iconos de armas** (`src/fx/weapon_sheet.gd`, `WeaponSheet`): la silueta de las 19 armas, sacada de los
  mismos polígonos con los que se dibujan en partida, rasterizada por código (sin motor de dibujo: sale igual sin
  ventana). Las largas van en diagonal.
- **Escenario `brand_art`** (en el gate): comprueba la hoja (siempre igual, silueta en cada celda) y las medidas del
  logo, y deja `.out\brand\weapons.png`; con `-Visual` deja también `.out\brand\logo.png` (fondo transparente),
  para la página de itch.io y el documento. Esos PNG no se versionan: se regeneran con el escenario.
- **Pruebas:** `test_brand_art.gd` (anchos del logo, que cabe y escala, que el menú y la intro lo llevan en lugar
  del rótulo; que la hoja tiene todas las armas, cada una dentro de su celda, y su huella).
- Cambio respecto al plan: el logo no se lee de un PNG horneado; se dibuja en vivo, y el PNG lo saca el escenario
  con ventana (sin ventana Godot no pinta texto a imagen).
- Gate: `Gate: import OK | lint OK | fmt OK | gut 2060/2060 | M1 298/298 | M2 177/177`.

### 10j: Iconos de teclas y mando (2026-10-28, en `main`)

- **Iconos** (`src/ui/input_prompts.gd`, `InputPrompts`): los 27 iconos de Kenney Input Prompts 1.5A (CC0) que usa
  la tabla (letras, espacio, Esc, Ctrl, flechas, botones del ratón y botones, sticks y cruceta del mando de Xbox),
  juntos en una sola imagen (`assets/ui/input_prompts.png`), para no meter 27 PNG sueltos con sus `.import`. Cada
  tecla, botón del ratón o botón del mando sabe su icono; lo que no tiene icono devuelve "" y sale en texto.
- **Pantalla de controles:** cada celda pinta los iconos de las mismas teclas que nombra su texto (`get_cell_icons`
  sale de los proveedores de entrada, como el texto), con una barra entre dos que hacen lo mismo. El texto queda
  como ayuda al pasar el ratón. "Última dirección" (teclado 2) no es una tecla y sigue en texto.
- **Licencia y créditos:** `licenses/Kenney-Input-Prompts.txt` (el `License.txt` del zip) va en el zip de la build;
  `CREDITS.md`, la pantalla de créditos y `VERSIONS.md` (SHA del zip, de la imagen y de la licencia) lo citan.
- **Escenario `controls_icons`** (en el gate): 23 celdas con iconos, cada icono de 60 px, dentro de su celda y de la
  pantalla, sin pisar a otro. `ui_style` cuenta las celdas con iconos como cajas de tecla y no toma los iconos por un
  fondo; `credits` exige "Kenney" y "CC0".
- **Pruebas:** `test_input_prompts.gd` (cada celda de la imagen tiene su icono, los mapas apuntan a iconos que
  existen, lo que no tiene icono sale en texto, cada celda usa los iconos de sus teclas y tantas barras como " / "
  tiene su texto, y la imagen no lleva iconos que no se usen).
- Cambio respecto al plan: en vez de un PNG por icono, una sola imagen con los 27 (el plan pedía solo los PNG que se
  usaran; así siguen siendo solo esos y la sub-fase no pasa de 6 archivos nuevos).
- Gate: `Gate: import OK | lint OK | fmt OK | gut 2067/2067 | M1 299/299 | M2 177/177`.

### Cierre de la fase 10 (2026-10-28)

- **Hecho:** temas de los mapas (10a–10g: Bosque, Fábrica, Castillo, Láser, Lava, Halloween y Jefes), fuentes Anton
  y Barlow (10h), logo e iconos de armas (10i) e iconos de teclas y mando (10j). Etiqueta `fase-10`.
- **Gate de la fase (PLAN, tabla de fases):** cada asset figura en `CREDITS.md` (las dos fuentes y los iconos de
  Kenney son lo único de terceros; lo demás se dibuja por código), y con 4 jugadores y ventana el p95 por frame
  quedó entre 2,27 y 2,52 ms en cada tema (umbral 8,3 ms).
- **Fuera de la fase, a propósito:** Desierto, Invierno y Oeste no llevan arte hasta que tengan mapas; Clásico se
  queda plano.
- **Pendiente de Erick:** jugar 10 minutos y dar sus 3 respuestas sobre la sensación (cierre de fase); probar la
  build de itch.io en otro PC (fase 11); el OK para hacer público el repositorio.

### Estado de la fase 11 (2026-10-28)

- **Gate de la fase (PLAN, tabla de fases):** "el transporte entra sin tocar nada fuera de `src/net/` y el lobby; el
  zip arranca en un PC sin Godot".
  - Transporte: hecho. EOS (11b, 11c, ADR-008) vive en `src/net/transports/` y el lobby; Erick jugó por internet con
    código de 6 letras entre este PC y su portátil, en redes distintas (cierre de la 11c, 2026-10-19).
  - Build publicable: hecha. 11a (nombre), 11d (itch.io con butler, ADR-009) y la versión 1.0.0 (`87a14fb`, en itch.io
    y en la release de GitHub).
  - **"Arranca en un PC sin Godot": a medias.** La build del 2026-10-19 arrancó en el portátil de Erick (11c), pero
    no consta si ese PC tenía Godot, y la build de itch.io no se ha probado fuera de este PC (casilla abierta en
    `docs/ITCH.md`). Desde aquí no hay otro PC ni Windows Sandbox (activarlo es un ajuste del sistema y es de Erick).
    Por eso la etiqueta `fase-11` no se pone todavía.
- **itch.io ya sirve la build con la fase 10** (`1.0.0+9bcca33`, subida el 2026-10-28 con el OK de Erick; ver abajo).
  Antes era la 1.0.0 (`87a14fb`), sin nada de la fase 10. Para las próximas, subir una build
  nueva (`tools\export.ps1`, `smoke_build.ps1` y `publish_itch.ps1`) publica contenido, así que espera el OK de Erick.
- **Build con la fase 10 (2026-10-28):** `export.ps1` en verde (zip de 54 075 564 bytes, con la
  licencia de Kenney) y `smoke_build.ps1` en verde (host y cliente conectan, motor Rapier2D, `rtt_ms` 8). **Subida a itch.io** con
  `publish_itch.ps1 -Target kenshin1108/super-stick-brawl` (primero `-DryRun`, en verde): canal `windows`, versión
  `1.0.0+9bcca33`, zip de 54 075 564 bytes; butler mandó solo 1,7 MB (reusó el 98,6 % de la 1.0.0). Notas:
  - `publish_itch.ps1` se para si hay cambios sin commit en archivos versionados, y `docs/ESTILO.md` los tiene (de
    la otra sesión). Para subir se apartaron con `git stash` y se devolvieron después, idénticos (comprobado con
    `cmp` contra una copia).
  - `config/version` sigue en 1.0.0, así que en itch.io sale como `1.0.0+9bcca33`. Subir la versión (p. ej. a
    1.1.0) lo decide Erick. La release de GitHub sigue siendo la `v1.0.0`.
- **Pendiente de Erick:**
  - Probar el zip en otro PC: descargarlo de itch.io, descomprimirlo, abrir `super-stick-brawl.exe`, jugar una partida
    local y crear una sala por internet. Con eso se marca la última casilla de `docs/ITCH.md` y se pone `fase-11`.
  - La casilla de `docs/ITCH.md` sobre las credenciales de EOS que van dentro del juego: es suya (saberlo y aceptarlo).
  - Jugar 10 minutos y dar las 3 respuestas del cierre de la fase 10.
  - El OK para hacer público el repositorio.

## Parcial final: documento 2.0 y versión 2.0.0 (2026-12-04, PC secundario)

Guía: `Parcial_Final.pdf` del docente (grupo 1, Super Stick Brawl, grupo de 3; hallazgos G1-01 a G1-10 en su Anexo A).

**Decisiones de Erick de hoy:**
- El docente aceptó Godot 4.7.2 y el ragdoll sin `CharacterBody2D` (D-01). No hay documento de esa aceptación en el
  repositorio.
- No se toca el juego, tampoco la introducción de la primera vez: lo que no se cumple se escribe como está, con por qué
  no se cambia y "a criterio del docente" (capítulo 1.9, ADR-019, ADR-020).
- Solo la release `v2.0.0`; no se crean `v1.1.0` ni `v1.2.0` con fecha atrasada.
- Rendimiento: medir 2 escenarios × 3 sin optimizar.
- El repositorio ya es público (lo hizo Erick).
- Daniel Arteaga prevé un commit en el `README.md`; Andres Rodriguez no trabajará en el repositorio.
- Playtesting: hubo partidas informales (salón y familia, de a 4, local y en línea) sin evidencia: se declaran así.
- El manual técnico no lo validó nadie externo: se declara. Video: el de la 1.0.0 (Drive, público).

**Hecho:**
- Documento 2.0 en `docs/parcial/`: control de cambios (`control_cambios.md`, que `build_doc.py` pone antes de los
  índices), capítulos 1 a 7 actualizados, capítulo 8 nuevo (`08_retroalimentacion.md`), referencias pasan a
  `09_referencias.md`, anexos al día (HU-61 a HU-64, CU-12, PU-109 a PU-112, CP-70 a CP-73, RF-58 a RF-61 en la matriz,
  lista de chequeo de la Tabla 40). Portada con versión y tablero (`build_doc.py` lee `version`, `release_etiqueta` y
  `tablero`).
- ADR-018 (arte por código), ADR-019 (sin campaña ni récords) y ADR-020 (introducción la primera vez) en `docs/adr/`.
- Diagrama nuevo `docs/diagramas/sec_cambio_nivel.puml`; EDT, Gantt y burndown con I5 e I6.
- Pruebas GUT: `tests=2067 failures=0`; reporte en `docs/pruebas/reporte_gut_v2.0.0.xml`.
- Rendimiento en este PC (Ryzen 3 PRO 4350G, Radeon integrada, monitor 59 Hz): `perf4` 1,861 / 1,723 / 1,828 ms por
  tick (umbral 1,5: falla aquí, DF-27); `fx_showcase` semilla 30 sin vsync 11,842 / 11,140 / 11,082 ms por frame
  (88 FPS de media; p95 14,7 ms; 9 frames de más de 33 ms en la primera corrida). JSON y captura en `docs/rendimiento/`.
- Gate en este PC: `Gate: FAIL en M1 perf4 seed 1 | import OK | lint OK | fmt OK | gut 2067/2067` (perf4 1,695 ms).
  Desde `91e964a` (último gate completo verde, PC de referencia) solo cambió `docs/`.

El documento 2.0 entró en `main` con `993cd7c` (2026-12-04) y está en GitHub.

### Release v2.0.0 en el PC de referencia (PENDIENTE; decisión de Erick: el gate se corre allí)

El documento ya cita la release `v2.0.0` con su zip (portada, 1.1.1, 5.3.4, H-09 y fila 3 del registro de
verificación), así que tiene que existir antes de la hora límite. La guía califica el último commit anterior a la
hora límite y pide que la release apunte a ese commit: **todo lo que deba entrar (incluido el commit de Daniel en el
`README.md`) tiene que estar en `main` antes de crear el tag**.

**0. Antes de empezar**
- Editor de Godot cerrado. Cerrar Wallpaper Engine, Epic, CurseForge y Steam: con ellos abiertos, M2 falla por carga
  (10a).
- Plantillas de exportación 4.7.2 instaladas en ese PC (con ellas se hizo la 1.0.0).

**1. Traer el documento**
```powershell
git pull
git log --oneline -1
git status
```
`git log` debe mostrar `993cd7c` o un commit posterior, y `git status`, el árbol limpio.

**2. Commits de Daniel: HECHOS** (`7956742`, `a329887`, `de9ed92`, 2026-12-04; el documento ya los recoge). Lo que sigue se deja
por si hubiera otro commit de un integrante antes del tag.
**Commits desde aquí sin `Co-Authored-By` (decisión de Erick, 2026-12-04)**, también el de la versión 2.0.0.
Actualizar la tabla de contribuciones (`docs/parcial/07_despliegue_cierre.md`, 7.4.3: su fila y la nota), la desviación
D-13 (`01_inicio_planeacion.md`, 1.9), G1-03 (`08_retroalimentacion.md`) y la fila 10 de la lista de chequeo
(`09c_anexo_f_chequeo.md`) con lo que muestre `git shortlog -sn main`. Después regenerar el PDF y commitearlo:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_docs.ps1 -Name ParcialFinal_Grupo1_SuperStickBrawl
```
Si Daniel no hizo el commit, saltar este paso: el documento dice que lo tiene previsto.

**3. Subir la versión a 2.0.0** (solo estas tres líneas)
- `project.godot`: `config/version="1.0.0"` → `config/version="2.0.0"`
- `export_presets.cfg`: `application/file_version="1.0.0.0"` → `"2.0.0.0"` y
  `application/product_version="1.0.0.0"` → `"2.0.0.0"`
- `CHANGELOG.md` ya tiene la sección `[2.0.0] - 2026-12-04`.

**4. Gate** (scripts con la ruta de ese PC, como dice `CLAUDE.md`)
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\import.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\fmt.ps1 -Write
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\gate.ps1
```
Esperado (el código del juego es el de `91e964a`): `Gate: import OK | lint OK | fmt OK | gut 2067/2067 | M1 299/299 |
M2 177/177`, quizá con algún intermitente 5/5. Si falla 3 veces seguidas, parar (regla de `CLAUDE.md`).

**5. Commit de la versión**
```powershell
git add project.godot export_presets.cfg
git commit -m "chore(release): version 2.0.0" -m "<pegar aquí la línea Gate: completa>"
```

**6. Build**
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\export.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\erick\Documents\stick-brawl\tools\smoke_build.ps1
Get-FileHash .out\build\super-stick-brawl-win64.zip -Algorithm SHA256
```
Los dos scripts en verde. Anotar el tamaño y el SHA-256 del zip.

**7. Tag y push**
```powershell
git tag -a v2.0.0 -m "Super Stick Brawl 2.0.0"
git push origin main
git push origin v2.0.0
```

**8. Release de GitHub**
Copiar la sección `[2.0.0]` de `CHANGELOG.md` a `.out\notas_2.0.0.md` y:
```powershell
gh release create v2.0.0 .out\build\super-stick-brawl-win64.zip --title "Super Stick Brawl 2.0.0" --notes-file .out\notas_2.0.0.md
```

**9. Comprobar** (otra persona, en una ventana privada y sin iniciar sesión)
- https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0 abre y el zip se descarga.
- El repositorio y el enlace del video de la portada abren sin sesión.
- `git ls-remote --tags origin` lista `v1.0.0` y `v2.0.0`.

**10. Opcional:** subir la build a itch.io con `tools\publish_itch.ps1 -Target kenshin1108/super-stick-brawl`
(publica contenido: solo con el OK de Erick).

**11. Entrega:** subir `docs/ParcialFinal_Grupo1_SuperStickBrawl.pdf` a la plataforma, con los enlaces del
repositorio, la release y el video en el comentario, y firmar la lista de chequeo (Anexo F del documento).

Si la release no llega a crearse, el documento queda con una afirmación falsa (guía, 17.5): entonces hay que corregir
la portada, 1.1.1, 5.3.4, H-09 y la fila 3 del registro de verificación, y regenerar el PDF antes de la hora límite.

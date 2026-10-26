# Lore de Super Stick Brawl

La historia del juego, decidida con Erick el 2026-10-19. **En el juego no hay ni una palabra de esto**: se cuenta solo
con lo que se ve (narrativa ambiental, como en *Untitled Goose Game*). Este documento es el guion para hacer las
escenas y la explicación para quien pregunte por el lore (presentaciones, entregas).

## En una frase

Un día cae del cielo una corona en el mundo de los stickmen, y desde entonces todos se pegan por ella. Nadie la
conserva mucho tiempo, y la pelea no se acaba nunca.

## Tono

Cómico y absurdo. El chiste está en lo que se ve: muñecos de palo que se juegan la vida por un objeto que nadie sabe
de dónde salió, que tropiezan, salen volando y vuelven corriendo a por más.

## La corona

- **Es la protagonista.** No hay un héroe: todos van a por ella. El stickman rojo con corona del icono no es un
  protagonista, es simplemente quien la tiene en ese momento.
- **Cae del cielo.** Nunca se ve qué la tiró. Lo mismo pasa con las armas, que caen durante la partida: algo, allá
  arriba, deja caer cosas, y nunca se muestra. El misterio es parte del chiste.
- **En la partida** ya existe: quien va ganando lleva la corona encima (HUD de la Fase 4g).

## Los cuatro clanes

Sin nombres: se llaman por su color. Cada clan pelea a su manera, que es su habilidad, y su carácter se nota en cómo
se mueve en las escenas.

| Clan | Habilidad | Carácter (en las escenas) |
|---|---|---|
| Amarillo | Blink (se teletransporta) | nervioso y escurridizo: aparece donde no debe, se lleva la corona y desaparece |
| Rojo | Embestida | cabezota: va siempre de frente, aunque haya una pared |
| Verde | Pisotón | grandón y pesado: llega el último, pero cuando cae, tiembla todo |
| Azul | Onda de choque | el listillo: pelea de lejos y espera a que los demás se cansen |

## El viaje de la corona

Cada tema de mapas es un sitio por el que pasó la corona de mano en mano. Se cuenta con **detalles del fondo**, sin
texto, en el orden del viaje:

| # | Tema | Lo que pasó allí (detalle del fondo) |
|---|---|---|
| 1 | Bosque | la corona cae del cielo en un claro: un cráter pequeño con hierba aplastada |
| 2 | Desierto | alguien huyó con ella: huellas que se pierden entre cajas derrumbadas |
| 3 | Oeste | un cartel de "se busca" con el dibujo de la corona (dibujo, sin letras) |
| 4 | Fábrica | la copiaron en una cinta transportadora: coronas falsas amontonadas; por eso hay tantas peleas |
| 5 | Láser | un laboratorio intentó analizarla: un pedestal vacío entre láseres |
| 6 | Invierno | se quedó congelada en un bloque de hielo: el hueco con su forma |
| 7 | Lava | casi se funde: una corona derretida (falsa) flotando en la lava |
| 8 | Halloween | los fantasmas de sus antiguos dueños: siluetas de stickmen con corona que se desvanecen |
| 9 | Castillo | el trono vacío donde debería estar |
| — | Jefes | los guardianes del trono (ver abajo) |

## Los jefes: los guardianes del trono

El tema Jefes (ids 160-169, 4 mapas previstos en `docs/MAPAS.md`) es la última parada antes del trono. Los guardianes
llevan siglos protegiendo un trono vacío y no saben muy bien por qué: el chiste es que guardan algo que no está.

**Cómo funcionan en la partida:** el jefe es una **trampa viva** que controla el anfitrión. Ataca a todos
por igual con un patrón que se aprende; se le puede golpear para aturdirlo un momento o empujarlo, pero no tiene vida
ni se le mata. Los jugadores siguen jugando su partida de siempre (vidas y %), con un enemigo común que los complica.
Así no cambian las reglas y funciona igual con 2, 3 o 4 jugadores.

| # | Guardián | Cómo es | Qué hace en la partida |
|---|---|---|---|
| 1 | El Portero | un stickman de piedra enorme en la puerta del castillo | golpea el suelo: ondas que lanzan por el aire a quien pille de pie |
| 2 | La Armadura Vacía | una armadura que se mueve sola, sin nadie dentro | lanza su espada, que vuelve como un bumerán, y a veces se le cae la cabeza |
| 3 | El Bufón | el único que se ríe de todo | tira tartas y bombas de broma (unas explotan y otras no) |
| 4 | El Trono | el propio trono cobra vida: no quiere a nadie sentado | aplasta y empuja hacia fuera a quien se acerque al centro del mapa |

El Trono enlaza con el final: es lo único que no quiere la corona.

**Con el tiempo se enfadan** (solo juego, sin cambiar la historia; P8a y P8b, ADR-010c y 010d): a los 40 s y a los
80 s de ronda cambian de fase (más rápidos, ojos naranjas y luego rojos, destello y rugido) y desde la segunda fase
alternan su ataque con uno nuevo: rocas del Portero, tajo bajo de la Armadura, bomba gigante del Bufón y rayo de
los ojos del Trono. En la tercera fase ese ataque nuevo mata.

## La introducción

- **Al abrir el juego por primera vez**, una escena de unos 19 segundos (con la cámara lenta), que se salta con
  cualquier botón. En el claro del Bosque, de noche, cae del cielo la corona. Amarillo aparece de un Blink y la coge;
  Rojo llega con su Embestida y Amarillo la esquiva con otro Blink; Rojo encadena patada (Amarillo la salta),
  puñetazo (se echa atrás) y un uppercut a cámara lenta que lo manda por los aires. Verde pisa y su onda lanza a
  Rojo dando una voltereta; Azul, de brazos cruzados, frena a Verde con su Onda de choque y la corona le cae en la
  mano. Rojo, enfadado, atraviesa otra Onda de Azul con una Embestida y la corona sale disparada al cielo. Todos
  miran arriba y salen corriendo tras ella, cada uno a su manera. Título.
- Hecha con los principios de animación de Alan Becker (anticipación, impacto, parones, seguimiento, estelas,
  cámara que se acerca a cada golpe), sin copiar sus personajes ni escenas. Cada golpe toca de verdad (lo comprueban
  las pruebas) y nadie se dobla al caer.
- **Después**, la misma idea en **bucle detrás del menú**: no bloquea nada.

## La ceremonia al ganar

Al terminar una partida, el ganador se pone la corona y la levanta. Los demás, tirados por el suelo como ragdolls.

## El final oculto

- **Se desbloquea al sumar 10 victorias en ese PC** (de cualquier jugador).
- **Qué se ve:** la corona vuelve por fin a su trono en el Castillo, pasando junto a los guardianes dormidos… y justo
  entonces llega otro stickman corriendo a por ella. **La pelea nunca acaba.** Fundido a negro.
- **Se ve una vez** al desbloquearse; después queda un **icono de corona en el menú** (sin texto) para volver a verlo.

## Qué está decidido

- Decidido por Erick (2026-10-19): todo lo anterior, jefes incluidos (como trampas vivas, dentro de esta misma tanda).
- Todo se dibuja por código, como el resto del juego (sin imágenes ni IA de imagen). Las escenas mudas usan el mismo
  dibujo de stickman del juego (`StickmanView`) con poses de guion (`ScenePose`, `MuteScene`), sin física: son una
  función pura de la hora, así que se ven igual siempre.

## Dónde está en el código (sub-fases L1-L7)

| Sub-fase | Qué | Archivos principales |
|---|---|---|
| L1 | introducción la primera vez y mural en bucle en la sala local | `src/fx/scene_pose.gd`, `src/fx/mute_scene.gd`, `src/ui/intro_overlay.gd`, `src/lobby/crown_loop.gd` |
| L2 | ceremonia de la corona en los resultados | `src/fx/crown_ceremony.gd`, `src/ui/results_overlay.gd` |
| L3 | final oculto (10 victorias) y la caja de la corona en la sala | `src/ui/ending_overlay.gd`, `src/lobby/lore_progress.gd` |
| L4 | el viaje de la corona en los fondos de cada tema | `src/fx/theme_story.gd` |
| L5-L7 | los cuatro guardianes y sus mapas (160-163) | `src/levels/mechanics/mech_boss.gd`, `src/levels/mechanics/boss_*.gd`, `data/maps/boss/` |

El progreso (introducción vista, victorias en este PC, final visto) va en `settings.cfg`, sección `progress`.

# Estilo y sensación: lo que pidió Erick (2026-10-07)

Erick jugó el original (*Stick Fight: The Game*) y pasó cinco capturas como referencia de **identidad visual y de
cómo se usan los menús**. Están en `C:\Users\erick\Documents\stick-brawl-wt\_referencia\` (fuera del repo: son
capturas de un juego comercial; sirven de guía, no se copian ni se distribuyen). Este archivo manda sobre lo que
diga `docs/PLAN.md` en estos puntos.

Regla de fondo: **parecerse en estilo, no copiar**. Textos propios y en español, formas propias, ningún asset ajeno.
El nombre del juego sigue sin poder contener "Stick Fight" ni "Smash".

## Lo que se ve en las capturas

1. `01_lobby_vacio`, `02_lobby_con_jugador`: el juego abre directamente en una arena jugable. Fondo azul marino muy
   oscuro con viñeta (más claro y grisáceo en el centro, casi negro en los bordes). Texto enorme, en mayúsculas,
   tipografía condensada muy gruesa, **apagado** (gris sobre gris, forma parte del fondo): "pulsa un botón para
   unirte" y debajo, más pequeño, "elimina a tus amigos para empezar". El stickman es fino, de color plano
   saturado, con cabeza redonda pequeña. En una esquina, un rótulo "ONLINE >" con el contador de jugadores: se
   cambia de modo caminando hasta ese borde.
2. `03_pantalla_online`: misma arena, otro rótulo de fondo ("jugar online"), y las opciones son **cajas dentro del
   mundo** (partida rápida, crear partida) que el jugador golpea o toca. "< LOCAL" en la esquina contraria.
3. `04_menu_pausa`: lista vertical de botones rectangulares **blancos con brillo**, texto oscuro en la misma
   tipografía, sobre el juego oscurecido y desenfocado.
4. `05_menu_controles`: título grande blanco con brillo; tabla de acciones (arriba, abajo, izquierda, derecha,
   atacar, bloquear, lanzar) con dos columnas de teclas (teclado+ratón y segundo teclado); botones "restablecer" y
   "volver".

## Decisiones que salen de ahí

| Tema | Decisión |
|---|---|
| Fondo | Azul marino oscuro con viñeta; nada de paisajes recargados. Cada nivel puede variar el tono, sin perder la sobriedad. Única excepción: un dibujo tenue por tema con el momento del viaje de la corona (`ThemeStory`, 3,5 % de opacidad, `docs/LORE.md`) |
| Tipografía | Condensada y muy gruesa. Sin descargas: `SystemFont` con Impact (viene con Windows) y respaldo Arial Black. Si Erick aprueba descargar una libre (p. ej. Anton, OFL), se cambia |
| Botones de menú | Rectángulos blancos con brillo suave y texto oscuro; el enfocado se distingue claramente (tamaño o color) |
| Stickman | Fino, color plano, brillo suave. **Cuerpos "de gelatina"**: los actuales son demasiado rígidos (ver abajo) |
| Partículas | Pocas. **Humo blanco pequeño al atacar** (como el original). Polvo mínimo al aterrizar y, corriendo, una bocanada pequeña cada paso (P6d, como el original). Nada continuo |
| Sonido | Discreto en lo que se repite (salto, aterrizaje) |
| HUD | Abajo, como en Smash: por jugador su color, su **nombre**, sus **vidas** y su **porcentaje** |
| Atacar | Hacia donde apunta el **ratón** (teclado 1) o el stick derecho (mando). Clic izquierdo = atacar |
| Bloquear | Clic derecho = **escudo protector** visible que dura un tiempo limitado (no estaba en el plan como tal: el plan tenía un parry de toque) |
| Lanzar | F (teclado 1) |
| Corona | La lleva puesta (sobre la cabeza del stickman, en el lobby y en la partida siguiente) **el ganador de la partida anterior**, y nadie más. No es por número de victorias acumuladas. Se pierde al terminar la sesión o si ese jugador se va |
| Lobby | Arena jugable al abrir el juego (unirse pulsando, cambiar de modo caminando al borde, cajas para elegir). Se hace cuando exista el KO (después de 4f) |

## Comentarios de Erick tras ver lo integrado (2026-10-08)

Le gusta el resultado en general. En concreto:

- **Stickmen (aspecto nuevo): bien, le gustó.** **La corona: "quedó súper".** No tocar. *(Lo de los stickmen
  queda sustituido por la decisión del 2026-10-12, más abajo; la corona sigue sin tocarse.)*
- **Escudo:** vale mientras no dure mucho. Hoy: 1 s como máximo y 1 s de espera. Se queda así. La cobertura es
  amplia (200°); lo que le importa es el tiempo, no el ángulo.
- **HUD: demasiado grande** (nombre, color y porcentaje). Hay que reducirlo: paneles claramente más pequeños y
  discretos, sin perder legibilidad del porcentaje.
- **Menú de inicio y lobby: lo único que no le convence.** El menú principal se ve "tosco y sencillo, un menú
  normal de cualquier juego", y el lobby de paneles ("LOBBY - partida en este PC") se ve muy simple, con poca
  jerarquía y contraste. Quiere lo del original, que recuerda así:
  1. El juego abre directamente dentro de una sala (el recuadro de sus capturas), con un texto grande de fondo que
     dice que te muevas para empezar.
  2. Al moverte (o pulsar), **tu personaje cae desde arriba** dentro de la sala.
  3. Quedarte en esa primera sala es jugar en **local**.
  4. A la derecha hay una **puerta**: el personaje la **empuja**, se abre y pasa a una segunda sala donde hay unas
     **cajitas**: la parte **online** (unirse) y la de **crear partida** (host).
  Esto sustituye al menú principal y al lobby de paneles como forma normal de entrar. Opciones, controles y salir
  siguen existiendo como menú superpuesto (Esc), con el estilo de botones blancos que ya le gustó.

### Precisiones de Erick sobre la sala de entrada (2026-10-08, más tarde)

- **Empezar en local = eliminar a un amigo**, como en el original ("lo más interactivo"). Nada de caja "EMPEZAR".
  En cuanto haya dos jugadores en la sala, **el texto de fondo cambia** para decirles que tienen que pelearse para
  empezar ("para que sepan que tienen que madrearse").
- **Sala online: las cajas son para meterse dentro.** En el original te metes en la caja, **la caja se cierra** y
  empieza a buscar. Hay que adaptarlo a lo que el juego puede hacer:
  - "partida rápida" no puede ser emparejamiento por internet (no hay servidores), pero sí su equivalente local:
    **buscar una partida creada en la red local** y entrar en la primera que aparezca;
  - "crear partida": te metes, se cierra y quedas de anfitrión esperando;
  - unirse por IP queda como alternativa cuando la búsqueda no encuentra nada (o para Tailscale/internet).
- Las cajas pequeñas de opciones (nivel, color) pueden seguir activándose a golpes.

### Mando real de Erick (2026-10-08)

Dejó conectado un mando de Xbox One **con drift**: el stick izquierdo marca −0.88 en X en reposo (medido con el
escenario `pad_probe`; Y 0.08, stick derecho 0.00). Las corridas sin ventana no ven mandos reales (0 dispositivos);
las de ventana sí. El juego tiene que tolerar un mando así: no unirse solo, no correr solo, y poder moverse con la
cruceta.

## Tras jugar el original (2026-10-08, tarde): golpe con impulso y aviso de carga

Erick volvió a jugar *Stick Fight* y comparó. Pendiente de hacer:

- **El golpe lanza al personaje.** Hoy hay que estar justo de frente y el puñetazo sale "tieso". En el original el
  personaje **se impulsa hacia donde golpea** (un mini-dash), con el cuerpo blando: se lanza contra el rival. Hay que
  dar al atacante un impulso corto en la dirección de apuntado al empezar el golpe (más en el golpe cargado), que el
  torso y la cadera acompañen, y que el alcance efectivo crezca con ese avance. Sin pasarse: no debe sacar al jugador
  de una plataforma por un toque, ni romper los umbrales de separación de articulaciones. Vale en suelo y en aire.
  Afecta a `AttackController`, a `AttackData` (impulso por ataque), a los escenarios de alcance (`aim_punch`,
  `attack_smoke`) y al títere (el avance ya viaja en los snapshots).
- **El ataque cargado tiene que verse.** Hoy no se sabe si se está cargando. Mientras se mantiene el botón, el brazo
  que golpea **parpadea o brilla** (más intenso al llegar a la carga completa, a los 0.30 s), también en los títeres
  de la red (hay un bit libre en los flags del snapshot; si se usa, sube `Protocol.VERSION`). Discreto: brillo en el
  brazo, sin partículas continuas ni sonido repetido.
- **Armas:** el original tiene muchas; es lo que más echa en falta. Prioridad alta.

Su criterio de fondo: que el juego sea **cómodo y no aburrido**.

## Decisión del 2026-10-12: rehacer el dibujo del stickman

Erick pidió cambiar también el dibujo del stickman "para que sea lo más similar al original, se vea bien y
guste visualmente". Esto **sustituye** el "No tocar" del aspecto de los stickmen del 2026-10-08. **La corona
sigue sin tocarse** ("quedó súper"; solo se asienta sobre la cabeza nueva). Sigue valiendo la regla de fondo:
parecerse en estilo, no copiar; ningún asset ajeno. Cómo es el original, según lo vio Erick:

- Figura de palo **fina**, de grosor constante y extremos redondeados: el trazo es de 1/4 a 1/3 del diámetro
  de la cabeza.
- **Cabeza redonda pequeña**: su diámetro es ~1/6 de la altura del cuerpo de pie.
- **Color plano y saturado**, igual en todo el cuerpo: sin sombreado, sin un brazo o pierna más oscuro que el
  otro, sin que se note el solape de segmentos en codos y rodillas.
- Brazos y piernas son **una sola línea continua que se dobla** en codo y rodilla.
- **Poco brillo**: un halo muy suave como mucho. Se lee nítido incluso pequeño, sobre fondo oscuro y plano.

Es un cambio solo de dibujo: ni cuerpos, ni colisiones, ni articulaciones, ni red. Los valores están en
`data/stickman_config.tres` (grupo "Dibujo"); el detalle, en `docs/TUNING.md` ("Dibujo del stickman").

## Cuerpos de gelatina

En el original los ragdolls son blandos: al recibir un golpe se doblan y bambolean, los brazos cuelgan y oscilan, y
tardan un instante en recuperar la forma. Los nuestros usan músculos críticamente amortiguados (ζ = 1) a 5–8 Hz y
se ven rígidos. Sí se puede: es ajuste, no rediseño. Palancas, por orden:

- menos amortiguación en brazos, cabeza y columna (ζ 0.4–0.6: oscilan un par de veces antes de parar);
- menos frecuencia en brazos y cuello (cuelgan y siguen el movimiento con retraso);
- al recibir un golpe, bajar la fuerza de TODO el cuerpo un momento (también en golpes flojos) y devolverla en rampa;
- al golpear, que el propio atacante se deforme un poco (retroceso);
- piernas y cadera siguen firmes: que se tenga de pie y corra bien manda sobre lo blando.

Los umbrales de la Fase 1 (de pie, correr, saltar, separación de articulaciones ≤ 6 px) siguen valiendo. Si alguno
impide lograr el aspecto, se informa con números y decide Erick.

## Controles por defecto (cambian respecto a 3a)

| Acción | Teclado 1 | Teclado 2 | Mando |
|---|---|---|---|
| Mover | W A S D | flechas | stick izquierdo / cruceta |
| Apuntar | ratón | última dirección | stick derecho |
| Saltar | W o Espacio | flecha arriba | A |
| Atacar | clic izquierdo | C | X |
| Bloquear (escudo) | clic derecho | V | B |
| Lanzar | F | B | RB |
| Habilidad | Q (por confirmar) | N (por confirmar) | Y |

Pantalla "Controles" en el menú, con esta tabla. El remapeo libre sigue fuera de alcance salvo que Erick lo pida.

## Fuera de alcance (aunque salga en las capturas)

"Partida rápida" con emparejamiento público, editor de niveles. "Crear partida" y "unirse por IP" sí existen.

## Decisiones de Erick sobre el golpe con impulso (2026-10-13)

Las dos las tomo Erick el 2026-10-13, despues de ver el impulso del golpe, el freno de borde y la animacion:

- **Alcance del golpe: lo mas parecido al original.** En el original el personaje se lanza contra el rival al
  pegar; eso es el impulso (`AttackData.lunge_speed`). Por eso se autorizo subir el umbral BEYOND del escenario
  `punch` (rival que NO debe recibir el jab) de 80 a 110 px (`BEYOND_MARGIN` de 20 a 50). Es el unico umbral
  existente que se toco y solo ese valor. Medido con las poses nuevas: el jab llega a 88 px y el golpe fuerte a
  116 px (cadera a cadera, rival quieto, sin apuntar); sin impulso eran 68 y 76.
- **Impulso vertical en el aire recortado ("me parece bien el nerfeo").** En el aire, la parte del impulso que va
  hacia ARRIBA se queda en el 40 % (`Stickman.LUNGE_AIR_UP_SCALE`): el golpe cargado hacia arriba no debe sustituir
  al doble salto. Salto + cargado hacia arriba cargando desde el despegue: apice 253 px (sin recorte 376; doble
  salto 355; salto solo 201). Lo horizontal y lo que va hacia abajo no cambian, ni nada en el suelo.

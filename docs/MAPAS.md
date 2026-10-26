# Guia para hacer mapas

Para quien anada mapas al catalogo. **Un mapa es un archivo de datos y nada mas**: se deja en
`data/maps/<tema>/<nombre>.tres`, se valida con los tests y entra solo en el juego (catalogo, rotacion, caja de
NIVEL de la sala, humo `maps_smoke`). No hay ninguna lista que tocar ni codigo que escribir.

Regla del proyecto: los temas recrean **como funcionan** los mapas de *Stick Fight: The Game*, con **trazados
propios** (parecerse en estilo, no copiar). El arte es lo ultimo: un mapa nunca dice de que color es nada.

## 1. El archivo

Texto plano, formato de recurso de Godot. Ejemplo completo (`data/maps/halloween/luna_nueva.tres`):

```
[gd_resource type="Resource" script_class="LevelDef" format=3]

[ext_resource type="Script" path="res://src/levels/level_def.gd" id="1_def"]

[resource]
script = ExtResource("1_def")
id = 150
theme = &"halloween"
display_name = "Luna nueva"
solids = Array[Rect2]([Rect2(-900, 0, 400, 64), Rect2(-200, 0, 400, 64), Rect2(500, 0, 400, 64)])
platforms = Array[Rect2]([Rect2(-650, -180, 300, 48), Rect2(350, -180, 300, 48)])
spawns = PackedVector2Array(-760, 0, -500, -180, 500, -180, 760, 0)
pieces = Array[Dictionary]([{
"kind": "ghost",
"rect": Rect2(-500, 0, 300, 48),
"solid_ms": 3000,
"gone_ms": 1300
}, {
"kind": "ghost",
"rect": Rect2(200, 0, 300, 48),
"solid_ms": 3000,
"gone_ms": 1300,
"phase_ms": 2600
}, {
"kind": "ghost",
"rect": Rect2(-150, -350, 300, 48),
"phase_ms": 1250
}])
```

Las tres primeras lineas son siempre iguales. **No escribir `uid=`** en ningun sitio.

| Campo | Que es |
|---|---|
| `id` | Numero del mapa. **Viaja por la red: no se cambia ni se reutiliza nunca.** Tiene que caer en el rango de su tema (tabla del punto 6); coge el primero libre |
| `theme` | Clave del tema: `&"woods"`, `&"desert"`, `&"factory"`, `&"castle"`, `&"winter"`, `&"laser"`, `&"western"`, `&"lava"`, `&"halloween"`, `&"boss"`. Tiene que ser el nombre de la carpeta |
| `display_name` | Nombre que ve el jugador: en espanol, sin tildes ni enes (la tipografia del juego va en ASCII) y **unico en todo el catalogo** |
| `solids` | Bloques solidos: no se atraviesan por ningun lado |
| `platforms` | Plataformas atravesables: se sube saltando a traves y se baja con abajo + salto |
| `spawns` | Los **4** puntos de aparicion, como pares `x, y`: donde se apoyan los pies, es decir, la `y` de la parte de arriba de una pieza fija. El jugador aparece 80 px por encima y cae de pie |
| `pieces` | Trampas y mecanicas (punto 3). Se puede omitir |
| `blast_rect` | Zona de muerte. **Normalmente se omite**: se calcula sola (600 px a los lados y por abajo y 700 por arriba de la geometria fija). Se escribe solo si hace falta otra |
| `weapons` | Armas fijas, `{"weapon": "clave", "at": Vector2(x, y)}`. **Reservado**: se guarda y se valida su forma, pero aun no hace nada (las armas no estan integradas) |

Medidas en px del mundo. **x crece a la derecha, y crece hacia ABAJO**. Un rectangulo es
`Rect2(x, y, ancho, alto)` con `(x, y)` en su esquina de arriba a la izquierda: **la `y` de una plataforma es la
altura a la que se pisa**. Lo comodo es poner el suelo principal en `y = 0` y centrar el mapa en `x = 0`.

## 2. Medidas del juego (para trazar con criterio)

| Que | Cuanto |
|---|---|
| Stickman de pie | 112 px de los pies a la coronilla; la cadera, a 56 px del suelo; ocupa ~32 px de ancho |
| Correr | ~375-420 px/s |
| Salto | sube ~207 px (la revision automatica da por bueno hasta **190 px**) y dura 1.3 s |
| Salto + salto aereo | sube ~420 px apurando (la revision da por bueno hasta **330 px**) |
| Hueco al mismo nivel | la revision da por bueno hasta **300 px**; subiendo 160 px, hasta 225; bajando 200 px, hasta 360 |
| Golpes | el jab llega a 60 px y el fuerte a 70; un golpe fuerte al 0 % lanza ~300 px |
| Pantalla | el mapa entero (geometria fija) no puede pasar de **2444 x 1050 px**; lo normal son 1600-1900 de ancho |

Reglas que comprueba el juego (si se rompe alguna, el test dice cual y con que numeros):

- Toda pieza mide **48 px o mas** de grosor (alto y ancho).
- Entre dos piezas no puede quedar un hueco de **8 a 60 px** (atrapa un brazo o una pierna): o se tocan, o mas
  de 60 px. Dos piezas fijas no se pisan. Dos piezas pegadas con la parte de arriba a la misma altura son un
  suelo con costura: hacer una sola.
- Dos atravesables una sobre otra (aunque solo compartan una esquina) dejan **132 px libres** entre la parte
  de abajo de la de arriba y la parte de arriba de la de abajo: con plataformas de 48 px, **180 px entre sus
  partes de arriba**. Los escalones tipicos son de 160-180 px.
- **Apariciones**: exactamente 4, sobre geometria fija (nunca sobre un fantasma ni una plataforma movil), a
  150 px o mas unas de otras, con 210 px libres por encima del suelo (nada de geometria justo encima) y a
  **200 px o mas de cualquier pieza de `pieces`**, tambien de las que no hacen dano, en cualquier instante de
  la ronda.
- **Caminos**: desde cada aparicion se llega a pie o saltando a todas las demas (los fantasmas, las cintas, los
  pilares y las plataformas moviles cuentan como suelo para esto).
- Las piezas de `pieces` quedan dentro de lo que ensena la camara: la geometria fija mas 200 px a los lados,
  400 por arriba y 150 por abajo.

Buen trazado para ESTE juego (es un juego de sacar al rival del mapa):

- **Los lados abiertos**: nada de paredes en los bordes. Que un golpe fuerte cerca del borde mande fuera.
- Pensado para 2-4 jugadores: de 4 a 8 sitios donde estar de pie, en 2 o 3 alturas. Con menos se amontonan;
  con mas, nadie se encuentra.
- Los 4 puntos de aparicion repartidos (dos a cada lado, o en alturas distintas), nunca dos pegados ni uno
  al borde del vacio.
- Plataformas de 200-300 px de ancho para pelear encima; de menos de 150 px son solo de paso.
- Las trampas, en los sitios de paso y en el centro, nunca junto a las apariciones; que se vean venir.
- Cada mapa, una idea: un puente que falla, una torre, un foso. Si dos mapas del mismo tema se parecen, sobra uno.

## 3. Piezas disponibles (`pieces`)

Cada pieza es `{"kind": "...", "rect": Rect2(...), parametros...}`. `rect` es lo que ocupa (ver la columna).
Los parametros son opcionales: sin ellos valen los de por defecto. Lo que hace cada una, sus numeros y lo
medido estan en `docs/TUNING.md` ("Trampas por nivel" y "Mecanicas de mapa"). Ninguna mata por si sola: las
que hacen dano suman % y lanzan.

| `kind` | Que es | `rect` | Parametros (por defecto) |
|---|---|---|---|
| `ghost` | Plataforma fantasma: firme, avisa parpadeando y desaparece | la plataforma | `solid_ms` (2600), `warning_ms` (900, minimo 400), `gone_ms` (1500), `phase_ms` (0) |
| `platform` | Plataforma movil, ascensor o giratoria | la plataforma en reposo | `travel` (Vector2(240, 0); `Vector2(0, -240)` es un ascensor), `period_ms` (4000; 0 = no se desplaza), `phase_ms`, `spin_period_ms` (0 = no gira), `swing_degrees`, `oneway` (true) |
| `conveyor` | Cinta transportadora | la cinta | `speed` (140 px/s; negativa = a la izquierda; tope 360), `oneway` (true) |
| `pillar` | Pilar que se hunde al pisarlo | el pilar arriba del todo | `sink_depth` (140), `sink_speed` (70), `rise_speed` (50), `load_delay_ms` (150), `release_delay_ms` (400) |
| `crusher` | Paredes que aplastan (30 %) | todo lo que ocupan abiertas | `block_width` (90), `closed_gap` (120, minimo 112), `crush_gap`, `open_ms`, `warning_ms`, `close_ms`, `hold_ms`, `reopen_ms`, `phase_ms` |
| `sweep_laser` | Laser de barrido (10 %) | lo que barre: emisor en el centro del lado de arriba, rayo = alto | `half_angle_degrees` (40), `center_degrees` (0), `period_ms` (5000), `phase_ms`, `spin` (false), `beam_width` (14) |
| `pendulum` | Bola de pinchos en pendulo (20 %) | lo que barre: cuelga del centro del lado de arriba | `swing_degrees` (55), `period_ms` (3200), `phase_ms`, `ball_radius` (34) |
| `spikes` | Pinchos fijos (15 %) | la fila de pinchos | ninguno |
| `lava` | Lava (12 %, lanza recto hacia arriba) | la franja | ninguno |
| `laser` | Laser fijo que se enciende y se apaga (10 % cada 0.25 s) | la columna | ninguno (ciclo fijo de 4 s) |
| `saw` | Sierra que sube y baja 210 px (14 %) | un cuadrado; la sierra asoma 60 px por encima de su centro y baja 150 | ninguno (recorrido fijo) |
| `crates` | Caja rompible a golpes (no hace dano) | la caja (64 x 64) | ninguno |
| `boxes` | Cajas fisicas (Desierto): se apilan, vuelcan con golpes, balas y explosiones, caen y se pisan. No hacen dano | el hueco que llenan: con `box_size`, una rejilla de cajas (filas desde abajo); sin el, una sola caja del tamano del rectangulo | `box_size` (Vector2(0, 0) = una caja), `density` (1.0), `friction` (0.8), `bounce` (0.0), `hit_speed` (45 px/s por punto de dano), `bullet_speed` (12), `blast_speed` (900) |
| `barrel` | Barril explosivo (Oeste): cualquier golpe, bala o explosion lo enciende; parpadea y explota (25 % en el centro, 8 % en el borde, y enciende a los barriles cercanos) | el barril (48 x 64 va bien) | `fuse_ms` (1200), `chain_fuse_ms` (250), `blast_radius` (170), `blast_inner_radius` (56), `center_damage` (25), `edge_damage` (8), `base_knockback` (80), `knockback_growth` (115), `edge_knockback_scale` (0.45), `lift` (0.45) |
| `ice` | Hielo rompible (Invierno): un bloque solido que se rompe con balas, golpes fuertes y explosiones; quien esta encima cae | el bloque | `toughness` (26), `min_strike_damage` (8: el jab no cuenta), `strike_factor` (1), `bullet_factor` (1), `blast_factor` (3) |
| `chain_platform` | Plataforma colgada de cadenas (Castillo, Lava): se balancea un poco cuando alguien cae encima y cae (con quien este encima) cuando se rompen todas sus cadenas a tiros, golpes fuertes o explosiones | la plataforma; las cadenas suben `chain_length` desde su parte de arriba | `chains` (2; 1 = en el centro), `chain_length` (260), `oneway` (true), `toughness` (12 por cadena), `min_strike_damage` (8), `blast_factor` (2), `sway_px` (8), `sway_ms` (1800) |
| `boss_doorkeeper` | El Portero (Jefes; guardian del trono, docs/LORE.md): un gigante de piedra en el centro de la zona que avisa levantando los brazos y golpea el suelo; dos ondas corren a ras de suelo hasta los bordes de la zona (30 % y lanza hacia arriba; saltando se esquivan). Trampa viva: los golpes fuertes, las balas y las explosiones le quitan aguante y sin el queda mareado (no ataca) | el tramo de suelo que recorren las ondas (su lado de abajo es el suelo; el gigante, en el centro, mide unos 150 x 330) | `toughness` (60), `stun_ms` (3000), `min_strike_damage` (8), `blast_factor` (2), `period_ms` (4000), `stage_ms` (40000) |
| `boss_armour` | La Armadura Vacia (Jefes; guardian del trono): una armadura sin nadie dentro en el centro de la zona; avisa levantando la espada y la lanza a la altura del pecho (90 px del suelo), una vuelta a la derecha y la siguiente a la izquierda; llega al borde de la zona y vuelve como un bumeran (26 %, lanza de lado; desde las plataformas o agachado en el aire se esquiva). Mareada se le cae el casco. Trampa viva como el Portero | el tramo que recorre la espada (su lado de abajo es el suelo; la armadura mide unos 110 x 320) | `toughness`, `stun_ms`, `min_strike_damage`, `blast_factor`, `period_ms`, `stage_ms` (como el Portero) |
| `boss_jester` | El Bufon (Jefes; guardian del trono): sentado en el centro, en cada vuelta tira tres cosas en arco a puntos del suelo de la zona (se ve la sombra donde caen); unas son tartas que no hacen nada y otras bombas de broma que explotan al caer (25 %, lanza hacia arriba, radio 95). Donde caen sale de una cuenta fija, igual en todos los procesos. Trampa viva como el Portero | el suelo donde caen (su lado de abajo es el suelo; el Bufon mide unos 120 x 210) | `toughness`, `stun_ms`, `min_strike_damage`, `blast_factor`, `period_ms`, `stage_ms` (como el Portero) |
| `boss_throne` | El Trono (Jefes; guardian del trono): el propio trono, vivo, que no quiere a nadie sentado; en el centro de la zona, abre los ojos tallados (aviso) y aplasta su asiento: quien este encima o cerca sale lanzado hacia fuera (28 %). Es lo unico del castillo que no quiere la corona. Trampa viva como el Portero | lo que aplasta: el asiento y un poco a los lados (340 x 190 a ras del asiento; el trono mide 200 x 300 sobre el suelo de la zona) | `toughness`, `stun_ms`, `min_strike_damage`, `blast_factor`, `period_ms`, `stage_ms` (como el Portero) |
| `chain` | Cadena suelta rompible: cuelga del centro del lado de arriba al de abajo; no se pisa; las balas que la cruzan le quitan aguante | la columna de la cadena (48 de ancho como minimo) | `toughness` (12), `min_strike_damage` (8), `blast_factor` (2) |

`phase_ms` desfasa el ciclo: dos fantasmas con medio ciclo de diferencia se alternan (con el ciclo por defecto,
5000 ms: `phase_ms = 2500`); tres en fila con 1666 y 3333 hacen una ola.

Un fantasma, una cinta o un pilar **pegados a una pieza fija y a su misma altura** valen (alargan el suelo: un
suelo que se abre). Lo que no vale es meterlos dentro de la geometria ni dejarlos a 8-60 px.

Las piezas con estado (`boxes`, `barrel`, `ice`, `chain_platform`, `chain`) las decide el anfitrion y se ven
igual en todos los PCs. Cosas a saber al trazar con ellas:

- **Cajas** (`boxes`): se apoyan solo en la geometria fija y en otras cajas (no en hielo, fantasmas,
  pilares ni plataformas moviles: los atraviesan). Una pieza es un rectangulo lleno de cajas: una pila de
  6 es `{"kind": "boxes", "rect": Rect2(-32, -384, 64, 384), "box_size": Vector2(64, 64)}`; una caja larga,
  `{"kind": "boxes", "rect": Rect2(-96, -48, 192, 48)}`. **Como mucho 64 cajas por mapa.** Quietas son
  solidas (paredes y suelo); mientras se mueven se atraviesan (se pisan por arriba), para no aplastar a
  nadie. Los jugadores no las empujan andando: solo golpes, balas y explosiones.
- **Barriles** (`barrel`): solidos hasta que explotan; no vuelven en la ronda. Ponlos a mas de 170 px de
  las apariciones (la revision ya lo exige: 200 px de cualquier pieza). Dos barriles a menos de 170 px
  explotan en cadena.
- **Hielo** (`ice`): cuenta como suelo para la revision de caminos (como un pilar). Las apariciones nunca
  sobre hielo (solo sobre geometria fija).
- **Plataforma colgada** (`chain_platform`): cuenta como suelo (atravesable por defecto). Al caer se posa
  en la geometria fija que tenga justo debajo, o se va del mapa si no hay nada: lo tipico es lava, pinchos
  o vacio debajo.

Los guardianes del tema Jefes (`boss_*`) son trampas vivas: su zona es todo lo que alcanza su ataque, asi
que las apariciones van fuera de ella (a 200 px como siempre). Un guardian por mapa.
Desde P8a (ADR-010c) pasan por tres fases segun la hora de la ronda (cada `stage_ms`, 40 s): cada una mas rapida
(1, 0,85 y 0,7 veces `period_ms`), con los ojos y un aura del color de la fase, y al cambiar destellan y rugen.
Mientras avisan, marcan en rojo donde van a pegar. Sus golpes no matan al tocarlos: sacan del nivel desde ~75 %.
Desde P8b (ADR-010d), en las fases 2 y 3 alternan su ataque de siempre con uno nuevo: el Portero tira una lluvia de
rocas, la Armadura un tajo bajo (se salta), el Bufon una bomba gigante y el Trono un rayo de los ojos a la altura del
pecho. En la fase 3 el ataque nuevo mata al tocarlo. Ninguno pide datos nuevos en el mapa.

Lo que aun NO existe: armas fijas por mapa, barriles de serpientes. Si un tema las necesita, no lo
simules con otra pieza: avisa.

## 4. Como se valida

Siempre con los scripts (nunca Godot a mano), desde la raiz del proyecto:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\import.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_scene.ps1 -Scenario maps_smoke -Seconds 120
```

1. `import.ps1` despues de crear o renombrar archivos.
2. `run_tests.ps1` (30 s): `tests/unit/test_level_catalog.gd` recorre **todo el catalogo** y dice, mapa por mapa
   y con numeros, que regla falla (formato, reglas de diseno, solapes, trampas contra apariciones, encuadre,
   caminos). Los mensajes nombran las piezas por su posicion en el archivo: `Solid0`, `Plat2`, `Piece1`,
   aparicion 3 (todo empieza en 0).
3. `maps_smoke`: juega una partida de 4 jugadores con un mapa por ronda y comprueba que caen de pie, que nadie
   recibe dano ni muere al aparecer y que cambiar de mapa no deja nodos colgando. Con muchos mapas, por tema:
   `-Seed 109` recorre solo el tema 9 (100 + numero de tema de la tabla del punto 6).
4. Antes de un commit, `tools\fmt.ps1 -Write` y el gate (`tools\gate.ps1 -Only maps` para lo de mapas).

No hay que tocar ningun test ni escenario para anadir un mapa. Si un mapa no pasa, se cambia el mapa: **no se
baja ningun umbral**.

## 5. Como se saca una captura

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_scene.ps1 -Scenario maps_smoke -Seed 1150 -Visual -Seconds 20
```

La semilla es **1000 + id del mapa**. Abre una ventana (sin sonido), juega una partida de 4 en ese mapa y guarda
`.out\shots\scene_maps_smoke_s1150_visual.png` a los 2.55 s de ronda (con el ciclo por defecto de los fantasmas,
se ven todos). Opciones, en `-Extra`: `'shot-ms=4000'` (otra hora de la ronda) y `'markers'` (dibuja las
apariciones y el contorno de cada pieza). Mirar la captura: que se lea de un vistazo, que no haya plataformas a
las que no se pueda llegar y que quepa todo.

Para jugarlo a mano: `play.cmd --quick --level=150` (sin sala de entrada, directo al mapa).

## 6. Temas

El tema dice el matiz del fondo y de las plataformas y que piezas son las suyas. "Faltan" es respecto a lo que
tenia el original (objetivo: unos 100 mapas).

| N | Tema (`theme`) | Nombre | Ids | Piezas propias | Hechos | Objetivo | Faltan |
|---|---|---|---|---|---|---|---|
| 0 | `classic` | Clasico | 0-9 | los 5 niveles de siempre, hechos a mano (escenas): no admite mapas de datos | 5 | 5 | 0 |
| 1 | `woods` | Bosque | 10-19 | solo plataformas fijas a varias alturas | 4 | 4 | 0 |
| 2 | `desert` | Desierto | 20-34 | `boxes` (pilas, torres, cajas largas y grandes), plataformas fijas | 0 | 10 | 10 |
| 3 | `factory` | Fabrica | 35-54 | `platform` (moviles, ascensores, giratorias), `conveyor`, `spikes`, `laser`, `crates` | 12 | 12 | 0 |
| 4 | `castle` | Castillo | 55-79 | `pendulum`, `crusher`, `platform` giratoria, `saw`, `chain_platform`, `chain` | 12 | 18 | 6 (los de cadenas: ids 67-79 libres) |
| 5 | `winter` | Invierno | 80-99 | `ice` (bloques y losas que se rompen) | 0 | 13 | 13 |
| 6 | `laser` | Laser | 100-114 | `laser`, `sweep_laser`, `platform` | 8 | 8 | 0 |
| 7 | `western` | Oeste | 115-129 | `barrel`, `crates`, `boxes` (armas iniciales: **no existen aun**) | 0 | 10 | 10 |
| 8 | `lava` | Lava | 130-144 | `lava`, `spikes`, `pillar`, `chain_platform`, `chain` | 8 | 10 | 2 (los de cadenas: ids 138-144 libres) |
| 9 | `halloween` | Halloween | 145-159 | `ghost` | 7 | 7 | 0 |
| 10 | `boss` | Jefes | 160-169 | jefes (**no existen aun**) | 0 | 4 | 4 |

Ids 170-199: libres para temas futuros. 200-254: niveles de prueba (no salen en ningun sitio). El 255 es
"ninguno" en los mensajes de red.

Mapas hechos:

| Id | Tema | Nombre | Idea |
|---|---|---|---|
| 10 | Bosque | El claro | Suelo ancho y cinco plataformas en arco, mas altas hacia el centro |
| 11 | Bosque | La loma | Un bloque alto parte el suelo en dos; escalones a cada lado y un altillo encima |
| 12 | Bosque | Dos orillas | Dos orillas con escalones a distinta altura y una plataforma sobre el hueco central |
| 13 | Bosque | El hoyo | Foso central con una repisa hundida, dos plataformas largas y una pequena en lo alto |
| 35 | Fabrica | La nave | Dos orillas con un foso de pinchos en medio y plataformas en arco encima |
| 36 | Fabrica | Cinta de carga | Suelo central firme y, a los lados, dos cintas que arrastran hacia el vacio |
| 37 | Fabrica | El montacargas | Suelo llano y una plataforma alta a la que solo suben dos ascensores que se alternan |
| 38 | Fabrica | La turbina | Dos orillas separadas por un hueco; en medio una giratoria, con una red debajo |
| 39 | Fabrica | Las dos cabinas | Dos galerias altas y, en el centro, dos ascensores que suben y bajan a contrafase |
| 40 | Fabrica | La lanzadera | Un foso ancho que se cruza en dos lanzaderas horizontales, una sobre otra |
| 41 | Fabrica | Linea de montaje | Tres cintas a tres alturas que empujan hacia el centro, y una isla pequena abajo |
| 42 | Fabrica | La esclusa | Una cinta larga que arrastra hacia un laser intermitente; por arriba, el desvio |
| 43 | Fabrica | El almacen | Tres alturas con cajas rompibles como topes y cobertura |
| 44 | Fabrica | Los engranajes | Tres islas unidas por dos giratorias que giran en sentidos contrarios |
| 45 | Fabrica | La trituradora | Dos cintas que convergen sobre un foso de pinchos; arriba, plataformas para salir |
| 46 | Fabrica | Sala de maquinas | Combinado: laser en el suelo, cinta a media altura, ascensor a una galeria con pinchos |
| 100 | Laser | Primera luz | Un laser de barrido colgado de una cubierta alta sobre el suelo; dos repisas |
| 101 | Laser | Tijeras | Dos laseres de barrido que se cruzan al centro a destiempo; los lados, a salvo |
| 102 | Laser | El faro | Un laser que da vueltas en el aire: el suelo esta a salvo, las plataformas del centro no |
| 103 | Laser | Cuenta atras | Tres puertas de laser en el suelo y una pasarela alta que las evita |
| 104 | Laser | Cruce a tiempo | Dos transbordadores que cruzan una cortina de laser justo cuando esta apagada |
| 105 | Laser | Pozo de luz | Una cubierta larga con un barrido debajo; dos ascensores laterales |
| 106 | Laser | Doble filo | Una cubierta con un barrido debajo y dos laseres encima que parten su superficie |
| 107 | Laser | Travesia | Dos pasarelas cortas hacia una isla central bajo un laser de barrido |
| 55 | Castillo | La muralla | Pasillo de almenas: dos merlones, un adarve central y dos repisas altas (sin trampas) |
| 56 | Castillo | El patio de armas | Patio ancho con una bola de pinchos que cuelga de una viga sobre el centro |
| 57 | Castillo | El puente levadizo | Foso sin fondo entre dos orillas altas; un puente va y viene y hay una plataforma encima |
| 58 | Castillo | La sala del verdugo | Dos muros con dientes que se cierran en medio del suelo; repisas y un puente alto |
| 59 | Castillo | Los dientes del foso | Tres losas y dos zanjas de las que asoma una sierra |
| 60 | Castillo | El engranaje | Una barra gigante gira entre dos terrazas, sobre un suelo largo |
| 61 | Castillo | Las campanas | Puente largo con dos bolas de pinchos que se turnan y un refugio central |
| 62 | Castillo | El calabozo | Suelo con dos tramos de pinchos, un bloque central y repisas para saltarlos |
| 63 | Castillo | La torre del homenaje | Torreon central al que se sube por dos ascensores que se alternan |
| 64 | Castillo | Las mazmorras | Zanja honda bajo un puente; la bola de pinchos cuelga del puente |
| 65 | Castillo | El puente roto | Trozos de puente a distintas alturas, pinchos en uno y una plataforma alta que va y viene |
| 66 | Castillo | Las tres pruebas | Un muro que aplasta, un tramo firme con repisa y una zanja con sierra |
| 130 | Lava | El lago de fuego | Tres islas de roca sobre la lava y plataformas en piramide (sin trampas aparte de la lava) |
| 131 | Lava | Pilares de ceniza | Tres pilares que se hunden al pisarlos unen las dos orillas |
| 132 | Lava | La caldera | Isla central con pinchos, dos pilares a cada lado y bordes altos |
| 133 | Lava | Camino de brasas | Escalera de islas hacia abajo con un pilar y una losa de pinchos |
| 134 | Lava | Las dos columnas | Dos torres altas unidas por tres pilares en V |
| 135 | Lava | El volcan | Dos escaleras de pilares que suben a una cima estrecha |
| 136 | Lava | La pasarela | Pasarela con pinchos sobre la lava y un pilar en el centro |
| 137 | Lava | El pozo de fuego | Orillas, isla baja con pinchos, dos pilares y plataformas altas |
| 145 | Halloween | La cripta | Islas unidas por dos puentes fantasma que se alternan; otros dos suben al altillo |
| 146 | Halloween | Paso en falso | Una orilla baja y una repisa alta unidas solo por dos escalones fantasma, con una red debajo |
| 147 | Halloween | El campanario | Torre: de la base al campanario por repisas fantasma que se alternan a cada lado |
| 148 | Halloween | Fuego fatuo | Tres fantasmas en ola sobre el vacio; por arriba hay un camino fijo, mas dificil |
| 149 | Halloween | La red de seda | Rombo: una losa central y cuatro fantasmas que la unen con las esquinas |
| 150 | Halloween | Luna nueva | Un suelo largo con dos trampillas fantasma, y un fantasma en lo alto |
| 151 | Halloween | El aquelarre | Tres columnas a distinta altura unidas por fantasmas, con repisas bajas para volver |

## 7. Donde esta cada cosa (por si hay que tocar codigo)

| Archivo | Que hace |
|---|---|
| `src/levels/level_def.gd` | `LevelDef`: el formato del mapa y su validacion de formato |
| `src/levels/level_builder.gd` | `LevelBuilder`: construye el `Level` (cuerpos, apariciones, anclas de pieza) desde un `LevelDef` |
| `src/levels/level_catalog.gd` | `LevelCatalog`: encuentra y carga todos los mapas de `data/maps/` |
| `src/levels/level_theme.gd` | `LevelTheme`: temas, rangos de ids y **aspecto** (matiz del fondo; que `LevelSkin` pinta) |
| `src/levels/level_skin.gd` | `LevelSkin`: como se dibuja cada pieza. Para otro arte: una clase hija por tema |
| `src/levels/level_audit.gd` | `LevelAudit`: la revision automatica (solapes, trampas, encuadre, caminos) |
| `src/game/level_picker.gd`, `lobby_options.gd` | Listas de mapas, rotacion y temas excluidos |
| `tests/unit/test_level_catalog.gd` | El test que recorre el catalogo |
| `src/debug/scenarios/sc_maps_smoke.gd` | El humo, la captura y la rotacion en red |

Las piezas de la segunda tanda: `src/levels/mechanics/mech_boxes.gd` + `box_authority.gd` (cajas),
`mech_prop.gd` + `prop_authority.gd` (lo comun de barriles, hielo y cadenas), `mech_barrel.gd`,
`mech_ice.gd`, `mech_chain.gd`, `mech_hang.gd` y sus datos (`mech_stack.gd`, `mech_keg.gd`,
`mech_frost.gd`, `mech_link.gd`). Nivel de prueba: `src/levels/level_mech2.tscn` (201,
`play.cmd --quick --level=201`).

**Cambiar el aspecto sin tocar los mapas**: los colores de cada tema estan en `LevelTheme.CENTER` y `EDGE` (de
ahi salen el fondo y los colores de las plataformas); el dibujo de las piezas fijas, en `LevelSkin`
(`LevelTheme.make_skin(tema)` decide cual usa cada tema). Las piezas de `pieces` se pintan solas
(`src/levels/traps/`, `src/levels/mechanics/`).

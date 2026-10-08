# Fisicas y tuning del stickman

> Valores de partida calculados sobre el papel; se afinan en las sub-fases 1c a 1i y se actualizan aqui en el mismo commit.
> Correcciones respecto a los bloques de abajo, segun `docs/PLAN.md`:
> - Los titeres remotos NO tienen cuerpos fisicos ni joints (la prueba T10 y las filas "titere remoto" no aplican).
> - No existe la capa 13 "reflector": el reflejo lo decide el PC de la victima al recibir el golpe.
> - La vista (`stickman_view.gd`) se mueve con `set_pose`, no cuelga de los cuerpos.
> - El torque de los músculos y de los límites se calcula con el PD implícito de `docs/DECISIONS.md` ADR-004,
>   no con la fórmula explícita del bloque `stickman.gd` de abajo (esa diverge con el personaje en el aire).
> - El orden de las sub-fases de la Fase 1 es el de `docs/PLAN.md` (1a a 1j); la matriz del spike corre en 1e.

## Especificación del stickman (geometría, inercias y PD)

Convención: los 11 cuerpos se autoran de pie con rotation=0, origen en el centro del segmento y forma centrada. Cada PinJoint2D se coloca en la posición global del pivote. La inercia se fija explícita (no automática).

| Cuerpo | masa | forma | hueso (px) | inercia propia |
|---|---|---|---|---|
| cabeza | 1.0 | círculo r=10 | 20 | 50 |
| pecho | 2.5 | cápsula r=6, h=40 | 28 | 363 |
| cadera | 2.5 | cápsula r=6, h=26 | 14 | 171 |
| brazo x2 | 0.6 | cápsula r=4, h=28 | 20 | 42.4 |
| antebrazo x2 | 0.5 | cápsula r=4, h=28 | 20 | 35.3 |
| muslo x2 | 1.0 | cápsula r=4, h=32 | 24 | 90.7 |
| pantorrilla x2 | 0.8 | cápsula r=4, h=32 | 24 | 72.5 |

Altura 24+24+14+28+20 = 110 px. Masa total 11.8. Ratio máximo 5:1.

Inercia efectiva por articulación, calculada una vez en _ready: I_eff = I_hijo + m_hijo*|c_hijo - pivote|^2 + suma de M_subárbol_k*|pivote_k - pivote|^2. Valores con esta geometría: rodilla 188, cadera-muslo 696, codo 85, hombro 302, cuello 150, cintura ~3120, cadera raíz ~627.

```gdscript
# stickman.gd, cada tick y por articulación j (hijo c, padre p)
var actual: float = c.rotation if spec.space == WORLD else angle_difference(p.rotation, c.rotation)
var w: float = c.angular_velocity if spec.space == WORLD else c.angular_velocity - p.angular_velocity
var err: float = clampf(angle_difference(actual, target), -1.0, 1.0)
var wn: float = TAU * spec.freq_hz
var damp_scale: float = BASE_DAMP + (1.0 - BASE_DAMP) * muscle_strength   # BASE_DAMP = 0.15
var tau: float = i_eff * (muscle_strength * wn * wn * err - damp_scale * 2.0 * spec.zeta * wn * w)
tau += limit_torque(j)   # 3*Kp*exceso, unilateral, no escala con muscle_strength
c.apply_torque(tau)
if spec.space == PARENT:
    p.apply_torque(-tau)
```

Estabilidad (assert en _ready y test GUT): S = (Kp*dt^2 + 2*Kd*dt)/I_eff, con Kp = I_eff*wn^2 y Kd = 2*zeta*I_eff*wn. Límite teórico S < 4; diseño S <= 2.0 con músculo solo y <= 3.0 con límite activo. A 120 Hz y zeta=1 eso da f <= 8.5 Hz (límite teórico 15.8 Hz). Ejemplo muslo a 5 Hz: Kp = 686000, Kd = 43700, S = 1.12; las cifras son grandes por las unidades en píxeles.

Orden fijo dentro de _physics_process de stickman.gd (balance, locomotion y joint_limits son ayudantes sin _physics_process propio): leer estado, pose objetivo, límites, músculos, equilibrio, locomoción.

## Tabla de poses inicial (pose_library.gd)

Grados, adelante-positivo; conversión theta = -facing * deg_to_rad(valor). W = espacio mundo, P = relativo al padre. Son valores de partida para afinar.

| Articulación | espacio | f (Hz) | STAND | RUN (fase phi) | JUMP_RISE | FALL | PUNCH preparación / golpe |
|---|---|---|---|---|---|---|---|
| cadera (raíz) | W | 7 | 0 | 6 | 0 | 0 | 0 / 8 |
| pecho | W | 8 | 0 | 10 | -5 | 5 | -10 / 15 |
| cuello | P | 6 | 0 | 0 | 0 | 0 | 0 |
| muslo cercano | W | 5 | 8 | 38*sin(phi) | 25 | 20 | 10 |
| muslo lejano | W | 5 | -8 | 38*sin(phi+PI) | -10 | -20 | -15 |
| rodilla (x2) | P | 5 | -10 | -(15 + 50*max(0, cos(phi_pierna))) | -35 | -40 | -15 |
| hombro cercano | P | 5 | 15 | -30*sin(phi) | 150 | 70 | -30 / 85 |
| hombro lejano | P | 5 | -10 | 30*sin(phi) | 150 | 70 | 20 |
| codo (x2) | P | 5 | 25 | 60 | 20 | 40 | 110 / 5 |

RUN: phi avanza a 2*PI*clampf(abs(v_x)/70.0, 0.8, 3.2) por segundo (zancada de 70 px). PUNCH: preparación 0.07 s, golpe 0.10 s (hitbox activo), recuperación 0.15 s. HITSTUN: sin pose, muscle_strength 0.1. Levantarse = STAND con muscle_strength en rampa de 0.25 s.

## Knockback y constantes derivadas (sustituye las viñetas de knockback de 5.5)

```gdscript
# knockback.gd (función pura): p = % de la víctima DESPUÉS de sumar el daño
# KB = ((p/10 + p*d/20) * 200/(w+100) * 1.4 + 18) * kbg/100 + bkb
# LAUNCH_K = 7.2 * sqrt(gravity / 980.0); V_MAX = 2600.0
# v1: lanzamiento balístico, sin desaceleración extra durante el hitstun

# aplicación, en el dueño de la víctima, un solo tick
var v_launch: Vector2 = dir * minf(kb * LAUNCH_K, V_MAX)
var v_com: Vector2 = momentum_sum / total_mass
for b: RigidBody2D in bodies:
    b.apply_central_impulse(b.mass * (v_launch + 0.2 * v_com - b.linear_velocity))
    b.apply_torque_impulse(b.inertia * (spin_for(b) - b.angular_velocity))   # torso +-6 rad/s, resto 0
nearest_body(hit_point).apply_central_impulse(nearest.mass * 0.15 * v_launch)
```
Tras esto los 11 cuerpos llevan la misma velocidad y los joints no reciben tensión.

| Magnitud | g = 980 | g = 1400 |
|---|---|---|
| LAUNCH_K (px/s por KB) | 7.2 | 8.6 |
| jump_v0 para ápice de 120 px | 485 px/s | 580 px/s |
| jump_v0 para ápice de 200 px (recomendado) | 626 px/s, 1.28 s de vuelo | 748 px/s, 1.07 s |
| KB para salir de una plataforma de 1200 px desde el centro (40 grados) | 107 | 107 |
| KB para KO lateral directo (blast x=+-1260, abajo +680) | 121 | 121 |
| Golpe de referencia (10 %, bkb 30, kbg 100, w 100): KB = 0.84*p + 48 | sale del escenario con p >= 71 %, KO directo con p >= 87 % | igual |
| El mismo golpe con p=10 | 406 px/s, alcance 166 px, ápice 35 px | misma trayectoria |
| El mismo golpe con p=120 | 1071 px/s, cruza x=1260 en ~1.5 s | misma trayectoria, ~1.3 s |
| Avance por tick a V_MAX | 21.7 px | 21.7 px |

**Implementado en 4a** (`src/combat/knockback.gd`, funciones puras; `tests/unit/test_knockback.gd`):
`Knockback.compute(p, d, w, kbg, bkb)`, `get_launch_speed(kb, tope, g)`, `get_launch_direction(angulo, facing)`,
`get_launch_velocity(...)`, `get_hitstun_seconds(kb)`, `is_flinch(kb)` y `resolve(kb, angulo, facing, tope, g)`, que
devuelve velocidad, aturdimiento y si es flinch. El angulo del ataque va en grados sobre la horizontal (90 = hacia
arriba, negativo = hacia abajo) y `facing` es hacia donde mira el ATACANTE (+1 derecha, -1 izquierda).
Flinch (KB < 30): no lanza; velocidad cero y aturdimiento minimo (0.1 s).
Constantes en el codigo (`Knockback`): `LAUNCH_FACTOR` (px/s por KB; **3.6 desde 4e**, el plan partia de 7.2),
0.4/60 s de aturdimiento por KB, limites 0.1 s y `HITSTUN_MAX` (**1.2 s desde 4e**, el plan decia 0.9), flinch por
debajo de 30, peso normal 100. Lo demas que se afina con datos: el tope de lanzamiento (`max_launch_speed` en
`data/stickman_config.tres`) y los numeros de cada ataque (`data/attacks/*.tres`, 4b).

**Ojo:** el bloque de codigo y la tabla "Magnitud" de arriba estan calculados con los valores del plan (7.2 y
0.9 s) y se conservan como referencia de partida. Lo que vale hoy es la seccion siguiente.

## Knockback sobre el ragdoll, afinado (4e)

Objetivo del plan (5.4): en `level_test` (plataforma de 1200 px, zona de muerte x = +-1260, arriba -1000, abajo
+680), el golpe fuerte mata entre el 90 % y el 160 % a una victima en el centro de la plataforma.

**Que es "matar" (KO), definido:** la victima no toca el mando y el golpe, el solo, se lleva su centro (la
cadera) fuera de la zona de muerte. Lo contrario es que acabe otra vez de pie en el nivel; todo caso termina en
una de las dos cosas. El KO es *directo* si ninguna parte del cuerpo volvio a tocar el nivel antes de salir, e
*indirecto* si toco algo y salio despues (aterriza en la plataforma y sale resbalando o rebotando, o roza una
plataforma alta). Las dos cuentan. **"Empieza a matar"** = el % mas bajo desde el que todos los casos probados
matan. Una victima de verdad puede saltar cuando se le pasa el aturdimiento, asi que en partida el % real de
muerte estara entre el "empieza a matar" y el primer KO directo.

Valores cambiados (todo lo demas, igual que en el plan):

| Valor | Antes | Ahora | Donde | Por que |
|---|---|---|---|---|
| `Knockback.LAUNCH_FACTOR` (px/s por KB) | 7.2 | **3.6** | `src/combat/knockback.gd` | con 7.2 el golpe fuerte mataba desde el 60 % (medido; sobre el papel, 56 %) |
| `Knockback.HITSTUN_MAX` (s) | 0.9 | **1.2** | `src/combat/knockback.gd` | con 0.9 el control volvia en pleno vuelo o justo al aterrizar, y el resultado dependia de eso (ver abajo) |
| `flinch_recoil_speed` (px/s) | no existia | **45** | `data/stickman_config.tres` | el empujon de un flinch (ver "Flinch") |
| `bkb`, `kbg`, dano y angulo de jab y golpe fuerte | - | sin cambios | `data/attacks/*.tres` | no hizo falta |
| formula, gravedad, tick, nivel, tope de 2600 px/s, `hitstun_strength`, `hitstun_recover_ticks` | - | sin cambios | | |

Con 3.6 el tope de 2600 px/s se alcanzaria con KB 722: ningun golpe sin arma llega (el golpe fuerte al 200 % son
978 px/s). El aturdimiento sin recortar (KB/150 s) dura 1.41 veces el vuelo del lanzamiento a 40 grados
(v/762 s), asi que la victima aterriza todavia aturdida mientras no se llegue al tope de 1.2 s (KB 180: el golpe
fuerte desde el 113 %); a partir de ahi el vuelo sigue siendo mas corto que 1.2 s hasta el 183 %, y esos golpes
ya matan.

### Tabla medida: golpe fuerte (13 %, bkb 30, kbg 100, 40 grados)

Escenario `knockback_sweep`, 3 semillas (las pares, con el atacante a la derecha; dan lo mismo, en espejo).
Victima de pie en el centro, cara a cara con el atacante, sin tocar el mando. "Recorre" = distancia horizontal
hasta que vuelve a tocar la plataforma (o, si no la toca, hasta salir de la zona). "Acaba a" = lo mas lejos que
llega del punto del golpe antes de pararse o salir (lo que anade el deslizamiento y el rebote).

| % antes | KB | Lanzamiento (px/s) | Recorre (px) | Sube (px) | Acaba a (px) | Resultado (3 semillas) | Aturdimiento (ticks) |
|---|---|---|---|---|---|---|---|
| 0 | 61.7 | 222 | 43 | 9 | 68 | se levanta | 49 |
| 20 | 82.7 | 298 | 82 | 17 | 253-267 | se levanta | 66 |
| 40 | 103.7 | 373 | 132 | 28 | 246-291 | se levanta | 83 |
| 60 | 124.7 | 449 | 193-194 | 40 | 295-453 | se levanta | 100 |
| 80 | 145.7 | 524 | 263-265 | 55 | 407-552 | se levanta | 117 |
| 90 | 156.2 | 562 | 302-305 | 63 | 454-494 | se levanta | 125 |
| 100 | 166.6 | 600 | 344-347 | 72 | 508-543 | se levanta | 133 |
| 110 | 177.2 | 638 | 387-390 | 82 | 579-702 | **KO indirecto en 2 semillas, se levanta en 1** | 142 |
| 120 | 187.6 | 676 | 434-435 | 92 | sale | KO indirecto | 144 |
| 130 | 198.1 | 713 | 484-485 | 102 | sale | KO indirecto | 144 |
| 140 | 208.6 | 751 | 537 | 114 | sale | KO indirecto | 144 |
| 150 | 219.1 | 789 | 591 | 125 | sale | KO indirecto (toca el borde) | 144 |
| 160 | 229.6 | 827 | sale (1112) | 138 | sale | **KO directo** | 144 |
| 170 | 240.1 | 864 | sale (1181) | 150 | sale | KO directo | 144 |
| 180 | 250.6 | 902 | sale (1253-1258) | 164 | sale | KO (roza una plataforma alta al pasar) | 144 |
| 200 | 271.6 | 978 | sale (1257-1262) | 192 | sale | KO directo | 144 |

- **Empieza a matar: 110 %, 120 % y 110 %** en las tres semillas (lo afinado es 120 +- 10; objetivo 90-160).
  No mata nunca al 100 % o menos; mata siempre desde el 120 %; primer KO directo, al 160 %.
- "Recorre" crece con el % en todo el barrido (es el vuelo, balistico: un 5-13 % menos que el alcance de un
  tiro a 40 grados).
- Lo que pasa DESPUES de aterrizar es lo que varia: la victima cae todavia aturdida, resbala y rebota entre
  100 y 290 px mas (el ragdoll vuela derecho y aterriza con las piernas estiradas). Al 110 % eso la deja a
  579 px (se queda) o la saca por el borde (a 600 px del centro).
- Barrido fino (de 5 en 5, sonda de 3 semillas, misma configuracion): 105 %, se levanta en las 3 (acaba a
  525-575 px); 110 %, KO en 2 de 3; 115 %, KO en 2 de 3 (la que se queda acaba a 604 px, en el borde); 120 % y
  mas, KO siempre.
- Sanidad fisica en los 81 golpes de las 3 semillas: pico de separacion de articulaciones 1.55 px (limite 6),
  ningun estado no finito, ningun cuerpo dentro de la plataforma, cuerpo mas rapido 1567 px/s (ver "El salto al
  levantarse"). El barrido no llega al tope de 2600 px/s.

Con los valores del plan (7.2 y 0.9 s), la misma prueba daba: 444 px/s al 0 %, 746 px/s al 40 % (recorre 524 px
y se queda) y **KO desde el 60 %** (898 px/s); del 80 % en adelante salia directa por el lateral.

### Tabla medida: jab (5 %, bkb 20, kbg 40, 30 grados)

| % antes | KB | Lanzamiento (px/s) | Se mueve en 60 ticks (px) | Pecho, inclinacion maxima (rad) | Resultado | Aturdimiento (ticks) |
|---|---|---|---|---|---|---|
| 0 | 28.2 | flinch | 8.2-8.5 | 0.115-0.116 | se queda de pie | 12 |
| 5 | 29.2 | flinch | 8.3 | 0.115 | se queda de pie | 12 |
| 10 | 30.1 | 108 | 19.1 | 0.140 | se levanta | 24 |
| 50 | 38.0 | 137 | 32.7-32.9 | 0.148 | se levanta | 30 |
| 100 | 47.8 | 172 | 61.5-61.6 | 0.077 | se levanta | 38 |
| 150 | 57.6 | 207 | 86.7 | 0.070 | se levanta | 46 |
| 195 | 66.4 | 239 | 80.1 | 0.297 | se levanta | 53 |

El jab no mata nunca desde el centro (al 195 % acaba a 94 px). Justo por encima de KB 30 lanza a poco mas de
100 px/s y desplaza 19 px: mas del doble que un flinch (8 px), pero menos que el tope que se le pone al flinch
(20 px). Lo que distingue un lanzamiento de un flinch en la prueba es que la victima sale con la velocidad del
golpe (entre el 98.6 % y el 101.3 %, medida al tick siguiente) y que se mueve mas que un flinch; "mas de 20 px" solo se exige desde
KB 35.

### Flinch (KB < 30)

`Stickman.apply_flinch(direccion, segundos)`: no toca la velocidad del conjunto ni hace girar el torso. El
pecho y la cabeza reciben `flinch_recoil_speed` (45 px/s) hacia donde miraba el atacante y la cadera el
contrario, repartido por masa, asi que el centro de masas no se mueve: el personaje se dobla un momento y
sigue. Aturdimiento: el minimo (12 ticks); no acorta uno mas largo que ya estuviera en curso. Medido de pie:
la cadera se mueve 8.2-8.5 px (maximo 20), el pecho se inclina 0.115 rad (maximo 0.15, el de `stand`), no
pierde el suelo y a los 60 ticks la cadera esta a 0.0-0.1 px de su altura (maximo 5). Antes de 4e un flinch
pasaba por `apply_knockback` con velocidad cero: le daba al torso el giro de un lanzamiento (6 rad/s) y dejaba
al personaje con el 20 % de la velocidad que llevara (un jugador corriendo se paraba en seco).
Con 70 px/s el pecho llegaba a 0.153 rad (fuera de limite); con 30, a 0.041 (apenas se ve).
A una victima que se mueve no la para: resbalando a 204 px/s hacia el atacante, un tick despues del flinch
sigue a 201 px/s (por el camino del lanzamiento se quedaba en 40).

### Aturdimiento y control

Mientras dura el aturdimiento la entrada no hace nada: con la victima machacando correr, saltar y atacar en
ticks alternos (golpe fuerte al 60 %, jab al 0 % y jab al 100 %), 0 ticks con velocidad pedida, giro, salto o
ataque; el control vuelve 1 tick despues de acabar (101 de 100, 13 de 12 y 39 de 38). El aturdimiento dura
exactamente los ticks que dice el golpe en los 81 casos. Sin entrada, la victima vuelve a estar de pie entre
10 y 115 ticks despues de aterrizar (maximo 360).

### El salto al levantarse (comportamiento de antes, no tocado)

Cuando el aturdimiento se acaba con la victima todavia resbalando, a veces "salta": la fuerza que la pone de
pie la levanta de golpe y sale despedida. Se ve en la columna "Acaba a": al 20 % recorre 82 px y acaba a
253-267; al 60 %, en una semilla, un cuerpo llego a 1567 px/s. Es la recuperacion de la Fase 1 (1i), no el
lanzamiento. Probado: subir `hitstun_recover_ticks` de 30 a 60 no lo quita (al 80 % sigue acabando a 493-498
px). Es tambien lo que hace que el "empieza a matar" baile entre 110 y 120 %.

### Lo que se probo y no se quedo

- `LAUNCH_FACTOR` 3.9 con el aturdimiento del plan (0.9 s): al 100-105 % el aturdimiento se acababa
  justo al tocar el suelo, la victima se ponia de pie resbalando a 400 px/s y salia del nivel; al 110-125 % el
  control volvia en el aire, aterrizaba de pie, frenaba en 30 px y sobrevivia; desde el 130 %, KO. Es decir:
  moria al 100 % y vivia al 120 %. Por eso se subio el tope del aturdimiento.
- `HITSTUN_MAX` 1.2 con `LAUNCH_FACTOR` 3.9: empezaba a matar al 95-110 %, pegado al borde bajo del objetivo.
- La victima de espaldas al atacante (golpe por detras) vuela y cae distinto: con 3.9 y 0.9 s empezaba a
  matar al 130 %. Las tablas son cara a cara, que es lo normal en una pelea.

## Ataques sin arma (4b)

Los numeros de cada ataque viven en `data/attacks/*.tres` (`AttackData`); `ContentDB` los encuentra por id.
Son los del plan 5.4. En 4e (ajuste de KO) no hizo falta tocarlos: se afino `Knockback.LAUNCH_FACTOR`.

| Campo (`AttackData`) | Jab (id 1) | Golpe fuerte (id 2) | Que es |
|---|---|---|---|
| `damage` | 5 | 13 | puntos de % que suma a la victima |
| `base_knockback` (bkb) | 20 | 30 | |
| `knockback_growth` (kbg) | 40 | 100 | |
| `angle_degrees` | 30 | 40 | sobre la horizontal, hacia donde mira el atacante |
| `reach` | 60 px | 70 px | hasta donde llega el hitbox desde el centro del atacante (su centro de masas) |
| `hitbox_radius` | 14 px | 16 px | medio grosor del hitbox (no estaba en el plan) |
| `charge_ticks` | 0 | 36 (0.30 s) | lo que hay que mantener el boton antes de soltar |
| `startup_ticks` | 8 (0.067 s) | 8 | arranque: el brazo sale, aun no golpea |
| `active_ticks` | 6 (0.05 s) | 8 (0.067 s) | ticks con el hitbox detectando |
| `strike_pose_ticks` | 12 (0.10 s) | 12 | la pose de golpe se mantiene hasta estos ticks despues del primer tick activo |
| `recovery_ticks` | 18 (0.15 s) | 18 | desde que se apaga el hitbox; no se puede atacar |
| `cooldown_ticks` | 36 (0.30 s) | 72 (0.60 s) | desde que se dispara hasta poder disparar otro |
| duracion total | 32 ticks (0.27 s) | 34 ticks (0.28 s) | preparacion + activo + recuperacion |

Tiempos: el plan 5.3 da para el punetazo 0.07 s de preparacion, 0.10 s "activo" y 0.15 s de recuperacion, y el
5.4 da 6 y 8 ticks activos. Se leen asi: los ticks activos de 5.4 son los del HITBOX; los 0.10 s de 5.3 son la
POSE de golpe contados desde el primer tick activo (el brazo sigue estirado cuando el hitbox ya se apago); la
recuperacion empieza al apagarse el hitbox. Todo son ticks de fisica (120 por segundo).

**Cambio de 4c respecto al plan:** la pose de golpe empieza cuando se dispara el ataque (primer tick de la
preparacion), no cuando se enciende el hitbox. La pose de preparacion (brazo recogido) es la de MANTENER el
boton mas de 12 ticks (`AttackController.CHARGE_POSE_DELAY_TICKS`, 0.1 s). Motivo, medido: con los musculos
del brazo a 5 Hz el hombro gira 2.5 grados por tick; con la preparacion durante el arranque, el golpe se
detectaba con el brazo aun recogido.

Poses (`PoseLibrary.PUNCH_PREP` y `PUNCH_STRIKE`, columna PUNCH de la tabla de arriba): los valores estan en el
codigo, no en datos. Cada ataque dice que columna usa (`pose`).

Que se puede afinar y donde: numeros del golpe y tiempos, en el `.tres` de cada ataque; angulos de las poses, en
`src/stickman/pose_library.gd`; lo rapido que se mueve el brazo AL GOLPEAR, en `attack_muscle_speed` de
`data/stickman_config.tres`; lo rapido que se mueve siempre, en `muscle_freqs_hz` (brazos a 5 Hz: afecta
tambien al braceo al correr).

### Hitbox, hurtbox y el brazo que golpea (4c)

- Hitbox (`src/combat/hitbox.gd`): capsula tumbada a la altura del pecho del atacante (21 px por encima del
  centro de la cadera), desde el centro de masas del atacante hasta `reach` px por delante, con medio grosor
  `hitbox_radius`. Capa `hitbox`, mascara `hurtbox`, `monitoring` solo en los ticks activos. El origen es el
  centro de masas y no la cadera porque la cadera retrocede 2-4 px al lanzar el brazo.
- Hurtbox (`src/combat/hurtbox.gd`): tres por jugador (cabeza: circulo r 10; pecho: capsula r 6, h 40; cadera:
  capsula r 6, h 26), las mismas formas que los cuerpos. Capa `hurtbox`, mascara 0.
- Alcance real medido contra un rival de pie (distancia entre caderas antes de atacar): jab, conecta hasta
  68 px (falla a 69); golpe fuerte, hasta 79 px (falla a 82); por la espalda, hasta 5 px. Es `reach` + 6 px
  (el radio del pecho del rival) + 2-3 px (lo que se adelanta el centro de masas al estirar el brazo).
- `attack_muscle_speed` (`data/stickman_config.tres`, hoy 3.0): factor sobre la frecuencia de los musculos del
  brazo y el antebrazo cercanos mientras dura la pose de golpe. Puno respecto a la cadera al acabar los ticks
  activos de un jab dado de pie: con 1.0, 24 px (13-15 en jabs seguidos); con 1.7, 32 px; con 3.0, 42-44 px
  (33-35 en jabs seguidos). Estirado del todo son 48 px. Rango admitido: 1 a 4.
- Lo que el punetazo mueve al que lo da: 0.7 px hacia delante por jab. Separacion de articulaciones: 0.33 px.
- Desde 4d los golpes usan el % de verdad de la victima (el apano de "siempre al 50 %" ya no existe). Con el
  lanzamiento afinado en 4e, un jab a una victima al 50 % lanza a 137 px/s (KB 38.0, aturdimiento 0.25 s) y la
  mueve 33 px en 60 ticks; al 100 %, 172 px/s y 53-62 px. (Con los valores del plan eran 273 px/s y 95 px al
  50 %.)

## Golpes apuntados (controles nuevos, 2026-10-08)

Solo cuando el jugador apunta (`PlayerInput.aim` distinto de cero); sin apuntado valen las secciones de 4b y 4c.

| Valor | Donde | Hoy | Que es |
|---|---|---|---|
| `ARM_DRIVE_DEGREES_PER_TICK` | `src/stickman/stickman.gd` | 18 | lo mas que gira por tick cada hueso del brazo que golpea (el tope de un cuerpo son 40 rad/s = 19 grados por tick) |
| `ARM_CHAMBERED_DEGREES` | `src/stickman/stickman.gd` | 4 | cuanto le puede faltar al hombro y al codo para dar el brazo por recogido |
| `PUNCH_CHAMBER_BEND` | `src/stickman/pose_library.gd` | 125 | codo del brazo recogido, en grados: el puno queda a 18 px del hombro y el golpe recorre 21 px |
| `STRIKE_BEND` | `src/stickman/attack_controller.gd` | 5 | codo del brazo estirado |
| `PUNCH_CHAMBER_CHEST` | `src/stickman/pose_library.gd` | -5 | inclinacion del pecho al recoger (al golpear, 15 hacia delante; las dos se anulan apuntando en vertical) |
| `AIM_SIDE_DEADZONE` | `src/stickman/stickman.gd` | 0.05 | por debajo de esta componente horizontal, apuntar no cambia el lado al que mira |
| `MOUSE_AIM_DEADZONE` | `src/input/input_router.gd` | 4 px | con el cursor mas cerca del centro del jugador, el apuntado no cambia |

- El hitbox es el de 4c girado hacia donde se apunta: misma longitud (`reach`), mismo grosor, mismo origen
  (centro de masas en horizontal, altura del pecho en vertical). Hacia abajo acaba 39 px por debajo de la
  cadera (a unos 17 px del suelo, con el stickman de pie); hacia arriba, 60 px por encima del pecho (26 px por
  encima de la coronilla).
- Tiempos del brazo, desde colgando: recogerse en horizontal o hacia abajo, 6-7 ticks; hacia arriba, 11
  (el antebrazo gira unos 200 grados). Estirarse, 7 ticks. Los tiempos del ATAQUE (arranque 8, activo 6 u 8,
  cooldown) no cambian: el brazo se adapta a ellos, no al reves.
- Puno respecto al punto desde el que se apunta, con el hitbox activo (jab, clic de 7-8 ticks): 41 px en
  horizontal (sin apuntar eran 42-44), 49-52 hacia arriba, 28-33 hacia abajo (el hombro esta 12 px por encima
  de ese punto).
- Si se cambia `ARM_DRIVE_DEGREES_PER_TICK`: por debajo de ~16 el brazo deja de llegar estirado a los ticks
  activos en los toques cortos; por encima de 19 lo recorta el tope de velocidad angular del cuerpo.

## Escudo (bloquear) - valores para revisar jugando

Numeros en `data/shield.tres` (`ShieldData`; los comprueba `ContentDB.validate()` al arrancar). Son los valores
de partida pedidos el 2026-10-07: **Erick no los ha probado**.

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `raise_ticks` | 2 (0.017 s) | ticks desde que se pulsa hasta que protege (ya se ve desde el primero) | mas alto = hay que anticiparse mas; con 0 protege en el acto |
| `max_hold_ticks` | 120 (1.0 s) | lo mas que aguanta levantado, contado desde que se pulso | |
| `cooldown_ticks` | 120 (1.0 s) | desde que se baja (soltado, agotado o quitado por un aturdimiento) hasta poder levantarlo | con 0 se puede encadenar: mantener, soltar, pulsar |
| `attacker_lockout_ticks` | 60 (0.5 s) | lo que el atacante de un golpe bloqueado pasa sin poder empezar otro ataque (plan 5.4) | el host usa lo mismo en ms (500) para descartar sus golpes |
| `cover_degrees` | 100 | angulo a cada lado de la direccion del escudo dentro del cual un atacante queda bloqueado (200 en total) | con 90 cubre justo medio plano; por encima de 120 casi no queda "espalda" |

Dibujo (`src/stickman/shield_view.gd`, constantes): radio 46 px desde el centro del torso (el brazo estirado
llega a 40); medio arco de 64 grados recien levantado y 30 al agotarse; grosor de 7 a 3.5 px; opacidad de 0.95 a
0.35; relleno translucido de 12 px hacia dentro. El arco que se DIBUJA (128 grados) es mas estrecho que el que
PROTEGE (200): si se quiere que lo que se ve sea lo que cubre, subir `HALF_ARC_FULL` hacia 100 (envuelve al
personaje) o bajar `cover_degrees` hacia 64.

Tiempos de referencia para compararlo con los ataques: el jab tarda 8 ticks en golpear desde que se suelta el
boton (arranque) y su cooldown son 36; el golpe fuerte necesita 36 ticks de carga. Un escudo levantado al ver
que el rival carga llega de sobra; contra un jab a bocajarro hay que tenerlo ya arriba (2 ticks de escudo
frente a 8 de arranque, pero en red el rival se ve con 100 ms de retraso = 12 ticks).

## Matriz del spike A/B (Fase 1d)

Cada test: headless, --fixed-fps 120, 5 repeticiones con empujón inicial aleatorio de hasta 50 px/s; deben pasar las 5. A = GodotPhysics2D con solver_iterations 16 (y 32 si falla T4). B = Rapier2D 0.36.0 con num_iterations 4 (y 8 si falla T4) y length_unit_2d 100. Mismo stickman_config.tres en ambos.

| Id | Prueba | Umbral | Obligatoria |
|---|---|---|---|
| T0 | Identidad del motor (sonda asimétrica) | engine_detected igual a --expect-engine | sí, invalida la corrida |
| T1 | De pie 10 s (1200 ticks tras 120 de asentamiento) | cadera a +-5 px de h_obj=52; pecho a <= 0.15 rad; velocidad RMS de cadera en los últimos 5 s <= 8 px/s | sí |
| T2 | Correr | 600 px en <= 1.7 s; frena a < 30 px/s en <= 0.3 s; pecho <= 0.6 rad | sí |
| T3 | Salto | ápice 200 +-20 px; vuelve a T1 en <= 1 s | sí |
| T4 | Lanzado a 1080 y a 2600 px/s contra pared de 48 px a 300 px y contra suelo a 45 grados | separación de anclas <= 6 px de pico y <= 1 px a los 0.5 s; 0 cuerpos al otro lado; sin NaN; ningún cuerpo > 3250 px/s; de pie <= 3 s tras tocar suelo | sí |
| T5 | Techo de velocidad | tras impulso de 2600 px/s, la cadera lee entre 2520 y 2600 px/s al tick siguiente | sí |
| T6 | Coste: 4 stickmen dinámicos + 12 cuerpos sueltos, 3600 ticks | media <= 1.5 ms por tick, p99 <= 4 ms (reloj de pared menos línea base) | no, desempate |
| T7 | Area2D: hitbox r=10 a 1200 px/s cruza hurtbox 20x50 sobre cuerpo dinámico y sobre cuerpo congelado; hurtbox con monitoring=false; raycast con collide_with_areas | area_entered exactamente 1 vez en 20 de 20; la hurtbox no emite; el raycast devuelve la hurtbox | sí |
| T8 | Pausa: get_tree().paused = true durante 1 s y reanudar | posiciones iguales +-0.01 px al reanudar; joints <= 1 px | sí |
| T9 | Respawn x50 (queue_free + instanciar cada 0.5 s) | 0 errores en log; número de nodos y ms por tick sin crecer; velocidad máxima en los 10 primeros ticks <= 300 px/s | sí |
| T10 | Títere: 11 cuerpos congelados (STATIC) movidos cada tick durante 60 s según una grabación | 0 errores; ningún cuerpo se queda quieto; la hurtbox hija sigue detectando | sí |
| T11 | Cohete r=6 con CCD_MODE_CAST_SHAPE a 1200 px/s contra pared de 48 px | 0 de 50 la atraviesan | no (alternativa: raycast) |
| T12 | Plataforma atravesable por mask: subir saltando y bajar con abajo+salto | 0 extremidades atascadas al cabo de 1 s, en 20 de 20 | sí |

Medidor de separación: en _ready, por joint, guardar la_j = body_a.to_local(joint.global_position) y lb_j = body_b.to_local(joint.global_position); cada tick, sep_j = (body_a.to_global(la_j) - body_b.to_global(lb_j)).length().

Decisión: A pasa todas las obligatorias -> Godot Physics, aunque B también pase. A falla alguna tras 2 sesiones de tuning y B las pasa todas -> Rapier. Ambos fallan T1-T4 -> control por velocidad angular (GAIN 25, W_MAX 20 rad/s, BLEND 0.5) y se repite solo en A. Resultado en docs/spike_fisicas.md.



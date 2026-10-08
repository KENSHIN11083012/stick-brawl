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

## Reglas de partida (4f)

Todo en `src/core/match_rules.gd`; las vidas y el tiempo de una partida, en `MatchReferee` (host).

| Constante | Valor | Que es |
|---|---|---|
| `DEFAULT_STOCKS` | 3 | vidas por jugador (`--stocks=N`, tope 99) |
| `DEFAULT_TIME_LIMIT_S` | 300 | limite de tiempo de la ronda (`--time-limit=S`; 0 = sin limite) |
| `RESPAWN_DELAY_MS` | 1500 | del KO a la reaparicion |
| `INVINCIBLE_MS` | 2000 | invencibilidad al reaparecer |
| `OUTSIDE_FALLBACK_MS` | 1000 | el host da por KO a quien ve fuera de la zona este tiempo sin aviso |
| `SILENCE_FALLBACK_MS` | 3000 | y a quien no le envia datos en este tiempo |
| `KO_CREDIT_WINDOW_MS` | 5000 | un KO se acredita al ultimo que le pego en este tiempo |
| `END_PAUSE_MS` | 700 | de que se decide la ronda a que se cierra |

Parpadeo de invencibilidad (`src/fx/invincible_blink.gd`): alterna cada 90 ms entre opaco y 0.25 de alfa.

### HUD y corona (4g)

Todo en `src/ui/hud.gd` salvo la corona (`src/fx/crown.gd`).

| Constante | Valor | Que es |
|---|---|---|
| `PANEL_SIZE`, `PANEL_GAP`, `BOTTOM_MARGIN` | 212 x 70, 16, 14 | panel de cada jugador, hueco entre paneles y margen de abajo (lienzo de 1920 de ancho). Antes de que Erick pidiera encogerlo: 360 x 150, 28, 26 |
| `PERCENT_SIZE`, `NAME_SIZE` | 44, 17 (minimo 11) | letra del % y del nombre (antes 84 y 30) |
| `ICON_RADIUS`, `ICON_STEP` | 4.5, 13 | puntos de vida (antes 9 y 26) |
| `TIMER_SIZE` | 48 | letra del reloj (antes 64) |
| `PERCENT_STOPS` / `PERCENT_COLORS` | 0 / 50 / 100 / 150 | blanco, amarillo, naranja, rojo oscuro (entre medias, mezcla lineal) |
| `POP_SCALE`, `POP_SECONDS` | 1.28, 0.2 | salto de las cifras al cambiar el % |
| `MAX_STOCK_ICONS` | 5 | con mas vidas se escribe el numero |
| `TIMER_WARNING_MS`, `TIMER_BLINK_HALF_MS` | 10000, 250 | el reloj avisa en los ultimos 10 s |
| `ELIMINATED_ALPHA` | 0.6 | panel de un eliminado |
| `Crown.WORLD_SIZE`, `HEAD_GAP` | 24 x 15, 2 | corona sobre el stickman y hueco con la cabeza |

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

## Cuerpos de gelatina (pase de sensacion, 2026-10-08)

> Seccion nueva. Donde contradiga a las de arriba (sobre todo a "Knockback sobre el ragdoll, afinado (4e)"), manda
> esta: los valores y las tablas de 4e son los de antes de ablandar los cuerpos y se conservan como referencia.
> Lo que pidio Erick esta en `docs/ESTILO.md` ("Cuerpos de gelatina"). Se mide con el escenario `jelly`.

### Que cambia, en una frase cada cosa

- **Brazos y cabeza poco amortiguados** (zeta 1 -> 0.3): siguen el movimiento del cuerpo con retraso y oscilan un
  par de veces antes de parar. Torso y piernas siguen con zeta 1.
- **Blandura**: un valor de 0 a 1 que sube al recibir un golpe (y, mas flojo, al aterrizar o al acabar un golpe
  propio) y vuelve a 0 en rampa (12 ticks en su maximo y 60 de bajada). Con blandura, el pecho cede (rigidez x0.6) y
  casi no se amortigua, la cabeza y los brazos se amortiguan menos y los brazos se tensan (x3) para oscilar mas
  deprisa. La cadera y las piernas no cambian.
- **Flinch** (golpe que no lanza): ya no deja el cuerpo flojo 0.1 s. Empuja el pecho hacia atras (360 px/s) y los
  antebrazos hacia delante (150 px/s), la cadera compensa (el centro de masas no se mueve), la cabeza va detras
  con retraso, y el cuerpo queda blando: se dobla, se bambolea y vuelve. El freno horizontal se afloja mientras
  dura (x0.05) para que ceda unos px. Sigue aturdiendo 12 ticks (sin control).
- **Lanzamiento**: lo flojo que queda el golpeado depende de la velocidad del golpe. A 220 px/s o mas (cualquier
  golpe fuerte) pierde lo que lo mantiene derecho (musculos en espacio mundo y fuerza de sosten a 0, sin
  amortiguacion respecto al mundo): gira, se encoge hacia la pose `PoseLibrary.TUMBLE` (rodillas dobladas) y cae
  como un trapo. A 110 px/s o menos (un jab al 10 %) conserva un 6 % y se tambalea de pie. Entre medias, se
  interpola.
- **Levantarse**: al acabar el aturdimiento el freno horizontal vuelve entero pero con tope (1000 px/s2, que sube
  al normal), el error angular de cada musculo se satura a 0.15 rad (vuelve a su pose a unos 3 rad/s) y el resorte
  de sosten solo "ve" 14 px de lo que le falta a la cadera (sube a unos 150 px/s). La fuerza vuelve en 72 ticks si
  estaba flojo del todo y en 30 si solo se tambaleo.
- **Quien golpea**: al apagarse el hitbox, su pecho recibe 100 px/s hacia atras y el cuerpo blandura 0.9. Los dos
  brazos van "firmes" (los musculos de 4c, sin blandura) durante el ataque y 40 ticks mas.
- **Aterrizar**: blandura de hasta 0.6 segun la velocidad de caida (0 a 200 px/s, entera a 600).
- **Amortiguacion con la fuerza baja**: `lerp(base, zeta, fuerza)` en vez de `zeta * (base + (1 - base) * fuerza)`.
  Con zeta 1 es lo mismo; con zeta 0.3 el ragdoll flojo conserva toda la amortiguacion base (ver "Conflictos").

El PD implicito (ADR-004), el tick, el motor, las masas, la geometria y el tope de 2600 px/s no cambian. Nada
viaja por la red: los titeres reproducen las poses.

### Lo que no dice la formula: frecuencia nominal y frecuencia real

`muscle_freqs_hz` es la frecuencia NOMINAL. El PD implicito divide el torque por `1 + g`, con
`g = (Kd*dt + Kp*dt^2) / I_propia`, y `g` crece con el amortiguamiento: un musculo mas amortiguado es tambien
mas lento. Medido: los brazos a 5 Hz nominales oscilan a ~2.1 Hz tras un flinch (zeta 0.3 y blandura) y a ~2.5 Hz
con zeta 0.1 (sonda: empujon a una articulacion, de pie); a 8 Hz nominales y zeta 0.1, a ~3 Hz. Por eso los
brazos se quedan en 5 Hz nominales: bajar la zeta ya los hace mas vivos, y bajar tambien la frecuencia (4 Hz)
daba vaivenes demasiado lentos.

Otra cosa medida: lo que frena el bamboleo de la cabeza y los brazos no es su propio musculo, es el del pecho. El
pecho va en espacio mundo y su amortiguacion se come la reaccion de lo que cuelga de el: con la cabeza a zeta
0.02 seguia amortiguada (0.3-0.5 efectivo); con el pecho a zeta 0.05, bajaba a 0.15. Por eso la blandura baja la
amortiguacion del pecho (x0.04) y no solo la de brazos y cabeza.

### Valores (`data/stickman_config.tres` salvo el ultimo)

| Valor | Antes | Ahora | Que es |
|---|---|---|---|
| `muscle_zetas` cabeza y los 4 de los brazos | 1 | **0.3** | amortiguamiento relativo; pecho, cadera y piernas siguen en 1 |
| `muscle_freqs_hz` | 6, 8, 7, 5 x4, 8 x4 | sin cambios | |
| `muscle_base_damp_world` | (0.15, el de todos) | **0.0** | amortiguacion que le queda a pecho, cadera y muslos con la fuerza a 0 |
| `soft_strengths` (cabeza, pecho, cadera, brazos x4, piernas x4) | no existia | **1, 0.6, 1, 3 x4, 1 x4** | rigidez con blandura 1 |
| `soft_zeta_scales` | no existia | **0.3, 0.04, 1, 0.3 x4, 1 x4** | amortiguamiento con blandura 1 |
| `soft_brake_scale` | no existia | **0.05** | freno horizontal de quien esta quieto, con la blandura de un flinch |
| `soft_hold_ticks` / `soft_recover_ticks` | no existian | **12 / 60** | ticks en el maximo y ticks de bajada |
| `flinch_softness` | no existia | **1.0** | |
| `flinch_recoil_speed` | 45 (pecho y cabeza) | **360** (solo el pecho) | el cuerpo ya no esta flojo: hace falta mas para doblarlo lo mismo |
| `flinch_arm_fling_speed` | no existia | **150** | antebrazos, hacia el lado contrario |
| `attack_recoil_softness` / `attack_recoil_speed` | no existian | **0.9 / 100** | retroceso de quien golpea |
| `land_softness`, `land_soft_min_speed`, `land_soft_full_speed` | no existian | **0.6, 200, 600** | |
| `stand_max_rise_error` | sin tope | **14** px | lo que "ve" el resorte de sosten al levantarse |
| `hitstun_strength` | 0.02 | **0.15** | ahora solo las articulaciones (cuello, hombros, codos, rodillas) |
| `hitstun_upright_strength` | (0.02, el mismo) | **0.0** | lo que mantiene derecho, tras un lanzamiento fuerte |
| `hitstun_light_upright` | no existia | **0.06** | lo mismo, tras un lanzamiento flojo |
| `limp_min_speed` / `limp_full_speed` | no existian | **110 / 220** px/s | de "se tambalea" a "cae como un trapo" |
| `hitstun_recover_ticks` | 30 | **72** | recuperacion tras quedar flojo del todo |
| `hitstun_light_recover_ticks` | no existia | **30** | recuperacion tras tambalearse |
| `recover_max_error` | (1.0, `muscle_max_error`) | **0.15** rad | tope del error angular al recuperarse |
| `recover_brake_accel` | (2800, con la fuerza en rampa) | **1000** px/s2 | tope del freno al acabar el aturdimiento |
| `attack_muscle_freq_hz` / `attack_muscle_zeta` | (5 Hz y 1: los del brazo) | **5.0 / 1.0** | musculos del brazo al golpear: no cambian aunque el brazo sea blando |
| `attack_firm_ticks` | no existia | **40** | ticks tras un ataque con los brazos firmes |
| `Knockback.LAUNCH_FACTOR` (`src/combat/knockback.gd`) | 3.6 | **3.9** | ver "Tabla de KO" |

`PoseLibrary.TUMBLE` (grados, mismo orden que las demas poses): 15, 10, 0, 55, 70, -35, 55, 35, -80, -15, -55.

### Como se mide: escenario `jelly` (M1, 3 semillas)

Siete fases con un stickman nuevo en cada una. Los umbrales se fijaron antes de afinar. "Vaiven" = cambio de
sentido de un angulo relativo (antebrazo o cabeza respecto al pecho) tras recorrer al menos 0.05 rad en el
sentido anterior; es mas exigente que contar cambios de signo de la velocidad (con eso, la cabeza de antes ya
daba 3).

| Medida | Umbral | Antes | Ahora |
|---|---|---|---|
| Flinch: vaivenes del antebrazo en 0.6 s | >= 3 | 1 | 3 (el tercero, en el tick 55 de 72) |
| Flinch: vaivenes de la cabeza en 0.6 s | >= 3 | 2 | 4 |
| Flinch: recorrido del antebrazo / de la cabeza (rad) | >= 0.25 | 0.50-0.52 / 0.26-0.27 | 0.47-0.52 / 0.50-0.51 |
| Flinch: lo que se mueve la cadera (px) | <= 20 | 8.5 | 5.0 |
| Flinch: inclinacion maxima del pecho (rad) | (0.15 en `knockback_sweep`) | 0.106-0.109 | 0.115-0.116 |
| Flinch: de pie 1 s despues (altura, pecho) | <= 5 px, <= 0.15 rad | 0.8 px, 0.003 | 1.1 px, 0.002 |
| Correr: RMS del codo respecto a su media (rad) | >= 0.39 (el doble) | 0.195-0.196 | 0.439-0.440 |
| Parar en seco: vaivenes del antebrazo en 0.8 s | >= 3 | 2 | 3 (el tercero, en el tick 79 de 96) |
| Salto: lo que cede la cadera al aterrizar (px) | >= 8 | 12.2-12.3 | 13.9 |
| Salto: ticks en volver a su altura / ticks de rebote | <= 60 / 0 | 20 / 0 | 21 / 0 |
| Salto: pecho pasados 0.6 s (rad) | <= 0.15 | 0.022 | 0.026 |
| Vuelo: cambio medio de los 10 angulos de articulacion (rad), al 20 / 60 / 100 % | >= 0.25 | 0.063 / 0.078 / 0.088 | 0.47 / 0.56 / 0.62-0.63 |
| Vuelo: giro del pecho (rad), dato | - | 0.04 / 0.04 / 0.05 | 0.34 / 0.47 / 0.62 |
| Aterriza aturdido: vuelve a separarse del suelo (px) | <= 20 | 49-50 / 34-41 / 19 | 0.1-0.2 / 0.4 / 4.1-5.1 |
| Fin del aturdimiento: lo que acelera un cuerpo en 30 ticks (px/s) | <= 150 | 164-175 / 414-438 / 287-292 | 75-89 / 21-23 / 38-50 |
| Lo mismo hasta estar de pie (px/s) | <= 300 | 103-108 / 334-359 / 254-259 | 39 / 0 / 0 |
| Acaba a (px) de donde estaba al acabar el aturdimiento | <= 60 | 57-58 / 74-90 / 70 | 3.5-5.8 / 6.1-6.9 / 27-31 |
| Ticks en levantarse (desde que aterriza y se le pasa) | <= 360 | 87-89 / 46-57 / 38 | 75-76 / 76 / 83 |
| Quien golpea: vaivenes de la cabeza en 0.6 s | >= 3 | 2 | 3 (el tercero, en el tick 53 de 72) |
| Quien golpea: lo que se echa atras el pecho (rad) | >= 0.066 (el doble) | 0.033 | 0.082-0.084 |
| Separacion de articulaciones, pico en todo el escenario (px) | <= 6 | 0.30 | 0.45 |

El aterrizaje del salto ya cedia 12 px y volvia sin rebotar antes de tocar nada: ahi el umbral solo vigila que
no empeore. Lo que rebotaba era el golpeado, que caia con las piernas estiradas (fila "Aterriza aturdido").
Con 8 semillas (5 mas que las del gate) pasan las 8, con estos peores valores: 89 px/s en la fila de los 30
ticks, 39 px/s hasta estar de pie, 31 px de reposo y 83 ticks en levantarse.

La captura final de `jelly` con `-Visual` es una tira de 18 siluetas (el flinch, el vuelo al 60 % y como se
levanta, una cada 8 ticks): `.out\shots\jelly\before_strip_s1.png` y `after_strip_s1.png`.

### Tabla de KO re-medida: golpe fuerte (13 %, bkb 30, kbg 100, 40 grados)

Con los cuerpos blandos y `LAUNCH_FACTOR` en 3.6 el golpe fuerte empezaba a matar al 140, 140 y 130 % en las tres
semillas (fuera de 120 +- 10): el golpeado cae encogido, ya no rebota sobre las piernas estiradas y, al acabarse
el aturdimiento, se frena en vez de salir despedido; al 100 % acababa a 441-448 px en vez de a 508-543. Con
**3.9** (un 8 % mas de velocidad de lanzamiento) vuelve a 120 %. `knockback_sweep`, 3 semillas:

| % antes | KB | Lanzamiento (px/s) | Recorre (px) | Sube (px) | Acaba a (px) | Resultado (3 semillas) | Aturdimiento (ticks) | Se levanta en (ticks) |
|---|---|---|---|---|---|---|---|---|
| 0 | 61.7 | 240 | 60 | 11 | 81-82 | se levanta | 49 | 70 |
| 20 | 82.7 | 322 | 107 | 20 | 141 | se levanta | 66 | 73 |
| 40 | 103.7 | 404 | 164 | 32 | 235 | se levanta | 83 | 77-78 |
| 60 | 124.7 | 486 | 231-245 | 47-51 | 293-300 | se levanta | 100 | 81-107 |
| 80 | 145.7 | 568 | 330-331 | 70-71 | 394-395 | se levanta | 117 | 80 |
| 90 | 156.2 | 609 | 377 | 81-82 | 444-450 | se levanta | 125 | 81-104 |
| 100 | 166.6 | 650 | 422-426 | 92-93 | 500-503 | se levanta | 133 | 104-107 |
| 110 | 177.2 | 691 | 473-477 | 104-105 | 558-564 | se levanta | 142 | 106-108 |
| 120 | 187.6 | 732 | 527-531 | 117 | sale | **KO indirecto** | 144 | - |
| 130 | 198.1 | 773 | 571 | 121 | sale | KO indirecto | 144 | - |
| 140 | 208.6 | 814 | sale (1086-1087) | 134 | sale | **KO directo** | 144 | - |
| 150 | 219.1 | 855 | sale (1123-1126) | 148 | sale | KO (roza una plataforma alta) | 144 | - |
| 160 | 229.6 | 896 | sale (1238-1239) | 163 | sale | KO directo | 144 | - |
| 170 | 240.1 | 937 | sale (1255-1260) | 178 | sale | KO directo | 144 | - |
| 180 | 250.6 | 978 | sale (1253-1262) | 194 | sale | KO directo | 144 | - |
| 200 | 271.6 | 1059 | sale (1254-1260) | 228 | sale | KO directo | 144 | - |

- **Empieza a matar: 120 % en las tres semillas del gate.** Antes de ablandar: 110, 120 y 110. En ellas nunca
  mata al 110 % o menos; primer KO directo, al 140 % (antes al 160 %). En otras tres semillas que probe (4, 5 y
  6): 120, 110 y 120; en la 5 el golpeado al 110 % resbalo hasta salir (685 px). Sigue dentro de 120 +- 10.
- Lo de despues de aterrizar es mucho menos caprichoso: en las tres semillas del gate "acaba a" difiere 1-7 px
  (antes, hasta 160 px en la misma fila). Al 110 % se queda a 558-564 px (el borde esta a 600: 36-42 px de margen) y al 120 % sale por
  mas de 200 px. Con 3.85 (una version anterior del afinado) los margenes eran 43-46 px por dentro y solo 22 por
  fuera en una semilla.
- Sanidad fisica en los 81 golpes: pico de separacion de articulaciones 0.70 px (antes 1.55), ningun estado no
  finito, ningun cuerpo dentro de la plataforma. El cuerpo mas rapido de los que se quedan en el nivel, 759 px/s
  (antes 1567, por el salto al levantarse).
- Se levanta entre 70 y 108 ticks despues de aterrizar y acabar el aturdimiento (antes 10-115): tarda mas y
  tarda parecido siempre, porque ahora se levanta desde el suelo.

### Jab (5 %, bkb 20, kbg 40, 30 grados)

| % antes | KB | Lanzamiento (px/s) | Se mueve en 60 ticks (px) | Pecho, inclinacion maxima (rad) | Cadera a los 60 ticks (px de su altura) | Se levanta en (ticks) |
|---|---|---|---|---|---|---|
| 0 | 28.2 | flinch | 0.9-2.4 | 0.107-0.110 | 0.7-0.8 | 0 |
| 5 | 29.2 | flinch | 0.7-0.8 | 0.108 | 0.7 | 0 |
| 10 | 30.1 | 118 | 22.5 | 0.077 | 2.1 | 9 |
| 50 | 38.0 | 148 | 36.7 | 0.153-0.155 | 0.3 | 14 |
| 100 | 47.8 | 186 | 64.0-64.3 | 0.086-0.109 | 12.7-13.1 | 42-43 |
| 150 | 57.6 | 225 | 87.9-89.1 | 0.66-0.70 | 25.5-27.3 | 79-80 |
| 195 | 66.4 | 259 | 107.9-108.3 | 0.67-0.68 | 31.0-31.6 | 80-81 |

Un jab hasta el 50 % mueve lo mismo que antes (19 y 33 px) y el golpeado sigue de pie; **al 100 % se queda a
medio caer y desde el 150 % cae al suelo** (lanza a mas de 220 px/s). Antes no caia con ningun jab. En un flinch
la cadera se mueve 1-2 px (antes 8) y el pecho se inclina lo mismo (0.11 rad): ya no se hunde, se sacude.

### Conflictos con umbrales que ya existian (ninguno se ha tocado)

- **Pecho <= 0.15 rad en un flinch** (`knockback_sweep`, el mismo numero que `stand`): es lo que limita lo que
  se dobla el torso con un golpe flojo. Esta en 0.107-0.116 rad (23-29 % de margen). Con `flinch_recoil_speed`
  400 llegaba a 0.128. Para que el torso se doble de forma evidente (0.25 rad, unos 14 grados) habria que
  aceptar subir ese limite solo para el flinch.
- **`punch`: el que golpea no puede moverse mas de 1.5 px entre que se coloca al rival y pulsa** (8 ticks; el
  siguiente golpe llega 34-42 ticks despues del retroceso). Antes se movia 0.49 px (semilla 1). Con los brazos blandos
  tambien al atacar y blandura 0.8, 1.33-1.40 px; con blandura 0.9, falla. Por eso los dos brazos van firmes
  durante el ataque y 40 ticks mas y el retroceso se queda en blandura 0.9 y 100 px/s: 1.07-1.09 px (27 % de
  margen; con el titere, 1.79-1.91 de 2.5). El retroceso de quien golpea es por tanto pequeno: el pecho se
  echa atras 0.08 rad y la cabeza se bambolea; los brazos no.
- **`punch`: el puno debe adelantarse 27 px con el hitbox activo.** Con el brazo que golpea blando, lo que se
  estiraba dependia de por donde iba la oscilacion del golpe anterior: de 17 a 44 px. Con el brazo firme: 32.3-44
  (antes 32.7-44.3).
- **`run`: el muslo debe ir 0.33 rad hacia delante.** Los brazos blandos se lo quitan: de 0.409-0.414 baja a
  0.383-0.392 (16-19 % de margen). Con los brazos a 6 Hz y zeta 0.2 bajaba a 0.356 (8 %); por eso no son mas
  blandos.
- **`impulse_stress`: separacion de articulaciones <= 6 px.** Con la formula de amortiguacion de antes y los
  brazos a zeta 0.25-0.3, un choque a 2600 px/s contra la pared subia de 3.6 a 4.4-5.9 px (con la fuerza a 0.1
  los brazos quedaban casi sin freno). Con `lerp(base, zeta, fuerza)` vuelve a 3.56-3.65, igual que antes.
- **`knockback`: el caso de 2600 px/s contra el suelo sigue con poco margen** (5.26, 4.57 y 0.92 px en las tres
  semillas; antes 5.09, 0.98 y 3.64; limite 6). Es el margen escaso que ya estaba anotado en ADR-003, no ha
  mejorado ni empeorado.
- `jump`: vuelve a estar de pie 34 ticks despues de aterrizar (antes 31; maximo 120). Apice 200.6 px (antes 200.1).

### Lo que se probo y no se quedo

- Bajar tambien la frecuencia de los brazos (4 Hz): mas retraso al correr (RMS 0.43-0.61) pero vaivenes a
  ~2.2 Hz, que se leen como un balanceo lento, no como gelatina.
- Dejar el flinch flojo como antes (fuerza 0.02 durante 12 ticks): el cuerpo se hunde y vuelve despacio (1
  vaiven del brazo, 2 de la cabeza). Es lo que habia.
- Empujar tambien la cabeza en el flinch (como en 4e): va con el pecho y no se bambolea; sin empujarla, da el
  latigazo sola.
- Freno horizontal en rampa al acabar el aturdimiento (15-30 ticks): con 15 o 22, tres semillas de ocho daban
  un latigazo de 237-284 px/s en un brazo al 100 %; con 30, un cuerpo aceleraba hasta 142 px/s al 20 % (5 % de
  margen). El freno entero desde el primer tick pero con tope de 1000 px/s2 da lo mejor de los dos.
- Retroceso de quien golpea al soltar la pose (6 ticks despues): el pecho se echa atras mas (0.084-0.094 rad)
  pero el vaiven dura hasta el golpe siguiente y `punch` falla por la tolerancia de 1.5 px.
- `LAUNCH_FACTOR` 3.85: umbral de KO en 120 % tambien, pero con solo 22 px de margen por fuera en una semilla.

## Armas (copia `weapons`, 2026-10-08) - valores para revisar jugando

### Caida y reposo de las armas sueltas (6a1)

| Que | Valor | Donde |
|---|---|---|
| Primera arma de la ronda | 8 s | `WeaponSpawner.FIRST_DELAY_MS` |
| Entre intentos | 8-12 s al azar | `WeaponSpawner.MIN_INTERVAL_MS`, `MAX_INTERVAL_MS` |
| Armas sueltas a la vez | 3 | `WeaponAuthority.MAX_LOOSE` |
| Altura desde la que caen | 450 px sobre la pieza mas alta del nivel | `WeaponSpawner.DROP_HEIGHT` |
| Distancia minima a cualquier canto | 40 px | `WeaponSpawner.EDGE_MARGIN` |
| Caja de la pistola suelta | 28 x 18 px, masa 1 | `data/weapons/pistol.tres` |
| Rozamiento, rebote, freno de giro | 0.9, 0.05, 3.0 | `LooseWeapon.FRICTION`, `BOUNCE`, `ANGULAR_DAMP` |
| "Quieta" | menos de 5 px/s y 0.3 rad/s durante 24 ticks (0.2 s) | `LooseWeapon.REST_SPEED`, `REST_SPIN`, `REST_TICKS` |
| Estado por red | cada 8 ticks (15 Hz) + uno al chocar | `WeaponAuthority.STATE_INTERVAL_TICKS`, `LooseWeapon.KINK_SPEED` |

Medido en el nivel de prueba: una pistola tarda 117 ticks (0.98 s) en llegar a una plataforma alta y 137
(1.14 s) al suelo, llega a 925-1100 px/s, y queda congelada 28-38 ticks despues de tocar. Con giro inicial
(probado: hasta 4 rad/s) rebotaba de canto, recorria hasta 114 px de lado y tardaba hasta 425 ticks en parar:
por eso caen planas.

### Recoger y lanzar (6a2)

| Que | Valor | Donde |
|---|---|---|
| Radio de la zona de un arma / del sensor del jugador | 20 px / 40 px | `PickupArea.RADIUS`, `SENSOR_RADIUS` |
| Distancia maxima que acepta el host al recoger | 150 px | `WeaponAuthority.PICKUP_MAX_DISTANCE` |
| Reintento de la misma peticion | 300 ms | `WeaponAuthority.PICKUP_RETRY_MS` |
| Velocidad de lanzamiento | 900 px/s | `throw_speed` en `data/weapons/pistol.tres` |
| Giro al lanzar | 10 rad/s | `throw_spin` en `pistol.tres` (desde 6b, cada arma el suyo) |
| Dano y knockback del arma lanzada | 9 %, bkb 25, kbg 60, 35 grados | `throw_*` en `pistol.tres` |
| Tiempo maximo "lanzada" sin tocar nada | 1.5 s | `WeaponAuthority.THROWN_MAX_MS` |
| Rebote al dar a alguien | un cuarto de su velocidad hacia atras y 140 px/s hacia arriba | `LooseWeapon.BOUNCE_BACK`, `BOUNCE_UP_SPEED` |
| Freno desde el primer choque | 3 /s | `LooseWeapon.GROUND_DAMP` |
| Codo del brazo que sostiene la pistola | 8 grados | `hold_bend_degrees` en `pistol.tres` |

Con el sensor a la altura de la cadera (56 px sobre el suelo) y un arma posada (centro a 9 px), se recoge al
pasar a menos de unos 37 px en horizontal; saltando por encima, no. El arma lanzada en horizontal desde la
mano de un jugador de pie toca el suelo a unos 300 px; a 230 px da en el pecho o la cadera de un rival de pie.
Al 0 % la lanza con KB 40 (144 px/s): la victima se mueve unos 52 px. Sin el freno, una pistola lanzada a ras
de suelo resbalaba mas de 400 px (medido: se salio de la plataforma de 1200 px lanzada desde su centro).

### Pistola (6a3)

| Que | Valor | Donde |
|---|---|---|
| Balas | 15 | `ammo` en `data/weapons/pistol.tres` |
| Dano y knockback | 6 %, bkb 15, kbg 30, 20 grados | `damage`, `base_knockback`, `knockback_growth`, `angle_degrees` |
| Cadencia | 30 ticks (0.25 s), semiautomatica | `fire_cooldown_ticks`, `auto_fire` |
| Alcance | 2600 px | `max_range` |
| Retroceso del brazo | 14 grados; baja 1.5 grados por tick | `recoil_degrees`, `Stickman.ARM_KICK_RECOVER_DEGREES_PER_TICK` |
| Boca del canon respecto a la empunadura | (22, -7.5) px | `muzzle_offset` |
| Tolerancias del host | origen 150 px, victima 160 px, pared 24 px, cadencia 100 ms | `WeaponAuthority.FIRE_ORIGIN_TOLERANCE`, `SHOT_VICTIM_TOLERANCE`, `SHOT_WALL_TOLERANCE`, `FIRE_RATE_TOLERANCE_MS` |
| Trazo y fogonazo | 80 ms y 2 px; 50 ms y 13 px | `ShotFx.TRACER_SECONDS`, `TRACER_WIDTH`, `FLASH_SECONDS`, `FLASH_LENGTH` |
| Sonidos | disparo 70 ms a pico 0.5; clic 30 ms a pico 0.3 | `SfxLibrary._pistol_shot`, `_pistol_click` |

KB de un disparo = 20.4 + 0.168 x % (ya con el dano sumado): por debajo del 57 % es un flinch (KB < 30); al
100 % lanza a 134 px/s y al 200 % a 194 px/s. Quince balas son 90 %: la pistola desgasta, no remata.
Un arma lanzada (9 %, bkb 25, kbg 60) lanza siempre: KB 40 al 9 %, 144 px/s.

### Espada y lanza (6b)

| Que | Espada | Lanza | Donde |
|---|---|---|---|
| Dano del golpe | 12 % | 8 % | `damage` en `data/attacks/sword_slash.tres` / `spear_thrust.tres` |
| Knockback del golpe | bkb 30, kbg 90, 35 grados | bkb 20, kbg 140, 25 grados | `base_knockback`, `knockback_growth`, `angle_degrees` |
| Alcance y medio grosor del hitbox | 90 px, 16 px | 140 px, 12 px | `reach`, `hitbox_radius` |
| Preparacion / activo / recuperacion | 10 / 6 / 20 ticks | 12 / 6 / 24 ticks | `startup_ticks`, `active_ticks`, `recovery_ticks` |
| Uno cada | 48 ticks (0.4 s) | 60 ticks (0.5 s) | `cooldown_ticks` |
| Lanzada | 14 %, bkb 30, kbg 70, 35 grados | 9 %, bkb 25, kbg 60, 35 grados | `throw_*` en `data/weapons/sword.tres` / `spear.tres` |
| Giro al lanzarla | 14 rad/s | 0 (vuela recta) | `throw_spin` (pistola: 10) |
| Caja cuando esta suelta | 60 x 14 px | 130 x 10 px | `body_size` |
| Margen a los bordes al caer | 40 px | 75 px (media arma + 10) | `WeaponSpawner.get_drop_margin`, `LONG_WEAPON_CLEARANCE` |

KB del espadazo = 46.2 + 0.882 x % (ya con el dano sumado): 57 al 12 % (204 px/s), 134 al 100 % (484 px/s).
KB del lanzazo = 45.2 + 0.98 x %: 53 al 8 % (191 px/s), 143 al 100 % (516 px/s). El jab, para comparar:
27.2 + 0.196 x % (no lanza hasta el 15 %). Contra un rival de pie la espada conecta hasta unos 98 px y la lanza
hasta unos 148 (el alcance mas el radio del cuerpo del rival); medido: a 125 px la lanza da y la espada no.

### Municion en el HUD y trazo (sobre main)

| Que | Valor | Donde |
|---|---|---|
| Numero de municion junto al panel | 20 px de letra, gris al 70 %; rojo con 0 | `AmmoHud.FONT_SIZE`, `COLOR`, `COLOR_EMPTY` |
| Donde va | acaba a 8 px del borde derecho del panel y 6 px por encima | `AmmoHud.RIGHT_INSET`, `RISE` |
| Bala delante del numero | 4 x 12 px | `AmmoHud.BULLET_SIZE` |
| Color del trazo / del fogonazo | (1.35, 1.3, 1.1) / (1.6, 1.5, 1.2) | `ShotFx.COLOR_TRACER`, `COLOR_FLASH` |
| Seguir la caida entre dos posiciones recibidas | si la siguiente esta a menos de 16 px de esa caida | `LooseWeapon.Track.FALL_MAX_OFF` |

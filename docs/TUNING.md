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

## Habilidades por color (Fase 7) - valores para revisar jugando

Cada habilidad es un archivo en `data/abilities/` (su script esta en `src/abilities/`) y, si golpea, su ataque
es otro archivo al lado (`*_attack.tres`, un `AttackData` normal dado de alta en `ContentDB`). Los comprueban
`AbilityDB.validate()` y `ContentDB.validate()` al arrancar. **Erick no ha probado ninguna.**

Comun a todas (`src/abilities/ability_ledger.gd`, constantes): el host da por buena la hora que dice el dueno
si esta entre 400 ms antes y 100 ms despues de la suya (`MAX_AGE_MS`, `MAX_FUTURE_MS`) y perdona 50 ms al
cooldown (`TOLERANCE_MS`). Usar la habilidad corta el ataque en curso y baja el escudo (con su cooldown) en el
tick de la pulsacion. Reaparecer deja la habilidad lista.

### Embestida (rojo) - `data/abilities/dash.tres` y `dash_attack.tres`

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `cooldown_ticks` | 600 (5.0 s) | de un uso al siguiente (plan 5.7) | |
| `duration_ticks` | 24 (0.2 s) | lo que dura el arranque; mientras dura no se ataca ni se bloquea | distancia = velocidad x duracion |
| `ground_speed` | 1250 px/s | velocidad si empieza en el suelo: 250 px en 0.2 s (medido: 247.6-250.4) | tope 2600 (el de un lanzamiento) |
| `air_speed` | 875 px/s | velocidad si empieza en el aire: 175 px (medido: 173-174) | |
| `exit_speed` | 320 px/s | con la que se queda al acabar; frena sola en ~0.1 s | con la de carrera (420) enlaza con correr |
| `lean_degrees` | 24 | inclinacion del pecho en la pose de embestida | solo aspecto |
| `hit_window_ticks` | 60 (0.5 s) | (host) desde la hora del uso, lo que valen sus golpes | debe cubrir duracion + latencia |
| ataque: `damage` | 10 % | plan 5.7 | |
| ataque: `base_knockback` / `knockback_growth` / `angle_degrees` | 30 / 60 / 35 | KB 45.8 al 0 % (165 px/s: un saltito), 96 al 100 % (346 px/s). Entre el jab y el golpe fuerte en todo el rango, y nunca es flinch | |
| ataque: `reach` / `hitbox_radius` | 70 / 28 px | capsula desde el centro del que embiste, a la altura del pecho, hacia delante: cubre de 49 a 105 px sobre el suelo | no da a un rival tumbado ni a uno un piso mas arriba |
| ataque: tiempos y `cooldown_ticks` | 12 | no mandan (dura lo que diga `duration_ticks`); el cooldown corto es para que el host no pare el punetazo que venga justo despues | no subir de 12 |

Como se mueve: en cada tick los 11 cuerpos reciben el mismo cambio de velocidad horizontal, el justo para que el
conjunto vaya a la velocidad de la embestida (las articulaciones no se estiran: pico medido 1.24 px). La
vertical no se empuja, y no se deja ganar altura: si el conjunto sube mas de lo que subia al empezar (menos
lo que frena la gravedad), se le quita lo que sobra. Sin eso, embestir hacia el lado contrario al que se mira
clavaba un pie y levantaba al stickman 82-128 px (efecto pertiga; medido antes del arreglo). Con ello: la
cadera sube 0.0-2.1 px en el suelo; en el aire queda 8-10 px POR DEBAJO de donde habria llegado sin embestir.
De pie otra vez 37 ticks despues de pulsar (13 tras acabar).

Efectos (`src/abilities/ability_fx.gd`, `ability_sfx.gd`, `ability_cooldown_view.gd`): estela de 2 rayas del
color del jugador cada 3 ticks mientras dura (`FxParticles.KIND_TRAIL`: 9 rafagas, 18 particulas por
embestida); sonido `ability_dash` (ruido filtrado de 170 ms con un grave, pico 0.45); indicador de cooldown:
un aro de 7 px de radio sobre la cabeza de cada jugador de este PC que se cierra mientras se recupera y
desaparece con un destello corto al completarse.

### Blink (amarillo) - `data/abilities/blink.tres`

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `cooldown_ticks` | 720 (6.0 s) | de un uso al siguiente (plan 5.7) | |
| `distance` | 200 px | lo que salta en campo abierto, hacia donde se apunta (angulo libre). Medido en 8 direcciones: 199.9-200.1 px, 0.0-0.1 px de lado | |
| `min_distance` | 40 px | con menos sitio libre, no sale y el cooldown no empieza | |
| `search_step` | 4 px | paso de la busqueda de sitio: el salto se queda como mucho a un paso de lo que estorba | no mas de 16 (el solido mas fino mide 48) |
| `skin` | 3 px | lo que se encoge la caja del cuerpo al mirar si cabe (estar apoyado no es estar dentro) | con 0, de pie en el suelo no podria resbalar |
| `body_margin` | 16 px | medio ancho que se da a cada hueso al hacer la caja del cuerpo | |
| `blast_margin` | 60 px | distancia minima del centro del cuerpo al borde de la zona de muerte tras saltar | |
| `velocity_keep` | 0.3 | parte de la velocidad que conserva (el mismo recorte para los 11 cuerpos). Medido: queda a 0.1 px/s de lo que dice | 1 = la conserva entera; 0 = se queda parado en el aire |

Busqueda de sitio (`AbilityBlink.find_offset`, geometria pura; pregunta al motor de fisicas por los solidos,
`AbilityAuthority.is_space_free`): avanza a pasos con la caja del cuerpo; si un paso no cabe entero, prueba
solo su parte horizontal o solo la vertical (resbala por la pared o el suelo); si tampoco, se queda ahi. No
cruza paredes. Las plataformas atravesables no cuentan. Medido en el nivel de prueba: recto hacia abajo desde
el aire se queda encima del suelo (76-80 px de salto, pies en y = 0.1, 0 ticks con algo dentro del suelo en
los 60 siguientes); de pie y recto hacia abajo no sale; de pie y en diagonal hacia abajo resbala 141.4 px a
ras de suelo; hacia el canto del suelo se queda pegado (48 px); hacia fuera junto al borde de la zona de
muerte, 68 px. Pico de separacion de articulaciones tras saltar: 0.14 px (limite 6).

Efectos: `FxParticles.KIND_BLINK` (6 puntos del color del jugador en anillo y un fogonazo flojo) en el origen
y en el destino, a la altura del torso; sonido `ability_blink` (un "zip" de 110 ms que sube de 520 a 1250 Hz,
pico 0.45).

### Pisoton (verde) - `data/abilities/stomp.tres` y `stomp_attack.tres`

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `cooldown_ticks` | 840 (7.0 s) | de un pisoton al siguiente, contado desde que se pulsa (plan 5.7) | |
| `dive_speed` | 1500 px/s | velocidad de la caida; la alcanza en el primer tick | tope 2600 |
| `landing_speed` | 240 px/s | lo minimo que baja en el ultimo tramo, ya con suelo debajo | |
| `horizontal_keep` | 0.15 | parte de la velocidad horizontal que conserva al empezar a caer. Medido: 0.7-3.7 px de lado en toda la caida (saltando a la carrera, 3.7) | con 1 cae en diagonal |
| `min_clearance` | 76 px | distancia minima de la cadera al suelo para poder empezar (de pie son 56): los pies a 20 px o mas | el sensor de suelo solo ve hasta 84 px: por encima de eso exige no ver suelo |
| `max_dive_ticks` | 240 (2 s) | si en ese tiempo no toca suelo (se cayo del nivel), la caida se acaba sin onda | el host espera el impacto ese tiempo + 400 ms |
| `radius` | 150 px | distancia horizontal maxima del punto de impacto a la cadera de un golpeado (plan 5.7) | |
| `reach_above` | 120 px | hasta donde llega la onda por encima de la linea del suelo, a la cadera: alcanza a quien tenga los pies hasta 64 px por encima | con 56 solo daria a quien esta de pie en el suelo |
| `reach_below` | 40 px | lo mismo por debajo (un rival tumbado, o medio escalon mas abajo) | |
| `hit_window_ticks` | 60 (0.5 s) | (host) desde el impacto aceptado, lo que valen los golpes de la onda | |
| ataque: `damage` | 8 % | "en el espiritu del plan": algo menos que la embestida, porque da a varios a la vez y no hay que apuntar | |
| ataque: `base_knockback` / `knockback_growth` / `angle_degrees` | 55 / 70 / 60 | hacia fuera del impacto y sobre todo hacia arriba. KB 71.5 al 0 % (257 px/s: sale a (129, -223) px/s, un salto de ~25 px), 120 al 100 % (434 px/s) | |
| ataque: `reach` | 150 px | solo para la comprobacion de distancia del host (igual al radio) | no bajarlo del radio |

Como cae: cada tick los 11 cuerpos reciben el mismo cambio de velocidad (las articulaciones no se estiran:
pico medido 0.79 px, 1.16 en red). Cuando el sensor de suelo ya ve suelo, baja lo justo para llegar a la altura
de estar de pie en el tick siguiente, y al tocar suelo se queda con velocidad cero: no se estampa. Medido:
caidas de 100-225 px en 8-18 ticks, la cadera se hunde 6-12 px al llegar y esta de pie 1-7 ticks despues de
aterrizar. Aterriza en lo primero que tenga debajo, tambien una plataforma atravesable (medido: cadera en
y = -216.9 sobre la plataforma del nivel de prueba, y el rival que estaba debajo, en el suelo, no recibe nada).

Efectos: unas rayas hacia arriba cada 4 ticks mientras cae (`KIND_TRAIL`); al aterrizar, un arco bajo dibujado
por codigo (`AbilityFx`: se abre de 20 a 150 px de radio en 0.26 s, con un 30 % de alto, y se apaga), dos
bocanadas de polvo a 34 px a cada lado y el sonido `ability_stomp` (golpe grave de 230 ms, 120 a 38 Hz, con
ruido sordo; pico 0.45). El golpe es "fuerte" para `HitFeel` (8 %): pausa de golpe, destello y sacudida.

### Onda de choque (azul) - `data/abilities/shockwave.tres` y `shockwave_attack.tres`

Sustituye a la "burbuja reflectora" del plan 5.7 (el escudo de todos ya hace eso). **Pendiente de la opinion
de Erick.**

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `cooldown_ticks` | 960 (8.0 s) | de una onda a la siguiente | |
| `cone_range` | 170 px | largo del cono, de la cadera del que empuja a la cadera del golpeado | |
| `half_angle_degrees` | 35 | medio angulo del cono a cada lado del apuntado (70 en total) | |
| `lift` | 0.35 | cuanto se levanta el lanzamiento sobre el apuntado: se suma (0, -0.35) a la direccion unitaria. Apuntando en horizontal sale a 19.3 grados | con 0.6 (31 grados) vuela mas y el resultado fue peor: 230-1150 px segun el caso |
| `active_ticks` | 18 (0.15 s) | lo que la onda sigue "viva" para el gancho de los proyectiles | hoy no lo usa nadie |
| `hit_window_ticks` | 60 (0.5 s) | (host) desde la hora del uso, lo que valen sus golpes | |
| ataque: `damage` | 5 % | poco: la onda es para mover, no para danar | |
| ataque: `base_knockback` | 114 | casi todo el empuje. KB 120.1 al 0 % = 432.5 px/s | ver el barrido de abajo: +-1 cambia la distancia hasta 40 px |
| ataque: `knockback_growth` | 30 | lo poco que crece con el %: KB 142 al 150 % (512 px/s, un 18 % mas) | con 100 mataria desde el centro a % alto |
| ataque: `angle_degrees` | 19 | no manda (el host lanza hacia el apuntado); es lo que usa `HitFeel` para orientar las chispas adelantadas | |
| ataque: `reach` | 170 px | solo para la comprobacion de distancia del host (igual al largo del cono) | no bajarlo del largo |

Barrido del empuje base (rival al 0 %, de pie a 100 px delante, en el centro de la plataforma; distancia a la
que acaba, en px; "espalda" = el rival mira hacia el otro lado, semillas impares; "cara" = mira al que
empuja, semillas pares):

| `base_knockback` | 110 | 111 | 112 | 113 | **114** | 115 | 116 | 117 | 118 | 121 | 157 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| espalda | 271 | 298 | 324 | 289 | **285** | 299 | 341 | 299 | 313 | 391 | 490 |
| cara | 283 | 264 | 260 | 266 | **273** | 273 | 284 | 326 | 363 | 425 | |

No es monotono: el vuelo si (a mas velocidad, mas lejos), pero lo que resbala el ragdoll al caer aturdido
(0.8 s sin control con este KB) cambia con cualquier cosa. El objetivo era 250-350 px; con 114 da 273-285
(tres semillas) y 283-285 en red. **Hay que volver a barrerlo al integrar** (ragdoll mas blando y
`LAUNCH_FACTOR` 3.9 en `main`): para la misma velocidad de salida harian falta unos 105.

Efectos: tres arcos finos dibujados por codigo (`AbilityFx`: al 45 %, 72 % y 100 % del largo, abriendose desde
el 30 % de su radio en 0.2 s y apagandose; salen del centro del torso) y el sonido `ability_wave` (ruido que
se abre de 700 a 2400 Hz en 200 ms, con un grave de 95 a 60 Hz; pico 0.45). El golpe es "flojo" para
`HitFeel` (5 % < 8 %): chispas pequenas y sonido de golpe suave, sin pausa ni sacudida.

## Trampas por nivel (Fase 8) - valores para revisar jugando

Cada trampa que hace dano tiene sus numeros en `data/traps/<nombre>.tres` (un `AttackData` normal, dado de
alta en `TrapAuthority.ATTACKS`, no en `ContentDB`); los comprueba `TrapAuthority.validate_attacks()` al
arrancar (entre otras cosas, que al 0 % el golpe lance: una trampa que solo sacudiera dejaria a la victima
dentro). Donde va cada una y cuanto ocupa lo dice su `HazardAnchor` en la escena del nivel. **Erick no ha
probado ninguna.**

De un `AttackData` las trampas usan: `damage`, `base_knockback`, `knockback_growth`, `angle_degrees` (sobre
la horizontal, hacia el lado de la trampa en el que esta la victima) y `cooldown_ticks` (lo que tarda la
misma trampa en volver a danar al mismo jugador). El resto (`reach`, `hitbox_radius`, tiempos) esta solo para
que el recurso sea valido.

Comun a todas (`src/levels/traps/trap.gd` y `trap_authority.gd`, constantes):

| Constante | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `Trap.MAX_HITSTUN_TICKS` | 36 (0.3 s) | tope del aturdimiento de un golpe de trampa. La formula daria 0.54 s al 0 % y hasta 1.2 s | con el de la formula, quien cae aturdido sobre la misma trampa encadena golpes sin poder salir |
| `Trap.BODY_REACH` | 90 px | lo que el host da por "un cuerpo" al mirar si la cadera esta cerca de la trampa | |
| `TrapAuthority.REACH_MARGIN` | 250 px | holgura de esa comprobacion (el host ve a los demas con retraso); la misma que en los golpes | |
| `MAX_AGE_MS` / `MAX_FUTURE_MS` | 400 / 100 ms | lo vieja o adelantada que puede ser la hora de un aviso | iguales que en las habilidades |
| `COOLDOWN_TOLERANCE_MS` | 50 ms | lo que el host perdona al cooldown | |
| `ACTIVE_TOLERANCE_MS` | 100 ms | lo que se perdona al "estaba encendida" (trampas que se apagan) | |
| `INVINCIBLE_GUARD_MS` | 50 ms | lo que espera el PC del jugador, al acabarse su invencibilidad, antes de avisar de un toque | sin ello, si el reloj del host va unos ms por detras descarta el aviso y el jugador se queda un cooldown entero sin golpe (en la lava, sin rebote) |

Como se detecta: cuenta el **centro** de cada uno de los 11 cuerpos del stickman, no su grosor. De pie sobre
unos pinchos tocan las pantorrillas (su centro queda a 16 px del suelo); pasar saltando por encima, con los
pies a mas altura que la zona, no toca.

### Pinchos (nivel 4, "El puente") - `data/traps/spikes.tres`, id 40

Tres filas fijas, siempre activas: una de 96 x 48 px sobre el escalon central y dos de 140 x 48 px en el suelo
del puente, bajo las plataformas. Clase `Trap` (la base).

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `damage` | 15 % | el del plan (5.7) | |
| `base_knockback` | 60 | casi todo el salto al 0 % (KB 81.5 = 317.9 px/s) | por debajo de ~10 el golpe al 0 % seria un flinch (KB < 30) y no sacaria a nadie |
| `knockback_growth` | 60 | al 100 % el KB es 153 (596 px/s) | |
| `angle_degrees` | 60 | sobre todo hacia arriba, y algo hacia su lado para sacarlo de la fila | con 90 cae otra vez dentro |
| `cooldown_ticks` | 60 (0.5 s) | quien se queda dentro recibe un golpe cada 0.5 s | es el "cooldown 500 ms por trampa" del plan |

Medido (`trap_spikes`, 2 semillas): de pie dentro, a 20 px del centro, +15.0 % exactos y sale a
(158.9, -275.3) px/s; la cadera sube 37-38 px y cae fuera de la fila. Sujeto dentro 1.3 s: tres golpes, uno
cada 500 ms exactos (45.0 %). Aturdimiento de cada golpe: 36 ticks.

### Lava (nivel 5, "Islotes") - `data/traps/lava.tres`, id 41

Una franja fija de 1640 x 80 px bajo los islotes (de x = -850 a 790, superficie en y = 190; la zona de muerte
empieza en y = 700). Clase `TrapLava`: la misma zona que `Trap`, con otro dibujo (banda naranja con el borde
de arriba claro y un vaiven lento de brillo, `PULSE_PERIOD_MS` 3200, `PULSE_DEPTH` 0.12; sin particulas).

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `damage` | 12 % | el del plan (5.7) | |
| `base_knockback` | 150 | el rebote al 0 %: KB 161.9 = 631.4 px/s, que sube 203 px (lo que un salto) | con 100 (436 px/s, 97 px) no se llega a ningun islote sin el salto aereo |
| `knockback_growth` | 40 | crece poco: 649.8 px/s al 24 %, 668.1 al 36 %, 784 al 100 % | hasta el 590 % el rebote no llega a la zona de muerte de arriba (1170 px por encima) |
| `angle_degrees` | 90 | recto hacia arriba ("lava 12 % hacia arriba") | |
| `cooldown_ticks` | 60 (0.5 s) | el vuelo de un rebote dura ~1.1-1.3 s: en la practica, un golpe por caida | |

Medido (`trap_lava`, 2 semillas): al caer desde 90 px sobre la superficie, la cadera baja hasta y = 157.6 (la
lava la toca primero con las piernas), +12.0 % y sale a (0, -631.4) px/s; sube hasta 200 px por encima de la
superficie. Sin tocar nada rebota tres veces (12.0, 24.0, 36.0 %; un golpe cada 1.1-1.2 s) y no pierde la
vida. Moviendose hacia el islote al recuperar el control (0.3 s) acaba de pie en el, a 210 px de donde cayo.
**Con el escudo hacia abajo el golpe queda bloqueado: no quema, pero tampoco lanza, y quien lo hace se hunde
y pierde la vida** (pasa la franja antes de que acabe el cooldown).

**Con mala red** (`trap_lava/lag`: `--net-sim=50,10,3`, la victima en el cliente). Desde el 2026-10-14 (copia
`lavanet`) el PC de la victima aplica el lanzamiento de cualquier trampa al detectar el toque y el host solo
lo confirma (ver `docs/PROTOCOL.md`, "Lanzamiento de trampa predicho"):

| Medida (paso A, primer rebote) | Sin latencia | Mala red, antes | Mala red, ahora |
|---|---|---|---|
| Lo mas abajo que llega la cadera (`a_lowest_y`; tope `MAX_SINK_Y` 270) | y = 155.6-157.6 | y = 216-231 (230.6 en la medida de hoy) | y = 156.2 |
| Lo que sube la cadera sobre la lava (`a_rise_px`; minimo `MIN_RISE` 150) | 189-197 px | 130-141 px (141.4 hoy) | 195.7 px |
| Toque -> lanzamiento en el PC de la victima | una ida y vuelta (~10 ms) | 108-133 ms (llegada del `HIT`) | 0 (mismo tick) |
| Vuelve al islote con un solo golpe (paso B) | si | no (2 a 4) | si |

| Constante (`CombatAuthority`) | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `PREDICTION_CORRECTION_SPEED` | 40 px/s | si la velocidad del golpe del host se aparta de la predicha mas que esto, se suma la diferencia al cuerpo (no se relanza) | con el mismo % salen identicas (medido 0.00 px/s en todos los pares de trampas y mecanicas); solo difieren si el host conto entre medias un golpe que la victima aun no sabia: en la lava +1.53 px/s por cada % (un jab de 5 %, 7.6; un golpe fuerte de 13 %, 19.9), en el pendulo ~6 px/s por %. 40 px/s son un 6 % del rebote de la lava (~25 px de altura) |
| `PREDICTION_TIMEOUT_MS` | 1000 ms de red | lo que espera una prediccion a su golpe; pasado, el host descarto el aviso y se olvida (la victima se queda lanzada, sin %) | por debajo de la ida y vuelta con perdidas (~300 ms) se olvidarian predicciones buenas y su golpe llegaria como uno nuevo (se lanzaria dos veces) |

### Sierra (nivel 2, "Dos islas") - `data/traps/saw.tres`, id 42

Un disco de radio 48 px (lo que cabe en su ancla de 96 x 96) en el hueco entre las dos islas, bajo el puente.
Clase `TrapSaw`. **Su posicion y su giro son funcion pura de la hora de la ronda** (`get_center_at`,
`get_angle_at`; constantes de `src/levels/traps/trap_saw.gd`):

| Constante | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `TRAVEL_FROM` | (0, -60) | donde esta a la hora 0, desde el centro del ancla: centro en y = -20, asomando 68 px sobre las islas | mas arriba toca el puente (su parte de abajo esta en y = -72) |
| `TRAVEL_TO` | (0, 150) | el otro extremo: centro en y = 190, por debajo de las islas | mas abajo se sale del encuadre del nivel (lo comprueba `test_levels`) |
| `TRAVEL_PERIOD_MS` | 4000 | ida y vuelta. El vaiven es un coseno: frena en los extremos; 165 px/s como mucho | |
| `SPIN_PERIOD_MS` | 900 | una vuelta | solo se ve |

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `damage` | 14 % | el del plan (5.7) | |
| `base_knockback` | 70 | KB 96.9 al 0 % = 378.1 px/s | |
| `knockback_growth` | 80 | KB 186.5 al 100 % (727 px/s) | |
| `angle_degrees` | 45 | hacia fuera del disco (el lado en el que esta la cadera) y hacia arriba | |
| `cooldown_ticks` | 60 (0.5 s) | | |

La zona de dano es el disco (un circulo), no el cuadrado del ancla. Lo que llega a ocupar a lo largo del
tiempo (`get_reach_rect`, x de -48 a 48, y de -68 a 238) queda a 222 px de los puntos de aparicion mas
cercanos. Desde el puente (cadera en y = -176) no se llega a tocarla.

Medido (`trap_saw`, 2 semillas): en cada marca de 250 ms de 12 s de ronda la funcion da lo mismo en todas
las corridas (-20.00 a la hora 0, 85.00 a 1 s, 190.00 a 2 s...) y el nodo ensena exactamente eso (error 0.000
px) con la hora de hace un frame (9 ms). Sujeto junto a la sierra cuando esta arriba: +14.0 % exactos y sale a
(267.3, -267.3) px/s. Sujeto abajo en el hueco (cadera en y = 250): la sierra llega a los 1559-1617 ms del
vaiven y se va a los 2367-2442 (centrado en los 2000, su punto mas bajo); el primer aviso sale en el tick en
que llega y hay otro a los 500 ms: dos golpes (28.0 %) y ninguno mas hasta el vaiven siguiente.

### Laser (nivel 3, "La torre") - `data/traps/laser.tres`, id 43

Una columna fija de 48 x 360 px sobre la plataforma mas alta (x de -24 a 24). Clase `TrapLaser`. **Si esta
encendido es funcion pura de la hora de la ronda** (`get_state_at`; constantes de
`src/levels/traps/trap_laser.gd`):

| Constante | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `OFF_MS` | 2200 | apagado. A la hora 0 de la ronda empieza apagado | |
| `WARNING_MS` | 800 | aviso: una linea fina que parpadea (`BLINK_MS` 160). No quema | menos de ~500 no da tiempo a apartarse |
| `ON_MS` | 1000 | encendido: hay rayo de los 3 a los 4 s de ronda, de los 7 a los 8... (ciclo de 4 s) | |

| Campo | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `damage` | 10 % | el del plan ("10 % por tick") | |
| `cooldown_ticks` | 30 (0.25 s) | **el "tick" de dano**: quien sigue dentro recibe otro golpe cada 0.25 s, hasta 4 por rayo | es el "laser 250 ms" de la especificacion |
| `base_knockback` | 45 | KB 58.2 al 0 % = 227.0 px/s | por debajo de ~17 el primer golpe seria un flinch y no sacaria a nadie |
| `knockback_growth` | 50 | KB 75 al 50 % (292 px/s) | |
| `angle_degrees` | 25 | casi horizontal: saca de la columna hacia el lado en el que esta la cadera | |

Medido (`trap_laser`, 2 semillas): el ciclo en 136 marcas (cada 100 ms) sale igual en todas las corridas y
el nodo dibuja lo que dice la funcion. Sujeto a 46 px de la columna durante un rayo entero: nada. Sujeto
dentro desde 2 s antes: ni un aviso mientras esta apagado o avisando; al encenderse, el primer golpe en ese
tick y uno cada 250 ms exactos: cuatro, +10.0 % cada uno (40.0 %). De pie dentro, sin sujetar: un golpe
(+10.0 %), sale a (205.7, -95.9) px/s y acaba a 75-96 px del eje, fuera de la columna. Un aviso con el laser
apagado: descartado (`INACTIVE`).

### Cajas rompibles (nivel 1, "Clasico") - sin datos propios; constantes de `src/levels/traps/trap_crate.gd`

Tres cajas solidas de 64 x 64 px: una sobre la plataforma de arriba y dos en el suelo, a 40 px de cada borde
(hacen de tope: quien sale lanzado a ras de suelo choca con ellas en vez de caer). Clase `TrapCrate`. **No
hacen dano.** Se rompen a golpes cuerpo a cuerpo y entonces dejan de ser solidas hasta la ronda siguiente.

| Constante | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `MAX_TOUGHNESS` | 20 | aguante de una caja entera. Cada golpe le quita el dano del ataque: 5 el jab, 13 el golpe fuerte | cuatro jabs, dos golpes fuertes, o un fuerte y dos jabs. Viaja en un byte |
| `STRIKE_MARGIN` | 16 px | lo que se agranda la caja para decidir si un golpe la toca | sin margen, un punetazo de pie (a la altura del pecho, y = -77) roza la caja de 64 px por 1 px |
| `SHAKE_SECONDS` / `SHAKE_PX` | 0.18 s / 4 px | el temblor al recibir un golpe | solo se ve |

Se oyen los dos toques de las cajas del vestibulo: `ui_move` (-8 dB) en cada golpe y `ui_back` (-3 dB) al
romperse. Ningun sonido nuevo y ninguna particula: los sonidos y las chispas de golpe y el polvo son solo de
los golpes a jugadores, los saltos y los aterrizajes (`fx_showcase` los cuenta uno a uno, y con ellos
fallaba). Lo que se ve lo pone la caja: tiembla, se agrieta y, rota, deja unos restos en el suelo.

Medido (`trap_crates`, 2 semillas): corriendo contra la caja, la cadera se para 6 px antes de su borde; un
jab desde 116 px no la toca; cuatro jabs junto a ella la dejan en 15, 10, 5 y 0; rota, se pasa por donde
estaba. Nadie recibe dano.

## Mecanicas de mapa (primera tanda) - valores a ojo, por afinar jugando

Piezas de nivel que se mueven con el reloj de la ronda. Estan en `src/levels/mechanics/` y se colocan como
las trampas: un `HazardAnchor` con su tipo (`kind`), su rectangulo (`size`) y, si hace falta, un recurso de
datos en `params` (cada pieza de cada nivel puede llevar el suyo; sin el, valen los de por defecto de la
tabla). **El original no documenta ningun numero** (ni velocidades, ni periodos, ni danos de estas piezas):
todo lo de aqui esta puesto a ojo y **Erick no ha probado nada**. Se prueban en el nivel
`src/levels/level_mech.tscn` (`LevelLoader.LEVEL_MECH` = 200; no sale en el selector ni en la rotacion; para
probarlo a mano: `play.cmd --quick --level=200`).

| Tipo (`HazardAnchor.Kind`) | Clase | Datos (`params`) | El rectangulo del ancla es |
|---|---|---|---|
| `PLATFORM` (6) | `MechPlatform` | `MechPath` | la plataforma en reposo |
| `CONVEYOR` (7) | `MechConveyor` | `MechBelt` | la cinta |
| `GHOST` (8) | `MechGhost` | `MechBlink` | la plataforma |
| `CRUSHER` (9) | `MechCrusher` | `MechCrush` | todo lo que ocupan abiertas (de cara de fuera a cara de fuera) |
| `PILLAR` (10) | `MechPillar` | `MechSink` | el pilar arriba del todo |
| `SWEEP_LASER` (11) | `MechSweepLaser` | `MechSweep` | lo que barre el rayo: emisor en el centro del lado de arriba, rayo = alto |
| `PENDULUM` (12) | `MechPendulum` | `MechSwing` | lo que barre la bola: cuelga del centro del lado de arriba, cadena = alto - radio |

`Level.validate()` les aplica lo de cualquier trampa: lado menor de 48 px o mas, a la vista y a 200 px o mas
de los puntos de aparicion (tambien a las que no hacen dano: una plataforma no pasa por encima de quien
aparece).

### Suelo que se mueve: como va el stickman encima (`MechSurface`, `Balance`)

Lo que hizo falta para que un ragdoll viaje con una plataforma. El stickman no se sostiene por rozamiento:
una fuerza lo aguanta a su altura y un freno horizontal lo lleva a la velocidad pedida **respecto al mundo**.
Sobre una plataforma que se mueve eso lo dejaba atras (medido: 242 px de arrastre en una ida, se cae; en el
ascensor, cadera a 15 px de su altura y 13 ticks sin suelo). Ahora `Balance` trabaja en el sistema de
referencia del suelo que pisa:

| Que | Como |
|---|---|
| Freno horizontal | persigue la velocidad del suelo bajo la cadera mas la pedida (correr encima = velocidad de la plataforma + carrera) |
| Amortiguador del sosten | mide la velocidad vertical respecto al suelo |
| Aceleracion del suelo | se le suma al cuerpo (lo que la plataforma acelera en un tick), con tope `MAX_GROUND_ACCELERATION` 2400 px/s^2 |
| Ancla de reposo | viaja con el suelo (se le suma lo que el suelo avanza en cada tick) |
| Salto | sale con la velocidad vertical del suelo sumada (desde un ascensor que sube se salta lo mismo respecto a el) |
| Animacion (inclinarse al correr, frenar, caer) | mira la velocidad respecto al suelo |
| Cuesta (`Balance.SLIDE_START_DEGREES` 28, `SLIDE_FULL_DEGREES` 46) | entre los dos angulos el freno se va soltando y la cuesta tira (plano inclinado sin rozamiento); por encima de 46 no se agarra nada |

Sobre el suelo fijo de siempre no cambia ni un bit (velocidad del suelo 0; lo comprueban los escenarios de
antes). El suelo que se mueve se busca con cuentas (lista de `MechSurface` vivas), no con consultas al motor:
sin piezas moviles en el nivel no cuesta nada.

**Como se mueve un cuerpo con Rapier 2D 0.36.0** (escenario `mech_probe`: una caja suelta de 1 kg sobre una
plataforma que va y viene 240 px en 4 s; arrastre en horizontal / separacion en vertical):

| Manera | Arrastre / separacion (px) | |
|---|---|---|
| `AnimatableBody2D` con `sync_to_physics`, posicion puesta en cada tick | 0.03 / 0.03 | **la elegida** |
| `AnimatableBody2D` sin `sync_to_physics` | 1.57 / 1.57 | lo mismo, pero el nodo va un tick por delante del motor (se veria adelantado) |
| `RigidBody2D` congelado en modo cinematico | 1.57 / 1.57 | igual que el anterior |
| `StaticBody2D` recolocado + `constant_linear_velocity` | 13.7 / 8.9 | arrastra mal y la caja bota |
| `StaticBody2D` recolocado sin mas | la caja se queda atras y se cae | |
| Cinta: cuerpo quieto con `constant_linear_velocity` | 120 px/s con `StaticBody2D`; **0 con `AnimatableBody2D`** | por eso la cinta es un `StaticBody2D` |

Dos cosas que hay que saber de un cuerpo cinematico: (1) su velocidad la deduce el motor de lo que avanza en
cada tick, asi que no puede seguir el reloj de red tal cual (en una partida en red dos ticks seguidos pueden
tener la misma hora, o 20 ms de diferencia): `MechSurface.Clock` avanza un tick exacto por tick de fisica y
se acerca a la hora de la ronda poco a poco (`GAIN` 0.02 por tick, el paso cambia un 25 % como mucho; con mas
de 250 ms de diferencia se pone en hora de golpe). Medido: el cuerpo va 9-10 ms por detras de la hora de red,
igual en local y en red. (2) **Hay que colocarlo antes de meterlo en el arbol y con su nodo padre ya en su
sitio**: si se mueve despues, barre el trayecto en un tick (las paredes, creadas en el origen, separaron 106
px las articulaciones de un jugador que estaba en medio).

**Titeres.** Un titere se dibuja con la pose de hace ~100 ms y la plataforma, a la hora de ahora: se veria
donde estaba ella entonces (hasta 19 px flotando o hundido en el ascensor). `PuppetDriver` le suma lo que la
pieza se ha movido desde la hora de su pose si entonces la tenia bajo la cadera (entre 30 y 84 px,
`MechSurface.RIDE_MIN_DROP` / `RIDE_MAX_DROP`) y estaba en el suelo; al bajarse, ese desplazamiento se va en
`CARRY_SECONDS` 0.06 s. Medido en red (`tools\gate.ps1 -Only mech`): el titere baila 4.8 px de lado como mucho
en la plataforma que va y viene (el stickman de verdad, 3.4) y queda a 5.2 px de su altura como mucho en el
ascensor (el de verdad, 2.5); en el pilar, a 4.7 px.

### Plataforma movil, ascensor y giratoria - `MechPlatform` + `MechPath`

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `travel` | (240, 0) px | de un extremo al otro, desde el ancla. (0, -240) es un ascensor | |
| `period_ms` | 4000 | ida y vuelta. El vaiven es un coseno: frena en los extremos. 188 px/s y 296 px/s^2 como mucho | mas rapido de ~2 s (590 px/s^2) no se ha medido |
| `phase_ms` | 0 | desfase: dos plataformas con distinta fase se cruzan | |
| `spin_period_ms` | 0 | ms de una vuelta sobre su centro; 0 = no gira; negativo = al reves | |
| `swing_degrees` | 0 | si > 0, en vez de dar vueltas se balancea +-esto | sin probar en un escenario (solo la cuenta) |
| `oneway` | true | atravesable: se sube saltando a traves y no aplasta a nadie contra el suelo | una que gira es siempre solida |

En el nivel de prueba: la que va y viene (240 px, 4 s), el ascensor (240 px, 5 s: 151 px/s) y la giratoria
(260 x 48, una vuelta cada 8 s: su punta va a 103 px/s). Miden 48 px de grosor (lo minimo de una pieza).

Medido (`mech_platform`, 2 semillas): quieto en la que va y viene, se aparta 2.5 px de su sitio y la cadera
queda a 2.8 px de su altura (lo que respira), 0 ticks sin suelo; en el ascensor, 0.7 y 2.7 px. Corre 65 px en
20 ticks y sigue encima. Salta 201 px sobre la plataforma y vuelve a caer en ella **dirigiendose en el
aire**: en un salto entero (1.3 s) la plataforma recorre hasta 180 px y el jugador conserva la velocidad con
que salto, asi que sin tocar el mando no cae donde estaba. En el ascensor salta 206 px subiendo y 189
bajando y cae encima. Pico de separacion 0.27 px.

Medido (`mech_spin`, 2 semillas): mientras la inclinacion es pequena (+-22 grados alrededor de plana) sigue de
pie girando con ella: 2.9 px de deslizamiento en el centro y 4.1 px a 90 px del centro (el suelo va alli a 73
px/s). A 60 grados ya ha resbalado 65 px y se ha caido; acaba de pie en el suelo. Salta con la plataforma
plana y vuelve a caer encima. Pico de separacion 1.07 px. Con una vuelta cada 8 s hay 1.1 s de suelo firme
cada 4 s.

### Cinta transportadora - `MechConveyor` + `MechBelt`

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `speed` | 140 px/s | velocidad a la que arrastra; negativa = hacia la izquierda | tope `MechConveyor.MAX_SPEED` 360: por encima, corriendo en contra (375 px/s) no se avanza |
| `oneway` | true | atravesable | |

Medido (`mech_belt`, 2 semillas): quieto encima viaja a 139.7 px/s y no se despega; se sale por el extremo y
acaba de pie en el suelo. Corriendo en contra va a -233 px/s y a favor a 518 (sobre la cinta corre a ~375
px/s). Mantener "abajo" no ancla (el original si; no se pidio).

### Plataforma fantasma - `MechGhost` + `MechBlink`

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `solid_ms` | 2600 | firme | |
| `warning_ms` | 900 | aviso: parpadea cada 180 ms (`BLINK_MS`) y aun sostiene | minimo 400 (`MIN_WARNING_MS`) |
| `gone_ms` | 1500 | desaparecida: su forma de colision esta desactivada; se ve su hueco muy tenue (`GONE_FADE` 0.1) | |
| `phase_ms` | 0 | con medio ciclo de diferencia, dos fantasmas se alternan | |

Es atravesable (capa `world_oneway`) y de color crema. Medido (`mech_ghost`, 2 semillas): de pie encima
aguanta todo el aviso, empieza a caer 17 ms despues de desaparecer y acaba de pie en el suelo. Si reaparece
con el jugador dentro no lo expulsa (0 ticks "de pie" dentro, separacion 0.13 px): 50 ms antes de volver
(`NOTICE_MS`) avisa a los stickmen del proceso (`Stickman.notice_oneway`) para que la tengan por atravesable.
Saltando desde abajo se atraviesa y se queda encima.

### Paredes que aplastan - `MechCrusher` + `MechCrush` + `data/traps/crusher.tres` (id 44)

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `block_width` | 90 px | ancho de cada bloque (el alto es el del ancla) | |
| `closed_gap` | 120 px | hueco que dejan cerradas | **minimo 112** (`MIN_CLOSED_GAP`): un stickman tumbado mide eso; dos cuerpos cinematicos que se tocaran estrujarian el ragdoll |
| `crush_gap` | 150 px | con el hueco por debajo de esto, cerrandose o cerradas, quien este dentro recibe el golpe | |
| `spike_depth` | 28 px | dientes de las caras de dentro: solo dibujo | |
| `open_ms` / `warning_ms` / `close_ms` / `hold_ms` / `reopen_ms` | 2000 / 800 / 350 / 500 / 900 | ciclo de 4.55 s. El aviso: los dientes parpadean en rojo. Se cierran acelerando (hasta 628 px/s) y se abren despacio | aviso minimo 500 ms |
| `phase_ms` | 0 | desfase | |

| Campo del golpe | Hoy | Que es |
|---|---|---|
| `damage` | 30 % | "golpe fuerte", no muerte instantanea (en el original mata) |
| `base_knockback` / `knockback_growth` | 120 / 80 | KB 188.2 al 0 % = 733.8 px/s; al 90 % sale a 1153 px/s |
| `angle_degrees` | 80 | casi recto hacia arriba: sale por encima de las paredes (sube ~265 px al 0 %) |
| `cooldown_ticks` | 180 (1.5 s) | un golpe por cierre |

Medido (`mech_crusher`, 2 semillas): fuera, nada; en el centro, +30.0 % exactos a los 3134 ms del ciclo (334
ms despues de empezar a cerrarse); junto a una pared abierta, la pared lo empuja 80 px hacia el centro y
recibe el golpe; sujeto dentro, un golpe por cierre. Pico de separacion 0.18 px. Con el escudo hacia la pared
mas cercana se bloquea (regla general de las trampas; no se ha medido aqui).

### Pilar que se hunde - `MechPillar` + `MechSink` (lo decide el host)

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `sink_depth` | 140 px | lo mas que baja | viaja en decimas de px (16 bits) |
| `sink_speed` | 70 px/s | con alguien encima | tope 240 (`MAX_SPEED`) |
| `rise_speed` | 50 px/s | sin nadie | |
| `load_delay_ms` | 150 | lo que tiene que llevar alguien encima para que empiece a bajar | |
| `release_delay_ms` | 400 | lo que tiene que llevar sin nadie para que empiece a subir | con menos, un salto corto encima lo hace subir y bajar a tirones |

Medido (`mech_pillar`, 2 semillas): el host anuncia cada cambio 9 ms despues del retardo; baja con el jugador
encima (cadera a 2.7 px de su altura, sin despegarse) hasta 140.0 px en 2 s; al irse sube; a medio subir
(85.8 px) vuelve a bajar desde ahi. El cuerpo nunca se mueve a mas del doble de su velocidad (0.58 px por
tick). Lo que queda por debajo de donde apoya no se dibuja (esta "hundido en el suelo").

### Laser de barrido - `MechSweepLaser` + `MechSweep` + `data/traps/sweep_laser.tres` (id 45)

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `half_angle_degrees` | 40 | lo que abre a cada lado | |
| `center_degrees` | 0 | direccion central (0 = hacia abajo) | |
| `period_ms` | 5000 | ida y vuelta (un seno: se para en los extremos). En el nivel de prueba (rayo de 350 px) la punta va a 307 px/s como mucho | |
| `phase_ms` | 0 | a esa hora pasa por el centro hacia la derecha | |
| `spin` | false | vueltas enteras (emisor en el centro del ancla) | sin probar en un escenario (solo la cuenta) |
| `beam_width` | 14 px | grosor que quema | |

| Campo del golpe | Hoy | Que es |
|---|---|---|
| `damage` | 10 % | como el laser fijo |
| `cooldown_ticks` | 30 (0.25 s) | otro golpe a quien siga dentro |
| `base_knockback` / `knockback_growth` | 120 / 50 | KB 133.2 al 0 % = 519.5 px/s. **Con 60 (lo del laser fijo: 247 px/s de lado) el rayo iba detras de la victima y le daba 5 golpes por pasada**; con 120 la saca por delante |
| `angle_degrees` | 30 | hacia donde barre el rayo |

Siempre encendido (se ve venir; no hay aviso aparte) y atraviesa las plataformas (largo fijo). Medido
(`mech_sweep`, 2 semillas): fuera del barrido, nada; a 120 px del eje, +10.0 % a la ida (empujado hacia
fuera) y +10.0 % a la vuelta (hacia dentro); sujeto bajo el emisor, un golpe por pasada.

### Bola de pinchos en pendulo - `MechPendulum` + `MechSwing` + `data/traps/pendulum.tres` (id 46)

| Campo | Por defecto | Que es | Si se cambia |
|---|---|---|---|
| `swing_degrees` | 55 | apertura a cada lado | tope 85 |
| `period_ms` | 3200 | una oscilacion (un coseno). Con cadena de 296 px pasa por abajo a 558 px/s | |
| `phase_ms` | 0 | a esa hora esta en el extremo derecho | con medio periodo de diferencia, dos pendulos van en espejo |
| `ball_radius` | 34 px | lo que hace dano | |

| Campo del golpe | Hoy | Que es |
|---|---|---|
| `damage` | 20 % | (en el original mata) |
| `base_knockback` / `knockback_growth` | 110 / 100 | KB 158.8 al 0 % = 619.3 px/s |
| `angle_degrees` | 35 | hacia donde va la bola |
| `cooldown_ticks` | 60 (0.5 s) | un golpe por pasada |

No es solida (no se puede subir a la cadena, como en el original). Medido (`mech_pendulum`, 2 semillas):
fuera del vaiven, nada; a 60 px del eje, +20.0 % exactos y sale a (507.3, -355.2) px/s; sujeto bajo el eje,
un golpe por pasada (cuatro en dos oscilaciones).

## Mecanicas de mapa (segunda tanda) - a ojo, por afinar jugando

Piezas con estado y fisica para Desierto, Oeste, Invierno y las cadenas de Castillo y Lava (copia `mech2`).
Se colocan como las de la primera tanda (un `HazardAnchor`, o una entrada de `pieces` en un mapa de datos,
con su `params`). **El original no documenta ningun numero** (solo "barril: de 10 a 55 de dano"): todo es a
ojo y **Erick no ha probado nada**. Nivel de prueba: `src/levels/level_mech2.tscn` (`LevelLoader.LEVEL_MECH2`
= 201; fuera del catalogo; a mano: `play.cmd --quick --level=201`).

| Tipo (`HazardAnchor.Kind`) | Clase | Datos (`params`) | Quien decide |
|---|---|---|---|
| `BOXES` (13) | `MechBoxes` | `MechStack` | el host las simula (`BoxAuthority`) |
| `BARREL` (14) | `MechBarrel` | `MechKeg` | el host (`PropAuthority`) |
| `ICE` (15) | `MechIce` | `MechFrost` | el host (`PropAuthority`) |
| `CHAIN` (16) | `MechChain` | `MechLink` | el host (`PropAuthority`) |
| `CHAIN_PLATFORM` (17) | `MechHang` | `MechLink` | el host (`PropAuthority`) |

### Cajas fisicas - `MechBoxes` + `MechStack` + `BoxAuthority`

| Que | Valor | Por que / que pasa si se cambia |
|---|---|---|
| Peso | 10 por caja de 64 x 64 (`BASE_MASS`) x `density` (1.0) x area | solo cuenta entre cajas; los golpes dan velocidad, no fuerza |
| Rozamiento / rebote | `friction` 0.5 / `bounce` 0.0 | con 0.8 una caja golpeada en medio de una torre arrastra a las de encima y la torre no cae |
| Golpe cuerpo a cuerpo | `hit_speed` 70 px/s por punto de dano (fuerte: 910; jab: 350), +0.25 hacia arriba, en el punto donde toca | con 45 (585 px/s) el golpe fuerte no sacaba la caja de en medio de una torre de 4 |
| Bala | `bullet_speed` 12 px/s por punto (pistola: 72) | un empujoncito |
| Explosion | `blast_speed` 900 px/s con el centro encima, bajando en linea recta hasta 0 en el borde del radio, +0.5 hacia arriba | un cohete en medio del campo de 40: se mueven 28 a mas de una caja |
| Freno | lineal 0.2/s, de giro 1.5/s | sin el, una caja empujada resbala y gira demasiado |
| Quieta | menos de 6 px/s y 0.15 rad/s durante 24 ticks (0.2 s), y las despiertas que toca tambien | si cada caja se congelase sola, las vecinas la despertaban una y otra vez: 212 reposos tras la explosion en vez de 82 |
| Despierta a las congeladas que toca | a mas de 25 px/s (contando lo que barren sus esquinas al girar), a menos de 3 px | despierta el monton entero: una caja congelada es un cuerpo fijo y sujetaba a la empujada (medido: 600 px/s y se paraba en 5 px) |
| Estado por red | cada 8 ticks (15/s), solo las despiertas; mostradas 100 ms por detras | como las armas sueltas |
| Atravesable mientras se mueve | capa `world_oneway` hasta que se queda quieta y no hay ningun stickman de este proceso dentro (agrandada 14 px) | una caja cinematica que empuja a un ragdoll contra el suelo lo rompe (medido: 7.9 px de separacion con la torre cayendo sobre quien pego; ahora 0.18) |
| Maximo por mapa | 64 cajas (`BoxAuthority.MAX_BOXES`; lo comprueba `LevelAudit`) | el numero viaja en un byte; un paquete con todas cabe en 452 B |

Medido (escenario `mech_boxes`, local, semillas 1 y 2): la pila de 6 despertada sin empujarla se mueve 0.63 px
la de arriba y se vuelve a congelar en 217 ms; el golpe fuerte a la torre de 4: se mueven las 4, la de arriba
baja 192 px; subido a una caja cuyo apoyo desaparece, el jugador baja 193 px con ella sin dejar de pisarla (0
ticks sin suelo; la cadera se acerca hasta 34 px de la caja, frente a 56 de pie, al posarse en el suelo);
cohete en el campo de 40: 40 despiertas a la vez, **0.24 ms por tick de `BoxAuthority`** (pico 0.56) y el
tick entero de 0.99 a 1.20 ms (reloj de pared, headless).

### Barriles explosivos - `MechBarrel` + `MechKeg`

| Que | Valor | Nota |
|---|---|---|
| Mecha | `fuse_ms` 1200 ms desde el golpe, la bala o la explosion que lo enciende | parpadea cada vez mas deprisa (260 -> 70 ms) |
| En cadena | `chain_fuse_ms` 250 ms si lo enciende otra explosion | una explosion a un barril ya encendido solo puede adelantarlo |
| Explosion | radio `blast_radius` 170, dano entero hasta `blast_inner_radius` 56; `center_damage` 25 %, `edge_damage` 8 %; knockback `base_knockback` 80, `knockback_growth` 115, `edge_knockback_scale` 0.45, `lift` 0.45 | el original: de 10 a 55 de dano sobre 100 de vida. Algo mas fuerte que un cohete (16 %) |
| A quien se le cuenta | a quien lo encendio | si le explota a el mismo, sin atacante |
| Que lo tapa | el mundo solido (como un cohete): otro barril entero, una caja quieta | |

### Hielo rompible - `MechIce` + `MechFrost`

| Que | Valor | Nota |
|---|---|---|
| Aguante | `toughness` 26 | dos golpes fuertes (13 + 13), cinco balas de pistola (6 x 5), un cohete cerca |
| Golpes | cuentan si el ataque hace al menos `min_strike_damage` 8 (el jab, 5, no; la lanza, 8, si), por `strike_factor` 1 | |
| Balas | `bullet_factor` 1 por punto de dano | |
| Explosiones | `blast_factor` 3 x dano del centro x lo cerca (cohete con el centro encima: 48) | |

### Cadenas - `MechChain`, `MechHang` + `MechLink`

| Que | Valor | Nota |
|---|---|---|
| Aguante por cadena | `toughness` 12 | dos balas de pistola, un golpe fuerte, un cohete cerca |
| Golpes | desde `min_strike_damage` 8 | el jab no corta cadenas |
| Explosiones | `blast_factor` 2 x dano x lo cerca | |
| Plataforma | `chains` 2 (a un 15 % de cada punta) o 1 (en el centro); `chain_length` 260; `oneway` true | cae solo con todas las cadenas rotas; con una rota sigue colgada |
| Caida | libre (980 px/s^2) desde la hora de la ultima rotura, hasta la geometria fija que tenga debajo (o fuera del mapa) | quien va encima cae con ella |
| Vaiven | `sway_px` 8 px de lado, periodo 0.9 s, se apaga en `sway_ms` 1800, cuando alguien cae encima (lo decide el host) | |

## Catalogo de mapas: lo que da por bueno la revision automatica (`LevelAudit`)

Constantes de `src/levels/level_audit.gd`. Son los limites con los que `tests/unit/test_level_catalog.gd`
acepta un mapa de datos; las reglas de `Level.validate()` (grosor, huecos, margenes, apariciones) son las de
siempre. Puestas con margen sobre lo que el stickman hace de verdad: **nadie ha jugado los mapas**.

| Constante | Hoy | Que es | Si se cambia |
|---|---|---|---|
| `SINGLE_JUMP_CLEARANCE` | 27 px | lo que se le quita al apice del salto (217 px con `jump_speed` 652 y gravedad 980): un escalon se da por alcanzable hasta **190 px** | con menos margen entran escalones que solo se suben clavando el salto |
| `DOUBLE_JUMP_CLEARANCE` | 47 px | lo mismo con el salto aereo (377 px sumando los dos): hasta **330 px** | el doble salto de verdad sube ~420 apurando |
| `AIR_SPEED` | 225 px/s | velocidad horizontal que se da por segura en el aire (corriendo son ~375): hueco al mismo nivel hasta **299 px**; subiendo 160 px, 225; bajando 200 px, 358 | a 375 px/s los huecos serian de 500 px: solo para quien no falla |
| `DOUBLE_JUMP_REACH` | 250 px | hueco que se da por alcanzable cuando hace falta el salto aereo para subir | |
| `GROUP_BODY_MARGIN` | 100 px | lo que la camara de grupo tiene que ver alrededor de la cadera de un jugador en cada punta del mapa, con su zoom minimo | |
| `SWEEP_FROM_MS` / `SWEEP_TO_MS` / `SWEEP_STEP_MS` | -3000 / 20000 / 25 | la ronda que se recorre (cuenta atras incluida) para ver que ninguna pieza que haga dano toca a quien aparece | |
| `OVERLAP_EPSILON` | 0.5 px | dos piezas se pisan si comparten mas que esto en los dos ejes | |

Las piezas que hacen de suelo (`ghost`, `platform`, `conveyor`, `pillar`) cuentan como sitios donde estar de
pie al buscar caminos, y una plataforma movil cuenta con todo lo que barre. El modelo no mira techos ni
paredes. Los 6 niveles de escena pasan la misma revision (lo comprueba el test), asi que no es mas estricta
que lo que ya se juega.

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


## Camara lenta del KO final (5d)

Valores en `data/slow_motion.tres` (`SlowMotionData`, `src/fx/slow_motion_data.gd`); el mecanismo, en el autoload
`GameFeel` (`src/autoload/game_feel.gd`), el unico sitio donde se toca `Engine.time_scale`.

| Valor | Hoy | Que hace |
|---|---|---|
| `min_scale` | 0.30 | velocidad del juego en lo mas lento (1.0 = normal; nunca por debajo de 0.05) |
| `ramp_in_seconds` | 0.08 | segundos REALES que tarda en bajar de 1.0 a `min_scale` (suave) |
| `hold_seconds` | 0.55 | segundos reales en `min_scale` |
| `ramp_out_seconds` | 0.45 | segundos reales que tarda en volver a 1.0 (suave) |

Total 1.08 s reales (el juego avanza unos 0.4 s). Empieza al llegar el KO que decide la partida (queda uno con
vidas, o ninguno, con 2 o mas jugadores en la ronda): nunca en un KO normal, nunca en un golpe, nunca por tiempo
agotado ni al cerrar la partida a mano; una vez por ronda. Cada proceso la empieza al aplicar el evento KO del
host. Bajo `--scenario` esta apagada por defecto (`GameFeel.slowmo_enabled`), como la camara de grupo.

**Por que `Engine.time_scale` y no solo "visual" (decision, medida el 2026-10-12).** El plan lo prohibe en
COUNTDOWN y PLAYING porque desincronizaria el juego; pero (1) el KO final deja la ronda decidida: el ganador es
el unico que queda, ya no hay golpes que validar ni vidas que perder, solo dibujo; y (2) Godot reparte los 120
ticks de fisica por segundo igual con cualquier `time_scale` y solo recorta el paso de cada uno
(`physics_step * time_scale`), asi que los ticks, la cadencia de snapshots (1 cada 4 ticks), el reloj de red (se
mide con el reloj de la maquina, no con delta) y las fases (en ms de red) no se mueven. Una version "solo visual"
no podria frenar los ragdolls, que se dibujan desde los cuerpos de fisica. Medido con `final_slowmo`:

| Medida durante la camara lenta (1.08 s reales) | Local (M1) | Host / cliente (M2, 127.0.0.1, tiempo real) | Limite |
|---|---|---|---|
| Ticks de fisica | 129 de 130 (0.992) | 129 en los dos procesos (0.992), con 1074-1075 ms de pared | 0.88-1.12 |
| Escala mas baja vista | 0.300 | 0.300 | = datos (+0.02) |
| Salto del reloj de red entre ticks | 8-9 ms | 8-9 ms | <= 60 ms |
| Reloj de red - reloj de la maquina | (reloj de ticks) | 0 ms | <= 40 ms |
| Snapshots aplicados por el titere del superviviente (desde 0.25 s) | - | 25 de 25 esperados, en los dos casos | >= 50 % |
| Snapshots y peticiones rechazados | 0 | 0 y 0, tambien con `--net-sim=50,10,3` | 0 |
| Separacion maxima de articulaciones del superviviente | 0.02 px | 0.00-0.03 px | <= 6 px |

**Efectos secundarios que se saben, y por que no importan aqui.** Lo que cuenta ticks (ataques, aturdimiento,
habilidades) va a su ritmo real y lo que integra delta (movimiento de los cuerpos, camara, particulas, tweens y
`create_timer` sin `ignore_time_scale`) va a 0.3: durante esos ~1.1 s el superviviente se mueve a 0.3 pero un
golpe suyo dura lo de siempre. No afecta a nada: la ronda ya esta decidida. El audio no se frena (Godot no escala
el audio con `time_scale`) y no se toca `AudioServer.playback_speed_scale`. La duracion se cuenta en segundos
reales (`delta / time_scale`), no con el reloj de pared, para que en las corridas `--fixed-fps` dure los mismos
129 ticks que con ventana. El nodo trabaja en `PROCESS_MODE_ALWAYS`, asi que ni el menu de pausa de una partida
local puede dejar el motor lento. Con varias rondas por partida (`RoundFlow.rounds_per_match` > 1, fuera de v1)
se activaria en el KO que decide cada ronda, no el de la partida: GameFeel no conoce ese numero.
## Dibujo del stickman (2026-10-12): trazo fino continuo

> Solo dibujo (`StickmanView` + `LimbPath`, valores en `data/stickman_config.tres`, grupo "Dibujo"). Ningun cuerpo,
> colision, articulacion, hitbox ni dato de red cambia. Lo que pidio Erick esta en `docs/ESTILO.md` ("Decision del
> 2026-10-12"). Se mira con las capturas de `.out\cmp\before` y `.out\cmp\after` (escenarios `punch`, `jelly`,
> `fx_showcase` semilla 21, `arena_lobby` semilla 1 y `hud_crown`).

| Valor | Antes | Ahora | Notas |
|---|---|---|---|
| `line_width` (trazo, px) | 8.0 x `WIDTH_SCALE` 0.72 = 5.76 | **4.4** | ahora es directamente el grosor dibujado; ~1/4 del diametro de la cabeza |
| `head_draw_radius` (px) | `radii[HEAD]` 10 x `HEAD_SCALE` 0.92 = 9.2 | **8.6** | diametro 17.2 = 1/6.4 de la altura de pie (110 px de huesos); la colision sigue en 10 |
| `limb_corner_px` | (no existia: dos capsulas por miembro) | **5.0** | redondeo de codo, rodilla y cintura; la curva roza la articulacion a menos de la mitad |
| `limb_corner_steps` | - | **4** | puntos por doblez |
| `far_side_darken` | 0.08 (`FAR_SIDE_DARKEN`) | **0.0** | color plano: ningun miembro mas oscuro |
| `draw_peak` | 1.0 (`COLOR_PEAK`) | **0.94** | canal mas fuerte del color con que se dibuja el cuerpo |

- **Un miembro = una linea.** Cada brazo y pierna es una sola `Line2D` hombro-codo-mano o cadera-rodilla-pie; el
  torso, una de la cabeza (entra 0.85 de su radio) al cuello, la cintura y la cadera. Donde dos huesos fisicos
  no casan del todo en una articulacion (hasta unos px) la linea pasa por el punto medio: no hay solape ni
  escalon. Las dos piernas nacen del mismo punto (el extremo de abajo de la cadera). Cinco lineas + la cabeza
  en vez de once piezas.
- **Halo.** El glow es global (`FxRig`: umbral 0.5 en lineal, intensidad 0.7; lo comparten la interfaz, los
  textos y los efectos, y a Erick le gusta). Solo recoge lo que pasa del umbral, asi que el halo del stickman se
  regula con el brillo del propio cuerpo: `draw_peak` 1.0 era el halo fuerte de antes, 0.94 es un halo suave que
  no emborrona la silueta, 0.88 casi no lo deja ver y el amarillo queda mostaza. Por debajo de ~0.8 no hay halo.
  El HUD y los resultados siguen usando `StickmanView.boost` (pico 1.0).
- **Antialiasing.** `Line2D.antialiased` y `Polygon2D.antialiased` no suavizaban nada en este motor (medido en la
  captura: los bordes pasan de golpe del fondo al color). Se activa MSAA 2D 4x (`project.godot`,
  `rendering/anti_aliasing/quality/msaa_2d=2`): bordes suaves en todo el 2D. Cuesta algo de GPU (tabla de abajo).
- **Se rehace una vez por frame**, no por tick de fisica: `set_pose` solo apunta la pose (`get_drawn_pose` sigue
  al instante) y `_process` rehace las lineas. Sin esto, con 4 jugadores serian 480 reconstrucciones por segundo.
- **Sin deformacion con la velocidad** (era opcional): no estaba claro que mejorase el aspecto y toca la pausa de
  golpe y los titeres. Se puede anadir despues leyendo la velocidad de la cadera en `_rebuild_lines`.

### Rendimiento (ventana, sin vsync, RTX 5070 Ti; hay otros Godot corriendo a la vez en este PC: son cifras ruidosas)

| Medida (p95 por frame, ms) | Antes | Ahora | Limite |
|---|---|---|---|
| `fx_showcase` semilla 30 (4 jugadores, el nivel mas grande, rafagas) | 1.563 (media 0.876) | 1.914 (media 1.223) | 8.3 |
| `ui_style` semilla 2, menu cerrado con glow | 1.978 | 2.459 | 8.3 |
| `ui_style` semilla 2, menu abierto con desenfoque y glow (la que cuenta en el gate) | 1.487 | 2.525 | 8.3 |

El aumento viene sobre todo del MSAA 2D (cada frame se dibuja con 4 muestras) y, algo, de reconstruir cinco
lineas por jugador; queda por debajo de un tercio del limite.

### Enganche del brillo por brazo (para `set_charge_glow`, copia `strike`)

`StickmanView._limb_glow` (un valor por `LimbPath.Limb`; 0 = nada) multiplica el color de ese miembro en
`_apply_colors()`, que ya combina el color base de cada miembro con el destello. `set_charge_glow(arm, amount)` es:
escribir `_limb_glow[LimbPath.Limb.ARM_NEAR]` (o `ARM_FAR`, segun el brazo que golpea) y llamar a `_apply_colors()`.
Un valor > 0 pasa el color de 1.0 y entra en el glow global, que es lo que se busca (por eso el cuerpo va a 0.94
y no al maximo). La cabeza lleva el color del torso, asi que no se ilumina con un brazo.
## Cuerpo vivo (pase de animacion, 2026-10-12)

> Seccion nueva. Lo que pidio Erick: que el stickman se vea vivo, blando y "de gelatina" tambien en reposo y
> en movimiento, no solo cuando le pegan. Se mide con el escenario `motion` (M1, 3 semillas) y se sigue
> midiendo con `stand`, `run`, `jump` y `jelly`, que no se han tocado. Codigo: `src/stickman/pose_motion.gd`
> (`PoseMotion`), mas un desplazamiento de altura y un ancla de reposo en `Balance` y una blandura de base en
> `Muscles`. Nada viaja por la red: los titeres reproducen la pose de los cuerpos, que ya lo lleva todo.

### Que cambia, en una frase cada cosa

- **Reposo**: la pose ya no es `PoseLibrary.STAND` (piernas casi rectas) sino `pose_idle`, con las rodillas
  flexionadas (0.35 -> 0.75 rad de media) y la cadera 1 px mas baja. Encima van dos ondas que son funcion del
  numero de tick (sin azar; cada jugador empieza 73 ticks despues que el anterior): la **respiracion** (cada
  1.8 s la cadera baja 2.5 px mas y vuelve, y las rodillas ceden) y el **balanceo** (cada 2.8 s, con un armonico,
  los brazos se mecen +-8 grados, uno con retraso respecto al otro, y la cabeza +-5).
- **Carrera**: el pecho se inclina de 6 grados (arrancando) a 24 (a 420 px/s), en proporcion a la velocidad
  real; antes eran 10 fijos. La cabeza deshace el 40 % para seguir mirando al frente y el codo se cierra 20
  grados cuando su brazo va delante. **Cadera y piernas, igual que antes** (la cadera sigue en los 6 grados
  de `PoseLibrary.run`: con menos, el muslo de atras se salia del limite de la articulacion).
- **Frenada**: mientras el cuerpo resbala sin que el jugador pida moverse, el pecho se echa atras hasta 16
  grados, en proporcion a la velocidad. Sube en el acto y vuelve despacio (constante de 20 ticks): si volvia
  de golpe, el torso movia el centro de masas justo al final y la frenada medida subia de 21 a 23 ticks.
- **Aire**: la pose depende solo de la velocidad vertical, asi que ya no hay salto de pose en el apice.
  Subiendo a mas de 100 px/s, estirado (`pose_air_rise`); de ahi hasta caer a 300 px/s se recoge
  (`pose_air_tuck`, rodillas arriba); y de 300 a 560 px/s vuelve a bajar las piernas para aterrizar
  (`pose_air_land`). Un salto entero aterriza a ~620 px/s: llega con las piernas abajo.
- **Aterrizaje**: con la misma medida de impacto que `land_softness` (0 a 200 px/s, 1 a 600), la cadera se
  sostiene hasta 5 px mas abajo y la pose va hacia `pose_land_squash`; se deshace en 28 ticks (cuadratico).
- **Encadenado**: al cambiar de modo (reposo, carrera, aire) la pose y la altura de la cadera se mezclan en 8
  ticks. Un ataque dado de pie pone la pose entera (piernas incluidas): al acabar, brazos, piernas y cadera
  vuelven mezclandose en 24 ticks; el pecho y la cabeza vuelven de golpe, como antes (ver "Conflictos").
- **Ancla de reposo** (`Balance`): el freno horizontal es un control de velocidad y, parado, dejaba al
  stickman resbalando a 2 px/s (10 px en 5 s; medido antes de tocar nada). Parado y sin pedir moverse, un
  resorte flojo (1.5 Hz, solo ve 4 px, 355 px/s2 como mucho frente a los 2800 del freno) devuelve el
  **centro de masas** a donde se paro. Solo se echa por debajo de 25 px/s y se suelta al moverse, al saltar,
  al quedar flojo, al teletransportarse y mientras se ataca (y 30 ticks mas).
- **Blandura de base**: `Muscles` da a cada segmento la mayor de dos blanduras, la de un golpe (la de antes)
  y la de base (0.3 en reposo y corriendo, 0.4 en el aire). La de base llega al **pecho y la cabeza** siempre
  y a los **brazos solo en el aire**. Con 0.3 el pecho queda con rigidez x0.88 y amortiguamiento x0.71, y la
  cabeza con zeta 0.24 (era 0.3). Cadera y piernas, nunca. Aturdido o atacando de pie, 0.

### Valores (`data/stickman_config.tres`, grupo "Cuerpo vivo" de `StickmanConfig`)

Poses en grados hacia delante, en el orden de siempre: cabeza, pecho, cadera, brazo y antebrazo cercanos,
brazo y antebrazo lejanos, muslo y pantorrilla cercanos, muslo y pantorrilla lejanos.

| Valor | Ahora | Que es (antes) |
|---|---|---|
| `pose_idle` | 2, 0, 0, 14, 24, -10, 20, 22, -42, -8, -28 | reposo (antes `STAND`: 0, 0, 0, 15, 25, -10, 25, 8, -10, -8, -10) |
| `idle_crouch` | 1.0 px | lo que baja la cadera en reposo |
| `idle_breath_px` / `idle_breath_ticks` | 2.5 px / 216 | respiracion: recorrido de la cadera y periodo |
| `idle_knee_breath` / `idle_chest_breath` | 5 / 0.5 grados | lo que ceden las rodillas y lo que se mueve el pecho al respirar |
| `idle_sway_ticks` / `idle_arm_sway` / `idle_head_sway` | 340 / 8 / 5 grados | balanceo de brazos y cabeza |
| `run_lean_min` / `run_lean_max` | 6 / 24 grados | inclinacion del pecho parado y a `run_speed` (antes 10 fijos) |
| `run_head_level` / `run_elbow_pump` | 0.4 / 20 grados | lo que compensa la cabeza y lo que bombea el codo |
| `brake_lean` / `brake_hip_lean` / `brake_lean_release_ticks` | 16 grados / 0.3 / 20 | frenada |
| `pose_air_rise` | -6, -4, 0, 150, 15, 140, 15, 8, -8, -10, -14 | estirado (antes `JUMP_RISE`: rodillas a -35) |
| `pose_air_tuck` | 6, 10, 0, 70, 60, 50, 60, 50, -90, 32, -80 | recogido |
| `pose_air_land` | 0, 4, 0, 95, 35, 80, 35, 26, -48, -6, -40 | para aterrizar (antes `FALL`: 20, -40, -20, -40) |
| `air_rise_speed` / `air_tuck_speed` / `air_land_speed` | 100 / 300 / 560 px/s | velocidades verticales de cada pose |
| `pose_land_squash` | 8, 12, 3, 40, 45, 25, 45, 36, -72, 8, -58 | aplastamiento |
| `land_squash_px` / `land_squash_ticks` | 5 px / 28 | |
| `pose_blend_ticks` / `attack_blend_ticks` | 8 / 24 | mezcla al cambiar de modo y al volver de un ataque dado de pie |
| `idle_softness` / `run_softness` / `air_softness` | 0.3 / 0.3 / 0.4 | blandura de base (tope 0.6) |
| `idle_anchor_freq_hz` / `_slack` / `_speed` / `_delay_ticks` | 1.5 Hz / 4 px / 25 px/s / 30 | ancla de reposo (grupo "Equilibrio") |

`StickmanConfig.validate()` rechaza: una pose con angulos de mas o de menos, bajar la cadera mas de 12 px en
total, inclinaciones de mas de 30 grados, blandura de base fuera de [0, 0.6] y velocidades del aire fuera de
orden.

### Sensacion de control: no debe cambiar (medido antes y despues, 3 semillas)

| Medida | Antes | Despues |
|---|---|---|
| `run`: distancia en 1.7 s, derecha / izquierda (px) | 659.9-660.0 / 657.9-658.0 | 660.1-660.2 / 658.8 |
| `run`: velocidad maxima del centro de masas (px/s) | 419.6-419.8 | 423.0-423.1 (+0.8 %) |
| `run`: ticks hasta ir a menos de 30 px/s (centro de masas) | 21 | 22 |
| `motion`: lo mismo, medido en la cadera | 24 | 24 |
| `motion`: lo que recorre la cadera desde que se suelta el mando (px) | 32.0-32.2 | 32.9 |
| `motion`, mando a medias: distancia en 1.7 s / velocidad maxima / frenada / recorrido | 325.9 / 208.0 / 15 ticks / 13.0 px | 326.0-326.1 / 209.4 / 17 ticks / 14.2 px |
| `run`: giro del muslo hacia delante / hacia atras (rad; minimo 0.33) | 0.383-0.392 / 0.569-0.577 | 0.386-0.387 / 0.564-0.573 |
| `jump`: apice medido en la cadera (px) | 200.6 | 201.9 |
| `motion`: apice de la cadera / del centro de masas (px) | 200.5 / 207.2 | 201.3 / 207.2 |
| `motion`: ticks de vuelo (del salto a tocar suelo con los pies) | 156 | 156 |
| `jump`: ticks en volver a estar de pie tras aterrizar (max 120) | 34 | 34 |
| `jump`: coyote, buffer y salto aereo | igual | igual |

Lectura: la trayectoria del centro de masas en el salto es identica (207.2 px, 156 ticks) y la cadera, que es
lo que mide `jump`, sube 1.3 px mas porque el cuerpo va menos encogido en el apice que con `JUMP_RISE`. Al
correr, la cadera (que es lo que controla `Balance`) recorre lo mismo; el pico de velocidad del centro de
masas sube un 0.8 % porque el torso se esta inclinando mientras acelera. La frenada sube 1 tick medida en el
centro de masas (el torso echandose atras) y 0 medida en la cadera, que se para 0.7-0.9 px mas lejos (1.2 px
con el mando a medias, donde la frenada sube 2 ticks en el centro de masas y 1 en la cadera).

### Lo que se ve: escenario `motion` (umbrales fijados antes de afinar)

| Medida | Umbral | Antes | Despues |
|---|---|---|---|
| Reposo: lo que sube y baja la cadera en 5 s (px) | >= 1.5 | 0.75 (aun asentandose) | 2.15 |
| Reposo: recorrido del antebrazo (rad) | >= 0.10 | 0.032 | 0.210 |
| Reposo: recorrido de la cabeza (rad), dato | - | 0.009 | 0.143 |
| Reposo: rodillas, flexion media (rad) | >= 0.5 | 0.352 | 0.748 |
| Reposo: lo que se va del sitio en 5 s (px) | <= 3 | 9.99 | 0.76 |
| Reposo: cadera a su altura / pecho / pies (limites de `stand`) | <= 5 px / 0.15 rad / 4 px | 1.44 / 0.006 / 0.08 | 2.96 / 0.008 / 0.03 |
| Reposo: lo que se mueve el titere respecto al original (cadera / brazo) | >= x0.8 | - | x1.04 / x1.00 |
| Carrera a fondo: inclinacion media del pecho (rad) | >= 0.30 | 0.186 | 0.414 |
| Carrera: pico de inclinacion (rad; limite de `run`) | <= 0.6 | 0.253 | 0.486-0.489 |
| Mando a medias: inclinacion respecto a la de a fondo | x0.3 a x0.8 | x1.00 | x0.63 |
| Frenada: lo que se echa atras el pecho (rad) | >= 0.08 | 0.038 | 0.317 |
| Carrera: correlacion entre el brazo y la pierna del mismo lado | <= -0.3 | -0.85 | -0.74 a -0.75 |
| Carrera: recorrido del brazo respecto al pecho (rad), dato | - | 1.54 | 1.72 |
| Salto: alto del cuerpo subiendo menos el mas corto cayendo (px) | >= 6 | 1.0 | 9.9 |
| Salto: lo que cede la cadera al aterrizar (px) | >= 8 | 13.9 | 18.0 |
| Salto: ticks en volver a su altura / de rebote | <= 60 / 0 | 21 / 0 | 26 / 0 |
| Separacion de articulaciones, pico (px) | <= 6 | 0.21 | 0.16 |

Los umbrales de reposo se apretaron una vez, al ver la medida de antes y sin haber afinado nada todavia (la
cadera ya se movia 0.75 px y las rodillas ya iban a 0.35 rad): de 1.0 a 1.5 px, de 0.06 a 0.10 rad, de 0.4 a
0.5 rad y de 0.05 a 0.08 rad en la frenada. Despues no se ha tocado ninguno. La medida del salto ("el mas
corto cayendo" en vez de la media cayendo) se cambio al decidir que las piernas vuelven a bajar para aterrizar.

La captura final de `motion` con `-Visual` es una tira de cuatro filas (reposo cada 48 ticks, carrera cada 8,
frenada cada 4 y salto cada 17, con la altura del salto al 30 %). Las semillas 101, 102 y 103 son la misma
tira con la camara mas cerca. Guardadas en `.out\shots\motion\before_s*.png` y `after_s*.png` (y la de
`jelly`, en `.out\shots\jelly\`).

### `jelly`, `stand` y `punch` despues del pase (no se toco ningun umbral)

| Medida | Umbral | Antes | Despues |
|---|---|---|---|
| Flinch: vaivenes del antebrazo / de la cabeza en 0.6 s | >= 3 / >= 3 | 3 / 4 | 3 / 4 |
| Flinch: recorrido del antebrazo / de la cabeza (rad) | >= 0.25 | 0.47-0.52 / 0.50-0.51 | 0.47-0.49 / 0.59-0.61 |
| Flinch: lo que se mueve la cadera (px) | <= 20 | 5.0 | 2.9-3.0 |
| Flinch: inclinacion maxima del pecho (rad) | (0.15) | 0.115-0.116 | 0.112-0.118 |
| Correr: RMS del codo (rad) | >= 0.39 | 0.439-0.440 | 0.453-0.455 |
| Parar en seco: vaivenes del antebrazo en 0.8 s | >= 3 | 3 (el tercero, en el tick 79 de 96) | 3 (en el 81) |
| Salto: lo que cede la cadera / ticks en volver / error despues (px) | >= 8 / <= 60 / <= 5 | 13.9 / 21 / 3.1 | 18.9-19.6 / 29-30 / 4.0-4.2 |
| Vuelo: cambio medio de las articulaciones al 20 / 60 / 100 % (rad) | >= 0.25 | 0.47 / 0.56 / 0.62-0.63 | 0.42 / 0.48 / 0.52-0.55 |
| Aterriza aturdido: vuelve a separarse del suelo (px) | <= 20 | 0.1-0.2 / 0.4 / 4.1-5.1 | 0.1-0.3 / 0.3-0.5 / 2.9-3.3 |
| Fin del aturdimiento: lo que acelera un cuerpo en 30 ticks (px/s) | <= 150 | 75-89 / 21-23 / 38-50 | 40-42 / 56-67 / 10-38 |
| Acaba a (px) de donde estaba al acabar el aturdimiento | <= 60 | 3.5-5.8 / 6.1-6.9 / 27-31 | 8.8-9.0 / 15.7-15.8 / 28.6-29.8 |
| Ticks en levantarse | <= 360 | 75-76 / 76 / 83 | 72-73 / 75-76 / 79-81 |
| Quien golpea: vaivenes de la cabeza / lo que se echa atras el pecho (rad) | >= 3 / >= 0.066 | 3 / 0.082-0.084 | 3 / 0.073-0.074 |
| `jelly`: separacion de articulaciones, pico (px) | <= 6 | 0.45 | 0.43 |
| `stand`: cadera a su altura (px) / pecho al final (rad) / velocidad final (px/s) | <= 5 / 0.15 / 20 | 1.64-1.68 / 0.006 / 2.5 | 1.76-2.10 / 0.001-0.006 / 0.5-0.8 |
| `punch`: lo que se mueve el atacante entre colocar al rival y pulsar (px) | <= 1.5 | 1.08 (semilla 1) | 0.93-1.08 |
| `punch`: lo mismo con el titere (px) | <= 2.5 | 1.79 (semilla 1) | 1.33-1.81 |
| `punch`: distancia entre los dos al golpear en la fase de cableado (px; el jab llega a 68) | - | 60.25 | 61.55 |

### Conflictos con umbrales que ya existian (ninguno se ha tocado)

- **`jelly`: quien golpea debe echar el pecho atras 0.066 rad.** Es lo que impide que el torso se incline o
  respire en reposo: con el pecho de `pose_idle` 3 grados hacia delante el retroceso se quedaba en 0.014 rad, y
  mezclando tambien el pecho al volver del ataque, en 0.061-0.064. Por eso el pecho de reposo es 0, respira
  solo +-0.5 grados y vuelve de golpe tras un ataque. Queda en 0.073-0.074 (11 % de margen; antes 27 %). Para
  un torso que respire de verdad (+-2 grados) habria que medir ese retroceso respecto a la pose y no a la
  vertical.
- **`knockback_sweep` y `jelly`: pecho <= 0.15 rad en un flinch.** Mismo motivo: cualquier inclinacion del
  pecho en reposo se suma. Sigue en 0.112-0.118.
- **`jelly`: el flinch debe mover el antebrazo 0.25 rad.** Con la blandura de base tambien en los brazos en el
  suelo se quedaba en 0.20-0.34 (la blandura los tensa, x3 con blandura 1, y el brazo ya estaba tenso antes del
  golpe). Por eso en el suelo la blandura de base no llega a los brazos.
- **`run`: el muslo debe ir 0.33 rad hacia delante, y la frenada.** Con la blandura de base en los brazos al
  correr braceaban 2.1-2.2 rad (120 grados), el muslo bajaba a 0.34-0.35 rad y la frenada subia de 21 a 23-25
  ticks. Por eso tampoco corriendo.
- **`punch`: el que golpea no puede moverse mas de 1.5 px antes del golpe siguiente.** Con el ancla de reposo
  en la cadera, 1.7-1.8 px (fallaba); con el ancla en el centro de masas y el pecho volviendo de golpe,
  1.47-1.51; soltando el ancla mientras se ataca y mezclando brazos y piernas en 24 ticks, 0.93-1.08.
- **`fx_showcase` (semilla 1) depende de la suerte.** Cuatro pilotos se mueven al azar un minuto y en el tick
  2000 el guion le da un golpe de prueba de 700 px/s hacia la derecha al jugador 0, este donde este. Cualquier
  cambio en el movimiento cambia donde esta: con las ondas de reposo de cada jugador separadas 67 ticks, el
  golpe lo pillaba en el aire a 120 px del borde derecho, salia del nivel y la rafaga de su KO descuadraba la
  cuenta de particulas (1405 por 1375). Con 59, 73 u 89 ticks pasa. Se quedo en 73
  (`Stickman.MOTION_PLAYER_OFFSET_TICKS`), que no cambia nada que se vea. Volvera a pasar al integrar con
  cualquier otro cambio de fisicas: es fragilidad del escenario, no del stickman.
- **`jump` y `jelly`: la cadera a menos de 5 px de su altura.** Limita lo que puede bajar en reposo: 1 px
  fijo mas 2.5 de respiracion dejan el error en 2.96 px (antes 1.44); tras aterrizar, 4.0-4.2 (antes 3.1).

### Lo que se probo y no se quedo

- Recogerse ya en el apice (`air_rise_speed` 350, `air_tuck_speed` 150): la cadera subia 204.1 px (3.6 mas)
  y los pies unos 10 px mas que antes (estimado por la pose, no medido). Cambiaba a que plataformas se llega:
  se retraso el recogido.
- Piernas de reposo mas abiertas (muslos a 28 y -12): se ven mejor, pero al atacar de pie las piernas pasan
  a las de la pose de ataque y los pies tienen que cambiar de sitio. Se dejaron con los pies donde los pone el
  ataque (+1 y -17 px de la cadera). No se midio que eso solo cambiara `punch`: lo que lo arreglo fue el ancla.
- Anticipacion antes de saltar: no se ha hecho. Agacharse antes de despegar retrasa el salto, y el tiempo de
  salto no se puede tocar. El salto sale de las rodillas ya flexionadas del reposo y se estira al despegar.
- Blandura de base 0.15 al correr con brazos: mismos problemas que con 0.3 (braceo de 2.1 rad).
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
| Tolerancias del host | origen 150 px (de la mano dibujada o de la del ultimo snapshot del tirador), victima 160 px, pared 24 px, cadencia 100 ms | `WeaponAuthority.FIRE_ORIGIN_TOLERANCE`, `SHOT_VICTIM_TOLERANCE`, `SHOT_WALL_TOLERANCE`, `FIRE_RATE_TOLERANCE_MS` |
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

### Uzi, escopeta y sniper (6c)

| Que | Uzi | Escopeta | Sniper | Donde |
|---|---|---|---|---|
| Balas | 40 | 6 cartuchos | 5 | `ammo` en `data/weapons/*.tres` |
| Dano | 2.5 % | 6 perdigones de 3 % (18 % pegado) | 18 % | `damage`, `pellets` |
| Knockback | bkb 8, kbg 12, 15 grados | bkb 14, kbg 24, 25 grados (cada perdigon) | bkb 60, kbg 70, 20 grados | `base_knockback`, `knockback_growth`, `angle_degrees` |
| Cadencia | 12 ticks (10/s), automatica | 72 ticks (0.6 s) | 150 ticks (1.25 s) | `fire_cooldown_ticks`, `auto_fire` |
| Alcance | 2200 px | 520 px | 5000 px | `max_range` |
| Retroceso del brazo | 5 grados | 30 grados | 36 grados | `recoil_degrees` |
| Abanico / empujon al tirador | - | 18 grados fijos / **800 px/s** hacia atras (era 620; ver abajo) | - | `spread_degrees`, `recoil_push` |
| Linea de mira | - | - | si | `laser_sight` |

**Medido (escenario `guns`, 3 semillas y 3 casos de red; iguales en todas):**

| Medida | Valor | Umbral |
|---|---|---|
| Uzi, racha de 36 disparos con el boton mantenido | 10.00 disparos/s; intervalo mas corto 12 ticks (en el proceso del tirador, por ticks) | >= 10 |
| Uzi, lo que ve el otro proceso | 30 avisos en 3 s (10.00/s); con mala red 35 en 3.5 s (9.94-9.98/s) | >= 30 en 3 s (3.5 s con mala red) |
| Escopeta pegada al rival (130 px) | 6 de 6 perdigones dan: 18.0 % exacto por cartucho, 1 municion, 1 fogonazo y 1 sonido | 6 golpes, 18.0 % |
| Escopeta fuera de alcance | 0 golpes; el ultimo perdigon acaba a 520 px | 0 golpes |
| Sniper a 960 px | 18.0 % exacto, 1 municion | 18.0 % |
| Linea de mira del sniper contra una pared a 182.7 px | dibuja 182.7 px (tolerancia 30); sin pared llega al tope de 2600 px | +-30 px |
| Empujon de la escopeta al tirador, desde el suelo | **87.6-87.8 px** con 800 px/s (3 semillas); en red 87.6 (`host_shoots`), 91.0 (`client_shoots`) y 85.2 (`lag`) | >= 80 |

Empujon (`apply_knockback(-aim x 620, 0)`) desde una plataforma, con el borde de dentro detras del tirador (que
apunta hacia fuera; el empujon lo lleva hacia el centro, y si cae lo hace al suelo): a 25 y 55 px del borde **cae**
(se aleja 150 y 77 px antes de perder la altura de la plataforma); a 80, 105 y 130 px **se queda** (65, 62 y 63
px). El borde de seguridad esta, pues, entre 55 y 80 px (unos 62 px, lo que mide en el suelo). Desde el suelo el
tirador no sale del nivel: 61 px y se para. Dos cosas sin decidir (Erick): si 620 px/s es el valor (da 61 px, no 80), y si el empujon vale tambien en el
aire (hoy si, sin limite).

**Que valor haria falta para 80 px** (medido con `run_scene -Scenario guns -Extra 'min-push-px=0;recoil-push=N'`,
que cambia el valor solo en memoria; los `.tres` no se han tocado). La distancia crece mas deprisa que la
velocidad (friccion del suelo):

| `recoil_push` (px/s) | Empujon desde el suelo | Desde la plataforma (cae a / se queda a) |
|---|---|---|
| 620 (hoy) | 60.6 px | cae a 25 y 55 px del borde; se queda a 80, 105, 130 |
| 700 | 76.2 px | cae casi a toda distancia (salvo 105 px) |
| 720 | **80.4 px** (el minimo justo) | cae a 25-105 px; se queda a 130 |
| 740 | 84.7 px | cae a 25, 55, 80, 130 px |
| 820 | 103.2 px | cae a todas las distancias medidas (hasta 130 px) |
| 920 | 129.0 px | cae a todas; sale despedido 160-300 px |

Es decir: llegar a 80 px (>= 720-740 px/s) hace que el tirador salga de una plataforma casi siempre que dispara a
menos de ~130 px de su borde. Con 620 px/s solo cae si
esta a menos de ~62 px del borde.

**Decidido (2026-10-13): `recoil_push` = 800 px/s.** Erick pidio 740 (84.7 px sobre el arbol viejo), pero con el pase
de poses y blandura (`pose_motion.gd`, cambios en `balance.gd`) el mismo empujon recorre menos: los parrafos y la
tabla de arriba son del arbol viejo (`1ae7521`). Vuelto a medir sobre `b744e62` (`run_scene -Scenario guns -Extra
'min-push-px=0;recoil-push=N'`, semilla 1; 770 y 780 tambien con las semillas 2 y 3):

| `recoil_push` (px/s) | Empujon desde el suelo | Desde la plataforma, a 25 / 55 / 80 / 105 / 130 px del borde |
|---|---|---|
| 620 | 54.8 px | cae / 53 / 50 / 51 / 58 px |
| 740 | 76.0 px (no llega a 80) | cae / cae / 72 / 70 / 80 px |
| 760 | 79.3 px | cae / cae / 78 / 74 / 84 px |
| 770 | 81.4-81.8 px | cae / cae / 79 / 76 / 86 px |
| 780 | 83.8 px (igual en las 3 semillas) | cae / cae / 81-82 / 78 / 88 px |
| **800** | **87.6-87.8 px** (3 semillas) | **cae / cae / cae / 81 / 92-93 px** |

780 es el minimo (de 10 en 10) que da >= 82 px en una corrida de un proceso, pero **el empujon depende de como
este el cuerpo al disparar** (fase de la respiracion, balanceo): con 780, en los pares de red se midio 83.6 px
(`guns/host_shoots`), 87.3 (`client_shoots`) y **80.8 (`lag`)**, a 0.8 px del umbral. Por eso se deja en **800**: 87.6-87.8 px en un proceso y 87.6, 91.0 y 85.2 px en los tres pares de red.
Con 800 el tirador **se cae de una plataforma si dispara a 80 px o menos de su borde y se queda a 105 px o mas**
(con el borde detras; en red el resultado a 80-130 px cambia de una corrida a otra). El umbral del escenario,
`SHOTGUN_MIN_PUSH_PX` = 80, no se ha tocado.

Linea de mira: 1 px, rojo (1.0, 0.4, 0.35) al 30 % de opacidad, de la boca del canon a donde daria la bala (mundo
solido y jugadores, no las plataformas atravesables), tope 2600 px (`WeaponView.SIGHT_WIDTH`, `SIGHT_COLOR`,
`HeldWeapon.SIGHT_MAX_LENGTH`).

### Armas de fuego, segunda tanda (copia `guns2`) - a ojo, por afinar jugando

Diez armas del original ("Stick Fight: The Game") hechas con datos en `data/weapons/*.tres` (ids 10 a 19). **Todos los
numeros son a ojo: nadie las ha jugado.** Dano: el original usa vida (100) y nosotros %; se traduce en proporcion
tomando la pistola como referencia (25 de dano original = 6.0 % nuestro, factor 0.24) y se redondea a 0.5. Las cifras
del original salen de la wiki (anexo de `_research/armas_original.md`; manda sobre la primera ficha).

| Arma (id) | Original: dano, cadencia, municion | Nuestro: % por bala, cadencia, municion | Empuje (bkb / kbg / grados) y KB de la 1.a bala | Mecanica |
|---|---|---|---|---|
| Revolver (10) | 35, 0.05 s al ritmo del clic, 6 | **8.5 %**, 8 ticks (15/s max), 6 | 20 / 45 / 20: KB 30.9 (lanza justo, 122 px/s) | retroceso de punteria alto: brazo 40 grados + imprecision de hasta 2.5 grados + 320 px/s al tirador |
| Desert Eagle (11) | 70, 0.1 s, 15 | **17.0 %**, 12 ticks, 15 | 30 / 70 / 22: KB 58.4 (228 px/s) | mucho dano y empuje; retroceso 400 px/s al tirador (25.4 px medidos) |
| AK-47 (12) | 23, 0.12 s auto, 30 | **5.5 %**, 14 ticks (8.57/s), 30, automatica | 10 / 25 / 18: KB 15.2 (sacude) | retroceso medio: 180 px/s al tirador (6.9 px medidos), imprecision 1.5 grados |
| M1 (13) | 40, al ritmo del clic, 8 | **9.5 %**, 6 ticks, 8 | 20 / 45 / 20: KB 31.5 | preciso (sin imprecision ni retroceso), alcance 3200 px |
| Escopeta militar (14) | ~15 por perdigon "matan", sin cadencia, 10 | **1.5 % x 5 perdigones** (7.5 % a quemarropa), 54 ticks, 10 | 6 / 12 / 25 por perdigon: sacude | abanico ESTRECHO de 8 grados, alcance 760 px, retroceso 360 px/s (la recortada: 800 px/s y 18 grados) |
| M16 (15) | 15, rafaga de 3, 90 | **3.5 % x 3 balas** (10.5 % la rafaga), 4 ticks entre balas, 30 entre rafagas, 90 | 8 / 15 / 20: sacude | cada pulsacion saca 3 balas; poco retroceso (60 px/s) |
| Pistola dorada (16, rara) | 35, 0.01 s, infinita | **8.5 %**, 8 ticks, infinita (peso 0.25) | 15 / 35 / 20; **explosion** 3.0 %, bkb 35 / kbg 40 / 45 grados: KB 42.6 (166 px/s) | no gasta; la bala explota a 70 px: a quien este cerca y al propio tirador |
| Minigun (17) | 12, 0.03 s, 200 | **3.0 %**, 4 ticks (30/s), 200, automatica | 6 / 12 / 18: sacude | muy imprecisa (hasta 7 grados, patron fijo); cada bala suma 55 px/s al tirador hacia atras sin aturdirlo (tope 480 px/s): apuntando abajo vuela |
| Laser (18) | 10, 0.05 s, 60 | **2.5 %**, 6 ticks (20/s), 60, automatica | **110** / 20 / 25: KB 113.8 (444 px/s) | una bala lanza muy lejos; empuja 700 px/s el arma suelta que cruza |
| Bouncer (19) | 35, 0.12 s, 30 | **8.5 %**, 14 ticks, 30, semiautomatica | 20 / 45 / 20: KB 30.9 | la bala rebota **6 veces** contra el mundo solido (alcance 3000 px de recorrido) y puede dar al tirador |

Nada mata de un golpe: lo mas que hace una pulsacion es la rafaga del M16 (10.5 %) o el cartucho de la militar (7.5 %),
y el Desert Eagle (17 %). Para comparar: la pistola 6 %, la uzi 2.5 %, el sniper 18 %, la recortada 18 % a quemarropa.

**Aparicion.** Todas entran solas en la lista de armas que caen (`ContentDB.get_weapons()`, que mira el
`spawn_weight` de cada `.tres`; no se ha tocado la logica de `WeaponSpawner`). Pesos: AK-47 1.0; M1 y militar 0.9;
revolver y Desert Eagle 0.8; M16 y Bouncer 0.7; minigun y laser 0.5; pistola dorada 0.25 (rara). Las seis de antes
siguen en 1.0. Con todas, la pistola dorada es el 1.9 % de las que caen (0.25 de 13.05) y las demas entre el 3.8 y el 7.7 %.

**Medido (escenario `guns2`, `run_scene` de un proceso, semillas 1 y 2; los numeros de red estan en STATUS):**

| Medida | Valor | Umbral del escenario |
|---|---|---|
| % exacto por bala de cada arma (revolver, Desert Eagle, AK-47, M1, militar x5, M16 x3, dorada, minigun, laser, Bouncer) | el dano del `.tres` (85, 170, 55, 95, 75, 105, 85, 30, 25, 85 decimas) | igualdad exacta |
| Revolver y M1 al ritmo del clic | 4 de 4 y 6 de 6 pulsaciones salen; intervalo mas corto 10 y 8 ticks | >= su cadencia (8 y 6) |
| AK-47 con el boton mantenido | 28 balas a 8.57 por segundo; intervalo 14 ticks | >= 8.0 por segundo y >= 14 ticks |
| Escopeta militar | 5 de 5 perdigones a 130 px y a 400 px; fuera de alcance (760 px) no da | 5 golpes y 7.5 % a quemarropa; >= 3 a 400 px |
| M16 | 3 balas por pulsacion (4 ticks entre ellas); pulsando de mas cada 16 ticks salen 3 rafagas = 9 balas, a 32 ticks entre inicios | 3 y 9 balas; >= 30 ticks entre rafagas |
| Pistola dorada | 22 balas con 1 de cargador, municion siempre 1; explosion junto a la victima 3.0 %; sobre el propio tirador 3.0 % sin atacante | exacto |
| Retroceso al tirador (un tiro al aire, 90 ticks) | Desert Eagle 25.4 px; AK-47 6.9 px | >= 3 px |
| Minigun apuntando abajo desde el suelo | **sube 151.0 px** en 150 ticks (60 con el boton mantenido, 16 balas) | **>= 100 px** |
| Minigun, imprecision | la bala mas desviada se aparta 7.00 grados (el tope) | <= 7.05 y >= 2.8 |
| Laser, una bala | 2.5 %; la victima sale lanzada **286.2 y 359.7 px** (semillas 2 y 1) | **>= 150 px** |
| Laser sobre un arma suelta en el suelo | se mueve **134.7 y 135.4 px** y se vuelve a parar (desde la version 16, con un `WEAPON_DROPPED` sin dueno) | **>= 80 px** |
| Bouncer entre dos paredes a 20 grados (caras en x = +-170) | **6 rebotes**, 7 puntos, recorrido 2383 px; el recorrido del tirador y el del host difieren **0.00 px** | 6 rebotes, <= 1 px |
| Bouncer de frente a una pared | vuelve por la misma linea y da al tirador: 8.5 %, golpe sin atacante | exacto |
| Bouncer rebotando en el suelo | da a la victima (reflejo de su pecho respecto al suelo): 8.5 % | exacto |

Dos cosas que se aprendieron midiendo:
- **El empuje al tirador no es lineal.** Con 170 px/s el Desert Eagle retrocedia 5.4 px; con 520 px/s, 39 px (el
  rozamiento del suelo se come lo pequeno). Valores finales: Desert Eagle 400 px/s (25 px), revolver 320, militar 360,
  AK-47 180 por bala, M16 60. Es `recoil_thrust` (suma velocidad sin girar ni aturdir, `Stickman.apply_thrust`), no
  `recoil_push` (el de la recortada: `apply_knockback`, que gira y ablanda el cuerpo).
- **El empuje a un arma suelta no puede ir hacia el suelo.** La primera version empujaba hacia donde iba la bala (que
  baja hacia el arma desde la mano): el choque con el suelo se comia el empuje con el rozamiento y el arma solo se movia
  14.7 px (en el primer tick tras despertarla llevaba (66, -254) en vez de (630, 305)). Ahora se anula la componente
  hacia abajo y se le da un saltito (`WeaponAuthority.PUSH_HOP` = 0.12): 135 px.

**Anotado, no hecho (decide Erick):**
- **La recortada existente no coincide con la del original**: el original tiene 5 perdigones muy abiertos, 10 disparos
  y un retroceso enorme que sirve para volar; la nuestra tiene 6 perdigones, 18 grados y 6 cartuchos. No se ha tocado.
- **Retroceso de punteria**: en el juego el brazo se levanta (`recoil_degrees`) pero solo se ve; la bala sale hacia donde
  apunta el mando. El "mucho retroceso de punteria" del revolver (y el AK) se aproxima con `inaccuracy_degrees` (2.5 y 1.5
  grados, patron fijo por numero de disparo, sin azar) y el empuje al tirador. Si se quiere que el arma suba de verdad
  entre disparos, es mecanica nueva (cambiar `Stickman.get_aim_direction`).
- **Bouncer:** en el original las balas siguen vivas en la ronda siguiente. No se ha hecho (la bala es un rayo, sin
  vida). Las del nuestro rebotan hasta 6 veces y acaban.
- **Pistola dorada:** en el original "puede tirar el arma de la mano" al explotar; no se ha hecho. La explosion si
  alcanza al propio tirador (3.0 %, sin atacante): disparar contra una pared pegada duele un poco.
- **Laser:** "mueve cajas y plataformas": mueve las armas sueltas; las cajas rompibles del nivel 1 son estaticas y no se
  mueven. Ver lo de despertar armas quietas en STATUS.
- **Sonido propio de cada arma**: resuelto en la copia `sfx` (ver "Sonidos propios de armas, trampas y mecanicas").
- **Imprecision, retroceso y rarezas son a ojo.** Lo primero que se afinaria jugando: los pesos de aparicion, el empuje
  al tirador del Desert Eagle (25 px) y si la rafaga del M16 debe ser automatica al mantener.

### Municion en el HUD y trazo (sobre main)

| Que | Valor | Donde |
|---|---|---|
| Numero de municion junto al panel | 20 px de letra, gris al 70 %; rojo con 0 | `AmmoHud.FONT_SIZE`, `COLOR`, `COLOR_EMPTY` |
| Donde va | acaba a 8 px del borde derecho del panel y 6 px por encima | `AmmoHud.RIGHT_INSET`, `RISE` |
| Bala delante del numero | 4 x 12 px | `AmmoHud.BULLET_SIZE` |
| Color del trazo / del fogonazo | (1.35, 1.3, 1.1) / (1.6, 1.5, 1.2) | `ShotFx.COLOR_TRACER`, `COLOR_FLASH` |
| Seguir la caida entre dos posiciones recibidas | si la siguiente esta a menos de 16 px de esa caida | `LooseWeapon.Track.FALL_MAX_OFF` |

## Armas y golpe juntos (copia `merge1`, 2026-10-13)

Al juntar las armas con el golpe con impulso (seccion siguiente) hubo que decidir que hace un arma con lo nuevo:

| Que | Como queda | Donde |
|---|---|---|
| Brazo del arma | siempre el cercano: con un arma no se alternan brazos (ni de fuego ni espada ni lanza); al coger o soltar un arma la cuenta de brazos vuelve al cercano | `Stickman.is_striking_far`, `set_held_weapon`, `AttackController.reset_arm`; en el titere, la marca `ARMED` |
| Brillo de carga | no hay con un arma (las armas no se cargan); la marca `CHARGING` no viaja junto con `ARMED` | `Stickman.is_charging_punch`, `ChargeGlow`, `RagdollCodec.capture` |
| Disparar | no impulsa como un golpe (un arma de fuego no empieza ningun ataque); el empujon de la escopeta es otra cosa (`recoil_push`) | `Stickman._update_attack` |
| Espada: impulso | `lunge_speed` = **100 px/s** (jab 220, fuerte 380) | `data/attacks/sword_slash.tres` |
| Lanza: impulso | `lunge_speed` = **140 px/s** | `data/attacks/spear_thrust.tres` |
| Espada: animacion | pecho -14 / +12 grados, arco del brazo **24 grados** desde arriba (un tajo corto), brazo de compensacion 40, piernas en el aire 30 | mismos archivos |
| Lanza: animacion | pecho -10 / +12, sin arco (estocada recta), compensacion 30, piernas 30 | |
| Freno de borde y recorte del impulso hacia arriba en el aire | valen igual con espada y lanza (son del impulso, no del ataque) | `Stickman._apply_lunge` |

**Alcance medido** (`run_scene -Scenario melee_weapons -Extra 'reach-distance=N'`, distancia entre caderas, rival de
pie; semilla 1). El plan (tabla 5.7) pide lanza >= 1.5 x espada y `melee_weapons` lo prueba a 125 px (la espada no
llega, la lanza si): con la espada a 200 px/s la proporcion caia a 166/120 = 1.38, asi que se bajo el impulso de la
espada en vez de mover la prueba.

| Arma | Sin impulso | Espada 200 / lanza 140 (primer intento) | **Final: espada 100 / lanza 140** |
|---|---|---|---|
| Espada (alcance 90) | conecta a 96 px, no a 100 | conecta a 120, no a 122 | **conecta a 108 px, no a 109** (con 80 px/s: 104, no 106) |
| Lanza (alcance 140) | conecta a 148 px, no a 152 | conecta a 166, no a 168 | **conecta a 167 px, no a 168** |
| Lanza / espada | 1.54 | 1.38 | **1.55** |

Con 100 px/s la espada se queda 17 px corta de los 125 de la prueba y la lanza llega con 42 px de sobra.

Con un arco de 50 grados (primer intento) el brazo no llegaba a la linea del golpe en los 10 ticks de arranque de
la espada y el golpe daba con la espada aun levantada: por eso 24. Ademas, el arma en la mano se coloca ahora con
la pose que se DIBUJA (`Stickman.get_drawn_pose`): mientras la figura esta clavada por un golpe (hit-stop) el arma
seguia al cuerpo de verdad y, con el impulso, se salia de la mano hasta 90 px (captura
`.out/shots/scene_weapon_shot_s7_visual.png`: antes y despues).

### Armas en los mapas del catalogo (copia `merge1`)

`weapon_drops` semilla 5 suelta 12 armas sobre cada uno de los 11 mapas de datos (Bosque y Halloween): todas caen
donde dice `WeaponSpawner`, ninguna da errores, y algunas se quedan quietas sobre piezas que se mueven o
desaparecen (plataformas moviles y fantasma: no son piezas fijas del nivel), hasta 350 px por encima del suelo.
Un arma quieta esta congelada: sin mas, al irse la plataforma se quedaba **flotando** (comprobado quitando el
arreglo: "nivel 146: el arma 69 flota en (109.6, -189.0)"). Ahora el host mira cada `SUPPORT_CHECK_TICKS` = 12
ticks si cada arma quieta tiene mundo justo debajo (tres rayos, hasta `SUPPORT_PROBE` = 6 px por debajo de su
punto mas bajo) y, si no, la vuelve a soltar donde esta (`WEAPON_DROPPED` sin dueno ni marca): cae otra vez, en
todos los procesos. Medido en la semilla 5: 7 armas despertadas, ninguna mas de 12 ticks quieta sin apoyo (el
escenario admite 36). Vale tambien para un arma lanzada que se pose en una caja que luego se rompe.

## Golpe con impulso, freno de borde y animacion del golpe (copia `strike`, 2026-10-13)

> Tres cosas pedidas por Erick tras jugar el original (docs/ESTILO.md): que el golpe lance al que pega, que
> el golpe cargado se vea y que pegar tenga cuerpo. Nada de esto cambia danos, alcances de hitbox, tiempos
> de activacion ni cooldowns. Todo son campos de `AttackData` (`data/attacks/*.tres`) o constantes con nombre.

**Impulso** (`AttackData.lunge_speed`: jab 220, fuerte 380 px/s; `Stickman._apply_lunge`). De pie, avance
medido en suelo llano: jab ~37 px, fuerte ~66 px; alcance cadera a cadera contra un rival quieto, sin
apuntar (pasos de 4 px): jab 68 -> 88 px, fuerte 76 -> 116 px. En el aire va en la direccion entera del
apuntado, pero la parte hacia ARRIBA se queda en `Stickman.LUNGE_AIR_UP_SCALE` = 0.4 (decision de Erick,
2026-10-13). Apice de la cadera sobre el suelo: salto solo 201 px; salto + jab arriba en el apice 208; salto +
fuerte arriba cargando desde el despegue 253 (sin recorte, 376); lo mismo en diagonal de 45 grados 242; doble
salto en el apice 355.

**Freno de borde** (`Stickman.LUNGE_EDGE_BRAKE`, `LUNGE_SLIDE_SECONDS` 0.2, `LUNGE_EDGE_MARGIN` 12 px,
`LUNGE_EDGE_STEP` 6 px; `Balance.get_ground_run`). De pie, antes de dar el impulso se mira el suelo por
delante (el mismo barrido del suelo, desplazado) hasta el avance estimado + 12 px; si se acaba antes, el
impulso se recorta para que la cadera pare 12 px antes del borde. Medido desde 40 px del borde: jab avanza
25 px, fuerte 16, los dos siguen en la plataforma (sin freno, el fuerte caia desde 60 px). En el aire no
cuenta.

**Brillo de carga** (`ChargeGlow`, `StickmanView.set_charge_glow`): el brazo que golpea se aclara hacia el
blanco, sube su luz (entra en el glow global) y engorda; late. Mismo brillo en los 4 colores. En el
snapshot, el bit 7 `CHARGING` (ver PROTOCOL.md).

**Animacion del golpe** (grupo "Animacion del golpe" de `AttackData`; `AttackController.get_windup /
get_strike_blend / get_chest_extra / get_arm_line_offset_degrees`, `PoseLibrary.apply_counter_arm /
apply_air_legs / swap_arms`, `Stickman._drive_striking_arm`):

| Campo | Jab | Fuerte | Que hace |
|---|---|---|---|
| `windup_chest_degrees` | -16 | -34 | el pecho (y la cadera, 0.4 de eso) se echa atras al cargar, mas cuanto mas carga |
| `strike_chest_degrees` | 0 | 20 | pecho de mas al golpear y en el seguimiento |
| `swing_arc_degrees` | -40 | 70 | el brazo parte girado (+ arriba y por detras, - abajo) de la linea del golpe y se deshace en el arranque: en el primer tick activo esta sobre la linea |
| `counter_arm_degrees` | 36 | 60 | el otro brazo cuelga atras al cargar (-30) y se va mas atras al golpear |
| `air_leg_degrees` | 30 | 45 | en el aire las rodillas suben al cargar y al golpear una pierna se adelanta y la otra se va atras |
| `alternate_arms` | si | si | cada ataque que sale cambia el brazo del siguiente |

El jab lleva `strike_chest_degrees` a 0 a proposito: con 5 o mas, el escenario `punch` ve las pulsaciones a mas
de 1.5 px de la distancia fijada (el seguimiento del pecho mueve el centro de masas entre toques; medido 61.5-61.9
con 5-10, 61.2 con 0). El brazo que golpea no viaja por la red: el titere lo deduce de la pose
(`FxRig.is_pose_striking_far`: el puno del brazo de compensacion va siempre detras del hombro).
### Explosivas (6d): lanzacohetes, lanzagranadas y propulsor

**Todo a ojo, por afinar jugando.** Del plan salen la municion (3 y 5), el 16 % radial y la mecha de 1.5 s; del
original, que el propulsor trae 20 y hace poco dano. Lo demas (radios, velocidades, knockback, empuje) no estaba
en ningun sitio: son valores razonables puestos en `data/weapons/rocket_launcher.tres`, `grenade_launcher.tres` y
`thruster.tres` (el proyectil y su explosion van en el sub-recurso `projectile`, un `ProjectileData`).

| Que | Lanzacohetes | Lanzagranadas | Propulsor | Donde |
|---|---|---|---|---|
| Municion | 3 | 5 | 20 | `ammo` |
| Dano en el centro / en el borde | 16 % / 6 % | 16 % / 6 % | 2 % / 1 % | `damage`, `projectile.edge_damage` |
| Radio de la explosion / radio interior (dano entero) | 170 px / 36 px | 180 px / 36 px | 70 px / 20 px | `blast_radius`, `blast_inner_radius` |
| Knockback en el centro | bkb 85, kbg 125 | bkb 70, kbg 105 | bkb 10, kbg 15 | `base_knockback`, `knockback_growth` |
| Knockback que queda en el borde | 45 % | 45 % | 50 % | `edge_knockback_scale` |
| Cuanto "levanta" la explosion | 0.35 | 0.35 | 0.2 | `lift` |
| Velocidad del proyectil | 1300 px/s | 760 px/s | 1000 px/s | `speed` |
| Gravedad que nota | 0 (recto) | 1 (arco) | 0.15 | `gravity_scale` |
| Radio del proyectil | 5 px | 6 px | 4 px | `radius` |
| Mecha (explota solo, toque lo que toque antes) | 360 ticks (3 s) | **180 ticks (1.5 s)** | 150 ticks (1.25 s) en vuelo | `fuse_ticks` |
| Al tocar el mundo | explota | rebota: conserva 0.45 contra la superficie y 0.7 a lo largo | se pega | `contact`, `restitution`, `friction_keep` |
| Al tocar a un jugador (que no sea el tirador) | explota | lo atraviesa | se le pega | `hits_players` |
| Empuje pegado a un jugador | - | - | 800 px/s^2 durante 150 ticks (1.25 s); despues explota | `push_acceleration`, `push_ticks` |
| Cadencia | 120 ticks (1 s) | 60 ticks (0.5 s) | 14 ticks (0.117 s), automatica | `fire_cooldown_ticks`, `auto_fire` |
| Retroceso del brazo | 30 grados | 18 grados | 6 grados | `recoil_degrees` |
| Aguante que quita a una caja rompible (de 20) | 20 | 20 | 3 | `crate_damage` |
| Peso al caer del cielo (las demas armas: 1) | 0.5 | 0.7 | 0.7 | `spawn_weight` |
| Lanzada | 9 %, como una pistola | igual | igual | `throw_*` |

Como cae el dano con la distancia (`Explosion`): la distancia que cuenta es la del centro de la explosion al punto
mas cercano del cuerpo (centro de la cabeza, del pecho o de la cadera). Hasta el radio interior, el dano y el
knockback del centro; de ahi al borde bajan en linea recta; mas alla, nada. El dano se redondea a decimas.
Lanzacohetes: 16.0 % hasta 36 px, 11.2 % a 100 px, 6.6 % a 162 px, 6.0 % a 170 px, 0 a 171 px.

Knockback (`Knockback.compute` con los numeros ya rebajados por la distancia):

| Golpe | KB al 0 % | Velocidad de lanzamiento | Aturdimiento |
|---|---|---|---|
| Cohete, impacto directo (16 %) | 133 | 517 px/s | 0.88 s |
| Cohete, impacto directo con la victima al 60 % | 227 | 886 px/s | 1.2 s (el tope) |
| Cohete, en el borde (6 %) | 50 | 196 px/s | 0.33 s |
| Granada, en el centro (16 %) | 110 | 429 px/s | 0.73 s |
| Propulsor, su explosion (2 %) | 13 | no lanza (flinch) | 0.1 s |
| Para comparar: golpe fuerte (13 %) | 62 | 240 px/s | 0.41 s |

**Medido** (escenarios `rocket`, `grenade` y `thruster`, 3 semillas cada uno; la par es todo espejado):

| Medida | Valor | Umbral |
|---|---|---|
| Explosion en la cadera de la victima | 16.0 % exacto | exacto |
| A 8 px del borde (162 px) | 6.6 % | entre 6.0 y 7.0 %, y el dano exacto de la distancia que mide el host |
| 12 px mas alla del radio | 0 golpes, 0 % | 0 |
| Con una pared en medio / sin ella (100 px) | 0 % / 11.2 % | 0 / entre 10.8 y 11.7 % |
| Junto al tirador (60 px) | 14.2 %, golpe sin atacante | entre 13.8 y 14.7 % |
| Escudo hacia la explosion / de espaldas | `PARRIED`, 0 % / `HIT`, 11.2 % | exacto / la ventana de 100 px |
| Cohete, impacto directo | 16.0 % exacto (el host mide 8-9 px del punto de impacto al centro del pecho) | exacto |
| Cohete al suelo a 70 px de la victima | 12.2-12.3 % (85-86 px) | entre 9.5 y 13.9 % |
| **Salto con cohete** (disparar al suelo que se pisa) | la cadera del tirador sube **113.1 px**; recibe 15.0 % (la explosion queda a 49 px) | >= 60 px |
| Vuelo de un cohete a 204 px | 157 ms | - |
| **Mecha de la granada**, del disparo a la explosion | **180 ticks** en las 5 granadas de las 3 semillas; 1500 ms exactos en el evento | 180 +- 2 |
| Rebotes de una granada a ras de suelo | 3 (suelo, suelo, y echa a rodar) | >= 2 |
| Granada contra la victima | la atraviesa: pasa a 23-25 px de su cadera y no le hace nada | <= 30 px, 0 % |
| Granada soltada a 60 px de la victima | bota 3 veces en el sitio; 13.1-13.2 % (77 px) | entre 12.6 y 13.5 % |
| Granada hacia arriba | le explota a 102 px al tirador: 11.4 % | >= 8.1 % |
| Lo dibujado frente a la trayectoria anunciada, misma hora de red (un proceso) | cohetes y propulsores: 0.0-0.3 px; granadas: media 0.02, p95 0.00, **max 8.6 px** (el tick del rebote) | <= 16 px |
| Un propulsor a una victima que no se resiste | la arrastra **137-234 px** en 1.25 s y explota: 2.0 % | >= 100 px |
| Dos propulsores clavados por debajo | la levantan **290 px** (el host los quita cuando la ve 180 px arriba y sigue subiendo por inercia; enteros la subirian unos 800) | >= 150 px |
| Cuatro propulsores seguidos, a 150 px del borde | los cuatro pegados a la vez; la sacan del nivel (811 px antes del KO) y desaparecen con ella | pierde 1 vida, 0 explosiones |

**En red** (pares `host_shoots`, `client_shoots` y `lag` = `--net-sim=50,10,3` de cada escenario, y
`explosive_levels/crates`; dos corridas del 2026-10-13, la segunda dentro de `gate.ps1 -Only`). El %, la
municion y los registros de disparos, rebotes, pegados, finales y golpes salen iguales en los dos procesos en los
10 pares. Lo que se mide ademas:

| Medida | Host | Cliente | Cliente con mala red |
|---|---|---|---|
| Cohete: lo dibujado frente a la trayectoria anunciada, a la misma hora de red | 0.00 px (254 muestras) | 0.00 px (252-253) | 0.00 px (216) |
| Granada: lo mismo (1620 muestras por proceso) | media 0.02-0.03, p95 0.00, max 7.5-9.3 px | media 0.02-0.03, p95 0.00, max 8.4-8.9 px | media 0.04, p95 0.00, max 10.0 px |
| Rebotes que el cliente calculo antes de que llegara el aviso del host | - | 18 de 18, los 18 identicos (0.000 px, 0 ms) | 18 de 18, identicos |
| Lo que "se pasa" el proyectil dibujado mientras viaja el aviso de que acabo | 10.4 px (un tick de cohete) | 5.3-7.5 px | **86.2 px** (un cohete que da a un jugador: 66 ms a 1300 px/s) |
| Mecha de la granada, en ticks de cada proceso (umbral del host: 180 +- 2) | 179-181 (lo mas apartado: 180 180 180 179 179, con mala red) | 180-181 | 180-182 |
| Salto con cohete, lo que sube el tirador | 111.2-113.5 px | 111.0-113.2 px (lo ve como titere o lo simula) | 113.2 px |
| Un propulsor arrastra a la victima | 239-356 px | 259-265 px | 380-390 px |
| Dos propulsores por debajo la levantan (con la inercia de despues de quitarlos) | 290-375 px | 290-375 px | 291 px |
| Lo que se pasa un dardo dibujado antes de saberse pegado | 15-17 px | 20-21 px | 82 px |
| Granada sobre una caja que se rompe (`explosive_levels/crates`) | - | 4 tramos calculados: 3 identicos y **1 corregido** con el del host (la caida al romperse la caja: alli la caja deja de ser solida unos ms despues) | - |

El maximo de las granadas (7-10 px) es el tick del rebote: entre el instante exacto del choque y el tick en que
el proceso lo calcula, la granada se dibuja parada en el punto de choque (como mucho 1/120 s a 760 px/s = 6.3 px,
mas lo que ya traia). No es desacuerdo entre procesos: el host mide lo mismo contra su propia trayectoria.
El unico desacuerdo visible es el de la ultima fila con retraso: lo que solo decide el host (que un cohete toque
a un jugador) el cliente lo ve cuando llega el aviso, y hasta entonces el cohete sigue volando en su pantalla.

Cuentas de la trayectoria (`ProjectilePath`): pasos de 1/120 s contados desde el inicio de cada tramo; por
debajo de 90 px/s de rebote contra el suelo la granada ya no bota y rueda (`REST_SPEED`), frenandose a 4 /s
(`REST_DRAG`: recorre velocidad / 4 px); mira 4 px por debajo para saber si sigue apoyada (`SUPPORT_REACH`); 32
tramos como mucho (`MAX_LEGS`). Un cliente espera 500 ms a que el host confirme un choque que el ya ve
(`ProjectileAuthority.PREDICTION_WAIT_MS`).

Lo que se ve y se oye: el destello dura 0.18 s (un disco que nace al 22 % del radio y acaba al 42 %, color
(1.4, 1.28, 1.0) al 85 %, y un anillo de 3 px que llega al radio): `ProjectileFx.FLASH_*`, `COLOR_FLASH`,
`COLOR_RING`. Sonidos: ya no se reutilizan los de la pistola, los golpes ni el aterrizaje; cada lanzador, el
rebote y la explosion tienen los suyos (ver "Sonidos propios de armas, trampas y mecanicas", al final). El rebote
de la granada sigue sonando solo por encima de 150 px/s.

El empuje del propulsor frente al control del jugador: un jugador en el suelo que no hace nada frena con una
fuerza proporcional a su velocidad, asi que 800 px/s^2 lo arrastran (137-234 px segun hacia donde mire). Con
1600 px/s^2 (el primer valor probado) un solo propulsor lo sacaba del nivel desde 150 px del centro (812 px), y
uno solo por debajo lo levantaba unos 800 px: por eso se bajo a 800, que por debajo NO levanta (menos que la
gravedad, 980) y hacen falta dos.

## Sonidos propios de armas, trampas y mecanicas (copia `sfx`, 2026-10-14)

Antes, las 19 armas disparaban casi todas con `pistol_shot`, la explosion era `hit_heavy` (8 dB mas baja si era
pequena), el rebote de la granada era `land`, las cajas rompibles usaban `ui_move`/`ui_back` y el golpe de una
trampa sonaba como un punetazo (`hit_light`/`hit_heavy`). Ahora hay **38 sonidos nuevos**, todos generados por codigo
con `SfxSynth` (recetas en `SfxGuns` y `SfxTraps`; `SfxPlayer` los da de alta al arrancar, +160 ms de arranque
medidos en `sfx`, que ya tenia 73 ms para los 16 de siempre). **Nadie puede oirlos desde aqui: las cifras de abajo
son medidas (pico, duracion, espectro), no una opinion.** Los WAV quedan en `.out\sfx\` (los escribe la prueba
`test_sfx_export`) con un `LEEME.txt` que dice que es cada uno y cuando suena, y `tabla.txt` con estos numeros.
Dentro del juego se oyen tambien con `play.cmd --sfx-demo` (ahora pasa por los 54).

### Quien pide cada sonido

| Evento | Sonido | Donde se pide |
|---|---|---|
| Disparo de pistola | `pistol_shot` (el de siempre) | `WeaponAuthority._show_shot` |
| Disparo de revolver, Desert Eagle, M1, sniper | `shot_revolver`, `shot_deagle`, `shot_m1`, `shot_sniper` | `SfxGuns.get_shot_sound(arma)` desde `_show_shot` |
| Disparo de uzi, AK-47, M16 (cada bala de la rafaga), minigun | `shot_uzi`, `shot_ak`, `shot_m16`, `shot_minigun` | idem |
| Disparo de escopeta y escopeta militar (uno por cartucho, no por perdigon) | `shot_shotgun`, `shot_shotgun_military` | idem |
| Disparo de laser, bouncer, pistola dorada | `shot_laser`, `shot_bouncer`, `shot_gold` | idem |
| Cada rebote de una bala del bouncer | `bouncer_ping` (-4 dB, uno tras otro segun el recorrido, como mucho a 0.25 s) | `WeaponAuthority._show_path` |
| Explota la bala dorada | `explosion_small` | `WeaponAuthority._show_blast` |
| Sale un cohete / una granada / un propulsor | `rocket_launch` / `grenade_launch` / `thruster_launch` | `ProjectileAuthority._apply_fired` |
| Rebota una granada (por encima de 150 px/s) | `grenade_bounce` (-6 dB) | `_apply_bounce` |
| El propulsor se pega / se pega a un jugador | `thruster_stick` / ademas `thruster_push` (-4 dB, 40 ms despues) | `_apply_stuck` |
| Explota un cohete o una granada / un propulsor | `explosion_big` / `explosion_small` (radio < 100 px) | `_apply_end` |
| Ataque con espada / con lanza en la mano | `sword_swing` / `spear_thrust` (-3 dB) en lugar de `punch_whoosh` | `HitFeel._play_whoosh` |
| Recoger un arma / lanzarla | `weapon_pick` / `weapon_throw` | `WeaponAuthority._apply_picked` / `_apply_dropped` |
| Un arma suelta se queda quieta en el suelo | `weapon_drop` (-3 dB; en un cliente se retrasa hasta que su pantalla la ve llegar, 0.5 s como mucho) | `_apply_rest` |
| Gatillo sin municion | `pistol_click` (el de siempre) | `_step_trigger` |
| Un jugador toca pinchos / lava / sierra | `trap_spikes` / `trap_lava` / `trap_saw` (en lugar del golpe de puno) | `HitFeel._on_hit_confirmed` |
| Un jugador toca un laser o el laser barredor / el pendulo | `trap_laser_hit` / `trap_pendulum_hit` | idem |
| Paredes que aplastan: dan a alguien | siguen con `hit_heavy` (ya suenan al cerrarse) | idem |
| Un laser se enciende | `trap_laser_on` (-4 dB) | `TrapSfx` (una vez por rayo) |
| Las paredes acaban de cerrarse | `trap_crush` | `TrapSfx` |
| La plataforma fantasma empieza a avisar | `trap_ghost_warn` (-3 dB) | `TrapSfx` |
| La bola del pendulo pasa por abajo con un jugador a menos de 320 px | `trap_pendulum_whoosh` (-6 dB) | `TrapSfx` |
| Una caja rompible recibe un golpe / se rompe | `trap_crate_hit` (-3 dB) / `trap_crate_break` | `CrateAuthority._play_feedback` |

`TrapSfx` (hijo de `TrapAuthority`) mira cada tick de la ronda en que punto del ciclo esta cada laser, pared,
plataforma y pendulo (son funciones puras de la hora de la ronda, iguales en todos los procesos) y suena una sola
vez al cambiar; **no viaja nada por la red y no hay ningun mensaje nuevo**. Solo se oye lo que tiene un jugador a
menos de 1500 px (entero hasta 500 px y 15 dB mas bajo a 1500 px): un mapa con muchos laseres o paredes no suena
entero a la vez. Nada suena en bucle.

### Medidas (espectro con una FFT de la muestra entera; `SfxSpectrum`)

El centroide es la "altura" media de lo que suena. La banda de la musica es 70 Hz - 2 kHz (`MusicSynth`: senos puros,
nada por encima de 2 kHz). Los sonidos de siempre, para comparar: `pistol_shot` 70 ms, pico 0.50, centroide 410 Hz
(79 % por debajo de 200 Hz); `punch_whoosh` 170 ms, 0.56, 1305 Hz; `hit_light` 90 ms, 0.79, 533 Hz; `hit_heavy`
260 ms, 0.88, 202 Hz; `pistol_click` 30 ms, 0.30, 1587 Hz.

| Sonido | Duracion (ms) | Pico | Centroide (Hz) | < 200 Hz | 200 Hz - 2 kHz | > 2 kHz |
|---|---:|---:|---:|---:|---:|---:|
| `shot_revolver` | 100 | 0.50 | 957 | 41 % | 45 % | 14 % |
| `shot_deagle` | 145 | 0.60 | 841 | 62 % | 26 % | 12 % |
| `shot_m1` | 100 | 0.57 | 1341 | 46 % | 32 % | 22 % |
| `shot_sniper` | 320 | 0.63 | 647 | 70 % | 20 % | 11 % |
| `shot_uzi` | 42 | 0.30 | 2043 | 17 % | 48 % | 35 % |
| `shot_ak` | 52 | 0.30 | 1447 | 31 % | 47 % | 22 % |
| `shot_m16` | 44 | 0.27 | 2259 | 27 % | 33 % | 40 % |
| `shot_minigun` | 34 | 0.22 | 1676 | 37 % | 33 % | 30 % |
| `shot_shotgun` | 225 | 0.62 | 656 | 55 % | 37 % | 9 % |
| `shot_shotgun_military` | 172 | 0.60 | 335 | 78 % | 18 % | 4 % |
| `shot_laser` | 55 | 0.24 | 2228 | 16 % | 25 % | 59 % |
| `shot_bouncer` | 90 | 0.40 | 564 | 0 % | 100 % | 0 % |
| `bouncer_ping` | 110 | 0.20 | 1549 | 0 % | 98 % | 2 % |
| `shot_gold` | 170 | 0.50 | 1593 | 29 % | 9 % | 62 % |
| `rocket_launch` | 250 | 0.45 | 1357 | 11 % | 67 % | 21 % |
| `grenade_launch` | 95 | 0.45 | 267 | 11 % | 89 % | 0 % |
| `grenade_bounce` | 55 | 0.28 | 459 | 21 % | 77 % | 1 % |
| `thruster_launch` | 60 | 0.30 | 1157 | 22 % | 57 % | 21 % |
| `thruster_stick` | 100 | 0.38 | 1636 | 6 % | 75 % | 20 % |
| `thruster_push` | 200 | 0.22 | 2619 | 0 % | 47 % | 53 % |
| `explosion_big` | 570 | 0.85 | 536 | 56 % | 37 % | 7 % |
| `explosion_small` | 220 | 0.60 | 1001 | 46 % | 39 % | 15 % |
| `sword_swing` | 155 | 0.26 | 2350 | 0 % | 58 % | 41 % |
| `spear_thrust` | 100 | 0.29 | 1623 | 0 % | 70 % | 29 % |
| `weapon_pick` | 76 | 0.34 | 1756 | 0 % | 69 % | 31 % |
| `weapon_throw` | 85 | 0.34 | 1377 | 4 % | 76 % | 20 % |
| `weapon_drop` | 110 | 0.41 | 590 | 77 % | 14 % | 9 % |
| `trap_spikes` | 90 | 0.50 | 2067 | 45 % | 18 % | 37 % |
| `trap_lava` | 240 | 0.42 | 2639 | 36 % | 13 % | 51 % |
| `trap_saw` | 140 | 0.50 | 1134 | 31 % | 54 % | 15 % |
| `trap_laser_on` | 160 | 0.40 | 399 | 61 % | 38 % | 2 % |
| `trap_laser_hit` | 90 | 0.45 | 1629 | 1 % | 77 % | 22 % |
| `trap_crate_hit` | 60 | 0.40 | 315 | 42 % | 55 % | 2 % |
| `trap_crate_break` | 188 | 0.50 | 535 | 83 % | 9 % | 8 % |
| `trap_crush` | 220 | 0.65 | 402 | 62 % | 35 % | 3 % |
| `trap_pendulum_whoosh` | 200 | 0.22 | 546 | 36 % | 60 % | 4 % |
| `trap_pendulum_hit` | 100 | 0.50 | 526 | 75 % | 17 % | 8 % |
| `trap_ghost_warn` | 220 | 0.26 | 696 | 0 % | 100 % | 0 % |

### Familias: que se distingue de que (prueba `test_sfx_world`)

Medias por familia. La prueba exige que dos familias cualesquiera se separen al menos 0.3 en
`|ln centroide| + |ln duracion| + |cambio del reparto < 200 Hz| + |cambio del reparto > 2 kHz|`.

| Familia | Centroide (Hz) | Duracion (ms) | > 2 kHz | Fuera de la banda de la musica |
|---|---:|---:|---:|---:|
| pistola (`pistol_shot`, `shot_revolver`) | 683 | 85 | 10 % | 12 % |
| pesadas (Desert Eagle, M1, sniper) | 943 | 188 | 15 % | 20 % |
| automaticas (uzi, AK, M16, minigun) | 1856 | 43 | 32 % | 34 % |
| escopetas | 495 | 199 | 6 % | 23 % |
| laser | 2228 | 55 | 59 % | 74 % |
| bouncer | 564 | 90 | 0 % | 0 % |
| pistola dorada | 1593 | 170 | 62 % | 62 % |
| lanzadores (salidas) | 927 | 135 | 14 % | 15 % |
| explosiones | 768 | 395 | 11 % | 20 % |
| cuerpo a cuerpo | 2132 | 128 | 39 % | 39 % |
| manejo del arma | 1241 | 90 | 20 % | 20 % |
| golpes de trampa (pinchos, sierra, laser, pendulo) | 1339 | 105 | 21 % | 21 % |

La pareja mas cercana es manejo del arma / golpes de trampa (distancia 0.34): tienen un tono parecido pero el manejo
es un clic o un soplido flojo (pico 0.34) y el golpe de trampa lleva golpe grave y pico 0.5. Lo demas se separa mas.
Ademas la prueba exige: las escopetas son las mas graves de las de fuego; el laser es el mas agudo con un 10 % de
holgura; la dorada pasa de 2 kHz en mas de la mitad de su energia; el bouncer es un tono limpio; las automaticas
duran 55 ms o menos; las pesadas, el doble que ellas, y la sniper tiene cola de 250 ms o mas; la explosion grande
dura 400 ms o mas, el doble que la pequena, y es mas grave.

### Que no moleste (lo que se repite mucho)

| Que | Valor |
|---|---|
| Picos por categoria | automaticas 0.30 (minigun 0.22), laser 0.24, bouncer 0.40, ping 0.20, pesadas 0.6, escopetas 0.62, explosion grande 0.85 y pequena 0.60, espada y lanza 0.26-0.29, manejo 0.34-0.41, trampas 0.22-0.65. Ninguno pasa de 0.88 (un golpe fuerte) |
| Duracion de las automaticas | 34-52 ms (laser 55 ms) |
| Racha de 1 s mezclada sin recortar (`SfxSpectrum.mix_repeated`) | minigun a 30/s: pico 0.22; laser a 20/s: 0.24; uzi a 10/s: 0.30; AK a 7/s: 0.30; propulsor a 8/s: 0.30. Todo por debajo del golpe fuerte (0.88) y del tope de 0.9 |
| Limite de voces | `SfxPlayer.MAX_SAME_SOUND` = 3: el cuarto disparo del mismo sonido corta al mas antiguo de los suyos y no se come las voces de los golpes. 3 copias de cualquiera de los que se repiten no pasan de 0.9 (0.3 x 3) |
| Energia fuera de la banda de la musica (> 2 kHz) | las 4 automaticas, entre un 22 % y un 40 % por encima de 2 kHz (prueba: al menos un 15 %); laser 59 %; empuje del propulsor 53 % |
| Estridencia | ningun sonido que se repite pasa de 2.7 kHz de centroide (prueba); el mas agudo, el empuje del propulsor, 2.6 kHz |
| Clic | todos empiezan y acaban en silencio: primera muestra < 0.01, primer y ultimo milisegundo por debajo del 5 % del pico (prueba) |
| Determinismo | misma semilla, mismos bytes; la semilla solo cambia los que llevan ruido (prueba) |

### Lo que se probo y no se quedo

- **Primera version**: el golpe grave de cada sonido (un seno que cae) llevaba la mayor parte de la energia (el 54 % de la
  uzi por debajo de 200 Hz, el 88 % del Desert Eagle) y el chasquido de ruido quedaba flojo: en un altavoz de portatil
  los graves casi no salen y habrian sonado a un "tic" sin cuerpo. Se subio el chasquido (x2 o x3 en las pesadas y
  las escopetas) y se bajo el golpe grave; la uzi paso a un 17 % por debajo de 200 Hz y a un 35 % por encima de 2 kHz.
- **M16 y espada** salieron demasiado brillantes (centroide 3.2 y 2.9 kHz); se les bajo el filtro hasta 2.3 y 2.4 kHz.
- **Escopeta** no era mas grave que la sniper (1009 Hz contra 941): se bajo el filtro del ruido y se subio la cola oscura
  (656 Hz); la militar quedo en 335 Hz.
- **Explosion grande** salio con centroide de 1 kHz (un "crash" mas que un estampido); se bajo a 536 Hz.

### Lo que NO se ha podido comprobar

- **Como suenan.** Nadie ha oido ninguno. Se ha medido que no saturan, no hacen clic, duran lo debido, se separan por
  tono y duracion y no pasan del volumen de un golpe; si "suenan bien" lo tiene que decir Erick con los WAV de
  `.out\sfx\` o con `play.cmd --sfx-demo`. Lo primero que se retocaria oyendolos: lo brillante de `shot_m16`,
  `shot_laser` y `sword_swing`; si el siseo de `thruster_push` y el "tsk" de `trap_spikes` se hacen pesados; si los
  graves de `trap_crush` y `trap_laser_on` se oyen en un altavoz pequeno; el volumen relativo de la explosion grande
  frente a la musica (la musica va a 0.26-0.30 de pico).
- Que varios sonidos fuertes a la vez no saturen el bus Master: el mezclador del motor suma las voces sin limitar. Con
  12 voces y picos de hasta 0.85 podria pasar de 1.0 si suenan varios fuertes a la vez (explosion + golpe + disparo); es
  igual que antes de esta tanda (el golpe fuerte ya iba a 0.88) y no se ha tocado el bus.

## Cuerpo como el original (sub-fase P6a, 2026-10-24)

> Pedido de Erick: las animaciones se veian "planas" frente a *Stick Fight*. Se grabo el original (50 s, 1080p, solo
> para medir, fuera del repo) y se comparo fotograma a fotograma; Gemini vio los dos videos. Lo que si se ve en el
> original: de pie va recto e inmovil; en el aire el cuerpo gira libre; el punetazo lanza todo el cuerpo casi en
> horizontal; al aterrizar cede hondo; un golpe fuerte lo deja como un muneco de trapo que da vueltas. Se mide con el
> escenario `body_feel` (M1, semillas 1 y 2). `motion` invierte sus tres umbrales de reposo (OK de Erick).

### Que cambia

- **Reposo**: `pose_idle` recta (rodillas a 0, piernas casi juntas; los brazos, como antes, algo adelantados:
  colgando rectos, en una rafaga de jabs el brazo tardaba mas en llegar y el titere en red lo mostraba desviado), sin agacharse (`idle_crouch` 0),
  respiracion de 0.4 px y sin balanceo. De pie y recto el cuerpo se agarra mas al suelo: un propulsor solo arrastraba
  73 px a una victima quieta (`thruster`, min 100). Abrir las piernas o doblar las rodillas lo arreglaba pero rompia
  `oneway_stack` y `jelly`; se subio el empuje del propulsor de 800 a 950 px/s^2 (sigue por debajo de la gravedad, 980:
  uno solo por debajo no levanta a nadie). Cabeza y brazos van firmes (`idle_calm_zeta` 1.0), pero solo tras 60 ticks quieto y en rampa
  de 60: al frenar los brazos aun se bambolean (cuerpos de gelatina, `jelly`).
- **Aire**: sin atacar, cargar ni bloquear, la fuerza de mantenerse derecho (cadera, pecho y muslos) queda al 10 %
  (`air_upright_strength`). Al tocar suelo o atacar vuelve en rampa de 18 ticks. Blandura de base en el aire 0.55.
- **Aterrizaje**: la cadera se sostiene hasta 14 px mas abajo (antes 5) y se deshace en 50 ticks (antes 28); el pecho
  se inclina 24 grados. Con 38 ticks la cadera rebotaba 5.5 px despues de recuperarse (max 5 en `motion`); con 50, 3.2.
- **Punetazo**: `strike_chest_degrees` 50 en el golpe fuerte (antes 20): es el que lanza todo el cuerpo. El jab sigue
  en 0: con 25 o 12 grados, en una rafaga de jabs rapidos el cuerpo aun volvia del anterior y el titere en red mostraba
  el brazo hasta 43 grados desviado (`attack_smoke/basic`, max 30; antes de P6a ya iba a 18-27, y asi sigue). La
  cadera sigue el 60 % (`STYLE_HIP_FOLLOW`, antes 40 %) y el brazo apuntado descuenta esa inclinacion de la cadera
  (`PoseLibrary.punch_aimed`): sin eso el golpe fuerte apuntado se desviaba hasta 30 grados.
- **Lanzamiento**: todo el cuerpo gira como una pieza alrededor del centro de masas (el centro sale igual) con
  `knockback_spin` 10 rad/s desde 1000 px/s y en proporcion por debajo (minimo 40 %); el torso gira 6 rad/s mas, brazos
  y piernas otros 6 al reves y el brazo y el muslo de un lado se abren 14 rad/s hacia un lado y los del otro al reves
  (salen despatarrados). Un lanzamiento que deja flojo del todo da 60 ticks de peso muerto (todos los musculos a 0),
  dejando siempre 30 ticks de aturdimiento normal antes de levantarse; mientras se levanta, cabeza y brazos van con zeta
  1.0 (`recover_hold_zeta`).
- **Cambios de pose** en 4 ticks (antes 8).

### Medido (`body_feel`, las dos semillas igual)

| Medida | Antes | Ahora | Umbral |
|---|---|---|---|
| Reposo: lo que sube y baja la cadera | 2.15 px | 0.0 px | <= 1 |
| Salto corriendo: inclinacion maxima del pecho | 24.5 grados | 32 grados | >= 30 |
| Aterrizaje: lo que baja la cadera | 17.1 px | 25.6 px | 22-32 |
| Aterrizaje: ticks hasta volver a su altura | 31 | 32 | <= 120 |
| Golpe fuerte en lo alto del salto: giro hasta tocar suelo | 20 grados (golpe flojo) | 419 grados | >= 180 |
| Golpe fuerte en horizontal: inclinacion del pecho | 47 grados | 77 grados | >= 65 |
| Jab: inclinacion del pecho (dato) | 16 grados | 29 grados | - |
| Golpe fuerte recibido: ticks de peso muerto | 0 | 60 | >= 60 |

El plan decia aterrizaje 12-18 px y punetazo >= 35 grados, pero ya se cumplian antes del cambio (las piernas tambien
ceden al caer): se endurecieron para que midan algo. El giro tras el golpe en el aire se mide con un golpe fuerte
(950 px/s): con el giro proporcional a la fuerza, uno flojo gira poco, como en el original.

### Lo que costo y como quedo

- `jelly` pedia que al levantarse ningun cuerpo acelerase mas de 150 px/s en 30 ticks. Con el giro entero y el peso
  muerto el cuerpo caia de cualquier manera y el antebrazo daba un latigazo (158-244 px/s). Se arreglo sin tocar el
  umbral: giro proporcional al golpe, 30 ticks de aturdimiento normal tras el peso muerto y cabeza y brazos
  amortiguados al levantarse. Ahora 0-68 px/s.
- `jelly` pide tambien que en el vuelo las articulaciones cambien 0.25 rad de media: un muneco sin musculos que gira
  entero no se deforma. Por eso el torso gira mas que el resto y los miembros se abren (0.27-0.62 rad).
- Las trampas (golpes sin atacante) no hacen girar el cuerpo entero: con el giro, la victima de los pinchos volvia a caer
  sobre ellos y se llevaba golpes de mas, y la sierra pasaba a otra hora (`trap_spikes`, `trap_saw`). Siguen como antes
  de P6a (solo gira el torso); los golpes de jugadores y armas si giran el cuerpo entero.
- El retroceso de las armas usa el mismo lanzamiento sin aturdimiento: con el giro entero, el que disparaba la escopeta
  daba vueltas y se caia del nivel (`guns`). Un empujon que no aturde sale recto, solo con el giro del torso, como antes.
- Contra el suelo a 2600 px/s (`knockback`, `air_slam_2600`) las articulaciones se separaban 6.64 px (max 6; antes de
  P6a ya iba a 5.8). El retraso y la apertura de los miembros bajan en linea desde 1000 px/s hasta el 25 % a 2600.
- `punch` recolocaba al rival 8 ticks antes de cada golpe; el atacante sigue volviendo de la inclinacion del golpe
  anterior y su centro se movia ~2 px en ese tiempo (tolerancia 1.5). Se recoloca 3 ticks antes (`ALIGN_LEAD`).

## Efectos de golpe como el original (sub-fase P6b, 2026-10-24)

> En el video del original cada golpe deja un arco blanco curvo y los golpeados sueltan manchas de su color. Solo
> dibujo: nada viaja por la red ni toca la fisica. Se mide con `strike_fx` (M1).

- **Media luna del golpe** (`StrikeTrail`, bajo World/Fx): mientras el hitbox esta encendido se dibuja un arco blanco
  alrededor del hombro que acaba en el puno, de 80 grados por detras de el, 12 px de grueso en el centro y fino en las
  puntas; se apaga en 12 ticks (0.1 s) al acabar el golpe. En un titere sale en la ventana de golpe deducida de su
  marca ATTACKING (ticks 8 a 15). Blanco con algo de HDR (1.15) para que el glow lo recoja sin emborronar. La primera
  version seguia el recorrido del puno, que en un punetazo es corto y recto: quedaba una rayita pegada al brazo.
- **Manchas** (`FxParticles.KIND_SPLAT`): 7 ovalos del color de la victima por rafaga, en abanico hacia donde va el
  golpe y algo hacia arriba, con gravedad (900 px/s^2), de 5-8 px a la mitad, estirados a lo largo de su velocidad;
  viven 1-1.4 s. Una rafaga por golpe flojo, dos por golpe fuerte (HitFeel) y una en cada KO (FxRig). Sin rebote en el
  suelo (haria falta mirar la fisica). Cuatro KO con sus manchas a la vez caben en el tope de 160.
- El humo blanco del ataque se queda (decision de Erick en `docs/ESTILO.md`).

## Trampas que castigan (sub-fase P7, 2026-10-24)

> Pedido de Erick: las trampas castigaban muy poco frente al original. Decisión en `docs/DECISIONS.md` (ADR-010b).

| Trampa | Antes | Ahora |
|---|---|---|
| Lava | 12 %, rebote recto hacia arriba | mata |
| Láser y láser de barrido | 10 % por toque | matan |
| Paredes que aplastan | 30 % y hacia arriba | matan (con aviso: dientes rojos que tiemblan y hueco en rojo) |
| Pinchos | 15 %, bkb 60, kbg 60 | 35 %, bkb 60, kbg 60 |
| Sierra | 14 %, bkb 70, kbg 80 | 30 %, bkb 70, kbg 60 |
| Bola de pinchos | 20 %, bkb 110, kbg 100 | 40 %, bkb 60, kbg 50 |

- **Cuánto lanzan las que no matan** (`test_trap_lethal`): se comparan con el golpe fuerte al 120 %, que ya saca del
  nivel a un rival en el centro (4e). Pinchos, sierra y bola, con la víctima al 80 %, lanzan al menos eso; al 30 %,
  menos. Con los números de antes la sierra y la bola mataban ya al 30 %, por eso bajan su crecimiento.
- El propio daño ya sube el lanzamiento (entra en la fórmula), así que los pinchos no necesitan más.
- Los escenarios de lava, láser, láser de barrido y paredes se reescribieron: ahora comprueban un KO por trampa
  (`TrapScenario.lethal_touch`, `trap_kos`), sin golpes ni %, y lo mismo en el host y el cliente.

## Guardianes con fases y más castigo (sub-fase P8a, 2026-10-25)

> Pedido de Erick: jefes con más ataques con aviso, más vistosos, más castigo y fases según el tiempo. Decisión en
> `docs/DECISIONS.md` (ADR-010c). Los ataques nuevos van en P8b.

| Guardian | Antes | Ahora (daño, bkb, kbg, ángulo) |
|---|---|---|
| Portero (onda) | 16 %, 100, 90, 70° | 30 %, 10, 125, 70° (140 desde P8b) |
| Armadura (espada) | 14 %, 90, 85, 35° | 26 %, 10, 120, 35° |
| Bufón (bomba) | 12 %, 110, 80, 80° | 25 %, 10, 185, 80° |
| Trono (aplastar) | 15 %, 120, 80, 55° | 28 %, 10, 110, 55° |

- **Por qué no vale la referencia de P7** (golpe fuerte al 120 %): saca de la plataforma de 1200 px de `level_test`
  porque la víctima resbala por el borde. Los mapas de Jefes tienen 2080 px de suelo firme (de -1040 a 1040) y la
  zona de muerte a ±1640 y 1170 px por encima. Medido con los números de la primera tabla de esta sub-fase (bkb
  90-105, kbg 45-55): al 90 % el Portero solo subía a 923 px y no salía. Ahora se mide en tiro parabólico (de pie en el
  centro): sale si sube más de 1114 px o cae más allá del borde del suelo. Al 90 % se pasa un 28-34 %; al 30 % se
  queda en el 37-39 % de lo que hace falta (`test_boss_stages`). Base casi nula y mucho crecimiento: al 0 % lanzan
  como antes (KB 94-131).
- **Aturdimiento:** `MechBoss.get_max_hitstun_ticks` = 0 (la fórmula, hasta 1,2 s). Con el tope de las trampas
  (36 ticks) la víctima de la Armadura (35°) recuperaba el control a los 0,3 s, frenaba en el aire y se quedaba en
  954 px. Con la fórmula sale por el borde.
- **Medido en `boss_stages`** (golpe de verdad en la fase 3, un guardian por semilla): al 0 % deja 25-30 %; al 30 %
  aterriza a 555-701 px del centro; al 90 % sale del nivel (más allá de 1040 px o por arriba) en menos de 240 ticks, y
  el árbitro cuenta el KO 241-421 ticks después del golpe (lo que tarda en caer a la zona de muerte).
- **Espada de la Armadura:** vuela a 90 px del suelo (antes 130). A 130 pasaba por encima de la cabeza de un
  stickman de pie (la cabeza llega a ~118 px) y no daba a nadie; el escenario nuevo lo destapó. Se esquiva saltando
  o tumbado.
- **Fases:** `STAGE_PACE` 1 / 0,85 / 0,7. Con `period_ms` 4000, en la fase 3 (2800 ms) todo cabe: la espada vuelve a
  la mano a los 2780 ms y la última bomba del Bufón acaba justo a los 2800. Avisos: Portero 800 ms, Armadura 700,
  Trono 900 y Bufón 900 (el vuelo de la bomba), en todas las fases.

## El golpe con todo el cuerpo (sub-fase P6c, 2026-10-25)

> Pedido de Erick tras comparar en video su juego con *Stick Fight*: el puñetazo no arrastraba el cuerpo.
> En el original (15 fps) cada golpe, también el flojo, tumba el cuerpo ~70° en 2 fotogramas (0.133 s =
> 16 ticks), abre las piernas (~la mitad de la altura) y vuelve derecho en ~0.3 s. Se mide con
> `punch_body` (M1, semillas 1 y 2).

| Medida (`punch_body`) | Antes | Ahora | Umbral |
|---|---|---|---|
| Jab: inclinación máxima del pecho | 16-17.5° | ~73° | >= 55° |
| Jab: tick en que pasa de 55° | nunca | 14-15 | <= 16 (el plan decía 12, mal redondeado; OK de Erick) |
| Jab: inclinación 36 ticks después de acabar | 0.3-0.9° | ~3° | <= 15° |
| Pies separados al golpear (parte de la altura, 110 px) | 0.05-0.06 | 0.45-0.56 | >= 0.35 |
| Golpe fuerte: inclinación máxima | 77.6° | ~85° | >= 75° |
| 10 jabs seguidos: ticks sin suelo / de pie 60 ticks después | 0 / sí | 0 / sí | 0 / sí |

Qué cambia y por qué:

- **Jab** (`data/attacks/jab.tres`): `strike_chest_degrees` 0 → 48 y `windup_chest_degrees` -16 → -4 (sin
  echarse atrás antes de tumbarse). P6a lo había dejado en 0 porque el brazo, que iba respecto al pecho, se
  torcía; ahora el brazo lo lleva Stickman (abajo).
- **La inclinación llega antes** (`AttackController.get_lean_blend`, `LEAN_RAMP_RATIO` 0.5): entera a mitad
  del arranque, mientras el brazo aún sale. Apuntando, en el arranque el pecho ya no se queda en la pose de
  cargar (-5°): sin eso el jab apuntado iba 20° por detrás.
- **Pecho y cadera más rápidos al golpear** (`attack_lean_speed` 2.0, `PoseLibrary.LEAN_SEGMENTS`). Con 3-4
  pasaba de 55° en 11-12 ticks, pero la cadera subía 6 px y el atacante dejaba el suelo en `punch` (near,
  semilla 2: 19 ticks). Con 2.0 no sube: de ahí los 16 ticks. Un empujón mayor al empezar
  (`LUNGE_LEAN_RATIO` 1.2-2.0) movía la cadera hacia atrás y el puño no llegaba: se quedó en 0.35.
- **Zancada** (`PUNCH_STRIKE`, solo de pie y quieto): muslo de delante +35° con la rodilla a -30°, el de atrás
  -35° con -5°. Bajar la cadera con las piernas abiertas (`height_offset`) la hacía rebotar más: descartado.
- **El brazo que golpea lo lleva Stickman también sin apuntar** (`get_arm_bend_degrees` da `STRIKE_BEND` en
  la pose de golpe). En "adelante", el brazo y el pecho giran al revés: con el pecho tumbado L grados, un brazo
  que va respecto al pecho queda L grados más abajo. Compensarlo en la pose no bastaba: el brazo que había
  hecho de contrapeso tenía que dar media vuelta y los músculos no llegaban (en `punch`, puños de -20 a 27 px).
  Llevado por Stickman, todos los jabs llegan a ~40 px del hombro.
- **El brazo apunta a un punto de la línea de apuntado** (`STRIKE_TARGET_DISTANCE` 70 px desde el origen),
  no en paralelo: al tumbarse el hombro baja y el puño salía 25-26° hacia abajo (`aim_punch`, máximo 25).
- **El brazo de contrapeso suma la inclinación de más del pecho** (`apply_pose`): va respecto al pecho, y con
  el pecho tumbado 70° acababa apuntando atrás y arriba. En la ráfaga de red (`attack_smoke/basic`, jabs cada
  40 ticks) ese brazo daba el golpe siguiente y tenía que dar casi una vuelta: la bocanada del títere salía a
  76° (máximo 30). Ahora, como mucho 18°.
- **Cargando, el contrapeso va con los músculos del golpe** (`get_muscle_scales`, solo en la pose de carga): el
  brazo que acababa de golpear seguía balanceándose delante y el títere no sabía cuál iba a golpear
  (`test_a_pose_tells_which_arm_strikes`: margen 0.6 px de 8). Ahora 25, 16 y 14 px (antes de P6c, 22, 12 y
  17). También al golpear lo dejaba muy atrás para el golpe siguiente: por eso solo al cargar.
- **`punch` (4c) mide de otra forma, con los mismos números** (OK de Erick): el puño se mide desde el hombro
  (lo que se estira el brazo; desde la cadera, que se mueve con la inclinación, ya no medía el brazo) y el
  rival se recoloca 1 tick antes de cada pulsación (eran 3; el atacante aún se movía 1.5-1.9 px al volver de
  la inclinación).

## Correr como el original (sub-fase P6d, 2026-10-25)

> Erick, al probar P6c: "solamente el hecho de correr es totalmente diferente al original". En su video
> (`.out\agent\comparacion.mkv`, 10 fps) el muñeco del original corre muy inclinado (30-45°, picos de
> 45-60), con zancadas largas (los pies a más de la mitad de su altura), los brazos abiertos y un rastro de
> polvo detrás. La velocidad se parece (~3 alturas/s frente a 3,8): no se toca. Se mide con `run_body`
> (M1, semillas 1 y 2) y `test_run_body.gd`.

| Medida (`run_body`, corriendo a fondo) | Antes | Ahora | Umbral |
|---|---|---|---|
| Inclinación media del pecho | 23,7° | 40,8° | >= 30° |
| Inclinación máxima del pecho | 24,7° | 43,1° | (motion: <= 57°) |
| Pies separados (parte de la altura, 110 px) | 0,33 | 0,66 | >= 0,5 |
| Ticks pisando el suelo | 100 % | 100 % | >= 95 % |
| Al soltar: ticks hasta quedarse parado y derecho | 19 | 22 | <= 90 |
| Polvo corriendo a fondo (`test_run_body`) | 0 | ~4/s | >= 3/s; quieto y en el aire, 0 |

- **Pose** (`PoseLibrary.run` y `data/stickman_config.tres`): `run_lean_max` 24 → 42; cadera 6 → 18° (con
  los muslos a ±50 y la cadera a 12 el muslo de delante pasaba del límite de la articulación, 35°);
  muslos ±38 → ±50; brazos ±30 → ±55.
- **Topes que subieron** (OK de Erick, "lo que logre que se vea más parecido al original"): `motion`
  y `run` admitían 34° de inclinación máxima corriendo (ahora 57°; en `run`, que cuenta también el
  arranque, llega a 48°) y `StickmanConfig.MAX_LEAN_DEG` era 30 (ahora 50).
- **Polvo al correr** (`FxRig`, `AUTO_RUN`): una bocanada pequeña (la del aterrizaje) hacia atrás cada
  100 px recorridos por el suelo a 250 px/s o más. A pasos, no un chorro. También en los títeres (su marca
  GROUNDED y lo que se mueven): no viaja nada por la red. `docs/ESTILO.md` decía "nada continuo": sigue sin
  haber emisión continua, pero correr ya levanta polvo (cambia esa regla). `fx_showcase` cuenta este polvo
  aparte; con todo, como mucho 41 partículas vivas a la vez.
- Probado y descartado: la cabeza más derecha (`run_head_level` 0,6): casi no se nota.

## Ataque nuevo de los guardianes (sub-fase P8b, 2026-10-25)

> Decisión en `docs/DECISIONS.md` (ADR-010d). Se mide con `test_boss_attacks.gd` y `boss_attacks` (M1 con los
> cuatro guardianes y el caso de red `boss_attacks/lethal_client`).

| Guardián | Ataque nuevo | Tiempos (fracción de la vuelta / ms) | Medidas |
|---|---|---|---|
| Portero | lluvia de rocas | caen al 0,55; aviso 900; caída visible 450; pegan 220 | 3 rocas de 70 px, a -0,78 / -0,40 / +0,58 de media zona (al revés cada dos vueltas) |
| Armadura | tajo bajo | el mismo vuelo de la espada (sale al 0,35, 1800) | a 22 px del suelo (la de siempre, a 90) |
| Bufón | bomba gigante | sale al 0,3; vuela 900; explota 260 | radio 190 (el doble), a 0,45 de media zona, a un lado y al otro cada dos vueltas |
| Trono | rayo de los ojos | sale al 0,5; aviso 900; dura 300 | a 80 px del suelo, 34 de grueso, del borde del trono al de la zona |

- En la fase 3 (vuelta de 2800 ms) todo cabe: las rocas acaban a los 1760, el rayo a los 1700, la bomba gigante
  a los 2000 y la espada a los 2780. Ningún ataque se corta al cambiar de fase.
- **Medido en `boss_attacks`:** el ataque nuevo en la fase 2 deja 30 / 26 / 25 / 28 % (los mismos números que el de
  siempre); en la fase 3 mata con el escudo levantado (en red, el KO llega 19-25 ms después de que pega); el de
  siempre en la fase 3 sigue dejando 25-30 % sin matar.
- **Portero, `knockback_growth` 125 → 140:** `boss_stages` (P8a) mide ahora solo el ataque de siempre y le tocó
  recibir la onda pegado al gigante (x = -100): al 90 % se quedaba a 20 px del borde del suelo. Con 140 sale; con
  160 lanzaba tan lejos al 0 % que `boss` (L7) no llegaba a su paso siguiente. Al 30 % sigue sin sacar del nivel.
- `boss_stages` busca solo el ataque de siempre (el nuevo lo mide `boss_attacks`) y `test_boss_stages` mide el
  ritmo de cada ataque cada dos vueltas desde la fase 2.

## Agacharse con abajo (sub-fase P9, 2026-10-25)

> Pedido de Erick (lista de P6a): "agacharse o tumbarse con abajo". Se mide con `crouch_body` (M1, semillas 1 y
> 2) y `test_crouch.gd`.

- **Cuándo:** en el suelo, sin moverse (sin mando a los lados) y con el mando hacia abajo pasado
  `crouch_threshold` (0,5) durante `crouch_delay_ticks` (15, 0,125 s). Corriendo, en el aire o aturdido, no.
  Abajo + salto sigue siendo bajar de una plataforma atravesable: el retardo es para que ese gesto no agache
  (sin él, `oneway_stack` tardaba 117 ticks en quedar de pie abajo, máximo 115).
- **Cómo:** `PoseLibrary.CROUCH` (rodillas muy dobladas, torso a 60° y guardia) y la cadera `crouch_drop` (32 px)
  por debajo de su altura de pie (`Balance.height_offset`). `StickmanConfig` lo valida (como mucho 40 px). Un
  ataque de pie sigue poniendo sus piernas (se levanta para pegar).
- **Medido:** desde que empieza a agacharse, la cadera baja 18 px en 25 ticks; lo más alto del cuerpo, a 64,3 px del suelo (el tajo alto de la
  Armadura va de 77 a 103: le pasa por encima); se mueve 2,45 px agachado; vuelve a su altura en 27 ticks; abajo +
  salto atraviesa la plataforma (en 54-65 ticks; se pide solo que la atraviese, en 120 como mucho).
- **Umbral corregido antes del primer gate:** el plan pedía bajar 18 px en 20 ticks, pero cayendo libre ya cuesta 23
  (½·g·t²); queda en 30 ticks (0,25 s).
- La pantalla de controles (`controls_screen`) dice ya "Agacharse: abajo". En la línea de ayuda de prueba de arriba
  no cabe (`ui_style`: se salía 7 px de la pantalla).

## Partidas encadenadas (sub-fase P10, 2026-10-26)

> Decisión en `docs/DECISIONS.md` (ADR-011). Se mide con `chained_matches` (M1, semillas 1 y 2) y
> `test_chained_matches.gd`.

- **Medido:** al cerrar la partida (con `match_end_ms` a 1 s) la siguiente empieza en otro nivel (0 → 1) sin pasar por
  la sala; el jugador que quedó en el punto más a la izquierda aparece en el de más a la izquierda del nivel nuevo y el
  de la derecha en el de más a la derecha (a 1,5 px de su punto); "Salir al lobby" vuelve a la sala y allí se queda
  (360 ticks sin encadenar).
- **Sitio llevado:** la x de cada jugador como parte (0..1) de `Level.get_bounds()` del nivel anterior; en el nuevo, el
  punto de aparición libre más cerca de esa parte. Quien estaba fuera (eliminado) aparece como siempre.
- Un archivo `test_match_chain.gd` ya existía (la cadena de Markov de la teoría de decisiones): las pruebas de P10 van
  en `test_chained_matches.gd` y el escenario es `chained_matches`.

## Arte del Bosque (sub-fase 10a, 2026-10-27)

> Se mide con `woods_art` (M1, semilla 1), `test_woods_art.gd` y, con ventana, `fx_showcase` (semillas 20 y 30 con
> `--level=N`).

- **Madera (`WoodSkin`):** tablones de 34 px de alto y 120-240 px de largo; vetas de 30-100 px con huecos de
  18-58 px; musgo de 6 px con gotas de 6-16 x 3-9 px cada 40-110 px; tablas de las atravesables de 70-140 px con dos
  clavos de 3 px junto a cada junta. Relleno `#664a33` (luminancia ~0,08, la del gris de antes).
- **Bosque (`WoodsBackdrop`, lienzo de 1920 x 1080):** 34 / 20 / 10 árboles por capa, de 230-380 / 360-540 /
  560-720 px de alto (la capa media, al 70 % en el centro); ninguno sube de y = 340; la capa cercana, a más de 620 px
  del centro. Color: el matiz del Bosque llevado hacia el borde de la viñeta 30 / 55 / 80 % y oscurecido 5 / 20 / 45 %.
- **Paralaje:** 5 / 10 / 18 % del desplazamiento de la cámara en pantalla, con tope de 160 px; se lee
  `Camera2D.global_position` (la sacudida va en `offset` y no mueve el bosque).
- **Medido:** luminancia 0,0188 / 0,0088 / 0,0032 (tope 0,048); contraste en imagen 4,08-13,40 (mínimo 3); p95
  2,28-2,41 ms con 4 jugadores (umbral 8,3 ms).

## Arte de la Fábrica (sub-fase 10b, 2026-10-27)

> Se mide con `theme_art` (M1, semilla 3 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=35`). Desde la 10b, lo común a todos los paisajes (lienzo, capas, colores, paralaje, franja de
> arriba, centro libre y la huella) vive en `ThemeScenery`; cada tema solo dibuja sus siluetas.

- **Chapa (`MetalSkin`):** paneles en filas de 64 px de alto y 96-176 px de ancho, remaches de 4 px a 7 px de cada
  esquina; chapa estriada de 8 px arriba (donde se pisa); franja de aviso de 12 px abajo, solo en bloques de 90 px o
  más, con el amarillo apagado (`#94731f`); las atravesables, pasarela de rejilla. Relleno `#4d5259` (luminancia
  ~0,08, la del gris de antes).
- **Fábrica de fondo (`FactoryBackdrop`, semilla 3511):** lejos, naves de 150-300 x 130-290 px con tejado plano, a
  dos aguas o en diente de sierra, 9 chimeneas de 330-560 px y 3 depósitos de agua; en medio, 4 tramos de tubería,
  7 silos y 4 engranajes (la capa media, al 70 % en el centro); cerca y a más de 640 px del centro, 6 torres de
  celosía (la mitad con brazo de grúa, cadena y gancho hacia dentro) y 4 engranajes grandes.
- **Medido:** luminancia de las capas 0,0166 / 0,0071 / 0,0024 (tope 0,048); contraste mínimo 4,44 con un color de
  jugador (mínimo 3); los 12 mapas del tema (35-46) válidos y con la misma colisión que en plano; el Bosque sigue
  igual (huella `1d0784738f56c6fd`). p95 2,52 ms en el 35 con 4 jugadores y ráfagas (umbral 8,3 ms); ningún frame
  de más de 33 ms.

## Arte del Castillo (sub-fase 10c, 2026-10-28)

> Se mide con `theme_art` (M1, semilla 4 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=55`).

- **Piedra (`StoneSkin`):** sillares en hiladas de 30 px a tresbolillo, de 52-112 px de largo (la mitad en las filas
  impares), cada uno con su tono y un brillo arriba; uno de cada cuatro, con una esquina desconchada de 7 px. Arriba
  (donde se pisa), una hilada de losas de 9 px más clara, de 64 px de largo. Las atravesables, viga de madera con
  flejes de hierro cada 96 px. Relleno `#544f5c` (luminancia ~0,08, la del gris de antes).
- **Castillo de fondo (`CastleBackdrop`, semilla 4409):** lejos, sobre colinas, murallas almenadas de 80-130 px, 11
  torres redondas de 46-76 x 170-300 px con tejado cónico y bandera, y 3 torres del homenaje de 110-150 x 280-380 px;
  en medio, una muralla almenada de 150 px que recorre la capa y 6 torres cuadradas de 110-160 x 280-420 px (al 65 %
  en el centro); cerca y a más de 660 px del centro, 4 torres grandes de 170-230 x 540-700 px con estandartes de 56 x
  190 px colgando hacia dentro.
- **Medido:** luminancia de las capas 0,0161 / 0,0071 / 0,0024 (tope 0,048); contraste mínimo 4,47 con un color de
  jugador (mínimo 3); los 12 mapas del tema (55-66) válidos y con la misma colisión que en plano; el Bosque y la
  Fábrica siguen igual (huellas `1d0784738f56c6fd` y `a2c86a7bba46368c`). p95 2,42 ms en el 55 con 4 jugadores y
  ráfagas (umbral 8,3 ms); ningún frame de más de 33 ms.

## Arte del Láser (sub-fase 10d, 2026-10-28)

> Se mide con `theme_art` (M1, semilla 6 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=100`).

- **Laboratorio (`LabSkin`):** paneles en filas de 56 px de alto y 90-170 px de ancho, con chaflán de 7 px; dos de
  cada cinco llevan una luz de estado de 8 x 4 px (cian, magenta o verde; encendida en el 60 %). Arriba (donde se
  pisa), franja clara de 7 px con una línea de neón cian de 2 px debajo. Las atravesables, plataforma de luz sólida
  translúcida con un emisor de 10 px en cada punta. Relleno `#4d4a5c` (luminancia ~0,08, la del gris de antes).
- **Laboratorio de fondo (`LaserBackdrop`, semilla 6203):** lejos, bloques de 130-260 x 90-210 px (un 35 % con
  cúpula de observatorio), 4 torres de refrigeración de 120-170 x 200-290 px y 6 mástiles de 300-520 px con antena
  parabólica; en medio, 4 bobinas de Tesla de 260-380 px, 6 cápsulas de cristal de 80-120 x 170-260 px y 5 tubos
  (al 65 % en el centro); cerca y a más de 640 px del centro, 4 armarios de servidores de 120-170 x 440-600 px con
  2-4 mazos de cables colgando y 2 brazos robóticos apuntando hacia dentro.
- **Medido:** luminancia de las capas 0,0150 / 0,0068 / 0,0023 (tope 0,048); contraste mínimo 4,54 con un color de
  jugador (mínimo 3); los 8 mapas del tema (100-107) válidos y con la misma colisión que en plano; Bosque, Fábrica y
  Castillo siguen igual (huellas en `CHECKSUMS`). p95 2,27 ms en el 100 con 4 jugadores y ráfagas (umbral 8,3 ms);
  ningún frame de más de 33 ms.

## Arte de la Lava (sub-fase 10e, 2026-10-28)

> Se mide con `theme_art` (M1, semilla 8 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=130`).

- **Basalto (`BasaltSkin`):** columnas verticales de 38-78 px de ancho con el tono variando (hasta un 70 %), una
  grieta horizontal cada 70 px en el 45 % de las columnas y 3 grietas de lava por cada 1000 px de ancho (5 quiebros,
  2 px). Arriba (donde se pisa), costra chamuscada de 7 px con una brasa de 2 px cada 46 px de media. Las
  atravesables, losa de costra enfriada con un hilo de lava de 2 px por debajo. Relleno `#594a45` (luminancia
  ~0,07, la del gris de antes).
- **Paisaje volcánico (`LavaBackdrop`, semilla 8117):** lejos, una cordillera de picos de 60-190 px y 4 volcanes de
  300-430 px con cráter abierto de 70 x 26 px y una columna de 6 bocanadas de humo (radio 22-46 px); en medio,
  2 arcos de roca, 9 agujas de 170-360 x 50-90 px (al 60 % en el centro) y 8 peñascos de radio 30-70 px; cerca y a
  más de 620 px del centro, 4 grupos de 4-7 columnas de basalto de 34-52 x 220-620 px.
- **Medido:** luminancia de las capas 0,0166 / 0,0078 / 0,0028 (tope 0,048); contraste mínimo 4,44 con un color de
  jugador (mínimo 3); los 8 mapas del tema (130-137) válidos y con la misma colisión que en plano; Bosque, Fábrica,
  Castillo y Láser siguen igual (huellas en `CHECKSUMS`). p95 2,39 ms en el 130 con 4 jugadores y ráfagas (umbral
  8,3 ms); ningún frame de más de 33 ms.

## Arte de Halloween (sub-fase 10f, 2026-10-28)

> Se mide con `theme_art` (M1, semilla 9 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=145`).

- **Cripta (`GraveSkin`):** losas de piedra vieja en filas de 52 px de alto y 90-180 px de ancho, con el tono
  variando (hasta un 60 %) y una grieta de 4 quiebros en el 40 % de las losas. Arriba (donde se pisa), tierra oscura
  de 8 px con una mota cada 22 px; los bloques de más de 80 px de alto llevan telarañas de 30 px (4 radios, 3
  anillos) en las esquinas de arriba. Las atravesables, tablones podridos de 46-96 px con huecos de 2-7 px y una
  punta rota en el 30 %. Relleno `#544c5c` (luminancia ~0,08, la del gris de antes).
- **Cementerio de fondo (`HalloweenBackdrop`, semilla 9311):** lejos, sobre colinas, una iglesia de 140 px con
  campanario de 230 px y cruz, 9 casas de tejado torcido de 70-120 x 60-110 px y 12 árboles secos pequeños; en
  medio, 26 lápidas de 28-54 px (redondas y en cruz, torcidas hasta 0,22 rad), una verja de lanzas de 120 px (cada
  26 px, al 60 % en el centro) y 4 árboles secos; cerca y a más de 640 px del centro, 4 árboles grandes de
  380-500 px con las ramas hacia dentro (4 niveles, nunca más de 1,25 rad desde la vertical) y 2 farolas torcidas.
- **Medido:** luminancia de las capas 0,0156 / 0,0072 / 0,0025 (tope 0,048); contraste mínimo 4,50 con un color de
  jugador (mínimo 3); los 7 mapas del tema (145-151) válidos y con la misma colisión que en plano; Bosque, Fábrica,
  Castillo, Láser y Lava siguen igual (huellas en `CHECKSUMS`). p95 2,28 ms en el 145 con 4 jugadores y ráfagas
  (umbral 8,3 ms); ningún frame de más de 33 ms.

## Arte de los Jefes (sub-fase 10g, 2026-10-28)

> Se mide con `theme_art` (M1, semilla 10 = el tema), `test_theme_art.gd` y, con ventana, `fx_showcase` (semilla 30
> con `--level=160`).

- **Salón del trono (`ThroneSkin`):** losas de piedra pulida en filas de 60 px de alto y 120-210 px de ancho (la
  mitad en filas alternas), con el tono variando (hasta un 55 %) y un reflejo en diagonal de 3 px en la mitad de las
  losas. Arriba (donde se pisa), alfombra granate de 7 px con un ribete dorado de 2 px debajo. Las atravesables,
  losa con los cantos dorados y un rombo de 4 px cada 64 px. Relleno `#4f454f` (luminancia ~0,07, la del gris de
  antes).
- **Salón de fondo (`BossBackdrop`, semilla 1061):** lejos, una columnata de arcos de medio punto (una columna de
  30 x 330 px cada 170 px, arcos de 22 px y cornisa de 18 px); en medio, una escalinata de 4 peldaños (60 x 16 px)
  y 1000 px de ancho en el centro, hasta 4 braseros de 110-150 px con su llama fuera de ella y 4 estandartes de
  70 x 300 px a más de 520 px del centro; cerca y a más de 680 px del centro, 4 columnas de 110-140 px de grueso
  con basa y capitel y 2 lámparas de hierro con cadenas de 160-280 px.
- **Medido:** luminancia de las capas 0,0137 / 0,0061 / 0,0020 (tope 0,048); contraste mínimo 4,64 con un color de
  jugador (mínimo 3); los 4 mapas del tema (160-163) válidos y con la misma colisión que en plano; Bosque, Fábrica,
  Castillo, Láser, Lava y Halloween siguen igual (huellas en `CHECKSUMS`). p95 2,51 ms en el 160 con 4 jugadores y
  ráfagas (umbral 8,3 ms); ningún frame de más de 33 ms.

## Fuentes (sub-fase 10h, 2026-10-28)

> Se mide con `ui_style` (M1), `credits` (M1, con y sin ventana), `test_fx_look.gd`, `test_hud.gd` y
> `test_pad_calibration.gd`.

- **Anton para títulos, rótulos, botones y HUD; Barlow SemiBold para ayudas y notas** (`UiTheme.font_for`). Los
  tamaños (`SIZE_*`) no cambian.
- **Caja vertical de Anton:** la original deja 1,505 em por línea (ascendente 2409, descendente −674 sobre 2048) y
  la columna de opciones medía 1207 px (tope 1032 = 1080 − 2 × 24). Ajustada al rango de las letras que usa el juego
  (Á y É llegan a 2254; g y j bajan a −260): 1,2275 em por línea, como Impact (1,22). Con −300 abajo medía 1041; con
  −260, 1027. Ningún glifo cambia ni se recorta.
- **Barlow es un 10 % más ancha que Impact** a igual tamaño: la ayuda de opciones medía 1137 px en una columna de
  1040; se abrevia "Izquierda / derecha" a "Izq. / der." (1015 px). Anton es algo más estrecha que Impact: 16 "W"
  caben a tamaño completo en 200 px, así que la prueba de nombres largos usa 150 px.
- **Créditos:** las tres fuentes van en una sola línea; con una línea por fuente, la última se salía de una
  pantalla 16:9.
- **Medido:** `ui_style` sin solapes ni textos cortados, contraste mínimo de texto 5,13 (mínimo 4,5); el texto
  sobre el blanco atenuado, 4,71.

## Logo e iconos de armas (sub-fase 10i, 2026-10-28)

> Se mide con `brand_art` (M1; con ventana deja además `.out\brand\logo.png`), `ui_style` y `test_brand_art.gd`.

- **Logo (`LogoView`):** "SUPER STICK" a 110 px y "BRAWL" al tamaño que la iguala en ancho (197 px; 501 / 500 px de
  ancho, tolerancia 3 %), colocadas por el alto de las mayúsculas de Anton (0,859 em) con un hueco de 0,16 × 110 px.
  Sombra desplazada 0,05 × 110 px. Corona de 0,62 × 110 px de ancho (proporción `Crown.ICON_ASPECT`), ladeada
  −0,3 rad sobre la S. Mide 541 × 353 px (el rótulo de antes era una sola línea); el menú principal sigue cabiendo
  en 1080 con su margen (`ui_style` en verde).
- **Hoja de armas (`WeaponSheet`):** 19 armas en celdas de 128 px, 5 columnas (640 × 512 px), margen del 10 %,
  4 sublíneas por píxel. Las armas más de 3 veces más largas que altas van en diagonal (−45°): en horizontal la
  lanza llenaba el 2,6 % de su celda; en diagonal, la más fina llena el 4,5 % (mínimo 3 %). Sale en 49 ms y siempre
  igual (huella en `test_brand_art.gd`).

## Iconos de teclas y mando (sub-fase 10j, 2026-10-28)

> Se mide con `controls_icons` (M1), `ui_style`, `credits` y `test_input_prompts.gd`.

- **Imagen (`InputPrompts`):** 27 iconos de Kenney Input Prompts 1.5A de 64 px en 8 columnas (512 × 256 px,
  12 205 bytes). Cada celda tiene entre el 15 % y el 95 % de píxeles pintados (ni vacía ni un cuadrado lleno), y
  todos los iconos de la imagen se usan en la tabla.
- **Tabla de controles:** iconos de 60 px con 6 px entre ellos; la fila pasa de 52 a 60 px. 23 de las 24 celdas
  van con iconos (la de "Última dirección" del teclado 2 sigue en texto, en su caja). Tabla de 1342 × 567 px; margen
  al borde 73 px en 1080. La barra entre dos iconos va en blanco: en gris contrastaba 4,43 en píxeles (mínimo 4,5).

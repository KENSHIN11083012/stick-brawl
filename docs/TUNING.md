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
Constantes de la formula (no son de tuning, estan en el codigo): 7.2 px/s por KB, 0.4/60 s de aturdimiento por KB,
limites 0.1-0.9 s, flinch por debajo de 30, peso normal 100. Lo que si se afina con datos: el tope de lanzamiento
(`max_launch_speed` en `data/stickman_config.tres`) y los numeros de cada ataque (`data/attacks/*.tres`, 4b).

Hitstun sin cambios: clamp(KB*0.4/60, 0.1, 0.9) s. Con KB 150 se satura en 0.9 s y la víctima sigue en el aire (el vuelo dura ~1.4 s), así que 'se levanta en <= 3 s' se mide desde el primer contacto con el suelo posterior al fin del hitstun.

## Ataques sin arma (4b)

Los numeros de cada ataque viven en `data/attacks/*.tres` (`AttackData`); `ContentDB` los encuentra por id.
Son los del plan 5.4 y no se tocan sin OK de Erick (el ajuste de KO es de la sub-fase 4e).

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
- Apano local temporal (hasta 4d): `CombatAuthority.TEMP_VICTIM_PERCENT = 50`. Un jab asi lanza a 273 px/s
  (KB 38.0, aturdimiento 0.25 s) y mueve a la victima 95 px en 60 ticks; un golpe fuerte, a 822 px/s.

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


